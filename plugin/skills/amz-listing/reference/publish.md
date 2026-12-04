# Publishing a listing

Both routes send the same rows, through `listings_submit_items`. The Publish Queue route writes those rows to the
seller's sheet first, so the seller reviews and edits them there.

## The row

```
{"sku": "MYSKU-001", "operationType": "UPDATE", "productType": "HEADPHONES",
 "attributes": {"<flat-file key>": "<cell value>", …}}
```

- **Keys.** Each key is Amazon's own flat-file key, exactly as `listings_prepare_publish_queue_template` lists it in
  the bundle's `columns`, for example:
  - `item_name[marketplace_id=marketplace_id][language_tag=language_tag]#1.value`
  - `bullet_point[marketplace_id=marketplace_id][language_tag=language_tag]#*.value`, which takes all bullets in one
    value, one per line.
  The tokens `marketplace_id` and `language_tag` are filled in for the store. Never invent a key.
- **Where each copy field goes:**

  | Field | Attribute |
  |---|---|
  | Title | `item_name` |
  | Item highlight | `title_differentiation` |
  | Bullets | `bullet_point` |
  | Description | `product_description` |
  | Search terms | `generic_keyword` |

- **`operationType`.**
  - `UPDATE`: a new listing, or a full replace. Every attribute it does not carry is dropped.
  - `PATCH`: an existing listing. Send only the attributes you change. A patched attribute is replaced whole, so
    changing one bullet still sends all five bullets.
- **Batch size.** At most 20 rows per call. For more, use `listings_submit_feed`.
- **Preview first.** Run `mode="VALIDATION_PREVIEW"` and read `data.results[].issues`: fix every `ERROR`, and say what
  each `WARNING` means. A preview checks the shape; Amazon can still refuse a value at submission. Then run
  `mode="VALIDATION_AND_SUBMISSION"`, only after the seller approves.

## Identifiers (new listings)

An `UPDATE` row for a new listing that can be bought carries exactly one of these. A variation parent row cannot
be bought and normally carries none: follow the preview if Amazon asks for one.

| Identifier | Keys |
|---|---|
| A GTIN | `externally_assigned_product_identifier[…]#1.type` (`upc`, `ean`, `gtin`) and `#1.value` |
| The ASIN it should join | `merchant_suggested_asin` |
| A GTIN exemption | `supplier_declared_has_product_identifier_exemption[…]#1.value` = `true`. Only when Amazon granted the exemption to this brand and the product has no barcode; the seller must say so. |

Never send two of them together: Amazon refuses the row. A `PATCH` row needs none.

## Offer on an existing ASIN

When the seller's product is the same item as a listed ASIN, do not create a listing. First check that the seller may
sell it: `listings_getListingsRestrictions(store, asin)`. An empty `data.restrictions` means they may; each entry
otherwise carries the reason and the approval link to relay. Then put an offer:

```
listings_putListingsItem(store, sku, product_type="PRODUCT", requirements="LISTING_OFFER_ONLY",
    attributes={condition_type, merchant_suggested_asin, purchasable_offer, fulfillment_availability},
    mode="VALIDATION_PREVIEW")
```

Show the result, then call it again without `mode` on the seller's approve. The tool's description gives the value
shapes.

## Variations

A family has one parent row and one row per child, all with `UPDATE`:

- **Parent:**
  - `parentage_level` = `parent`;
  - `child_parent_sku_relationship` with `child_relationship_type` = `variation` and no `parent_sku`;
  - `variation_theme#1.name`, a value from the schema's enum, for example `COLOR`.
  The parent is never bought, so it carries no offer.
- **Each child:**
  - `parentage_level` = `child`;
  - `child_parent_sku_relationship` with `child_relationship_type` = `variation` and `parent_sku` = the parent's SKU;
  - the same `variation_theme#1.name` as the parent;
  - the theme's own attributes (`color`, `size`, …);
  - its own identifier, offer, title and images.

Send the parent first, or in the same call. Read the theme names and the child attributes from the template. When
the preview refuses one, follow what Amazon's issue says.

## Images

Put each approved `cdn_url` from `image-gen` in a locator:

- `main_product_image_locator[…]#1.media_location` for the main image (s0);
- `other_product_image_locator_1` … `_8` for s1–s8.

Amazon fetches the images after the submit. A broken or too-small image comes back later as an issue on
`listings_getListingsItem`. In optimize mode, change only the slots the seller approved.

## Route: direct

1. Build the rows from the Brief and the approved copy.
2. Show `field | new | current` per SKU, then the assumptions list.
3. Run the preview, fix it, and show the result.
4. Submit on the seller's approve.
5. Read back with `listings_getListingsItem`.

## Route: Publish Queue sheet

The seller's SellerSheet workbook has a tab whose name starts with `Publish Queue`. The sidebar's Publish Queue
buttons work on the same rows.

1. **Find the tab.** Use `get_user_context` → `data.workspace_config.userSettingBySpreadsheet.catalogSpreadsheetId`,
   or the sheet the seller names. Then `list_sheet_tabs`.
2. **Read rows 1–6** with `read_sheet`. Row 5 holds the flat-file keys (hidden). Row 6 holds the column names the
   seller reads. Data starts at row 7. Find every column by its row-5 key, never by its name.
3. **No columns yet for this productType?** Ask the seller to press **Get Template** in the sidebar, then read rows 1–6
   again.
4. **Write one row per SKU** on the first empty row:
   - column B: the SKU;
   - column C: `operationType`;
   - column D: `productType`;
   - every attribute under its row-5 key.
   A key missing from row 5 goes in a new column at the right end: the key in row 5, the name in row 6. Never
   overwrite another column.
5. **Say which rows** to review. In the same message give the assumptions list and the do-not-claim items, because
   the seller may submit from the sidebar without you.
6. **Read the rows back** after the seller has looked: the sheet wins, because the seller may have edited it.
7. **Preview** with `listings_submit_items` (or the seller presses **Validate (Preview)**).
8. **Submit** on approve (or the seller presses **Create/Replace/Del.**).
9. **Report** per row, in the seller's words: `Row 7 · MYSKU-001 · Amazon's message`.
