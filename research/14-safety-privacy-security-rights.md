# Safety, privacy, security and content rights

## Launch posture

Treat family safety, source accuracy and commerce as explicit product work. This file contains recommended controls and review tasks; it is not a determination of compliance in every market. A mixed-audience app with children and later commerce needs country-specific advice before launch.

## Age and consent

Use separate adult self profiles and parent-managed child profiles. A declared age band helps choose content but does not substitute for required consent or eligibility checks. For covered US child-directed services, COPPA creates parental-consent and data-handling requirements; the FTC published an updated rule in 2025 [S13, S14]. Determine the current applicable requirements and other target-market rules with qualified advice.

Child mode defaults: curated age-reviewed content; private family/group circles; no public profile/search; no direct messaging with strangers; no targeted ads; no Diamond purchases/gifts/payouts; no publicly visible individual leaderboard; voice optional only after appropriate parent/provider review. A parent can restrict reading/content categories and revoke permissions.

Do not collect precise location, contact lists, unnecessary birthdays or faith/denomination attributes for ordinary play. Geofencing financial eligibility, if required later, uses approved methods and minimised data rather than collecting every player's location constantly.

## Community and moderation

Launch with reviewed first-party content. Private multiplayer uses filtered nicknames and preset reactions. Every content/evidence screen has Report; participant menus include Block/Report where relevant. A report stores the scoped item/room/user reference, revision and enough evidence to investigate, not the user's whole account history.

Moderation categories: incorrect scripture/answer, unsupported interpretation presented as fact, unsuitable age content, harassment, privacy exposure, copyrighted uploads, suspected commerce fraud and child safety. High-severity safety/financial cases receive immediate containment and human escalation. Publish achievable response hours before enabling public social features; do not promise 24/7 support without staffing.

Automatic filters help triage but do not prove safety. Public creator packs require editorial approval. Child drawings/recordings are private and ephemeral by default; adults cannot browse a gallery of children's work. Private typed chat or public matchmaking is conditional on stronger moderation capacity.

## Religious/content integrity

Show exact scripture from the registered edition, with reference. Separate exact text, plain-language paraphrase, commentary and fictional scene. The app does not declare one interpretation the only valid answer in an open discussion game. Keep denomination-specific material in explicitly labelled opt-in packs reviewed by appropriate editors.

Avoid AI impersonation of God, claims of prophecy, spiritual diagnosis or scores of faithfulness. A character interview is a fictional learning portrayal, not historical testimony. Sensitive content filters apply to violence, sexual material, persecution and distressing stories regardless of “Bible” branding. Review art and wording for age suitability.

## Authentication and authorisation

Use a maintained identity service or well-reviewed auth implementation rather than bespoke password crypto. Adults can use email/social login; phone OTP is optional if delivery/cost supports it. Guest local play needs no account. Hosts/creators/finance admins use stronger authentication; money actions require recent auth.

Enforce profile/family/group ownership server-side. Short-lived access tokens, rotated/revocable refresh sessions, secure device storage and session inventory. Do not embed provider/admin secrets in Flutter, downloadable packs or public JS. Limit API keys to required scopes and rotate on incidents.

## Threat model

| Threat | Main control | Verification |
|---|---|---|
| Another user's child data | Resource-scoped authorisation | Cross-family negative access tests |
| Secret/answer leakage | DTO separation, server-held live solutions | Response schema inspection |
| Malicious creator pack | Schema validation, no code, safe assets | Adversarial fixture tests |
| Prompt injection | Tool allowlist, grounding separation, no financial tools | Injection evaluation set |
| Account takeover | MFA for elevated roles, reauth, alerts | Recovery/session-revocation drills |
| Purchase replay | Signed verification and unique provider IDs | Duplicate/out-of-order webhook tests |
| Double gift/payout | Database atomicity and idempotency | Concurrent financial tests |
| Private media exposure | Scoped URLs, minimal retention | Expiry/access tests |
| Moderator overreach | Role separation and audit | Permission matrix tests |
| Data loss | Versioned backups and restore practice | Scheduled recovery rehearsal |

## Data governance

Maintain a data inventory with purpose, scope, retention and processor. Distinguish account/profile data, practice events, voice, public authored content, moderation evidence and finance records. Raw audio should normally be transient; session text is retained only as needed under a published policy. Product analytics uses coarse categories and pseudonymous IDs without free-text answers.

Users can export and delete appropriate data. Parent controls cover managed profiles. Financial/legal records retained after deletion have a documented purpose/expiry and restricted access. Consent withdrawal disables affected processing prospectively and triggers deletion where required. Do not promise all data disappears instantly if actual legally required financial records remain.

## AI providers

Review provider retention/training terms, subprocessors, region controls and child-data suitability. Send the minimum text needed for an action. Do not include email, phone, wallet balance or private group messages in a Bible hint prompt. Store model/prompt version and cost metadata separately from sensitive response text.

## Commerce review matrix

For each merchant and recipient country, record: incorporation/account ownership, bank settlement, digital goods tax, consumer refunds, privacy, child rules, financial/gifting classification, identity checks, sanctions/AML requirements if applicable, store programme route, payout provider acceptance and supported currencies. Local counsel/provider confirmation establishes the result; this document does not assert specific Zimbabwe permissions or licences.

A paid quiz entry with a real-value prize triggers a separate legal/store classification review. The proposed base app excludes that arrangement. Country gates should stop an unavailable financial flow before taking payment.

## Rights register

Register scripture edition/source permission, territories, required acknowledgements and limitations. Additional translations need their own licences. Register artwork, fonts, sound effects, narration, maps and creator uploads. AI-generated art still needs human review and provider-term checks; avoid prompts copying protected characters or living artists' distinctive work.

The local source audit does not clear the text for redistribution. Cambridge provides a Bible permissions route [S10]; obtain specific advice/documentation for intended distribution. A “public domain” generalisation is not enough for every edition/territory. No unlicensed maps/images should be scraped into packs.

## Financial role separation

Content reviewer cannot approve their own pack. Finance operator cannot alone both alter payable allocations and authorise exceptional transfers. Record reasons for manual holds/releases, reconcile payouts and use dual review for high-risk exceptions. Even a small team should separate privileges and retain audit before enabling payouts.

## Launch documents

Terms, privacy notice, parent notice/consent, community rules, refund/support information, subscription terms, AI disclosure, rights/credits and accessibility statement. Later add creator agreement, gifting rules, earnings statement methodology and payout terms. Drafts need jurisdictional review before publication; no final legal terms are included as if already approved.
