---
name: sellersheet-api-dev
description_zh: "用 SellerSheet API 密钥写脚本、看板、审批页、同步程序。"
description_en: "Use to build your own script, dashboard, approval page or sync service on the SellerSheet Tool API with an…"
author: SellerSheet AI
description: >-
  Use to build your own script, dashboard, approval page or sync service on the SellerSheet Tool API with an API key: key setup, one client module, paging, limits, safe writes, starter projects. Not for using tools in chat (the domain skills). 中文：用 SellerSheet API 密钥写脚本、看板、审批页、同步程序。
version: 0.25.0
metadata: {apis: [tool_api, data], pattern: Pipeline}
---

# sellersheet-api-dev — build on the SellerSheet Tool API

Every SellerSheet MCP tool is also an HTTP operation: same name, same arguments, same result.
Use this skill when the user wants code of their own — a script, a dashboard, an approval page,
a nightly sync — that calls SellerSheet without a chat in between.

| | |
|---|---|
| Call | `POST https://api.sellersheetai.com/api/v1/tools/{tool}` · JSON body = the tool's arguments |
| Auth | `Authorization: Bearer $SELLERSHEET_API_KEY` — an **API key**, not an MCP key |
| Catalog (no key) | `GET /api/v1/tools` (`?toolset=amazon_sp\|amazon_ads\|noon\|google_workspace\|sellersheet`), `GET /api/v1/tools/{tool}` (`input_schema`), `GET /api/v1/openapi.json`, `GET /api/v1/docs`, `GET /api/v1/guide.md` |
| Result | `{notification, data, human_action}` with the real HTTP status |

Always call `https://api.sellersheetai.com/api/v1` directly (the `servers` entry of
`openapi.json`), never through another SellerSheet hostname.

## 1. Preflight

1. **The organization is on the Enterprise plan.** The API is an Enterprise feature. On any other
   plan a key cannot be created, and an existing key answers `402` `tool_api_not_in_plan` on every
   call. Relay `notification.message` and `human_action`; do not retry.
