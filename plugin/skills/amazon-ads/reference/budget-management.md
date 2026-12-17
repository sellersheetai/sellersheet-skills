# Budget management

Part of the `amazon-ads` skill; read its `SKILL.md` first. Paths like `reference/…` start at the skill folder.

### F. Budget Management

**Read `reference/budget-rules.md` before any budget work** — payload shapes
(create vs update are asymmetric), per-product deltas, the rule status
lifecycle, live-verified behaviors, guardrail numbers, and the standing sheet
tabs (`Budget Rules Registry` / `Budget Change Log` / `Budget Caps`). Budget
management is four sub-recipes on different cadences (v1 is operator-invoked —
run when asked; once the routine stabilizes, suggest scheduling, don't set it
up unprompted):

| Sub-recipe | Cadence | Standing artifact |
|---|---|---|
| F1 Pacing & budget changes | morning ask (+ optional afternoon) / weekly review | `Budget Change Log` |
| F2 Event rule lifecycle | T-14 plan → T-3 arm → T-0 verify → T+1 teardown | `Budget Rules Registry` |
| F3 Performance rules | set once, review monthly | `Budget Rules Registry` |
| F4 Rule audit & reconciliation | monthly + after every event | `Budget Rules Registry` |

First budget engagement on a store: probe capabilities (SB event recs are
marketplace-gated, bulk association 401s, intraday is 5-marketplace-only — see
reference §8) and **discuss `Budget Caps` with the operator** — propose values,
write the tab together; it is human-owned and re-read every mutating run.

**F1 — Pacing & budget changes**

1. `ads_campaigns_budget_usage` on the top ~20 campaigns by trailing-7d spend
   AND `ads_portfolio_budget_usage` in the same sweep (a bound portfolio
   silently stops every member campaign). Judge `usage% ÷ expected-by-this-local-hour`, never
   raw % — curve in reference §9. Relay `usageUpdatedTimestamp`: it can lag
   hours, and zero-spend campaigns report a synthetic midnight stamp.
2. For flagged campaigns, `query_report_data` on `v_ads_campaign_daily` (a date filter, a
   `campaign_id` `in` filter, summed `total_cost` and `sales`) for trailing-7d ACOS; for the
   hour the budget runs out, `rpt_ads_campaign_hourly` by `hour`.
3. **Route by the 2×2 + preflight (reference §1)** — hot AND unprofitable is a
   bid problem (Recipe C), never a raise; usage <85% EOD means budget is not
   the limiter regardless of what `ads_*_budget_recommendations` suggests.
4. A permanent constraint gets a base-budget edit (`ads_update_campaign`
   (v1) — budget nests as
   `budgets[0].budgetValue.monetaryBudgetValue.monetaryBudget.value`; +20–30%
   steps); a
   temporary/conditional one gets a rule (F2/F3). Write the intent row
   (`approval=PENDING`) to `Budget Change Log`, wait for operator approval,
   apply, read back, record the result.

**F2 — Event rule lifecycle (Prime Day, BFCM, …)**

1. **T-14:** `ads_get_budget_rules_recommendation` per candidate campaign
   (adProduct: `SPONSORED_PRODUCTS` | `SPONSORED_BRANDS`,
   one campaignId per call; empty list = no upcoming events, normal). Plan
   uplifts with the operator — and plan the **bid** raises too: event CPCs run
   30–60% over baseline, budget-only uplift on a non-capped campaign does
   nothing.
2. **T-3:** per approved campaign: `ads_list_associated_budget_rules_for_campaigns`
   (stack check, reference
   §7) → `ads_create_budget_rules_for_campaigns` (SCHEDULE + `eventTypeRuleDuration
   {eventId}`, name per the BR_ convention) → `ads_create_associated_budget_rules_for_campaigns` per campaign →
   read back status: `PENDING_START` is the healthy pre-window state — never
   re-create because it isn't `ACTIVE` yet.
3. **T-0:** verify `ACTIVE` + `ads_campaigns_budget_usage` shows the raised budget; write
   a sheet snapshot each poll — **for SB/SD this snapshot is the only audit
   record that will ever exist** (no report columns).
4. **T+1:** confirm `EXPIRED`, measure the revert, disassociate + pause (no
   delete API), **revert the manual event bid raises** (bids don't
   auto-revert), run the F4 orphan sweep.

**F3 — Performance rules**

Only on proven winners: ≥14 days delivery, volume above the reference §9
floors, campaign comfortably above Amazon's minimum budget. Threshold at
0.75–0.85 × target ACOS (never AT target — the trailing-7d window whipsaws),
increase +25% default. Metric enums differ by product (SP/SD ACOS|CTR|CVR|ROAS,
SB IS|NTB|ROAS; `EQUAL_TO` SP-only; SP recurrence DAILY-only). After create +
associate, read back status — `BUDGET_THRESHOLD_NOT_MET` means the rule is
silently inert. Never use a performance rule to rehabilitate a loser: the
budget cap is what limits the loss.

**F4 — Rule audit & reconciliation**

Monthly + after every event: `ads_get_budget_rules_for_advertiser` (page to
exhaustion) × SP/SB/SD, reconcile against `Budget Rules Registry`, classify orphans (active
with zero associations, rules on archived campaigns, expired-still-associated).
Rules not created by this agent or the operator are flag-only — never touch
them. For month close, the rule columns of SP's on-demand `spCampaigns` report
(`ads_create_async_report`) attribute spend to rules day-by-day (SP only; SB/SD
reconstruct from the sheet ledger).
For a NOT-yet-created SP campaign's starting budget use
`ads_get_budget_recommendation` (launch flow, Recipe D).
