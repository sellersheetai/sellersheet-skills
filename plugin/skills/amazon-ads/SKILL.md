---
name: amazon-ads
description_zh: "亚马逊广告、广告活动、关键词、竞价、预算、否定词、AMC。"
description_en: "Use to manage Amazon Ads (SP, SB, SD): campaigns, ad groups, keywords, targets, bids, budgets, negatives,…"
author: SellerSheet AI
description: >-
  Use to manage Amazon Ads (SP, SB, SD): campaigns, ad groups, keywords, targets, bids, budgets, negatives, bulk create, exports, change history, invoices, AMC queries, Stream performance. Not FBA (fba-inbound); days before 2026-09-01 are ads-v3-archive. 中文：亚马逊广告、广告活动、关键词、竞价、预算、否定词、AMC。
version: 0.26.1
metadata: {apis: [ads.v1, ads.sp, ads.sb, ads.sd, ads.account, ads.reports, ads.amc], pattern: Gate}
---

# Amazon Ads — SellerSheet MCP Guide

This skill covers what individual tool docstrings cannot: cross-cutting conventions,
workflow sequences, and tool selection. Do NOT repeat body schemas or filter syntax
already documented in each tool's docstring.

**Bundled reference:** `reference/report-configs/` holds real Amazon Ads Reporting API v3
`createReport` request bodies (one per report type, with the full authoritative `columns`
list) for the offline-report path — see `reference/report-configs/README.md`.

**Unified v1 tools (PREFERRED for campaign management):** `ads_query_campaign`,
`ads_query_ad_group`, `ads_query_ad`, `ads_query_target`, `ads_query_ad_association` (each is the
read/query tool; every change is its own `ads_create_<entity>` / `ads_update_<entity>` /
`ads_delete_<entity>` tool,
e.g. `ads_update_target` for a bid change) — one common-model
surface for SP/SB/SD/ST/DSP over Amazon Ads API v1 (`/adsApi/v1/*`). Keywords,
product targets, and ALL negatives are a single `targets` resource (`negative` flag).
**Before composing a v1 create/update payload, read the live-verified gotchas in
`reference/ads-v1/README.md`.** Then take the fields from the tool's input schema. Some agents
(Codex among them) cut a large schema, so `body` shows no fields: in that case, or to see which
fields one ad product takes or requires, read that product's section of
`reference/ads-v1/<entity>.md`. Never guess a field.
The legacy per-product tools (`ads_sp_*`, `ads_sb_*`, `ads_sd_*`) remain for
surfaces v1 doesn't cover: portfolios, every recommendation endpoint, exports,
change history, brand metrics, budget rules / budget usage, and offline
reports. **Rule of thumb: entity CRUD (campaigns, ad groups, ads, targets
incl. keywords + negatives) goes through v1; everything else is legacy by
necessity, not preference.** `ads_sp_bulk_create` is v1 too — it orchestrates
the v1 creates server-side (campaign → ad group → targets → ads, ids chained,
per-step results).

---

## Tier 1: Concepts

### 1. Getting Started

Run the standard preflight, store-reference rules and response contract (relay
`notification.message` and `human_action`) in
[`sellersheet-shared`](../sellersheet-shared/SKILL.md) first. Ads-specific delta:
**every ads tool requires BOTH `store` (in `<name>-<countryCode>` format) and
`countryCode`** (e.g. `store="myStore-US"`, `countryCode="US"`) — a bare store name
is rejected with "Store name '…' is ambiguous" because each marketplace is a
different ad profile. `get_user_context` also returns the workspace config
(spreadsheet ID + Drive folder ID) the recipes below write to.
**Any `adProduct` (or `adProductFilter`) argument takes Amazon's full enum
value** — `SPONSORED_PRODUCTS` | `SPONSORED_BRANDS` | `SPONSORED_DISPLAY` —
never the shorthand `SP` / `SB` / `SD` this skill uses in prose; Amazon rejects
the shorthand.

No spreadsheet ID / folder ID, or the sheet and Drive tools cannot open them?
Follow the workspace row in `sellersheet-shared` → Troubleshooting.

### 2. Sheet as Audit Surface

- **Before mutations** (create/update/delete): write intent to sheet with `write_sheet`
- **After every tool call**: write `data.result` to sheet with `write_sheet`
- **Before reading live state**: check sheet first with `read_sheet` to skip redundant API calls

