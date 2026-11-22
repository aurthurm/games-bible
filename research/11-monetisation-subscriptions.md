# Monetisation, subscriptions and entitlements

## Recommended revenue order

1. Individual and Family subscriptions with ongoing reviewed packs/adventures.
2. Group hosting/organisation subscriptions after useful private multiplayer exists.
3. Optional clearly priced standalone adventure packs for non-subscribers.
4. Approved creator marketplace and contributor payouts once editorial operations are stable.
5. Conditional adult-to-creator gifts only after country, store, processor and settlement validation.

Do not build revenue forecasts around Diamonds before a creator audience exists. Reading scripture remains useful free; charge for a designed experience and sustained content production.

## Proposed USD pricing experiments

| Offer | Monthly | Annual | Scope |
|---|---:|---:|---|
| Free | $0 | $0 | KJV reader, starter packs, Daily Five, local progress |
| Individual | $3.99 | $29.99 | All first-party premium packs, personalisation, bounded AI, downloads |
| Family | $6.99 | $59.99 | Up to 6 managed profiles, family play, pooled AI quota |
| Group Starter | $19 | $190 | Host dashboard, up to tested 20-player rooms, pack selection |
| Group Plus | $39 | $390 | Higher tested capacity, assignments and multiple hosts; later |
| Organisation | Quote | Quote | Multi-group administration, support and contractual capacity |
| Standalone case/pack | $1.99–$4.99 proposed one-time | — | Permanent pack access under terms; no ongoing AI promise |

These are hypotheses, not current store listings. Use localised storefront prices and test willingness to pay by audience. Annual plans recognise monthly revenue at annual price/12; annual cash receipts are not one month's MRR. Do not offer $29.99 lifetime access to an unlimited ongoing AI service.

Comparable public prices checked 8 October 2026: Evangelical Bible Trivia advertises $2.99/month and $24.99/year [S11]; PASCUA advertises $3.99/month and $19.99/year [S12]. These establish price context, not sales, margins or market size.

## Entitlement matrix

| Feature | Free | Individual | Family | Group host |
|---|---|---|---|---|
| Bible reading/evidence | Yes | Yes | Yes | Yes |
| Starter practice packs | Yes | Yes | Yes | Yes |
| Daily Five | Yes, curated daily | Yes | Yes | Yes |
| First-party premium library | Rotating samples | Yes | Yes for profiles | Host pack access; attendee session access |
| Premium offline downloads | Starter only | Yes | Yes | Selected host-session packs |
| Live AI actions | Small trial/none initially | Proposed 30/month | Proposed 100 pooled/month | Separate fair-use quota |
| Receive private challenge | Yes within safe scope | Yes | Yes | Yes |
| Host recurring group rooms | Small trial when released | Small friend rooms | Private family rooms | Tested licensed capacity |
| Assignments/group summaries | No | No | Parent summary only | Scoped group summary |
| Creator earnings/gifting | Not implied | Not implied | Child profiles excluded | Separate adult eligibility |

Members do not need to individually subscribe to answer questions in a host-funded room. Host access does not give them perpetual ownership of the full premium library. Ranked timing, hints and scoring are identical regardless of plan.

Avoid overlapping subscriptions: show current access and route Individual → Family as a clear upgrade. Group billing is a separate organisational purchase rather than a personal upgrade. Child profiles never purchase.

## Purchase flow

Fetch real store offerings → render local prices/duration/trial terms → parent/adult confirmation → provider purchase → backend verification → grant scoped entitlement → receipt/history. Store restore and subscription management must be easy to find. Use RevenueCat if it reduces integration effort, while keeping account mapping and webhook reconciliation under your control [S06].

Native digital purchases default to the applicable store billing route; external billing programmes/exceptions are storefront-specific and require a fresh review. Do not assume a consumer game becomes an exempt enterprise app because a church buys it. Google distinguishes qualifying direct tips from digital purchases [S08]; paid content and gift animations may change classification. File 19 links current policy sources.

## Lifecycle and offline access

Purchase pending: no duplicate charge attempts, clear pending status. Active: grant library access. Cancelled renewal: retain until term ends. Grace/billing retry: follow provider status and documented access policy. Expired/refunded/revoked: update entitlement and prevent new premium downloads. Restore on another device resolves verified account ownership.

Offline paid access uses a signed licence renewed online, proposed 30-day maximum for subscription content. This is a product proposal: explain the reconnection requirement before purchase and avoid deleting paid data abruptly mid-session. Permanent standalone packs use their own entitlement type. Offline clients may retain readable content briefly after a remote revocation; do not claim perfect DRM.

## Advertising and sponsorship

Prefer no advertising in initial family positioning. If tested later, restrict to carefully reviewed adult contextual placements; no behavioural ads in child experiences. Do not interrupt evidence reading with full-screen ads or require children to watch ads to learn. Sponsor a themed event or content pack with clear disclosure; sponsorship cannot influence scripture answers.

## Purchase UX principles

No weekly-subscription trap, countdown pressure, preselected expensive offer or spiritual guilt. Display annual total prominently. Paid packs explain content and whether AI/network is required. A subscription does not include unlimited creator tips. Refund/support routes are clear. Do not call creator payments charitable donations unless the actual arrangement qualifies.

## Operating dashboard

Track active entitlements, renewal/cancellation, refunds, payment failures, channel fees, support volume and AI cost per plan. Reconcile store data daily. Do not treat client purchase success screens or gross Diamond sales as verified company revenue.
