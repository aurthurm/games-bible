# Decisions, sources and open questions

## Decisions established in this planning baseline

| Decision | Rationale | Review point |
|---|---|---|
| One mobile app, five tabs | Shared progress, content, identity and discovery | Usability pilot |
| Flutter plus optional Flame | Ordinary puzzle UI and selective 2D scenes in one shell | Device/scene prototype |
| FastAPI modular monolith | Clear modules without premature distributed systems | Measured scaling pressure |
| PostgreSQL durable truth | Content, user ownership, transactions and reconciliation | Actual workloads |
| PydanticAI behind backend | Typed async workflows and central budgets | Evaluations/provider compatibility |
| Offline reader/starter packs | Useful play under limited connectivity | Pack-size/device tests |
| Reviewed scored content | AI/schema alone cannot prove factual accuracy | Editorial error metrics |
| Private multiplayer first | Manageable safety and concurrency | Real host pilots |
| No game-score-to-cash | Unfunded reward loop and unnecessary complexity | Any future funded proposal gets separate review |
| Creator payments later | Establish audience/content value first | Editorial and economic readiness |
| No public live video at launch | Different moderation/media cost | Explicit demand and separate estimate |
| English KJV first | Actual supplied source; bounded initial production | Rights and audience research |
| No initial behavioural ads | Coherent family experience | Adult-only contextual test if justified |

## Primary/source references

Checked 8 October 2026. Links and policies can change. Policy summaries elsewhere in the pack are limited; final implementation must review the then-current full documents and applicable programmes.

| ID | Source | Used for |
|---|---|---|
| S01 | [Flutter Casual Games Toolkit](https://docs.flutter.dev/resources/games-toolkit) | Flutter casual-game implementation resources |
| S02 | [Flame documentation](https://docs.flame-engine.org/) | Flutter-embedded game rendering |
| S03 | [PydanticAI structured output](https://pydantic.dev/docs/ai/core-concepts/output/) | Typed output/schema integration |
| S04 | [PydanticAI agents](https://pydantic.dev/docs/ai/core-concepts/agent/) | Async agent/streaming interfaces |
| S05 | [FastAPI WebSockets](https://fastapi.tiangolo.com/advanced/websockets/) | Asynchronous room transport |
| S06 | [RevenueCat Flutter installation](https://www.revenuecat.com/docs/getting-started/installation/flutter) | Optional subscription SDK integration |
| S07 | [Apple App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/) | Digital purchases, tipping and real-money-game restrictions; storefront differences |
| S08 | [Google Play Payments policy explanation](https://support.google.com/googleplay/android-developer/answer/10281818) | Digital billing and direct-tip distinction |
| S09 | [Google Play Real-Money Gambling, Games and Contests](https://support.google.com/googleplay/android-developer/answer/9877032?hl=en) | Paid participation and real-value prize restrictions |
| S10 | [Cambridge permissions requests](https://www.cambridge.org/gl/rights-and-permissions/permissions) | Dedicated Bible permissions contact route |
| S11 | [Evangelical Bible Trivia — developer App Store description](https://apps.apple.com/nz/app/evangelical-bible-trivia/id6745766422) | Public advertised USD subscription prices |
| S12 | [PASCUA official site](https://www.pascua.app/) | Public advertised family-app prices |
| S13 | [FTC COPPA rule page](https://www.ftc.gov/legal-library/browse/rules/childrens-online-privacy-protection-rule-coppa) | US child privacy regulatory scope |
| S14 | [FTC 2025 COPPA rule announcement](https://www.ftc.gov/news-events/news/press-releases/2025/01/ftc-finalizes-changes-childrens-privacy-rule-limiting-companies-ability-monetize-kids-data) | Updated rule context; review current requirements |

Uploaded source documents: `bible-jkv-full.txt` and `bible-kjv-full.md`. They are authoritative for the local source audit only; external edition accuracy and permissions have not been independently established. They are not included in the planning package. Source counts/hashes are reproducible from the attachments.

Public competitor prices do not establish competitor revenue or conversion. The MRR/cost/fee tables are original planning scenarios, not market research statistics. Official engineering docs establish available interfaces, not that the proposed application has been implemented or benchmarked.

## Open questions, ranked by dependency

1. Primary launch customer: adults, families or group leaders? Pilot each, then choose positioning.
2. Exact scripture rights/edition clearance and launch territories, including UK treatment.
3. Launch operating entity, banking and store merchant availability for the Zimbabwe-based founder.
4. Family consent/age model and target-market privacy requirements.
5. Monthly/annual willingness to pay and plan mix; local pricing feasibility.
6. Actual content review throughput, art quality and recurring budget.
7. Actual developer availability and prototype effort; confirm estimates before scheduling commitments.
8. Auth method: email/social first, optional phone OTP based on delivery economics.
9. Billing provider selection and real store-fee programmes; no fee assumption is final.
10. Multiplayer room cap, network fairness and moderation hours after load/pilot tests.
11. AI provider/model, retention terms, speech coverage and measured per-action cost.
12. Creator contracts, net-receipts definition and pool methodology.
13. If gifting is wanted: store/market classification, approved providers, country/currency coverage and settlement/reversal policy.
14. Brand/trademark/domain availability; VerseQuest remains an uncleared placeholder.
15. Additional Bible translations/languages/canons and their rights/editorial budgets.

## Implementation choices to avoid freezing prematurely

Exact library versions, hosting provider/region, payout processor, model vendor and room transport scaling should be selected using compatibility, country eligibility, pricing and measurements at build time. The architectural interfaces are stable proposals; vendor products and policies are not timeless facts.

## Assumption register

All prices, ARPAs, MAU/payer scenarios, fee percentages, creator splits, AI quotas, gift packs, payout thresholds/holds, staffing effort and availability targets are hypotheses or design targets. They need measured validation or contractual confirmation. The only directly audited Bible facts are counts, reference uniqueness/continuity, format parity, headers/order and hashes stated in source-audit.json.
