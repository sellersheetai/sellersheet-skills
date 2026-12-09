---
name: image-gen
description_zh: "出主图/副图/套图、A+模块图片、学竞品风格、改色变体图。"
description_en: "Use to create or optimize Amazon listing images or A+ module images for a SKU or variation family: main/hero,…"
author: SellerSheet AI
description: >-
  Use to create or optimize Amazon listing images or A+ module images for a SKU or variation family: main/hero, secondary, recolor variants, competitor style, main-image compliance; spend is gated. Not for A+ documents (aplus-content). 中文：出主图/副图/套图、A+模块图片、学竞品风格、改色变体图。
version: 0.25.0
metadata: {apis: [image_gen], pattern: Gate}
---

# image-gen — Amazon listing image suite

Learn competitor image style → generate product-faithful images → score → preview → record to
the 'Images Generation' sheet. The hard-won rules live in `reference/`.
**Read the relevant reference file before the matching phase.**

- `reference/slot-canon.md` — slot model (s0=main … s8), roles, the PHOTOGRAPHIC-vs-GRAPHIC slot split, copy-brief, current column map
- `reference/reference-modes.md` — **the three reference modes (Style / Blend / Exact swap)** — read BEFORE any reference-driven generation; picking the wrong mode wastes credits and drifts layouts
- `reference/amazon-compliance.md` — main-image hard rules, claims/cert vetting, the QA gate (run before approval), localization
- `reference/aplus-modules.md` — how to make A+ module images; copy can be baked into the image or live in Amazon's text fields
- `reference/aplus-image-sizes.md` — every image slot of every A+ module type: minimum size, ratio, desktop and mobile, what the module is for
- `reference/gotchas.md` — the failure modes that WILL bite you (required params, delivery, billing, size & resolution, recolor)
- `reference/sheet-contract.md` — how to read/write the 'Images Generation' sheet without breaking it (SHARED with the GAS sidebar — use its status vocabulary)
- `reference/provider-matrix.md` — openai vs nanobanana; the billing-safe reliability rules (never resubmit `processing`; re-run only on `error`)
- `reference/prompting.md` — edit/multi-image/text prompting templates (index inputs, preserve-lists, literal-text rules, photorealism cues). Apply on top of the reverse_prompt json_prompt for every edit.
- `reference/multi-turn-chain.md` — iterate ONE image across turns with generate_image + edit_image: thread the prior turn's cdn_url back as the next edit_image input. Read before any step-by-step refine/restyle.
- `script/preview_builder.py` — build contact-sheet / comparison / direction previews to show the operator

## Golden rules (do not violate)
1. **Plan first, gate before spend.** Default to GATED phases: get operator sign-off on (a) the
   learned style/direction and (b) the first/master set, BEFORE generating the full family.
   Image generation costs real money (Credits, billed per action) — never fan out 20 images on an
   unconfirmed template.
2. **Product fidelity is sacred.** The generated product must match the operator's REAL photos.
   If a feature isn't on the physical product (e.g. straps), never render it — and if a real
   reference photo contradicts the product, ASK the operator, don't guess (see gotchas).
3. **Never resubmit a `processing` job** — it starts a second billed job. Re-run only on
   `status='error'` (auto-refunded). Capture `cdn_url` within ~15 min of submit.
4. **Every image is delivered twice:** (a) shown/sent to the operator, (b) recorded in the
   'Images Generation' sheet using the sidebar's cell + status conventions
   (`reference/sheet-contract.md`). Save a local copy (curl the CDN URL) if your harness needs
   the bytes to display it.
5. **Mirror the operator's language; lead with the action/decision; quantify (scores).**

## Phase 0 — Intake (ALWAYS gate here; ask the operator in plain text)
**Handed over by [`amz-listing`](../amz-listing/SKILL.md)?** It brings the Listing Brief (the only facts an image
may show or say), the operator's real photos, a slot plan with callouts, the images of at least the top 3 competitors, and
for A+ the operator's reference image URLs. Take those as the intake and as Phase 1's candidates (no second
competitor search); start at Phase 1's per-slot pick.