**Two kinds of "yes" — approve vs. commit.** Every write in this skill falls into one of two
buckets. **Autopilot is a MODE the seller declares explicitly** — "do it end to end", "don't
ask me", "run on autopilot", or an equivalent phrase in their own words (mirrors
`fba-inbound`'s rule: intake line 14 there is "yes only if the user said, in their own words,
to complete it end to end"). An imperative sentence ALONE is interactive, even a fully
detailed one — "Create a campaign called X for $50/day starting tomorrow" names what to build,
it does not declare a mode. Default is interactive; autopilot is opt-in per conversation.

- **Approve** — creating or updating something reversible (a campaign, ad group, target, bid,
  budget, budget rule, portfolio): interactive (the default, and what a bare imperative
  request gets) — show the draft (what will change, from what to what) and end by asking,
  e.g. "Does this look right — reply approve to create it?"; wait for the reply. Autopilot
  (declared) — proceed only when the user's own instruction already covers this specific
  change — never invent a change autopilot wasn't asked for.
- **Commit** — deleting, archiving, or otherwise ending something (a campaign, ad group,
  target, budget rule association, negative): interactive (the default, and what a bare
  imperative request gets) — restate exactly what will be removed, then end that message with
  a literal question asking the user to confirm — e.g. "Delete campaign X — are you sure?" —
  never a bare instruction like "reply CONFIRM" with no question in the message. Wait for the
  reply to be the literal word `CONFIRM`. Autopilot (declared) — proceed only when the user's
  own instruction already explicitly named THIS destructive action and its target (e.g.
  "delete campaign X"); a bare "do the whole thing" authorizes creates and updates within the
  stated scope but never an irreversible removal by itself — drop back to asking (as in
  interactive) when it doesn't.
- **Spend-bearing** calls (a budget increase, a budget rule that raises spend) state the
  amount or the % increase before the call in interactive mode, and report it after the call
  on autopilot — never silently.

### 3. Performance Data Paths

| Situation | Tool |
|---|---|
| All analysis, optimization, daily ops — default | `query_report_data` on the Marketing Stream views `v_ads_*` and tables `rpt_ads_*` |
| Last 1-2 days — may be incomplete | Warn user: Amazon attribution not yet finalized |
| Need columns/dimensions not in synced tables, OK to wait hours | `ads_create_async_report` + `ads_get_async_report` |

**Ads performance from 2026-09-01: the Stream tables and views; before 2026-09-01: see
ads-v3-archive (until 2026-12-31). Never add the two; split a range at 2026-09-01.**

**`query_report_data` is the default.** The offline report path (`ads_create_async_report`)
takes 30 minutes to several hours — only use it when synced tables genuinely cannot
serve the need. `report-data` owns the table guide, the query semantics and the recipes
(campaign trend, search terms, placement, advertised and purchased products, dayparting).

**The Stream model** (Amazon Marketing Stream, pushed hourly):

- One model for SP, SB, SD and Sponsored Television: `ad_product` is `'Sponsored Products'`,
  `'Sponsored Brands'` or `'Sponsored Display'`.
- Rows are disjoint: always sum them (`aggregations`, `op: sum`); one row is never a total.
- Ratios are computed, never stored. Spend is `total_cost`; ACOS = total_cost / sales,
  ROAS = sales / total_cost, from the sums.
- `purchases` and `sales` follow `attribution_window_days`: 7 days for a seller's Sponsored
  Products, 14 for Sponsored Brands and Sponsored Display. No 1-day or 30-day columns exist.
- Amazon restates conversions for 70 days, so the latest days keep growing.
- `(Other)` search terms are the terms Amazon does not name (its reporting threshold): in SP
  impressions only, in SB also spend and sales. Keep them in totals, out of term lists.

**Fact tables are not a campaign inventory.** A campaign with no delivery in the window has
no row in a fact table. For the list of campaigns use `rpt_ads_campaigns`
(every campaign as of the daily read, archived ones included; `rpt_ads_ad_groups`,
`rpt_ads_targets`, `rpt_ads_ads` likewise), or the live `ads_query_campaign` (v1, all
products in one call via `adProductFilter`) for this minute's state. Give every cost or
performance query a date filter: `report_date: "latest"` pins to the newest **single** day,
often a partial one.

### 4. Ad Type Hierarchy

```
Campaign → Ad Group → Keywords / Targets → Product Ads
```

- **SP and SB**: full hierarchy
- **SD**: `Campaign → Ad Group → Targets + Product Ads`

Resolve IDs top-down before creating child entities — `ads_query_campaign` /
`ads_query_ad_group` to get IDs.

### 5. Campaign & Ad Group Naming Convention

