# Implementation progress — living log

Date: 2026-11-22
Status: **G01 FINISH THE VERSE IS PLAYABLE LOCALLY. NO API. PUBLIC RELEASE STILL BLOCKED.**

## Available now
- [x] Original planning documents and 50-game catalogue restored
- [x] Combined master plan, UI concepts and HTML screen explorer included
- [x] Original supplied KJV markdown source included for audit, not cleared for release
- [x] Agent directions, work plan, acceptance criteria and decision register added

## Engineering milestones
- [ ] Stage 0: environment/source/rights audit
- [ ] Stage 1: runnable Flutter + FastAPI foundation with automated tests
- [ ] Stage 2: KJV import/offline SQLite, verse evidence, reviewed content workflow
- [ ] Stage 3: four playable mechanics and Daily Five playlist
- [ ] Stage 4: sync/account/permissions, optional verified subscriptions
- [ ] Stage 5: beta checks and controlled launch
- [ ] Stage 6: P1+ modes and approved community/creator features

## G01 slice (2026-11-22)
- [x] Checkout inspected. The tree was the planning package only; no app code to preserve.
- [x] Flutter 3.50.1 / Dart 3.14.0 selected after an Expo comparison. Decision recorded in `DECISIONS.md`.
- [x] Supplied markdown hash matches `source-audit.json` (`855ff23080ab558a6869b2d0942443dac69a0590391d22937378a8eb434e624f`). Parser finds 31,102 verses and the 66 canonical book names. File order is alphabetical, and the app does not use it.
- [x] Finish the Verse: guest, offline, select / two blanks / typed recall, hint, evidence, pause and resume, local XP.
- [x] Who Am I?: five passage-backed clues, aliases, same-name rejection, early answers worth more XP, no portraits.
- [x] Verse Scramble: tap or drag tiles, repeated words, case and punctuation kept, phrase tiles for longer verses.
- [x] Find the Evidence: choose the passage that contains the claim's supporting span. Explanation mode stays off.
- [x] Daily Bible Five: five-step playlist of the four engines, one local date, no makeup purchase.
- [x] Home suggests the next game from rounds already played on this device, then lists the modes by category. Empty categories stay hidden.
- [x] Bible Connections: four named groups, local practice, pause and resume.
- [x] Who Knows the Chapter?: open-book Psalm 23, local practice, pause and resume.
- [x] Who Said It?: quotation first, speaker named by the verse, no portrait.
- [x] Name That Book: the shown line does not contain the book name, and it occurs in only one book.
- [x] Remaining local P1: True/False/Not Stated, Odd One Out, Before or After, Missing Name, Verse Repair, What Happens Next, Build the Timeline, Spot the Invented Detail, Word Guess, Name Unscrambler, Word Search, and untimed Bible Charades.
- [x] Bible Detective, Challenge a Friend, private live quizzes, family profiles, voice, AI, and payouts stay off.
- [x] Local P2: Verse Reference Challenge, a one-across Bible Crossword, Passage Jigsaw, Hidden Bible Names, Bible Taboo, Theme Trail, Bible Treasure Hunt, Teach the Confused Scholar, a packed Reviewed Bible Riddle, Yes/No/Unknown, paper Draw and Guess, a one-device Adaptive Bible Duel, and a three-question Pass and Play Relay.

## P1 pending for later
These P1 modes are not playable yet. Do not treat them as dropped.
- Bible Detective is playable with the draft courtyard. The picture stays unreviewed and unlicensed.
- Challenge a Friend: the room server can score a two-player challenge. The phone does not call it yet.
- Private live quizzes: the room server can run a private room. The phone does not call it yet.
- Family mixed-level play: needs parent-managed profiles.

