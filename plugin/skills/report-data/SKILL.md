---
name: report-data
description_zh: "报告数据、库存、订单、结算、搜索词、报告同步。"
description_en: "Use to query the synced rpt_* warehouse (inventory, orders, returns, settlements, listings, Ads Stream…"
author: SellerSheet AI
description: >-
  Use to query the synced rpt_* warehouse (inventory, orders, returns, settlements, listings, Ads Stream rpt_ads_*/v_ads_*) or run on-demand report mechanics: sync schedules, request, poll, download. Not noon (noon-report-data); a report's field schema is in amazon-report/data-kiosk. 中文：报告数据、库存、订单、结算、搜索词、报告同步。
version: 0.26.1
metadata: {apis: [data, sp_api_reports], pattern: Pipeline}
---

# Report Data

## Prerequisites

Run the standard preflight in [`sellersheet-shared`](../sellersheet-shared/SKILL.md) (installed alongside this skill): `get_user_context` succeeds → version check via `data.skills_catalog` → `data.canUseMcp` is true. **Extra auth for this skill:** Ads tables (`rpt_ads_*`, `v_ads_*`) need Amazon Advertising profile access; on-demand Brand Analytics reports need Brand Registry.

---

## When To Use

Use this skill when the user asks for:
- Inventory levels, stranded stock, restock needs, storage fees, or fee previews
- Orders, returns, removals, reimbursements, or settlements
- Seller feedback or Brand Analytics search term / market basket / repeat purchase data (Brand Analytics is on-demand only — no synced table)
- Listing status, images, or catalog state
- Schema-aware querying of any synced report table
- On-demand report creation, polling, or raw document download

## Two Paths

| Path | Use For | Tools |
|------|---------|-------|
| **Cron sync (primary)** | Recurring daily/weekly data — query without hitting Amazon | `query_report_data`, `list_report_syncs` |
| **Manual flow** | On-demand fresh report you download and process yourself; report type not in cron system | `reports_createReport`, `reports_getReport`, `reports_getReports` |

**AI permissions:** Query and observe only. **Never call `enable_report_sync`, `trigger_report_sync`, or `disable_report_sync`** — those are admin operations managed server-side.

---

## Path 1: Cron Sync (primary)

Reports sync automatically on schedule and are stored in PostgreSQL `rpt_*` tables. AI queries without hitting Amazon.

**Table names ARE the Amazon report types** (`rpt_` + `report_type` lowercased), so a table you meet in Amazon's docs is the table you query. Old names (`rpt_listings_snapshot`, `rpt_restock_recommendations`, `rpt_account_health`, …) still work as **read-only compat views** — prefer the canonical names. A handful of tables deliberately keep non-Amazon names; see [Deliberate naming exceptions](#deliberate-naming-exceptions).

### Workflow

1. Read `_meta.json` in this skill's folder (next to this `SKILL.md`).
2. Pick the table that matches the user request.
3. Read `reference/<table>.json` in this skill's folder for exact column names.
4. Check last sync time, then query data.
5. If no data, tell the user the sync hasn't run yet — do NOT enable or trigger it.

### Step 1: Check last sync time

```
list_report_syncs(store='myStore-AE')
# Returns: is_enabled, last_run_at, next_run_time, consecutive_failures, disabled_reason,
#          disabled_marketplaces per report type
# If stale or consecutive_failures > 0, inform the user — do NOT try to fix it
```

#### Interpreting `disabled_reason` (post-2026-05-07)

