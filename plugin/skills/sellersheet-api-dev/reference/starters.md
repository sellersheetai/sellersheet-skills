# Starter projects

Three shapes most sellers ask for. Each uses the client module in [client.md](client.md), runs
read-only, and names the tool calls it makes. Read each tool's `input_schema`
(`GET /api/v1/tools/{tool}`) before coding: the schema is the contract, these are outlines.

## A. Sales dashboard (history from the warehouse)

A page or a script that shows order lines by month (`rpt_orders` holds one row per order line).

1. `get_user_context` once → the store refs to offer.
2. `get_table_schema` with `table_name: "rpt_orders"` → the column names. `rpt_orders` has one
   row per order line: `amazon_order_id`, `purchase_date`, `last_updated_date`, `order_status`
   (`Shipped`, `Pending`, `Cancelled` …), `sku`, `asin`, `quantity`, `item_price`, `currency`,
   `fulfillment_channel`, `sales_channel` and more. A wrong column is a `400` that names the valid ones.
3. `query_report_data` — one call per chart, aggregated on the server:

   ```json
   {"store": "myStore-US", "tables": ["rpt_orders"], "columns": ["*"],
    "aggregations": [{"column": "rpt_orders.amazon_order_id", "op": "count", "alias": "order_lines"}],
    "group_by": ["rpt_orders.purchase_date:month"],
    "order_by": [{"column": "rpt_orders.purchase_date", "dir": "asc"}],
    "report_date": "all"}
   ```

   Confirm every column above with step 2 first. `data.time_zone` says which zone the dates are in;
   `data.stale_partitions` names any marketplace whose newest data is old — show it on the page.
4. Refresh at most hourly; the warehouse is synced from Amazon on a schedule, so polling faster
   shows nothing new and spends the plan's windows.

## B. Restock monitor (every SKU from the warehouse, the few low ones live)

A daily job that lists SKUs whose sellable stock is below a threshold, with their recent sales.

1. **Every SKU — the warehouse**, refreshed daily from Amazon's FBA inventory report:
   `query_report_data` on `rpt_get_afn_inventory_data` (one row per SKU and condition), columns
   `seller_sku`, `warehouse_condition_code`, `quantity_available`, filter
   `warehouse_condition_code` `eq` `SELLABLE`, `report_date: "latest"`, paged with `limit` +
   `offset` and an `order_by` on `seller_sku`. Sum `quantity_available` per `seller_sku`; keep
   those below the threshold.
2. **The low ones, right now — the live tool**: `fbaInventory_getInventorySummaries` with
   `store`, `details: true` and `seller_skus` (at most 50 per call). Its sellable count is
   `inventoryDetails.fulfillableQuantity` of each item in `data.inventorySummaries`. Never page this
   tool through the whole catalog: it is for one or a few SKUs.
3. **Recent sales — the warehouse**: `query_report_data` on `rpt_orders`, filters
   `sku` `in` [the low SKUs] and `purchase_date` `gte` the start date, `order_status` `neq`
   `Cancelled`; aggregation `count` of `amazon_order_id` (order lines) or `sum` of `quantity`
   (units), `group_by: ["rpt_orders.sku"]`, `report_date: "all"`. Dates are in the zone
   `data.time_zone` names.
4. Output a list or a message. Run it once a day: inventory does not need minute-level polling.

## C. Incremental order sync (into the user's own database)

A job that keeps a local table of orders current.

1. First run: `orders_searchOrders` with `store` and `created_after` = the start date (ISO 8601
   with `Z`), `max_results_per_page: 100`; loop with `pagination_token` = `data.nextToken`
   (null on the last page). Upsert each order of `data.orders` by its `orderId`.
2. Save the watermark Amazon returns, `data.lastUpdatedBefore` (or `data.createdBefore` on the
   first run) — the upper bound Amazon actually applied. Never use your own clock: it leaves a gap.
3. Every next run: `last_updated_after` = the saved watermark (and no `created_after`: exactly one
   of the two is allowed). Upsert, then save the new watermark only after every page is stored.
4. Run every 15–60 minutes. Order details for many orders at once: read them from the warehouse
   instead of one live call per order.

## What a finished project hands over

- A `.env.example` with `SELLERSHEET_API_KEY=` and nothing else; `.env` in `.gitignore`.
- A README: what it reads, what (if anything) it writes and on which button, how often it runs.
- The fixtures the tests use, sanitized.
- The verify results of the skill's section 6.
