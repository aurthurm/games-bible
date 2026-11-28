# Decision register — update before irreversible choices

| Ref | Proposed default | State | Verification / owner |
|---|---|---|---|
| D01 | Flutter mobile | Confirmed for the client, 2026-11-22 | Flutter 3.50.1 / Dart 3.14.0 on this machine. Expo SDK 54 was compared and not adopted. See the log below. |
| D02 | Hono on Node for rooms | Confirmed for the room server, 2026-11-23 | Official `create-hono` Node template. FastAPI was not started. Fastify was the other candidate. See the log below. |
| D03 | Guest-first and local SQLite scripture/progress | Confirmed for G01 | sqflite schema version 1. Drift remains acceptable later; G01 uses explicit SQL migrations. |
| D04 | Working name VerseQuest | UNRESOLVED | Legal trademark, domain and store search |
| D05 | KJV markdown as source input | Cleared 2026-11-28 (D16) | The text was freely and publicly downloaded and is free to use. Territories and accuracy audits are no longer a launch block. |
| D06 | Adults/families/groups focus | UNRESOLVED | Pilot customer discovery |
| D07 | No paid gifts, cash payouts or player cash awards in P0 | Decided for safety | Revisit only with legal/app store/provider approvals |
| D08 | Subscriptions after reliable free core | Proposed | Merchant eligibility, platform billing, local jurisdiction |
| D09 | AI used to draft reviewed content, not source scripture | Proposed | Human editorial review and cost/privacy tests |
| D10 | No public free-text chat at launch | Proposed | Moderation capacity, child risk and platform policies |
| D13 | Codex draft art is not clearance | Superseded 2026-11-28 (D16) | Ten PNGs in `apps/mobile/assets/illustrations/`. Now `licensed` and `publicRelease` are true. |
| D14 | OpenAI may comment on a player's own words | Confirmed 2026-11-23 | The key stays in `OPENAI_API_KEY` outside the repo. The model cannot add a verse id or replace the supplied text. Without a key, those words are not graded. |

For each changed entry, capture date, reasoning, alternatives, approvals, affected systems and rollback path. Avoid treating price and revenue scenarios as market facts.

## 2026-11-22 — client and backend for the first game

**D01 / D11 — stay on Flutter.** Expo (SDK 54, React Native 0.81) can do this quiz: `expo-sqlite` is a real offline store, and RevenueCat supports Expo purchases from a dev build. That does not improve the product. The MVP engines are deterministic text, chips, and ordering, with later illustrated scenes. Those rules live in one Dart library and are tested without a device. Downloadable packs are data, and the engines ship with the app. Expo's EAS Update would let JavaScript rules change outside a store build, which cuts against that boundary. The planning package, the `GameEngineAdapter` contract, and the installed toolchain are already Flutter. Nothing in the repo is React Native. Rollback is to keep the pure scoring library and rebuild the widgets; no server contract depends on the client yet.

Tradeoff accepted: we do not get Expo's over-the-air JavaScript updates or a JavaScript hiring pool. Content updates the plan actually wants are versioned data packs, which the Flutter app can load without a code push.

**D02 / D12 — no backend for Finish the Verse.** The first game is guest, offline, untimed practice. The phone is the authority for that practice XP. A server is not required to deal a question, check it, show the verse, or resume. Multiplayer is specified as a later identical-pack duel and private live rounds. Competitive scores, hidden answer keys, accounts, family permissions, receipt validation, and editorial withdraw-to-clients are what require FastAPI, PostgreSQL, and idempotent sync. Those stay off. Building the API now would not make this round playable.

**D05 — unchanged block.** The starter pack quotes the supplied Pure Cambridge Edition file and records `unresolved-not-for-public-distribution`. The app is not a store release. Payments, diamonds, gifts, payouts, AI quotations, and child social play are compile-time flags set to off.

## 2026-11-23 — room server runtime

**D02 — Hono, not FastAPI.** Aurthur asked for the server that rooms need, and asked for Hono or Fastify through the official project scaffold. FastAPI had not been started. The official command `npm create hono@latest services/api -- --template nodejs` created the Node service. Hono was chosen over Fastify because that scaffold is the one the project already matches: a small TypeScript HTTP app plus the official `@hono/node-ws` upgrade. Fastify remains a rollback if the plugin ecosystem becomes the reason to move. Rollback of the whole server is to stop the process; the phone build does not call it.

The phone remains the authority for practice XP. Room points are a separate score for that room. The server does not send verse text. It sends a reference and a verse id after an answer or a reveal, and the phone shows the verse it already stored.

