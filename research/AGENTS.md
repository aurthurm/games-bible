# AGENTS.md — Bible Games implementation instructions

## Mission
Turn this existing product/research handoff into a running, tested, maintainable Bible Games application. **Implement, do not repeatedly rewrite speculative plans.** Prioritise a production-grade vertical slice and demonstrate playable features with automated tests. Continue incrementally until P0 exit criteria are met, then tackle P1 onward.

## First actions (mandatory)
1. Check the whole repository, current git state, framework/tool versions and any existing tests. Preserve existing work and respect uncommitted changes.
2. Read `README.md`, `00-START-HERE.md`, `18-delivery-backlog-acceptance.md`, `HANDOFF/EXECUTION-PLAN.md` and `HANDOFF/MVP-ACCEPTANCE.md`.
3. Confirm source corpus is readable; record hashes and verify canonical book ordering, chapters, verses and unique reference keys using the plan in `08-bible-import-content-pipeline.md`.
4. Inspect `HANDOFF/DECISIONS.md` and `19-decisions-sources-open-questions.md`. Resolve reversible technical choices pragmatically; put unresolved legal/payment/territory issues behind OFF-by-default flags.
5. Implement the next unchecked task, add tests, run relevant checks, update `HANDOFF/PROGRESS.md` with command output and blockers.

## Architecture and quality boundaries
- Mobile: Flutter; local-first SQLite/Drift or similarly migration-safe store; declarative routing, responsive accessible screens, deterministic Dart game engines. Data packs separate from executable game code.
- API: Python 3.12+ FastAPI async, SQLAlchemy 2, Alembic, Pydantic 2, PostgreSQL. Redis for ephemeral room/cache state, reliable durable worker/outbox for persistent jobs. OpenAPI is the contract; generated clients are optional.
- Auth and safety: server owns scores, purchases, permissions and family boundaries; guest offline play should work before registration. Use server-side idempotency keys for attempt sync and billing events.
- Scripture: immutable edition+book+chapter+verse identifiers; always supply evidence with questions; AI cannot invent or silently change passages.
- Gameplay: fixed random seeds, replayable test fixtures, answer normalization and aliases, score validation, no client-side secret answers for competitive sessions.
- Content: draft -> review -> approved -> published -> withdrawn; provenance and editorial audit; never let an author auto-approve their scored public question.
- Financial: NO cash-out implementation or unrestricted gifts in MVP. XP is non-redeemable. Diamonds and creator earnings are distinct ledgers if approved later. Verify current Apple/Google policies, provider country support, tax/privacy and legal advice before switching on.
- Children: minimal personal data, private by default, no child-to-stranger chat or paid gifts; server-enforced profiles and consent where applicable.
- Secrets: env/config only, never commit real credentials, build pipeline and tests must not depend on real paid services.

## Source-of-truth precedence
1. Verified code/tests and documented security/legal requirements for currently enabled features.
2. `HANDOFF/DECISIONS.md` when signed off.
3. Focused numbered plan documents; if conflicting, explain discrepancy in a decision log.
4. `BIBLE-GAMES-MASTER-PLAN.md` is a combined reading copy and may duplicate numbered docs.

## Implementation rules
- Work in vertical slices, including UI, persistence, backend and tests.
- Do not claim a milestone complete based on mock screens or untested endpoints.
- Use feature flags, do not silently defer broken flows.
- Keep all new source under documented top-level directories; avoid massive single files.
- Add health checks, migrations, seed fixtures, local run scripts, CI and observability as features are implemented.
- Keep PRs/commits scoped. Record decisions, actual commands tested, screenshots if available, and open issues.
- Stop high-risk launches on unverified content rights, child privacy, merchant eligibility or real-value prize policy.

## Definition of done
Feature works on a fresh clone using documented setup; tests and lint pass; data and API errors handled; offline/reconnect behavior verified as relevant; auth/access controls covered; accessibility and analytics checked; rollback/flag available; `HANDOFF/PROGRESS.md` updated.
