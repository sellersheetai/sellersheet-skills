# Ads Stream recipes

Part of the `report-data` skill; read its `SKILL.md` first. Paths like `reference/…` start at the skill folder.

#### Stream recipes

Change the dates and thresholds. Each returns grouped sums; compute the ratios from them.

Campaign trend by week:

```json
{"store": "myStore-US", "tables": ["v_ads_campaign_daily"],
 "columns": ["v_ads_campaign_daily.ad_product", "v_ads_campaign_daily.campaign_id", "v_ads_campaign_daily.campaign_name"],
 "aggregations": [{"column": "v_ads_campaign_daily.impressions", "op": "sum", "alias": "impressions"},
                  {"column": "v_ads_campaign_daily.clicks", "op": "sum", "alias": "clicks"},
                  {"column": "v_ads_campaign_daily.total_cost", "op": "sum", "alias": "spend"},
                  {"column": "v_ads_campaign_daily.purchases", "op": "sum", "alias": "orders"},
                  {"column": "v_ads_campaign_daily.sales", "op": "sum", "alias": "sales"}],
 "group_by": ["v_ads_campaign_daily.report_date:week", "v_ads_campaign_daily.ad_product",
              "v_ads_campaign_daily.campaign_id", "v_ads_campaign_daily.campaign_name"],
 "filters": [{"column": "v_ads_campaign_daily.report_date", "op": "gte", "value": "2026-09-28"},
             {"column": "v_ads_campaign_daily.report_date", "op": "lt", "value": "2026-11-16"}],
 "order_by": [{"column": "v_ads_campaign_daily.report_date:week", "dir": "asc"}, {"column": "spend", "dir": "desc"}]}
```

Search terms with clicks and no orders (negative keyword candidates). `having` filters the sums:

```json
{"store": "myStore-US", "tables": ["v_ads_search_term_daily"],
 "columns": ["v_ads_search_term_daily.campaign_id", "v_ads_search_term_daily.ad_group_id",
             "v_ads_search_term_daily.search_term", "v_ads_search_term_daily.keyword_text",
             "v_ads_search_term_daily.match_type"],
 "aggregations": [{"column": "v_ads_search_term_daily.clicks", "op": "sum", "alias": "clicks"},
                  {"column": "v_ads_search_term_daily.total_cost", "op": "sum", "alias": "spend"},
                  {"column": "v_ads_search_term_daily.purchases", "op": "sum", "alias": "orders"}],
 "group_by": ["v_ads_search_term_daily.campaign_id", "v_ads_search_term_daily.ad_group_id",
              "v_ads_search_term_daily.search_term", "v_ads_search_term_daily.keyword_text",
              "v_ads_search_term_daily.match_type"],
 "filters": [{"column": "v_ads_search_term_daily.report_date", "op": "gte", "value": "2026-10-21"},
             {"column": "v_ads_search_term_daily.report_date", "op": "lt", "value": "2026-11-18"},
             {"column": "v_ads_search_term_daily.search_term", "op": "neq", "value": "(Other)"}],
 "having": [{"column": "clicks", "op": "gte", "value": 5}, {"column": "orders", "op": "eq", "value": 0}],
 "order_by": [{"column": "spend", "dir": "desc"}], "limit": 50}
```

A `search_term` that is an ASIN came from a product target. Leave out the last 7 days (14 for
Sponsored Brands and Display) so late orders cannot clear a term.

Placement split:

```json
{"store": "myStore-US", "tables": ["v_ads_placement_daily"],
 "columns": ["v_ads_placement_daily.campaign_id", "v_ads_placement_daily.placement"],
 "aggregations": [{"column": "v_ads_placement_daily.impressions", "op": "sum", "alias": "impressions"},
                  {"column": "v_ads_placement_daily.clicks", "op": "sum", "alias": "clicks"},
                  {"column": "v_ads_placement_daily.total_cost", "op": "sum", "alias": "spend"},
                  {"column": "v_ads_placement_daily.sales", "op": "sum", "alias": "sales"}],
 "group_by": ["v_ads_placement_daily.campaign_id", "v_ads_placement_daily.placement"],
 "filters": [{"column": "v_ads_placement_daily.report_date", "op": "gte", "value": "2026-10-21"},
             {"column": "v_ads_placement_daily.report_date", "op": "lt", "value": "2026-11-18"}],
 "order_by": [{"column": "spend", "dir": "desc"}]}
```