One process hosts every tenant. `global` is the shared tenant and its rooms are still private by code. An organization tenant only answers to its members. SQLite holds the durable event log for this process. A second process would need a shared database and a shared fan-out bus; Redis was not added ahead of that. Payments, child profiles, generated scripture, and public scripture distribution stay out of this service.

## 2026-11-23 — draft illustrations

**D13 — draft art is not clearance.** Codex CLI generated ten PNGs for Bible Detective, Escape the Bible Room, Journey Through the Bible, Character Quest, and Artifact Adventure. They live in `apps/mobile/assets/illustrations/` with `licensed: false` and `publicRelease: false`. The pictures are not a licence, not an editorial review, and not a claim about how a person looked. The five modes can be played on the phone with those drafts. A reviewer has still not approved the pictures. Payments, accounts, and generated scripture stay off.

## 2026-11-23 — OpenAI for a player's own words

**D14 — OpenAI compares words with the supplied verse.** Explain It Simply, Retell the Story, and Bible Analogy Challenge let someone type their own words. The phone sends those words to the room server. The server sends OpenAI only the sentences already stored from the supplied KJV file, with the verse ids those sentences already have. The model may say which of those ids the words cover, and may add a short comment. The server drops any verse id the model invents. A comment that uses Bible diction and is not in the supplied text is dropped. The verse on screen stays the supplied text. Practice XP for the words is 100 only when that check marks a supplied verse, and 0 when it does not. If `OPENAI_API_KEY` is missing, the phone says the words are not graded and the choice or the event order can still be scored. The key is not stored in the repository. The model name defaults to `gpt-4.1-mini` and can be overridden with `OPENAI_MODEL`.

## 2026-11-28 — filler removed, validator added, thin modes cut (D15)

**D15 — no padding; a mode with too little real content is hidden, not filled.** `scripts/minimum_ten.py` padded every pack to ten items with templated lines from 1 Chronicles 1-2. That was 321 of 477 items. The script is deleted and no build script imports it. Every build script now ends in `pack_common.finalize()`, which does three things deterministically: it places pick-one answers with a seeded, balanced shuffle (the right answer is no longer stored first); it gives every item a `difficulty` of 1, 2 or 3 (authors set it; otherwise it is inferred from the text length); and it writes the `hidden` flag below.

**Flag.** A cut mode carries `hidden: true` and `hiddenReason: "<why>"` on its game object in multi-game packs (`local_p2`, `remaining_p1`, `remaining_modes`, `draft_scenes`) and at the pack root in single-game packs (`who_knows_the_chapter`). The flag is absent for visible games. The Dart `LocalGame.hidden` / `hiddenReason` and the API catalogue `hidden` field read it. No UI file was changed; the UI worker decides what hidden means on screen. The source of truth for the list is `HIDDEN_GAMES` in `scripts/pack_common.py`. `tests/test_minimum_ten.py` fails if a visible game has fewer than six active items or a hidden game has no reason.

**Validator.** `scripts/pack_validator.py` runs under pytest (`tests/test_pack_validator.py`) over every pack. Errors: difficulty is 1-3; no `plus-` filler id; a withdrawn item has a reason; a visible game has at least six active items; options are distinct within an item and contain the answer; with six or more pick-one items no answer position holds more than half; the answer is not a whole word of the prompt, quotation or claim; a Who Am I clue does not say the person's name; no duplicate id, prompt, quotation, claim, verse, board or group word-set; every cited verse equals the supplied KJV text. Warning: with six or more items, one book supplies more than half.

**Decision list for the filler-template modes.** "Authored" means at least six genuine, KJV-checked items were written. "Hidden" means the pack carries the flag.

| Mode | Game id | Decision | Active items |
|---|---|---|---|
| G07 Bible Odd One Out | `odd-one-out` | Authored | 8 |
| G12 Bible Word Search | `word-search` | Hidden: no grid builder or word lists; one hand-typed grid | 1 |
| G13 Bible Crossword | `bible-crossword` | Authored (clue and answer, no grid) | 8 |
| G15 Name Unscrambler | `name-unscrambler` | Authored | 8 |
| G19 Hidden Bible Names | `hidden-bible-names` | Authored, natural sentences | 8 |
| G27 What Happens Next? | `what-happens-next` | Authored | 9 |
| G31 Ask Twenty Questions | `yes-no-unknown` | Hidden: needs an answerer | 1 |
| G32 AI Bible Riddles | `reviewed-riddle` | Hidden: no authored riddles | 1 |
| G33 Witness Interview | `witness-interview` | Hidden: needs the AI check or live play | 1 |
| G34 Explain It Simply | `explain-it-simply` | Hidden: needs the AI check | 1 |
| G35 Spot the Invented Detail | `spot-invented` | Authored | 9 |
| G36 Teach the Confused Scholar | `teach-the-scholar` | Hidden: needs the AI check | 1 |
| G37 Bible Analogy Challenge | `bible-analogy` | Hidden: needs the AI check | 1 |
| G38 Adaptive Bible Duel | `adaptive-duel` | Hidden: no adaptive engine or opponent | 2 |
| G42 Team Bible Relay | `team-relay` | Hidden: no team or live room | 3 |

