---
name: amz-listing
description_zh: "上架新品、写listing、优化listing、标题五点描述、搜索词、变体。"
description_en: "Use to write a new Amazon listing or rewrite a live one: product facts, title, bullets, description, search…"
author: SellerSheet AI
version: 0.22.4
metadata: {apis: [listings, catalog, customerFeedback], pattern: Gate}
description: >-
  Use to write a new Amazon listing or rewrite a live one: product facts, title, bullets, description, search terms, required attributes, variations, the image and A+ plan, then publish directly or through the Publish Queue sheet. Suppressed listings: listing-health. 中文：上架新品、写listing、优化listing、标题五点描述、搜索词、变体。
---

# amz-listing — write or rewrite an Amazon listing

One run is one product (one SKU or one variation family) in one marketplace, in one of two modes:
**new** (no ASIN of the seller's yet) or **optimize** (a live SKU). Both follow the same seven steps and
stop at three gates. Preflight first: [`sellersheet-shared`](../sellersheet-shared/SKILL.md).

Other skills do their own parts. Hand the work over, never redo it here:

| Part | Skill | What you hand over |
|---|---|---|
| Gallery and A+ images | [`image-gen`](../image-gen/SKILL.md) | the Listing Brief, the seller's real photos, the slot plan, the competitor image URLs from step 2 |
| A+ document (Basic, Premium, Brand Story) | [`aplus-content`](../aplus-content/SKILL.md) | the Listing Brief: only its facts may be claimed |
| Ads | [`amazon-ads`](../amazon-ads/SKILL.md) | the keyword list from step 3 |
| A suppressed or broken listing | [`listing-health`](../listing-health/SKILL.md) | — |

## The rule: true to the product

Every claim in the copy and every detail in an image must be true of what the buyer receives: "not as
described" is a top return reason in every category. Each fact in the Listing Brief carries one of four kinds:

| Kind | Where it comes from | How you use it |
|---|---|---|
| **Given** | the seller's words, their own photos, their live listing | write it |
| **Read** | a source the seller pointed at: a 1688 offer, an ASIN of the same product, the label in a photo | write it; the Brief names the source |
| **Assumed** | inferred from the product type, the photos, similar competitors, the schema | write it only if a wrong guess is harmless; mark it ASSUMED |
| **Unknown** | nothing supports it | claim nothing about it |

**Ask** (once, all questions batched, with your proposed answer next to each) when a fact cannot be inferred and
the listing would go off course without it: what the product is, which variants exist, size or capacity, what is
in the box, the material when the copy leans on it.

**Never assume:** the brand, the GTIN or its exemption, Brand Registry, certifications or test results (food-safe,
BPA-free, a waterproof rating), safety, health or age claims, batteries and hazmat. The seller's own statement makes
one of these Given; a guess never does. Ask, or leave the claim out.

Supplier pages and competitors are evidence, not truth. A 1688 measurement or material name is Read (state the
source); a 1688 certification or safety claim still needs the seller's proof. A claim only competitors make is never
a fact about this product.

The seller's urgency ("尽快", "just list it") never skips a gate: it shortens the questions, not the approvals.

## The flow

| Step | What happens | Gate | Credits |
|---|---|---|---|
| 1 Intake | ask for what you cannot find yourself | — | none |
| 2 Research | product type, schema, existing ASIN, competitors, buyer insights, keywords | — | insights report |
| 3 Listing Brief | facts with their kind and source, what to lead with, what to pre-empt, do-not-claim | **Gate 1**: the seller confirms the Brief | none |
| 4 Copy and attributes | text fields and required attributes from the Brief, measured | — | none |
| 5 Images (and A+ on a live ASIN) | optional; each skill's own gates | theirs | images, quoted by `image-gen` |
| 6 Publish | the rows, the route, preview, the list of assumptions | **Gate 2**: the seller approves the submit | none |
| 7 Close | re-read, report, hand-offs; A+ for a new ASIN starts here | — | none |

Quote the insights report before running it (`credits_quote(meter="insights")`, say `data.credits`); `image-gen`
quotes its own images. A partial request runs only its steps. Steps 1–3 always come first, but only as far as the
request needs: a title-only rewrite needs no competitor images.

| Request | Steps |
|---|---|
| "list this new product" / "full listing" | 1–7 |
| "optimize my listing" | 1–4, 6–7 (5 if asked) |
| "rewrite my bullets / title / keywords" | 1–4 for those fields, 6–7 |
| "make the images" | 1–3, then `image-gen` |
| "make A+" | 1–3, then `aplus-content` |

### 1. Intake

First read what the seller already pointed at (the 1688 offer, the live listing, the reference ASIN: step 2's
reads). Then ask only for what is still missing, in one message:

- **Both modes:** the store ref (the marketplace), and how they want to review: Publish Queue sheet or chat (step 6).
- **New:**
  - the brand;
  - the product itself: at least one of their own photos, a 1688 link, or an ASIN of the same product;
  - the variants and their SKUs (propose SKUs), with one real photo per colour if images will be made;
  - a GTIN (UPC/EAN), or the seller's word that Amazon granted this brand a GTIN exemption;
  - price, quantity and fulfilment (FBA or merchant), or "product only for now";
  - batteries or hazmat, when the product could hold either;
  - anything they want said or never said.
- **Optimize:** the SKU or ASIN, and their own product photos if images will change.

Images of the real product are required before any image is generated. 1688 photos count only when they show the
exact product.

### 2. Research

- **The live listing** (optimize): `listings_getListingsItem(store, sku, included_data=["summaries","attributes","issues"])`
  is what the seller sent. `catalogItems_getCatalogItem` is what Amazon shows. A difference means another
  contribution won (often the brand owner's); a patch from this seller may then not change the page, so say so
  before rewriting. Both are Given.
- **"It sells badly"** (optimize): check the cause before blaming the copy. Look at Amazon's issues on the listing,
  the price and Buy Box (`productPricing_getItemOffers`), and sessions and conversion (the Sales & Traffic data in
  `report-data`). Low traffic points at the title and search terms; low conversion points at the images, bullets,
  price or reviews. If the copy is not the cause, say so.
- **Does the product already exist?** (new) `catalogItems_searchCatalogItems(store, identifiers=[gtin],
  identifiersType="UPC"|"EAN")`, or by brand and keywords. If it is the same item, sell on that ASIN
  (`reference/publish.md` "Offer on an existing ASIN"): never create a duplicate. Then
  `listings_getListingsRestrictions(store, asin)`.
- **Product type and what Amazon requires:** `productTypeDefinitions_searchDefinitionsProductTypes(store,
  item_name=…)`, then `listings_prepare_publish_queue_template(store, [productType],
  referenceAsins={productType: <a similar ASIN>}, detail="columns")`: the required columns and the values a
  similar listing carries. A value taken from there is Assumed.
- **Brand Registry**, which A+ needs: `ads_get_brands(store, countryCode)` when the store has Ads access; else ask.
- **Competitors:** `catalogItems_searchCatalogItems(store, keywords=[2–3 core words], includedData=["summaries",
  "images","salesRanks"], pageSize=10)`; take the top 5 by rank. Known ASINs go in one `identifiers` call (≤ 20).
  Keep their image URLs for `image-gen`, so it does not search again.
- **Buyer insights:** `customerFeedback_insights_report(store, asin)` on the seller's ASIN (optimize, with
  `listing_context`) or the top competitor (new), then `customerFeedback_insights_report_status` until done. Its
  verdicts, strengths, return reasons and questions decide what to lead with and what to pre-empt.
- **Keywords:** `ads_get_ranked_keyword_recommendation(store, countryCode, body={"asins":[…]})` when the store has
  Ads access; the report's `keywords`; competitor titles.
- **1688:** `alibaba1688_list_offer_variants(account, offer)` reads variant specs when a 1688 account is
  connected and has bought from that supplier (a paid quota). Otherwise ask the seller to paste the spec table. Translate
  specs; never copy supplier marketing claims.

### 3. Listing Brief — Gate 1

Show it as a table and wait for the seller's yes or corrections:

- **Buyer and moment** — who buys this and when, one line.
- **Lead with** — 3–5 reasons to buy, from the report's strengths and the gaps competitors leave.
- **Facts** — `fact | value | kind | source`, every number, material, size, count and box content. These are the
  only claims the copy, the images and the A+ may make.
- **Pre-empt** — the return reasons and buyer questions the listing answers up front.
- **Do not claim** — unknowns, claims buyers dispute, compliance claims without proof.
- **Keywords** — head terms, then secondary terms.

Assumptions are flagged in the table; say "these are my guesses — correct any that are wrong". A seller's
correction changes the Brief first, then everything built on it.

### 4. Copy and attributes

Write to `reference/copy-rules.md` (fields, windows, search-term bytes). Measure every field with a script, never
by eye. A field outside its window is rewritten whole, never cut.

Then audit the copy against the Brief: every number, material, certification and count in the copy must be a fact
in the Brief; anything else comes out.

Fill every required attribute of the template from the Brief (Given or Read first; Assumed only when harmless).
A variation family has a parent row and one row per child (`reference/publish.md` "Variations").

**Optimize** changes only the fields where the new text wins for a stated reason. Show `field | current | new | why`.
Write each marketplace in its own language.

### 5. Images and A+ (optional)

- **Gallery images.** Write the slot plan (`reference/image-plan.md`) and run `image-gen` with the Brief, the
  seller's photos and the competitor images from step 2. `image-gen` runs its own gates and records every image. Take
  back each approved slot's `cdn_url` for step 6.
- **A+** needs Brand Registry. A+ links to an ASIN: on a live listing it runs here; for a new listing, after step 7. Run `aplus-content`
  with the Brief; it chooses Basic or Premium modules, and `image-gen` Phase 6 makes their images. A+ carries what
  the gallery does not (objections, proof, brand story). Never reuse a gallery image in A+.

### 6. Publish — Gate 2

Build the rows once, in the shape both routes send (`reference/publish.md`): `{sku, operationType, productType,
attributes}` with flat-file keys from the template. New is `UPDATE`. Optimize is `PATCH` with only the changed
attributes. Approved images go in the image locator attributes.

| Route | When | How |
|---|---|---|
| **Publish Queue** | the seller prefers the sheet; a family or many SKUs; a team reviews | write the rows into their Publish Queue tab; they review there; preview; submit on approve |
| **Direct** | one or a few SKUs, reviewed in chat | show `field \| new \| current`, preview, submit on approve |

Follow the seller's choice. With none, use the rule in the table and say which route you took.

Before asking for approval, show three things: the preview's issues (`listings_submit_items`, `mode="VALIDATION_PREVIEW"`;
fix every ERROR), the **list of assumptions still in the listing**, and the do-not-claim items left out. Submit only on the
seller's approve (`mode="VALIDATION_AND_SUBMISSION"`). On the sheet route, show the same three things when you hand the
rows over: the seller may press the sidebar's submit button without you.

