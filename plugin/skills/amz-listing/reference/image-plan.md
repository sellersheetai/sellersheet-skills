# The gallery slot plan

You write the plan. `image-gen` makes the images: it owns the slots, the reference modes, compliance and the
Images Generation sheet. Hand it this table with the Listing Brief, the seller's real photos and the images of at
least the top 3 competitors from research (all slots). `image-gen` picks the best candidate per slot and reverse-prompts
only those.

```
slot | buyer question it answers | what it shows | callouts | facts it uses | held
s0   | what is it                | the product alone, white ground | — | colour, parts | no
s1   | why this one              | 3–4 benefit callouts | "Folds to 3 cm" … | folded size | no
s3   | will it fit               | the product beside a hand, with dimensions | "600 ml" | capacity, size | yes: size unknown
```

## How to fill it

- **Count.** Plan the main image plus the secondary slots the buyer's questions need, not a fixed set. Main plus 4 is
  a sound default; Amazon shows up to 9 (s0–s8).
- **Choose slots from the buyer insights:**
  - a size or fit return reason gets a scale slot with dimensions;
  - "photos misleading" gets an honest main image showing the real size, thickness and colour;
  - a quality doubt gets a material or detail close-up;
  - unboxing disappointment gets a what's-in-the-box slot;
  - a category complaint the product solves gets a comparison against a generic product, never a named
    competitor.
- **Callouts.** At most 4 per image and at most 40 characters each. Take every callout word for word from the Brief's
  facts or the approved copy, never from a competitor.
- **Held.** A slot whose callouts or scene depend on an Unknown fact waits. Ask the question; never generate the slot
  on a guess.
- **The main image (s0).**
  - A pure white background (RGB 255,255,255), with the product filling about 85% of the frame.
  - No added text, logos, props or people. Some categories allow more: `image-gen` knows the exceptions.
  - The label printed on the product stays exactly as it is.
- **Inputs.** The seller's photos are the product truth for every slot. A competitor image guides only look,
  composition and lighting: never its product, text, logo or claims.

## Gallery versus A+

The gallery answers fast, scannable questions. A+ carries objections, proof and the brand story. Plan them so no image
appears in both: an A+ module gets its own image at its own size (`image-gen` Phase 6). A+ references come from
the seller: image URLs copied from target competitors' A+ or favourite images.

## Check every image before it is approved

Compare each image with the seller's real photos:

- shape, colour, parts, count, and the text on the label;
- a feature the product lacks (a strap, a lid, an accessory);
- a wrong count or colour;
- a misspelled callout.

Any of these sends the image back to `image-gen` with the one change to make. Check every callout word for word
against the Brief.
