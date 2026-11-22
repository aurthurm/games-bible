# Backend architecture and repository structure

## Start as a modular monolith

Use FastAPI, Pydantic, SQLAlchemy, Alembic and PostgreSQL. Deploy an API process and a separate background worker from the same versioned source. Add Redis for room presence/pub-sub, rate limiting and a task queue when those features ship. PostgreSQL remains the durable source of truth; Redis is not the financial ledger.

FastAPI supports asynchronous WebSocket endpoints [S05]. Async handlers should await I/O and avoid blocking OCR, audio conversion or heavy generation on the API loop. Background jobs handle those workloads; publish durable completion states rather than relying on a disconnected HTTP request.

## Proposed tree

```text
services/api/
  app/
    main.py
    core/
      config.py          # typed env configuration; secret references
      auth.py            # verified identity, profile/capability context
      database.py
      security.py
      observability.py
      errors.py
    modules/
      identity/          # adult accounts, devices, profile membership
      families/          # parent/child controls and consent
      scripture/         # immutable translations/verses and search
      catalogue/         # game definitions, published packs, manifests
      sessions/          # practice sessions, verification, scoring
      progress/          # mastery, achievements, sync events
      challenges/        # private asynchronous play
      rooms/             # live rounds, presence, snapshots
      groups/            # organisation membership and host rights
      billing/           # purchase verification and entitlement lifecycle
      ai/                # gateway, prompts, agents, rubrics, budgets
      editorial/         # draft/review/publish/withdraw
      moderation/        # reports, blocks and cases
      creators/          # contracts, attribution, statements; later
      economy/           # immutable ledger and gifts; later
      payouts/           # provider adapter and reconciliation; later
      analytics/         # minimised product events, aggregate jobs
      support/           # support cases, restricted diagnostics
    integrations/
      auth_provider/
      subscriptions/
      object_storage/
      speech/
      ai_providers/
      payouts/
    shared/
      events.py
      ids.py
      pagination.py
      money.py           # integer minor units, asset identity, rounding
    tests/
services/worker/
  worker.py
  jobs/
    content_generation.py
    validation.py
    publication.py
    media_processing.py
    billing_reconciliation.py
    progress_rollups.py
    creator_statements.py
    payout_reconciliation.py
infra/
  containers/
  migrations/
  environments/
  runbooks/
```

Each module has router, schemas, service, repository, models and policy files as needed. Routers orchestrate authentication/validation; services enforce domain rules; repositories implement persistence. Keep cross-module access behind services or typed events. Do not create a microservice per game.

## Request context and permissions

Every request resolves account, acting profile, family/group membership, region eligibility, capabilities and correlation ID. Account roles do not automatically expose all child profiles or groups. Authorisation checks resource ownership on every access. A moderator can inspect a report's scoped content without gaining billing/child export rights.

Adult capabilities include account management and permitted purchases; child capabilities are restricted server-side. Group hosts can manage their rooms and assignments, not users' private journals. Creator approval and payout eligibility are separate capabilities. Money operations require recent authentication and stronger checks.

## Key boundaries

Scripture is immutable versioned content. Editorial writes drafts but cannot mutate published verse text. Session scoring reads approved content/rules. AI cannot publish, change balances or approve payouts. Billing consumes verified provider events; creator earnings consume settled financial allocations. Analytics never rewrites progress or earnings.

Use a transaction outbox: commit a domain state change and its event in one database transaction; a worker publishes the event. Consumers deduplicate by event ID. External network calls do not occur while holding long financial database locks.

## Deployment topology

```mermaid
flowchart TD
  App["Flutter app"] --> API["FastAPI API"]
  Admin["Restricted admin console"] --> API
  API --> DB["PostgreSQL"]
  API --> Cache["Redis and room events"]
  API --> Media["Object storage and CDN"]
  Worker["Background workers"] --> DB
  Worker --> Media
  Worker --> AI["AI and speech providers"]
  Providers["Billing and payout providers"] --> Hooks["Verified webhook ingestion"]
  Hooks --> DB
```

Start in one hosting region close enough to the first real audience; benchmark rather than assuming a specific continent is best. Run staging separately. Place public media behind a CDN and private payout/KYC material behind scoped access. Retain immutable art manifests and content revisions.

## Scaling triggers

Measure API latency, connection count, worker queue age, DB load and room fan-out. Scale worker concurrency separately from API replicas. Stateless API replicas share PostgreSQL and a room coordination layer. Redis pub/sub alone is not replayable; durable room state/snapshots and event sequence records recover dropped messages. At higher scale, partition rooms by owner node/region and use durable streams for events where necessary.

Do not promise 200-player rooms before load testing. Start with a tested cap such as 20 for family/group pilots; raise to 50 or 100 only after observed results and capacity budgets. A commercial plan's stated cap must match what operations can support.

## Idempotency and failures

Mutating purchase, gift, answer and payout endpoints accept an idempotency key scoped to actor/action. Store a request hash and outcome; same key with changed payload is a conflict. Payment provider transaction IDs and payout transfer IDs also have unique constraints. Out-of-order webhooks reconcile using provider state/version, not arrival order.

A repeated user tap returns the original result. If external payout outcome is unknown, mark it uncertain/reconcile; never automatically release the hold and create a new transfer. Dead-letter failed jobs and expose scoped retry controls with audit trails.

## API conventions

Version under `/v1`; opaque stable IDs; UTC ISO timestamps; cursor pagination; structured errors `{code,message,request_id,retryable}`. Long AI/media jobs return 202 plus job ID, and optional streaming endpoints provide partial UI feedback. Rate limits differ by anonymous/account/profile/room/costly action. Never return hidden answer keys to a live player before reveal.

## Configuration

Environment configuration owns DB, Redis, storage and provider credentials. Product configuration owns game availability, pack schedules, AI quotas, payout-country allowlists and pricing-copy variants. Treat important changes as versioned audited records. Store secret values in a secret manager; admin screens configure model/provider references, not expose saved keys.
