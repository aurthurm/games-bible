# Bible Games mobile

Local guest build of **Finish the Verse**, **Who Am I?**, **Verse Scramble**, **Find the Evidence**, and **Daily Bible Five**. Progress stays on the device. This phone build does not call the room server in `services/api`. There is no account, subscription, or payout path in this build.

Scripture on screen is copied from `research/content/source/bible-kjv-full.md` (Pure Cambridge Edition source), a freely downloaded public-domain King James text. Packs record `rightsStatus: public-domain`; the build scripts set it in `scripts/pack_common.py`.

## Run

From this directory, with Flutter 3.50 (Dart 3.14) or a compatible stable SDK:

```bash
flutter pub get
flutter test
flutter run -d emulator-5554
```

`flutter run -d linux` also works on a machine with the Linux desktop toolchain. A fresh install starts in guest mode. The home suggests one next game from rounds already played on this device, then lists the modes under categories. Empty categories stay hidden. **Play now** begins Finish the Verse. **Bible Connections** sorts words into named groups. **Who Knows the Chapter?** is an open-book chapter quiz with ten questions in each of twelve chapters. **Who Said It?** names the speaker of a quotation, with no portrait. **Name That Book** asks which book a line comes from. The other local P1 modes are True/False/Not Stated, Odd One Out, Before or After, Missing Name, Verse Repair, What Happens Next, Build the Timeline, Spot the Invented Detail, Word Guess, Name Unscrambler, Word Search, and Bible Charades. Local P2 adds Verse Reference Challenge, a one-across crossword, Passage Jigsaw, Hidden Bible Names, Bible Taboo, Theme Trail, Bible Treasure Hunt, Teach the Confused Scholar, Bible Riddles, Ask Twenty Questions, Draw and Guess, an Adaptive Bible Duel against a practice bot, and a Team Bible Relay. Bible Detective, Escape the Bible Room, Journey Through the Bible, Character Quest, and Artifact Adventure play on the project illustrations with tap targets, a notebook and journals, and every mode that was once hidden is on the shelves now (see below). The pictures were generated with Gemini by the project and are the project's to use. Journey is a story path, not a map. Explain It Simply, Retell the Story, and Bible Analogy Challenge score a verse check on the phone. Own words are sent to OpenAI only when the room server has `OPENAI_API_KEY` set outside the repo. Without that key, the words are not graded. Clue Creator saves drafts and scores no XP. Family profiles stay on the phone and have no chat. Challenge a Friend, a private live quiz, and Church Tournament use the room server. A tournament has no prizes. Friend challenges, live quizzes, and family profiles stay pending. Open-ended grading, clue publishing, and church tournaments stay pending. Voice, AI, and payouts stay off. **Who Am I?** begins a three-person clue round. **Verse Scramble** begins a three-verse ordering round. **Find the Evidence** asks which passage supports a claim. **Daily Bible Five** plays one of each, then a second Who Am I?, for the local date. Pause keeps each round separately. Practice XP is recorded once per correct answer. The small-phone check uses the `Small_Phone` emulator, adb `emulator-5556`, at 360 by 640 dp.

On a desktop or CI machine without a phone, `flutter test` is the acceptance check. It does not need a device.

## Checks

```bash
flutter analyze
flutter test
python3 -m unittest tests.test_g01_pack tests.test_who_am_i_pack tests.test_verse_scramble_pack tests.test_find_the_evidence_pack
```

Run the Python checks from the repository root. They prove every quotation and Who Am I? evidence verse matches the supplied file, and that clues do not contain the person's name.

Rebuild a pack only from the source file:

```bash
python3 scripts/build_g01_pack.py
python3 scripts/build_who_am_i_pack.py
python3 scripts/build_verse_scramble_pack.py
python3 scripts/build_find_evidence_pack.py
```

## Round rules

- Choose the missing word, then two blanks, then type a missing phrase. The round is untimed.
- Practice ignores capitalisation and punctuation and accepts a declared alias such as `only-begotten`.
- Exact memory keeps capitalisation and punctuation. The switch on Finish the Verse explains the rule, and the play screen shows it again before the answer.
- Correct without a hint: 100 practice XP. Correct after the one hint: 60. A miss: 0.
- XP is never negative. A miss does not spend XP and does not block a later correct answer. A second success on the same verse adds 0.
- After each answer the exact verse is shown. Evidence gives the verse id, for example `kjv-pce-source-v1:JHN.3.16`.
- A withdrawn pack item is never dealt.

The same seed always deals the same six questions. Acceptance detail is in `research/HANDOFF/MVP-ACCEPTANCE.md` under the G01 slice.

## Who Am I?

- Up to five clues. The verse text stays hidden until the name is settled, so the clue cannot print the answer.
- Correct on clue 1 is 100 practice XP, then 80, 60, 40, and 20. Three wrong names end that person at 0.
- A blank guess does not use a guess. Asking for the next clue is not a wrong guess.
- Aliases are accepted after the same case and punctuation normalisation as typed verses. `Saul` and `Paul` are the same person. `Mary` alone is not accepted for Mary the mother of Jesus. `Joseph of Arimathea` is not accepted for Joseph son of Jacob.
- No portraits.

## Verse Scramble

- Tap a tile to place it, or drag it onto the line. Tap a placed tile to send it back.
- Tiles keep the source capitalisation and punctuation. `And` is not `and`, and `light:` is not `light.`
- Repeated words are separate tiles. Two copies of `the` may swap, because the verse text is the same.
- A verse longer than 11 words uses phrase tiles.
- Correct without a hint is 100 practice XP. The one hint places the next correct tile and caps a correct answer at 60. A wrong order is 0.
- The one hint does not spend XP. A miss does not block a later correct order. A second success adds 0.