Advertised products:

```json
{"store": "myStore-US", "tables": ["v_ads_product_daily"],
 "columns": ["v_ads_product_daily.ad_product", "v_ads_product_daily.advertised_asin", "v_ads_product_daily.advertised_sku"],
 "aggregations": [{"column": "v_ads_product_daily.clicks", "op": "sum", "alias": "clicks"},
                  {"column": "v_ads_product_daily.total_cost", "op": "sum", "alias": "spend"},
                  {"column": "v_ads_product_daily.purchases", "op": "sum", "alias": "orders"},
                  {"column": "v_ads_product_daily.sales", "op": "sum", "alias": "sales"}],
 "group_by": ["v_ads_product_daily.ad_product", "v_ads_product_daily.advertised_asin", "v_ads_product_daily.advertised_sku"],
 "filters": [{"column": "v_ads_product_daily.report_date", "op": "gte", "value": "2026-10-21"},
             {"column": "v_ads_product_daily.report_date", "op": "lt", "value": "2026-11-18"}],
 "order_by": [{"column": "spend", "dir": "desc"}]}
```

What the ads sold, promoted vs brand halo (`product_relevance` is `'Promoted'` when the
advertised product itself was bought, `'Brand halo'` when another of your products was; add
`converted_asin` to `columns` and `group_by` to see which). It has no search term or target:

```json
{"store": "myStore-US", "tables": ["rpt_ads_converted_product_daily"],
 "columns": ["rpt_ads_converted_product_daily.advertised_asin", "rpt_ads_converted_product_daily.product_relevance"],
 "aggregations": [{"column": "rpt_ads_converted_product_daily.purchases", "op": "sum", "alias": "orders"},
                  {"column": "rpt_ads_converted_product_daily.units_sold", "op": "sum", "alias": "units"},
                  {"column": "rpt_ads_converted_product_daily.sales", "op": "sum", "alias": "sales"}],
 "group_by": ["rpt_ads_converted_product_daily.advertised_asin", "rpt_ads_converted_product_daily.product_relevance"],
 "filters": [{"column": "rpt_ads_converted_product_daily.report_date", "op": "gte", "value": "2026-10-21"},
             {"column": "rpt_ads_converted_product_daily.report_date", "op": "lt", "value": "2026-11-18"}],
 "order_by": [{"column": "sales", "dir": "desc"}]}
```

For campaign names on this table, join `rpt_ads_campaigns` on
`{"store_id": "store_id", "country_code": "country_code", "ad_product": "ad_product", "campaign_id": "campaign_id"}`
and group by `rpt_ads_campaigns.name`.

Dayparting, by weekday and hour of the marketplace (168 groups):

```json
{"store": "myStore-US", "tables": ["rpt_ads_campaign_hourly"],
 "columns": ["rpt_ads_campaign_hourly.weekday", "rpt_ads_campaign_hourly.hour"],
 "aggregations": [{"column": "rpt_ads_campaign_hourly.clicks", "op": "sum", "alias": "clicks"},
                  {"column": "rpt_ads_campaign_hourly.total_cost", "op": "sum", "alias": "spend"},
                  {"column": "rpt_ads_campaign_hourly.purchases", "op": "sum", "alias": "orders"},
                  {"column": "rpt_ads_campaign_hourly.sales", "op": "sum", "alias": "sales"}],
 "group_by": ["rpt_ads_campaign_hourly.weekday", "rpt_ads_campaign_hourly.hour"],
 "filters": [{"column": "rpt_ads_campaign_hourly.report_date", "op": "gte", "value": "2026-10-21"},
             {"column": "rpt_ads_campaign_hourly.report_date", "op": "lt", "value": "2026-11-18"}],
 "order_by": [{"column": "rpt_ads_campaign_hourly.weekday", "dir": "asc"}, {"column": "rpt_ads_campaign_hourly.hour", "dir": "asc"}],
 "limit": 200}
```

Take whole weeks so every weekday counts the same number of days. For one campaign, add a
`campaign_id` filter.
