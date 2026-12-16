# Inventory queries: restock and NARF

Part of the `report-data` skill; read its `SKILL.md` first. Paths like `reference/…` start at the skill folder.

### Best Practice: Restock gotchas (`rpt_get_fba_inventory_planning_data`)

Three traps bite anyone querying restock data. All three are silent — the query "succeeds"
and returns wrong or empty-looking results.

1. **Join on `sku` — it is the canonical SKU key.** `sku` matches Amazon's report header
   (`GET_FBA_INVENTORY_PLANNING_DATA`) exactly. The old `merchant_sku` column was a legacy
   alias and was **dropped from `rpt_get_fba_inventory_planning_data` on 2026-07-10** (migration in
   flight). Any older dashboard / SQL still joining or filtering on `merchant_sku` must switch
   to `sku`. (Note: `rpt_get_flat_file_returns_data_by_return_date` legitimately keeps its own `merchant_sku` column — this
   change is scoped to the restock table only.)

2. **`days_of_supply` is NULL for no-sale SKUs — and the two query layers disagree on where
   NULLs sort.** The warehouse (Postgres) sorts NULLs **LAST** on `ORDER BY days_of_supply ASC`
   — that's safe, the urgent low-cover SKUs come first. The **in-sheet `SQL()` / alasql layer
   sorts blanks FIRST** — that is where the unsorted-looking "urgent" lists come from: a wall of
   no-sale rows above the SKUs that actually need attention. Filter `days_of_supply > 0` in
   either layer (it also excludes the no-sale SKUs, which is usually the intent anyway).

3. **Amazon's replenishment columns are `recommended_order_quantity` + `recommended_order_date`.**
   These are what Amazon populates on the live report. The legacy `recommended_replenishment_qty`
   is still a real column, but only pre-migration historical rows populate it (Amazon's current
   report no longer ships that field) — don't rely on it for current data. When `recommended_order_quantity` is
   NULL (Amazon didn't compute a recommendation for that SKU/marketplace), fall back to a
   computed suggestion — see the `sellersheet-dashboard` restock fallback rule
   (`suggested_ship_in = MAX(0, ROUND(units_shipped_t30/30 × target_cover_days) − available −
   inbound)`) and **label it as computed, not Amazon's.**

### Best Practice: NARF Country-Split FBA Inventory

`rpt_get_afn_inventory_data_by_country` holds country-level FBA inventory for sellers enrolled
in Amazon's NARF (North America Remote Fulfillment) program. Same SKU appears once
per country with the quantity available for local fulfillment.

Pairs with `rpt_get_afn_inventory_data`:
- `rpt_get_afn_inventory_data.quantity_available` on its `warehouse_condition_code = 'SELLABLE'` rows = the pan-NA pool total ("100 units in NA")
- `rpt_get_afn_inventory_data_by_country.quantity_for_local_fulfillment` = how that pool splits
  per country ("70 in US local FCs, 30 in CA local FCs")

For non-NARF sellers, `rpt_get_afn_inventory_data_by_country` will simply be empty — the
upstream Amazon report returns CANCELLED on those accounts and the system treats it
as a successful zero-row result. Don't interpret an empty result as an error; first
check whether the seller is enrolled in NARF.

Sample query — current US local-fulfillable inventory for a store:

```json
{
  "tables": ["rpt_get_afn_inventory_data_by_country"],
  "columns": [
    "rpt_get_afn_inventory_data_by_country.seller_sku",
    "rpt_get_afn_inventory_data_by_country.asin",
    "rpt_get_afn_inventory_data_by_country.quantity_for_local_fulfillment"
  ],
  "filters": [{"column": "rpt_get_afn_inventory_data_by_country.country", "op": "eq", "value": "US"}],
  "order_by": [{"column": "rpt_get_afn_inventory_data_by_country.quantity_for_local_fulfillment", "dir": "desc"}],
  "limit": 50,
  "report_date": "latest"
}
```

Unique key: `(store_id, snapshot_date, fnsku, country, condition_type)`.

---
