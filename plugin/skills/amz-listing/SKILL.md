---
name: amz-listing
description_zh: "上架新品、写listing、优化listing、标题五点描述、搜索词、变体、COSMO、Rufus。"
description_en: "Use to write a new Amazon listing or rewrite a live one, ready for COSMO and Rufus: product facts, title,…"
author: SellerSheet AI
version: 0.26.0
metadata: {apis: [listings, catalog, customerFeedback], pattern: Gate}
description: >-
  Use to write a new Amazon listing or rewrite a live one, ready for COSMO and Rufus: product facts, title, bullets, description, search terms, required attributes, variations, the image and A+ plan, then publish directly or through the Publish Queue sheet. Suppressed listings: listing-health. 中文：上架新品、写listing、优化listing、标题五点描述、搜索词、变体、COSMO、Rufus。
---

# amz-listing — write or rewrite an Amazon listing

One run is one product (one SKU or one variation family) in one marketplace, in one of two modes:
**new** (no ASIN of the seller's yet) or **optimize** (a live SKU). Both follow the same seven steps and stop
for the seller's approval twice. Everything is prepared before anything is published: the listing, its images
and its A+. Preflight first: [`sellersheet-shared`](../sellersheet-shared/SKILL.md).

Other skills do their own parts. Hand the work over, never redo it here:

| Part | Skill | What you hand over |
|---|---|---|
| Gallery and A+ images | [`image-gen`](../image-gen/SKILL.md) | the Listing Brief, the seller's real photos, the slot plan, the images of the top 3+ competitors, the seller's A+ reference URLs |
| A+ document (Basic, Premium, Brand Story) | [`aplus-content`](../aplus-content/SKILL.md) | the Listing Brief: only its facts may be claimed |
| Ads | [`amazon-ads`](../amazon-ads/SKILL.md) | the keyword list from step 3 |
| A suppressed or broken listing | [`listing-health`](../listing-health/SKILL.md) | — |

## The rule: true to the product

Every claim in the copy and every detail in an image must be true of what the buyer receives: "not as
described" is a top return reason in every category. Each fact in the Listing Brief carries one of four kinds:

| Kind | Where it comes from | How you use it |
|---|---|---|
| **Given** | the seller's words, their own photos, their live listing | write it |
| **Read** | a source the seller pointed at (a 1688 offer, an ASIN of the same product, the label in a photo), or what buyers say about this product | write it; the Brief names the source |
| **Assumed** | inferred from the product type, the photos, similar competitors, the schema | write it only if a wrong guess is harmless; mark it ASSUMED |
| **Unknown** | nothing supports it | claim nothing about it |

**Ask** (once, all questions batched, with your proposed answer next to each) when a fact cannot be inferred and
the listing would go off course without it: what the product is, which variants exist, size or capacity, what is
in the box, the material when the copy leans on it.

**Never assume:** the brand, the GTIN or its exemption, Brand Registry, certifications or test results (food-safe,
BPA-free, a waterproof rating), safety, health or age claims, batteries and hazmat. The seller's own statement makes
one of these Given; a guess never does. Ask, or leave the claim out. Such a claim already on the live listing still
needs the seller's word once ("your title says BPA free: confirm it is true"). Without it, the claim goes to do-not-claim.

Supplier pages and competitors are evidence, not truth. A 1688 measurement or material name is Read (state the
source); a 1688 certification or safety claim still needs the seller's proof. A claim only competitors make is never
a fact about this product.

The seller's urgency ("尽快", "just list it") never skips an approval: it shortens the questions, not the approvals.

### True, not dry

Truth limits **what** you claim, never **how** you say it. A spec sheet does not sell. Before writing, settle the
voice: who buys this, the moment they buy it for, the category's mood, three voice words, one hook
(`reference/copy-rules.md` "the tone brief"). Then turn each fact into the moment it matters to the buyer.

| Facts | Dry (true, but sells nothing) | With a voice (true, and sells) |
|---|---|---|
| silicone; 600 ml; folds to 3 cm | Collapsible Water Bottle: Made of silicone, 600 ml capacity, folded height 3 cm. | Drink, Squash, Go: Once it's empty, the 600 ml bottle folds down to 3 cm, so it rides flat in your bag instead of hogging the space of a full bottle. |

A use moment the product plainly supports (in a bag, after a run) is voice, not a claim. A number, material, size,
certification or result is a claim, and must be in the Brief.

## The flow

| Step | What happens | Approval | Credits |
|---|---|---|---|
| 1 Intake | ask for what you cannot find yourself | — | none |
| 2 Research | product type, schema, existing ASIN (GTIN only), competitors and their images, buyer insights, keywords | — | the insights report, if the balance covers it |
| 3 Listing Brief | the voice, facts with kind and source, intents, what to lead with, what to pre-empt, do-not-claim | **1**: the seller confirms the Brief | none |
| 4 Copy and attributes | text in that voice, one title and variant bullet per child, required and intent attributes, measured; the question test | — | none |
| 5 Images and A+, prepared | gallery images and the full A+ (modules, copy, images uploaded) | the image skill's own checks | images, quoted by `image-gen` |
| 6 Publish the listing | the rows, the route, preview, the list of assumptions | **2**: the seller approves the listing and the prepared A+ together | none |
| 7 Close | re-read; the ASIN appears → publish the prepared A+; hand-offs | — | none |

A partial request runs only its steps. Steps 1–3 always come first, but only as far as the request needs: a
title-only rewrite needs no competitor images.

| Request | Steps |
|---|---|
| "list this new product" / "full listing" | 1–7 |
| "optimize my listing" | 1–4, 6–7 (5 if asked) |
| "rewrite my bullets / title / keywords" | 1–4 for those fields, 6–7 |
| "make the images" | 1–3, then the gallery part of 5 |
| "make A+" | 1–3, the A+ part of 5, then publish it (`aplus-content`) |

### 1. Intake

First read what the seller already pointed at: the 1688 offer, the live listing, the reference ASIN (step 2's
reads). Then ask only for what is still missing, in one message:

- **Both modes:**
  - the store ref (the marketplace);
  - how they want to review: the Publish Queue sheet or chat (step 6).
- **New:**
  - the brand;
  - the product itself: at least one of their own photos, a 1688 link, or an ASIN of the same product;
  - the variants and their SKUs (propose SKUs), with one real photo per colour if images will be made;
  - a GTIN (UPC/EAN), or the seller's word that Amazon granted this brand a GTIN exemption;
  - price, quantity and fulfilment (FBA or merchant), or "product only for now";
  - batteries or hazmat, when the product could hold either;
  - anything they want said or never said.
- **Optimize:** the SKU or ASIN, and their own product photos if images will change. Read its variation family
  first (`listings_searchListingsItems(store, variation_parent_sku=…)`): sibling SKUs mean child titles and
  bullets (step 4).
- **A+ wanted:** the A+ image URLs they want to emulate: copied from target competitors' A+ (right-click → copy
  image address) or any favourite images. You cannot open Amazon's pages for them.

