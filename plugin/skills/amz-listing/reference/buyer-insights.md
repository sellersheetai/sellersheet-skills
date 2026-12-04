# Buyer insights without credits

When the balance does not cover `customerFeedback_insights_report` (`credits_quote` → `data.sufficient` false), or
the seller declines the spend, build the same picture from Amazon's own review endpoints. They cost no credits.
Run them in a subagent: the raw answers are large, and only the summary comes back.

Buyer feedback covers the US, UK, FR, IT, DE, ES and JP marketplaces only. For any other store, run the calls on a
store of the seller's in one of them, and say so. Use a **child** ASIN: the seller's own ASIN (optimize) or the
top competitor's (new).

## The calls

| # | Tool | Arguments |
|---|---|---|
| 1 | `customerFeedback_getItemBrowseNode` | `store, asin` → `browseNodeId` |
| 2 | `customerFeedback_getItemReviewTopics` | `store, asin, sortBy="MENTIONS"` |
| 3 | `customerFeedback_getItemReviewTopics` | `store, asin, sortBy="STAR_RATING_IMPACT"` |
| 4 | `customerFeedback_getItemReviewTrends` | `store, asin` |
| 5 | `customerFeedback_getBrowseNodeReviewTopics` | `store, browseNodeId, sortBy="MENTIONS"` |
| 6 | `customerFeedback_getBrowseNodeReviewTopics` | `store, browseNodeId, sortBy="STAR_RATING_IMPACT"` |
| 7 | `customerFeedback_getBrowseNodeReturnTopics` | `store, browseNodeId` |
| 8 | `customerFeedback_getBrowseNodeReturnTrends` | `store, browseNodeId` |

Calls 2–4 run together. Calls 5–8 run together once call 1 has given the node. Pass `summarize=True` where the tool
takes it, to keep the answers short. Calls 2–4 need an item with reviews: on a competitor with none, keep calls 1
and 5–8 (the category).

## What the subagent returns

At most one page, in these sections. Each line gives the topic, the number behind it (mentions, star impact, return
share, the item against its category) and one line on what to do in the listing:

- **Strengths:** what buyers praise, the topics that lift star ratings. These are lead-with candidates.
- **Fix:** complaints about this item that run above its category. Answer them where the product honestly can, or
  leave the claim out.
- **Pre-empt:** the category's common complaints and return reasons this product could also draw. Answer them up
  front with the measured spec.
- **Questions:** one per fact the listing must state to answer the above (size, fit, material, what is in the box),
  each with what buyers say.
- **Keywords:** buyer-language phrases from the topics and snippets.
- **Trends:** topics rising or falling over the period.

Quote buyers only from the snippets the endpoints returned, never from memory. A topic with too few mentions to mean
anything is left out, and the subagent says how many it left out.
