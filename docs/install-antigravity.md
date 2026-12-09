# Install on Antigravity

> **Recommended:** the quickest install is [`npx skills`](./install-npx-skills.md) — `npx skills add sellersheetai/sellersheet-skills -a antigravity`, one command across 50+ agents. The `install.sh` steps below are the no-Node fallback.

## Prerequisites

- Antigravity agent runtime installed
- SellerSheet API key from [sellersheetai.com/settings/api](https://sellersheetai.com/settings/api) (**Settings → API & MCP**) → **Create key**

## Step 1: Add the MCP server

SellerSheet MCP is a hosted remote server — nothing to install locally. Antigravity (IDE + CLI) shares one config at `~/.gemini/antigravity/mcp_config.json` — paste via "… menu → MCP Servers → Manage MCP Servers → View raw config". Note Antigravity uses `serverUrl`, not `url`:

```json
{
  "mcpServers": {
    "sellersheet": {
      "serverUrl": "https://sellersheetai.com/mcp",
      "headers": { "Authorization": "Bearer YOUR_API_KEY" }
    }
  }
}
```

## Step 2: Install the skills

```bash
git clone https://github.com/sellersheetai/sellersheet-skills.git   # once; read install.sh before you run it
bash sellersheet-skills/install.sh --target antigravity
```

This copies skills to `~/.antigravity/skills/`.

If Antigravity uses a different path, override:

```bash
bash sellersheet-skills/install.sh --target antigravity --path /your/path
```

## Step 3: Restart Antigravity

Restart the agent runtime to pick up the new skills.

## Verify

Trigger any sellersheet skill via a natural-language phrase ("build me an operator dashboard for myStore-US"). The agent should load the relevant skill from the installed directory.

## Update

```bash
git -C sellersheet-skills pull || git clone https://github.com/sellersheetai/sellersheet-skills.git   # latest installer first
bash sellersheet-skills/install.sh --target antigravity --update
```

## Notes

Antigravity is a newer agent platform — its skill discovery mechanism may evolve. If the default path isn't where your install scans, pass `--path <correct/path>` to the installer. The skill format (`SKILL.md` + `reference/` + `scripts/`) is portable across any agent that reads markdown skill files.
