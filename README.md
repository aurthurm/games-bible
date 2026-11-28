# Bible Games

Offline-first Scripture practice for phones: Finish the Verse, Who Am I?, Verse Scramble, Find the Evidence, Bible Connections, a shared Daily Bible Five, Map Explorer, Heads Up, and dozens more modes — all backed by KJV-verified question packs.

<p align="center">
  <img src="docs/images/home.png" alt="Home screen with streak and Continue card" width="280" />
  <img src="docs/images/shelves.png" alt="Game shelves by category" width="280" />
  <img src="docs/images/daily-five.png" alt="Daily Bible Five trail" width="280" />
</p>

<p align="center">
  <img src="docs/images/gameplay-feedback.png" alt="Instant right/wrong feedback" width="280" />
  <img src="docs/images/connections.png" alt="Bible Connections board" width="280" />
  <img src="docs/images/map-explorer.png" alt="Map Explorer guessing Capernaum" width="280" />
</p>

## What it is

A Flutter guest app that plays on the device, plus an optional Hono room server for shared dailies, progress sync, leagues, and private live rooms.

| Layer | Stack |
| --- | --- |
| Phone | Flutter 3.50 / Dart 3.14, Riverpod, go_router, SQLite |
| Rooms API | Hono on Node 24, `node:sqlite` |
| Content | Python pack builders + KJV source checks |

Scripture text is the public-domain King James (Pure Cambridge Edition source in `research/content/source/`). Illustrations are project-owned (Gemini-generated). Place coordinates for Map Explorer come from [OpenBible.info Bible Geocoding](https://www.openbible.info/geo/) (CC BY 4.0).

## Highlights

- **Real game loops** — instant right/wrong, XP, haptics, streaks, settings for sound / motion / Heads Up tilt
- **Daily Bible Five** — five local steps plus a Connections board; with a server, the same global puzzle and a spoiler-free share grid
- **Memory** — FSRS-4.5 per-verse reviews feed the daily and the review queue
- **Catalogue** — recall, people, order, evidence, groups, words, scenes, and party modes (Word Search grids, Ask Twenty Questions, Witness Interview, Detective / Escape rooms, Character Quest, Taboo / Charades / Draw and Guess, Team Relay, …)
- **Map Explorer** — tap a map (or use the list) and score by distance
- **Heads Up** — 60-second party deck; tilt down = correct, tilt up = pass on Android / iOS
- **Together** — private rooms, challenges, tournaments, weekly leagues (optional server)

<p align="center">
  <img src="docs/images/progress.png" alt="Progress with XP and streak" width="280" />
  <img src="docs/images/settings.png" alt="Settings for sound, haptics, motion, tilt" width="280" />
  <img src="docs/images/game-detail.png" alt="Game detail sheet" width="280" />
</p>

## Quick start

### Phone app

```bash
cd apps/mobile
flutter pub get
flutter test
flutter run -d emulator-5554   # or a USB device / Pixel emulator
```

Guest mode needs no account. Progress stays in on-device SQLite. Point the Together screen at a room server (or pass `--dart-define=BIBLE_GAMES_SERVER=http://…`) for daily sync, reflect checks, and live play.

More detail: [`apps/mobile/README.md`](apps/mobile/README.md).

### Room server

```bash
cd services/api
npm install
npm test          # needs Node 22+ (node:sqlite); Node 24 recommended
npm run dev       # http://0.0.0.0:3000
```

Optional: `OPENAI_API_KEY` for `/v1/reflect` (own-words checks). Never commit the key.

More detail: [`services/api/README.md`](services/api/README.md).

### Content packs

```bash
# from repo root
python3 scripts/build_g01_pack.py          # example builder
python3 -m pytest tests                    # KJV match, validators, content suites
```

Packs live in `apps/mobile/assets/packs/`. Builders call `scripts/pack_common.finalize()` (difficulty, answer shuffle, `rightsStatus: public-domain`). `scripts/pack_validator.py` checks leaks, duplicates, answer-position balance, and verse accuracy.

## Repository layout

```
apps/mobile/          Flutter app, packs, illustrations, Map Explorer data
services/api/         Hono rooms, daily, sync, FSRS, leagues
scripts/              Pack builders, content modules, validator
tests/                Python pack / content tests
research/             Product research, decisions, KJV source
docs/images/          README screenshots (Pixel 9a emulator)
```

## Checks

| Suite | Command |
| --- | --- |
| App | `cd apps/mobile && flutter analyze && flutter test` |
| API | `cd services/api && npm test` (Node 24) |
| Packs | `python3 -m pytest tests` |

## Status

This is an active practice build: offline play is first-class; multiplayer and AI grading are opt-in through the room server. Billing, payouts, and public matchmaking stay out of scope.

Product decisions and acceptance notes live under [`research/HANDOFF/`](research/HANDOFF/).