2. **An API key exists.** The user creates it at [sellersheetai.com/settings/api](https://sellersheetai.com/settings/api)
   (**Settings → API & MCP → API keys → Create key** · 设置 → API 与 MCP → 创建密钥). Keys start with
   `sk-api-` (older keys `ssa_`). An MCP key (`sk-mcp-`) is refused with `401` `wrong_key_kind`.
   One active API key per organization; scope is chosen at creation: **Open** (every store the
   user reaches) or **Restricted** (chosen stores and marketplaces), Seller read or read + write,
   Ads none / read / read + write. A read-only key gets `403` on a write tool.
3. **The key lives in the environment, never in code.** Save it once as `SELLERSHEET_API_KEY` —
   the shell, or a `.env` next to the code that is listed in `.gitignore`. If the user pastes the
   key in chat you may write that one line to `.env`; never put it in source, a commit, a log, or
   your reply.
4. **Explore first if SellerSheet MCP is connected** — run the shared preflight in
   [`sellersheet-shared`](../sellersheet-shared/SKILL.md), then call the exact tools the code will
   call, on the user's store, and keep each real response (sanitized) as a test fixture. No MCP:
   read the schema with `GET /api/v1/tools/{tool}` and make the first real call from the code.

## 2. Build

1. **Pin the job in one sentence**: what is read, what is written, how often, who presses which
   button. Pick the source per read:
   - **History and totals → the warehouse.** `query_report_data` over the synced `rpt_*` tables
     (`get_table_schema` first for column names) answers "orders by month", "inventory last week" in
     one call and spends none of Amazon's rate limits. The `report-data` skill documents the tables.
   - **Current state of one thing or a few → the live tool** (`fbaInventory_getInventorySummaries`
     for up to 50 SKUs, `listings_getListingsItem`, `orders_searchOrders` …). A tool's description
     says when to use the warehouse instead; never page a live tool through the whole catalog.
   - Warehouse filters: `eq`, `neq`, `gt`, `lt`, `gte`, `lte`, `contains`, `in` (a list),
     `not_null`, `is_null`; dates come back in the zone `data.time_zone` names.
2. **Read each tool's contract** from `GET /api/v1/tools/{tool}`: send exactly the properties of
   `input_schema`, with their types and allowed values. **An argument name the schema does not list
   is ignored, not refused** — a typo silently drops a filter or a page size. Validate against the
   schema in a test, or generate types from `openapi.json`.
3. **Store refs.** Call `get_user_context` once; pass one of its `store_refs` (`myStore-US`)
   verbatim as `store`. Never build a ref by hand and never pass a country code separately.
4. **One client module** owns the base URL, the key, the status handling, pacing and paging — every
   other file calls it. Python and TypeScript versions: [reference/client.md](reference/client.md).
5. **Paging is your loop.** A list tool returns one page and a token in `data` (`nextToken`); call
   again with the same arguments plus the token (`next_token` or `pagination_token`, as the schema
   names it). No token = last page. Warehouse pages use `limit` + `offset` (`data.next_offset`).
6. **Writes happen because a person pressed a button.** Each tool's `access` in the catalog is
   `read`, `write` or `destructive`. Show what will be sent before a `write`; ask for an explicit
   confirm before a `destructive` one. Never call a write tool in a loop the user did not see.
7. **Starter projects** — a sales dashboard, a restock monitor, an incremental order sync:
   [reference/starters.md](reference/starters.md).

## 3. Status codes — branch on these, then on `error_code`

| Status | Meaning | The code does |
|---|---|---|
| 200 | the call ran; `notification.type` says how it ended | use `data` |
| 400 | bad input or Amazon refused it (`error_code`, Amazon's `errors[]`) | fix the arguments; never retry as is |
| 401 | key missing, invalid, disabled, or an MCP key | stop; the user needs a valid API key |
| 402 | `tool_api_not_in_plan` (plan) or `insufficient_credits` (a paid tool) | stop; relay `human_action` |
| 403 | the key's scope does not allow it (store, marketplace, write) | stop; widen the key or use another |
| 404 | unknown tool; a renamed tool's message names the new name | update the name |
| 429 | a plan window (`rate_limit_exceeded`, `concurrency_limit_exceeded`) or Amazon's quota | wait `Retry-After` seconds, then retry once |
| 503 | Amazon, noon or SellerSheet could not answer | wait `Retry-After`, retry with backoff |

A 4xx means nothing was carried out. Log `X-Request-Id` with every failure: it identifies the call
for support. Show `notification.message` to the person; it is the sentence written for them.

## 4. Limits

API calls count against the organization's plan windows **together with its MCP calls**. On
Enterprise: 80 calls a minute, 800 an hour, 4,000 a day, at most 13 in any 10 seconds, and 4 in
flight at once. The edge also refuses more than 13 calls in 10 seconds from one address.
So: run calls one after another (at most 4 at once), cache answers that do not change within a run
(store refs, schemas, the catalog), read history from the warehouse, and honour every `Retry-After`.
Never retry in a tight loop.

## 5. Browser pages

`/api/v1/*` accepts any origin (CORS) with the `Authorization` and `Content-Type` headers and no
cookies. Ask for the key when the page opens and keep it in `sessionStorage` as
`SELLERSHEET_API_KEY` — never in the HTML, never in a page that is shared or published. A page
hosted inside an AI client may be blocked from calling other hosts: run it as a local file, on
localhost, or on the user's own host.

## 6. Verify before handing over

- One read call per tool the code uses, on the user's store: status 200 and the fields the code reads.
- Live failure paths that cost nothing: a wrong key (401), a bad argument (400). Test `429` / `503`
  and `Retry-After` offline with a fixture; never flood the API to provoke one.
- A write tool only on the user's explicit go, with what was sent shown back to them.
- `grep` the project for the key: it appears only in `.env` (ignored) or the environment.
