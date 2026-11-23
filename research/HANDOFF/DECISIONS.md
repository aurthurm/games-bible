# Decision register — update before irreversible choices

| Ref | Proposed default | State | Verification / owner |
|---|---|---|---|
| D01 | Flutter mobile | Confirmed for the client, 2026-11-22 | Flutter 3.50.1 / Dart 3.14.0 on this machine. Expo SDK 54 was compared and not adopted. See the log below. |
| D02 | Hono on Node for rooms | Confirmed for the room server, 2026-11-23 | Official `create-hono` Node template. FastAPI was not started. Fastify was the other candidate. See the log below. |
| D03 | Guest-first and local SQLite scripture/progress | Confirmed for G01 | sqflite schema version 1. Drift remains acceptable later; G01 uses explicit SQL migrations. |
| D04 | Working name VerseQuest | UNRESOLVED | Legal trademark, domain and store search |
| D05 | KJV markdown as source input | BLOCKED for public launch | Edition license, territories, accuracy and metadata audit |
| D06 | Adults/families/groups focus | UNRESOLVED | Pilot customer discovery |
| D07 | No paid gifts, cash payouts or player cash awards in P0 | Decided for safety | Revisit only with legal/app store/provider approvals |
| D08 | Subscriptions after reliable free core | Proposed | Merchant eligibility, platform billing, local jurisdiction |
| D09 | AI used to draft reviewed content, not source scripture | Proposed | Human editorial review and cost/privacy tests |
| D10 | No public free-text chat at launch | Proposed | Moderation capacity, child risk and platform policies |
| D13 | Codex draft art is not clearance | Confirmed 2026-11-23 | Ten PNGs in `apps/mobile/assets/illustrations/`. `licensed` and `publicRelease` are false. The five modes are playable as drafts. |
| D14 | OpenAI may comment on a player's own words | Confirmed 2026-11-23 | The key stays in `OPENAI_API_KEY` outside the repo. The model cannot add a verse id or replace the supplied text. Without a key, those words are not graded. |

For each changed entry, capture date, reasoning, alternatives, approvals, affected systems and rollback path. Avoid treating price and revenue scenarios as market facts.

## 2026-11-22 — client and backend for the first game

**D01 / D11 — stay on Flutter.** Expo (SDK 54, React Native 0.81) can do this quiz: `expo-sqlite` is a real offline store, and RevenueCat supports Expo purchases from a dev build. That does not improve the product. The MVP engines are deterministic text, chips, and ordering, with later illustrated scenes. Those rules live in one Dart library and are tested without a device. Downloadable packs are data, and the engines ship with the app. Expo's EAS Update would let JavaScript rules change outside a store build, which cuts against that boundary. The planning package, the `GameEngineAdapter` contract, and the installed toolchain are already Flutter. Nothing in the repo is React Native. Rollback is to keep the pure scoring library and rebuild the widgets; no server contract depends on the client yet.

Tradeoff accepted: we do not get Expo's over-the-air JavaScript updates or a JavaScript hiring pool. Content updates the plan actually wants are versioned data packs, which the Flutter app can load without a code push.

**D02 / D12 — no backend for Finish the Verse.** The first game is guest, offline, untimed practice. The phone is the authority for that practice XP. A server is not required to deal a question, check it, show the verse, or resume. Multiplayer is specified as a later identical-pack duel and private live rounds. Competitive scores, hidden answer keys, accounts, family permissions, receipt validation, and editorial withdraw-to-clients are what require FastAPI, PostgreSQL, and idempotent sync. Those stay off. Building the API now would not make this round playable.

**D05 — unchanged block.** The starter pack quotes the supplied Pure Cambridge Edition file and records `unresolved-not-for-public-distribution`. The app is not a store release. Payments, diamonds, gifts, payouts, AI quotations, and child social play are compile-time flags set to off.

## 2026-11-23 — room server runtime

**D02 — Hono, not FastAPI.** Aurthur asked for the server that rooms need, and asked for Hono or Fastify through the official project scaffold. FastAPI had not been started. The official command `npm create hono@latest services/api -- --template nodejs` created the Node service. Hono was chosen over Fastify because that scaffold is the one the project already matches: a small TypeScript HTTP app plus the official `@hono/node-ws` upgrade. Fastify remains a rollback if the plugin ecosystem becomes the reason to move. Rollback of the whole server is to stop the process; the phone build does not call it.

The phone remains the authority for practice XP. Room points are a separate score for that room. The server does not send verse text. It sends a reference and a verse id after an answer or a reveal, and the phone shows the verse it already stored.

One process hosts every tenant. `global` is the shared tenant and its rooms are still private by code. An organization tenant only answers to its members. SQLite holds the durable event log for this process. A second process would need a shared database and a shared fan-out bus; Redis was not added ahead of that. Payments, child profiles, generated scripture, and public scripture distribution stay out of this service.

## 2026-11-23 — draft illustrations

**D13 — draft art is not clearance.** Codex CLI generated ten PNGs for Bible Detective, Escape the Bible Room, Journey Through the Bible, Character Quest, and Artifact Adventure. They live in `apps/mobile/assets/illustrations/` with `licensed: false` and `publicRelease: false`. The pictures are not a licence, not an editorial review, and not a claim about how a person looked. The five modes can be played on the phone with those drafts. A reviewer has still not approved the pictures. Payments, accounts, and generated scripture stay off.

## 2026-11-23 — OpenAI for a player's own words

**D14 — OpenAI compares words with the supplied verse.** Explain It Simply, Retell the Story, and Bible Analogy Challenge let someone type their own words. The phone sends those words to the room server. The server sends OpenAI only the sentences already stored from the supplied KJV file, with the verse ids those sentences already have. The model may say which of those ids the words cover, and may add a short comment. The server drops any verse id the model invents. A comment that uses Bible diction and is not in the supplied text is dropped. The verse on screen stays the supplied text. Practice XP for the words is 100 only when that check marks a supplied verse, and 0 when it does not. If `OPENAI_API_KEY` is missing, the phone says the words are not graded and the choice or the event order can still be scored. The key is not stored in the repository. The model name defaults to `gpt-4.1-mini` and can be overridden with `OPENAI_MODEL`.
