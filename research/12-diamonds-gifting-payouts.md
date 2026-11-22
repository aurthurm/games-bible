# Diamonds, gifting and cash payouts — conditional design

## Recommendation

A creator-support system can make sense after the app has trustworthy content creators or useful event hosts. A player “answer questions → earn Diamonds → withdraw cash” loop does not have an identified funding source and would change the product's risk, store classification and fraud exposure. Do not launch that loop.

The proposed later model is: an eligible adult buys Diamonds → sends a gift to an approved adult creator → a separate contractual revenue allocation becomes pending USD creator earnings → after settlement/holds the creator can request payout. Gifts reward content/support, never game wins, attention from a child or access to unmoderated contact.

This architecture is conditional, not a determination that any particular market/provider will approve it. Keep ordinary play and subscriptions working even when gifts are disabled.

## Four separate balances

| Balance | How it arises | Allowed use | Cash withdrawal? |
|---|---|---|---|
| XP/mastery | Learning participation/performance | Progress, achievements | No |
| Earned cosmetic tokens, if introduced | Non-monetary participation | First-party cosmetic items | No; cannot gift to earn cash |
| Purchased Diamonds | Verified adult purchase | Approved creator gifts; optional first-party cosmetics under rules | Donor cannot withdraw/transfer to another ordinary player |
| Creator USD earnings | Contract allocation from settled eligible receipts | Statement and approved payout | Yes, eligible verified adult creators only |

Never combine earned and purchased Diamonds under the same cash-generating gift rule. Prefer omitting earned currency entirely at first. A gift recipient receives earnings attribution, not transferable donor Diamonds. No peer-to-peer cash transfer, exchange market, crypto token, wagering or interest.

## Does the gift itself make sense?

Start with modest fixed gifts: Thank You, Great Puzzle, Helpful Host. A creator profile shows approved work and support action. No public spending leaderboard, coercive countdown, “gift to unlock my answer”, private child interaction or reciprocal gifting schemes. Premium subscribers can enjoy all entitled gameplay without gifting.

A financial gift is distinct from a free preset reaction. Buying a gift never promises charitable tax treatment. Real-time entertainment streaming is outside scope; initial support belongs to reviewed content or a completed hosted session.

## Store/country decisions

Apple's current guidelines allow IAP-based tipping to developers/digital content providers, but restrict IAP currency used with real-money gaming [S07]. Google describes a narrow direct-tip exception when 100% reaches the creator and no digital benefits are granted; other cases follow its billing requirements [S08]. Google also restricts paid participation for real-world prizes [S09].

Therefore do not route commission-bearing animated gifts through a “100% direct tip” exception. Use approved billing for the actual product classification, and obtain market-specific review before implementing payout-enabled currency. A web checkout is not a universal exemption. These source summaries are deliberately narrow; operating-country law and processor approval remain separate.

The founder's Zimbabwe location matters for merchant incorporation, banking, inbound settlement, tax and payout-provider coverage. No provider has been selected or confirmed to support this exact business or all proposed recipients. Build a launch-market matrix before accepting money.

## Diamond pricing and valuation

Proposed test pack: 1,000 Diamonds for $9.99 in an eligible USD storefront. Do not publish a universal “1 Diamond = $0.01 cash” exchange rate. Different store prices, taxes, discounts and fees mean the net creator allocation can differ. Display the donor's exact gift cost; creator statements display actual USD allocation under the contract.

Each purchase creates a lot recording quantity, receipt, channel, original currency, gross/tax/store deductions, settlement state, valuation basis and remaining quantity. Consume lots deterministically, such as FIFO. If the business instead wants one stable global creator rate, it must explicitly fund any difference and evaluate the liability under counsel/accounting advice.

## Illustrative gift economics

Assumptions only: $9.99 buys 1,000 Diamonds; a 100-Diamond gift uses 10% of that lot; no tax/FX; store fee is 15%; provisional reserve is 5% of post-store net; creator receives 70% of the remaining allocable net.

| Step | Per 100-Diamond gift |
|---|---:|
| Attributed gross purchase amount | $0.99900 |
| Illustrative store fee | $0.14985 |
| Post-store net | $0.84915 |
| Temporary reserve, 5% | $0.04246 |
| Allocable net before reserve release | $0.80669 |
| Creator pending allocation, 70% | $0.56468 |
| Platform allocation, 30% | $0.24201 |

