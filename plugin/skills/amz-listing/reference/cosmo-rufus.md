# COSMO and Rufus: write a listing both can read

## What Amazon has published

- **COSMO** is Amazon's common-sense knowledge graph of shopping intents. It is mined from what shoppers search for
  and then buy, and from what they buy together. Amazon has deployed it in its search applications, including
  search navigation. Its search-relevance model reads the product title and description. It links products to
  intents through relations such as these (COSMO paper, SIGMOD 2024, Table 2):

  | Relation | Tail | Example |
  |---|---|---|
  | used for a function / capable of | what it does | dry face, hold snacks |
  | used for an event | activity | walk the dog |
  | used for / used by an audience; the shopper is a … | who | daycare worker, pregnant women, cat owner |
  | used on | time, season, event | late winter |
  | used in a location | place | bedroom |
  | used on a body part | body | sensitive skin |
  | used with | complementary product | surface cover |
  | used as / is a | product type | smart watch |
  | the shopper wants / is interested in | activity, interest | play tennis |

- **Rufus**, Amazon's shopping assistant, answers a shopper's question by first retrieving what may help, then
  writing the answer. It retrieves from the product catalog, customer reviews and community Q&A. Amazon's own example
  is a shopper on a product page asking whether a jacket is machine washable.

Neither source tells sellers what to write. The rules below are SellerSheet's reading of them.

## What the listing does about it

1. **Intent map in the Brief.** For each relation above that fits the product, write the plain-language intent:
   what it does, for which activity, who uses it, when, where, on what, with what, and what else buyers call it.
   - Take each intent from evidence: the buyer-insights strengths and questions, the ranked keywords, the
     competitors' titles and bullets.
   - Give each one its kind, like any fact. An intent that sells to a group with a safety or health angle (babies,
     children by age, pregnancy, sensitive skin, medical use) is never Assumed: the seller states it, or it stays out.
2. **Say each intent in words, once, where it fits.**
   - The title carries the product type and the main use.
   - The bullets carry function, then activity, audience and moment.
   - The description carries the scenes.
   - The search terms carry synonyms, other product-type names, seasons, places and audiences that are not visible
     elsewhere.
   - Natural phrases only. A stack of keywords is not an intent.
3. **Fill the structured fields that hold intents.** Their names change by product type: find them among the
   template's columns. In BOTTLE, for example, they are `specific_uses_for_product`, `recommended_uses_for_product`,
   `occasion`, `special_feature`, `included_components` and `care_instructions`. Fill them from the Brief, never
   with guesses. A field with allowed values takes only those (the template's guide for the column). When none fits,
   leave the field empty.
4. **Answer the questions before they are asked.** Rufus can only answer from what the catalog, the reviews and the
   Q&A hold. The listing's part is the catalog: every answer a buyer needs should be in the text or an attribute.
5. **One fact, one value, everywhere.** Each answer may come from any one place, so a fact must read the same in the
   title, the bullets, the attributes, the A+ and the images. Two different capacities give two different answers.

## The question test (before approval 2)

List the 10 questions buyers most likely ask. Draw them from:

- the buyer-insights questions and return reasons;
- what competitors' bullets answer and this listing does not;
- care, fit, size, compatibility, what is in the box, and the "can I use it for …" question for each intent.

For each one, show where the listing answers it:

```
question                          | answered in                         | answer
Is it dishwasher safe?            | bullet 4 · care_instructions        | top rack only
Will it fit a car cup holder?     | —                                   | GAP: base diameter unknown
```

Fill a gap from the Brief when the fact is there. Otherwise ask the seller, or keep it as a known gap in the report:
never write a guessed answer. Show the table with the copy.

## Sources

- COSMO paper: https://cdn.amazon.science/19/5d/bde30d0d4019be6421e79e50cda9/cosmo-paper.pdf
- COSMO, Amazon Science: https://www.amazon.science/blog/building-commonsense-knowledge-graphs-to-aid-product-recommendation
- Rufus, Amazon Science: https://www.amazon.science/blog/the-technology-behind-amazons-genai-powered-shopping-assistant-rufus
- Rufus, About Amazon: https://www.aboutamazon.com/news/retail/how-to-use-amazon-rufus
