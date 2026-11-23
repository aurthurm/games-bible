# Bible Games mobile

Local guest build of **Finish the Verse**, **Who Am I?**, **Verse Scramble**, **Find the Evidence**, and **Daily Bible Five**. Progress stays on the device. This phone build does not call the room server in `services/api`. There is no account, subscription, or payout path in this build.

Scripture on screen is copied from `research/content/source/bible-kjv-full.md` (Pure Cambridge Edition source). Public distribution is off until edition rights and a full text check are cleared. The in-app About screen lists the other features that stay off.

## Run

From this directory, with Flutter 3.50 (Dart 3.14) or a compatible stable SDK:

```bash
flutter pub get
flutter test
flutter run -d emulator-5554
```

`flutter run -d linux` also works on a machine with the Linux desktop toolchain. A fresh install starts in guest mode. The home suggests one next game from rounds already played on this device, then lists the modes under categories. Empty categories stay hidden. **Play now** begins Finish the Verse. **Bible Connections** sorts words into named groups. **Who Knows the Chapter?** is an open-book chapter quiz. **Who Said It?** names the speaker of a quotation, with no portrait. **Name That Book** asks which book a line comes from. The other local P1 modes are True/False/Not Stated, Odd One Out, Before or After, Missing Name, Verse Repair, What Happens Next, Build the Timeline, Spot the Invented Detail, Word Guess, Name Unscrambler, Word Search, and untimed Bible Charades. Local P2 adds Verse Reference Challenge, a one-across crossword, Passage Jigsaw, Hidden Bible Names, Bible Taboo, Theme Trail, Bible Treasure Hunt, Teach the Confused Scholar, a packed riddle, Yes/No/Unknown, paper Draw and Guess, a one-device Adaptive Bible Duel, and a three-question Pass and Play Relay. Bible Detective, Escape the Bible Room, Journey Through the Bible, Character Quest, and Artifact Adventure play with unreviewed draft pictures. Those pictures are not licensed and not a public release. Journey is a story path, not a map. Explain It Simply, Retell the Story, and Bible Analogy Challenge score a verse check on the phone. Own words are sent to OpenAI only when the room server has `OPENAI_API_KEY` set outside the repo. Without that key, the words are not graded. Clue Creator saves drafts and scores no XP. Family profiles stay on the phone and have no chat. Challenge a Friend, a private live quiz, and Church Tournament use the room server. A tournament has no prizes. Bible Detective, friend challenges, live quizzes, and family profiles stay pending. Scene art, open-ended grading, clue publishing, and church tournaments stay pending. Voice, AI, and payouts stay off. **Who Am I?** begins a three-person clue round. **Verse Scramble** begins a three-verse ordering round. **Find the Evidence** asks which passage supports a claim. **Daily Bible Five** plays one of each, then a second Who Am I?, for the local date. Pause keeps each round separately. Practice XP is recorded once per correct answer. The small-phone check uses the `Small_Phone` emulator, adb `emulator-5556`, at 360 by 640 dp.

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
- No portraits. Public release, payments, and multiplayer stay off.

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