Images of the real product are required before any image is generated. 1688 photos count only when they show the
exact product.

### 2. Research

- **The live listing** (optimize): `listings_getListingsItem(store, sku, included_data=["summaries","attributes","issues"])`
  is what the seller sent, and `catalogItems_getCatalogItem` is what Amazon shows. Both are Given. A difference means
  another contribution won (often the brand owner's), so a patch from this seller may not change the page: say so
  before rewriting.
- **"It sells badly"** (optimize): check the cause before blaming the copy.
  - Look at Amazon's issues on the listing, the price and Buy Box (`productPricing_getItemOffers`), and sessions and
    conversion (the Sales & Traffic data in `report-data`).
  - Low traffic points at the title and search terms. Low conversion points at the images, bullets, price or reviews.
  - If the copy is not the cause, say so.
- **Does the product already exist?** (new) Only when the seller gave a GTIN:
  `catalogItems_searchCatalogItems(store, identifiers=[gtin], identifiersType="UPC"|"EAN")`.
  - A match is the same item: sell on that ASIN (`reference/publish.md` "Offer on an existing ASIN"), never create a
    duplicate.
  - No GTIN, or no match: it is a new product.
- **Product type and what Amazon requires:** `productTypeDefinitions_searchDefinitionsProductTypes(store,
  item_name=…)`, then `listings_prepare_publish_queue_template(store, [productType],
  referenceAsins={productType: <a similar ASIN>}, detail="columns")`. That returns the required columns and the
  values a similar listing carries. A value taken from there is Assumed.
- **Brand Registry**, which A+ needs: `ads_get_brands(store, countryCode)` when the store has Ads access; else ask.
- **Competitors:** `catalogItems_searchCatalogItems(store, keywords=[2–3 core words], includedData=["summaries",
  "attributes","images","salesRanks"], pageSize=10)` gives their titles, bullets and images; known ASINs go in one
  `identifiers` call (≤ 20). Prices: `productPricing_getCompetitivePricing(store, asins=[…])`.
  - Give the seller each kept competitor's page link (`https://www.amazon.<domain>/dp/<ASIN>`), so they can open
    it and copy the A+ image URLs they like.
  - Keep at least the top 3 by sales rank, with all their images (every slot, not only the main). Add more
    competitors only when a slot has no strong candidate yet.
  - `image-gen` picks the best per slot from that set, so it does not search again.
- **Buyer insights.** Run them on the seller's ASIN (optimize) or the top competitor (new). The verdicts, strengths,
  return reasons and questions decide what to lead with and what to pre-empt.
  - Price it first with `credits_quote(meter="insights")`.
  - **`data.sufficient` true:** say `data.credits`, then run `customerFeedback_insights_report(store, asin)` (with
    `listing_context` when optimizing). Poll `customerFeedback_insights_report_status` until done.
  - **Short of credits, or the seller declines the spend:** a subagent collects the free review endpoints and returns
    the same sections (`reference/buyer-insights.md`).
- **Keywords:**
  - `ads_get_ranked_keyword_recommendation(store, countryCode, body={"asins":[…]})` when the store has Ads access;
  - the buyer-insights keywords;
  - competitor titles.
- **1688:** `alibaba1688_list_offer_variants(account, offer)` reads variant specs.
  - It works when a 1688 account is connected and has bought from that supplier (a paid quota). Otherwise ask the
    seller to paste the spec table.
  - Translate the specs. Never copy supplier marketing claims.

### 3. Listing Brief — approval 1

Show it as a table and wait for the seller's yes or corrections:

- **Voice** — the buyer, the moment, the mood, three voice words, the hook.
- **Lead with** — 3–5 reasons to buy, from the strengths buyers name and the gaps competitors leave.
- **Facts** — `fact | value | kind | source` for every number, material, size, count and box content. These are the
  only claims the copy, the images and the A+ may make.
- **Pre-empt** — the return reasons and buyer questions the listing answers up front.
- **Do not claim** — unknowns, claims buyers dispute, compliance claims the seller has not stated. A claim the
  seller states is written as stated, nothing stronger ("food-grade silicone" never becomes "FDA approved").
- **Intents** — `relation | intent | kind | source`: what it does, for which activity, who uses it, when, where, with
  what, and what else buyers call it (`reference/cosmo-rufus.md`). An intent seen only in competitors or keywords
  is Assumed.
- **Keywords** — head terms, then secondary terms.

A buyer complaint that contradicts a seller's claim (reviews say "the lid leaks", the seller says leak-proof) goes
to the seller before the claim is written, and the claim is worded as their evidence goes ("held water upside down
for 24 h in our test"), never stronger.

Flag the assumptions in the table and say "these are my guesses — correct any that are wrong". A correction from
the seller changes the Brief first, then everything built on it.

### 4. Copy and attributes

Write in the Brief's voice to `reference/copy-rules.md` (fields, windows, search-term bytes). Measure every field
with a script, never by eye. A field outside its window is rewritten whole, never cut. Then audit the copy against
the Brief: every number, material, certification and count in the copy must be a fact in the Brief, and anything
else comes out.

**Variations:** the family copy is not every child's copy. Each child gets:

- its own title, the family title ending with that child's colour, size or pack ("…, Blue, 2 Pack");
- its own highlight;
- its own version of the one bullet that talks about its colour, size or count.

The other bullets, the description and the search terms stay shared (`reference/copy-rules.md` "Variation family").

Fill every required attribute of the template from the Brief: Given or Read first, Assumed only when harmless.
A family has a parent row and one row per child (`reference/publish.md` "Variations").

**COSMO and Rufus** (`reference/cosmo-rufus.md`):

- Say each of the Brief's intents in plain words, once, where it fits.
- Fill the product type's intent fields (uses, occasion, special features, included components, care).
- Keep every fact the same value in every place.
- Then run the question test: the 10 questions buyers most likely ask, and where the listing answers each one.
  A gap is filled from the Brief, asked of the seller, or reported. It is never guessed. Show that table with the
  copy.

**Optimize** changes only the fields where the new text wins for a stated reason. Show `field | current | new | why`.
Write each marketplace in its own language.

### 5. Images and A+, prepared before publishing

- **Budget first.** Quote the whole plan before any image is made: the gallery slots × colours plus the A+ images
  (`credits_quote(meter="image", size=…, units=…)`). If `data.sufficient` is false, cut the plan with the seller,
  for example the main image per colour first and the rest later.
- **Gallery images.**
  - Write the slot plan (`reference/image-plan.md`).
  - Run `image-gen` with the Brief, the seller's photos and the competitor images from step 2. It picks the best
    reference per slot, reverse-prompts only those, runs its own checks and records every image.
  - Take back each approved slot's `cdn_url` for step 6.
- **A+** (needs Brand Registry). Prepare all of it now:
  - `aplus-content` agrees the kind (Basic or Premium) and the modules with the seller, and writes the A+ copy from the
    Brief. When the seller pasted one competitor's A+ images in page order, follow that module order, each image
    mapped to the module that fits its job (`aplus-content` `reference/modules-guide.md`).
  - Premium eligibility is only known when Amazon checks it at create. If the brand has no Premium document yet
    (`aplusContent_searchContentDocuments`, badge `PREMIUM`), say so before its images are paid for, and offer Basic.
  - `image-gen` Phase 6 makes the module images from the seller's A+ reference URLs. They are uploaded to Amazon
    only after approval 2.
  - A+ carries what the gallery does not: objections, proof, the brand story. Never reuse a gallery image in A+.
  - On a live ASIN the A+ can be checked and submitted now. A new listing's A+ waits for its ASIN (step 7), because
    Amazon's dry run and create need one.

### 6. Publish the listing — approval 2

Build the rows once, in the shape both routes send (`reference/publish.md`): `{sku, operationType, productType,
attributes}` with flat-file keys from the template. New is `UPDATE`. Optimize is `PATCH` with only the changed
attributes. Approved images go in the image locator attributes.

| Route | When | How |
|---|---|---|
| **Publish Queue** | the seller prefers the sheet; a family or many SKUs; a team reviews | write the rows into their Publish Queue tab; they review there; preview; submit on approve |
| **Direct** | one or a few SKUs, reviewed in chat | show `field \| new \| current`, preview, submit on approve |

Follow the seller's choice. With none, use the rule in the table and say which route you took.

Before asking for approval, show four things:

1. the preview's issues (`listings_submit_items`, `mode="VALIDATION_PREVIEW"`; fix every ERROR);
2. the **list of assumptions still in the listing**;
3. the do-not-claim items left out;
4. the prepared A+ (modules, copy, images).

One approve covers the listing submit (`mode="VALIDATION_AND_SUBMISSION"`) and publishing that A+ once the ASIN
exists. On the sheet route, show the same four things when you hand the rows over, because the seller may press the
sidebar's submit button without you.

### 7. Close

After about a minute, call `listings_getListingsItem(store, sku, included_data=["summaries","issues"])`. It gives the
status, Amazon's issues and, for a new listing, the ASIN. A new ASIN can take longer to appear: say so, and never
claim the listing is live before the read shows it.

Once the ASIN is there, publish the prepared A+ through `aplus-content`:

1. Upload each image: `aplusContent_upload_image`.
2. Dry run: `aplusContent_validateContentDocumentAsinRelations`.
3. Create: `aplusContent_create_and_publish` with `submitForApproval=false`.
4. Check the ASIN badges, then submit.

A dry run that forces a change to the approved A+ goes back to the seller first.

Report what went live, the open assumptions, and what was left out and why. Hand the keyword list to `amazon-ads`.

## Common mistakes

| Mistake | Instead |
|---|---|
| Copy that reads like a spec sheet | the Brief's voice: each fact told as the moment it matters |
| One title and the same bullets for every variant | each child's own title, highlight and variant bullet |
| A claim copied from a competitor or from a 1688 page's marketing | only Brief facts; a supplier spec is Read, with its source |
| GTIN exemption or Brand Registry assumed | ask, or read `ads_get_brands` |
| An existence search by brand and keywords | check by the seller's GTIN only; no GTIN means a new product |
| The insights report run on an empty balance | `data.sufficient` first; the free fallback otherwise |
| Images styled on one competitor's main | the top 3+ competitors' images, the best per slot |
| The Publish Queue forced on a seller who asked to list directly | the seller's route wins |
| Copy trimmed to fit a window | rewrite the field whole |
| A+ started only after the listing is live | prepare it in step 5; publish it once the ASIN exists |
| Submitted without showing the assumptions | approval 2 always lists them |
| Intents stuffed as a keyword list, or an audience claim guessed ("for babies", "for sensitive skin") | intents in plain phrases from evidence; a safety or health audience only on the seller's word |
| A question buyers ask that the listing never answers | the question test; fill the gap or report it |
| The same fact with two values (600 ml in one place, 500 ml in another) | one value everywhere; a value with its exact conversion (600 ml / 20 oz) is one value |

## References

| File | Content |
|---|---|
| `reference/copy-rules.md` | the voice, every text field's rule and window, search terms in bytes, variation titles, banned words |
| `reference/publish.md` | the row shape, flat-file keys, identifiers, variations, images, offer-only, both routes |
| `reference/image-plan.md` | the gallery slot plan handed to `image-gen`, and the gallery and A+ split |
| `reference/buyer-insights.md` | the free buyer-insights fallback: which review endpoints, what to return |
| `reference/cosmo-rufus.md` | what Amazon published about COSMO and Rufus, the intent map, the intent fields, the question test |
