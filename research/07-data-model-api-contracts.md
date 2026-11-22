# Data model, API contracts and state machines

## Storage conventions

Use opaque UUIDs for business records and stable canonical IDs for scripture references. Store monetary values as integer minor units with currency; diamond quantities are integer units of a different asset. Never add USD and Diamonds or use floats for ledger amounts. Use UTC for system events and IANA timezones for daily scheduling. Published content revisions are immutable.

## Core tables

| Area | Tables / important columns | Ownership and invariants |
|---|---|---|
| Identity | accounts, auth_identities, devices, sessions | External verified subject unique; credentials never stored as plaintext |
| Profiles | profiles(account/family, type, age_band), families, family_members | Child belongs to managed family; explicit acting profile |
| Consent | consents(scope, policy_version, parent, timestamp, revocation) | Versioned evidence; permissions recomputed on revocation |
| Groups | groups, group_members(role/status), group_invites | Scoped host/member permissions |
| Scripture | translations, books(canonical_order), chapters, verses(text/hash) | Unique translation/book/chapter/verse; original text immutable |
| Annotations | entities, aliases, events, event_edges, evidence_spans | Reviewer/provenance retained; spans bound to text revision |
| Catalogue | game_definitions, packs, pack_revisions, media_assets | Revision includes schema/renderer/rule versions |
| Questions | items, item_revisions, options, item_evidence | Evidence for every scored item; solution visibility controlled |
| Sessions | game_sessions, session_rounds, answer_events, score_events | Submission UUID and round/actor unique rules |
| Progress | practice_events, skill_rollups, achievements, saved_verses | Deduplicate events; rebuild derived rollups |
| Downloads | pack_licences, device_pack_status | Signed bounded grants; licence is not billing truth |
| Challenges | challenges, challenge_players, invites | Same pack/rules; one final attempt per player unless declared |
| Rooms | rooms, room_members, room_rounds, room_events, room_snapshots | Server sequence and deadlines; tested capacity |
| Billing | purchases, subscriptions, entitlement_grants, webhook_events | Unique provider/event/transaction; scopes account/group |
| AI | ai_jobs, rubric_versions, prompt_versions, usage_records | Grounding refs, model/config version, token/cost budget |
| Editorial | submissions, reviews, publication_events, withdrawals | Author and reviewer distinct for public scored content |
| Safety | reports, blocks, moderation_cases, enforcement_events | Least-privilege case access |
| Creators | creator_contracts, pack_attributions, statements, allocations | Versioned revenue terms; public status separate from KYC |
| Economy | ledger_accounts, ledger_transactions, ledger_entries, diamond_lots, gifts | Entries balance by asset; atomic spend; unique source IDs |
| Payouts | payout_profiles, payout_requests, provider_transfers, reconciliations | Eligible available earnings only; identity tokenised |
| Platform | outbox, audit_events, idempotency_records, feature_configs | Append-only events, deduplication and rollout traceability |

Initial migrations implement only P0 tables and reserve naming/contracts for later modules. Do not ship a complicated unused payout stack in the first release.

## Representative published item

```json
{
  "item_id": "item_genesis_joseph_001",
  "revision": 1,
  "game_id": "G28",
  "mechanic": "evidence",
  "translation_id": "kjv-pce-source-v1",
  "prompt": "Which passage supports the claim that Joseph was sold by his brothers?",
  "difficulty": "starter",
  "age_band": "family-reviewed",
  "evidence_refs": ["GEN.37.28"],
  "review_status": "approved",
  "rule_version": "evidence-choice-v1"
}
```

This is a structural example, not a finished question pack. The player DTO adds the choices needed to play and omits the solution fields until reveal. Server/editor DTOs contain correct option IDs and detailed evidence. Separate schemas prevent accidental solution leakage.

## Session request and answer

```json
{
  "profile_id": "profile_example",
  "game_id": "G03",
  "pack_revision_id": "pack_example_r1",
  "mode": "practice",
  "rules": {"difficulty": "starter", "timer": false},
  "client_request_id": "uuid-example"
}
```

```json
{
  "round_id": "round_example",
  "answer": {"entity_id": "person_joseph_son_of_jacob"},
  "client_event_id": "uuid-answer-example",
  "content_revision": 1
}
```

IDs shown as `example` placeholders are explanatory. Production uses generated UUIDs except stable content IDs. The server calculates scoring; a supplied client score is ignored. A rejected round produces a typed reason without revealing the answer early.

