# Bible Games — developer handoff

**Status:** Planning package restored from the 8 October 2026 baseline. A local Flutter guest build lives in `apps/mobile`: the four P0 engines, Daily Bible Five, the local P1 rounds, and the local P2 rounds that can be checked from a verse. A Hono room server lives in `services/api` for private rooms and organization tenants. The phone build does not call it. Scene art, open-ended grading, payments, and a public scripture release stay off. See `HANDOFF/PROGRESS.md`.

## Begin here
1. Read `AGENTS.md` and `HANDOFF/EXECUTION-PLAN.md`.
2. Read `00-START-HERE.md`, `18-delivery-backlog-acceptance.md`, `19-decisions-sources-open-questions.md`.
3. Review `visuals/ui-preview.html` (illustrative only), `visuals/mobile-screen-board.png`, and `game-catalogue.json`.
4. Follow the acceptance criteria in `HANDOFF/MVP-ACCEPTANCE.md` and keep `HANDOFF/PROGRESS.md` current.
5. Begin code in `apps/mobile`, `services/api`, `services/worker`, `packages/contracts`, `infra`, and `tests` when implementation starts. Preserve the original planning documents.

## Product
One cross-platform Bible-game app (working name **VerseQuest**, NOT trademark-cleared) with 50 aspirational modes, offline scripture and reusable mechanics. **P0 launch** is a playable, polished subset: Finish the Verse, Who Am I?, Verse Scramble, Find the Evidence, plus the Daily Bible Five playlist. Free guest-first onboarding, local progress, verified citations and content moderation precede multiplayer, diamonds, real-money payouts and advanced AI.

## Package
Original 21 numbered planning docs, combined master plan, machine-readable catalogue, revenue CSV, source audit, visual prototypes, and original KJV input are under this folder. Added `AGENTS.md` and `HANDOFF/` give a new engineering agent a reproducible work order.

**Important:** `content/source/bible-kjv-full.md` is a supplied source corpus, not proof of publication rights in all territories or of edition correctness. Verify rights and text/format before public release; never substitute AI-generated text for scripture.

## Developer environment (target, not implemented)
Flutter + Dart mobile, FastAPI/Python API, PostgreSQL, Redis and durable jobs, object storage for assets, optional PydanticAI for offline-generated reviewed content. Use Docker Compose for local infrastructure. Do not introduce paid features, real payouts, external AI spending or public hosting without approved configuration and gates.

## Getting started
`git status` / inspect first; do not overwrite existing code. In a NEW blank repository, initialise a monorepo only after recording decisions in `HANDOFF/DECISIONS.md`. See `HANDOFF/EXECUTION-PLAN.md` for tasks in order. This package deliberately does not pretend that scaffolding was implemented.

## Provenance
Recovered from the original `Bible-Games-Complete-Planning-Pack.zip` previously prepared for this project, plus the supplied KJV markdown source. Prepared 2026-11-22. Policies/prices/vendor versions require fresh checks at implementation time.