Also hidden, because only a handful of genuine items remain once filler is gone and they were never in the cut list: G21 Bible Detective, G22 Escape the Bible Room, G23 Journey Through the Bible, G24 Character Quest, G30 Artifact Adventure (draft art also unlicensed, D13), G39 Retell the Story, G43 Who Knows the Chapter (only Psalm 23), G44 Bible Taboo, G45 Bible Charades, G46 Draw and Guess. Also authored to at least six because the engines are generic and the content was cheap to make: G05 Verse Reference, G06 True/False/Not Stated, G08 Before or After, G09 Missing Name, G14 Word Guess, G16 Verse Repair, G17 Passage Jigsaw, G20 Theme Trail, G25 Build the Timeline, G26 Treasure Hunt.

**Alternatives.** Keep the filler and relabel it: rejected, it is repetitive and the plan's review names it as the main complaint. Delete the cut modes from the packs: rejected, the engines and their tests stay useful and the room server still deals them (the API tests use `reviewed-riddle`, `theme-trail`, `passage-jigsaw`). **Rollback.** Remove a game id from `HIDDEN_GAMES` and rebuild; the game is visible again but then must have six items or `tests/test_minimum_ten.py` fails.

**Real content added.** Bible Connections now has 32 hand-made boards (was 2 plus filler). G01 Finish the Verse, G11 Verse Scramble and G03 Who Am I gained Old Testament items, with every quotation read from `research/content/source/bible-kjv-full.md`. G02 Who Said It and G04 Name That Book lost the "always David" and "always 1 Chronicles" filler and were rebuilt with varied speakers and books. G28 Find the Evidence has per-claim distractors and no ambiguous claims.

## 2026-11-28 — rights cleared (D16)

**D16 — the Bible text and the illustrations are cleared for public use.** The project owner confirmed that the King James text in `research/content/source/bible-kjv-full.md` was freely and publicly downloaded and is free to use, and that the ten illustrations were generated by the owner with Gemini and are the project's to use. This supersedes the block in D05 and the "not clearance" state in D13.

**Changes.** Every pack now records `rightsStatus: "public-domain"`. The value is the `RIGHTS_STATUS` constant in `scripts/pack_common.py`, and `finalize()` writes it last, so a build script cannot override it. Packs that carry `licensed` and `publicRelease` flags (`draft_scenes`, `remaining_modes`) get both set to true. `apps/mobile/assets/illustrations/manifest.json` records `rightsStatus: "project-owned"`, `licensed: true`, `publicRelease: true`, `generator: "Gemini"`, `owner: "project"`. The home screen no longer says public release is off, and the pack tests assert the new status. The `FeatureFlags` class and About screen were already removed from the app.

**Not changed.** Payments, diamonds, gifts, payouts, and child social play stay out of scope by D07 and D10. `independentReview` stays false: no outside editor has checked the questions. The pack `editionLabel` still reads "supplied source". Rollback is to set `RIGHTS_STATUS` back and rebuild the packs.

## 2026-11-28 — hidden modes made alive (D15 update)

**D15 — every mode D15 hid is authored and offered; `HIDDEN_GAMES` is empty.** The nineteen hidden modes now have at least ten genuine, KJV-checked items each (G43: ten questions in each of twelve chapters), spread over at least five books, with difficulty 1 to 3 all used. Verse text only comes from `kjv_md`; the shared validator passes with no errors and no warnings. The flag mechanism stays: add a game id to `HIDDEN_GAMES` and rebuild to hide a mode again, and `tests/test_unhidden_modes.py` will say so.

**Content.** Authoring lives in `scripts/content_*.py`, one module per family, each called from the pack builders (`pack_items.py` holds the shared evidence and scene helpers). Each module has its own test under `tests/test_content_*.py`; `tests/test_unhidden_modes.py` asserts the counts, books, levels, mechanic names and that nothing is hidden.