| disabled_reason | What it means | What to tell the user |
|---|---|---|
| `null` + `is_enabled=true` | Healthy — running on schedule | nothing |
| `auth_revoked` | Amazon rejected the store's authorization | **User must re-authorize the store** before any `rpt_*` data refreshes. Re-authorizing clears this. |
| `auto_disabled:<category>` | Too many failures in a row of one kind (the category names it); the sync backed off | Mention the schedule is paused; support will look at it |
| `amazon_refused` | Amazon refuses this report for this account / marketplace | Permanent unless Amazon's eligibility changes — don't ask for retries |
| `no_brand_registry` | The report needs Brand Registry, which this account lacks | Enrol in Brand Registry to get this report |
| `unsupported` | Report type genuinely unavailable for this account (e.g. seller reports on a vendor account) | Permanent — will not run. Don't ask for a retry. |
| `backfill_complete` | A one-shot history backfill finished | Nothing — the regular schedule carries on |
| `superseded_by_stream` | This retired v3 Ads report no longer runs: Marketing Stream replaced it | Nothing to fix, and not a failure. Ads performance comes from the Stream tables and views (below) |
| `retired` | This sync was retired on purpose and no longer runs (the Ads negative keyword and target lists) | Nothing to fix. Read negatives live with `ads_query_target` or `ads_target_export` (the `amazon-ads` skill) |
| `paused_by_parent` | Every marketplace of the store is inactive on the plan | Upgrade, or free a slot under My Stores → Edit Marketplaces |
| `pending_delete` / `force_cancelled_by_delete` | The store is being removed | Nothing to fix |
| `scheduler_tick_error:<exception>` | The scheduler hit an internal error on this schedule | Mention it; support will look at it |
| `consecutive_failures` | Legacy rows only — the older form of `auto_disabled:<category>` | Same as `auto_disabled` |

If `disabled_reason='auth_revoked'`, the data in `rpt_*` tables will be **stale from the moment of revocation**. Always cite the staleness explicitly: "Last successful sync was YYYY-MM-DD; the auth has since been revoked, so anything since then is missing."

#### Interpreting `disabled_marketplaces` (post-2026-05-07)

For per-mkt schedules, `disabled_marketplaces` is a `text[]` like `['MX', 'BR']`. The scheduler skips listed marketplaces but runs the rest. When you query a `rpt_*` table for a store with disabled marketplaces, those marketplaces will return **zero rows** indefinitely (until ops clears the array). If a `query_report_data` for a specific marketplace returns nothing on a multi-mkt store, check `list_report_syncs` for that mkt being in `disabled_marketplaces` before reporting "no data".

### Step 2: Query the synced data

```json
{
  "store": "myStore-AE",
  "tables": ["rpt_get_afn_inventory_data"],
  "columns": ["rpt_get_afn_inventory_data.seller_sku", "rpt_get_afn_inventory_data.quantity_available"],
  "filters": [],
  "order_by": [{"column": "rpt_get_afn_inventory_data.seller_sku", "dir": "asc"}],
  "limit": 100,
  "report_date": "latest"
}
```

Filter operators: `eq` `neq` `gt` `lt` `gte` `lte` `contains` `in` `not_null` `is_null`

Spec keys are strict: an unknown key in a filter / order_by / aggregation entry
returns a 400 naming the bad key — nothing is silently dropped. `order_by`
accepts `dir` or `direction` (`asc`|`desc`); `desc` sorts NULLs **last**, so
rankings never lead with NULL rows.

### Multi-marketplace stores — pick a marketplace via `store_name-country_code`

The `store` argument follows the shared store-reference rules ([`sellersheet-shared`](../sellersheet-shared/SKILL.md)). For a multi-marketplace store, the marketplace you pick in the suffix determines the auto-injected filter per table:

```
query_report_data(store='myStore-US', tables=['rpt_orders'], ...)
# auto-injects: rpt_orders.sales_channel = 'Amazon.com'

query_report_data(store='myStore-US', tables=['rpt_get_merchant_listings_all_data'], ...)
# auto-injects: rpt_get_merchant_listings_all_data.country_code = 'US'

query_report_data(store='myStore-US', tables=['v_ads_campaign_daily'], ...)
# auto-injects: v_ads_campaign_daily.profile_id = <ads profile_id for US>
```

#### Ads tables are daily performance rows, not a campaign inventory