Otherwise branch on optimize-existing vs new product:
- **Optimize existing** → ask for **store + SKU**. Then ask: **do you already have an imitation /
  reference image?**
  - YES → ask which mode: borrow its STYLE, or keep its EXACT scene and swap the product in?
    (`reference/reference-modes.md`). **Do NOT search Amazon for competitors.**
  - NO → go to competitor discovery.
- **New product** → ask for **sample product images + planned SKU name + store.**

Setup facts before any spend:
- `get_user_context` — confirm `canUseMcp` and take the store's ref from `store_refs`
  **verbatim** (`<store>-<CC>`, e.g. `myStore-US`); a bare store name is rejected.
- **Check the Image Library first**: `list_generated_images(store, sku)` — an image that
  already exists is free; a regeneration is billed again and returns a different image.
- The operator chooses the **model route** on the Dashboard (sellersheetai.com/dashboard) —
  no tool can change it — and reviews its prices there. If jobs keep failing on the current
  route, tell the operator to switch the route there and retry.
- Pull the variation family early (`listings_searchListingsItems(variation_parent_sku=…)`, union
  across marketplaces) so you know every child SKU and which children lack a real color photo.

## Phase 1 — Learn the style (GATE: show direction before generating)
Competitor discovery (only if no operator-supplied ref and nothing handed over): **prefer a US store** — take
at least the top 3 in-category competitors by sales rank via `catalogItems_searchCatalogItems(keywords + salesRanks +
images)`, with all their images (every slot, not only the mains); add more only when a slot has no strong
candidate. Then:
- **Pick the best reference per slot.** Look at all candidates for a slot's job (your own vision) and pick the
  strongest: it answers that slot's buyer question at a glance, is clean, and stays legible at thumbnail size. Show
  the picks (one line each on why) — the operator may swap one.
- Extract style from each pick only: read the image + `reverse_prompt` (a small text charge each) to derive a
  structured JSON prompt. Never reverse-prompt every candidate.
- **Compare our current images vs competitors, per slot**, and write concrete gap notes + a
  per-slot optimization suggestion.
- For each suggestion, build a **direction board** locally so the operator sees the intended look:
  `python script/preview_builder.py direction --own OUR.jpg --refs REF1.jpg [REF2 …] --label "s1 infographic" --out dir_s1.jpg`, then show it to the operator.
- **Lock a brand kit** (reused across every slot + A+ for consistency): palette (hex), fonts,
  logo lockup (prefer the operator's real logo asset — feed it as an input image; generate a
  wordmark only if none exists), icon style, tone. Ask the operator if they have one; otherwise
  propose from the direction and confirm.
- **Gate:** operator confirms the direction + brand kit — and, for reference-driven slots, the
  reference MODE (Style / Blend / Exact swap) — before any generation.

## Phase 2 — Master (GATE: master sign-off)
Generate the **s0 main** for the first/master SKU with `edit_image` per the chosen reference
mode (`reference/reference-modes.md`): Style = adapted prompt over the operator's real photos;
Blend = + reference appended last; Exact swap = reference first, short layout-preserving prompt.
Request `size="2048x2048"` explicitly. Judge product fidelity yourself (≥ 95 target) by visually
comparing the result to the operator's real product photos in-context. To refine it (fix
lighting, swap background, nudge composition) **iterate the stateless chain** — feed the
master's `cdn_url` back as `edit_image`'s `image_sources` with a one-change + preserve-list
prompt; see `reference/multi-turn-chain.md`. Deliver + record. **Gate:** operator approves the
master before building the rest.

## Phase 3 — Secondary slots for the master SKU (GATE: full-set sign-off)
Plan the secondary slots per `reference/slot-canon.md` — **count is flexible per product**, not
fixed. Typical: s1 infographic, s2 in-use/lifestyle, s3 scale/fit, s4 material/detail (+ more).
- **Photographic vs graphic slots** (slot-canon): photo slots (s2/s4) are clean product shots;
  graphic slots (s1/s3/s5) carry text/icons/measurements/brand. **Generate BOTH directly with
  gpt-image-2** — for graphic slots use `provider="openai"`, `quality="high"`, exact quoted copy,
  and QA every word. No separate compositing step.
