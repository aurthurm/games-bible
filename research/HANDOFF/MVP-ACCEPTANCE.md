# P0 release gates: testable acceptance criteria

## Release definition
Functional Android app (and iOS where build environment available) with five MVP experiences: Finish the Verse, Who Am I?, Verse Scramble, Find the Evidence and Daily Bible Five playlist. Guest offline play and evidence-backed learning. No money-to-cash mechanics.

| ID | Criterion | How to prove it |
|---|---|---|
| A01 | Clean setup reproducible | Documented commands on clean checkout start API, DB, app and tests |
| A02 | Scripture reference integrity | Stable `edition:book:chapter:verse`; corpus audit and sample references pass |
| A03 | Offline complete flow | Airplane mode: launch, play, result, inspect verse evidence, view progress |
| A04 | Five named P0 modes | Real question packs and UI for 4 engines + 1 daily playlist; automated engine tests |
| A05 | Deterministic scoring | Same seed and inputs -> same result; no negative or duplicated XP |
| A06 | Resilient sync | Same event submitted 3x yields one attempt; offline replay and conflict tests |
| A07 | Accessible gameplay | Tap targets, contrast, screen-reader labels, dynamic text and reduced motion verified |
| A08 | Content quality | All public questions have explicit evidence, reviewer, version, ambiguity check; withdrawal works |
| A09 | Security | Profile ownership/server auth tests, rate limits, secrets scanning, audit log |
| A10 | Privacy | Data export/delete supported for registered profiles, child safeguards if enabled |
| A11 | Purchase safety | Subscriptions disabled until receipt/recovery/refund paths and official policy checks pass |
| A12 | Operational readiness | CI green, migrations forward/rollback tested, logs/metrics and backup restore drill |

## Required demonstration
A new user starts in guest mode, downloads/opens the installed KJV pack, plays all four engine modes and the daily playlist offline, opens exact verses from each result, resumes after killing the app, signs in optionally, reconnects and syncs exactly once. An editor can withdraw one flawed question and clients stop receiving that revision. A failed network request leaves user progress intact.

## G01 Finish the Verse — local slice shipped 2026-11-22

This does not close A01–A12. It is the first playable game: guest, offline, untimed Finish the Verse. Proof is `apps/mobile` `flutter test` and `tests/test_g01_pack.py`.

| ID | Criterion | How to prove it |
|---|---|---|
| G01-1 | Guest starts with one tap and no account | Widget test taps Play now |
| G01-2 | The verse after an answer is the supplied source text, not a generated line | Pack test compares every quotation to `bible-kjv-full.md`; the reveal shows that text |
| G01-3 | Correct is 100 XP, a hint is 60, a miss is 0, and XP is never negative | Engine tests |
| G01-4 | A second success on the same verse adds 0 XP. A miss does not block a later correct answer | Engine and SQLite tests |
| G01-5 | Practice ignores case and punctuation and accepts a declared alias. Exact memory keeps case and is explained on screen | Engine tests and the mode text on the play screen |
| G01-6 | A repeated word is blanked at its own span | Engine test |
| G01-7 | The same seed deals the same six questions. Withdrawn items are not dealt | Engine test |
| G01-8 | Pause and resume return to the unanswered question | Widget test and engine test |
| G01-9 | Body text pairings meet WCAG AA 4.5:1, and Play now is reachable at 200% text | Contrast test and large-text widget test |
| G01-10 | Public release, payments, multiplayer, sync, AI quotations, and child social stay off | `FeatureFlags` test and the About screen |

## Negative tests
Malformed pack; forged score; tampered client time; repeated words in scrambled verse; multiple valid aliases; child purchase attempt; another user's progress request; duplicate sync event; duplicate store callback; cross-tenant family/profile access; AI-generated unsupported citation; expiring download; poor connection and app restart.