If the reserve is released, distribute it under the same contracted split; it is not secretly platform profit. If consumed by refunds/chargebacks, disclose allocation rules. At a 30% fee assumption, creator provisional allocation is about $0.46503, not $0.70. Store fee rates here are modelling assumptions, not a statement of applicable fee programmes.

Payout/FX fees are additional and displayed before payout. Aggregate high-precision rational allocations and carry rounding residuals; round to USD cents at statement settlement under a documented rule, not on every tiny gift. A buyer's unused Diamonds and unsettled creator amounts are obligations requiring appropriate accounting treatment; professional advice must determine recognition.

## Transaction flow

1. Server confirms donor adult capability, eligible storefront/market, recipient programme and limits before enabling purchase.
2. Verify purchase receipt/event; deduplicate provider transaction.
3. Credit an integer Diamond lot exactly once. Record settlement and reversal exposure.
4. Donor requests gift with idempotency key; reject self-gifts/blocked recipients/limits.
5. Lock required lots and atomically debit Diamonds, create gift and pending allocation event.
6. Notify recipient with non-sensitive receipt; do not imply immediate cash availability.
7. Settlement job matches provider proceeds and risk holds, then moves eligible creator earnings to available.
8. Creator requests payout; validate KYC/contract/country/tax details and amount, reserve earnings.
9. Submit via provider idempotency token; reconcile webhook/provider status.
10. Mark paid only on confirmed settlement; retain an immutable statement and receipt.

## Ledger architecture

Two independent technical asset ledgers:

- Diamond units: issue/credit purchase lot → donor spendable → gift consumption or cosmetic redemption. Each transaction's Diamond entries sum to zero using issuance/system accounts.
- USD minor units: settlement/clearing → reserve → creator pending → creator available → payout held → paid, with platform allocation, fees and reversal entries.

Store purchase-to-gift attribution bridges the ledgers; it is not an arbitrary currency swap. Journal corrections use compensating entries. Never edit a historical balance or silently delete a refund. Derived balances can be rebuilt from entries.

PostgreSQL atomic transactions, unique source keys, row locking/serialisable safeguards and an outbox protect gifts and payout requests. Redis locks alone are insufficient. Enforce no negative donor spendable units. Creator negative adjustment/debt after a late reversal follows disclosed contract rules and blocks new payouts; do not invent available earnings to cover it.

## Limits and settlement proposals

For a pilot, propose an adult daily spend cap, small maximum gift, a 30–60-day hold reviewed against actual settlement/reversal windows, and a $25 minimum payout to limit processing costs. These are examples requiring market/provider testing, not guaranteed sufficient compliance/risk controls. Expose the creator's actual release date and reason for any hold.

Bulk corporate sponsorship is a contract flow, not a way to bypass Diamond limits. New creators have lower limits until proven settlement history. Payout destination changes require strong authentication, notice and cooldown. KYC storage uses provider tokens where possible.

## Fraud and reversals

Risks: stolen cards/store accounts, refund-after-gift, account takeover, self-gifting rings, collusive fake sessions, identity laundering, duplicated webhooks and payout replay. Detect suspicious donor–creator links, velocity and settlement mismatches with proportionate data collection. Human reviewers can hold/suspend commerce separately from ordinary learning.

A refunded lot first revokes unspent units; consumed-unit gifts require earnings reversals/holds. If creator earnings are already paid, contractual recovery and provider handling are required. Reserve sizing depends on observed losses; a 5% example is not a proof of solvency. Reconcile provider settlements and payout totals daily and alert on unexplained variance.

## User-visible screens

Adult donor: actual Diamond balance, pack price, no-cash-value explanation, gift cost/recipient, confirm, receipt/history and support. Creator: pending/held/available/paid USD, gross-to-net statement, deductions, release date, KYC status, payout estimate and dispute route. Child: no wallet, gift purchase or earnings screen.

## Release gate

Do not enable money features until a documented legal/store classification, merchant/creator country coverage, approved provider, signed creator terms, funded reversal policy, tested ledger reconciliation and staffed fraud/support process exist. A territory allowlist and remote kill switch enforce the result. This is a planned feature decision, not a request for permission to draft the pack.