## P2 pending for later
These P2 modes are not playable yet. Do not treat them as dropped.
- Escape the Bible Room, Journey Through the Bible, Character Quest, and Artifact Adventure are playable with the draft pictures. The pictures stay unreviewed and unlicensed. Journey is a story path, not a map.
- Explain It Simply, Retell the Story, and Bible Analogy Challenge are playable. A choice or an event order is scored from the supplied verse. Own words are sent to OpenAI only when `OPENAI_API_KEY` is set outside the repo. Without that key, the words are not graded.
- Clue Creator saves a draft on the phone. A clue that contains the answer is not saved. Drafts score no XP and are not published.
- Church Tournament, Challenge a Friend, and a private live quiz use the room server. A tournament has a roster and no prizes.
- Family mixed-level play uses a parent pin and profiles on this phone. There is no chat.
- Bible Map Explorer is not built. This project has no licensed geographic dataset.
- Cooperative Escape is not a separate mode. A private live quiz can still use Escape the Bible Room.
- Witness Interview is playable. The witness has no generated lines. The answer is the supplied verse.
- Voice, generated scripture, and creator payouts stay off.

The local P2 rounds that did ship stay inside these limits: Theme Trail matches a phrase and does not rank a doctrine. Yes, No, or Unknown is not a twenty-question chat. The riddle is packed and is not written on the device. The duel has no other player and changes level only on the next visit after a correct answer. The relay is three questions on one phone. Draw and Guess is paper only, with no canvas and no saved picture.
- [x] Automated tests for scoring, aliases, exact mode, duplicate XP, withdrawn items, contrast, the play screen, and the suggestion rules.
- [ ] FastAPI, PostgreSQL, Redis, and sync. Not required for this game.
- [ ] Public store release of the Pure Cambridge Edition source. Rights remain unresolved.
- [ ] Subscriptions, diamonds, gifts, payouts, multiplayer, AI quotations, child social. Flags are off.

## Room server (2026-11-23)
- [x] Hono room server in `services/api`, created with the official Node scaffold. FastAPI was not started.
- [x] Private rooms, organization tenants, and the shared global tenant. Same questions for everyone in a room. Answers stay hidden until reveal. Reconnect uses the event log.
- [x] Async two-player challenges. Party games the server cannot hear stay off. Verse text is not returned.
- [ ] The phone build does not call the server yet. Practice XP stays on the device.
- [ ] A second API process, PostgreSQL, and a shared fan-out bus. This process uses SQLite.

## How to run
From `apps/mobile`: `flutter pub get`, then `flutter test`, then `flutter run -d emulator-5556` for the small phone (360 by 640 dp) or `flutter run -d linux`. Details are in `apps/mobile/README.md`.

## Home (2026-11-23)
The home leads with one suggestion from local play history, then the five shipped games. An open round is resumed first. Otherwise today's five is offered until it is finished. After that, the engine with the fewest settled plays is offered. A missed day, a locked catalogue entry, a streak, and a portrait are not part of the suggestion.

## Latest validation
Commands run from this machine on 2026-11-23:

```text
cd apps/mobile && flutter analyze
No issues found!

cd apps/mobile && flutter test
00:10 +96: All tests passed!

cd services/api && npm test
9 passed

python3 -m unittest tests.test_local_p2_pack
Ran 1 test
OK

python3 -m unittest tests.test_g01_pack tests.test_who_am_i_pack tests.test_verse_scramble_pack tests.test_find_the_evidence_pack
Ran 5 tests in 0.224s
OK

cd apps/mobile && flutter test integration_test/small_phone_playthrough_test.dart -d emulator-5556
00:29 +1: All tests passed!
```

The device was the Small_Phone emulator, adb `emulator-5556`, 720 by 1280 px at 320 dpi (360 by 640 dp). The playthrough opened each of the five modes, answered, paused, resumed, and returned to Daily Bible Five. The normal debug build was then installed and left open on that emulator. Package `com.beakinsights.biblegames.bible_games`.

Toolchains seen here: Flutter 3.50.1, Dart 3.14.0, Python 3.14.6. Node is installed, and no Expo app was created.

## Next blockers
The P0 game list is complete locally: four engines plus Daily Bible Five. The room server in `services/api` now scores private rooms and organization tenants. The phone build does not call it. Still outside this slice: public scripture rights, licensed portraits, subscriptions, payouts, generated scripture, child profiles, and a second API process with a shared fan-out bus.
