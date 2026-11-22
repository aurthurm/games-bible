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
- [x] Automated tests for scoring, aliases, exact mode, duplicate XP, withdrawn items, contrast, and the play screen.
- [ ] FastAPI, PostgreSQL, Redis, and sync. Not required for this game.
- [ ] Public store release of the Pure Cambridge Edition source. Rights remain unresolved.
- [ ] Subscriptions, diamonds, gifts, payouts, multiplayer, AI quotations, child social. Flags are off.

## How to run
From `apps/mobile`: `flutter pub get`, then `flutter test`, then `flutter run -d emulator-5554` or `flutter run -d linux`. Details are in `apps/mobile/README.md`.

## Latest validation
Commands run from this machine on 2026-11-22:

```text
cd apps/mobile && flutter analyze
No issues found!

cd apps/mobile && flutter test
00:04 +51: All tests passed!

python3 -m unittest tests.test_g01_pack tests.test_who_am_i_pack tests.test_verse_scramble_pack tests.test_find_the_evidence_pack -v
Ran 5 tests in 0.172s
OK

cd apps/mobile && flutter test integration_test/play_finish_the_verse_test.dart -d emulator-5554
✓ Built build/app/outputs/flutter-apk/app-debug.apk
00:05 +1: All tests passed!
```

The emulator check installed the debug APK on Android 17 and completed one Finish the Verse answer, including the source verse id. Who Am I? was added after that install. Its guest path is covered by the widget test in the 28 passing tests: open the mode, confirm the name and verse are hidden, submit the name, and read the source verse.

Toolchains seen here: Flutter 3.50.1, Dart 3.14.0, Python 3.14.6. An Android emulator (API 37) was connected. Node is installed, and no Expo app was created.

## Next blockers
The P0 game list is complete locally: four engines plus Daily Bible Five. Still outside this slice, and not started: public scripture rights, licensed portraits, accounts, sync, subscriptions, multiplayer, a large reviewed question bank, and an editorial withdraw path to other devices. A backend starts only when one of those server features is actually switched on.
