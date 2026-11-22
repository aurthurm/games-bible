# Infrastructure, quality assurance and operations

## Environments

Development uses containerised API/PostgreSQL/worker and seeded reviewed fixtures. Staging is isolated from production identities, live billing and financial transfers. Production uses managed PostgreSQL if affordable, object storage/CDN, API and worker services, secrets and monitoring. Redis arrives with live rooms/queue needs.

Infrastructure-as-code records environment differences. Database migrations are versioned and tested. Native releases use staged rollout and content compatibility; backend deployment cannot assume every phone updates immediately. Maintain supported schema/renderer versions and remote feature flags.

## CI/CD pipeline

Static formatting/types → unit/domain checks → import/content validation → migration checks → API contract tests → app build → important integration journeys → staging smoke → controlled production release. Signed mobile builds keep certificates private. Dependency scanning and secret checks run on changes; monitor important vulnerabilities and patch promptly.

Start with a simple reliable pipeline. Do not build Kubernetes solely to host the first five game modes. Scale deployment complexity in response to measured reliability/capacity needs.

## Meaningful tests

- Bible parser catches unknown books, duplicate keys, gaps, text mutation and malformed header handling.
- Golden scoring vectors cover aliases, repeated tokens, exact/normalised comparison, hint penalties and tie rules.
- Pack tests prove all refs/assets exist, scenes are solvable and group puzzles have accepted partitions.
- Access tests reject cross-account, cross-family, wrong-profile, non-host and non-creator actions.
- Sync tests deduplicate offline events and merge without duplicated mastery/XP.
- Room tests cover clock offset, reconnect gaps, duplicate submissions, host loss and no early answer leakage.
- Billing tests use sandbox events for pending, renew, cancel, grace, refund and out-of-order notifications.
- Financial tests, only before that feature launches, prove ledger balance, concurrent spend rejection, reserve reversal and no duplicate external transfer.
- AI tests cover citations, unsupported claims, prompt injection, age restrictions, feedback uncertainty and provider failure.
- Device tests cover text scale, screen reader, reduced motion, low storage/network and Android lifecycle interruptions.

Content validation is as important as code tests. A test asserting that a model response has JSON fields does not prove its Bible answer is correct.

## Observability

API: latency/error rate/auth failures. Workers: queue age, retries, dead letters. Content: publication/withdrawal/report rate. App: crashes, slow sessions, download failures. Multiplayer: join failure/reconnect/round fan-out. AI: cost/tokens/timeouts/fallback. Billing: verification failure and unmatched transactions. Finance: ledger imbalance, settlement variance, held/unknown transfers.

Use structured logs with correlation IDs and redacted personal/secret data. Never log OTPs, private child transcripts, purchase tokens or bank details. Configure alarms with a named owner and actionable runbook; avoid dozens of unactionable alerts.

## Proposed service targets

Design goals to validate: 99.5% availability for initial online core service; p95 ordinary API under 500ms in tested regions; live event fan-out acceptable for the room timing policy; AI shows immediate queued feedback and can fall back after a bounded wait. Offline games remain useful during online incidents. These are internal goals, not contractual SLAs.

Financial integrity is absolute: no unexplained ledger imbalance or duplicate payout is acceptable. If reconciliation fails, disable financial actions, preserve evidence and investigate. Do not trade financial correctness for uptime.

## Backup and recovery

Managed DB backups/PITR if supported; encrypted object/media backups and content manifests; separate backup credentials. Proposed starting RPO under 1 hour/RTO under 4 hours for ordinary online data, subject to purchased infrastructure and drills. Financial operations may require tighter recovery/reconciliation before activation. Backups without restore tests are not verified recovery.

Run a staged restore and compare critical account, content, entitlement and ledger counts. Preserve immutable purchase/payout event IDs to avoid reprocessing transfers after restore. Recovery runbook stops new money movement until reconciliation is safe.

## Incident playbooks

| Incident | First action | Recovery |
|---|---|---|
| Wrong public question | Withdraw affected revision | Review, correct, adjust impacted sessions |
| AI unsafe output | Disable affected workflow/prompt | Preserve scoped evidence, evaluate fix |
| Live-room outage | Notify hosts and stop new rooms | Recover snapshots, offer reschedule/remedy |
| Entitlement mismatch | Pause duplicate grants/charges | Reconcile provider state, restore valid access |
| Gift/payout variance | Stop affected commerce actions | Reconcile and dual-review correction |
| Data breach | Revoke/contain access and preserve logs | Follow legal notification/response process |
| Lost media pack | Disable broken download | Restore hashes/assets, reissue manifest |

## Support workflows

In-app support captures app/version, pack revision, request ID and category with user consent. Users should not have to send screenshots containing child/financial data to explain a bug. Separate content appeals, billing issues, privacy requests and safety reports with appropriate owners.

Pilot support can be weekday business hours disclosed honestly; high-severity automated containment remains possible. Public communities and financial programmes require wider coverage. Track time to resolve and repeated product confusion; fix UX causes rather than only expanding FAQ text.

## Admin console

Use a restricted web console for editorial queue, source/evidence review, pack preview/publication, reports, group moderation, entitlement diagnosis, aggregate metrics and feature flags. Finance/KYC pages are separately permissioned and audited. Preview published changes before rollout. A finance adjustment requires reason/source and cannot directly overwrite a displayed balance.

## Maintenance commitments

New reviewed packs on a sustainable schedule; model/provider prompt evaluations after changes; periodic accessibility checks; dependency/security updates; store policy review before commerce changes; country/provider review before geographic expansion. Treat editorial work and support as ongoing operating costs, not one-time build tasks.
