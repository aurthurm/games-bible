# Execution plan — build order

## Stage 0: Audit and discovery (first engineering task)
- Inspect existing files and git status; recover original plans from `00-START-HERE.md`.
- Verify installed Flutter, Dart, Python, Docker and DB availability; select compatible supported versions based on official current release notes.
- Audit Bible corpus and compare with `source-audit.json`: 66 books, canonical sorting, verse continuity, no repeated refs, source license and edition; store exact hashes.
- Decide monorepo, package names, launch app ID, API version and local data migrations; document in `HANDOFF/DECISIONS.md`.
- Run a no-money pilot: no payouts, no digital currency conversion or age-inappropriate social features.

## Stage 1: runnable end-to-end foundation
- Create `apps/mobile` Flutter shell with theme, five-tab navigation, guest mode, accessibility and error screens matching `03`/`04` docs.
- Create `services/api` FastAPI application with `/health/live`, `/health/ready`, versioned `/api/v1`, config validation, OpenAPI.
- `infra/compose.yaml`: dev Postgres, Redis, object storage only when actually needed; migrations and seed CLI.
- `packages/contracts`: API schema examples and typed models; shared concept not cross-language shared code.
- CI: formatting, Dart/Python tests, migration smoke test; local setup commands.
- Milestone acceptance: fresh developer can run app and API, play one local sample, and see real scripture references.

## Stage 2: authoritative scripture/content pipeline
- Build deterministic corpus parser/importer; explicit book-map IDs; edition registry; immutable verse IDs; release/version hash.
- Export versioned offline SQLite content pack and a lightweight API query service. Implement reader, search/navigation and citation evidence.
- Create authored question schema and JSON schema validation; add 100+ well-reviewed pilot questions before scaling to 400–600 target. Reject duplicates, missing references, multiple correct ambiguous options and unsupported interpretations.
- Add admin editorial draft/review/publish/withdraw with audit trail, even if CLI-only initially.

## Stage 3: P0 game engines
- Finish the Verse: selectable answer and typed aliases, fixed scoring/hints, relevant citation.
- Who Am I?: structured clues with explicit correct identity and verse support.
- Verse Scramble: token ordering with repeated words and punctuation/case rules.
- Find the Evidence: select cited passage with source; no ambiguous distractors.
- Daily Bible Five: playlist of reusable modes, deterministic daily seed, offline completion, repeat prevention.
- Show all games in mobile UI, accessibility semantics, errors/retry and progress. Tests for answer checking and scoring.

## Stage 4: identity, sync, permissions, subscriptions
- Guest progress and profile export; server account linking and profile-bound access.
- Client event UUID/idempotent sync; offline queue with conflict resolution and replay tests.
- Families/adult control and child-safe defaults; prohibit unreviewed social or purchase flows.
- Implement store-billing lifecycle ONLY after verifying merchant/country/platform support and final paid-tier policy; server validates receipts/webhooks, purchase restore/cancel/refund.

## Stage 5: beta and launch
- Test low-memory Android devices, tablet and iOS device targets, poor network, large text, talkback/voiceover, interrupted downloads, timezone changes.
- Rehearse backups and restoration, secrets rotation, security review, regression/content withdrawal and data deletion.
- Pilot with real learners/parents; measure play completion, D1/D7 retention, content reports, crashes and accessibility issues.
- Stage store submission with reviewed rights, privacy policy and correct age disclosures; release incrementally behind flags.

## Stage 6: post-P0 development
- P1: Connections, illustrated Detective with reviewed assets, async friend challenge and private live-hosted quiz.
- P2: rich voice/AI personalization after evaluation; creator review tools.
- P3: conditional creator gifting/diamonds and payouts only after explicit legal and app-store/provider authorization. Never equate game winnings with redeemable funds.

## Suggested repository structure (create as implementation proceeds)
```
apps/mobile/                # Flutter app
services/api/               # FastAPI, models, Alembic migrations
services/worker/            # asynchronous tasks/queues
packages/contracts/         # OpenAPI, JSON schemas, fixtures
content/source/             # supplied KJV markdown; rights review required
content/processed/          # reproducible generated packs (git LFS/release artifacts if large)
content/questions/          # reviewed versioned packs
infra/                     # compose/deploy/IaC
scripts/                   # corpus import/build/quality tooling
tests/                     # end-to-end, security and contract tests
HANDOFF/                   # execution log and acceptance criteria
```