`<Country>_<ProductLine>_<AdType>_<Targeting>_<SKU>`, e.g. `AU_MattressProtector_SP_AUTO_MYSKU-001`; an ad group is
`<CampaignName>_<Role>` (`_Main` when there is one). Read `reference/naming.md` before creating either: the codes,
the rules and the name collision check.

### 6. Budget Rule Naming Convention

`BR_<Country>_<SCH|PERF>_<Trigger>_P<Pct>_<Window>`. Amazon has no rule delete, so name it right the first time:
`reference/naming.md`.

### 7. Budget Autonomy Boundaries

Applies on top of the global sheet-approval convention (§2):

- **Read freely, then report** — usage polling, recommendations, rule
  list/get/list_for_campaign, registry reconciliation: no approval needed;
  nothing changes on Amazon.
- **Every mutation waits for the sheet** — base-budget edits, portfolio caps,
  rule create/update/associate, and pause/disassociate of rules the agent
  created: write the intent row (`approval=PENDING`) with before/after values
  and evidence to `Budget Change Log`, relay `human_action`, and do not call
  the mutating tool until the operator approves.
- **Never touch rules you don't own** — a rule found on Amazon that is not in
  the registry (`created_by` console/unknown) may be a load-bearing manual
  control: flag it, propose, let the operator act.
- **`Budget Caps` is the operator's envelope** — max budget, max single
  increase %, max stacked rule %, target ACOS per scope. Discuss and set it
  WITH the operator on first budget engagement; any proposal exceeding a cap is
  flagged, never applied; an absent cap row is never an approval.

---

## Tier 2: Workflow Recipes

### A. Account Health Check

1. `query_report_data` on `v_ads_campaign_daily` — a trailing-N-day date filter, grouped by
   `ad_product`, `campaign_id`, `campaign_name`, summing `total_cost`, `sales`, `purchases`,
   `clicks`, `impressions`; sort by the spend alias desc (the `report-data` campaign trend
   recipe without the week bucket). Every ad product in one query.
2. ACoS = spend / sales * 100 from the sums, per campaign and per `ad_product`
3. Flag campaigns with ACoS above target or zero sales
4. Write summary to sheet

### B. Find Wasted Spend

1. `query_report_data` on `v_ads_search_term_daily` — the `report-data` negative-candidate
   recipe: summed clicks `gte` N and summed orders `eq` 0 in `having`, `(Other)` filtered out,
   the last attribution window left out
2. The same `having` on `v_ads_target_daily`, grouped by `target_id`, `keyword_text`,
   `match_type`, `expression` — keywords, product targets and SB themes of every ad product
3. Drop the candidates already negated: `ads_query_target` with `negativeFilter {include: [true]}`
   and `keywordFilter {include: [<terms>], queryTermMatchType: EXACT_MATCH}` (up to 100 terms a
   call), narrowed by `campaignIdFilter` or `adGroupIdFilter` when the waste is that scope's
4. Write waste list to sheet → propose negatives to user

### C. Bid Optimization

1. `query_report_data` on `v_ads_target_daily` — group by `ad_product`, `target_id`,
   `keyword_text`, `match_type`, `bid`, `target_state`; sum `total_cost`, `sales`, `clicks`
2. Calculate ACoS per target from the sums; compare to target
3. Resolve each keyword's `targetId`: `ads_query_target` (v1) with
   `adProductFilter` + `keywordFilter` (keywords ARE targets in v1)
4. Over-target: write bid-down intent to sheet; under-target with good volume:
   write bid-up intent → `ads_update_target`, items
   `{targetId, bid: {bid: <amount>}}`, or `ads_update_target_bid` for one target
5. Same v1 tool covers SB keywords and SD targets (change `adProductFilter`)

### D. Launch New Campaign (Bulk SP)

1. `ads_get_ranked_keyword_recommendation` — ranked keywords for target ASINs
   (product-target ideas: `ads_sp_get_product_recommendations` /
   `ads_get_category_recommendations_for_asins` + `ads_get_refinements_for_category`)
2. `ads_get_theme_based_bid_recommendation_for_ad_group_v1` — suggested bids for selected keywords/targets;
   starting daily budget from `ads_get_budget_recommendation`
