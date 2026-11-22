# Bible Games mobile

Local guest build of **Finish the Verse**. Progress stays on the device. There is no account, score server, multiplayer, subscription, or payout path in this build.

Scripture on screen is copied from `research/content/source/bible-kjv-full.md` (Pure Cambridge Edition source). Public distribution is off until edition rights and a full text check are cleared. The in-app About screen lists the other features that stay off.

## Run

From this directory, with Flutter 3.50 (Dart 3.14) or a compatible stable SDK:

```bash
flutter pub get
flutter test
flutter run -d emulator-5554
```

`flutter run -d linux` also works on a machine with the Linux desktop toolchain. A fresh install starts in guest mode. **Play now** begins a six-question round. Pause keeps the round. Practice XP is recorded once per correct verse.

On a desktop or CI machine without a phone, `flutter test` is the acceptance check. It does not need a device.

## Checks

```bash
flutter analyze
flutter test
python3 -m unittest tests/test_g01_pack.py
```

Run the Python check from the repository root. It hashes the supplied markdown, checks the 66-book set, and proves every pack quotation matches that file.

Rebuild the pack only from the source file:

```bash
python3 scripts/build_g01_pack.py
```

## Round rules

- Choose the missing word, then two blanks, then type a missing phrase. The round is untimed.
- Practice ignores capitalisation and punctuation and accepts a declared alias such as `only-begotten`.
- Exact memory keeps capitalisation and punctuation. The rules are shown before and during the round.
- Correct without a hint: 100 practice XP. Correct after the one hint: 60. A miss: 0.
- XP is never negative. A miss does not spend XP and does not block a later correct answer. A second success on the same verse adds 0.
- After each answer the exact verse is shown. Evidence gives the verse id, for example `kjv-pce-source-v1:JHN.3.16`.
- A withdrawn pack item is never dealt.

The same seed always deals the same six questions. Acceptance detail is in `research/HANDOFF/MVP-ACCEPTANCE.md` under the G01 slice.
