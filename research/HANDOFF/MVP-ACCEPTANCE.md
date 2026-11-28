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
| G01-10 | Scripture and illustration rights are cleared for public use | Decision D16 in `research/HANDOFF/DECISIONS.md`; packs assert `rightsStatus: public-domain` |

## G03 Who Am I? — local slice shipped 2026-11-22

Guest, offline, untimed. No backend. Portraits stay off because no licensed likeness is cleared. Proof is `apps/mobile` `flutter test` and `tests/test_who_am_i_pack.py`.

| ID | Criterion | How to prove it |
|---|---|---|
| G03-1 | A guest can start Who Am I? without an account | Widget test taps Who Am I? |
| G03-2 | Each clue cites a supplied verse, and the verse text is hidden until the name is settled | Pack test matches every evidence line to `bible-kjv-full.md`; widget test does not show the verse before submit |
| G03-3 | Clues do not contain the identity or an alias | Pack test and engine test |
| G03-4 | Correct on clue 1 is 100 XP, then 80, 60, 40, and 20. A miss is 0. XP is never negative | Engine tests |
| G03-5 | Three wrong names end the person. A blank entry does not use a guess. The next clue is not a wrong guess | Engine tests |
| G03-6 | A miss does not block a later correct name. A second success adds 0 XP | Engine tests |
| G03-7 | `Joseph` is accepted for Joseph son of Jacob. `Joseph of Arimathea` is not. `Mary` alone and `Mary Magdalene` are not accepted for Mary the mother of Jesus. `Saul` and `Paul` both match Paul | Engine test |
| G03-8 | The same seed deals the same three people. The withdrawn identity is never dealt | Engine test |
| G03-9 | Pause and resume keep the person and the open clue. Finish the Verse progress stays on its own checkpoint | Engine test and SQLite upgrade test |
| G03-10 | Public release, portraits, payments, multiplayer, sync, and AI clues stay off | Pack flags and the on-screen portrait notice |

## G11 Verse Scramble — local slice shipped 2026-11-22

Guest, offline, untimed. No backend. Proof is `apps/mobile` `flutter test` and `tests/test_verse_scramble_pack.py`.

| ID | Criterion | How to prove it |
|---|---|---|
| G11-1 | A guest can start Verse Scramble without an account | Widget test taps Verse Scramble |
| G11-2 | Tiles are the supplied verse, joined in order with single spaces | Pack test compares every verse to `bible-kjv-full.md` |
| G11-3 | Repeated words are separate tiles, and swapping two identical words is still correct | Engine test on Genesis 1:1 `the` |
| G11-4 | Case and punctuation stay on the tile. `And` is not `and`. `light:` is not `light.` | Engine test on Genesis 1:3 |
| G11-5 | A correct order is 100 XP. One hint places the next tile and a correct finish is 60. A wrong order is 0 | Engine tests |
| G11-6 | Submitting before every tile is placed is not a scored attempt | Engine test |
| G11-7 | A miss does not block a later correct order. A second success adds 0 XP | Engine test |
| G11-8 | The same seed deals the same three verses. A withdrawn verse is never dealt. The dealt order is not the original order | Engine test |
| G11-9 | Pause and resume keep the tiles already placed | Engine test |
| G11-10 | Tap places a tile. Drag onto the line does the same. The solved verse and verse id appear after checking | Widget test and the play screen |
| G11-11 | Public release, payments, multiplayer, and AI segmentation stay off | Pack flags |

## G28 Find the Evidence — local slice shipped 2026-11-22

Guest, offline, untimed. No backend. Choosing a passage is the round. Writing an explanation stays off. Proof is `apps/mobile` `flutter test` and `tests/test_find_the_evidence_pack.py`.

