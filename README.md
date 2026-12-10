# SellerSheet Skills

**[中文说明 → README.zh-CN.md](./README.zh-CN.md)**

> **Run your Amazon stores by asking your AI — no ERP.** This plugin connects your agent to
> [SellerSheet](https://sellersheetai.com), which calls the official Amazon SP-API and Amazon Ads API
> for you and writes every result into Google Sheets, where you review it before anything is submitted.
> One install = the skills + the hosted SellerSheet MCP (350+ tools). Sign in with OAuth; no API key.

Works in Claude Code, Claude Desktop, Codex, Tencent CodeBuddy Code, Gemini CLI, Antigravity, Openclaw, Hermes, and any agent that scans a skill directory.

**Author**: [sellersheetai.com](https://sellersheetai.com)
**License**: Apache-2.0
**Latest release**: v0.26.1 ([changelog](./CHANGELOG.md))

## What you can do

| Area | Examples |
|---|---|
| **Orders & finance** | Orders by date range, per-order fee breakdown, settlement summaries, Request a Review |
| **Listings** | Bulk-edit price, stock and attributes from a sheet, restriction checks, category templates, listing-error fixes |
| **FBA inbound** | Plan → packing → placement → transport → box labels → tracking, end to end |
| **Ads (SP / SB / SD)** | Campaigns, keywords, bids, budgets, negatives, search-term mining, reports |
| **Pricing & fees** | Buy Box and lowest price, Featured Offer price, referral and FBA fee estimates |
| **Reports & warehouse** | 50+ synced report tables, Brand Analytics, Sales & Traffic, Data Kiosk |
| **Buyer insights** | Top praise and complaints, return reasons, 6-month trends per ASIN or category |
| **Images & A+** | Compliant main images, competitor-style scenes, variant recolors, A+ modules |
| **noon** | Orders, finance, FBN inventory aging, product views and sales |

Multi-store and multi-marketplace (US, EU, JP, Middle East …) — switch stores mid-conversation.

## Just ask

- "Pull the last 7 days of orders for myStore-US into a sheet, summed by SKU."
- "Which fees did Amazon take on order 112-XXXXXXX-XXXXXXX?"
- "List SP campaigns with ACoS above 40%, with their keywords and bids."
- "Raise these keyword bids 10% — write them to the sheet first; I'll confirm before you submit."
- "Build an FBA shipment from the case packs in my sheet and download the box labels."
- "Which SKUs have under 30 days of sellable stock?"
- "What do buyers praise and complain about most on B0XXXXXXXX?"
- "Generate a white-background main image for my product in the style of this competitor shot."

**Sheets are the review surface.** The AI writes results with headers, formats and filters; you edit
the rows; then say "submit the rows I changed to Amazon."

AI images, listing copy and buyer insights are billed per action from your SellerSheet credits; a
failed action is refunded.

## Skills in this bundle

Fifteen skills that teach your agent how to use the SellerSheet MCP well. More skills coming after their reviews complete.

| Skill | What it does |
|---|---|
| **sellersheet-sheets** | Google Sheets I/O via SellerSheet MCP — reads, writes, formats, builds reports, dashboards, financial models with brand palette + live `SQL()` + image-thumbnail patterns. Self-contained — production-quality conventions for color, number formats, formulas, and layout are inlined. |
| **sellersheet-dashboard** | Multi-tab operator dashboards with freshness instrumentation, agent insights, status tabs — for inventory, PPC, account health, listings, profit/margin, returns, buy box, cash conversion. Builds on `sellersheet-sheets`. |
| **report-data** | Amazon SP-API + Ads-API report querying — 40+ `rpt_*` tables and the Ads views in the SellerSheet warehouse (inventory, listings, orders, returns, financial, Amazon Ads from Marketing Stream), sync-schedule monitoring, on-demand report flow (create → poll → download the finished document from its presigned URL). Use for inventory levels, restock needs, search terms, settlements, listing status, and any synced-report question. |
| **amz-listing** | Write a new Amazon listing or rewrite a live one: product facts with their source (given, read, assumed), title, highlight, bullets, description, search terms, required attributes and variations, the gallery image plan, then publish directly or through the Publish Queue sheet. Every guess is listed for you before anything is submitted. |
| **listing-health** | Audit a store's Amazon listings: count suppressed, hidden and rejected listings from the warehouse without calling Amazon, fix what costs sales first, confirm live, agree each change with you, apply it and re-read. Also finds variation families with a broken child. |
| **image-gen** | Amazon listing images + A+ module images via gpt-image-2 — learn mature competitors' image style, generate/recolor product-faithful images, enforce main-image compliance, make every A+ module's images at its size (desktop and mobile), score, and record to the 'Images Generation' sheet. Covers the s0–s8 slot model and OpenAI prompting fundamentals. |
| **aplus-content** | Amazon A+ Content from audit to publish — Basic and Premium A+ and Brand Story: what is live per ASIN, every module's JSON and limits, dry run, create, link ASINs (a full replacement), submit, update live content, take it down, and what each Amazon error means. |
| **video-gen** | Short AI product videos from your product images: pick a video option by its description, write the prompt each model expects (Seedance, Wan, Grok Imagine, MiniMax), generate, poll and download. Includes a shot plan for an Amazon Premium A+ video; every video is charged only after you approve it. |
| **noon-report-data** | noon.com (noon Partners) report querying — the 6 `rpt_noon_*` warehouse tables (orders, finance/transactions, FBN inventory aging, product-views & sales, the catalog export with every listing's prices, stock and live status, FBN catalog) for a connected noon store. Covers the store-ref rule, schedules, per-marketplace semantics, and the snapshot-vs-incremental query nuances. |
| **amazon-ads** | Amazon Advertising (SP, SB, SD) operations — campaigns, ad groups, keywords/targets, bids, budgets, bulk creation, negatives, exports, change history, recommendations. Bundles 35 real Ads Reporting API v3 `createReport` request bodies with authoritative column sets. |
| **ads-v3-archive** | Temporary, removed on 2026-12-31. Amazon Ads performance for days before 2026-09-01 from the retired Ads Reporting v3 tables: the 19 tables and their columns, the column map to the Marketing Stream names, the attribution windows, and how to split a date range at 2026-09-01. |
| **amazon-report** | Amazon SP-API on-demand report documents — the exact `reportType`, required `reportOptions` enums, and full JSON field tree for 22 reports (Brand Analytics, Sales & Traffic, Promotion/Coupon, Vendor, account health), so agents request the right report and parse fields by their real names. NOT for the synced `rpt_*` warehouse — that's `report-data`. |
| **data-kiosk** | Amazon SP-API Data Kiosk GraphQL authoring — versioned root query types, dataset fields, required arguments, enums, and per-field `@resultRetention` for Sales & Traffic, Economics, and Vendor Analytics, so agents write a valid `createQuery` instead of guessing. |
| **fba-inbound** | FBA inbound shipments end to end — intake checklist, plan + packing + placement options, the user's transport / delivery-window pick, confirmation, box labels, packing list, tracking, status, plus a warehouse-fishing loop (刷美西仓). Mode A works on the SellerSheet FBA spreadsheet and the sidebar's own plan workbook (the server renders STA-Options, Inbound PL and the label links); Mode B needs no SellerSheet spreadsheet and delivers to chat, HTML, your own sheet or Excel. Never picks an option for you unless you name the rule. |
| **fbn-inbound** | noon FBN inbound shipments (ASN) end to end — eligible SKUs, create, add the lines, seal, your pick of warehouse / date / slot, schedule, reschedule and cancel — with the MCP tools only and no spreadsheet during the steps. Every step checks the ASN status first and says why when it must not run. noon offers the inbound API to global sellers only. |
| **sellersheet-api-dev** | Build your own script, dashboard, approval page or sync service on the SellerSheet Tool API with an API key (Enterprise plan): key setup, one client module (Python and TypeScript), paging, limits, safe writes, and three starter projects. |

Plus **`sellersheet-shared`**, a small companion skill every other skill references — the MCP preflight protocol, store-reference rules, response contract, and troubleshooting live there once instead of being copied into each skill. It installs automatically with the bundle.

### Coming soon (under review)

- `sellersheet` — Amazon business operations orchestrator
- `amazon-api` — Amazon SP-API guide
- `listing-refurbish` — FBA ASIN migration

These will land in subsequent releases once review completes. Track [CHANGELOG](./CHANGELOG.md) for additions.

## Prerequisites

Before installing, confirm:

1. **A SellerSheet account** at [sellersheetai.com](https://sellersheetai.com).
2. **At least one Amazon store connected** in your SellerSheet workspace.
3. **The SellerSheet MCP server connected in your agent.** It's a hosted remote server at `https://sellersheetai.com/mcp` — nothing to install locally. **The plugin carries it** — Claude Code, Codex and CodeBuddy Code register it on install; in Claude (claude.ai and the desktop app) you connect it from the plugin's **Connectors** tab, in WorkBuddy under **连接器 → 自定义连接器**. Either way you sign in via OAuth, no API key. Agents without a plugin system register it manually (OAuth connectors, or an API key from [sellersheetai.com/settings/api](https://sellersheetai.com/settings/api) (**Settings → API & MCP**) → **Create key**). See [docs/setup-mcp.md](./docs/setup-mcp.md).

For the dashboard skill specifically, if you want PPC tabs to populate with real data, the connected store needs **Amazon Advertising profile access** — [sellersheetai.com/dashboard](https://sellersheetai.com/dashboard) → My Stores → **Authorize Ads** on the store's row. Without it, ad-related sections render as scaffolds.

## Install

### Claude Code (recommended)

```
/plugin marketplace add sellersheetai/sellersheet-skills
/plugin install sellersheet-skills@sellersheet-marketplace
```

This installs everything in one step: the full skill bundle (the nine skills in the table above plus `sellersheet-shared`) **and the SellerSheet MCP server** — the plugin bundles a keyless remote-HTTP `.mcp.json`, so the server registers automatically. Authenticate once: run `/mcp`, pick `sellersheet`, and sign in via the browser (OAuth — no API key).

### Codex CLI / ChatGPT desktop

Codex reads the same plugin marketplace format — one repo, one install, skills + MCP:

```bash
codex plugin marketplace add sellersheetai/sellersheet-skills
codex plugin add sellersheet-skills@sellersheet-marketplace
codex mcp login sellersheet     # browser OAuth — no API key
```

### CodeBuddy Code (腾讯云 CodeBuddy)

[CodeBuddy Code](https://www.codebuddy.cn/docs/cli/plugins) reads the Claude Code plugin layout too (it looks for `.codebuddy-plugin/`, `.workbuddy-plugin/`, then `.claude-plugin/`), so the same repo installs skills + MCP in one step. Inside a CodeBuddy session:

```
/plugin marketplace add sellersheetai/sellersheet-skills
/plugin install sellersheet-skills@sellersheet-marketplace
```

Then `/reload-plugins`, and sign in to the `sellersheet` server via `/mcp` (OAuth — no API key). Skills appear namespaced, e.g. `/sellersheet-skills:report-data`. Bilingual walkthrough: [docs/install-codebuddy.md](./docs/install-codebuddy.md).

### WorkBuddy (腾讯 WorkBuddy)

WorkBuddy installs the plugin — skills and MCP server — from a plugin marketplace:

1. **专家·技能·连接器 → 技能 → 套件 → +** (添加市场), enter `sellersheetai/sellersheet-skills` as 市场源, then **提交**.
2. Under **sellersheet-marketplace**, click **+** (安装) on **sellersheet-skills**.
3. **连接器 → 自定义连接器**: `sellersheet` shows "来自插件 sellersheet-skills" and 需要认证 — click **连接**, then **Allow** (允许) on the SellerSheet page that opens.

Above 80 enabled tools WorkBuddy shows 启用工具数量过多 — advice, not an error; click **知道了**. The repo root also doubles as a WorkBuddy connector package (`connector-meta.json`, `mcp.json`, `icon.svg`) built from the same skills. Bilingual walkthrough: [docs/install-workbuddy.md](./docs/install-workbuddy.md).

### OpenClaw

OpenClaw [accepts the Claude/Codex plugin layout as a compatible bundle](https://docs.openclaw.ai/tools/plugin) — the plugin delivers the skills; connect the MCP server via OpenClaw's own MCP config:

```bash
openclaw plugins install sellersheet-skills --marketplace https://github.com/sellersheetai/sellersheet-skills
openclaw mcp set sellersheet '{"url":"https://sellersheetai.com/mcp"}'
```

(OpenClaw's plugin-bundled MCP transport is stdio-only today, so the bundled remote server is listed but inert there — the `openclaw mcp set` line is what connects it.)

### Antigravity

Antigravity uses [its own plugin format](https://antigravity.google/docs/plugins) (a `plugin.json` manifest with `skills/` + `mcp_config.json`, placed under `~/.gemini/config/plugins/`), not the Claude layout — install the skills via `npx skills add sellersheetai/sellersheet-skills -a antigravity` and add the MCP server per [docs/setup-mcp.md](./docs/setup-mcp.md).

### Claude (claude.ai and the desktop app)

The plugin carries the skills and the MCP server. In claude.ai or the Claude desktop app:

1. **Customize → Plugins → Add → Add marketplace**, enter `sellersheetai/sellersheet-skills`.
2. Open **SellerSheet Skills** and select **Add**.
3. On the plugin's **Connectors** tab, add SellerSheet, select **Connect**, and click **Allow** on the SellerSheet page that opens (OAuth — no API key).

The plugin is saved to your Claude account, so Cowork and Claude Code get it too. Server only, by hand: **Customize → Connectors → Add custom connector** → URL `https://sellersheetai.com/mcp`, then **Connect**. Full guide: [docs/install-claude-desktop.md](./docs/install-claude-desktop.md).

### Cursor, Gemini & 50+ other agents — `npx skills` (recommended)

[`npx skills`](https://github.com/vercel-labs/skills) is the open cross-agent skill installer — one command, works across Cursor, Gemini CLI, Antigravity, Codex, and 50+ other coding agents.

```bash
npx skills add sellersheetai/sellersheet-skills            # install the full skill bundle
npx skills add sellersheetai/sellersheet-skills --list     # preview first
npx skills add sellersheetai/sellersheet-skills -a codex   # target a specific agent
npx skills add sellersheetai/sellersheet-skills -g         # user-level (global) instead of per-project
```

The skills ship as **one bundle, always installed together** — they cross-reference [`sellersheet-shared`](./plugin/skills/sellersheet-shared/SKILL.md) (common preflight, store-reference rules, response contract), so partial installs aren't supported.

Skills are a separate artifact from the MCP server — you still register the SellerSheet MCP server for your agent (see [docs/setup-mcp.md](./docs/setup-mcp.md)). Full guide: [docs/install-npx-skills.md](./docs/install-npx-skills.md).

### No Node.js? — `install.sh` fallback

```bash
git clone https://github.com/sellersheetai/sellersheet-skills.git   # once; read install.sh before you run it
bash sellersheet-skills/install.sh --target <agent>
```

Where `<agent>` is `gemini` or `antigravity`. (Claude, Claude Code, Codex, CodeBuddy Code and WorkBuddy users: use the plugin marketplace above instead — it has built-in updates.) The install script auto-detects the agent's skill directory; pass `--path <dir>` to override.

### Openclaw, Hermes, custom agents

```bash
git clone https://github.com/sellersheetai/sellersheet-skills.git   # once; read install.sh before you run it
bash sellersheet-skills/install.sh --target openclaw --path /your/openclaw/skills/dir
bash sellersheet-skills/install.sh --target hermes  --path /your/hermes/skills/dir
```

For any agent that scans a directory for skill folders (each containing a `SKILL.md`), point `--path` at that directory.

### Manual install (any platform)

```bash
git clone https://github.com/sellersheetai/sellersheet-skills.git
cp -r sellersheet-skills/plugin/skills/* <your-agent-skills-directory>/
```

## Update & auto-update

### Claude Code

`sellersheet-skills` ships as a git-based marketplace, so updates land whenever Claude Code refreshes the marketplace.

**Enable auto-update (recommended).** Third-party marketplaces do *not* auto-update by default — turn it on once and new releases install themselves:

- Run `/plugin`, open the **Marketplaces** tab, select **sellersheet-marketplace**, and choose **Enable auto-update**, **or**
- Add this to `~/.claude/settings.json`:

```json
{
  "extraKnownMarketplaces": {
    "sellersheet-marketplace": {
      "source": { "source": "github", "repo": "sellersheetai/sellersheet-skills" },
      "autoUpdate": true
    }
  }
}
```

With auto-update on, Claude Code refreshes the marketplace at startup and updates the plugin when a new version ships; you'll see a notification to run `/reload-plugins`.

**Update manually** at any time:

```
/plugin marketplace update sellersheet-marketplace
/plugin update sellersheet-skills
```

### Claude (claude.ai and the desktop app)

In **Customize → Plugins**, turn on **Sync automatically** for the marketplace, or select **Check for updates** to pull the latest now.

### CodeBuddy Code

Same plugin manager, same commands: `/plugin marketplace update sellersheet-marketplace` then `/plugin update sellersheet-skills`, or turn on auto-update under `/plugin` → **Marketplaces** → **sellersheet-marketplace** → **Enable auto-update**.

### Other agents

```bash
# Re-install at current latest
git -C sellersheet-skills pull || git clone https://github.com/sellersheetai/sellersheet-skills.git   # latest installer first
bash sellersheet-skills/install.sh --update

# Check installed vs latest without changing anything
bash sellersheet-skills/install.sh --check
```

Full mechanism: [docs/auto-update.md](./docs/auto-update.md).

## Version compatibility

| Plugin release | SellerSheet MCP minimum | Agent compatibility |
|---|---|---|
| v0.26.x | 2025-Q4 build | Claude Code 1.0+, Claude Desktop 0.10+, Codex CLI any, CodeBuddy Code 2.151+, Gemini CLI 0.5+, Antigravity any |

The plugin ships as one bundle — all skills release together at the plugin version. Each `SKILL.md` frontmatter `version:` mirrors `.claude-plugin/plugin.json`.

## Documentation

- [Install via `npx skills` (Codex, Cursor, Gemini & 50+ agents)](./docs/install-npx-skills.md)
- [Install on Claude Code](./docs/install-claude-code.md)
- [Install on Claude (claude.ai and the desktop app)](./docs/install-claude-desktop.md)
- [Install on Codex](./docs/install-codex.md)
- [Install on CodeBuddy Code · 腾讯云 CodeBuddy 安装指南](./docs/install-codebuddy.md)
- [Install on WorkBuddy · 腾讯 WorkBuddy 安装指南](./docs/install-workbuddy.md)
- [Install on Gemini CLI](./docs/install-gemini.md)
- [Install on Antigravity](./docs/install-antigravity.md)
- [Install on Openclaw / Hermes / generic agents](./docs/install-generic.md)
- [SellerSheet MCP setup](./docs/setup-mcp.md)
- [Auto-update](./docs/auto-update.md)

## Data sent

- **What is sent.** Each tool call sends the request that action needs — the operation
  (list, create, update, …), identifiers (store ref, ASIN, SKU, campaign/plan id), and the
  values you or the AI supply (a bid, a budget, an address, a spreadsheet/tab name) — from
  your agent to the hosted SellerSheet MCP server, which calls Amazon's SP-API / Ads API,
  noon's Partner API, and Google's Sheets/Drive APIs on your behalf.
- **What comes back.** Amazon's, noon's, or Google Sheets' response — orders, listings, ad
  performance rows, FBA plan state, generated images — written into your Google Sheet or
  returned to your agent for the AI to summarize. Nothing goes to a third party beyond
  Amazon, noon, Google, and, only for image/copy generation, the configured AI image/text
  provider.
- **Authorization and scope.** Every call runs under your own SellerSheet OAuth grant or
  API key, scoped to the stores you connected and the marketplaces you authorized (Ads
  calls additionally need Advertising authorized per store, under My Stores). A read-only
  key can read but not write; a restricted key only sees the stores it was scoped to.
- **What is never sent.** Your Amazon or Google password (SellerSheet uses OAuth — it never
  sees credentials), payment details, or data from a store you have not connected. The
  skill files themselves send nothing — they are instructions for your agent, not a data
  channel.
- **Full policy:** [sellersheetai.com/privacy-policy](https://sellersheetai.com/privacy-policy).

## Contributing

Issues and PRs welcome. Skills follow these conventions:

- **`SKILL.md` at root** with frontmatter (`name`, `description`, optional `version`).
- **`reference/`** for heavy detail (schemas, error tables, color palettes) — files referenced from `SKILL.md`.
- **`scripts/`** for copy-paste templates and verification routines.
- Examples should be **generic** — use `myStore-US` placeholders, not real store IDs; `SKU-ABC` not real seller SKUs; `B0ABCDEFGH` not real ASINs.
- Test against the latest SellerSheet MCP build before submitting.

## Support

- Issues: [github.com/sellersheetai/sellersheet-skills/issues](https://github.com/sellersheetai/sellersheet-skills/issues)
- Discussions: [github.com/sellersheetai/sellersheet-skills/discussions](https://github.com/sellersheetai/sellersheet-skills/discussions)
- Email: support@sellersheetai.com
- Privacy policy: [sellersheetai.com/privacy-policy](https://sellersheetai.com/privacy-policy)

## License

Apache-2.0 — see [LICENSE](./LICENSE).
