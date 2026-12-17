# Naming conventions

Part of the `amazon-ads` skill; read its `SKILL.md` first. Paths like `reference/…` start at the skill folder.

### 5. Campaign & Ad Group Naming Convention

Every campaign you create — via `ads_create_campaign` or `ads_sp_bulk_create` —
must follow this format. Audit existing campaigns against it before any
rollout; flag deviations to the user.

```
<Country>_<ProductLine>_<AdType>_<Targeting>_<SKU>
```

| Part | Values | Notes |
|---|---|---|
| `Country` | `AU` `US` `UK` `AE` `CA` `DE` `FR` `ES` `IT` `JP` `SG` | Marketplace short code (matches `countryCode`) |
| `ProductLine` | PascalCase category or product family | e.g. `MattressProtector`, `Towel`, `Luggage`, `Shirt`. No spaces, no underscores inside. |
| `AdType` | `SP` `SB` `SD` | Sponsored Products / Brands / Display |
| `Targeting` | `AUTO` `BROAD` `PHRASE` `EXACT` `PT` `CAT` `COMP` `BD` | See table below |
| `SKU` | Parent SKU when one exists, otherwise ASIN | One campaign per SKU per targeting variant |

**Targeting codes:**

| Code | Meaning | Used by |
|---|---|---|
| `AUTO` | Auto-targeting (Amazon picks keywords/products) | SP only |
| `BROAD` | Manual broad-match keywords | SP, SB |
| `PHRASE` | Manual phrase-match keywords | SP, SB |
| `EXACT` | Manual exact-match keywords | SP, SB |
| `PT` | Product Targeting — specific ASINs | SP, SB, SD |
| `CAT` | Category Targeting — `ASIN_CATEGORY_SAME_AS` | SP, SB, SD |
| `COMP` | Competitor Conquest — competitor ASINs | SP, SB, SD |
| `BD` | Brand Defense — own ASINs / branded keywords | SB, SD |

**Examples (production):**

```
AU_MattressProtector_SP_AUTO_SHBS001013
AU_MattressProtector_SP_PT_SHBS001013
US_Towel_SB_BD_TJ-TOWEL-Q
UK_Luggage_SD_COMP_NS-LG-28
```

**Rules:**

- Underscore `_` is the only separator. Do not use spaces, dashes (except inside
  multi-segment SKUs), slashes, or brackets.
- One Targeting variant per campaign — split `Broad/Phrase` into two separate
  campaigns (`..._SP_BROAD_...` and `..._SP_PHRASE_...`), not one combined.
- **Ad group names are derived, never free-form:** `<CampaignName>_<Role>` —
  the full campaign name plus a short PascalCase role token. Single-ad-group
  campaigns use `_Main`; multi-ad-group campaigns pick intent roles like
  `_TopKW`, `_Winners`, `_Harvest`, `_Comp`, `_Cat`.
  Examples: `AU_MattressProtector_SP_EXACT_SHBS001013_Main`,
  `US_Towel_SB_BD_TJ-TOWEL-Q_TopKW`.
  Because campaign names are unique, this makes every ad group name **globally
  unique across the account** — Amazon does NOT enforce cross-campaign ad-group
  name uniqueness, but sheet templates, Amazon bulksheets, and dedupe checks all
  join by name, so a duplicate ad group name in another campaign silently corrupts
  those joins. Keep one targeting type per ad group (an SP ad group cannot mix
  keyword and product targets — see the ads-v1 reference gotchas).
- **Collision check before every create:** query existing names first —
  `ads_query_campaign` with `nameFilter {"include": ["<name>"],
  "queryTermMatchType": "EXACT_MATCH"}` (plus the required adProductFilter) — and
  stop if the name already exists. Never rely on Amazon to reject duplicates (it
  accepts them), and never create a variant by appending `(2)`; fix the segments
  instead.
- When migrating an account to this convention: never rename live campaigns mid-
  flight (breaks history). Apply only to new campaigns; document the legacy ones
  in the audit sheet.

### 6. Budget Rule Naming Convention

Budget rules are **permanent objects** (Amazon has no rule-delete API) that
stack additively when satisfied together — an anonymous rule is an
unattributable budget multiplier. Every rule the agent creates follows:

```
BR_<Country>_<SCH|PERF>_<Trigger>_P<Pct>_<Window>
```

- `Trigger`: event tag (`PRIMEDAY`, `BFCM`, …) or `DTRANGE` for SCHEDULE; the
  metric (`ACOS` `ROAS` `IS` …) for PERFORMANCE.
- `Window`: `YYYYMMDD-YYYYMMDD`, or `YYYYMMDD-OPEN` when open-ended.
- Examples: `BR_US_SCH_PRIMEDAY_P30_20260713-20260714`,
  `BR_AE_PERF_ACOS_P20_20260801-OPEN` (this shape is live-verified accepted).
- Track every created rule in the workbook's `Budget Rules Registry` tab keyed
  by `ruleId` — the name is the human handle, the registry is the identity
  system. Full artifact schemas: `reference/budget-rules.md` §10.