3. Write full campaign spec to sheet for user review
4. `ads_sp_bulk_create` — the whole structure in one call on the unified v1
   API: campaign + ad groups + product ads + targets. **The spec is
   v1-native**: every target item is `{targetType, targetDetails, bid?,
   state?}` with `targetDetails` exactly as `ads_query_target` takes them
   (keywords are `KEYWORD` targets; negatives are `negativeTargets` lists;
   campaign-level negatives sit on the spec root). The request is strictly
   validated and preflighted (name collisions, ASIN→SKU) BEFORE anything is
   created — a bad payload is rejected whole with a field path, never
   part-created. Ids are chained server-side with per-step results per
   campaign (`SUCCESS`/`PARTIAL`/`ERROR`).
5. Write returned campaignId + adGroupIds to sheet. A `PARTIAL` row is
   resumed by re-calling with that row's `campaignId` (and each created
   `adGroupId` with its `defaultBid`) — creation is skipped for anything
   carrying an id and only missing children are created. Building
   entity-by-entity instead? `ads_create_campaign` → `ads_create_ad_group` →
   `ads_create_target` → `ads_create_ad`, reading `reference/ads-v1/README.md` first — SP creates
   require `marketplaceScope`/`marketplaces`/`startDateTime`, budget nests as
   `budgetValue.monetaryBudgetValue.monetaryBudget.value`, and an SP ad group
   cannot mix keyword and product targets

### E. Negative Keyword Mining

1. `query_report_data` on `v_ads_search_term_daily` — the `report-data` negative-candidate
   recipe (grouped by campaign, ad group and term)
2. Review candidates with user
3. Write negatives intent to sheet
4. Create negatives with `ads_create_target` (v1): items carry
   `negative: true` + `keywordTarget {keyword, matchType}`; scope with
   `adGroupId` (ad-group negative) or `campaignId` alone (campaign negative —
   blocks all ad groups). One tool for SP and SB; audit existing negatives
   first with `ads_query_target` + `negativeFilter {include: [true]}`. Read
   `reference/ads-v1/README.md` before composing.

### F. Budget Management

Read `reference/budget-management.md` (the recipes) and `reference/budget-rules.md` (payloads, statuses, guardrails)
before any budget work:

| Sub-recipe | When |
|---|---|
| F1 Pacing & budget changes | A campaign runs out of budget, or a budget should change |
| F2 Event rule lifecycle | Prime Day, BFCM and other events, from 14 days before |
| F3 Performance rules | A proven winner should scale on ACOS or ROAS |
| F4 Rule audit & reconciliation | Monthly, and after every event |

### G. On-Demand Offline Report