The Ads performance tables and views ([below](#amazon-ads-marketing-stream-tables)) hold **daily
(or hourly) performance rows**: only campaigns with delivery in the window appear. For a
complete campaign inventory or count, use `rpt_ads_campaigns` (every campaign, archived ones
included) or the live `ads_query_campaign` API (with `adProductFilter` set to
`SPONSORED_PRODUCTS` / `SPONSORED_BRANDS` / `SPONSORED_DISPLAY`). Also: `report_date='latest'`
pins to the newest **single** probed-date value, which is often a partial day — for any cost or
performance analysis just add a date filter (which auto-switches 'latest' to 'all' — see Query
Rules) or pass `report_date='all'` explicitly. The same daily-grain semantics apply to the Data
Kiosk tables `rpt_dk_sales_traffic_by_date` / `rpt_dk_sales_traffic_by_asin`.

#### `rpt_orders`: three kinds of row — filter on `order_kind`

| `order_kind` | What it is | `marketplace` |
|---|---|---|
| `amazon` | A customer order on that Amazon marketplace (`sales_channel` `Amazon.<tld>`) | the marketplace |
| `mcf` | A Multi-Channel Fulfillment order: FBA stock shipped for a sale made elsewhere (`Non-Amazon <CC>`); `merchant_order_id` is that shop's reference | the marketplace whose stock shipped |
| `removal` | A removal shipment (return, disposal, liquidation; bare `Non-Amazon`); detail in `rpt_get_fba_fulfillment_removal_order_detail_data` by `merchant_order_id` = `order_id` | NULL — account-wide |

A store ref returns **all three kinds**: its marketplace's orders and MCF plus the account's removals. MCF and removal rows have every price column NULL. Always filter for the question:

| Question | Filter |
|---|---|
| FBA sales of a marketplace: revenue, orders, units, AOV | `order_kind eq amazon` (MCF is not Amazon sales) |
| Demand across channels (velocity, days of cover) | `order_kind in [amazon, mcf]` |
| MCF orders / removal shipments | `order_kind eq mcf` / `order_kind eq removal` |

Unfiltered, a sum of `item_price` silently skips the unpriced rows while a count overstates sales.

**Just pass `store='myStore-US'`. Don't filter on the marketplace column yourself** — it differs per table (`marketplace` / `country_code` / `marketplace_id` / `profile_id` / `country` / `amazon_store`) and the store ref applies it.

### Aggregations — get totals, not raw rows

For "total revenue by currency", "top 10 SKUs by units", or any grouped summary, pass `aggregations` + `group_by` so the DB does the work:

```json
{
  "store": "myStore-US",
  "tables": ["rpt_orders"],
  "columns": ["rpt_orders.currency", "rpt_orders.sales_channel"],
  "aggregations": [
    {"column": "rpt_orders.item_price", "op": "sum", "alias": "revenue"},
    {"column": "rpt_orders.quantity", "op": "sum", "alias": "units"},
    {"column": "rpt_orders.amazon_order_id", "op": "count", "alias": "order_lines"}
  ],
  "group_by": ["rpt_orders.currency", "rpt_orders.sales_channel"],
  "filters": [
    {"column": "rpt_orders.purchase_date", "op": "gte", "value": "2026-04-01"},
    {"column": "rpt_orders.purchase_date", "op": "lt",  "value": "2026-05-01"}
  ],
  "report_date": "all"
}
```

Allowed ops: `sum`, `count`, `avg`, `min`, `max` — the key is **`op`** (not `func`). Returns one row per distinct group_by tuple. **Always prefer aggregations over pulling raw rows** for any summary question — a query that would otherwise return 4,000+ rows collapses to a handful.

- **Sort groups by an aggregation alias**: `order_by: [{"column": "revenue", "dir": "desc"}]` (bare alias, no `table.` prefix). An unknown alias is a 400 listing the known ones.
- **`having`** filters on aggregation results (SQL HAVING): `having: [{"column": "revenue", "op": "gt", "value": 1000}]` — `column` must be an aggregation alias.
- **Date bucketing** in `group_by`: append `:day|week|month|quarter|year` to a temporal ref — `"rpt_orders.purchase_date:month"`.
- **Days and times are the marketplace's**, as Seller Central shows them: timestamps (`purchase_date`, …) come back in the store ref's marketplace local time (US/CA Pacific), and day buckets and a bare date or time in a filter use that marketplace's midnight. Add `Z` or an offset to a filter value for an exact instant. Date columns are already marketplace days.
- Numeric results arrive as clean fixed-point strings (max 6 decimal places, no scientific notation) — `AVG()` returns `"60.896256"`, not `"60.8962557077625571"`.

### Query Rules

- **Warehouse first, live second.** Answer from the synced table (`query_report_data`) before calling a live tool. No rows → tell the user, then use the live tool when one answers the question. Live-only by design: real-time prices and Buy Box, current order status, and anything you change.
- **Size before you fetch.** Check with `limit: 1` (or an `aggregations` count) first. Up to ~200 rows → fetch the columns the task needs; more → narrow it (date range, top N, one SKU or campaign) or aggregate. Never dump a whole table into context.
- Always use fully-qualified column names: `table_name.column_name`.
- Use the `db_column` values from the reference JSONs exactly as written.
- `report_date` controls the date filter. **When omitted, the default is registry-derived**: snapshot/roster tables → `"latest"`, daily-fact and ledger tables → `"all"` (the response notes the defaulting) — so the naive query does the right thing on every table class. Explicit values always win. Three modes plus one auto-override:
    - `"latest"` (default) → **the newest snapshot of each MARKETPLACE**, not one date pinned across the whole store. Snapshot reports are fetched per marketplace and each stamps its own `snapshot_date`, so the old scalar `MAX(date)` rule silently deleted every row of whichever marketplace ingested a day late (DE behind UK → zero DE SKUs, success response, no warning). The partition is the tenant scope + the marketplace column *as named in that table's unique key* (`country_code`, `country`, `marketplace_id`, `profile_id` — the spelling varies and is read from the key, never guessed). Note the unit is deliberately the marketplace and **not** the entity: "newest row per SKU" was considered and rejected, because a snapshot is a full copy, so a SKU deleted from the catalog would keep returning yesterday's row forever as a phantom. Right for **snapshot tables** (`rpt_get_afn_inventory_data`, `rpt_get_merchant_listings_all_data`, `rpt_get_v2_seller_performance_report`, `rpt_get_fba_myi_all_inventory_data`) where each day overwrites the previous. **You do not need `"all"` + a client-side dedup pass to see all marketplaces** — that workaround is obsolete.
    - `"all"` → no date filter. Right for **ID-based lookups** on incremental tables (find a specific `amazon_order_id`, `settlement_id`, `asin`, etc.) where you don't know which date the row was last touched — mandatory for `rpt_orders`, `rpt_get_v2_settlement_report_data_flat_file_v2`, `rpt_get_flat_file_returns_data_by_return_date`, `rpt_get_fba_fulfillment_removal_order_detail_data`, `rpt_get_ledger_detail_view_data`, `rpt_get_fba_reimbursements_data` lookups by primary key — **and for every date-range pull on a date-grain table** (ads dailies, `rpt_dk_*`).
    - `"YYYY-MM-DD"` → exact-date match. Right for **historical analysis** ("what was inventory on 2026-04-15?").
    - **AUTO-OVERRIDE**: when any filter targets a Date/DateTime column of the primary table, `"latest"` automatically behaves as `"all"` — your explicit temporal filter wins over the implicit newest-day pin. The response flags this in `data.report_date_note`. So a natural range query (`date >= '2026-06-10'`) just works without remembering to set `report_date`; pass an explicit `"YYYY-MM-DD"` to pin a specific day regardless.
- **Date-grain tables** — one row per entity per day, keyed by a business-date column: `report_date` on the Ads dailies (`v_ads_*`, `rpt_ads_*_daily`), `date` on `rpt_dk_sales_traffic_by_date`/`_by_asin`. Filter on that exact name; `get_table_schema` lists the columns. These are **facts, not snapshots**, so `"latest"` keeps its scalar meaning here and pins to the newest **probed-date value** — newest-row-per-entity would mix dates across entities (a campaign that stopped 30 days ago sitting next to today's rows) and any SUM off it would be silently incoherent. That scalar date is often a partial day or one ingest batch, so rankings and totals off it are meaningless — always query these with a date filter (auto-override kicks in) or `report_date='all'`. `get_table_schema` flags these tables in its `notes` field.
- **Efficiency shape** (`(store_id, date)` composite indexes exist on all the big tables): `'all'` + a date-range filter is index-served and cheap; an **unbounded** `'all'` (no date filter, no eq/in filter) scans the store's full history and the response nudges you via `data.report_date_note` — allowed, but prefer a date range, or `aggregations` for summaries (one indexed scan beats paging raw rows). When paging, the exact count runs on **page 1 only** — later pages return `total_count: null` automatically (you already have the total); pass `count='exact'` explicitly if you need a recount.
- `listing_images` has no date in its unique key, so `"latest"` applies **no date filter at all** there — one row per SKU already IS current state. Omitting `report_date` works too; what you must not do is pin a date, which would return only the SKUs touched by the newest enrichment batch and drop the rest.
- PII tables are not queryable: `rpt_fba_shipments`, `rpt_seller_feedback`.
- Poll-only tables cannot be manually requested from Amazon: `rpt_get_v2_settlement_report_data_flat_file_v2`.
- **RETIRED 2026-05-04** (skill JSONs marked `_meta.deprecated=true, queryable=false`): `rpt_inventory_age` (data lives in `rpt_get_fba_inventory_planning_data.inv_age_*` and `rpt_get_fba_myi_all_inventory_data.afn-warehouse-quantity`); `rpt_inventory_adjustments` (Amazon report type 2605 throttled — no replacement). Don't query these — they exist only for legacy reads.

### Amazon Ads: Marketing Stream tables

Amazon pushes Ads performance to SellerSheet every hour (Amazon Marketing Stream) for every
store with Ads connected. **This is the source for Ads analysis.** One model covers
Sponsored Products, Brands, Display and Television; `ad_product` says which
(`'Sponsored Products'`, `'Sponsored Brands'`, `'Sponsored Display'`). Start from a view; every
relation below has its `reference/<name>.json` (columns, caveats).

| Relation | One row per | Use for |
|---|---|---|
| `v_ads_campaign_daily` | campaign × day, with its current name, state, budget, portfolio | trends, year over year (730 days) |
| `v_ads_search_term_daily` | search term × target × day, with keyword text and match type | harvesting, negative keywords |
| `v_ads_target_daily` | target × day, with text, match type, bid, state | bid review |
| `v_ads_placement_daily` | campaign × placement × day | placement split |
| `v_ads_product_daily` | advertised ASIN and SKU × day | spend and sales per product |
| `rpt_ads_campaign_hourly` | campaign × marketplace hour, with `weekday` | dayparting, intraday pacing (90 days) |
| `rpt_ads_converted_product_daily` | advertised product × product bought × day | promoted vs brand halo purchases |
| `rpt_ads_campaigns`, `rpt_ads_ad_groups`, `rpt_ads_targets`, `rpt_ads_ads` | entity, as it is now | names, states, bids, budgets (archived kept) |
| `rpt_ads_entity_changes` | changed field | when a name, state, budget or bid changed |
| `rpt_ads_performance_daily`, `rpt_ads_performance_hourly` | every dimension × day or hour | what no view answers (400 / 75 days) |

**The Stream model.** Read this before you quote a number:

- **Sum the rows.** Rows are disjoint: one entity's traffic and its conversions can sit on
  separate rows. Always use `aggregations` with `sum`; one row is never a total.
- **Ratios are computed, never stored.** Spend is `total_cost`. ACOS = total_cost / sales,
  ROAS = sales / total_cost, CTR = clicks / impressions, CVR = purchases / clicks,
  CPC = total_cost / clicks, all from the sums.
- **Attribution is the campaign's default window**, `attribution_window_days`: 7 days for a
  seller's Sponsored Products, 14 for Sponsored Brands and Sponsored Display. `purchases` and
  `sales` are that window. There are no 1-day or 30-day columns: never label a number with a
  window it does not have.
- **Amazon restates conversions for 70 days.** The latest days keep growing; compare periods
  only once both have matured past the attribution window.
- **`(Other)` search terms** gather the terms Amazon does not name (its reporting threshold).
  In Sponsored Products they carry impressions and no clicks; in Sponsored Brands they also
  carry spend and sales. Keep them in totals, leave them out of term lists.
- **Ads performance from 2026-09-01: the Stream tables and views; before 2026-09-01: see
  ads-v3-archive (until 2026-12-31). Never add the two; split a range at 2026-09-01.**
- Days and hours are the marketplace's own (`hour` 0–23, `weekday` 1 = Monday … 7 = Sunday).
  The store ref filters the marketplace; do not filter `country_code` or `profile_id` yourself.

#### Stream recipes

Ready query specs in `reference/ads-stream-recipes.md`: campaign trend by week, negative keyword candidates,
placement split, advertised products, promoted vs brand halo, dayparting. Read it before writing an Ads query.

### Available rpt_* tables (key ones)

| Table | Report Type | Notes |
|-------|-------------|-------|
| `rpt_get_merchant_listings_all_data` | GET_MERCHANT_LISTINGS_ALL_DATA | daily snapshot; auto-enriches listing_images |
| `rpt_get_afn_inventory_data` | GET_AFN_INVENTORY_DATA | pan-region FBA pool total (lean 6-col schema only — afn-* buckets live in MYI, not here) |
| `rpt_get_afn_inventory_data_by_country` | GET_AFN_INVENTORY_DATA_BY_COUNTRY | per-country FBA split (NARF sellers only) |
| `rpt_get_fba_myi_all_inventory_data` | GET_FBA_MYI_ALL_INVENTORY_DATA | full FBA inventory with afn-* quantity buckets, listing-exists flags, per-unit-volume |
| `rpt_get_v2_seller_performance_report` | GET_V2_SELLER_PERFORMANCE_REPORT | per-marketplace daily AHR score + 9 performance rates + 12 violation defects counts (rewritten 2026-05-04) |
| `rpt_get_fba_inventory_planning_data` | GET_FBA_INVENTORY_PLANNING_DATA | 60+ cols incl. AIS bucket schema, restock-plus, season trio, LTSF (NOT the retired GET_RESTOCK_INVENTORY_RECOMMENDATIONS_REPORT) |
| `rpt_orders` | GET_FLAT_FILE_ALL_ORDERS_DATA_BY_LAST_UPDATE_GENERAL | **full history retained — never pruned** (UPSERT per order line — `amazon_order_id` + `sku` + `order_item_id` — no rolling deletion). Onboard does a one-shot **30-day backfill**, then an hourly `LAST_UPDATE` incremental appends new orders + folds in status changes forever. So the earliest `purchase_date` reaches back ≈30 days before the store's onboard date — *not* all-time history, and *not* capped at 30 days of retention. Includes `is_business_order` + 6 B2B/locale cols (added 2026-05-04) |
| `rpt_get_fba_storage_fee_charges_data` | GET_FBA_STORAGE_FEE_CHARGES_DATA | monthly; `breakdown_incentive_fee_amount` is a colon-separated str — use derived `incentive_program` + `incentive_amount` |
| `rpt_get_fba_fulfillment_customer_returns_data` | GET_FBA_FULFILLMENT_CUSTOMER_RETURNS_DATA | EU samples populate `status` ('Unit returned to inventory', etc.) |
| `rpt_dk_sales_traffic_by_date` | Data Kiosk analytics_salesAndTraffic_2024_04_24 (byDate) | store-level daily KPIs; nested Amount objects unwrapped to numeric + shared `currency_code`; `unit_session_percentage` = conversion rate |
| `rpt_dk_sales_traffic_by_asin` | Data Kiosk analytics_salesAndTraffic_2024_04_24 (byAsin) | ASIN-level daily KPIs; same unwrap + conversion-rate semantics as by_date |
| `rpt_get_merchants_listings_fyp_report` | GET_MERCHANTS_LISTINGS_FYP_REPORT | suppressed SKUs; parser handles English + FR + lowercase header variants |
| `listing_images` | (enriched from rpt_get_merchant_listings_all_data) | what Amazon last said per listing: image, status, variation role, issues — see below |
| `sp_listing_events` | (Amazon listing notifications) | one row per status, issue or brand-content event: when a listing changed — see below |

Full index: `_meta.json` in this skill's folder — one entry per table with its `report_type`, `is_snapshot`, sync `strategy`, `unique_key` (one row per those columns) and a one-line description; retired tables carry `deprecated: true`. S&T now comes from Data Kiosk into `rpt_dk_sales_traffic_by_date` / `rpt_dk_sales_traffic_by_asin` (the old `rpt_sales_and_traffic` is retired); the exact Data Kiosk GraphQL query files ship in the `reference/` folder of the data-kiosk skill.

**AMC tables** (`rpt_amc_*`, for stores with Amazon Marketing Cloud on) are outside that index: `list_amc_templates` gives each one's question and how to read it, `get_table_schema` its columns. The `amazon-ads` skill's `reference/amc.md` has the rest.

**Brand Analytics has no synced table** (search terms, market basket, repeat purchase and demographics were retired from the warehouse on 2026-07-15 — nothing ever landed). Request those reports on-demand (Path 2 below; exact `reportOptions` and document schemas are in the `amazon-report` skill). They need Brand Registry.

**Calibration verified 2026-05-04** end-to-end against real Amazon TSV/JSON across 5 stores.

### Deliberate naming exceptions

Most `rpt_*` tables are named after the Amazon report type that feeds them. These are not, on purpose:

| Table(s) | Why it keeps a non-Amazon name |
|---|---|
| `rpt_orders` | **Two** report types feed it — `GET_FLAT_FILE_ALL_ORDERS_DATA_BY_ORDER_DATE_GENERAL` (one-shot 30-day backfill at onboard) and `..._BY_LAST_UPDATE_GENERAL` (hourly incremental). No single report type to name it after. |
| `rpt_ads_*`, `v_ads_*` | Amazon Marketing Stream: datasets pushed by Amazon, not report types; `v_ads_*` are views over them. |
| `rpt_dk_*` | Data Kiosk GraphQL datasets, not SP-API report types. |
| `rpt_noon_*` | noon.com, not Amazon. |
| `listing_images` | Enrichment cache, not a report. |
| `sp_listing_events` | Amazon's notifications, not a report. |
| `rpt_inventory_age`, `rpt_inventory_adjustments`, `rpt_sales_and_traffic` | Retired — kept under legacy names for legacy reads only. |
| `rpt_fba_shipments`, `rpt_seller_feedback` | PII, frozen — no writes, not renamed. |

Every **renamed** table's old name survives as a read-only compat `VIEW`, so pre-existing SQL keeps working. Write new queries against the canonical name.

### Listings: images, issues, change history

`rpt_get_merchant_listings_all_data` has no image and no status: LEFT JOIN `listing_images`. Read
`reference/listings-queries.md` for that join, issues and variation families, and `sp_listing_events` (when a
listing changed).

### Inventory: restock and NARF country split

Read `reference/inventory-queries.md` before querying `rpt_get_fba_inventory_planning_data` (join on `sku`; NULL
`days_of_supply` means no sales; which replenishment columns are live) or
`rpt_get_afn_inventory_data_by_country` (empty for a seller outside NARF, not an error).

### Wildcard Columns

`columns` accepts SQL-style wildcards to avoid spelling out every field:

- `'*'`        — every column of the primary table (`tables[0]`)
- `'tbl.*'`    — every column of `tbl` (must be in `tables` or `joins`)
- Mix with explicit columns: `['rpt_get_merchant_listings_all_data.*', 'listing_images.main_image_url']`

Wildcards are ignored when `aggregations` is set — aggregated queries must name
`group_by` columns and aggregation specs explicitly (the SQL `SELECT *, SUM(x)` shape
is rarely meaningful).

---

## Path 2: Manual Flow (on-demand)

For a fresh report, or a type with no synced table. **Read `reference/on-demand-reports.md` first**: each step,
the tracking sheet, statuses, waiting times, report types and date ranges. In short:

1. `reports_getReports`: reuse a recent DONE report of that type.
2. Otherwise write the intent row to the sheet, then `reports_createReport`; save the `reportId` at once.
3. `reports_getReport` every 2–5 minutes until DONE.
4. DONE gives a **download URL** valid about 5 minutes, never the data: download it and process it locally, then
   write the curated result with `write_sheet`. If you cannot download, give the user the link.

## Notes

- Snapshot tables use `snapshot_date`; most date-range tables use `report_date`.
- Legacy/deprecated tables remain in `_meta.json` with `deprecated: true`.
- `listing_images` holds one row per `(store_id, country_code, seller_sku)`, updated in place.
  `report_date='latest'` applies no date filter here (no date in the unique key), so the default
  is safe; never pin an explicit date.
- `rpt_get_merchant_listings_all_data` does not have `main_image_url` or `listing_status` — use `listing_images`.