| Mode | Game id | Items | Mechanic now |
|---|---|---|---|
| G12 Word Search | `word-search` | 12 themed word lists | The phone generates a grid from the word list and the round seed (8, 10 or 12 squares; right/down, then forward diagonals, then every reverse; random fill; each word once). Drag across a word, or tap its first and last letter. A word list with typed entry is the accessible way to play, and missed words are located after Check. |
| G31 Ask Twenty Questions | `yes-no-unknown` | 10 | A menu of 12 to 14 yes, no or unknown questions per hidden person or object, a limit of six, replies grounded in cited verses (unknown where the KJV is silent), then name it from five candidates. Every wrong candidate is ruled out by at least two questions. |
| G32 Bible Riddles | `reviewed-riddle` | 12 | Hand-written riddles with three layered hints shown on request. |
| G33 Witness Interview | `witness-interview` | 12 | A labelled fictional witness, six questions, three can be asked, each reply is a word-for-word line of the verse; then decide. |
| G34 Explain It Simply | `explain-it-simply` | 12 | The passage is on screen, pick its main point; own words go to `/v1/reflect` online and are not graded offline. |
| G36 Teach the Scholar | `teach-the-scholar` | 12 | A study note with a factual mix-up and four corrections. Same reflect path. |
| G37 Bible Analogy | `bible-analogy` | 12 | A made-up modern scene, four stories, answer is the story it was written for. Same reflect path. |
| G38 Adaptive Duel | `adaptive-duel` | 15 (five per level) | Five questions at the current level against a labelled practice bot whose chance of a right answer falls with item difficulty. A win raises the next duel one level, a loss lowers it, a tie stays. The level changes between duels, not mid-duel. |
| G42 Team Relay | `team-relay` | 12 (four chains of three stages) | Pass-and-play with two to four teams. Each team gets its own chain (name the person, find the words, find the evidence) with a hand-off between stages, and team scores. |
| G21 Bible Detective | `bible-detective` | 12 | Tap targets on the draft picture, a notebook that marks each clue as in the verse or scenery, and a final deduction that unlocks once the needed clues are open. |
| G22 Escape the Bible Room | `escape-the-bible-room` | 12 | Locks that need invented props picked up elsewhere in the scene; every room is checked solvable from an empty inventory. No timer. |
| G23 Journey | `journey-through-the-bible` | 12 routes | Tap the stops on the Genesis route picture to read them, or use the list; the other eleven routes are text-only. Then order the stops. A journal line is unlocked. |
| G24 Character Quest | `character-quest` | 24 (six people, four episodes each) | One person per round, episodes in order, a journal that fills from correct answers. Ruth keeps her pictures; the other five are text-only. |
| G30 Artifact Adventure | `artifact-adventure` | 12 | Inspect a generic object, connect it to its passage, unlock a journal line. The sling has hotspots on its picture. |
| G39 Retell the Story | `retell-the-story` | 12 | Four or five events to order, each tied to its verse; own words go to the reflect check. |
| G43 Who Knows the Chapter | `g43-who-knows-the-chapter` | 12 chapters, 10 questions each | Open book. The root `hidden` flag is false. |
| G44 Bible Taboo | `bible-taboo` | 20 | Large term, forbidden-word chips, a 60 second timer, two to four teams, a person in the room referees. |
| G45 Bible Charades | `charades` | 17 | A silent action prompt, timer, team scores. Sensitive events are left out. |
| G46 Draw and Guess | `draw-and-guess` | 19 | A drawable prompt and a finger drawing pad that is never saved, timer, team scores. |

**How the engine changed.** Packs may carry a game `mechanic` and a `deal` (items per round); mechanic data sits on the item (`words`, `ask`, `interview`, `hints`, `scene`, `character`, `stage`, `term`, `taboo`). The local round state gained scene, question and hint progress, team scores and the duel bot, all saved with the round. Party games no longer vanish when the pack loads. The Heads Up screen and tilt are untouched.

**Room server.** Modes that need the phone (word search, ask, interview, scene, journey, quest, artifact, relay) are listed in the catalogue as not live, with the reason, so a room is never dealt a prompt that has no way to be answered. Duel, riddle, explain, scholar, analogy and retell stay live because their scored part is plain pick-one or ordering.

**Not changed.** The pictures are unchanged and keep their draft captions. `independentReview` stays false. No speech, camera, or storage of drawings. Rollback per mode is to add its id to `HIDDEN_GAMES` and rebuild.
