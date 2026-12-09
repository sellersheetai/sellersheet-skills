# Copy rules

These are the rules SellerSheet uses for its own listing copy (official values, updated with skill releases).
Write to them. Amazon's own limits for an attribute are in its productType schema
(`productTypeDefinitions_getDefinitionsProductType(store, product_type)`); when Amazon's limit is lower, it wins.

## Length windows

Every field has one window, `min–max`. Treat max as a ceiling, never a target to trim down to. Land inside the window
on a complete word and sentence. A field that sits exactly on the ceiling is suspect: rewrite it.

The seller's saved lengths are in `get_user_context` → `data.workspace_config.aiLengthLimits`, when they have saved
any. Without that, the defaults below apply. Each window runs from the saved length minus the step up to the saved
length.

| Field | Default length | Step | Window at default | Seller may set |
|---|---|---|---|---|
| Item name (title) | 75 | 10 | 65–75 | 45–75 |
| Item highlight | 115 | 20 | 95–115 | 65–125 |
| Bullet (each of exactly 5) | 170 | 30 | 140–170 | 100–200 |
| Description | 1000 | 100 | 900–1000 | 300–1000 |
| Search terms (`generic_keyword`) | 230–249 characters, Amazon indexes 250 **bytes** | — | — | — |

## Before the fields: the tone brief

Decide first who buys this and the moment they buy it for, the mood of the category, three voice words and one hook
every field echoes. Use these moods as a guide:

- home textiles: comfort, sensory, effortless;
- tools: competence, durability;
- kids: playful plus reassurance;
- beauty: aspiration;
- electronics: confidence, compatibility.

The brief is planning only. It is never published.

## Every field

- **Truth.** Use only the facts in the Listing Brief. Every number, time, size, count or material must be there.
  Leave out what you do not know. Never overclaim.
- **Sell.** Lead with the outcome the buyer wants, then back it with the feature and a concrete proof (a number, a
  material, a count). Use specific, sensory, situational words. Never write "premium quality", "high quality",
  "perfect for", "great for" or "amazing".
- **Compliant.** Never write "best", "#1", price, shipping or promotion language, medical claims or guarantee claims.
- **Length.** Reach the minimum with substance (a real feature, material, use or spec), never with filler, repeated
  letters, years or codes. Never tack a dangling word onto a finished sentence. When the next detail does not fit
  whole, leave it out.
- **Form.** Plain text: no markdown, no leading "-" or "**", no emojis.
- **Language.** Write each marketplace in its own language. Brand names and units stay as they are. Translate
  keywords idiomatically. Japanese, Chinese and Korean copy is dense, with no filler.

## Per field

- **Item name.** Brand, then the product type, then the one attribute buyers search by (size, count, material). Work
  in 1–2 keywords naturally. Factual, not salesy.
- **Item highlight.** Comma-separated benefit phrases with no ending punctuation. Nothing already in the item name.
  The strongest reasons to click.
- **Bullets.** Exactly 5. Each one is a 2–4 word benefit label, a colon, then one sentence ("Dries Before You Do: …").
  Each bullet goes outcome, then the feature that delivers it, then the proof. Across the five, cover the use moment,
  feel or quality, practicality, versatility, and care or durability, and name the Brief's intents (activity,
  audience, season, place) in plain words. Never restate the highlight. Answer the
  Brief's pre-empt items here: state the measured spec behind any size or fit claim.
- **Description.** A short story of the product in use, then the details (size, quantity, parts, care). Light HTML
  is allowed.
- **Search terms.** Fill the budget: 230–249 characters, Amazon indexes 250 bytes, and unused space is lost traffic.
  Use lowercase words, single spaces and no punctuation.
  - Start with the head terms buyers type, even when the title already has them.
  - Then add synonyms, spelling variants, abbreviations, materials, use cases and audiences.
  - Leave out brand names, ASINs, stop words, and subjective or temporary words.
  - Never repeat a word in the field (singular or plural, not both).
  - Count bytes, not characters. Accented Latin letters take 2 bytes. Arabic, Hebrew, Russian and Greek: at most
    124 characters. Japanese, Chinese, Korean, Thai and Hindi: at most 82 characters.

## Variation family

The family title, highlight and bullets describe the family. Each child adds:

- **A child title.** The family item name followed by ", <label>": colour and size or pack, in that listing's
  language, written in full ("2 Pack", never "2P"). A child title has no minimum. Write the family title to leave
  room for the longest label: the longest child title must still fit the title ceiling.
- **A child highlight.** The family highlight with that child's specifics.
- **One child bullet.** The single bullet about count, colour or size, written for that child. The other bullets
  stay shared.

## Audit, by script

Before showing the copy, measure it:

- the characters in every field, against its window;
- the search terms in UTF-8 bytes;
- the claims: every number, material, certification and count in the copy, against the Brief's facts.

A field out of its window is rewritten whole and measured again. A claim missing from the Brief comes out. Keep the
measurements out of the copy itself.
