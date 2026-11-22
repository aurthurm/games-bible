# Decision register — update before irreversible choices

| Ref | Proposed default | State | Verification / owner |
|---|---|---|---|
| D01 | Flutter mobile | Confirmed for the client, 2026-11-22 | Flutter 3.50.1 / Dart 3.14.0 on this machine. Expo SDK 54 was compared and not adopted. See the log below. |
| D02 | FastAPI + SQLAlchemy 2 + PostgreSQL | Deferred, still the backend when a server is required | No API in the G01 slice. Versions stay unpinned until the first server feature. |
| D03 | Guest-first and local SQLite scripture/progress | Confirmed for G01 | sqflite schema version 1. Drift remains acceptable later; G01 uses explicit SQL migrations. |
| D04 | Working name VerseQuest | UNRESOLVED | Legal trademark, domain and store search |
| D05 | KJV markdown as source input | BLOCKED for public launch | Edition license, territories, accuracy and metadata audit |
| D06 | Adults/families/groups focus | UNRESOLVED | Pilot customer discovery |
| D07 | No paid gifts, cash payouts or player cash awards in P0 | Decided for safety | Revisit only with legal/app store/provider approvals |
| D08 | Subscriptions after reliable free core | Proposed | Merchant eligibility, platform billing, local jurisdiction |
| D09 | AI used to draft reviewed content, not source scripture | Proposed | Human editorial review and cost/privacy tests |
| D10 | No public free-text chat at launch | Proposed | Moderation capacity, child risk and platform policies |

For each changed entry, capture date, reasoning, alternatives, approvals, affected systems and rollback path. Avoid treating price and revenue scenarios as market facts.

## 2026-11-22 — client and backend for the first game

**D01 / D11 — stay on Flutter.** Expo (SDK 54, React Native 0.81) can do this quiz: `expo-sqlite` is a real offline store, and RevenueCat supports Expo purchases from a dev build. That does not improve the product. The MVP engines are deterministic text, chips, and ordering, with later illustrated scenes. Those rules live in one Dart library and are tested without a device. Downloadable packs are data, and the engines ship with the app. Expo's EAS Update would let JavaScript rules change outside a store build, which cuts against that boundary. The planning package, the `GameEngineAdapter` contract, and the installed toolchain are already Flutter. Nothing in the repo is React Native. Rollback is to keep the pure scoring library and rebuild the widgets; no server contract depends on the client yet.

Tradeoff accepted: we do not get Expo's over-the-air JavaScript updates or a JavaScript hiring pool. Content updates the plan actually wants are versioned data packs, which the Flutter app can load without a code push.

**D02 / D12 — no backend for Finish the Verse.** The first game is guest, offline, untimed practice. The phone is the authority for that practice XP. A server is not required to deal a question, check it, show the verse, or resume. Multiplayer is specified as a later identical-pack duel and private live rounds. Competitive scores, hidden answer keys, accounts, family permissions, receipt validation, and editorial withdraw-to-clients are what require FastAPI, PostgreSQL, and idempotent sync. Those stay off. Building the API now would not make this round playable.

**D05 — unchanged block.** The starter pack quotes the supplied Pure Cambridge Edition file and records `unresolved-not-for-public-distribution`. The app is not a store release. Payments, diamonds, gifts, payouts, AI quotations, and child social play are compile-time flags set to off.
