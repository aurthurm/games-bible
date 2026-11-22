# Bible Games — complete product and engineering plan

Prepared for Aurthur Musendame • 8 October 2026 • Planning baseline v1.0

**Working name:** VerseQuest. This is a placeholder, not a cleared brand or available domain. All prices are proposed USD test prices. All economics, staffing, timings and conversion rates are assumptions unless expressly identified as verified facts.

## Read this first

Build one mobile app that combines scripture learning, enjoyable puzzles, illustrated investigations and private group play. Make the Bible available offline. Reuse native game mechanics across all 50 proposed game modes. Ship a narrow, polished first release; make the full catalogue the long-term roadmap.

Revenue starts with individual/family subscriptions and group hosting. Creators can later earn for approved content and hosted experiences. Ordinary players do not earn withdrawable money by answering questions. A diamonds-to-creator-earnings design is included as a conditional later feature, with separate balances, settlement rules and country gates.

This package is a specification and set of visual concepts, not an implemented production application. No accounts, payments, payouts or Google Docs were created. The user allowed a Markdown package as an alternative to Google Docs; this deliverable uses that route.

## Package map

| File | Contents |
|---|---|
| [01-product-strategy.md](01-product-strategy.md) | Product positioning, audiences, scope and navigation |
| [02-all-50-games.md](02-all-50-games.md) | Every game, gameplay loop, visual treatment, AI, multiplayer and release stage |
| [03-ui-screen-flows.md](03-ui-screen-flows.md) | Screen inventory and complete journeys, errors and permissions |
| [04-design-system-accessibility.md](04-design-system-accessibility.md) | Visual tokens, components, responsive and accessible interaction |
| [05-mobile-architecture.md](05-mobile-architecture.md) | Flutter structure, reusable mechanics, state and offline sync |
| [06-backend-architecture.md](06-backend-architecture.md) | FastAPI structure, boundaries, workers and scaling |
| [07-data-model-api-contracts.md](07-data-model-api-contracts.md) | Tables, ownership, endpoints, JSON examples and state machines |
| [08-bible-import-content-pipeline.md](08-bible-import-content-pipeline.md) | Actual input audit, scripture IDs, validation, editorial publication |
| [09-ai-voice-personalisation.md](09-ai-voice-personalisation.md) | Grounded AI, costs, async execution, speech and evaluation |
| [10-multiplayer-tournaments.md](10-multiplayer-tournaments.md) | Async, private live, cooperative and hosted games; fairness and reconnects |
| [11-monetisation-subscriptions.md](11-monetisation-subscriptions.md) | Free/paid entitlements, billing, pricing and purchase lifecycle |
| [12-diamonds-gifting-payouts.md](12-diamonds-gifting-payouts.md) | Conditional gifts, ledger, payout architecture and fraud handling |
| [13-creators-revenue-share.md](13-creators-revenue-share.md) | Content creators, hosts, affiliations, contracts and allocation |
| [14-safety-privacy-security-rights.md](14-safety-privacy-security-rights.md) | Children, community, security, rights and launch-country reviews |
| [15-infrastructure-quality-operations.md](15-infrastructure-quality-operations.md) | Deployment, testing, observability, support and incident playbooks |
| [16-roadmap-team-budget.md](16-roadmap-team-budget.md) | Sequencing, staffing, effort bands and launch gates |
| [17-growth-analytics-financial-model.md](17-growth-analytics-financial-model.md) | Distribution, funnel, MRR, margin, churn and experiment design |
| [18-delivery-backlog-acceptance.md](18-delivery-backlog-acceptance.md) | Prioritised epics and concrete acceptance checks |
| [19-decisions-sources-open-questions.md](19-decisions-sources-open-questions.md) | Decision log, primary sources and unresolved business decisions |
| [20-content-art-production.md](20-content-art-production.md) | Launch packs, art/audio specifications, editorial workflow |
| [visuals/ui-preview.html](visuals/ui-preview.html) | Self-contained interactive screen explorer; simulated UI only |
| [visuals/mobile-screen-board.png](visuals/mobile-screen-board.png) | Shareable mobile screen concept board |
| [21-validation-and-review-notes.md](21-validation-and-review-notes.md) | Completed checks and practical limitations |
| [BIBLE-GAMES-MASTER-PLAN.md](BIBLE-GAMES-MASTER-PLAN.md) | Combined reading copy of the complete plan |
| [game-catalogue.json](game-catalogue.json) | Machine-readable catalogue of all 50 modes |
| [planning-model.csv](planning-model.csv) | Editable revenue scenarios |
| [source-audit.json](source-audit.json) | Bible source counts, hashes and parity checks |

## Proposed first release

P0: Finish the Verse, Who Am I?, Verse Scramble, Find the Evidence, and Daily Bible Five. The Daily Five is a curated playlist, not a fifth independent renderer. Add offline KJV reading, progress, guest mode and verified subscriptions. Prototype Detective visually during P0 but publish it at P1 after editorial and art validation.

P1: Bible Connections, Bible Detective, Challenge a Friend, chapter challenges and private hosted live quizzes. P2 adds voice-rich play, approved creator content and more adventures. P3 covers specialised modes and only conditionally creator gifting/payouts.

## Non-negotiable product rules

1. Exact scripture comes from the versioned Bible store, never a generated quotation.
2. Every scored answer has evidence; disputable interpretations are not speed-quiz facts.
3. Learning access is useful on the free tier. Payment never improves ranked scoring.
4. Children have parent-managed profiles, private circles and no monetised gifts.
5. Purchased Diamonds and creator USD earnings are separate assets. XP never becomes cash.
6. Native engines execute code shipped with the app. Downloadable packs are schema-validated data, not arbitrary executable mini-apps.
7. Operational feature flags can disable risky features without removing ordinary play.
8. Metrics, revenue forecasts and deadlines in this pack require real-world validation.
