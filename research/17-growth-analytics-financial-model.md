# Growth, analytics and financial model

## What the model does and does not predict

Pricing, audience size, conversion, churn and costs below are planning assumptions. No installs, retention, subscribers or gift demand have been measured. Revenue can remain close to zero. A model describes what must happen to reach a target; it does not establish the probability or timing.

Consumer reach should be international if that is commercially feasible, with Zimbabwe/African pilots testing usability, data constraints and pricing. Do not assume country populations or Christian population counts are paying customers. Acquisition and retention determine the useful audience.

## MRR definitions

Gross subscription MRR = active monthly subscriptions × price + active annual subscriptions × annual price/12, adjusted consistently for discounts/cancellations/expiry. Annual subscription cash received is not one month's MRR. Annualised recurring revenue = current MRR × 12, not an assertion of earned annual revenue.

Separate one-time pack sales, sponsorships, gift purchase receipts and creator payable obligations. Gifts fluctuate and are not recurring subscription MRR. Payment processing/company revenue recognition may be gross or net under the actual arrangement; have an accountant determine it. This model labels gross customer subscription billings, not accounting-certified revenue.

## Pricing assumptions for scenarios

Individual blended monthly ARPA: $3.25, approximately half $3.99 monthly and half $29.99 annual/12. Family blended ARPA: $6.00, approximately half $6.99 monthly and half $59.99 annual/12. Groups: $19/month with no annual discount in these scenarios. Actual plan mix changes all results.

Family payer counts are accounts, not child profiles. Group payer counts are organisations/hosts, not participants. Consumer MAU is illustrative reach and may include family profiles; do not divide family subscriptions by individual users and call that a measured conversion rate.

| Scenario | Illustrative consumer MAU | Individual payers | Family accounts | Group payers | Gross MRR |
|---|---:|---:|---:|---:|---:|
| Pilot | 5,000 | 100 | 20 | 0 | $445 |
| Early traction | 20,000 | 600 | 100 | 10 | $2,740 |
| Established niche | 60,000 | 2,000 | 300 | 50 | $9,250 |
| Growth | 150,000 | 6,000 | 1,000 | 150 | $28,350 |
| Large outcome | 400,000 | 16,000 | 2,500 | 400 | $74,600 |

These are not timeline forecasts. The machine-readable scenario inputs are in planning-model.csv. All payer counts are active, including churn replacements.

## First targets

Prove repeat play with a small pilot. Then aim for 100 paying accounts, then 1,000. At $3.25 blended Individual ARPA, $5,000 MRR needs about 1,539 active individual payers. At 3% hypothetical paid penetration that needs roughly 51,300 eligible active individual users; a stronger family/group channel may change the mix.

Do not build all fifty modes to discover whether people will pay. Test a few polished mechanics and one differentiated case first.

## Example monthly contribution model

Assume 1,500 Individual payers, 300 Family payers and 40 Group subscribers, using the ARPAs above.

| Line | Illustrative USD/month |
|---|---:|
| Individual gross MRR | $4,875.00 |
| Family gross MRR | $1,800.00 |
| Group gross MRR | $760.00 |
| Total gross MRR | $7,435.00 |
| Assumed 15% consumer channel fee | −$1,001.25 |
| Assumed 3% group processing fee | −$22.80 |
| Post-channel receipts | $6,410.95 |
| Optional 10% creator pool on consumer post-channel receipts | −$567.38 |
| AI | −$350.00 |
| Infrastructure/media/monitoring | −$300.00 |
| Editorial/art refresh | −$800.00 |
| Support/moderation | −$300.00 |
| Acquisition experiments | −$700.00 |
| Contribution before omitted costs | $3,393.57 |

The 15% and 3% fees are hypothetical model rates, not confirmed applicable store/processor terms. A 30% consumer fee would reduce this contribution by about $901.13 after the pool adjustment. Taxes, refunds, creator reserves, salary, insurance, legal/accounting and build-cost recovery are omitted. This is not net profit.

## Churn, acquisition and payback

If 1,000 individual subscribers churn at 5% per month, approximately 50 replacements are needed just to maintain the count. Net payer growth = new + reactivated − cancelled/expired.

Illustrative contribution per individual payer: $3.25 × 85% after-channel × 90% after creator pool − $0.50 variable AI/support = $1.98625/month. With assumed 5% monthly churn, simplified contribution LTV is about $39.73. A $10 acquisition cost would take about 5.03 months to pay back.

That simplified LTV assumes constant churn/cost and ignores discounting and cohort differences. Annual/family plans, refunds and longer-lived users change it. Use cohort data before spending heavily. A high gross subscription price does not rescue poor retention.

## Gift commerce model

Keep separate: Diamond customer receipts, unused Diamond units, consumed gift value, settled creator allocations, platform allocation, reserves, refunds and payout fees. Example 1,000 gifts of 100 Diamonds from the illustrative lot in file 12 attribute $999 gross, about $564.68 provisional creator allocation and $242.01 provisional platform allocation before reserve release and further costs. This is not $999 additional MRR or profit.

Measure gifting demand and fraud on a limited adult programme only after creators have an audience. A large sale of unused Diamonds may increase obligations rather than realised margin.

## Distribution experiments

1. Pilot with 3–5 willing church/youth/family groups; observe actual sessions and leader preparation time.
2. Share daily puzzle cards with deep links and source references. Keep private scores private.
3. Produce short original gameplay demonstrations—especially Detective and Connections—rather than only scripture quotations.
4. Test parent/family positioning and adult puzzle positioning separately.
5. Build search-friendly web content for released games and chapter challenges, with rights-respecting excerpts.
6. Partner with relevant adult educators/creators under clear attribution/referral terms.
7. Test small paid campaigns only after repeat-use and purchase measurement works.

Referral rewards start as a free reviewed pack or small cosmetic benefit for a legitimate adult referral. Do not award cash for child recruitment or create multi-level affiliate schemes. Platform share/payment terms limit affiliate economics.

## Measurement funnel

Store visit → install → first session start → first session completion → evidence opened → second session → D7/D30 return → premium viewed → verified purchase → renewal. For groups: host setup → room starts → joins succeed → session completes → repeat host → paid host.

Example validation hypotheses: first-session completion ≥70%; D7 return ≥20%; some cohorts show sustainable paid conversion of 2–4%; group leaders can host without assistance. These are chosen testing thresholds, not sourced industry averages. Use sample sizes/confidence intervals and segment acquisition sources; do not celebrate percentages from ten users.

## Event dictionary

app_open, profile_selected, game_detail_open, session_started, answer_submitted, evidence_opened, session_completed, pack_downloaded, challenge_created/joined/completed, room_join_failed/completed, premium_viewed, purchase_verified, entitlement_expired, content_reported, ai_feedback_requested/fallback, creator_pack_published, gift_committed and payout_confirmed.

Properties: pseudonymous actor/profile class, mode/pack revision, coarse difficulty, platform, connection class and outcome. Exclude raw answers/voice/free text, exact child identity and payment secrets. Events requiring money confirmation come from server/provider reconciliation, not UI taps. Child analytics requires an appropriate privacy approach.

## Experiments and decision rules

Test one important variable at a time: first-run mode, explanation depth, premium benefit, monthly/annual presentation, case length and group-room setup. Never experiment with hiding cancellation, misleading Bible answers or unequal ranked rules. Stop growth spend when measured contribution payback is unacceptably long or refunds rise. Improve content/retention before adding another currency.