### 7. Close

After about a minute, `listings_getListingsItem(store, sku, included_data=["summaries","issues"])`: the status,
Amazon's issues and, for a new listing, the ASIN. A new ASIN can take longer to appear: say so; never claim it is
live before the read shows it. Report what went live, the open assumptions, what was left out and why. Then name
the next steps: A+ (`aplus-content`, now that the ASIN exists) and ads (`amazon-ads` with the keyword list).

## Common mistakes

| Mistake | Instead |
|---|---|
| A claim copied from a competitor or a 1688 page's marketing | only Brief facts; a supplier spec is Read with its source |
| GTIN exemption or Brand Registry assumed | ask, or read `ads_get_brands` |
| A new ASIN created for a product already on Amazon | step 2 existence check; offer on that ASIN |
| The Publish Queue forced on a seller who asked to list directly | the seller's route wins |
| Copy trimmed to fit a window | rewrite the field whole |
| A+ planned before the ASIN exists, or a gallery image reused in A+ | A+ after the ASIN; its own images |
| Submitted without showing the assumptions | Gate 2 always lists them |

## References

| File | Content |
|---|---|
| `reference/copy-rules.md` | every text field's rule and window, search terms in bytes, variation titles, banned words |
| `reference/publish.md` | the row shape, flat-file keys, identifiers, variations, images, offer-only, both routes |
| `reference/image-plan.md` | the gallery slot plan handed to `image-gen` and the gallery and A+ split |