## Find the Evidence

- Read a concrete claim and choose which of three passages supports it.
- The supporting words are marked only after the answer is checked.
- A correct passage is 100 practice XP. A wrong passage is 0. Choosing nothing is not scored.
- A distractor must not contain the supporting span. A claim that more than one passage could support is withdrawn and not dealt.
- Writing an explanation is off. A miss does not block a later correct choice. A second success adds 0.

## Daily Bible Five

- Five steps, in order: Finish the Verse, Who Am I?, Verse Scramble, Find the Evidence, and a second Who Am I?.
- The same local date always deals the same five. Each step uses that game's existing screen and scoring.
- Finishing a step returns to the trail. Finishing the day does not grant more XP if you open it again.
- A missed day is replaced by today. It is not sold back.
- The trail does not replace a saved round of the individual games.

## Shared daily, sync, memory and leagues

These use the room server when an address is saved on the Together screen (or `--dart-define=BIBLE_GAMES_SERVER=...`). Without one, everything below runs on the phone.

- **Daily:** the Daily Five and a Connections board come from `GET /v1/daily`, and every step is resolved from the local packs by item id. Connections has sixteen words, four hidden groups, four mistakes and a one-away hint. The phone sends its UTC offset as `tzOffsetMinutes` so a phone ahead of UTC can open its own day. The finished day is sent to `POST /v1/daily/:date/result`, and the share button copies the colours-only grid. If the server is unreachable, rejects the date, or deals an item this build does not have, the local daily is used, with its own Connections board. A result that could not be sent stays on the phone.
- **Sync:** XP, plays, the streak day and verse reviews are queued in SQLite with unique event ids and sent to `POST /v1/sync/events` after play, at start, and when the Daily opens. The queue keeps the newest 1000 events. Play never waits for it.
- **Memory:** Finish the Verse, Verse Scramble and Verse Repair update a per-verse FSRS-4.5 card (`lib/features/gameplay/domain/fsrs.dart`, a port of `services/api/src/fsrs.ts`). A clean answer is Good, a hinted one Hard, a miss Again. Due verses join the review queue and are dealt first in the local Daily Five.
- **Leagues:** the Together screen shows the weekly XP ranks for a group (default `global`).
- **Live quiz and tournaments:** the room shows a countdown from `deadlineAt` and `serverTime` and the points a correct answer is worth now (1000 falling to 500). A tournament shows its join code, then its room and final standings.

## Map Explorer and Heads Up

- **Map Explorer (G29):** about 30 places in `assets/data/bible_places.json`, with coordinates from OpenBible.info Bible Geocoding Data (CC BY 4.0). Each place has a confidence value, and disputed sites are marked. The map is drawn offline from a coarse outline and graticule. Score is `5000 * e^(-km/150)`. A list mode is the accessible alternative to tapping the map.
- **Heads Up:** a one-phone party deck. Sixty seconds, Correct and Pass buttons, cards from Who Am I? and Who Said It? with difficulty, and a results list. On Android and iOS the phone can score by tilt: down is correct, up is pass, once per tilt, and it must come back upright before the next. It is a setting (Settings, or the toggle on the Heads Up start screen) and the buttons always work. Where there is no sensor, such as Linux desktop, the toggle is hidden and the buttons are the only input.

## The modes that were hidden

Nothing is hidden: `HIDDEN_GAMES` in `scripts/pack_common.py` is empty, and every game has at least ten items (decision D15, 2026-11-28 update). Items are written in `scripts/content_*.py` and checked against the KJV source by `scripts/pack_validator.py` and `tests/test_content_*.py`. A pack game may carry a `mechanic` and a `deal` (items per round); the mechanic's own fields sit on each item.

- **Word Search:** the phone builds the grid from the item's word list, size and direction level (easy: right and down; medium: plus forward diagonals; hard: every direction, including reversed), with random fill and each word once. Drag across a word, or tap its first and last letter. Turn on the word list to read the rows as text and type each word found. After Check, missing words say where they start.
- **Ask Twenty Questions:** a limited menu of yes, no or unknown questions about a hidden person or object, then name it. Unknown is used where the KJV does not say.
- **Witness Interview:** a labelled fictional witness whose only answers are lines of the verse, three questions of six, then decide.
- **Riddles:** three layered hints on request. **Explain It Simply**, **Teach the Scholar**, **Analogy** and **Retell the Story** have a scored pick-one or ordering part; own words go to `/v1/reflect` when a server is saved, and are not graded offline.
- **Adaptive Duel:** five questions against a labelled practice bot. A win raises the next duel one level, a loss lowers it, a tie stays. The level only changes between duels.
- **Party games (Taboo, Charades, Draw and Guess, Team Relay):** choose two to four teams, pass the phone, show the prompt, and play a 60 second turn. Each team keeps a score. A relay gives each team its own chain of three stages. Draw and Guess has a finger pad whose strokes are never saved. A person in the room is the referee.
- **Scene games (Detective, Escape Room, Journey, Artifact Adventure):** tap objects on the picture, or use the same objects as a list. Clues go in a notebook marked as in the verse or scenery. A question unlocks once its needed clues are open. Escape rooms need props picked up elsewhere in the scene and are tested solvable from an empty inventory.
- **Character Quest:** one person per round, episodes in order, and a journal that fills as answers are right. Ruth, Joseph, Esther, David, Daniel and Moses are in.

The room server lists the modes that need the phone as not live, so a room is never dealt a prompt it cannot answer.
