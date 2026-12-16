# Listing queries: images, issues, change history

Part of the `report-data` skill; read its `SKILL.md` first. Paths like `reference/…` start at the skill folder.

### Best Practice: Listings + Images (single LEFT JOIN)

`rpt_get_merchant_listings_all_data` does **not** have `main_image_url` or `listing_status` — those live in
`listing_images`, which holds what Amazon last said about each listing. Pull both in **one query** by
LEFT-JOINing `listing_images` on `(store_id, country_code, seller_sku)`; it has no `snapshot_date`, so the
join survives across daily snapshots. Start from the listings report: `listing_images` keeps rows for SKUs
the seller no longer lists, so a count taken from it alone is too high.

```
query_report_data(
    store='myStore-AE',
    tables=['rpt_get_merchant_listings_all_data'],
    joins=[{'table': 'listing_images',
            'on': {'store_id':     'store_id',
                   'country_code': 'country_code',
                   'seller_sku':   'seller_sku'}}],
    columns=[
        'rpt_get_merchant_listings_all_data.*',                # wildcard: every snapshot col
        'listing_images.main_image_url',
        'listing_images.listing_status',
    ],
    report_date='latest',
)
```

`main_image_url` is nullable — NULL means Amazon has not been asked about the SKU yet (it is read
after the next listings sync) or holds no image for it. Don't treat NULL as "broken".

The same join works for any consumer that wants thumbnails next to listing-keyed data:
- `tables=['rpt_get_fba_myi_all_inventory_data']` + join `listing_images on (store_id, country_code, sku→seller_sku)`
- `tables=['rpt_orders']` + join `listing_images on (store_id, sku→seller_sku, marketplace→country_code)`.
  Without `marketplace` an order line matches its SKU in every marketplace of the store and sums
  multiply. Account-wide rows (removal shipments, `marketplace` NULL) stay in the result with no image.

### Best Practice: Listing issues and variation families

`listing_images` says, per listing, what Amazon last reported:

- `variation_role`: `parent`, `child` or `standalone` (NULL = not read yet). Children of one family
  share `parent_sku`. Never group SKUs by how their names are spelled.
- `issue_severity`: `ERROR`, `WARNING` or `NONE` (NULL = not read yet). `issue_enforcements` names what
  Amazon did about it, `issues` holds up to 10 issues with Amazon's text.
- Freshness: a listing is re-read within a day of the seller's own edit and within 30 days otherwise;
  `fetched_at` and `issues_checked_at` say when. A later `last_event_at` means Amazon has reported a change
  since then (not every store receives these notifications). Read a listing live before changing it.

Errors by what Amazon did about them:

```
query_report_data(
    store='myStore-AE',
    tables=['rpt_get_merchant_listings_all_data'],
    joins=[{'table': 'listing_images',
            'on': {'store_id': 'store_id', 'country_code': 'country_code', 'seller_sku': 'seller_sku'}}],
    columns=['listing_images.issue_enforcements'],
    aggregations=[{'column': 'rpt_get_merchant_listings_all_data.seller_sku', 'op': 'count', 'alias': 'skus'}],
    group_by=['listing_images.issue_enforcements'],
    filters=[{'column': 'listing_images.issue_severity', 'op': 'eq', 'value': 'ERROR'}],
    order_by=[{'column': 'skus', 'dir': 'desc'}],
    report_date='latest',
)
```

Families with a child in error: query `listing_images`, group by `listing_images.parent_sku`, and filter
`variation_role` = `child` and `issue_severity` = `ERROR`. For what to do about each kind of issue, use
[`listing-health`](../../listing-health/SKILL.md).

### Best Practice: When did a listing change? (`sp_listing_events`)

`listing_images` says what a listing is now. `sp_listing_events` says when it changed: one row per event
Amazon sent, kept 400 days.

**Coverage.** A store's history starts the day it began receiving these notifications, which for most stores
is recent, and nothing earlier can be fetched. So no row does not prove nothing changed: say that instead of
"the listing never changed".

| `type` | Columns it fills | Values |
|---|---|---|
| `LISTINGS_ITEM_STATUS_CHANGE` | `status` | The statuses after the change, comma-joined: `BUYABLE`, `DISCOVERABLE`, `DELETED`. Empty means neither buyable nor discoverable |
| `LISTINGS_ITEM_ISSUES_CHANGE` | `severities`, `enforcements` | `ERROR`, `WARNING`, or `NONE` when every issue cleared. `enforcements` such as `LISTING_SUPPRESSED`; empty means none. No issue text: read `listing_images.issues` |
| `BRANDED_ITEM_CONTENT_CHANGE` | `attributes_changed`, `brand_name` | Amazon names only the ASIN, so `sku` is NULL: filter these on `asin` |

```
query_report_data(
    store='myStore-AE',
    tables=['sp_listing_events'],
    columns=['sp_listing_events.event_time', 'sp_listing_events.type', 'sp_listing_events.status',
             'sp_listing_events.severities', 'sp_listing_events.enforcements'],
    filters=[{'column': 'sp_listing_events.sku', 'op': 'eq', 'value': 'MYSKU-001'}],
    order_by=[{'column': 'sp_listing_events.event_time', 'dir': 'desc'}],
)
```

Leave `report_date` out: `'latest'` reads every event, and a date is one marketplace day. `event_time` is the
marketplace's local time, like the sales tables' `date`.

To see whether a status change came before a sales drop, read `rpt_dk_sales_traffic_by_asin` for the ASIN in a
second query (`child_asin` eq, `date` gte, `report_date='all'`) and compare the dates. Don't join the two: a SKU
can have several events on one day, and the join multiplies the sales.