_Only when synced tables cannot serve the need (DSP, Sponsored TV, gross-and-invalid
traffic, placement breakdowns, or a column set the `rpt_*` tables don't carry)._

1. Confirm with user: this will take **30 minutes to several hours**
2. Build the report body from a ready-made template in
   **`reference/report-configs/`** — one JSON file per report type with the exact
   `reportTypeId`, `groupBy`, `timeUnit`, `filters`, and full `columns` list. See
   `reference/report-configs/README.md` for the lookup table (SP, SB, SD, Sponsored TV,
   DSP). Copy the `configuration`, trim `columns` to what you need, set your own `name` /
   `startDate` / `endDate`. The `ads_create_async_report` docstring only documents SP types —
   the reference folder is the authoritative full catalog.
3. `ads_create_async_report` → write `data.reportId` to sheet immediately (do not lose it)
4. Notify user the report is in progress — do not block waiting
5. When user returns: `ads_get_async_report` → if `COMPLETED`, write `data.report` rows to sheet and summarize; if still `IN_PROGRESS`, check again later

**`timeUnit` rule:** `DAILY` reports must include a `date` column (NOT
`startDate`/`endDate`); `SUMMARY` reports must include `startDate`/`endDate` (NOT `date`).
The bundled templates were corrected against live Amazon validation (2026-06-30) and
pair these correctly — don't re-add the wrong one. Filters are **groupBy-specific**:
if Amazon 400s `"filters includes fields …"`, drop the offending field.

**Throttling:** Amazon throttles `createReport` hard (429 `Throttled`), separate from
the SellerSheet rate limit. Submit reports **one at a time, a few seconds apart**, and
back off on 429 — never fan out a batch of `ads_create_async_report` calls.

### H. Bulk Entity Export (Snapshot of Live Structure)

Use when you need a full snapshot of campaign structure — IDs, states, budgets, bid strategies — without pagination limits. Faster than listing entity by entity.

1. Fire all 4 in parallel: `ads_campaign_export`, `ads_ad_group_export`, `ads_target_export`, `ads_ad_export`
   - Body: `{"adProductFilter": ["SPONSORED_BRANDS","SPONSORED_DISPLAY","SPONSORED_PRODUCTS"], "stateFilter": ["ENABLED","PAUSED"]}`
2. Poll all 4 in parallel with `ads_get_export` using the returned `exportId` + correct `typeExport`
   - `ads_campaign_export` → `typeExport: "campaigns"` · `ads_ad_group_export` → `"adGroups"` · `ads_target_export` → `"targets"` · `ads_ad_export` → `"ads"`
3. When `status=COMPLETED`, `data.result.exportData` is auto-downloaded — no extra step
4. Write each export to its own sheet tab for analysis

**When to use export vs. list:**
- Export: full account snapshot, cross-campaign analysis, audit, or when you need all entities without 500-item pagination
- List: targeted operations on a specific campaign/ad group (create, update, delete)

### I. Change History Audit

1. List the entities to audit first (`ads_query_campaign`, `ads_query_ad_group`, `ads_query_target`, …) — the history call needs their ids.
2. `ads_get_history` — body: `{"fromDate": <ms>, "toDate": <ms>, "eventTypes": {"CAMPAIGN": {"eventTypeIds": ["<campaignId>", …]}, "TARGET": {"eventTypeIds": ["<targetId>", …]}}}`
   - `eventTypes` is an object keyed by entity type; **every entry needs `eventTypeIds`, the ids of the entities to audit**. Without them Amazon answers 0 events (not an error), so the server refuses the call before it is made.
   - Dates are millisecond Unix timestamps (13 digits); range must be within last 90 days
   - Pages by `pageOffset` (0-based) + `count`; there is no `nextToken` on this call
3. Write history to sheet; filter for unexpected state changes or bid changes
4. Cross-reference with `v_ads_campaign_daily` performance to correlate changes with metrics

For changes older than 90 days, or across every entity at once, `rpt_ads_entity_changes` holds
one row per changed field (name, state, budget, bid, …) with old and new value, as SellerSheet's
daily read saw it: several edits in one day show as one change.

### J. Campaign Optimization Recommendations

1. `ads_list_recommendations` → Amazon-generated recommendations (budget, bid, targeting)
2. Review `data.result.items` with user — each item has `type` and proposed change
3. For accepted recommendations: `ads_apply_recommendations`
4. Write applied recommendation IDs to sheet for audit

**Note:** This is NOT keyword suggestions. For keyword suggestions use `ads_get_ranked_keyword_recommendation`.

### K. Amazon Marketing Cloud (AMC) — what the reports cannot answer

New-to-brand by campaign, impressions per shopper, campaigns that reach the same shoppers,
orders by hour, add-to-cart by search term. Read `reference/amc.md` first: what is already
synced, the terms step, the privacy floor.

1. Once per store and Ads country: `ads_amc_turn_on` — **ask the seller first** (it creates an
   AMC instance Amazon cannot delete). Refused with `amc_terms_not_accepted`: only the seller
   can accept; `reference/amc.md` has the step to pass on.
2. `list_amc_templates`: the answer may already be synced. Read its `rpt_amc_*` table with
   `query_report_data`.
3. Not synced: `ads_get_data_source` for each table → `ads_create_workflow_execution` (a new
   query with `dry_run=true` first) → `ads_get_workflow_execution` until `SUCCEEDED` →
   `ads_get_workflow_execution_download_urls`.
4. Group by campaign or theme for a small advertiser: per-search-term rows mostly come back
   with the term hidden (`data.hidden_rows`).

---

## Tier 3: Tool Reference

Load a tool by its exact name; its description and input schema hold the fields. `reference/tools.md` has every
tool by area with the gotchas no schema states. The usual choice:

| Task | Tools |
|---|---|
| Read live entities | `ads_query_campaign` · `ads_query_ad_group` · `ads_query_ad` · `ads_query_target` |
| Change one budget, state or bid | `ads_update_campaign_budget` · `ads_update_campaign_state` · `ads_update_target_bid` |
| Build an SP campaign in one call | `ads_sp_bulk_create` |
| Create or change anything else | `ads_create_<entity>` · `ads_update_<entity>` · `ads_delete_<entity>` (archives) |
| Keyword and bid ideas | `ads_get_ranked_keyword_recommendation` · `ads_get_theme_based_bid_recommendation_for_ad_group_v1` |
| Performance | `query_report_data` on `v_ads_*` (the `report-data` skill) |
| Whole-account snapshot | `ads_campaign_export` and its siblings, then `ads_get_export` |
| Accounts, invoices, stores, AMC, budget rules | `reference/tools.md` |

Every v1 write answers `{success[], partialSuccess[], error[]}` even when everything failed: always read `error[]`.
