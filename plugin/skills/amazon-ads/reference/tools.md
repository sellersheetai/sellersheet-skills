# Tool reference

Part of the `amazon-ads` skill; read its `SKILL.md` first. Paths like `reference/…` start at the skill folder.

## Tier 3: Tool Reference

_Quick lookup only. Body schemas, filter syntax, and per-tool best practices are in
each tool's docstring. This table covers: supported actions and cross-cutting gotchas._

### Unified v1 — PREFERRED for entity CRUD

_One common-model surface over `/adsApi/v1/*` for SP / SB / SD / Sponsored TV /
DSP. Read the live-verified gotchas in `reference/ads-v1/README.md` before composing a
create/update body; `reference/ads-v1/<entity>.md` says which fields each ad product takes._

_One tool per verb, named `ads_<verb>_<entity>`: `ads_query_<entity>` reads;
`ads_create_<entity>`, `ads_update_<entity>`, `ads_delete_<entity>` write. Reads
run without a prompt; every write asks._

| Tools | Cross-cutting notes |
|---|---|
| `ads_query_campaign` · `ads_create_campaign` · `ads_update_campaign` · `ads_delete_campaign` | Query requires `adProductFilter`; paginate by resending the SAME filters + `nextToken`. SP create requires `marketplaceScope`, `marketplaces` ('GB' for a UK profile), `startDateTime`, `autoCreationSettings`, `budgets`; budget nests `budgetValue.monetaryBudgetValue.monetaryBudget.value` |
| `ads_query_ad_group` · `ads_create_ad_group` · `ads_update_ad_group` · `ads_delete_ad_group` | |
| `ads_query_ad` · `ads_create_ad` · `ads_update_ad` · `ads_delete_ad` | SP creative: `productIdType` = `SKU` (sellers) / `ASIN` (vendors). A schema-valid create can still fail per-index `PRODUCT_INELIGIBLE` |
| `ads_query_target` · `ads_create_target` · `ads_update_target` · `ads_delete_target` | Keywords, product/category targets, AND all negatives in one resource (`negative` flag; campaign-level negative = `campaignId` without `adGroupId`). `productTarget.product` is an OBJECT `{productId}`. An SP ad group cannot mix keyword and product targets. Bid update = `ads_update_target` with `{targetId, bid: {bid}}` |
| `ads_update_campaign_budget` · `ads_update_campaign_state` · `ads_update_target_bid` | Narrow one-entity writes (Amazon Ads' own tool names): a budget amount + `recurrenceTimePeriod` (DAILY \| LIFETIME \| MONTHLY), a state (ENABLED \| PAUSED — archive with `ads_delete_campaign`), or one target's bid. Prefer them for these three changes — smaller body, easier approval; the same gates apply |
| `ads_query_ad_association` · `ads_create_ad_association` · `ads_update_ad_association` · `ads_delete_ad_association` | Amazon DSP only — sponsored-ads profiles get 401 |

Shared v1 gotchas: mutations return 207 `{success[], partialSuccess[], error[]}`
even when everything failed — always read `error[]`; `delete` takes
`{"<entity>Ids": [...]}` and ARCHIVES (entities stay queryable).

### Sponsored Products (SP)

| Tool | Actions | Cross-cutting notes |
|---|---|---|
| `ads_list_portfolios` (list) · `ads_create_portfolio` · `ads_update_portfolio` | — | Delete not supported; state only ENABLED via API |
| `ads_get_ranked_keyword_recommendation` | — | Returns ranked keywords with per-match-type suggested bids; no `type` param — the server tries Amazon's newer media type and falls back automatically when a marketplace refuses it |
| `ads_get_theme_based_bid_recommendation_for_ad_group_v1` | — | |
| `ads_sp_get_product_recommendations` | — | Suggested target ASINs (competitor/complementary) for your advertised ASINs, with the theme that produced each |
| `ads_get_category_recommendations_for_asins` | — | Category targets recommended for a list of ASINs — the coarse half of product targeting |
| `ads_get_refinements_for_category` | — | Brand / age-range / genre facets targetable WITHIN one category (narrow a category target) |
| `ads_get_negative_brands` · `ads_search_brands` | recommendations / search | Brands to exclude as negative brand targets — Amazon's recommended exclusions, or search by keyword |
| `ads_sp_bulk_create` | — | Full campaign structure in one call — v1-native spec (Recipe D) |

_SP entity CRUD (campaigns, ad groups, keywords, targets, negatives, product
ads) is the Unified v1 table above — there are no per-product CRUD tools._

### SP Analytics & Advanced SP

| Tool | Operations | Cross-cutting notes |
|---|---|---|
| `ads_campaign_export` · `ads_ad_group_export` · `ads_target_export` · `ads_ad_export` · `ads_get_export` | — | Async: submit → poll `ads_get_export`. When COMPLETED, `data.result.exportData` auto-downloaded. typeExport: "campaigns"\|"adGroups"\|"targets"\|"ads" |
| `ads_get_history` | — (single call) | `eventTypes` is an object keyed by entity type and every entry needs `eventTypeIds` — the ids to audit, listed first; without ids Amazon answers 0 events, so the call is refused. Dates in ms (13 digits). Max 90 days. Pages by `pageOffset` + `count`, no `nextToken` |
| `ads_insights_get_audiences_overlapping_audiences` | — | `ad_type` SD \| DSP is required; DSP also needs `advertiserId` (from `ads_dsp_advertisers`) |
| `ads_generate_brand_metrics_report` · `ads_get_brand_metrics_report` | post / get+download | Async. Not supported in all marketplaces (e.g. AE) |
| `ads_search_optimization_rules` · `ads_sp_create_optimization_rules` · `ads_sp_update_optimization_rules` · `ads_associate_optimization_rules_to_campaign` | — | List first (`ads_search_optimization_rules`) to see existing rules. There is no pause and no delete tool — to stop a rule send `status: PAUSED` yourself via `ads_sp_update_optimization_rules`; Amazon refuses `ARCHIVED`/`ENDED`. A rule does nothing until `ads_associate_optimization_rules_to_campaign` (with `campaignId`) |
| `ads_get_optimization_rule_eligibility` · `ads_get_rule_notification` · `ads_get_campaign_optimization_rule` · `ads_create_optimization_rule` · `ads_update_optimization_rule` · `ads_delete_campaign_optimization_rule` | — | Rule-based bidding under a ROAS guardrail. Always run `ads_get_optimization_rule_eligibility` before create; poll `ads_get_rule_notification` daily |
| `ads_list_recommendations` · `ads_apply_recommendations` · `ads_update_recommendation` | list / apply / dismiss-or-update | Amazon-generated recommendations only — NOT keyword suggestions (use `ads_get_ranked_keyword_recommendation` for those) |

### Sponsored Brands (SB)

| Tool | Actions | Cross-cutting notes |
|---|---|---|
| `ads_get_bids_recommendations` | — | |
| `ads_get_keyword_recommendations` | — | |

_SB entity CRUD (campaigns, ad groups, keywords, targets, negatives, ad
creatives) is the Unified v1 table above._ Portfolios are not product-scoped —
there is no separate SB portfolios tool; use the same `ads_list_portfolios` /
`ads_create_portfolio` / `ads_update_portfolio` tools as SP, or assign
portfolios via `portfolioId` on campaign create/update; manage in Seller
Central.

### Sponsored Display (SD)

| Tool | Actions | Cross-cutting notes |
|---|---|---|
| `ads_get_target_bid_recommendations` | — | Body needs `bidOptimization`, `costType`, `targetingClauses` |
| `ads_get_sd_budget_recommendations` | — | Takes `campaignIds` (list, **max 100**) directly — not a `body` dict |
| `ads_get_target_recommendations` | — | Body needs `tactic`, `products`, `typeFilter` |

### Ads Account Management

| Tool | Operations | Cross-cutting notes |
|---|---|---|
| `ads_list_ads_accounts` · `ads_get_ads_account` · `ads_create_ads_account` | — | Use `ads_list_ads_accounts` to discover advertisingAccountIds and profile mappings |
| `ads_list_invoices` · `ads_get_invoice` | — | `invoiceId` required for `ads_get_invoice` |
| `ads_get_localized_currencies` · `ads_get_localized_products` · `ads_get_localized_keywords` · `ads_get_localized_targeting_expression` | — | The last three require source + target marketplaceId in body |
| `ads_get_manager_accounts` · `ads_create_manager_account` · `ads_associate_accounts` · `ads_disassociate_accounts` | — | Most accounts return empty list — normal for non-agency accounts |
| `ads_product_metadata` | — (single call) | Body: `{"asins": [...], "adType": ...}` or `{"skus": [...], "adType": ...}`. `adType` required; max **100** per request |
| `ads_dsp_advertisers` | — (single call) | Lists DSP advertisers → `advertiserId` for DSP report filters. **Requires an AGENCY-type profile**; seller/vendor profiles return 400 "not agency" (no DSP seat) |
| `ads_get_brands` | — (single call) | Returns `{brandId, brandEntityId, brandRegistryName}` for every brand under this profile |
| `ads_list_assets` | — (asset library) | GET `/stores/assets`. Use the **ads-account entityId** from `ads_list_ads_accounts.alternateIds` (not a per-brand ID from `ads_get_brands`). Assets at brand-level return empty; `mediaType` filter effectively accepts only `brandLogo` |
| `ads_get_asin_engagement_for_store` · `ads_get_insights_for_store_api` | engagement / traffic & SQS | Requires `brandEntityId` from `ads_get_brands`. `ads_get_asin_engagement_for_store` only accepts `TOTAL_VIEWS`/`TOTAL_CLICKS`; `ads_get_insights_for_store_api` accepts exactly one non-SQS metric per call |
| `ads_list_stream_subscriptions` · `ads_get_stream_subscription` · `ads_create_stream_subscription` · `ads_update_stream_subscription` | — | `subscriptionId` required for `ads_get_stream_subscription` and for `ads_update_stream_subscription`. Most accounts return empty list |
| `ads_get_campaigns_validation_configs` · `ads_get_targeting_clauses_validation_configs` | campaigns / targeting | Large payload (~200KB+). Use before building campaign creation bodies |

### Budget Tools

_Before composing any budget-rule payload or proposing a budget change, read
`reference/budget-rules.md` — create/update shape asymmetry, per-product enum
deltas, rule status lifecycle, stacking guardrails, and the standing sheet
artifacts._

| Tool | Operations | Cross-cutting notes |
|---|---|---|
| `ads_campaigns_budget_usage` (adProduct: `SPONSORED_PRODUCTS` \| `SPONSORED_BRANDS` \| `SPONSORED_DISPLAY`) · `ads_portfolio_budget_usage` (no adProduct) | — | Live intraday % of budget consumed, 1-100 ids, 207 success[]/error[] envelope |
| `ads_get_budget_rules_for_advertiser` · `ads_get_budget_rule_by_rule_id_for_campaigns` · `ads_get_campaigns_associated_with_budget_rule` · `ads_list_associated_budget_rules_for_campaigns` · `ads_create_budget_rules_for_campaigns` · `ads_update_budget_rules_for_campaigns` · `ads_create_associated_budget_rules_for_campaigns` · `ads_disassociate_associated_budget_rule_for_campaigns` | adProduct: `SPONSORED_PRODUCTS` \| `SPONSORED_BRANDS` \| `SPONSORED_DISPLAY` | Associate/disassociate are always per-campaign (one campaignId + one budgetRuleId) — the SP-only bulk variant is not exposed here (not granted on any tested account/marketplace). Create body = FLAT rule details; update body = {ruleId, ruleDetails, ruleState} wrappers with ONLY mutable ruleDetails fields. ≤25 rules/assoc ids. Writes need ads write access |
| `ads_get_budget_rules_recommendation` | — (adProduct: `SPONSORED_PRODUCTS` \| `SPONSORED_BRANDS`) | Special-event suggestions for ONE campaignId; response eventId feeds eventTypeRuleDuration. SD not supported by Amazon; some marketplaces reject SB event rules |
| `ads_sp_get_budget_recommendations` / `ads_sb_get_budget_recommendations` / `ads_get_sd_budget_recommendations` | — | Suggested daily budget + missed-opportunity estimates per campaign; 1-100 ids (SD takes `campaignIds` directly, not a `body` dict) |
| `ads_get_budget_recommendation` | — | Budget suggestion BEFORE campaign creation; targetingExpressions are objects and each requires a `bid`; targetingType is lowercase 'auto'\|'manual' |

### Performance Data Tools

| Tool | When |
|---|---|
| `query_report_data` | Default for all analysis: the Stream views `v_ads_*` first |
| `ads_create_async_report` | Offline report — 30 min to hours; write reportId to sheet immediately. Build `body` from `reference/report-configs/` (full SP/SB/SD/STV/DSP catalog) |
| `ads_get_async_report` | Poll when user returns; write rows when COMPLETED |

### Amazon Marketing Cloud (AMC)

| Tool | When |
|---|---|
| `list_amc_templates` | Read first: the queries already synced to `rpt_amc_*`, each with its SQL and how to read it |
| `ads_amc_turn_on` | Once per store and Ads country; ask the seller first (irreversible) |
| `ads_list_data_sources` / `ads_get_data_source` | The tables; a table's columns and privacy classes |
| `ads_create_workflow_execution` | Run AMC SQL (a read); `dry_run=true` checks it without running |
| `ads_get_workflow_execution` | Poll; `REJECTED` carries the reason |
| `ads_get_workflow_execution_download_urls` | The finished rows |
| `ads_list_workflow_executions` | The instance's runs, newest first (at most 10 run at a time) |
| `ads_update_workflow_execution` | Cancel a `PENDING` or `RUNNING` run |
| `ads_list_workflows` / `ads_get_workflow` / `ads_create_workflow` / `ads_update_workflow` / `ads_delete_workflow` | Saved queries; ask the seller first; SellerSheet's synced ones are read-only |
| `ads_list_schedules` / `ads_get_schedule` / `ads_create_schedule` / `ads_update_schedule` / `ads_delete_schedule` | Run a saved query Daily or Weekly; ask the seller first |
| `ads_create_query_based_audience` / `ads_create_lookalike_audience` | An audience from an AMC query; ask the seller first |
| `ads_get_all_query_based_audiences_by_instance_id` / `ads_get_query_based_audience_by_audience_execution_id` | List audiences; poll one until `SUCCEEDED` |
| `ads_update_query_based_audience_by_audience_execution_id` / `ads_delete_query_based_audience_by_audience_execution_id` | Fix a `FAILED` audience; delete one |
| `ads_list_targetable_entities` | Find a finished audience's `audienceId` |

### Synced Report Tables

**Marketing Stream:** the views `v_ads_campaign_daily`, `v_ads_search_term_daily`,
`v_ads_target_daily`, `v_ads_placement_daily`, `v_ads_product_daily`; the tables
`rpt_ads_campaign_hourly` (dayparting), `rpt_ads_converted_product_daily` (purchased products,
promoted vs brand halo), `rpt_ads_performance_daily` / `_hourly` (full grain), the current
entities `rpt_ads_campaigns`, `rpt_ads_ad_groups`, `rpt_ads_targets`, `rpt_ads_ads`, and
`rpt_ads_entity_changes`. Every ad product in each; metric names are Amazon's snake-cased
(`impressions`, `clicks`, `total_cost`, `purchases`, `sales`, `units_sold`,
`new_to_brand_purchases`, …). The model is in Tier 1 §3.

**Negative keywords and targets are read live, not from the warehouse.** For a targeted check
use `ads_query_target` with `negativeFilter {include: [true]}` plus a `keywordFilter`,
`campaignIdFilter` or `adGroupIdFilter`. For every negative of an account use
`ads_target_export` with `negativeFilter: [true]` (add `stateFilter` with `ARCHIVED` to include
archived ones), then `ads_get_export`; above 20,000 records read the file at `data.result.url`.

The `report-data` skill owns the exact table list (`_meta.json`) and every table's columns
(`reference/<table>.json`). **Column names are snake_case** (`total_cost`,
`new_to_brand_purchases`) — not the camelCase of `ads_create_async_report` columns
(`sales14d`); never mix the two.
