#!/usr/bin/env bash
# Local lint for the sellersheet-skills public repo.
# Mirrors .github/workflows/lint.yml so you can catch failures before pushing.
# Run from anywhere: ./.maintainers/lint.sh
# Exits non-zero on any violation — wire as a pre-commit hook if you want.

set -u
REPO="$(cd "$(dirname "$0")/.." && pwd)"
cd "$REPO"

FAIL=0
log() { echo "[lint] $*"; }
err() { echo "[lint] ERROR: $*" >&2; FAIL=1; }

command -v jq >/dev/null || { echo "jq required (brew install jq / apt install jq)"; exit 2; }

# ---------- 1. manifests are valid JSON ----------
log "Validating JSON manifests..."
for f in plugin/.claude-plugin/plugin.json plugin/.codex-plugin/plugin.json .claude-plugin/marketplace.json versions.json docs/mcp-config/sellersheet.json plugin/.mcp.json; do
  jq empty "$f" 2>/dev/null || err "$f is not valid JSON"
done

# ---------- 2. SKILL.md frontmatter ----------
log "Checking SKILL.md frontmatter..."
for d in plugin/skills/*/; do
  name="$(basename "$d")"
  f="${d}SKILL.md"
  [[ -f "$f" ]] || { err "$d missing SKILL.md"; continue; }
  fm=$(awk '/^---$/{c++; next} c==1{print}' "$f")
  echo "$fm" | grep -q '^name:'        || err "$f missing 'name:' in frontmatter"
  echo "$fm" | grep -q '^description:' || err "$f missing 'description:' in frontmatter"
  fm_name=$(echo "$fm" | awk '/^name:/{sub(/^name:[ \t]*/,""); gsub(/['\''" ]/,""); print; exit}')
  [[ "$fm_name" == "$name" ]] || err "$f frontmatter name '$fm_name' != folder name '$name'"
done

# ---------- 2b. STRICT YAML frontmatter parse ----------
# grep-parsing is not enough: an unquoted "foo: bar" inside a description breaks
# js-yaml (used by npx skills AND plugin loaders) and the skill silently vanishes
# from installs — the image-gen 0.8.x lesson. Parse every frontmatter strictly.
log "Strict-YAML parsing frontmatter..."
YAML_CMD=""
if command -v python3 >/dev/null && python3 -c "import yaml" 2>/dev/null; then
  YAML_CMD="py"
elif command -v npx >/dev/null; then
  YAML_CMD="npx"
fi
if [[ -z "$YAML_CMD" ]]; then
  err "no strict YAML parser available (need python3+PyYAML or node/npx for js-yaml)"
else
  for d in plugin/skills/*/; do
    f="${d}SKILL.md"
    [[ -f "$f" ]] || continue
    awk '/^---$/{c++; next} c==1{print}' "$f" > /tmp/ss-fm.yaml
    if [[ "$YAML_CMD" == "py" ]]; then
      python3 -c "import yaml,sys; yaml.safe_load(open('/tmp/ss-fm.yaml'))" 2>/dev/null || err "$f frontmatter fails STRICT YAML parse (quote it or use >- block scalar)"
    else
      npx -y js-yaml /tmp/ss-fm.yaml >/dev/null 2>&1 || err "$f frontmatter fails STRICT YAML parse (quote it or use >- block scalar)"
    fi
    # A long description pushes skills out of Claude's skill list (the listing shares one
    # budget across every installed skill). Refuse more than 400 characters of the
    # YAML-parsed description string.
    if [[ "$YAML_CMD" == "py" ]]; then
      dlen=$(python3 -c "import yaml; print(len(str((yaml.safe_load(open('/tmp/ss-fm.yaml')) or {}).get('description') or '')))" 2>/dev/null || echo 0)
    else
      dlen=$(npx -y js-yaml /tmp/ss-fm.yaml 2>/dev/null | jq -r '(.description // "") | length' 2>/dev/null || echo 0)
    fi
    [[ "$dlen" -le 400 ]] || err "$f description is ${dlen} characters — the limit is 400"
  done
fi

# ---------- 2c. cross-skill relative links resolve ----------
log "Checking cross-skill links..."
while IFS= read -r line; do
  src="${line%%:*}"
  link="${line#*:}"
  link="${link#](}"; link="${link%)}"
  [[ -e "$(dirname "$src")/$link" ]] || err "$src links to missing $link"
done < <(grep -rHoE '\]\(\.\./[a-z-]+/SKILL\.md\)' plugin/skills/*/SKILL.md 2>/dev/null)

# ---------- 2d. stale/forbidden strings (docs drift guard) ----------
log "Stale-string guard..."
# Private inputs (never committed — this file is public):
#   SS_INTERNAL_STRINGS  newline-separated fixed strings that must not appear in
#                        public content (internal repo / path / tool names)
#   SS_PRIVACY_PATTERNS  one extended regex of private identifiers (real store
#                        refs, brands, hostnames, mailboxes)
# Locally they come from .maintainers/private-patterns.local (gitignored); in CI
# from repository secrets of the same names (lint.yml). Missing = lint FAILS —
# a silent skip would let a leak through.
PRIVATE_LOCAL=".maintainers/private-patterns.local"
[[ -f "$PRIVATE_LOCAL" ]] && source "$PRIVATE_LOCAL"
declare -a FORBIDDEN=(
  "@sellersheet/mcp-server"                # npm package is a 404, removed 0.5.1
  "MCP & API keys"                         # the old dashboard card, gone; real path: Settings → API & MCP (/settings/api), 2026-12-09
  "Stores → Connect Advertising"           # real UI: My Stores → Authorize Ads
  # -- drifted design constants purged 2026-08-15: must never reappear --
  "#10B881"
  "#283351"
  "#25314B"
  "#FFD76B"
  "#8B9FB3"
  "[0.063, 0.725, 0.506]"                  # 3-decimal floats truncate one RGB step low
  "[0.157, 0.2, 0.318]"
  "[1, 0.847, 0.42]"
  "[1.0, 0.847, 0.42]"
  "[0.549, 0.627, 0.702]"
  "[0.063,0.725,0.506]"                    # no-space variants of the same drifted floats
  "[0.157,0.2,0.318]"
  "[1,0.847,0.42]"
  "[0.549,0.627,0.702]"
  "OPTIONAL · 选填"                        # canonical tag is OPTIONAL · 可选
)
# -- internal-reference strings: public skills must be self-contained (2026-08-15) --
if [[ -z "${SS_INTERNAL_STRINGS:-}" ]]; then
  err "SS_INTERNAL_STRINGS not set — create $PRIVATE_LOCAL (see .maintainers/README.md) or the CI secret"
else
  while IFS= read -r pattern; do
    [[ -n "$pattern" ]] && FORBIDDEN+=("$pattern")
  done <<< "$SS_INTERNAL_STRINGS"
fi
for pattern in "${FORBIDDEN[@]}"; do
  H=$(grep -rFn "$pattern" plugin/skills/ plugin/README.md docs/ README.md README.zh-CN.md install.sh 2>/dev/null || true)
  [[ -z "$H" ]] || { err "forbidden stale string \"$pattern\":"; echo "$H" | head -5 >&2; }
done

# ---------- 3. version unified across every file ----------
log "Checking version is unified..."
PV=$(jq -r '.version' plugin/.claude-plugin/plugin.json)
[[ "$PV" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || err "plugin.json version '$PV' is not semver"
if [[ "$(jq -r '.plugins[0] | has("version")' .claude-plugin/marketplace.json)" == "true" ]]; then
  err "marketplace.json plugin entry has a 'version' field — remove it; plugin.json is the single source of truth"
fi
for d in plugin/skills/*/; do
  sv=$(awk '/^---$/{c++; if(c==2)exit; next} c==1 && /^version:/{sub(/^version:[ \t]*/,""); gsub(/['\''" ]/,""); print; exit}' "${d}SKILL.md")
  [[ "$sv" == "$PV" ]] || err "${d}SKILL.md version '$sv' != plugin.json '$PV'"
done
[[ "$(jq -r '.version' plugin/.codex-plugin/plugin.json 2>/dev/null)" == "$PV" ]] || err "plugin/.codex-plugin/plugin.json version != $PV"
[[ "$(jq -r '.marketplace_version' versions.json)" == "$PV" ]] || err "versions.json marketplace_version != $PV"
while read -r sv; do
  [[ "$sv" == "$PV" ]] || err "versions.json skill latest_version '$sv' != $PV"
done < <(jq -r '.skills[].latest_version' versions.json)
iv=$(awk -F'"' '/^VERSION=/{print $2; exit}' install.sh)
[[ "$iv" == "$PV" ]] || err "install.sh VERSION '$iv' != $PV"
grep -qF "v$PV" README.md          || err "README.md has no 'v$PV' reference"
grep -qE "^## \[$PV\]" CHANGELOG.md || err "CHANGELOG.md has no '## [$PV]' entry"

# ---------- 4. marketplace.json matches the repo ----------
log "Checking marketplace.json..."
[[ "$(jq '.plugins | length' .claude-plugin/marketplace.json)" == "1" ]] || err "expected exactly 1 plugin entry"
[[ "$(jq -r '.plugins[0].name' .claude-plugin/marketplace.json)" == "sellersheet-skills" ]] || err "plugin entry name != sellersheet-skills"
[[ "$(jq -r '.plugins[0].source' .claude-plugin/marketplace.json)" == "./plugin" ]] || err "plugin source != ./plugin"
[[ "$(jq -r '.name' plugin/.claude-plugin/plugin.json)" == "sellersheet-skills" ]] || err "plugin.json name != sellersheet-skills"
vj=$(jq -r '.skills[].name' versions.json | sort | tr '\n' ' ')
fs=$(ls -1 plugin/skills/ | sort | tr '\n' ' ')
[[ "$vj" == "$fs" ]] || err "versions.json skills ($vj) != skills/ folder ($fs)"
# The docs site fetches <tag>/<path>/SKILL.md from raw.githubusercontent.com, which serves a
# symlink as its target text — so every path must name the real folder, never the root link.
while read -r p; do
  [[ "$p" == plugin/skills/* && -f "$p/SKILL.md" ]] || err "versions.json path '$p' is not plugin/skills/<name> with a SKILL.md"
done < <(jq -r '.skills[].path' versions.json)

# ---------- 4a. the installed plugin is plugin/ and nothing else ----------
# Every channel installs (and the plugin directory reviews) ONLY the marketplace source
# folder. Maintainer tooling, evals, docs and the changelog stay at the repo root (0.17.0).
log "Checking the plugin/ folder holds only what users run..."
ALLOWED=" .claude-plugin .codex-plugin assets .mcp.json skills README.md LICENSE NOTICE "
for p in plugin/* plugin/.[!.]*; do
  [[ -e "$p" || -L "$p" ]] || continue
  e="${p#plugin/}"
  [[ "$ALLOWED" == *" $e "* ]] || err "plugin/$e is not allowed — plugin/ ships to every user; keep tooling, evals and docs at the repo root"
done
for e in .claude-plugin/plugin.json .codex-plugin/plugin.json assets/icon.png .mcp.json skills README.md LICENSE NOTICE; do
  [[ -e "plugin/$e" ]] || err "plugin/$e missing"
done
cmp -s LICENSE plugin/LICENSE || err "plugin/LICENSE differs from the root LICENSE"
cmp -s NOTICE plugin/NOTICE   || err "plugin/NOTICE differs from the root NOTICE"
[[ -e skills || -L skills ]] && err "no root skills/ — the skills live in plugin/skills (0.17.0)" || true
# Listing icon (plugin directory rule): a square PNG, 512–2048 px a side, under 2 MB, at
# plugin/.claude-plugin/icon.png. Rendered from the root icon.svg (the same brand mark).
python3 - plugin/.claude-plugin/icon.png <<'PY' || err "plugin/.claude-plugin/icon.png must be a square PNG, 512-2048 px, under 2 MB"
import os, struct, sys
p = sys.argv[1]
with open(p, 'rb') as f:
    head = f.read(24)
ok = head[:8] == b'\x89PNG\r\n\x1a\n'
w, h = struct.unpack('>II', head[16:24]) if ok else (0, 0)
sys.exit(0 if ok and w == h and 512 <= w <= 2048 and os.path.getsize(p) < 2 * 1024 * 1024 else 1)
PY
# ChatGPT / Codex listing: they read plugin/.codex-plugin/plugin.json INSTEAD of the Claude
# manifest and take the plugin's name, logo and composer icon only from its `interface`; with none
# the plugin shows a generated fallback icon (0.17.8). Limits: OpenAI's plugin submission rules.
# The icon is SellerSheet's app icon, a brand asset copied in: replace the file, never re-render it
# here. Its corners stay transparent: an opaque square shows as a block on the dark theme.
python3 - plugin <<'PY' || err "plugin/.codex-plugin/plugin.json breaks the ChatGPT listing rules (listed above)"
import json, os, re, struct, sys, zlib

root = sys.argv[1]
try:
    codex = json.load(open(f'{root}/.codex-plugin/plugin.json'))
    claude = json.load(open(f'{root}/.claude-plugin/plugin.json'))
except (OSError, ValueError) as e:
    print(f'[lint]   {e}', file=sys.stderr)
    sys.exit(1)
bad = []
# Read in place of the Claude manifest, so it names the same plugin and declares the components.
for k in ('name', 'description'):
    if codex.get(k) != claude.get(k):
        bad.append(f'{k} differs from .claude-plugin/plugin.json')
if codex.get('skills') != './skills/':
    bad.append("skills must be './skills/'")
if codex.get('mcpServers') != './.mcp.json':
    bad.append("mcpServers must be './.mcp.json'")
ui = codex.get('interface') or {}
for k, limit in (('displayName', 30), ('shortDescription', 30), ('longDescription', 4000),
                 ('developerName', 80), ('category', 120)):
    v = ui.get(k)
    if not isinstance(v, str) or not v.strip() or len(v) > limit:
        bad.append(f'interface.{k} must be 1-{limit} characters')
caps = ui.get('capabilities')
if not isinstance(caps, list) or len(caps) > 20 or any(len(c) > 120 for c in caps):
    bad.append('interface.capabilities must be a list of at most 20 labels, 120 characters each')
prompts = ui.get('defaultPrompt') or []
if len(prompts) > 3 or len(set(prompts)) != len(prompts) or any(len(p) > 128 for p in prompts):
    bad.append('interface.defaultPrompt must be at most 3 unique prompts, 128 characters each')
for k in ('websiteURL', 'privacyPolicyURL', 'termsOfServiceURL'):
    if not str(ui.get(k, '')).startswith('https://'):
        bad.append(f'interface.{k} must be an https URL')
colour = str(ui.get('brandColor', ''))
if not re.fullmatch(r'#[0-9A-Fa-f]{6}', colour):
    bad.append('interface.brandColor must be #RRGGBB')
else:
    def linear(c):
        c /= 255
        return c / 12.92 if c <= 0.03928 else ((c + 0.055) / 1.055) ** 2.4
    r, g, b = (linear(int(colour[i:i + 2], 16)) for i in (1, 3, 5))
    if 1.05 / (0.2126 * r + 0.7152 * g + 0.0722 * b + 0.05) < 2:
        bad.append('interface.brandColor needs at least 2:1 contrast against white')

def icon_problem(rel):
    if not isinstance(rel, str) or not rel.startswith('./') or '..' in rel:
        return 'must be a ./ path inside the plugin'
    path = os.path.join(root, rel[2:])
    if not os.path.isfile(path):
        return f'{rel} does not exist'
    data = open(path, 'rb').read()
    if data[:8] != b'\x89PNG\r\n\x1a\n':
        return f'{rel} must be a PNG'
    w, h, depth, kind = struct.unpack('>IIBB', data[16:26])
    if w != h or not 48 <= w <= 4096:
        return f'{rel} must be square, 48-4096 px a side (is {w}x{h})'
    if len(data) > 5 * 1024 * 1024:
        return f'{rel} must be at most 5 MiB'
    if depth != 8 or kind != 6:
        return f'{rel} must be 8-bit RGBA'
    at = data.index(b'IDAT')
    size = struct.unpack('>I', data[at - 4:at])[0]
    first = zlib.decompressobj().decompress(data[at + 4:at + 4 + size], 5)
    # The first pixel of the first row is stored unfiltered whatever the row's filter type.
    return f'{rel} must have transparent corners' if first[4] != 0 else None

for k in ('logo', 'composerIcon'):
    problem = icon_problem(ui.get(k))
    if problem:
        bad.append(f'interface.{k}: {problem}')
for b in bad:
    print(f'[lint]   {b}', file=sys.stderr)
sys.exit(1 if bad else 0)
PY

# ---------- 4b. skills_catalog contract (consumed by MCP get_user_context) ----------
log "Checking skills_catalog contract..."
for k in claude-code claude-code-update codex codex-update codebuddy codebuddy-update other other-update update; do
  v=$(jq -r --arg k "$k" '.install_commands[$k] // empty' versions.json)
  [[ -n "$v" ]] || err "versions.json install_commands missing '$k'"
done
for k in claude-code-update codex-update codebuddy-update; do
  v=$(jq -r --arg k "$k" '.install_commands[$k] // empty' versions.json)
  [[ "$v" != *install.sh* ]] || err "install_commands.$k points plugin users at install.sh (duplicate-source hazard)"
done
jq -e '[.skills[] | select((.description // "") == "")] | length == 0' versions.json >/dev/null \
  || err "versions.json has a skill with an empty description"

# ---------- 4c. plugin-bundled MCP contract ----------
# Flat shape (no mcpServers wrapper) — the shape Claude Code and Codex example
# plugins use; both loaders verified live 2026-07-16 (wrapped also parses, but
# flat is the convention we standardize on).
log "Checking plugin .mcp.json contract..."
[[ "$(jq -r '.sellersheet.type' plugin/.mcp.json)" == "http" ]]  || err ".mcp.json sellersheet type must be http (remote — never a local command)"
[[ "$(jq -r '.sellersheet.url' plugin/.mcp.json)" == "https://sellersheetai.com/mcp" ]] || err ".mcp.json sellersheet url drifted"
[[ "$(jq -r '.sellersheet | has("command")' plugin/.mcp.json)" == "false" ]] || err ".mcp.json must not bundle a local command (the 0.5.0 lesson)"
[[ "$(jq -r 'has("mcpServers")' plugin/.mcp.json)" == "false" ]] || err ".mcp.json must be the FLAT plugin shape — no mcpServers wrapper"
grep -qiE "bearer|api_key|token" plugin/.mcp.json && err ".mcp.json must stay keyless (OAuth on first use)" || true

# ---------- 5. privacy + ASIN scan ----------
log "Privacy + ASIN scan..."
if [[ -z "${SS_PRIVACY_PATTERNS:-}" ]]; then
  err "SS_PRIVACY_PATTERNS not set — create $PRIVATE_LOCAL (see .maintainers/README.md) or the CI secret"
else
  HITS=$(grep -rEn "$SS_PRIVACY_PATTERNS" plugin/skills/ plugin/README.md docs/ README.md README.zh-CN.md CHANGELOG.md 2>/dev/null || true)
  [[ -z "$HITS" ]] || { err "private identifiers detected:"; echo "$HITS" | head -20 >&2; }
fi
ASIN=$(grep -rEn '\bB0[A-Z0-9]{8}\b' plugin/skills/ docs/ README.md CHANGELOG.md 2>/dev/null | grep -vE '(B0ABCDEFGH|B0ABCDEFG[0-9]|B0XXXXXXXX)' || true)
[[ -z "$ASIN" ]] || { err "real-looking ASINs detected (use B0ABCDEFGH):"; echo "$ASIN" | head -10 >&2; }

# ---------- 6. Tencent WorkBuddy connector files (dual-format root) ----------
# The repo root is ALSO a WorkBuddy "MCP + Skill" connector: connector-meta.json,
# mcp.json, icon.svg + description_zh/description_en/author in every SKILL.md.
# Plugin loaders ignore those extras (verified on CodeBuddy, Codex, npx skills
# 2026-09-17). sync_workbuddy.py derives them; nothing here is hand-edited.
log "Checking WorkBuddy connector files..."
for f in connector-meta.json mcp.json; do
  jq empty "$f" 2>/dev/null || err "$f is not valid JSON"
done
[[ -f icon.svg ]] || err "icon.svg missing at the repo root (WorkBuddy marketplace icon, hand-maintained)"
[[ "$(jq -r '.version' connector-meta.json)" == "$PV" ]] || err "connector-meta.json version != $PV"
[[ "$(jq -r '.source' connector-meta.json)" == "sellersheet" ]] || err "connector-meta.json source must stay 'sellersheet' (global id on WorkBuddy)"
[[ "$(jq -r '.mcpServers | length' mcp.json)" == "1" ]] || err "mcp.json must declare exactly one server (WorkBuddy rule)"
[[ "$(jq -r '.mcpServers.sellersheet.type' mcp.json)" == "streamableHttp" ]] || err "mcp.json type must be streamableHttp"
[[ "$(jq -r '.mcpServers.sellersheet.url' mcp.json)" == "https://sellersheetai.com/mcp" ]] || err "mcp.json url drifted"
grep -qiE "bearer|api_key|token" mcp.json && err "mcp.json must stay keyless (WorkBuddy runs the OAuth flow)" || true
for d in plugin/skills/*/; do
  fm=$(awk '/^---$/{c++; next} c==1{print}' "${d}SKILL.md")
  for k in description_zh description_en author; do
    echo "$fm" | grep -q "^$k:" || err "${d}SKILL.md frontmatter missing '$k:' (WorkBuddy requires it — run sync_workbuddy.py)"
  done
done
[[ -d mcp ]] && err "a top-level mcp/ directory is read by CodeBuddy as plugin MCP config — keep snippets under docs/mcp-config/" || true
python3 .maintainers/sync_workbuddy.py --check >/dev/null 2>&1 || err "WorkBuddy connector files stale — run python3 .maintainers/sync_workbuddy.py"

# ---------- 7. live tool-name allowlist ----------
# Every backticked `ads_*` / `noon_*` / `sp_api_*` name in skills/** must be a tool that
# actually exists today (.maintainers/tool-names.txt, names only, refreshed by
# promote.sh from the live MCP tool registry). Those three prefixes are exclusively
# tool names in this codebase (never a table/column/JSON-field name), so this check
# has no false positives — a hit means a rename or retirement upstream left a stale
# name behind in the public docs.
log "Checking tool-name references against .maintainers/tool-names.txt..."
TOOL_NAMES_FILE=".maintainers/tool-names.txt"
if [[ ! -f "$TOOL_NAMES_FILE" ]]; then
  err "$TOOL_NAMES_FILE missing — see .maintainers/README.md (promote.sh regenerates it)"
else
  while IFS= read -r name; do
    [[ -z "$name" ]] && continue
    grep -qxF "$name" "$TOOL_NAMES_FILE" || err "skills/** references \`$name\`, which is not in $TOOL_NAMES_FILE — renamed or retired upstream? update the skill text (see the old->new map if this is a rename)"
  done < <(grep -rhoE '`(ads|noon|sp_api)_[a-z0-9_]+`' plugin/skills/ 2>/dev/null | tr -d '`' | sort -u)
  # Eval graders and mocks name tools through the plugin's MCP prefix; a rename upstream
  # otherwise leaves a grader that can never pass (an `after:` tool nobody calls) or passes
  # vacuously (a `max: 0` on a name nobody calls) — three did on 2026-10-08.
  while IFS= read -r name; do
    [[ -z "$name" ]] && continue
    grep -qxF "$name" "$TOOL_NAMES_FILE" || err "evals/** references \`$name\` (as mcp__plugin_sellersheet-skills_sellersheet__$name), which is not in $TOOL_NAMES_FILE — renamed or retired upstream? update the grader or mock"
  done < <(grep -rhoE 'mcp__plugin_sellersheet-skills_sellersheet__[A-Za-z0-9_]+' evals/ --exclude-dir=results 2>/dev/null | sed 's/^mcp__plugin_sellersheet-skills_sellersheet__//' | sort -u)
  # A mock file IS the tool the mocked server registers (evals/**/mocks/sellersheet/<tool>.md), so a
  # stale file name hides the live tool from the agent under test.
  while IFS= read -r name; do
    [[ -z "$name" ]] && continue
    grep -qxF "$name" "$TOOL_NAMES_FILE" || err "evals/**/mocks/sellersheet/$name.md mocks a tool that is not in $TOOL_NAMES_FILE — renamed or retired upstream? rename the mock file"
  done < <(find evals -path '*/results' -prune -o -path '*/mocks/sellersheet/*.md' -print 2>/dev/null | sed -E 's#.*/##; s#\.md$##' | sort -u)
fi

# ---------- summary ----------
echo ""
if [[ $FAIL -eq 0 ]]; then
  log "All checks passed ✓"
  exit 0
else
  log "Lint FAILED — fix the issues above before pushing."
  exit 1
fi