| ID | Criterion | How to prove it |
|---|---|---|
| G28-1 | A guest can start Find the Evidence without an account | Widget test taps Find the Evidence |
| G28-2 | Each passage is the supplied verse, not a generated line | Pack test compares every passage to `bible-kjv-full.md` |
| G28-3 | One passage contains the supporting span, and neither distractor does | Pack test and engine test |
| G28-4 | The span is shown only after the choice is checked | Widget test finds no span label before submit |
| G28-5 | A correct passage is 100 XP. A wrong passage is 0. XP is never negative | Engine tests |
| G28-6 | Choosing nothing is not a scored attempt | Engine test |
| G28-7 | A miss does not block a later correct choice. A second success adds 0 XP | Engine tests |
| G28-8 | The same seed deals the same three claims. A withdrawn ambiguous claim is never dealt | Engine test |
| G28-9 | Passage order is stable and still includes the supporting verse | Engine test |
| G28-10 | Pause and resume keep the selected passage | Engine test |
| G28-11 | Explanation mode, public release, payments, and multiplayer stay off | Pack flag `explanationMode: false` and the on-screen notice |

## G10 Daily Bible Five — local slice shipped 2026-11-22

A playlist of the four released engines, not a fifth engine. Guest, offline, one local date. No backend and no payment to recover a missed day. Proof is `apps/mobile` `flutter test`.

| ID | Criterion | How to prove it |
|---|---|---|
| G10-1 | The trail is Finish the Verse, Who Am I?, Verse Scramble, Find the Evidence, then a second Who Am I? | Engine test of step kinds |
| G10-2 | The same date deals the same five items. Another date has its own seed | Engine tests |
| G10-3 | The two Who Am I? steps are different people. Withdrawn items are not dealt | Engine test |
| G10-4 | Playing the first step uses the Finish the Verse screen and returns to the trail | Widget test |
| G10-5 | That step does not erase a saved Finish the Verse round or consume its free-play seed | Engine test and widget test |
| G10-6 | Completing the five records XP once. Recording again does not add XP | Engine test |
| G10-7 | The screen says a missed day is not for sale | Widget test |

## Home selection — local slice shipped 2026-11-23

The five modes, their scoring, and pause/resume stay as shipped. The home is a suggestion plus a list of those five games.

| ID | Criterion | How to prove it |
|---|---|---|
| H1 | A device with no plays is offered Daily Bible Five | Suggestion test and the home widget test |
| H2 | An open round is resumed before a new game. If several are open, the most recently played one is resumed | Suggestion test |
| H3 | After today's trail is finished, the engine with the fewest settled plays is offered. A tie goes to the one left longest. A game never played comes first | Suggestion test and the home widget test |
| H4 | Yesterday's trail is not treated as today, and an id outside the five games is not suggested | Suggestion test |
| H5 | The suggestion's play control fits a 360 by 640 dp screen, and each game's control can be brought fully on screen. Text at 200% does not overflow | Home layout test |
| H6 | Settled answers are logged without changing XP. A miss, a later success, and a duplicate success stay 0, 100, and 0 | Engine test and the version 2 SQLite upgrade test |
| H7 | Games are grouped by category. A category with no game is hidden. All restores the full list. A heading appears once a category has two games | Suggestion test and the home widget test |

## P1 local slice — 2026-11-23

Bible Connections and Who Knows the Chapter? are playable offline. Bible Detective, Challenge a Friend, and private live quizzes stay off.

| ID | Criterion | How to prove it |
|---|---|---|
| P1-1 | A guest can sort four words into a named group | Connections widget test |
| P1-2 | A correct group is 100 XP. A wrong set of four is 0 and can be corrected. A second success adds 0 | Connections engine test |
| P1-3 | The same seed deals the same boards. A withdrawn board is not dealt. Each word is in that group's evidence | Engine test and pack test |
| P1-4 | Who Knows the Chapter? stays open book and says so | Pack flag and the chapter screen |
| P1-5 | A correct chapter answer is 100 XP. A miss is 0. A second success adds 0. Pause returns to the open question | Chapter engine test |
| P1-6 | Bible Detective, friend challenges, and live quizzes are not playable | About screen |
| P1-7 | Who Said It? hides the speaker until the answer, shows no portrait, and skips a verse that does not name the speaker | Pack test, engine test, and widget test |
| P1-8 | Name That Book shows words that do not contain the book name and that occur in only one book | Pack test, engine test, and widget test |

## Negative tests
Malformed pack; forged score; tampered client time; repeated words in scrambled verse; multiple valid aliases; child purchase attempt; another user's progress request; duplicate sync event; duplicate store callback; cross-tenant family/profile access; AI-generated unsupported citation; expiring download; poor connection and app restart.
