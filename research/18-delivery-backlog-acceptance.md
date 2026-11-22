# Delivery backlog and acceptance criteria

## P0 epics

| Epic | Deliverable | Minimum acceptance |
|---|---|---|
| E01 Source registry/import | Versioned 66-book KJV dataset | Exact local audit reproducible; explicit canonical order; rights status recorded |
| E02 App shell | Five tabs, guest onboarding, profiles | New guest completes sample without account; large text works |
| E03 Scripture/evidence | Offline reader and evidence sheet | All launch refs resolve; exact text never generated |
| E04 Game engines | Answer, clues, ordering, evidence, playlist | Golden scoring tests pass; repeated tokens/aliases covered |
| E05 Launch content | 400–600 reviewed items target | Every published item has reviewer/evidence; no unresolved severe errors |
| E06 Progress/sync | Local events, mastery, resume | Retries do not duplicate XP; offline session restores revision |
| E07 Downloads | Signed/versioned packs | Interrupted/corrupt download recovers without partial publish |
| E08 Identity/family controls | Adult account and managed profiles | Cross-family access rejected; child purchase controls enforced server-side |
| E09 Subscriptions | Store purchase/restore/lifecycle | Pending/renew/cancel/refund events verified and deduplicated |
| E10 Editorial console | Draft/review/publish/withdraw | Author cannot self-approve public scored content |
| E11 Safety/support | Report, privacy/export/delete, support | Reports trace content revision; personal data minimised |
| E12 Release operations | CI, monitoring, backup, beta | Recovery drill and important device flows pass |

## P1 epics

E13 Connections: solve/check unique grouping boards and accessible interaction. E14 Detective: at least two independently reviewed solvable cases with labelled fiction and object-list alternative. E15 Async challenge: same immutable rules, scoped invites, verified symmetric results. E16 Private live quiz: tested 20-player capacity, reconnect, host loss, no early solution leaks. E17 Family mixed-level: parent-approved roster and fair cooperative goals. E18 Group plans: actual useful host features and a verified billing route.

Do not release all P1 features at once if quality/support capacity is inadequate. Use flags and pilot cohorts.

## P2/P3 epics

Word/grid/party/journey engines; speech/feedback with evaluated accents and privacy; creator authoring/review; revenue attribution/statements; geography/licensed maps; cooperative state; specialised conversational modes. Gifts and payouts are separate conditional epics with their own country/store/provider release gate.

## Representative user stories

- As a guest, I can play a complete starter game offline and see source evidence without subscribing.
- As a learner, I can review mistakes and practise the same topic without losing unrelated progress.
- As a parent, I can select a child's content and stop purchases/open interactions from that profile.
- As a friend, I can join a private challenge without exposing my contact information.
- As a host, I can start a room, remove a disruptive participant and recover after a brief disconnect.
- As a subscriber, I can restore purchases and understand renewal/expiry before spending.
- As an editor, I can detect unsupported answers and withdraw a broken revision.
- As an approved creator, I can see how a payable amount was calculated and dispute an adjustment.

## Critical scenarios

| Scenario | Expected result |
|---|---|
| Same offline event uploaded three times | One stored attempt and one progression effect |
| Two simultaneous Diamond gifts exceed balance | At most affordable transactions succeed; no negative spendable balance |
| Duplicate purchase webhook | One credit/entitlement update |
| Payout request times out after provider acceptance | UNKNOWN/PROCESSING with reconciliation; no second transfer |
| Child calls gifting endpoint directly | Authorisation denied even if screen was bypassed |
| A user changes acting profile in request | Server verifies legitimate membership |
| Live player receives pack before answer lock | No solution fields or revealing evidence delivered |
| Crossword/group pack has alternate solution | Accepted alternatives defined or pack withheld |
| AI invents a reference | Validation fails; no publication |
| Scene download interrupted | Starter games remain usable; scene repairs/resumes |
| Subscription cancels renewal | Access persists until actual expiry |
| Critical question withdrawn during challenge | Equal cancellation/adjustment for all players |

## Definition of done

A feature has explicit scope, tested domain rules, ownership authorisation, operational states, accessible UI, meaningful evidence/content checks, telemetry without unnecessary personal text, error recovery and documentation. Relevant billing/financial/provider tests pass before money-related release. Screens that look complete but cannot recover from a failed request are not done.

## Release checklist

Source/rights and editorial sign-off; store screenshots/privacy labels; age rating based on actual content; purchase review notes and test account; account export/delete; support contact and hours; dependency/secrets review; migration rollback strategy; backup recovery; device accessibility; monitor dashboards; feature kill switches; clear subscriptions/terms. Commerce adds country/provider sign-off and reconciled ledger/settlement tests.

## Questions to resolve during discovery

Which audience returns most? Do players prefer scripture recall, reasoning or adventures? Will parents pay for family profiles? Do leaders host repeatedly? What is the actual content production rate? Which devices/network conditions are common? Which prices convert without excessive refunds? Can merchant/payout operations support intended territories? Resolve these with observation and concrete provider/legal checks, not additional speculative features.