## Proposed API surface

| Method/path | Purpose | Permission |
|---|---|---|
| GET `/v1/catalogue/games` | Released game capabilities | Guest/profile |
| GET `/v1/packs` and `/packs/{id}/manifest` | Search and compatible revisions | Profile/entitlement |
| GET `/v1/scripture/books` and `/verses` | Reader and evidence | Guest/profile |
| POST `/v1/sessions` | Start approved session | Acting profile |
| POST `/v1/sessions/{id}/answers` | Submit typed answer | Session member |
| GET `/v1/sessions/{id}/results` | Verified or practice summary | Session owner/member |
| POST `/v1/sync/events` | Idempotent offline practice merge | Acting profile |
| GET `/v1/profiles/{id}/progress` | Profile learning summaries | Owner/authorised parent |
| POST `/v1/challenges` and `/challenges/{id}/join` | Private async invitation | Eligible circle member |
| POST `/v1/rooms` and `/rooms/join` | Create/join private lobby | Eligible host/member |
| WS `/v1/rooms/{id}/events` | Authenticated room actions/snapshots | Room membership |
| POST `/v1/ai/jobs` and GET `/ai/jobs/{id}` | Bounded feedback/generation task | Profile capability/quota |
| POST `/v1/billing/verify` | Verify provider purchase token | Adult purchaser |
| GET `/v1/billing/entitlements` | Active scoped access | Account/profile |
| POST `/v1/webhooks/{provider}` | Signed provider ingestion | Provider authentication |
| POST `/v1/reports` and `/blocks` | Report content/user | Profile |
| POST `/v1/creator/submissions` | Submit versioned draft | Approved author capability |
| GET `/v1/creator/statements` | Pending/available earnings | Creator only |
| POST `/v1/gifts` | Conditional diamond spend | Eligible adult donor |
| POST `/v1/payouts` | Request eligible earnings transfer | Verified adult creator |
| POST `/v1/account/export` and `/delete` | Privacy actions | Recent authentication |

Admin editorial, moderation and finance endpoints use separate audiences/roles. Do not trust a frontend `/admin` route to enforce access.

## State machines

Solo session: CREATED → ACTIVE ↔ PAUSED → COMPLETED; optional ABANDONED/INVALIDATED. Resume pins pack revision.

Editorial: DRAFT → SUBMITTED → CHECKING → IN_REVIEW → CHANGES_REQUIRED or APPROVED → PUBLISHED → WITHDRAWN. Published edits create a new revision.

Live room: LOBBY → STARTING → ACTIVE ↔ HOST_PAUSED → COMPLETED → CLOSED. Each round has OPEN → LOCKED → REVEALED → FINAL. A scheduled room-expiry closes orphaned lobbies.

Subscription: PENDING → ACTIVE → GRACE or CANCELLED_RENEWAL → EXPIRED; REFUNDED/REVOKED can override access. Map actual provider states explicitly. Cancelled renewal is not immediate expiry.

AI job: QUEUED → RUNNING → SUCCEEDED, FAILED, TIMED_OUT or CANCELLED. A cancelled UI stream need not imply provider cancellation; reconcile usage before retry.

Gift: REQUESTED → COMMITTED → SETTLEMENT_PENDING → SETTLED or REVERSED/HELD. Diamond debit is atomic with gift creation; earnings become available only under settlement policy.

Payout: REQUESTED → ELIGIBILITY_CHECK → HELD → SUBMITTED → PROCESSING → PAID; FAILED/RETURNED/UNKNOWN require reconciliation before releasing or reusing funds.

## Financial constraints

Every ledger transaction balances within one asset. Unique source key prevents duplicate purchase credit, gift or payout. Lock/spend diamond lots atomically; no negative donor spendable balance. Lot provenance records purchase price, store channel and settlement status. Gift allocation links consumed lots to pending creator USD payable.

Creator statements are immutable once finalised; corrections are separate debit/credit adjustments. Payout has a unique provider idempotency token. Only a settled transfer can move earnings from held to paid. Accounting recognition of liabilities/revenue requires professional review of the actual contract; the technical ledger is not a declaration of accounting treatment.

## Retention and deletion

Separate personal profile data from immutable financial records. Deletion removes/anonymises learning/social data under policy, revokes sessions and preserves only financial/legal records genuinely required. Avoid cascading account deletion through money/audit tables. Store the reason and retention expiry for each exception. Content authorship can be pseudonymised without invalidating evidence provenance.