- **Write the copy brief first** for any text-bearing slot (≤5–7-word benefit headline + support
  line, operator-approved) — see slot-canon "Copy brief".
- Generate each at **2048×2048 (request it explicitly — the default is 1024)** from real photos,
  deliver, record. Build a **contact-sheet preview** of s0–sN.
- **Run the QA gate** on each (`reference/amazon-compliance.md`): resolution ≥1600, main
  white-purity + no text/props, claims/cert vetted, text legible at thumbnail size,
  brand-consistent. **Gate:** operator confirms the whole set before recolor.

## Phase 4 — Family recolor (fan-out)
Recolor the confirmed master set to every other child color. One **row per child SKU**; image goes
in that slot's V1. Use each child's REAL color photo as the 2nd input (color reference only) +
explicit hex. Keep the product, composition, text and layout identical. **The scene follows the colour:** in a
lifestyle or detail slot, adapt the background tone, surface material and light mood so they suit the new colour
(never a cut-out product dropped on the old backdrop); the s0 main stays pure white, and graphic slots keep their
brand-kit palette. Recoloring a black master tends to lighten —
state "deeper/saturated #hex" and add a deepen pass if color_accuracy < 90 (see gotchas). For large
fan-outs, dispatch one subagent per color with the master slots' **cdn_urls** (see
`reference/gotchas.md` for the contract); batch ~4–6 jobs at a time. Per color, show a
contact-sheet preview.

## Phase 5 — Deliver & record
Per image: open the returned `cdn_url` / `thumbnail_url` (curl the CDN URL if your harness needs
a local copy to display), show it to the operator, then write the sheet cell —
`=IMAGE("<cdn_url>")` + note `Full-res: <cdn_url>`, statuses in the sidebar's vocabulary
(`DONE`/`QUEUED job:`/`BLOCKED:`/`ERROR:` — see `reference/sheet-contract.md`). After each
color/set, show a preview. Read back the row and scan for `#VALUE!/#REF!/#SPILL!` before
reporting done. Close with a status summary.
- **Compliance gate before approval:** run the `reference/amazon-compliance.md` QA checklist and
  record the multi-axis result in the slot's `scores` cell
  (`{"fidelity":98,"compliance":"pass","legible_thumb":true,"claims":"ok","verdict":"pass"}`),
  then mark the slot `DONE · approved v{n}`. A main-image violation →
  `ERROR: compliance — <reason>` + regenerate; never ship a main that risks suppression.
- For a localized text-bearing slot, pass `lang` on `edit_image` — the Image Library keeps a
  separate version lane per language, so localized variants never overwrite the English one.

## Phase 6 — A+ images (when the operator wants A+ / Premium A+ / Brand Story images)
The module list and the document come from the [`aplus-content`](../aplus-content/SKILL.md)
skill; this phase makes the images. **References:** ask the operator for the A+ image URLs to emulate, copied
from the target competitors' A+ (right-click → copy image address) or any favourite image (you cannot open
Amazon's pages for them). `reverse_prompt` each and use it in Style or Blend mode (`reference/reference-modes.md`):
borrow layout, light and mood, never a competitor's text, logo, claims or product. Read `reference/aplus-modules.md` first and size each image
from `reference/aplus-image-sizes.md` (desktop and mobile for full-width modules) with
gpt-image-2 — A+ slots `a1–a5`/`p1–p5` cost the same as any other image. Two options for copy: **bake headlines/labels directly into the image**
(gpt-image-2 renders them — QA every word), OR keep the image clean and put the copy in Amazon's
module **text fields** (easier localization — reuse one image, swap the text per marketplace).
If the operator has a real logo asset, feed it as an input image so it places accurately. Record into
the sheet's a1–a5 / p1–p5 columns; same compliance gate (claims/cert/legibility) applies.
