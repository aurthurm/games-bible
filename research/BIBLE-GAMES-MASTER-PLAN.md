# Bible Games — complete combined plan

Prepared for Aurthur Musendame · 8 October 2026

This combined copy includes the index and all 21 topical specification/review documents. The ZIP also contains separate Markdown files, a machine-readable game catalogue, financial scenarios, source audit and UI concepts. This is a planning deliverable, not an implemented app.


---

**Source document: 00-START-HERE.md**

# Bible Games — complete product and engineering plan

Prepared for Aurthur Musendame • 8 October 2026 • Planning baseline v1.0

**Working name:** VerseQuest. This is a placeholder, not a cleared brand or available domain. All prices are proposed USD test prices. All economics, staffing, timings and conversion rates are assumptions unless expressly identified as verified facts.

## Read this first

Build one mobile app that combines scripture learning, enjoyable puzzles, illustrated investigations and private group play. Make the Bible available offline. Reuse native game mechanics across all 50 proposed game modes. Ship a narrow, polished first release; make the full catalogue the long-term roadmap.

Revenue starts with individual/family subscriptions and group hosting. Creators can later earn for approved content and hosted experiences. Ordinary players do not earn withdrawable money by answering questions. A diamonds-to-creator-earnings design is included as a conditional later feature, with separate balances, settlement rules and country gates.

This package is a specification and set of visual concepts, not an implemented production application. No accounts, payments, payouts or Google Docs were created. The user allowed a Markdown package as an alternative to Google Docs; this deliverable uses that route.

## Package map

| File | Contents |
|---|---|
| [01-product-strategy.md](01-product-strategy.md) | Product positioning, audiences, scope and navigation |
| [02-all-50-games.md](02-all-50-games.md) | Every game, gameplay loop, visual treatment, AI, multiplayer and release stage |
| [03-ui-screen-flows.md](03-ui-screen-flows.md) | Screen inventory and complete journeys, errors and permissions |
| [04-design-system-accessibility.md](04-design-system-accessibility.md) | Visual tokens, components, responsive and accessible interaction |
| [05-mobile-architecture.md](05-mobile-architecture.md) | Flutter structure, reusable mechanics, state and offline sync |
| [06-backend-architecture.md](06-backend-architecture.md) | FastAPI structure, boundaries, workers and scaling |
| [07-data-model-api-contracts.md](07-data-model-api-contracts.md) | Tables, ownership, endpoints, JSON examples and state machines |
| [08-bible-import-content-pipeline.md](08-bible-import-content-pipeline.md) | Actual input audit, scripture IDs, validation, editorial publication |
| [09-ai-voice-personalisation.md](09-ai-voice-personalisation.md) | Grounded AI, costs, async execution, speech and evaluation |
| [10-multiplayer-tournaments.md](10-multiplayer-tournaments.md) | Async, private live, cooperative and hosted games; fairness and reconnects |
| [11-monetisation-subscriptions.md](11-monetisation-subscriptions.md) | Free/paid entitlements, billing, pricing and purchase lifecycle |
| [12-diamonds-gifting-payouts.md](12-diamonds-gifting-payouts.md) | Conditional gifts, ledger, payout architecture and fraud handling |
| [13-creators-revenue-share.md](13-creators-revenue-share.md) | Content creators, hosts, affiliations, contracts and allocation |
| [14-safety-privacy-security-rights.md](14-safety-privacy-security-rights.md) | Children, community, security, rights and launch-country reviews |
| [15-infrastructure-quality-operations.md](15-infrastructure-quality-operations.md) | Deployment, testing, observability, support and incident playbooks |
| [16-roadmap-team-budget.md](16-roadmap-team-budget.md) | Sequencing, staffing, effort bands and launch gates |
| [17-growth-analytics-financial-model.md](17-growth-analytics-financial-model.md) | Distribution, funnel, MRR, margin, churn and experiment design |
| [18-delivery-backlog-acceptance.md](18-delivery-backlog-acceptance.md) | Prioritised epics and concrete acceptance checks |
| [19-decisions-sources-open-questions.md](19-decisions-sources-open-questions.md) | Decision log, primary sources and unresolved business decisions |
| [20-content-art-production.md](20-content-art-production.md) | Launch packs, art/audio specifications, editorial workflow |
| [visuals/ui-preview.html](visuals/ui-preview.html) | Self-contained interactive screen explorer; simulated UI only |
| [visuals/mobile-screen-board.png](visuals/mobile-screen-board.png) | Shareable mobile screen concept board |
| [21-validation-and-review-notes.md](21-validation-and-review-notes.md) | Completed checks and practical limitations |
| [BIBLE-GAMES-MASTER-PLAN.md](BIBLE-GAMES-MASTER-PLAN.md) | Combined reading copy of the complete plan |
| [game-catalogue.json](game-catalogue.json) | Machine-readable catalogue of all 50 modes |
| [planning-model.csv](planning-model.csv) | Editable revenue scenarios |
| [source-audit.json](source-audit.json) | Bible source counts, hashes and parity checks |

## Proposed first release

P0: Finish the Verse, Who Am I?, Verse Scramble, Find the Evidence, and Daily Bible Five. The Daily Five is a curated playlist, not a fifth independent renderer. Add offline KJV reading, progress, guest mode and verified subscriptions. Prototype Detective visually during P0 but publish it at P1 after editorial and art validation.

P1: Bible Connections, Bible Detective, Challenge a Friend, chapter challenges and private hosted live quizzes. P2 adds voice-rich play, approved creator content and more adventures. P3 covers specialised modes and only conditionally creator gifting/payouts.

## Non-negotiable product rules

1. Exact scripture comes from the versioned Bible store, never a generated quotation.
2. Every scored answer has evidence; disputable interpretations are not speed-quiz facts.
3. Learning access is useful on the free tier. Payment never improves ranked scoring.
4. Children have parent-managed profiles, private circles and no monetised gifts.
5. Purchased Diamonds and creator USD earnings are separate assets. XP never becomes cash.
6. Native engines execute code shipped with the app. Downloadable packs are schema-validated data, not arbitrary executable mini-apps.
7. Operational feature flags can disable risky features without removing ordinary play.
8. Metrics, revenue forecasts and deadlines in this pack require real-world validation.


---

**Source document: 01-product-strategy.md**

# Product strategy and scope

## Promise

“Play, discover and remember the Bible—alone, with family, or with your group.” The product is a game collection with a scripture foundation. Reading, evidence and learning connect the collection so that fifty modes do not become fifty disconnected apps.

## Audiences and their jobs

| Audience | Primary need | Default experience | Purchase decision |
|---|---|---|---|
| Adult casual learner | A satisfying short challenge | Daily Five, riddles, progress | Individual subscription |
| Engaged Bible learner | Recall and passage understanding | Memory practice, evidence games, thematic packs | Individual subscription |
| Parent and child | Safe shared learning | Parent-managed profiles, private family sessions | Parent buys family plan |
| Youth/Sunday school leader | Run a group without preparing every question | Chapter packs, PIN rooms, hosted quizzes | Group/organisation plan |
| Content creator/teacher | Publish accurate engaging challenges | Reviewed authoring templates | Creator agreement, later earnings |
| Low-connectivity player | Enjoy play with limited data | Offline packs, small downloads | Optional subscription via available store |

Choose adult casual learners and parents as the first consumer audience; pilot private group play with real church leaders before building public matchmaking. Launch English KJV first. Test with Zimbabwe-based users and an international English-speaking audience rather than assuming one market's pricing fits all.

## One app, five primary tabs

- **Home:** Daily Five, resume adventure, recommended modes, private challenges and downloaded status.
- **Play:** all available game modes, categories, filters, favourites, search and recently played.
- **Journey:** story chapters, detective cases, book paths and achievement collections.
- **Together:** family circles, friend challenges, group rooms and host dashboard when eligible.
- **Me:** progress, saved verses, downloads, settings, subscription and parent controls.

Creator Studio is a permissioned destination from Me and a separate web workspace. Shop is contextual from premium prompts or Me; it is not a sixth permanent tab. Earnings appears only for eligible adult creators after that programme is launched. Do not show unfinished games as playable; the catalogue can show a modest roadmap outside the core play flow.

## Shared game session model

Choose mode → select pack/book/difficulty → view short how-to → start session → play rounds → reveal evidence and explanation → results → optional review/rematch/share.

Every session records game ID, content revision, translation, settings, player profile, progress and result. Modes customise rendering and rules, but use the same content, evidence, accessibility, reporting and progression infrastructure.

## Progression and learning

XP measures participation; mastery measures repeated evidence-backed success. They must not be conflated. A player's low score never implies deficient faith. Avoid labels such as “holy rank” and avoid manipulating religious guilt.

Mastery tracks book/theme/mechanic skills. A correct answer with heavy hints counts as learning progress but not full recall mastery. Queue missed verses for spaced practice. Daily streaks are optional, pauseable and purely motivational; do not sell streak restoration.

Achievements: first session, first book pack, complete an evidence hunt, five cooperative sessions, improve a weak topic. Cosmetic titles use neutral terms such as Explorer and Story Solver. No payment buys mastery or competitive XP.

## Content categories

People; Places; Words and Verses; Stories and Events; Objects; Themes; Memory; Investigation; Family; Multiplayer. Difficulty is separate from age suitability. A complex but gentle genealogy question and an easy question about a violent passage need different filters.

Each pack declares translation, age band, difficulty, game compatibility, offline support, content advisories, author/reviewer and revision. Family defaults use curated passages; whole-Bible reading is a separate parent-manageable feature.

## Social scope

P0 has no public feed, direct messaging or public child profiles. P1 introduces private invite-based play and preset reactions. Public matchmaking requires adequate moderation and enough concurrent demand. Real-time audio/video streaming is not part of the initial product; it would create a different media and safety workload.

## Product boundaries

This is scripture learning and entertainment. Fictional adventure scenes and simulated character interviews are labelled. Do not impersonate God as an AI authority, present AI prophecy, score theological worthiness or replace pastoral/professional help.

Paid competitive entry, cash rewards for quiz performance, player wagers and transferable balances are excluded from the base product. Creator commerce is a separate conditional programme detailed in files 12 and 13.

## Retention loop

Discover a short game → understand an answer → see a small achievable next challenge → save a verse or invite an existing private contact → return for a new curated pack. Novelty comes from quality content, a progressing journey and social connection, not endless random questions or mandatory spending.

## Scope success

A first release succeeds when players complete their first session without coaching, evidence is trustworthy, the experience works offline, parents understand controls and enough users repeatedly choose to play. Subscription conversion comes after those conditions. Publish retention targets as hypotheses, not claims of product-market fit.


---

**Source document: 02-all-50-games.md**

# All 50 game modes

All examples below are proposed content briefs, not already published game assets. Reviewed packs must validate every reference and answer against the imported Bible. No mode awards withdrawable cash for game performance.

## Catalogue and rollout

| ID | Game | Release | Engine |
|---|---|---|---|
| G01 | Finish the Verse | P0 | answer |
| G02 | Who Said It? | P1 | answer |
| G03 | Who Am I? | P0 | clues |
| G04 | Name That Book | P1 | answer |
| G05 | Verse Reference Challenge | P2 | answer |
| G06 | True, False, or Not Stated? | P1 | answer |
| G07 | Bible Odd One Out | P1 | grouping |
| G08 | Before or After? | P1 | ordering |
| G09 | Missing Name | P1 | answer |
| G10 | Daily Bible Five | P0 | playlist |
| G11 | Verse Scramble | P0 | ordering |
| G12 | Bible Word Search | P1 | grid |
| G13 | Bible Crossword | P2 | grid |
| G14 | Bible Word Guess | P1 | word |
| G15 | Name Unscrambler | P1 | word |
| G16 | Verse Repair | P1 | answer |
| G17 | Passage Jigsaw | P2 | ordering |
| G18 | Bible Connections | P1 | grouping |
| G19 | Hidden Bible Names | P2 | word |
| G20 | Theme Trail | P2 | evidence |
| G21 | Bible Detective | P1 | scene |
| G22 | Escape the Bible Room | P2 | scene |
| G23 | Journey Through the Bible | P2 | journey |
| G24 | Character Quest | P2 | journey |
| G25 | Build the Timeline | P1 | ordering |
| G26 | Bible Treasure Hunt | P2 | evidence |
| G27 | What Happens Next? | P1 | answer |
| G28 | Find the Evidence | P0 | evidence |
| G29 | Bible Map Explorer | P3 | map |
| G30 | Artifact Adventure | P2 | scene |
| G31 | Ask Twenty Questions | P2 | conversation |
| G32 | AI Bible Riddles | P2 | clues |
| G33 | Witness Interview | P3 | conversation |
| G34 | Explain It Simply | P2 | conversation |
| G35 | Spot the Invented Detail | P1 | evidence |
| G36 | Teach the Confused Scholar | P2 | evidence |
| G37 | Bible Analogy Challenge | P3 | conversation |
| G38 | Adaptive Bible Duel | P2 | answer |
| G39 | Retell the Story | P2 | conversation |
| G40 | Clue Creator | P2 | authoring |
| G41 | Live Bible Quiz Battle | P1 | live-rounds |
| G42 | Team Bible Relay | P2 | live-rounds |
| G43 | Who Knows the Chapter? | P1 | playlist |
| G44 | Bible Taboo | P2 | party |
| G45 | Bible Charades | P1 | party |
| G46 | Draw and Guess | P2 | drawing |
| G47 | Cooperative Escape Quest | P3 | scene |
| G48 | Church Tournament | P2 | live-rounds |
| G49 | Challenge a Friend | P1 | playlist |
| G50 | Family Mixed-Level Mode | P1 | playlist |

## Common gameplay contract

Every mode has a how-to, settings, accessible input, pause/resume where appropriate, evidence reveal, report action, results and next step. Published packs declare Bible version, difficulty, age suitability, content revision and offline capability. A live round is verified by the server; offline progress never becomes competitive evidence by itself.

Free players receive starter packs and rotating challenges. Premium pays for additional reviewed content, adventures, personalisation and convenience; paying does not change ranked answers, timing or scoring. Hosting plans pay for organiser features and capacity. AI is optional unless a mode explicitly depends on conversation.

## G01 — Finish the Verse

**Release:** P0 · **Reusable engine:** `answer`

**Presentation:** Scripture card with missing-word chips; optional spoken verse.

**Play loop:** Choose a missing word, then progress to multiple blanks and typed recall. Reveal the exact verse after each attempt. Practice accepts configurable punctuation/case; exact-memory mode clearly declares its rules.

**Example brief:** John 3:16: select a missing word from four plausible options.

**AI:** Select suitable spans and difficulty offline; never generate the displayed quotation.

**Together:** Async identical-pack duel; private live rounds later.

**Production requirements:** Approved memory-friendly verses, span offsets, accepted text normalisation.

## G02 — Who Said It?

**Release:** P1 · **Reusable engine:** `answer`

**Presentation:** Quotation card, speaker portraits and context reveal.

**Play loop:** Read a quotation and identify its speaker. Reveal the surrounding passage and clarify whether narration reports the words or the person speaks directly.

**Example brief:** Identify the speaker addressing Pharaoh in an approved Exodus passage.

**AI:** Draft distractors; an editor validates speaker attribution and narrative context.

**Together:** Live quiz and async challenge.

**Production requirements:** Editorial speaker annotations, named scene and evidence span.

## G03 — Who Am I?

**Release:** P0 · **Reusable engine:** `clues`

**Presentation:** Concealed illustrated portrait with progressively revealed clue cards.

**Play loop:** Use up to five clues to identify a person. Early correct answers earn more practice points; wrong guesses consume a guess, not purchased currency. Resolve name aliases and same-name people.

**Example brief:** Joseph: sold by brothers, interprets dreams, later holds authority in Egypt.

**AI:** Produce passage-backed clues ordered from subtle to obvious; review before publication.

**Together:** Async clue duel and live private rounds; equal clue timing.

**Production requirements:** Character identities, aliases, clue evidence and age-suitable portraits.

## G04 — Name That Book

**Release:** P1 · **Reusable engine:** `answer`

**Presentation:** Book-cover cards and a short passage or event description.

**Play loop:** Identify a book. Begin with distinctive stories; advanced mode uses less distinctive passages. Reject items that occur in several books unless multiple answers are accepted.

**Example brief:** Choose Jonah from an approved description of the fish episode.

**AI:** Propose distinctive descriptions and check overlaps across books.

**Together:** Live or async quiz.

**Production requirements:** Book catalogue and unambiguous question bank.

## G05 — Verse Reference Challenge

**Release:** P2 · **Reusable engine:** `answer`

**Presentation:** Book picker, chapter dial and optional verse-number selector.

**Play loop:** Match text to a reference; easy mode asks book only, intermediate chapter, advanced full reference. Display exact translation and accept parallel references when the item allows them.

**Example brief:** Locate Psalm 23:1 at the selected difficulty.

**AI:** Select memorable verses; identify duplicate wording that makes a question ambiguous.

**Together:** Async duel; advanced exact-reference league by opt-in.

**Production requirements:** Exact verses, reference IDs and parallel-passage review.

## G06 — True, False, or Not Stated?

**Release:** P1 · **Reusable engine:** `answer`

**Presentation:** Three large answer buttons with evidence cards.

**Play loop:** Judge a claim using a defined passage scope. Not Stated means that scope supplies no support; it does not mean the claim is historically impossible. Show the reason after answering.

**Example brief:** A claim about an unnamed detail in Genesis 6–9.

**AI:** Draft claims with evidence labels; editors verify negative claims carefully.

**Together:** Live quiz; cooperative discussion without a timer.

**Production requirements:** Explicit passage scope and reviewed support/contradiction labels.

## G07 — Bible Odd One Out

**Release:** P1 · **Reusable engine:** `grouping`

**Presentation:** Four illustrated or text cards; selected card expands its explanation.

**Play loop:** Choose the outsider under a stated relationship. Open practice can accept another defensible grouping; ranked questions use a uniquely defined rule.

**Example brief:** Three named disciples and one Old Testament king.

**AI:** Generate candidate sets and evaluate alternative interpretations before approval.

**Together:** Async; family discussion round.

**Production requirements:** Entity categories and unique grouping rationale.

## G08 — Before or After?

**Release:** P1 · **Reusable engine:** `ordering`

**Presentation:** Two event cards connected to a simple timeline.

**Play loop:** Place one event before/after the other within a named narrative. Avoid exact historical dates or cross-book chronology unless the question establishes its convention.

**Example brief:** Joseph is sold before his elevation in Egypt.

**AI:** Select well-supported narrative pairs.

**Together:** Live fast rounds or async.

**Production requirements:** Narrative ordering edges and evidence.

## G09 — Missing Name

**Release:** P1 · **Reusable engine:** `answer`

**Presentation:** Passage card with a named-entity gap.

**Play loop:** Fill a missing person or place using chips or text. Surrounding context is shown so repeated names do not become a guessing trap. Reveal spelling variants afterwards.

**Example brief:** Complete a selected Ruth passage with the correct name.

**AI:** Find useful gaps and plausible but verified distractors.

**Together:** Live quiz and async.

**Production requirements:** Entity spans, aliases and source offsets.

## G10 — Daily Bible Five

**Release:** P0 · **Reusable engine:** `playlist`

**Presentation:** Five-step daily trail with a completion summary.

**Play loop:** Play a curated mix of released modes. Use one daily pack version per cohort; completion is possible offline after download. Missed days never require payment to recover.

**Example brief:** Verse completion, character clue, scramble, evidence choice and a second clue.

**AI:** Assist curation and difficulty adaptation; published daily packs remain reproducible.

**Together:** Friend comparison later; private completion challenges.

**Production requirements:** Only modes already released; schedule, cohort rules and versioned daily pack.

## G11 — Verse Scramble

**Release:** P0 · **Reusable engine:** `ordering`

**Presentation:** Draggable word tiles with tap-to-place alternative.

**Play loop:** Arrange a short verse in its original order. Duplicate words receive distinct token IDs; punctuation is handled explicitly. Longer verses use phrase tiles to avoid crowding.

**Example brief:** Arrange a short approved Psalm verse.

**AI:** Choose phrase segmentation and difficulty; source text supplies every token.

**Together:** Async duel; live rounds with server-checked token order.

**Production requirements:** Exact tokenisation, duplicate-word handling and target order.

## G12 — Bible Word Search

**Release:** P1 · **Reusable engine:** `grid`

**Presentation:** Letter grid, word list, highlight paths and theme illustrations.

**Play loop:** Find a fixed word list in a generated deterministic grid. Complete all words or an untimed target. Grid size and diagonal/reverse placement follow difficulty settings.

**Example brief:** Find named people from a reviewed Genesis theme pack.

**AI:** Suggest themed word lists; a deterministic solver confirms all placements.

**Together:** Same-seed async race; family cooperative screen.

**Production requirements:** Suitable word list, grid generator and solution coordinates.

## G13 — Bible Crossword

**Release:** P2 · **Reusable engine:** `grid`

**Presentation:** Zoomable crossword with keyboard, clue list and accessible clue navigation.

**Play loop:** Fill intersecting answers; highlight conflicts without auto-revealing every answer. Mini crosswords start with a small grid; larger themed crosswords are premium packs.

**Example brief:** A Ruth-themed mini crossword using reviewed names and objects.

**AI:** Draft clues; crossword generation and solving are deterministic checks.

**Together:** Cooperative private board; async identical-grid challenge.

**Production requirements:** Verified clues, answer aliases, grid construction and editorial difficulty.

## G14 — Bible Word Guess

**Release:** P1 · **Reusable engine:** `word`

**Presentation:** Letter keyboard and a clear remaining-attempt indicator.

**Play loop:** Guess a word in a fixed number of attempts. Use an approved Bible vocabulary pool and disclose whether names, places or ordinary words are allowed. No gruesome hangman motif.

**Example brief:** Guess JONAH in a five-letter name category.

**AI:** Curate vocabulary and definition hints; not needed during guesses.

**Together:** Daily shared puzzle and async compare.

**Production requirements:** Allowed guess dictionary and ambiguity checks.

## G15 — Name Unscrambler

**Release:** P1 · **Reusable engine:** `word`

**Presentation:** Shuffled letter tiles and category clue.

**Play loop:** Reorder letters to form a person/place name. Accept aliases only when the puzzle letters match; add a context clue for names with multiple anagrams.

**Example brief:** HANOJ → JONAH.

**AI:** Curate names by length and suggest passage-backed hints.

**Together:** Live or async short rounds.

**Production requirements:** Name dictionary, letter counts and alias mapping.

## G16 — Verse Repair

**Release:** P1 · **Reusable engine:** `answer`

**Presentation:** Editable or selectable verse with a visible alteration warning.

**Play loop:** Inspect a clearly labelled altered exercise, select wrong words and replace them. Reveal the untouched original afterwards; altered text is never shown as an authentic quotation.

**Example brief:** Find one substituted word in a short memory verse.

**AI:** Propose non-offensive substitutions; deterministic diff limits changes.

**Together:** Async; live selection rounds.

**Production requirements:** Original verse, explicit alteration map and conspicuous exercise label.

## G17 — Passage Jigsaw

**Release:** P2 · **Reusable engine:** `ordering`

**Presentation:** Sentence/verse cards arranged into a reading panel.

**Play loop:** Restore the order of a short passage. Offer reference numbers as optional hints. Repeated sentences need explicit disambiguation or accepted equivalent orders.

**Example brief:** Reorder a short narrative sequence from Jonah.

**AI:** Select manageable coherent spans; original verse order is authoritative.

**Together:** Cooperative arrangement and async.

**Production requirements:** Passage segmentation and reviewed alternative orders.

## G18 — Bible Connections

**Release:** P1 · **Reusable engine:** `grouping`

**Presentation:** Sixteen word/image cards with four-group board and explanation drawer.

**Play loop:** Group four related sets. Easy mode uses explicit categories; advanced mode allows subtler relationships. Reject packs with unintended alternate partitions for competitive play.

**Example brief:** Four people, four places, four objects and four books under precise category rules.

**AI:** Draft sets and search for ambiguity; human review finalises groups.

**Together:** Async shared daily board; cooperative family mode.

**Production requirements:** Unique partitions, category explanations and overlapping-entity checks.

## G19 — Hidden Bible Names

**Release:** P2 · **Reusable engine:** `word`

**Presentation:** Short sentences with selectable letter spans.

**Play loop:** Find names crossing word boundaries. State whether punctuation/spaces count and use a deterministic checker. Fictional puzzle sentences are labelled, not presented as scripture.

**Example brief:** A custom sentence contains a four-letter Bible name across two words.

**AI:** Create puzzle sentences under a target-name constraint; validate exact spans.

**Together:** Async hunt and pass-and-play.

**Production requirements:** Original fictional sentence, hidden spans and approved names.

## G20 — Theme Trail

**Release:** P2 · **Reusable engine:** `evidence`

**Presentation:** A branching trail of scripture cards and connection labels.

**Play loop:** Connect passages to a defined theme and explain the relationship. Prefer guided interpretation over ranked right/wrong scoring when several themes are defensible.

**Example brief:** Build a hospitality trail from selected passages.

**AI:** Suggest links and give cited feedback on explanations.

**Together:** Cooperative group discussion.

**Production requirements:** Reviewed thematic annotations; no claim of exhaustive doctrine.

## G21 — Bible Detective

**Release:** P1 · **Reusable engine:** `scene`

**Presentation:** Illustrated scene, named hotspots, notebook, evidence board and final deduction.

**Play loop:** Inspect objects, collect clues, read passages and submit a conclusion supported by evidence. Finish the case, then see what was biblical and what was fictional scenery.

**Example brief:** A prison-escape investigation grounded in Acts 12; courtyard props are fictional.

**AI:** Draft case variations and progressive hints; reviewed solution graph controls play.

**Together:** Solo initially; cooperative case with shared discoveries later.

**Production requirements:** Scene art, hotspot graph, cited clues, solution and fiction labels.

## G22 — Escape the Bible Room

**Release:** P2 · **Reusable engine:** `scene`

**Presentation:** A themed 2D room with locks, objects and scripture puzzles.

**Play loop:** Solve linked puzzles to unlock the exit. Inventory items are fictional props; each scripture-related clue cites its passage. Include a no-timer and accessible object-list mode.

**Example brief:** An invented archive room containing reviewed Joseph-story puzzles.

**AI:** Draft connected puzzle ideas; validate solvability and hint progression.

**Together:** Cooperative private room; no wagers or paid extra time.

**Production requirements:** Puzzle dependency graph, art, inventory rules and complete solution walkthrough.

## G23 — Journey Through the Bible

**Release:** P2 · **Reusable engine:** `journey`

**Presentation:** Illustrated book/story map with nodes and collectible journal pages.

**Play loop:** Complete short mixed challenges along a curated route. Branches represent learning choices, not choices that rewrite canonical events. Resume downloads and progress offline.

**Example brief:** A Genesis route unlocking creation, Noah, Abraham and Joseph packs.

**AI:** Recommend the next released node based on learning progress.

**Together:** Family shared goals; individual node scores remain separate.

**Production requirements:** Journey graph, released-mode references, art and evidence.

## G24 — Character Quest

**Release:** P2 · **Reusable engine:** `journey`

**Presentation:** Character-centred chapter map and illustrated story panels.

**Play loop:** Follow a character across episodes, solve challenges and assemble a biography journal. Endings reflect the text; hypothetical side scenes carry a label.

**Example brief:** Follow Ruth across the four chapters of the book.

**AI:** Draft episode summaries, clues and age-adjusted explanations.

**Together:** Cooperative family episode; async chapter challenge.

**Production requirements:** Verified biography, event graph, alias resolution and art.

## G25 — Build the Timeline

**Release:** P1 · **Reusable engine:** `ordering`

**Presentation:** Stacked event cards and ordered slots; optional map inset.

**Play loop:** Arrange events within a declared narrative scope. Historical dates are optional annotated data, not guessed from file order. Show disputed ordering as a learning discussion instead of a scored item.

**Example brief:** Arrange selected Exodus narrative events.

**AI:** Suggest event sets; reviewed order constraints define acceptable answers.

**Together:** Async and live ordering rounds.

**Production requirements:** Event graph with partial orders, evidence and uncertainty labels.

## G26 — Bible Treasure Hunt

**Release:** P2 · **Reusable engine:** `evidence`

**Presentation:** Clue trail, passage finder, progress map and final phrase.

**Play loop:** Solve a clue, locate the supporting passage and use a specified word/name to unlock the next clue. Each link must work in the declared translation.

**Example brief:** Follow five references to assemble a reviewed final phrase.

**AI:** Draft trails; automated solver tests every transition.

**Together:** Private teams with shared progress; optional host hints.

**Production requirements:** Translation-specific chain, exact extraction rules and fallback hints.

## G27 — What Happens Next?

**Release:** P1 · **Reusable engine:** `answer`

**Presentation:** Story panel stopped at a decision point with event-choice cards.

**Play loop:** Read a scene, predict the next narrated event and compare against the passage. Do not let a paid choice alter scripture or award points for moral speculation.

**Example brief:** Predict what follows a selected Joseph-story scene.

**AI:** Draft concise alternatives and context summaries.

**Together:** Live quiz or async.

**Production requirements:** Narrative next-event annotations and scoped passages.

## G28 — Find the Evidence

**Release:** P0 · **Reusable engine:** `evidence`

**Presentation:** Question card and three passage cards; expandable reader.

**Play loop:** Choose the passage supporting a concrete claim. Easy mode highlights relevant spans after answering; advanced mode asks for a short explanation. Build source-checking habits.

**Example brief:** Choose the passage supporting the claim that Joseph was sold by his brothers.

**AI:** Draft claims and feedback; source validators plus reviewer establish the right evidence.

**Together:** Async; later team discussion mode.

**Production requirements:** Claim-evidence pairs, distractor passages and no interpretive ambiguity.

## G29 — Bible Map Explorer

**Release:** P3 · **Reusable engine:** `map`

**Presentation:** Stylised map with location pins and accessible place list.

**Play loop:** Match places to events, trace journeys and reveal contextual notes. Mark approximate/disputed sites; no false GPS precision or dependence on live location permission.

**Example brief:** Trace an approved portion of Paul’s journey from Acts.

**AI:** Generate place/event prompts from curated geographic records.

**Together:** Cooperative route puzzle; async place-identification challenge.

**Production requirements:** Licensed geographic dataset, coordinates, uncertainty and source references beyond Bible text.

## G30 — Artifact Adventure

**Release:** P2 · **Reusable engine:** `scene`

**Presentation:** Illustrated object collection and story matching board.

**Play loop:** Inspect an object and connect it to a passage/story. Distinguish a generic reconstructed object from an actual archaeological artefact. Unlock contextual journal entries.

**Example brief:** Connect a sling to David’s encounter with Goliath in 1 Samuel 17.

**AI:** Draft hints and reviewed descriptions.

**Together:** Async matching; family cooperative collection.

**Production requirements:** Object annotations, licensed/original art and historical caveats.

## G31 — Ask Twenty Questions

**Release:** P2 · **Reusable engine:** `conversation`

**Presentation:** Conversation panel, question counter and category chip.

**Play loop:** Identify an entity through bounded yes/no/unknown questions. Unknown is valid when scripture does not establish a detail. Final guesses use a deterministic entity resolver.

**Example brief:** Choose a person and ask whether their story appears in Genesis.

**AI:** Answer from a bounded approved fact profile; decline unsupported biographical details.

**Together:** Private turn-taking guessing; AI opponent is labelled.

**Production requirements:** Curated entity fact profiles, aliases, question limit and evidence.

## G32 — AI Bible Riddles

**Release:** P2 · **Reusable engine:** `clues`

**Presentation:** Riddle cards with revealable hints and optional narration.

**Play loop:** Solve a published riddle; request layered hints. Generated drafts are reviewed before entering scored playlists. Live custom riddles are practice-only unless validated.

**Example brief:** A reviewed riddle pointing to Jonah.

**AI:** Generate variants and cited hints within a selected passage.

**Together:** Async reviewed-riddle challenge; family aloud mode.

**Production requirements:** Entity target, clue evidence and reviewed answer aliases.

## G33 — Witness Interview

**Release:** P3 · **Reusable engine:** `conversation`

**Presentation:** Illustrated fictional witness, transcript, notebook and evidence links.

**Play loop:** Interview a labelled fictional portrayal to solve a case. The character can discuss text-backed events and identify invented scenery; cannot claim private revelation or unknowable thoughts.

**Example brief:** A fictional witness frame for an Acts 12 investigation.

**AI:** Bounded role-play using approved fact cards and a case solution graph.

**Together:** Cooperative turn-taking case; no public voice rooms.

**Production requirements:** Reviewed role constraints, fact/fiction boundaries and transcript moderation.

## G34 — Explain It Simply

**Release:** P2 · **Reusable engine:** `conversation`

**Presentation:** Passage, text/voice response box and feedback rubric.

**Play loop:** Explain the main points in your own words. Receive learning feedback with supporting verses, not a spiritual-worth score. Let users challenge feedback or choose human-reviewed examples.

**Example brief:** Explain the main narrative events of a selected Jonah passage.

**AI:** Evaluate against a bounded rubric, allow uncertainty and show evidence.

**Together:** Private study group sharing by consent; unranked.

**Production requirements:** Reviewed rubric, example answers and personal-data filtering.

## G35 — Spot the Invented Detail

**Release:** P1 · **Reusable engine:** `evidence`

**Presentation:** Labelled fictional retelling alongside the original passage.

**Play loop:** Find an unsupported addition and select the relevant original evidence. State the passage scope; absence from one passage is not a claim about all history.

**Example brief:** An altered Noah retelling adds an unnamed detail; identify it.

**AI:** Draft one controlled addition; reviewers verify the unsupported-detail label.

**Together:** Async and hosted quiz.

**Production requirements:** Retelling, addition span, original scope and fiction warning.

## G36 — Teach the Confused Scholar

**Release:** P2 · **Reusable engine:** `evidence`

**Presentation:** Friendly AI scholar card, mistaken claim and passage selector.

**Play loop:** Correct a factual error using a passage. The character thanks the player and explains the correction. Avoid mocking a denomination or turning doctrinal disputes into errors.

**Example brief:** Correct a reviewed claim confusing Joseph with another person.

**AI:** Produce feedback and practice variations; ranked claims are preapproved.

**Together:** Cooperative group discussion and async reviewed items.

**Production requirements:** Error type, correct claim, evidence and neutral tone review.

## G37 — Bible Analogy Challenge

**Release:** P3 · **Reusable engine:** `conversation`

**Presentation:** Clearly fictional modern scenario and story cards.

**Play loop:** Choose a biblical parallel and explain similarities and limits. Multiple valid interpretations receive constructive feedback; do not use this as a speed-ranked doctrine test.

**Example brief:** A fictional reconciliation scenario prompts comparison with a reviewed story.

**AI:** Help compare interpretations with evidence and acknowledge differences.

**Together:** Family/group discussion; unranked.

**Production requirements:** Reviewed scenarios, age suitability and open-answer rubric.

## G38 — Adaptive Bible Duel

**Release:** P2 · **Reusable engine:** `answer`

**Presentation:** Player versus labelled AI opponent with visible difficulty setting.

**Play loop:** Complete a matched challenge against a simulated opponent. Difficulty adapts between sessions, not secretly after each answer to force losses. Offline bot mode uses deterministic profiles.

**Example brief:** Ten reviewed questions at a selected level.

**AI:** Recommend difficulty; simulated timing/accuracy is configurable game logic.

**Together:** AI duel; separate human duel uses file 10 rules.

**Production requirements:** Question pools, bot profiles and transparent mode labels.

## G39 — Retell the Story

**Release:** P2 · **Reusable engine:** `conversation`

**Presentation:** Story cards, push-to-talk, editable transcript and event checklist.

**Play loop:** Read/listen, then retell. Compare main events and sequence rather than exact phrasing. Keep recordings private and short-lived; typed alternative always available.

**Example brief:** Retell the major events of Ruth chapter 1.

**AI:** Transcribe when permitted and evaluate against a reviewed event rubric.

**Together:** Private family turns, optional consented sharing; unranked.

**Production requirements:** Event rubric, captions, audio permissions and retention policy.

## G40 — Clue Creator

**Release:** P2 · **Reusable engine:** `authoring`

**Presentation:** Guided clue editor with evidence picker, preview and submission checklist.

**Play loop:** Write clues for a target entity, validate them and share in a private circle or submit for editorial publication. Public content is reviewed before distribution.

**Example brief:** Create three passage-backed clues for Ruth.

**AI:** Suggest improvements, detect unsupported claims and flag answer leakage.

**Together:** Friends solve approved private puzzles; public packs need review.

**Production requirements:** Author permissions, moderation, source spans and revision history.

## G41 — Live Bible Quiz Battle

**Release:** P1 · **Reusable engine:** `live-rounds`

**Presentation:** Room lobby, synchronised question card and optional scoreboard.

**Play loop:** A host starts shared rounds. Players answer before a server deadline; answers reveal only after lock. Offer accuracy-only family settings and opt-in adult competitive scoring.

**Example brief:** Ten questions from a released chapter pack.

**AI:** Help hosts prepare reviewed sets before the session; no AI grading in timed rounds.

**Together:** Private live rooms first; public matchmaking later.

**Production requirements:** Server-authoritative questions, deadline, roster and scoring policy.

## G42 — Team Bible Relay

**Release:** P2 · **Reusable engine:** `live-rounds`

**Presentation:** Team lanes, turn indicator and stage cards.

**Play loop:** One teammate identifies a person, another arranges a verse and another finds evidence. Hand-off and spectator states are explicit; disconnect can pause/skip under room rules.

**Example brief:** Three linked Joseph-themed stages for each team.

**AI:** Draft balanced stage sets in advance.

**Together:** Private live teams; pass-and-play alternative.

**Production requirements:** Team roster, stage dependencies and host substitution policy.

## G43 — Who Knows the Chapter?

**Release:** P1 · **Reusable engine:** `playlist`

**Presentation:** Shared chapter reader, preparation countdown and chapter quiz.

**Play loop:** Read the same chapter, then play a quiz. Host decides open-book or closed-book; the app cannot prove users did not consult another device. Announce rules honestly.

**Example brief:** Read Ruth 1, then answer a reviewed ten-question set.

**AI:** Draft chapter-specific questions for review; explanations stay scoped.

**Together:** Private live class, async chapter assignment or family play.

**Production requirements:** Chapter selection, question bank and assignment privacy.

## G44 — Bible Taboo

**Release:** P2 · **Reusable engine:** `party`

**Presentation:** Large prompt card, forbidden-word chips, timer and team controls.

**Play loop:** Describe a term without forbidden words while teammates guess. A human referee confirms violations; optional speech tools assist but do not secretly record everyone.

**Example brief:** Describe Noah without saying ark, flood or boat.

**AI:** Draft balanced forbidden words; optional consented speech assistance later.

**Together:** Same-room party; remote private voice requires separate implementation.

**Production requirements:** Prompt bank, referee controls and no automatic accuracy claims.

## G45 — Bible Charades

**Release:** P1 · **Reusable engine:** `party`

**Presentation:** Large private prompt, turn timer and correct/skip buttons.

**Play loop:** A player acts out a reviewed person/event while others guess. Pass the phone to the next actor. The app organises turns and prompts; it does not need camera recording.

**Example brief:** Act out an age-suitable reviewed Jonah prompt.

**AI:** Curate prompts by age, group size and difficulty.

**Together:** Same-room teams and pass-and-play.

**Production requirements:** Age-suitable prompts, sensitive-event exclusions and host scoring.

## G46 — Draw and Guess

**Release:** P2 · **Reusable engine:** `drawing`

**Presentation:** Simple drawing canvas, prompt reveal, guessing panel and gallery-free results.

**Play loop:** One player draws an object/event and teammates guess. Private rooms use moderated preset/typed guesses; children have restricted guesses. Drawings are ephemeral unless intentionally saved.

**Example brief:** Draw an ark for an approved object prompt.

**AI:** Suggest prompts; optional assistive interpretation is not the referee.

**Together:** Private live drawing rounds and same-room play.

**Production requirements:** Canvas stroke protocol, moderation, deletion and accessible alternative prompts.

## G47 — Cooperative Escape Quest

**Release:** P3 · **Reusable engine:** `scene`

**Presentation:** Shared room with personal clue cards and team evidence board.

**Play loop:** Distribute different clues so players must communicate through safe preset actions or a moderated private channel. Complete one shared objective; all players contribute without speed pressure.

**Example brief:** An invented archive puzzle distributes references among teammates.

**AI:** Draft role-balanced puzzles; reviewed graph remains authoritative.

**Together:** Private cooperative live rooms; adult host manages child participation.

**Production requirements:** Shared state, role allocation, reconnect snapshots and solvability tests.

## G48 — Church Tournament

**Release:** P2 · **Reusable engine:** `live-rounds`

**Presentation:** Host dashboard, fixtures, team roster and configurable podium.

**Play loop:** Run multiple rounds/brackets using released engines. Assign judges and handle question appeals. Prizes start as certificates/cosmetics; no purchased entry for cash rewards.

**Example brief:** A youth-group season with weekly reviewed chapter rounds.

**AI:** Assist pack preparation and fixture summaries; judges resolve disputes.

**Together:** Private group tournament; public events need moderation staffing.

**Production requirements:** Organisation permissions, bracket rules, capacity and audit trail.

## G49 — Challenge a Friend

**Release:** P1 · **Reusable engine:** `playlist`

**Presentation:** Challenge card, invite link/code, status and private comparison.

**Play loop:** Choose a released pack; both players receive the same revision and rules. Submit within a disclosed window. Expiry and rematch are clear; initial entries use curated choices.

**Example brief:** Challenge a friend to a five-round Who Am I? pack.

**AI:** Suggest suitable packs; never secretly favour the challenger.

**Together:** Async private duel; not simultaneous.

**Production requirements:** Invite tokens, expiry, server score verification and player privacy.

## G50 — Family Mixed-Level Mode

**Release:** P1 · **Reusable engine:** `playlist`

**Presentation:** Family roster, turn cards and cooperative progress meter.

**Play loop:** Each player receives age/difficulty-appropriate tasks. Family success uses normalised goals or shared completion, not raw comparison of adult/child scores. Parent controls the roster.

**Example brief:** Adults arrange a verse while younger players identify an object.

**AI:** Recommend reviewed tasks by skill and age without inferring sensitive beliefs.

**Together:** Same-device turns first; private multi-device family play later.

**Production requirements:** Parent profiles, per-player difficulty and cooperative scoring rules.

## What makes the collection work

The catalogue is organised around mechanics, not fifty isolated codebases. A playlist composes released modes. Scene games reuse inventory, hotspots and evidence; word games reuse tokenisation; live games reuse rooms and scoring. Only introduce a mode when its unique interaction is polished and its editorial assets can be sustained.

For visual-rich modes, art quality and puzzle design matter more than the number of AI-generated questions. For open discussion modes, learning feedback matters more than leaderboards. Avoid ranking arbitrary interpretations, voice quality or faithfulness.

## Additional ideas for later validation

These are experiments outside the committed fifty: verse memory flashcards with spaced recall, image-to-story matching, a guided genealogy explorer, narrated branching learning paths, a book-order challenge and team passage annotation. They should reuse existing engines if testing demonstrates demand, rather than silently expanding the launch scope.


---

**Source document: 03-ui-screen-flows.md**

# UI screens and complete journeys

## Screen inventory

The route paths are proposed internal navigation paths. Sensitive destinations are capability-gated, not merely hidden in the UI.

| ID | Screen / route | Main content and actions | Required states |
|---|---|---|---|
| U01 | Welcome `/welcome` | Promise, sample challenge, Play now, parent/account entry | Fresh install, returning guest |
| U02 | Profile choice `/profiles` | Adult self profile, parent-managed family profile | Parent authentication, existing profile |
| U03 | Setup `/setup` | Age band, language, experience, interests; skip where possible | Local-only guest, online account |
| U04 | Home `/home` | Daily Five, resume, suggested modes, private invites | Loading, offline, first use, completed daily |
| U05 | Play library `/play` | Search, category chips, favourites, released games | No results, unavailable pack, downloaded |
| U06 | Game detail `/play/:game` | Preview, how-to, pack selection, difficulty, start | Free starter, premium pack, download required |
| U07 | Session setup `/sessions/new` | Translation, timer, hint policy, difficulty | Safe child defaults, live rules fixed |
| U08 | Gameplay `/sessions/:id` | Game-specific board, progress, pause/hint | Correct, incorrect, timeout, interrupted |
| U09 | Evidence sheet | Exact passage, highlighted span, explanation, save/report | Multiple sources, long passage, revised item |
| U10 | Results `/sessions/:id/results` | Accuracy, learned passages, review, next game | Practice/live distinctions, provisional result |
| U11 | Journey `/journey` | Book/story map, case nodes, resume/download | Locked pack, completed, offline route |
| U12 | Case detail `/cases/:id` | Synopsis, age note, duration, download/start | Incomplete download, revised case |
| U13 | Investigation `/cases/:id/play` | Scene, hotspot list, notebook, evidence, deduction | Inventory, clue found, hint, solved |
| U14 | Bible reader `/bible/:book/:chapter` | Read/search, evidence-linked passage, save verse | Offline, translation unavailable |
| U15 | Together `/together` | Family circle, private challenges, join/host room | No circle, restricted child, expired invite |
| U16 | Create challenge `/challenges/new` | Released mode/pack, rules, expiry, invite | Recipient permission, invite limit |
| U17 | Challenge detail `/challenges/:id` | Start, status, private results/rematch | Pending, submitted, expired, withdrawn |
| U18 | Join room `/rooms/join` | PIN entry, nickname/profile, room rules | Invalid/full/closed/blocked room |
| U19 | Lobby `/rooms/:id/lobby` | Roster, ready state, accessibility rules | Reconnect, host absent, capacity reached |
| U20 | Live round `/rooms/:id/play` | Prompt, server timer, answer controls | Waiting/locked/reveal/disconnected |
| U21 | Host controls `/host/:room` | Admit/remove, start/pause, rules, pack | Host transfer, appeals, end session |
| U22 | Family dashboard `/family` | Profiles, goals, private play, controls | Parent gate, consent, child switching |
| U23 | Me `/me` | Mastery, saved verses, achievements, settings | Guest save prompt, no activity |
| U24 | Downloads `/downloads` | Size, revision, progress, delete/update | Paused, low space, corrupt pack |
| U25 | Settings `/settings` | Audio, motion, text, privacy, notifications | Permission denied, OS settings link |
| U26 | Premium `/premium` | Benefits, local prices, duration, terms, restore | Loading prices, unavailable store, owned plan |
| U27 | Billing `/billing` | Plan status, renewal, manage/restore | Pending, grace, expired, refund |
| U28 | Safety/report sheet | Reason, item/room reference, submit/block | Offline queued report, receipt ID |
| U29 | Creator Studio `/creator` | Drafts, evidence, preview, review queue | Adult/contract access, rejected/revision |
| U30 | Creator statement `/creator/earnings` | Pending/available USD, statements, deductions | Not launched, country unavailable, hold |
| U31 | Diamond purchase `/gifts/diamonds` | Local-priced packs, balance, terms | Adult approved market only; pending purchase |
| U32 | Gift sheet | Eligible creator, gift, exact diamond cost, confirm | Insufficient balance, daily cap, failure |
| U33 | Payout `/creator/payouts` | Verified method, available USD, net estimate | KYC needed, threshold, queued, paid/failed |
| U34 | Account/privacy `/account` | Sessions, export, delete, support | Reauthentication, deletion grace, legal retention |
| U35 | Notifications `/notifications` | Private invites, new pack, moderation updates | Opt-in preferences, empty state |
| U36 | Group admin `/groups/:id` | Roles, members, content, billing, assignments | Invite expiry, membership scope |

U29–U33 are later destinations. They are absent from launch navigation until operationally ready. All fifty games map to U06–U10 or U12–U13 with engine-specific boards, not fifty separate navigation shells.

## Journey A — new adult guest to first successful game

1. Welcome offers one-tap Play now; no payment or account wall.
2. Choose an adult local profile and optionally interests/experience. Do not collect unnecessary birth dates.
3. Start a downloaded sample Who Am I? session; one contextual instruction explains clue reveal.
4. Submit a guess; incorrect answer offers another clue without shaming language.
5. On completion open Evidence. The source verse is distinct from the explanation.
6. Results show a learned fact and two next actions: another short game or Home.
7. Offer account creation only to save cross-device progress or join private play. Guest can decline.

If the network fails, the sample still works. Guests retain local progress until deleting app data; explain that limitation before promising cloud recovery.

## Journey B — parent and child

Adult creates/authenticates parent account → receives appropriate notice/consent flow → creates child nickname and age band → selects curated content and private sharing → child plays locally → parent sees coarse learning summaries. Each child session uses the child profile; parent purchases never change child ranked difficulty. Exit child mode requires parent authentication. Children cannot see Diamond purchases, earnings or adult public discovery.

Switching profiles preserves active sessions separately. Export/deletion covers each child profile. Organisation membership does not silently grant a teacher access to family data.

## Journey C — game selection and play

Play → category/search → game detail → pack → settings → download if needed → start. A one-screen how-to shows a real interaction. Difficulty, translation and timer are displayed before Start. A disabled mode says why, without showing an unusable Start button.

Pause works in solo modes and stores the current pack revision. In live rounds it opens an unobtrusive settings sheet without pausing the room clock. Leave confirmation explains whether the session can resume. Untimed practice should not show threatening countdowns.

Correct/incorrect states wait for a user action before moving on in learning mode. Evidence can be read at any pace. Competitive rounds reveal evidence only after the room locks answers.

## Journey D — investigation

Journey → case detail → download art/audio → scene → inspect hotspot → notebook clue → passage → evidence board → conclusion. Fictional scenery has an unobtrusive label. The final explanation separates source-backed event facts from invented puzzle devices. Accessible object-list mode provides equivalent clues without requiring spatial tapping.

A stuck player gets progressive hints: inspect a relevant object; narrow the passage; explain the inference. Paid hints never affect competitive cases; launch cases are solo. Resume restores inventory and graph position from the same case revision.

## Journey E — asynchronous friend challenge

Together → choose released pack → set shared rules → create expiring invite → share through OS share sheet → recipient confirms profile/room privacy → both play → server verifies results → private comparison → rematch. A child shares only through a parent-approved circle.

Invites expose no email/phone number and have scoped tokens. One challenge revision is immutable. If a question is withdrawn, both scores are adjusted consistently or the challenge is cancelled with an explanation. Expired invites offer a fresh challenge rather than a broken screen.

## Journey F — hosted live quiz

Host selects approved pack/capacity/rules → creates lobby → shares PIN → players join and accept rules → host admits/starts → server opens rounds → players submit → server locks → answer/evidence reveal → next round → summary/appeals → host closes room.

Player nicknames are filtered; host can remove a disruptive participant. Child-family rooms use preset reactions and private standings. The host display may be a web dashboard on a projector, while players use the same mobile app. A web player client is a later accessibility/distribution option, not an MVP dependency.

## Journey G — premium purchase and cancellation

A user discovers a premium pack after trying free content → benefit sheet → local store offerings → explicit plan selection → store confirmation → verified entitlement → continue game. Include Restore, terms and privacy. Show the actual annual total, not only an attractive monthly equivalent.

Cancelled auto-renewal retains access until expiry. Pending purchase shows waiting state without retry charges. Refund/revocation updates online access; offline licence policy is disclosed and bounded. Billing screen gives the relevant store management action. Marketing consent is not required to cancel.

## Journey H — creator authoring and earnings

Eligible adult opens Studio → accepts creator contract → draft target/game → add evidence → AI-assisted checks → preview → submit → editorial review → revise/approve → publish version → view attribution and statements. Only released native mechanics are allowed.

Earnings separates estimated pending, held, available and paid USD. A payout displays gross amount, fee/FX estimate, destination and net amount before confirmation. Failed payouts remain traceable and cannot be duplicated by repeated taps.

## Journey I — conditional gifting

Adult eligible user opens a creator's approved pack/profile → Support creator → sees gift and diamond cost → if needed purchases a store-priced pack → backend verifies credit → confirm gift → server debits once → creator pending earnings entry → receipt. No gift can buy an answer, improve score, create access to a child, or activate a private unmoderated conversation.

A child profile never enters this journey. A creator cannot gift themselves. If settlement is unavailable in a country, the gift action is disabled before purchase, not after the user has loaded currency.

## Error and recovery principles

| Condition | User experience | Recovery |
|---|---|---|
| No network | Downloaded games stay visible; live/AI states explain connectivity | Resume when connected; typed/offline alternative |
| Pack missing/corrupt | “This pack needs to download again” | Checksum repair; never half-render questions |
| AI timeout | “Feedback is taking longer” | Reviewed fallback or later feedback; no lost answer |
| Room reconnect | “Reconnecting—your submitted answer is saved” | Snapshot + event replay; rules determine missed round |
| Purchase pending | “Waiting for the store to confirm” | Refresh receipt; do not duplicate purchase |
| Content correction | Explain adjusted question/result | Versioned replacement and symmetric score adjustment |
| Low storage | Show exact download size and selected deletions | Keep starter pack; resume download |
| Account conflict | Explain which profile owns subscription/progress | Explicit merge/support, never silent overwrite |
| Report sent offline | Local receipt says queued, not delivered | Submit after reconnect; local cancel option |

## Screen acceptance

Every screen supports empty/loading/error/offline/restricted states as applicable. Back navigation preserves work. Screen-reader traversal follows visible order. Purchases cannot be triggered from an accidental game tap. Long names, large text and small screens do not overlap controls. UI concepts show the visual direction; these acceptance conditions define completion.


---

**Source document: 04-design-system-accessibility.md**

# Design system, interaction and accessibility

## Visual direction

Warm, illustrated exploration with crisp readable scripture. Use a cream background, dark plum typography, teal primary actions and restrained amber highlights. Design for both adults and families; avoid making the whole app look like a preschool worksheet or a solemn document reader.

| Token | Value | Usage |
|---|---|---|
| background | #F7F4ED | App canvas |
| surface | #FFFFFF | Cards and sheets |
| ink | #29263D | Main text |
| muted | #625F73 | Secondary text |
| primary | #146B60 | Main actions |
| primary-soft | #E4F1EC | Selected options and supportive panels |
| accent | #E0A747 | Decorative highlights, never small body text on white |
| success | #176746 | Correct state, with icon/text |
| error | #B23A48 | Incorrect/error state, with icon/text |
| border | #DDD8E5 | Subtle card boundaries |

These are proposed tokens, not a contrast-certified final palette. Check every foreground/background pairing before implementation. Dark mode needs its own tested palette, not automatic inversion.

## Typography and layout

System sans for navigation; optional licensed serif for verse reading. Base body 16 logical pixels, scripture 18–22, headings 24–32, supporting labels at least 14. Respect device text scaling to 200% in major flows. Line height approximately 1.4–1.6 for passages; avoid justified text.

Spacing scale: 4, 8, 12, 16, 24, 32, 48. Mobile margins 20. Cards radius 18; button radius 14. Primary touch targets at least 48×48 logical pixels. Support 360-width phones and tablet split layouts; keep meaningful content reachable with one hand. Gameplay switches to landscape only when a board benefits, never without preserving state.

## Components

AppHeader; ProfileChip; OfflineBadge; GameCard; PackCard; ScriptureCard; ChoiceTile; WordTile; ClueCard; Timer; RoundProgress; EvidenceSheet; HintSheet; ResultSummary; MasteryBar; RoomPIN; PlayerTile; DownloadRow; PurchaseOption; ReportSheet; ParentGate; CreatorStatement.

Each interactive component specifies default, pressed, disabled, focused, loading and error states. Choice tiles distinguish selected from correct; premature green checks must not leak answers. Result cards show what happened and next action, never only a colour.

## Motion and sound

Use brief feedback and gentle transitions; respect reduced-motion settings. Correct-answer sounds and vibrations are optional. Never autoplay voice at an unexpectedly high volume. Longer celebrations occur after a session, not after every tap. Avoid flashing lights, slot-machine effects and escalating gift animations that obscure play.

## Game accessibility

- Drag/drop always has tap-select/tap-destination alternatives and screen-reader actions.
- Word-search has a selectable word list and an accessible alternative challenge for users unable to navigate a grid.
- Timed modes offer untimed practice. Competitive rooms announce timing rules before entry and can host untimed accessibility sessions.
- Spoken content has captions; voice answers can be typed. Speech recognition displays the transcript for correction in practice mode.
- Scene hotspots have named focusable objects and a scene description. Art never contains the sole answer cue without an equivalent text alternative.
- Matching and grouping use shape/text cues as well as colour.
- Hints and evidence remain accessible with large fonts; scrolling never makes Submit unreachable.
- RTL languages require explicit layout testing when introduced. Exact memorisation stays translation-specific.

## Parent and child visual differences

Same core app shell. Child profile removes purchase, gifting, open social discovery and creator earnings destinations; displays simple tasks, curated content and private family play. Parent gate uses an adult authentication method; a trivial arithmetic puzzle is not sufficient consent or account security.

## Practical art rules

Portraits are illustrative, not claims about a person's actual appearance. Use consistent culturally thoughtful depictions, avoid caricatures and review geography/clothing context. Map positions are approximate and labelled when scholarly evidence is uncertain. Visual storyboards distinguish biblical event facts from fictional investigative scenery.

## Deliverables included

The screen board is a concept sheet showing eleven representative screens. The HTML explorer adds clickable destinations and simulated gameplay/navigation; it is a design aid, not a connected Flutter build. File 03 specifies the additional screens and all operational states. All controls must receive actual implementation and usability testing.

## Usability sessions

Test first with 5–8 people across adults, parents, youth leaders and lower-end Android devices. Ask them to start a game, inspect evidence, download a pack, join a room and find cancellation/privacy controls. Measure completion and confusion; do not ask only whether they like the colours. Run separate child/parent sessions using appropriate consent.


---

**Source document: 05-mobile-architecture.md**

# Mobile architecture — Flutter

## Choice and boundaries

Use Flutter/Dart for Android and iOS. Use ordinary Flutter widgets for cards, quizzes, ordering, grouping and simple illustrated hotspots. Add Flame only for continuous-motion 2D scenes that justify a game loop. The same app shell hosts both types. Flutter's casual games resources and Flame's embedded GameWidget support this approach [S01, S02].

Use Riverpod for dependency/state management, go_router for navigation, Drift/SQLite for local persistence, Dio for HTTP and secure platform storage for refresh credentials. Select pinned compatible versions at implementation; this plan does not assume a specific current package release. Platform purchase handling can use RevenueCat's Flutter SDK [S06] while financial authority stays on the backend.

## Proposed repository tree

```text
apps/mobile/
  lib/
    app/                 # bootstrap, router, theme, capability gates
    core/
      network/           # API client, websocket transport, errors
      storage/           # SQLite, secure credentials, pack files
      sync/              # outbox, merge policies, retry
      accessibility/     # focus helpers, alternate puzzle controls
      telemetry/         # minimised event adapter
    design_system/       # shared tokens/components
    features/
      onboarding/
      profiles/
      home/
      game_library/
      scripture/         # reader, search, evidence sheet
      gameplay/
        domain/          # session, rules, answer, score types
        application/     # start/pause/resume/submit/evidence
        data/            # pack/session repositories
        presentation/    # common shell + engine registry
        engines/
          answer/
          clues/
          ordering/
          grouping/
          evidence/
          playlist/
          grid/
          word/
          scene/
          journey/
          conversation/
          party/
          drawing/
          map/
          authoring/
          live_rounds/
      progress/
      downloads/
      together/
      rooms/
      family/
      billing/
      safety/
      creator/           # later; role-gated
      gifting/           # later; market-gated
    generated/           # API/schema generated types
  assets/                # starter packs, licensed fonts, base illustrations
  test/                  # state/reducer/content checks
  integration_test/      # important device journeys
  android/
  ios/
packages/
  content_schema/        # JSON Schema + fixtures used across app/backend
  game_rules/            # language-neutral rule specification and vectors
apps/admin/              # web content/operations console, separate access
services/api/
services/worker/
infra/
docs/
```

Inside each substantial feature use domain/application/data/presentation. Small features may combine files until complexity justifies the hierarchy. Business rules cannot import widget code. Feature repositories expose explicit data contracts; avoid one huge global mutable GameState.

## Runtime interfaces

GameDefinition describes supported mechanics, age settings, player count, offline capability and renderer version. GamePack carries validated data. SessionController coordinates progress and evidence. EngineAdapter converts game-specific events into typed answers and local practice feedback. A live room uses server responses as authority.

A proposed Dart contract:

```dart
abstract interface class GameEngineAdapter {
  String get mechanic;
  GameState initialState(GamePack pack, SessionRules rules);
  GameState reduce(GameState state, GameAction action);
  AnswerPayload? buildSubmission(GameState state);
}
```

The catalogue uses names such as `live-rounds`; map these stable keys explicitly to Dart class names. A playlist references other released engines, never recursively loads arbitrary game code. Shared rules have versioned golden vectors so client practice feedback and backend scoring agree.

## State lifetimes

Application state: selected profile, capabilities, network status and navigation. Feature state: game filters, room roster, downloads. Session state: pack revision, current round, entered answer, timer snapshot, clues/inventory. Persist solo session checkpoints on meaningful actions and app lifecycle transitions, not every animation frame.

A room's countdown derives from server deadline plus measured clock offset. UI frames never determine competitive elapsed time. App backgrounding cannot create extra time; missed rounds follow room rules. On restart, reconcile active server session before allowing another submission.

## Offline-first storage

SQLite tables store canonical verses, downloaded pack manifests, session checkpoints, practice answers, progress summaries and an outbox. Large art/audio live in versioned files with hash-verified manifests. Starter content is bundled; premium offline packs have a signed bounded entitlement grant.

Practice answer event includes UUID, profile/device ID, local sequence, pack revision and occurred-at time. Sync uses event IDs for idempotency; client clocks do not control payouts/ranked scores. Preserve attempts as events, derive mastery from the merged event set and prevent duplicated XP. Favourites use explicit timestamped add/remove operations; settings resolve per-field with server revision or deliberate last-write policy.

Offline practice is not a secure ranked environment: answer keys can be inspected. Label local achievements accordingly. Live competitive packs withhold answer keys until reveal. Async duels receive questions online and server-verify answers; repeated exposure still permits lookup, so these are friendly challenges rather than anti-cheat-certified exams.

## Download and update protocol

Fetch manifest → verify signature/revision/minimum renderer version → download to temp path → verify size/hash → import content transactionally → switch active revision → clean obsolete bytes later. Interrupted downloads resume when supported. Keep an in-progress case on its original revision unless withdrawn for safety/accuracy; migrate only via an explicit graph migration.

Download screen shows Wi-Fi preference, storage size and delete controls. Media packs may contain lower-resolution variants for low-end devices. No runtime code execution, arbitrary URLs, dynamic Dart snippets or unreviewed creator scripts.

## Identity and purchases

Guest UUID can migrate to an adult account with explicit merge rules. Parent/child profiles do not share server authorization scopes merely because they use one phone. RevenueCat app user IDs map to stable account identities; handle login/logout and restore carefully to avoid assigning one purchaser's entitlement to the next family on a shared device.

Credentials and entitlement snapshots are separate. UI unlocks cannot authorise payouts. Purchases show local store prices. Provider secrets never enter the app. Optional notifications use the minimal profile linkage needed and never embed child answers or earnings details on lock screens.

## Performance targets to test

Design targets, not established measurements: starter session ready in under 2 seconds on representative mid-range devices; responsive 60fps simple boards; graceful lower frame rates in heavier scenes; compact starter install with optional media downloads. Measure cold start, memory, frame drops and download size on actual devices before setting marketing claims.

## Build approach

Start with answer/clues/ordering/evidence/playlist engines and a shared evidence reader. Add grouping and private challenges at P1. Build reusable UI and scene graph tools before producing many detective cases. Generate API clients from OpenAPI, with compatibility tests for existing published packs. Store schema versions in both manifests and submissions.


---

**Source document: 06-backend-architecture.md**

# Backend architecture and repository structure

## Start as a modular monolith

Use FastAPI, Pydantic, SQLAlchemy, Alembic and PostgreSQL. Deploy an API process and a separate background worker from the same versioned source. Add Redis for room presence/pub-sub, rate limiting and a task queue when those features ship. PostgreSQL remains the durable source of truth; Redis is not the financial ledger.

FastAPI supports asynchronous WebSocket endpoints [S05]. Async handlers should await I/O and avoid blocking OCR, audio conversion or heavy generation on the API loop. Background jobs handle those workloads; publish durable completion states rather than relying on a disconnected HTTP request.

## Proposed tree

```text
services/api/
  app/
    main.py
    core/
      config.py          # typed env configuration; secret references
      auth.py            # verified identity, profile/capability context
      database.py
      security.py
      observability.py
      errors.py
    modules/
      identity/          # adult accounts, devices, profile membership
      families/          # parent/child controls and consent
      scripture/         # immutable translations/verses and search
      catalogue/         # game definitions, published packs, manifests
      sessions/          # practice sessions, verification, scoring
      progress/          # mastery, achievements, sync events
      challenges/        # private asynchronous play
      rooms/             # live rounds, presence, snapshots
      groups/            # organisation membership and host rights
      billing/           # purchase verification and entitlement lifecycle
      ai/                # gateway, prompts, agents, rubrics, budgets
      editorial/         # draft/review/publish/withdraw
      moderation/        # reports, blocks and cases
      creators/          # contracts, attribution, statements; later
      economy/           # immutable ledger and gifts; later
      payouts/           # provider adapter and reconciliation; later
      analytics/         # minimised product events, aggregate jobs
      support/           # support cases, restricted diagnostics
    integrations/
      auth_provider/
      subscriptions/
      object_storage/
      speech/
      ai_providers/
      payouts/
    shared/
      events.py
      ids.py
      pagination.py
      money.py           # integer minor units, asset identity, rounding
    tests/
services/worker/
  worker.py
  jobs/
    content_generation.py
    validation.py
    publication.py
    media_processing.py
    billing_reconciliation.py
    progress_rollups.py
    creator_statements.py
    payout_reconciliation.py
infra/
  containers/
  migrations/
  environments/
  runbooks/
```

Each module has router, schemas, service, repository, models and policy files as needed. Routers orchestrate authentication/validation; services enforce domain rules; repositories implement persistence. Keep cross-module access behind services or typed events. Do not create a microservice per game.

## Request context and permissions

Every request resolves account, acting profile, family/group membership, region eligibility, capabilities and correlation ID. Account roles do not automatically expose all child profiles or groups. Authorisation checks resource ownership on every access. A moderator can inspect a report's scoped content without gaining billing/child export rights.

Adult capabilities include account management and permitted purchases; child capabilities are restricted server-side. Group hosts can manage their rooms and assignments, not users' private journals. Creator approval and payout eligibility are separate capabilities. Money operations require recent authentication and stronger checks.

## Key boundaries

Scripture is immutable versioned content. Editorial writes drafts but cannot mutate published verse text. Session scoring reads approved content/rules. AI cannot publish, change balances or approve payouts. Billing consumes verified provider events; creator earnings consume settled financial allocations. Analytics never rewrites progress or earnings.

Use a transaction outbox: commit a domain state change and its event in one database transaction; a worker publishes the event. Consumers deduplicate by event ID. External network calls do not occur while holding long financial database locks.

## Deployment topology

```mermaid
flowchart TD
  App["Flutter app"] --> API["FastAPI API"]
  Admin["Restricted admin console"] --> API
  API --> DB["PostgreSQL"]
  API --> Cache["Redis and room events"]
  API --> Media["Object storage and CDN"]
  Worker["Background workers"] --> DB
  Worker --> Media
  Worker --> AI["AI and speech providers"]
  Providers["Billing and payout providers"] --> Hooks["Verified webhook ingestion"]
  Hooks --> DB
```

Start in one hosting region close enough to the first real audience; benchmark rather than assuming a specific continent is best. Run staging separately. Place public media behind a CDN and private payout/KYC material behind scoped access. Retain immutable art manifests and content revisions.

## Scaling triggers

Measure API latency, connection count, worker queue age, DB load and room fan-out. Scale worker concurrency separately from API replicas. Stateless API replicas share PostgreSQL and a room coordination layer. Redis pub/sub alone is not replayable; durable room state/snapshots and event sequence records recover dropped messages. At higher scale, partition rooms by owner node/region and use durable streams for events where necessary.

Do not promise 200-player rooms before load testing. Start with a tested cap such as 20 for family/group pilots; raise to 50 or 100 only after observed results and capacity budgets. A commercial plan's stated cap must match what operations can support.

## Idempotency and failures

Mutating purchase, gift, answer and payout endpoints accept an idempotency key scoped to actor/action. Store a request hash and outcome; same key with changed payload is a conflict. Payment provider transaction IDs and payout transfer IDs also have unique constraints. Out-of-order webhooks reconcile using provider state/version, not arrival order.

A repeated user tap returns the original result. If external payout outcome is unknown, mark it uncertain/reconcile; never automatically release the hold and create a new transfer. Dead-letter failed jobs and expose scoped retry controls with audit trails.

## API conventions

Version under `/v1`; opaque stable IDs; UTC ISO timestamps; cursor pagination; structured errors `{code,message,request_id,retryable}`. Long AI/media jobs return 202 plus job ID, and optional streaming endpoints provide partial UI feedback. Rate limits differ by anonymous/account/profile/room/costly action. Never return hidden answer keys to a live player before reveal.

## Configuration

Environment configuration owns DB, Redis, storage and provider credentials. Product configuration owns game availability, pack schedules, AI quotas, payout-country allowlists and pricing-copy variants. Treat important changes as versioned audited records. Store secret values in a secret manager; admin screens configure model/provider references, not expose saved keys.


---

**Source document: 07-data-model-api-contracts.md**

# Data model, API contracts and state machines

## Storage conventions

Use opaque UUIDs for business records and stable canonical IDs for scripture references. Store monetary values as integer minor units with currency; diamond quantities are integer units of a different asset. Never add USD and Diamonds or use floats for ledger amounts. Use UTC for system events and IANA timezones for daily scheduling. Published content revisions are immutable.

## Core tables

| Area | Tables / important columns | Ownership and invariants |
|---|---|---|
| Identity | accounts, auth_identities, devices, sessions | External verified subject unique; credentials never stored as plaintext |
| Profiles | profiles(account/family, type, age_band), families, family_members | Child belongs to managed family; explicit acting profile |
| Consent | consents(scope, policy_version, parent, timestamp, revocation) | Versioned evidence; permissions recomputed on revocation |
| Groups | groups, group_members(role/status), group_invites | Scoped host/member permissions |
| Scripture | translations, books(canonical_order), chapters, verses(text/hash) | Unique translation/book/chapter/verse; original text immutable |
| Annotations | entities, aliases, events, event_edges, evidence_spans | Reviewer/provenance retained; spans bound to text revision |
| Catalogue | game_definitions, packs, pack_revisions, media_assets | Revision includes schema/renderer/rule versions |
| Questions | items, item_revisions, options, item_evidence | Evidence for every scored item; solution visibility controlled |
| Sessions | game_sessions, session_rounds, answer_events, score_events | Submission UUID and round/actor unique rules |
| Progress | practice_events, skill_rollups, achievements, saved_verses | Deduplicate events; rebuild derived rollups |
| Downloads | pack_licences, device_pack_status | Signed bounded grants; licence is not billing truth |
| Challenges | challenges, challenge_players, invites | Same pack/rules; one final attempt per player unless declared |
| Rooms | rooms, room_members, room_rounds, room_events, room_snapshots | Server sequence and deadlines; tested capacity |
| Billing | purchases, subscriptions, entitlement_grants, webhook_events | Unique provider/event/transaction; scopes account/group |
| AI | ai_jobs, rubric_versions, prompt_versions, usage_records | Grounding refs, model/config version, token/cost budget |
| Editorial | submissions, reviews, publication_events, withdrawals | Author and reviewer distinct for public scored content |
| Safety | reports, blocks, moderation_cases, enforcement_events | Least-privilege case access |
| Creators | creator_contracts, pack_attributions, statements, allocations | Versioned revenue terms; public status separate from KYC |
| Economy | ledger_accounts, ledger_transactions, ledger_entries, diamond_lots, gifts | Entries balance by asset; atomic spend; unique source IDs |
| Payouts | payout_profiles, payout_requests, provider_transfers, reconciliations | Eligible available earnings only; identity tokenised |
| Platform | outbox, audit_events, idempotency_records, feature_configs | Append-only events, deduplication and rollout traceability |

Initial migrations implement only P0 tables and reserve naming/contracts for later modules. Do not ship a complicated unused payout stack in the first release.

## Representative published item

```json
{
  "item_id": "item_genesis_joseph_001",
  "revision": 1,
  "game_id": "G28",
  "mechanic": "evidence",
  "translation_id": "kjv-pce-source-v1",
  "prompt": "Which passage supports the claim that Joseph was sold by his brothers?",
  "difficulty": "starter",
  "age_band": "family-reviewed",
  "evidence_refs": ["GEN.37.28"],
  "review_status": "approved",
  "rule_version": "evidence-choice-v1"
}
```

This is a structural example, not a finished question pack. The player DTO adds the choices needed to play and omits the solution fields until reveal. Server/editor DTOs contain correct option IDs and detailed evidence. Separate schemas prevent accidental solution leakage.

## Session request and answer

```json
{
  "profile_id": "profile_example",
  "game_id": "G03",
  "pack_revision_id": "pack_example_r1",
  "mode": "practice",
  "rules": {"difficulty": "starter", "timer": false},
  "client_request_id": "uuid-example"
}
```

```json
{
  "round_id": "round_example",
  "answer": {"entity_id": "person_joseph_son_of_jacob"},
  "client_event_id": "uuid-answer-example",
  "content_revision": 1
}
```

IDs shown as `example` placeholders are explanatory. Production uses generated UUIDs except stable content IDs. The server calculates scoring; a supplied client score is ignored. A rejected round produces a typed reason without revealing the answer early.

## Proposed API surface

| Method/path | Purpose | Permission |
|---|---|---|
| GET `/v1/catalogue/games` | Released game capabilities | Guest/profile |
| GET `/v1/packs` and `/packs/{id}/manifest` | Search and compatible revisions | Profile/entitlement |
| GET `/v1/scripture/books` and `/verses` | Reader and evidence | Guest/profile |
| POST `/v1/sessions` | Start approved session | Acting profile |
| POST `/v1/sessions/{id}/answers` | Submit typed answer | Session member |
| GET `/v1/sessions/{id}/results` | Verified or practice summary | Session owner/member |
| POST `/v1/sync/events` | Idempotent offline practice merge | Acting profile |
| GET `/v1/profiles/{id}/progress` | Profile learning summaries | Owner/authorised parent |
| POST `/v1/challenges` and `/challenges/{id}/join` | Private async invitation | Eligible circle member |
| POST `/v1/rooms` and `/rooms/join` | Create/join private lobby | Eligible host/member |
| WS `/v1/rooms/{id}/events` | Authenticated room actions/snapshots | Room membership |
| POST `/v1/ai/jobs` and GET `/ai/jobs/{id}` | Bounded feedback/generation task | Profile capability/quota |
| POST `/v1/billing/verify` | Verify provider purchase token | Adult purchaser |
| GET `/v1/billing/entitlements` | Active scoped access | Account/profile |
| POST `/v1/webhooks/{provider}` | Signed provider ingestion | Provider authentication |
| POST `/v1/reports` and `/blocks` | Report content/user | Profile |
| POST `/v1/creator/submissions` | Submit versioned draft | Approved author capability |
| GET `/v1/creator/statements` | Pending/available earnings | Creator only |
| POST `/v1/gifts` | Conditional diamond spend | Eligible adult donor |
| POST `/v1/payouts` | Request eligible earnings transfer | Verified adult creator |
| POST `/v1/account/export` and `/delete` | Privacy actions | Recent authentication |

Admin editorial, moderation and finance endpoints use separate audiences/roles. Do not trust a frontend `/admin` route to enforce access.

## State machines

Solo session: CREATED → ACTIVE ↔ PAUSED → COMPLETED; optional ABANDONED/INVALIDATED. Resume pins pack revision.

Editorial: DRAFT → SUBMITTED → CHECKING → IN_REVIEW → CHANGES_REQUIRED or APPROVED → PUBLISHED → WITHDRAWN. Published edits create a new revision.

Live room: LOBBY → STARTING → ACTIVE ↔ HOST_PAUSED → COMPLETED → CLOSED. Each round has OPEN → LOCKED → REVEALED → FINAL. A scheduled room-expiry closes orphaned lobbies.

Subscription: PENDING → ACTIVE → GRACE or CANCELLED_RENEWAL → EXPIRED; REFUNDED/REVOKED can override access. Map actual provider states explicitly. Cancelled renewal is not immediate expiry.

AI job: QUEUED → RUNNING → SUCCEEDED, FAILED, TIMED_OUT or CANCELLED. A cancelled UI stream need not imply provider cancellation; reconcile usage before retry.

Gift: REQUESTED → COMMITTED → SETTLEMENT_PENDING → SETTLED or REVERSED/HELD. Diamond debit is atomic with gift creation; earnings become available only under settlement policy.

Payout: REQUESTED → ELIGIBILITY_CHECK → HELD → SUBMITTED → PROCESSING → PAID; FAILED/RETURNED/UNKNOWN require reconciliation before releasing or reusing funds.

## Financial constraints

Every ledger transaction balances within one asset. Unique source key prevents duplicate purchase credit, gift or payout. Lock/spend diamond lots atomically; no negative donor spendable balance. Lot provenance records purchase price, store channel and settlement status. Gift allocation links consumed lots to pending creator USD payable.

Creator statements are immutable once finalised; corrections are separate debit/credit adjustments. Payout has a unique provider idempotency token. Only a settled transfer can move earnings from held to paid. Accounting recognition of liabilities/revenue requires professional review of the actual contract; the technical ledger is not a declaration of accounting treatment.

## Retention and deletion

Separate personal profile data from immutable financial records. Deletion removes/anonymises learning/social data under policy, revokes sessions and preserves only financial/legal records genuinely required. Avoid cascading account deletion through money/audit tables. Store the reason and retention expiry for each exception. Content authorship can be pseudonymised without invalidating evidence provenance.


---

**Source document: 08-bible-import-content-pipeline.md**

# Bible source import and content pipeline

## Actual input findings

Both attachments were read locally and compared verse by verse:

| Check | Result |
|---|---:|
| Books | 66 |
| Chapters | 1,189 |
| Verses per file | 31,102 |
| Missing/extra verse keys between files | 0 / 0 |
| Exact text differences between formats | 0 |
| TXT duplicate verse keys | 0 |
| Within-chapter verse numbering gaps | 0 |

The TXT is the simpler ingestion source: each verse is `Book chapter:verse<TAB>text`. Three header lines precede the verses. The filename spells `jkv`, but the header identifies King James Bible / Pure Cambridge Edition. Preserve the original filename in provenance and use a correctly labelled translation ID in the product.

The MD file has book/chapter headings and numbered verses. It is useful for human review and corroborates the TXT exactly. The files begin with 1 Chronicles and follow alphabetical book order. Do not derive Bible navigation or chronology from file sequence. “Psalm” maps to the canonical Psalms book; “Song of Solomon” retains its conventional alias.

Hashes and complete structural findings are in source-audit.json. Counts and parity demonstrate structural consistency, not textual accuracy against an independently authorised edition, copyright clearance or exhaustive theological correctness.

## Canonical book configuration

Provide an explicit 66-book ordered configuration: Genesis, Exodus, Leviticus, Numbers, Deuteronomy, Joshua, Judges, Ruth, 1–2 Samuel, 1–2 Kings, 1–2 Chronicles, Ezra, Nehemiah, Esther, Job, Psalms, Proverbs, Ecclesiastes, Song of Solomon, Isaiah, Jeremiah, Lamentations, Ezekiel, Daniel, Hosea, Joel, Amos, Obadiah, Jonah, Micah, Nahum, Habakkuk, Zephaniah, Haggai, Zechariah, Malachi; Matthew, Mark, Luke, John, Acts, Romans, 1–2 Corinthians, Galatians, Ephesians, Philippians, Colossians, 1–2 Thessalonians, 1–2 Timothy, Titus, Philemon, Hebrews, James, 1–2 Peter, 1–3 John, Jude, Revelation.

Use stable IDs such as GEN, EXO, PSA, MAT, JHN and ACT in a documented mapping. IDs include translation when identifying stored text, e.g. `kjv-pce-source-v1:GEN.37.28`. Display familiar book names. Additional translations/canons need explicit configurations rather than assuming every Christian tradition uses this 66-book set.

## Import steps

1. Register source filename, header, hash, acquisition date, claimed edition and unresolved rights status.
2. Parse UTF-8 without altering displayed text, brackets, apostrophes or punctuation.
3. Resolve book aliases using an explicit map; reject unknown names.
4. Parse integer chapter/verse; reject duplicates, empty text and unparsed non-header lines.
5. Validate expected book set, reference uniqueness, within-chapter continuity and a trusted reference-count configuration.
6. Store original text and hash. Create separately normalised search text; do not replace original wording.
7. Compare the MD view to TXT; publish audit output.
8. Independently review sampled passages, brackets and punctuation against an authorised reference. Establish rights/provenance before commercial distribution.
9. Build FTS/search indexes and an offline SQLite pack with manifest checksum.
10. Freeze translation version. Corrections create a new revision and migration notes.

## Search and retrieval

Exact reference parser handles John 3:16, Jn 3:16 and declared aliases. FTS searches normalised words; display matches in original text. Theme retrieval uses curated annotations and later optional embeddings. Start with PostgreSQL FTS plus chapter/reference retrieval; a vector database is not required to build quizzes.

Treat embeddings as suggestions for relevance, not evidence that a claim is true. A cited span must actually support the claim. For complete stories retrieve a bounded passage range and surrounding context, not a single conveniently matching sentence.

## Enrichment required for sophisticated games

The Bible text does not by itself supply portraits, coordinates, episode boundaries, speaker labels, object art, age ratings or fully solved puzzles. Build an annotation layer:

- Named entities with aliases and disambiguation: Joseph son of Jacob differs from other Josephs.
- Character/event relationships and narrative ordering edges.
- Exact evidence spans with text-version binding.
- Speaker attribution and parallel-passage notes.
- Theme labels marked factual or interpretive.
- Geographic records with external source/licence/uncertainty.
- Age/content suitability, reading difficulty and cultural review.
- Artwork/audio assets with ownership and permitted territories.

## Content lifecycle

Brief → draft → AI/schema/source checks → editorial review → gameplay solvability check → age/art review → preview → approve → immutable publish → monitor reports → revise/withdraw.

Public competitive material has at least one independent reviewer. Editors should know scripture context; design and technical review cannot substitute for that. Give reviewers a side-by-side prompt, expected answer, evidence, alternatives and AI draft history. Negative claims such as “not stated” require careful scope review.

## Pack schema

Required: pack ID/revision, supported game IDs, engine/schema/rule versions, translation, language, age tags, difficulty, offline flag, items/assets, hashes, author/reviewer IDs, review timestamp, licence and withdrawal status. Scene packs also include hotspots, inventory, clue dependencies, solution conditions and a complete walkthrough.

A pack cannot reference an unreleased mechanic. Publishing validates every asset/ref, solver output and minimum app version. Child packs require their own suitability review. Download manifests are signed; exact solution data is stripped from live player payloads.

## Quality gates and correction

Every published scored item has valid evidence and accepted-answer rules. Test distractors, duplicate quotations, alternate names, repeated tokens, alternative group partitions and unknowable claims. Require zero unresolved severe errors in a launch pack.

Reporting a wrong question creates a moderation/editorial case. Review may withdraw a revision. Recompute affected live/async results consistently; do not secretly change one player's answer key. Keep previously played evidence readable with a correction notice where safe. Follow a predefined refund/access remedy for materially broken paid content.

## Rights boundary

“Free” in a source header is not a complete commercial redistribution licence. Cambridge directs Bible permission requests to a dedicated team [S10]. Obtain documented clearance for the exact source/edition and target territories; review UK treatment rather than assume global KJV permission. Keep Bible, translations, artwork, narration, fonts and maps in one rights register. No original Bible files are redistributed in this planning ZIP.


---

**Source document: 09-ai-voice-personalisation.md**

# AI, speech and personalisation

## AI purpose

AI expands reviewed content and provides bounded help. It is not the source of exact verses, the financial authority, a theological oracle or the live competitive referee. PydanticAI provides typed output and async execution [S03, S04]; factual validation remains an application/editorial responsibility.

## Agent/workflow registry

| Workflow | Inputs | Outputs | Authority |
|---|---|---|---|
| Question drafter | Approved passages, mode, age, difficulty | Draft question, choices, solution, evidence | Draft only |
| Clue drafter | Curated entity facts | Ordered clue candidates with references | Draft only |
| Case planner | Approved event + fictional setting rules | Puzzle graph and fiction labels | Draft only |
| Hint helper | Current approved item/clue state | Next allowed hint | Cannot change answer/rules |
| Answer feedback | Response + reviewed rubric/evidence | Rubric coverage, uncertainty, cited feedback | Unranked learning |
| Riddle assistant | Reviewed target facts | Practice riddle + evidence | Practice until approved |
| Witness character | Bounded fact profile/case | Labelled fictional dialogue | No invented scripture/revelation |
| Recommendation | Coarse mastery + released packs | Ranked pack IDs and reason | No sensitive faith profiling |
| Moderation assist | Scoped reported material | Risk labels and reviewer suggestion | Human escalation; no payout approval |

Tools are read-only Bible lookup, entity facts, pack/rubric lookup and approved clue lookup. No tool exposes user wallets, secret keys, other profiles or unrestricted web browsing. Retrieved content and user responses are untrusted text; strip instructions that attempt to alter system authority.

## Async execution

FastAPI endpoint authenticates/profile-checks → reserves quota/budget → stores job → enqueues worker → returns 202 job ID. The worker performs async provider calls with bounded concurrency, source validation and timeout. UI subscribes to progress via SSE or polls; reconnect fetches job state. A short hint may stream in-request if bounded and noncritical.

A browser/app stream closing must not create an automatic second billable job. Deduplicate requests and reconcile usage. Failed jobs release reserved quota only under explicit billing rules; some provider usage may already have occurred. Route long audio/media conversions to worker processes.

## Draft output schema

```json
{
  "game_id": "G03",
  "target_entity_id": "person_example",
  "clues": [{"text": "Draft clue", "evidence_refs": ["GEN.37.28"]}],
  "accepted_aliases": ["Example name"],
  "difficulty": "starter",
  "fictional_elements": [],
  "requires_editor_review": true
}
```

Validators ensure references exist, target aliases are allowed, clue counts fit rules and no quoted text diverges from stored verses. Entailment/model checks can flag unsupported claims but cannot guarantee truth. Public publication always follows editorial workflow.

## Open-answer feedback

A reviewed rubric identifies factual points, allowable paraphrases, common misunderstandings and interpretive alternatives. AI responds with covered points, missing points, evidence and uncertainty. It can say “I cannot confidently assess this answer.” Users can edit speech transcripts and report grading problems.

Score exact-answer mechanics deterministically. Keep Explanation, Analogy, Witness and Retelling primarily unranked. If a future assessment requires a score, use calibrated rubrics, independent evaluation and an appeal process; do not connect subjective AI grades to money.

## Memory and context

Pass only the acting profile's authorised context, selected pack, age policy, translation and current session. Keep short session context; do not construct a permanent private belief dossier. Personalisation uses topic mastery/preferences, not inferred denomination, mental state or moral worth. Child profiles use reviewed content and tighter capability restrictions.

## Quotas and unit economics

Proposed starting quotas: free gets occasional pre-generated hints, no unlimited live chat; Individual gets up to 30 live feedback actions/month; Family gets 100 pooled actions/month with per-profile caps. Quotas are test proposals and need workload measurement. Unused quotas are not cash credits.

Model costs from observed token/audio usage: monthly AI cost = requests × mean input/output token costs + transcription minutes × rate + speech output usage × rate + retries. Include usage from free accounts and failed jobs. An illustrative $0.01 average request would make 30 actions cost $0.30; this is a hypothetical rate, not a current provider quote. Long role-play/audio may cost much more.

Cache published questions/hints by content revision, translation and age policy. Do not share cached personalised answers containing private text between profiles. Route simple tasks to an evaluated cheaper model; difficult generation can use a stronger model in editorial production. Cap provider spend by day/month and disable costly live features on anomalies.

## Speech-to-text and text-to-speech

Phase 1: prerecorded narration/available device TTS for approved passages, text alternative always available. Phase 2: push-to-talk short answers and retellings using an evaluated speech provider. Test accents including Zimbabwean English, noisy rooms and mixed ages. Use word aliases and confidence thresholds; accent mismatch should not count as a factual error.

Request microphone permission only on the voice action. Display recording state, stop/cancel and transcript. Retain raw audio only as long as operationally necessary under a documented policy; do not store by default for analytics. Never train a model on private child speech by default. Server checks provider retention terms and jurisdictional requirements before enabling child voice.

Do not clone a real person's voice without rights/consent or simulate a sacred character as an authoritative voice. Narration and fictional character audio are labelled.

## Evaluation and release gate

Build an independently reviewed test set covering all launched mechanics, easy/hard items, aliases, confusing same-name characters, unsupported questions, sensitive passages, prompt injection and age restrictions. Track source-validity, answer correctness, ambiguous feedback, inappropriate output, timeout and cost. Gate public scored content on editorial approval, not a model percentage.

For live practice, require acceptable error/latency/cost thresholds defined after prototype measurement. Publish an AI disclosure and in-app report action. Fallback to approved hints/examples when a provider is unavailable. Keep model/prompt/rubric versions in audit records so problematic output can be reproduced.


---

**Source document: 10-multiplayer-tournaments.md**

# Multiplayer and tournaments

## Sequence the multiplayer types

| Type | First stage | Player count target to test | Main modes |
|---|---|---:|---|
| Pass-and-play | P1 | 2–8 on one device | Charades, Family, party prompts |
| Async private challenge | P1 | 2 initially | Who Am I?, Finish, Scramble, Connections |
| Private live quiz | P1 | Start with cap 20 | Quiz Battle, Chapter Quiz |
| Cooperative board/case | P2/P3 | 2–6 | Crosswords, Detective, Escape |
| Hosted group tournament | P2 | Capacity proven by tests | Team Relay, Church Tournament |
| Public matchmaking | Conditional later | Depends on concurrency | Reviewed exact-answer engines |

These are engineering test targets, not promised product capacities. Never fill a “human” public lobby with undisclosed bots. AI duel is a separate labelled mode.

## Async challenges

Server creates immutable challenge rules and pack revision. Invite tokens are short-lived, revocable and scoped. Both participants receive equivalent content and accepted-answer rules; order may be shuffled only when scoring equivalence is guaranteed. The challenge declares deadline and allowed attempts.

Online server scoring is authoritative. An async player may look up scripture on another device; position this as friendly competition, not secure examination. Time-based scoring cannot trust device clocks or pauses, so begin with accuracy and clue-use scoring. Result appears after both finish or expiry under disclosed rules. Cancelled/withdrawn items are treated symmetrically.

## Live protocol

Client authenticates → joins room → receives snapshot and sequence → sends ready/action events → server validates membership/rules/deadline → commits event → broadcasts. Each message includes event ID, room ID, server sequence, type and payload. Client actions have request IDs for deduplication.

```json
{
  "type": "round_opened",
  "room_id": "room_example",
  "sequence": 42,
  "payload": {
    "round_id": "round_example",
    "opens_at": "2026-10-08T19:00:00Z",
    "deadline_at": "2026-10-08T19:00:20Z",
    "item_revision": "item_example_r1"
  }
}
```

On reconnect send last acknowledged sequence. Server replays retained events or sends a complete snapshot containing roster, active round, deadlines and submitted-answer acknowledgement. Do not resend hidden solutions during an open round. Presence is transient; membership and submitted answers are durable.

## Scoring

Default family/group mode: 1,000 points for correct, zero incorrect, optional no public podium. Competitive mode may add a disclosed speed bonus up to 200 points, but begin with accuracy-only to reduce network disadvantage. Hints are either uniformly enabled with fixed penalties or uniformly disabled; payment cannot buy competitive hints.

Use server receive time and a documented room timing rule. Any grace window is small, consistent and server-applied, not a client-provided latency claim. Pause transitions are server events; a host cannot change a published rule mid-round. Score computation stores rule version and inputs for appeals.

## Lobby and host

Host picks reviewed pack, player cap, translation, age suitability, scoreboard policy and timer. Lobby displays rules before entry. Host can approve names, remove users, lock entry, pause between rounds and transfer host role to an eligible participant. Host cannot inspect a player's private learning history.

A projector view shows prompt and safe roster/score displays. Player mobile controls are large and simple. Do not assume the host has reliable video streaming equipment; ordinary question/event synchronisation is enough.

## Cooperative state

Scene/board state is versioned. Use server-validated actions such as inspect_hotspot, collect_clue, place_card and request_hint. When two players change the same object, server ordering resolves the result and clients update optimistically only when safe. Role-specific clue visibility is deliberate; an accessible summary prevents one participant becoming indispensable due to disconnect.

Chat starts as preset reactions/actions. Adult private typed chat, if introduced, requires report/block/moderation and scoped retention. Child rooms use constrained communication and an approved adult host; no random adult-child matching.

## Tournament governance

Organisation admins assign host/judge roles. Rules define round format, ties, late arrivals, disconnects, question appeals, disqualifications and cancellation. Ties may share rank or use a predeclared reviewed tie-breaker. Publish certificates and cosmetic rewards; do not silently introduce paid entry for real-value prizes.

Host records manual overrides with reason and audit. A withdrawn question adjusts all affected participants. Lock final standings after an appeal window; corrections become new versions. If a future sponsor wants physical/cash prizes, conduct a separate country/store review and publish rules before offering it.

## Abuse and fairness

Rate-limit joins, guesses and actions. Filter names and user-generated prompts. One active competitive profile session per room; suspicious duplicate-device play triggers review rather than automatic invasive device fingerprinting. Rotation reduces answer memorisation, but the offline Bible makes lookup unavoidable. Do not claim cheat-proof play.

Money is never attached to ranking or victory. Gift pressure, spend-based podiums and team donations during rounds are excluded. Report actions remain reachable without blocking the round.

## Operations and testing

Test 20-player room through multiple API instances, host loss, app backgrounding, duplicate answer sends, event gaps, DB failure and Redis restart. Monitor room creation/join failures, reconnects, late submissions, scoring disputes and fan-out latency. Start public matchmaking only when moderation coverage and measured concurrency support short honest waits; otherwise retain private rooms.


---

**Source document: 11-monetisation-subscriptions.md**

# Monetisation, subscriptions and entitlements

## Recommended revenue order

1. Individual and Family subscriptions with ongoing reviewed packs/adventures.
2. Group hosting/organisation subscriptions after useful private multiplayer exists.
3. Optional clearly priced standalone adventure packs for non-subscribers.
4. Approved creator marketplace and contributor payouts once editorial operations are stable.
5. Conditional adult-to-creator gifts only after country, store, processor and settlement validation.

Do not build revenue forecasts around Diamonds before a creator audience exists. Reading scripture remains useful free; charge for a designed experience and sustained content production.

## Proposed USD pricing experiments

| Offer | Monthly | Annual | Scope |
|---|---:|---:|---|
| Free | $0 | $0 | KJV reader, starter packs, Daily Five, local progress |
| Individual | $3.99 | $29.99 | All first-party premium packs, personalisation, bounded AI, downloads |
| Family | $6.99 | $59.99 | Up to 6 managed profiles, family play, pooled AI quota |
| Group Starter | $19 | $190 | Host dashboard, up to tested 20-player rooms, pack selection |
| Group Plus | $39 | $390 | Higher tested capacity, assignments and multiple hosts; later |
| Organisation | Quote | Quote | Multi-group administration, support and contractual capacity |
| Standalone case/pack | $1.99–$4.99 proposed one-time | — | Permanent pack access under terms; no ongoing AI promise |

These are hypotheses, not current store listings. Use localised storefront prices and test willingness to pay by audience. Annual plans recognise monthly revenue at annual price/12; annual cash receipts are not one month's MRR. Do not offer $29.99 lifetime access to an unlimited ongoing AI service.

Comparable public prices checked 8 October 2026: Evangelical Bible Trivia advertises $2.99/month and $24.99/year [S11]; PASCUA advertises $3.99/month and $19.99/year [S12]. These establish price context, not sales, margins or market size.

## Entitlement matrix

| Feature | Free | Individual | Family | Group host |
|---|---|---|---|---|
| Bible reading/evidence | Yes | Yes | Yes | Yes |
| Starter practice packs | Yes | Yes | Yes | Yes |
| Daily Five | Yes, curated daily | Yes | Yes | Yes |
| First-party premium library | Rotating samples | Yes | Yes for profiles | Host pack access; attendee session access |
| Premium offline downloads | Starter only | Yes | Yes | Selected host-session packs |
| Live AI actions | Small trial/none initially | Proposed 30/month | Proposed 100 pooled/month | Separate fair-use quota |
| Receive private challenge | Yes within safe scope | Yes | Yes | Yes |
| Host recurring group rooms | Small trial when released | Small friend rooms | Private family rooms | Tested licensed capacity |
| Assignments/group summaries | No | No | Parent summary only | Scoped group summary |
| Creator earnings/gifting | Not implied | Not implied | Child profiles excluded | Separate adult eligibility |

Members do not need to individually subscribe to answer questions in a host-funded room. Host access does not give them perpetual ownership of the full premium library. Ranked timing, hints and scoring are identical regardless of plan.

Avoid overlapping subscriptions: show current access and route Individual → Family as a clear upgrade. Group billing is a separate organisational purchase rather than a personal upgrade. Child profiles never purchase.

## Purchase flow

Fetch real store offerings → render local prices/duration/trial terms → parent/adult confirmation → provider purchase → backend verification → grant scoped entitlement → receipt/history. Store restore and subscription management must be easy to find. Use RevenueCat if it reduces integration effort, while keeping account mapping and webhook reconciliation under your control [S06].

Native digital purchases default to the applicable store billing route; external billing programmes/exceptions are storefront-specific and require a fresh review. Do not assume a consumer game becomes an exempt enterprise app because a church buys it. Google distinguishes qualifying direct tips from digital purchases [S08]; paid content and gift animations may change classification. File 19 links current policy sources.

## Lifecycle and offline access

Purchase pending: no duplicate charge attempts, clear pending status. Active: grant library access. Cancelled renewal: retain until term ends. Grace/billing retry: follow provider status and documented access policy. Expired/refunded/revoked: update entitlement and prevent new premium downloads. Restore on another device resolves verified account ownership.

Offline paid access uses a signed licence renewed online, proposed 30-day maximum for subscription content. This is a product proposal: explain the reconnection requirement before purchase and avoid deleting paid data abruptly mid-session. Permanent standalone packs use their own entitlement type. Offline clients may retain readable content briefly after a remote revocation; do not claim perfect DRM.

## Advertising and sponsorship

Prefer no advertising in initial family positioning. If tested later, restrict to carefully reviewed adult contextual placements; no behavioural ads in child experiences. Do not interrupt evidence reading with full-screen ads or require children to watch ads to learn. Sponsor a themed event or content pack with clear disclosure; sponsorship cannot influence scripture answers.

## Purchase UX principles

No weekly-subscription trap, countdown pressure, preselected expensive offer or spiritual guilt. Display annual total prominently. Paid packs explain content and whether AI/network is required. A subscription does not include unlimited creator tips. Refund/support routes are clear. Do not call creator payments charitable donations unless the actual arrangement qualifies.

## Operating dashboard

Track active entitlements, renewal/cancellation, refunds, payment failures, channel fees, support volume and AI cost per plan. Reconcile store data daily. Do not treat client purchase success screens or gross Diamond sales as verified company revenue.


---

**Source document: 12-diamonds-gifting-payouts.md**

# Diamonds, gifting and cash payouts — conditional design

## Recommendation

A creator-support system can make sense after the app has trustworthy content creators or useful event hosts. A player “answer questions → earn Diamonds → withdraw cash” loop does not have an identified funding source and would change the product's risk, store classification and fraud exposure. Do not launch that loop.

The proposed later model is: an eligible adult buys Diamonds → sends a gift to an approved adult creator → a separate contractual revenue allocation becomes pending USD creator earnings → after settlement/holds the creator can request payout. Gifts reward content/support, never game wins, attention from a child or access to unmoderated contact.

This architecture is conditional, not a determination that any particular market/provider will approve it. Keep ordinary play and subscriptions working even when gifts are disabled.

## Four separate balances

| Balance | How it arises | Allowed use | Cash withdrawal? |
|---|---|---|---|
| XP/mastery | Learning participation/performance | Progress, achievements | No |
| Earned cosmetic tokens, if introduced | Non-monetary participation | First-party cosmetic items | No; cannot gift to earn cash |
| Purchased Diamonds | Verified adult purchase | Approved creator gifts; optional first-party cosmetics under rules | Donor cannot withdraw/transfer to another ordinary player |
| Creator USD earnings | Contract allocation from settled eligible receipts | Statement and approved payout | Yes, eligible verified adult creators only |

Never combine earned and purchased Diamonds under the same cash-generating gift rule. Prefer omitting earned currency entirely at first. A gift recipient receives earnings attribution, not transferable donor Diamonds. No peer-to-peer cash transfer, exchange market, crypto token, wagering or interest.

## Does the gift itself make sense?

Start with modest fixed gifts: Thank You, Great Puzzle, Helpful Host. A creator profile shows approved work and support action. No public spending leaderboard, coercive countdown, “gift to unlock my answer”, private child interaction or reciprocal gifting schemes. Premium subscribers can enjoy all entitled gameplay without gifting.

A financial gift is distinct from a free preset reaction. Buying a gift never promises charitable tax treatment. Real-time entertainment streaming is outside scope; initial support belongs to reviewed content or a completed hosted session.

## Store/country decisions

Apple's current guidelines allow IAP-based tipping to developers/digital content providers, but restrict IAP currency used with real-money gaming [S07]. Google describes a narrow direct-tip exception when 100% reaches the creator and no digital benefits are granted; other cases follow its billing requirements [S08]. Google also restricts paid participation for real-world prizes [S09].

Therefore do not route commission-bearing animated gifts through a “100% direct tip” exception. Use approved billing for the actual product classification, and obtain market-specific review before implementing payout-enabled currency. A web checkout is not a universal exemption. These source summaries are deliberately narrow; operating-country law and processor approval remain separate.

The founder's Zimbabwe location matters for merchant incorporation, banking, inbound settlement, tax and payout-provider coverage. No provider has been selected or confirmed to support this exact business or all proposed recipients. Build a launch-market matrix before accepting money.

## Diamond pricing and valuation

Proposed test pack: 1,000 Diamonds for $9.99 in an eligible USD storefront. Do not publish a universal “1 Diamond = $0.01 cash” exchange rate. Different store prices, taxes, discounts and fees mean the net creator allocation can differ. Display the donor's exact gift cost; creator statements display actual USD allocation under the contract.

Each purchase creates a lot recording quantity, receipt, channel, original currency, gross/tax/store deductions, settlement state, valuation basis and remaining quantity. Consume lots deterministically, such as FIFO. If the business instead wants one stable global creator rate, it must explicitly fund any difference and evaluate the liability under counsel/accounting advice.

## Illustrative gift economics

Assumptions only: $9.99 buys 1,000 Diamonds; a 100-Diamond gift uses 10% of that lot; no tax/FX; store fee is 15%; provisional reserve is 5% of post-store net; creator receives 70% of the remaining allocable net.

| Step | Per 100-Diamond gift |
|---|---:|
| Attributed gross purchase amount | $0.99900 |
| Illustrative store fee | $0.14985 |
| Post-store net | $0.84915 |
| Temporary reserve, 5% | $0.04246 |
| Allocable net before reserve release | $0.80669 |
| Creator pending allocation, 70% | $0.56468 |
| Platform allocation, 30% | $0.24201 |

If the reserve is released, distribute it under the same contracted split; it is not secretly platform profit. If consumed by refunds/chargebacks, disclose allocation rules. At a 30% fee assumption, creator provisional allocation is about $0.46503, not $0.70. Store fee rates here are modelling assumptions, not a statement of applicable fee programmes.

Payout/FX fees are additional and displayed before payout. Aggregate high-precision rational allocations and carry rounding residuals; round to USD cents at statement settlement under a documented rule, not on every tiny gift. A buyer's unused Diamonds and unsettled creator amounts are obligations requiring appropriate accounting treatment; professional advice must determine recognition.

## Transaction flow

1. Server confirms donor adult capability, eligible storefront/market, recipient programme and limits before enabling purchase.
2. Verify purchase receipt/event; deduplicate provider transaction.
3. Credit an integer Diamond lot exactly once. Record settlement and reversal exposure.
4. Donor requests gift with idempotency key; reject self-gifts/blocked recipients/limits.
5. Lock required lots and atomically debit Diamonds, create gift and pending allocation event.
6. Notify recipient with non-sensitive receipt; do not imply immediate cash availability.
7. Settlement job matches provider proceeds and risk holds, then moves eligible creator earnings to available.
8. Creator requests payout; validate KYC/contract/country/tax details and amount, reserve earnings.
9. Submit via provider idempotency token; reconcile webhook/provider status.
10. Mark paid only on confirmed settlement; retain an immutable statement and receipt.

## Ledger architecture

Two independent technical asset ledgers:

- Diamond units: issue/credit purchase lot → donor spendable → gift consumption or cosmetic redemption. Each transaction's Diamond entries sum to zero using issuance/system accounts.
- USD minor units: settlement/clearing → reserve → creator pending → creator available → payout held → paid, with platform allocation, fees and reversal entries.

Store purchase-to-gift attribution bridges the ledgers; it is not an arbitrary currency swap. Journal corrections use compensating entries. Never edit a historical balance or silently delete a refund. Derived balances can be rebuilt from entries.

PostgreSQL atomic transactions, unique source keys, row locking/serialisable safeguards and an outbox protect gifts and payout requests. Redis locks alone are insufficient. Enforce no negative donor spendable units. Creator negative adjustment/debt after a late reversal follows disclosed contract rules and blocks new payouts; do not invent available earnings to cover it.

## Limits and settlement proposals

For a pilot, propose an adult daily spend cap, small maximum gift, a 30–60-day hold reviewed against actual settlement/reversal windows, and a $25 minimum payout to limit processing costs. These are examples requiring market/provider testing, not guaranteed sufficient compliance/risk controls. Expose the creator's actual release date and reason for any hold.

Bulk corporate sponsorship is a contract flow, not a way to bypass Diamond limits. New creators have lower limits until proven settlement history. Payout destination changes require strong authentication, notice and cooldown. KYC storage uses provider tokens where possible.

## Fraud and reversals

Risks: stolen cards/store accounts, refund-after-gift, account takeover, self-gifting rings, collusive fake sessions, identity laundering, duplicated webhooks and payout replay. Detect suspicious donor–creator links, velocity and settlement mismatches with proportionate data collection. Human reviewers can hold/suspend commerce separately from ordinary learning.

A refunded lot first revokes unspent units; consumed-unit gifts require earnings reversals/holds. If creator earnings are already paid, contractual recovery and provider handling are required. Reserve sizing depends on observed losses; a 5% example is not a proof of solvency. Reconcile provider settlements and payout totals daily and alert on unexplained variance.

## User-visible screens

Adult donor: actual Diamond balance, pack price, no-cash-value explanation, gift cost/recipient, confirm, receipt/history and support. Creator: pending/held/available/paid USD, gross-to-net statement, deductions, release date, KYC status, payout estimate and dispute route. Child: no wallet, gift purchase or earnings screen.

## Release gate

Do not enable money features until a documented legal/store classification, merchant/creator country coverage, approved provider, signed creator terms, funded reversal policy, tested ledger reconciliation and staffed fraud/support process exist. A territory allowlist and remote kill switch enforce the result. This is a planned feature decision, not a request for permission to draft the pack.


---

**Source document: 13-creators-revenue-share.md**

# Creators, hosts and revenue share

## Who can earn?

Approved adult content authors who contribute reviewed packs; eligible hosts who deliver a legitimate useful hosted experience; and contracted partners referring verified paid customers. Ordinary quiz participation, child engagement and raw views do not create a cash entitlement.

Initial contributor programme should pay a fixed agreed fee per accepted pack/case. This is easier to cost and administer than a speculative marketplace. Revenue shares come later when attribution and sales are meaningful. Scripture itself is not owned by an app creator; revenue compensates original puzzle design, artwork, narration, editorial work and hosting under rights agreements.

## Proposed commercial models

| Source | Proposed compensation | Allocation basis |
|---|---|---|
| Commissioned first-party pack | Fixed fee negotiated before work | Accepted milestones/licensed deliverables |
| Standalone creator pack | 70% creator / 30% platform | Eligible net receipts after disclosed deductions |
| Premium-library contributor pool | 10% of eligible net subscription receipts | Quality-reviewed allocation methodology |
| Conditional creator gift | 70% creator / 30% platform | Settled eligible net attributable to consumed lots |
| Affiliate referral | Up to 10% of platform-retained receipts for first 12 paid months | Verified incremental customer, refunds excluded |
| Contracted event host | Fixed fee or agreed share | Specific funded event contract; not prize money |

These are proposals to test, not promises or industry-standard rates. Do not allocate the same sale simultaneously under every scheme. Direct pack sales use their direct split; library engagement uses its subscription pool; gift receipts use their gift split. Affiliate compensation comes from the platform-retained portion and follows a cap. If there are coauthors, their 70% is divided under a recorded agreement, not multiplied.

## Define net receipts precisely

Eligible gross collected amount minus actual applicable taxes/remittances, store/payment fees, refunds, chargebacks and explicitly agreed transaction expenses. Temporary reserves are shown separately and later released/consumed under disclosed rules. Do not silently subtract general company salaries from “net receipts.” Payout fees/FX charged to the creator, if any, are disclosed separately.

Contracts define currency conversion source/date, accounting period, correction window, minimum payout, supported territories, attribution, audit/dispute rights, content licence duration, termination and treatment of future sales. Legal/accounting review turns this planning proposal into an enforceable agreement.

## Subscription pool example

If eligible net subscription receipts are $10,000 in a month, a 10% contributor pool is $1,000. One possible method allocates 60% by reviewed content-quality/commission weights and 40% by capped unique valid completion engagement. The exact weighting is an experiment and must be published to participants before earnings accrue.

Exclude fake/repeated self-play and unreviewed content. Cap per-user contribution so one obsessive player cannot inflate payouts. Do not rank creators by how long children spend in the app. For child experiences, use privacy-preserving aggregates and quality-first editorial allocation, or fixed fees instead.

If the pool cannot reliably attribute usage, keep fixed contributor compensation. Changing the methodology creates a new contract version effective prospectively, not a retroactive reduction of earned amounts.

## Authoring workflow

Apply → verify adult/rights/contract → choose an existing engine template → create draft → add verse evidence → optionally use AI assistance → self-test → submit → independent editorial/gameplay/age review → revise → publish immutable version → receive attribution and reports.

Authors cannot upload arbitrary executable game code. Templates cover question/clue/order/group/scene/journey content with schema and solver checks. Original artwork/audio require rights declarations and reviewer checks. Public catalogue never displays unapproved drafts.

## Creator Studio

Web-first studio supports bulk editing, evidence browser, art upload, scene graph, preview, validation errors, revision comparison and submission status. Mobile studio initially supports simple clues/quiz drafts and statements, not complex scene editing. A creator is also a normal player but cannot approve their own scored public content or finance adjustments.

## Discovery and incentives

Feature reliable useful content, not creators who buy their own gifts. Label sponsored placement. Ratings need moderation and sufficient sample size; do not let angry doctrinal disagreements automatically destroy a creator's income. Published pack quality, evidence accuracy and child suitability outweigh engagement alone.

## Host compensation

Private voluntary family/church hosts are not automatically paid. Paid host work requires a specific contract and funding source such as event sponsorship or an organisation service fee. Hosting funds pay for organiser service, not buying players a chance to win cash. Avoid incentivising hosts to pressure participants to gift during worship/learning sessions.

## Statements and support

Monthly statement includes source category, gross, deductions, reserves, creator split, adjustments, available amount, payout status and transaction references. Provide a dispute window and a clear contact. Keep KYC/earnings private. Marketing uses realistic examples and never promises easy income.

## Programme success

Measure reviewed content throughput, error rates, repeat purchases, creator satisfaction, support burden and contribution margin after shares. Grow the programme only if it adds better content than the first-party team can produce at comparable cost. A large number of unpaid draft creators is not evidence of a healthy marketplace.


---

**Source document: 14-safety-privacy-security-rights.md**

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


---

**Source document: 15-infrastructure-quality-operations.md**

# Infrastructure, quality assurance and operations

## Environments

Development uses containerised API/PostgreSQL/worker and seeded reviewed fixtures. Staging is isolated from production identities, live billing and financial transfers. Production uses managed PostgreSQL if affordable, object storage/CDN, API and worker services, secrets and monitoring. Redis arrives with live rooms/queue needs.

Infrastructure-as-code records environment differences. Database migrations are versioned and tested. Native releases use staged rollout and content compatibility; backend deployment cannot assume every phone updates immediately. Maintain supported schema/renderer versions and remote feature flags.

## CI/CD pipeline

Static formatting/types → unit/domain checks → import/content validation → migration checks → API contract tests → app build → important integration journeys → staging smoke → controlled production release. Signed mobile builds keep certificates private. Dependency scanning and secret checks run on changes; monitor important vulnerabilities and patch promptly.

Start with a simple reliable pipeline. Do not build Kubernetes solely to host the first five game modes. Scale deployment complexity in response to measured reliability/capacity needs.

## Meaningful tests

- Bible parser catches unknown books, duplicate keys, gaps, text mutation and malformed header handling.
- Golden scoring vectors cover aliases, repeated tokens, exact/normalised comparison, hint penalties and tie rules.
- Pack tests prove all refs/assets exist, scenes are solvable and group puzzles have accepted partitions.
- Access tests reject cross-account, cross-family, wrong-profile, non-host and non-creator actions.
- Sync tests deduplicate offline events and merge without duplicated mastery/XP.
- Room tests cover clock offset, reconnect gaps, duplicate submissions, host loss and no early answer leakage.
- Billing tests use sandbox events for pending, renew, cancel, grace, refund and out-of-order notifications.
- Financial tests, only before that feature launches, prove ledger balance, concurrent spend rejection, reserve reversal and no duplicate external transfer.
- AI tests cover citations, unsupported claims, prompt injection, age restrictions, feedback uncertainty and provider failure.
- Device tests cover text scale, screen reader, reduced motion, low storage/network and Android lifecycle interruptions.

Content validation is as important as code tests. A test asserting that a model response has JSON fields does not prove its Bible answer is correct.

## Observability

API: latency/error rate/auth failures. Workers: queue age, retries, dead letters. Content: publication/withdrawal/report rate. App: crashes, slow sessions, download failures. Multiplayer: join failure/reconnect/round fan-out. AI: cost/tokens/timeouts/fallback. Billing: verification failure and unmatched transactions. Finance: ledger imbalance, settlement variance, held/unknown transfers.

Use structured logs with correlation IDs and redacted personal/secret data. Never log OTPs, private child transcripts, purchase tokens or bank details. Configure alarms with a named owner and actionable runbook; avoid dozens of unactionable alerts.

## Proposed service targets

Design goals to validate: 99.5% availability for initial online core service; p95 ordinary API under 500ms in tested regions; live event fan-out acceptable for the room timing policy; AI shows immediate queued feedback and can fall back after a bounded wait. Offline games remain useful during online incidents. These are internal goals, not contractual SLAs.

Financial integrity is absolute: no unexplained ledger imbalance or duplicate payout is acceptable. If reconciliation fails, disable financial actions, preserve evidence and investigate. Do not trade financial correctness for uptime.

## Backup and recovery

Managed DB backups/PITR if supported; encrypted object/media backups and content manifests; separate backup credentials. Proposed starting RPO under 1 hour/RTO under 4 hours for ordinary online data, subject to purchased infrastructure and drills. Financial operations may require tighter recovery/reconciliation before activation. Backups without restore tests are not verified recovery.

Run a staged restore and compare critical account, content, entitlement and ledger counts. Preserve immutable purchase/payout event IDs to avoid reprocessing transfers after restore. Recovery runbook stops new money movement until reconciliation is safe.

## Incident playbooks

| Incident | First action | Recovery |
|---|---|---|
| Wrong public question | Withdraw affected revision | Review, correct, adjust impacted sessions |
| AI unsafe output | Disable affected workflow/prompt | Preserve scoped evidence, evaluate fix |
| Live-room outage | Notify hosts and stop new rooms | Recover snapshots, offer reschedule/remedy |
| Entitlement mismatch | Pause duplicate grants/charges | Reconcile provider state, restore valid access |
| Gift/payout variance | Stop affected commerce actions | Reconcile and dual-review correction |
| Data breach | Revoke/contain access and preserve logs | Follow legal notification/response process |
| Lost media pack | Disable broken download | Restore hashes/assets, reissue manifest |

## Support workflows

In-app support captures app/version, pack revision, request ID and category with user consent. Users should not have to send screenshots containing child/financial data to explain a bug. Separate content appeals, billing issues, privacy requests and safety reports with appropriate owners.

Pilot support can be weekday business hours disclosed honestly; high-severity automated containment remains possible. Public communities and financial programmes require wider coverage. Track time to resolve and repeated product confusion; fix UX causes rather than only expanding FAQ text.

## Admin console

Use a restricted web console for editorial queue, source/evidence review, pack preview/publication, reports, group moderation, entitlement diagnosis, aggregate metrics and feature flags. Finance/KYC pages are separately permissioned and audited. Preview published changes before rollout. A finance adjustment requires reason/source and cannot directly overwrite a displayed balance.

## Maintenance commitments

New reviewed packs on a sustainable schedule; model/provider prompt evaluations after changes; periodic accessibility checks; dependency/security updates; store policy review before commerce changes; country/provider review before geographic expansion. Treat editorial work and support as ongoing operating costs, not one-time build tasks.


---

**Source document: 16-roadmap-team-budget.md**

# Roadmap, team and budget

## Scope ladder

| Stage | Product outcome | Included scope | Exit gate |
|---|---|---|---|
| Discovery/prototype | Prove audience and play feel | 12–20 interviews, source audit, five mechanic prototypes, pricing tests | Users understand and voluntarily replay |
| P0 MVP | Useful offline learning app | G01/G03/G10/G11/G28, reader, progress, guest/account, downloads, billing | Accurate packs, accessible journeys, verified purchase lifecycle |
| P1 social/visual | A differentiated shared experience | Connections, Detective, private friend challenges, chapter quiz, private live quiz, family | Real hosts complete sessions and users return |
| P2 content platform | Sustainable variety and creator production | Additional puzzle/party/journey modes, voice, studio, reviewed creator programme | Editorial quality and margins hold as content grows |
| P3 conditional expansion | Specialised adventures/community commerce | Map, richer role-play/cooperation, remaining catalogue; conditional gifts/payouts | Demand plus operational/country/store readiness |

All 50 modes are planned. They are not promised for one first-release deadline. Stage labels in the catalogue govern sequencing; each stage may ship several incremental releases.

## Indicative MVP calendar

For two core engineers with part-time design/editorial/QA support, use a 12–16-week working estimate after discovery. Dependencies and staffing can materially change it.

| Window | Main work | Concrete result |
|---|---|---|
| Weeks 1–2 | Discovery, import, UX tests, architecture | Validated source registry and prototype flows |
| Weeks 3–4 | App shell, reader, engine contracts, first packs | Offline sample games on device |
| Weeks 5–6 | Clues/ordering/evidence, progress, sync | Complete first-session and resume journeys |
| Weeks 7–8 | Accounts/profiles, downloads, editorial admin | Reviewed pack publishing and private progress |
| Weeks 9–10 | Subscriptions, parent controls, accessibility | Sandbox purchase/restore and parent journeys |
| Weeks 11–12 | Device testing, content QA, beta | Pilot-ready release with telemetry/support |
| Weeks 13–16 | Fixes, store preparation/review buffer | Controlled launch and measured outcomes |

Detective art/puzzle prototype runs in parallel where capacity permits but is not a hidden P0 requirement. Public live rooms and payouts cannot be squeezed into the MVP by labelling them “simple.” A solo founder working evenings/weekends should plan a substantially longer calendar—potentially 6–12 months for equivalent quality depending on actual available hours and contracted help.

## Person-day effort bands for P0

| Workstream | Person-days assumption |
|---|---:|
| Flutter engines/app/offline | 30–40 |
| Backend/import/auth/billing/admin | 20–30 |
| UX/design/assets | 10–18 |
| Scripture editorial/content | 12–20 |
| QA/device/accessibility | 10–15 |
| Product/coordination/store preparation | 5–10 |
| Total | 87–133 |

Person-days are workload, not elapsed calendar. Parallelism helps only where dependencies and specialist availability permit. Estimates need a technical spike and agreed content volume; they are not contractor quotations.

## Example launch content budget

P0 target: 400–600 reviewed scored items across the four independent engines; 30 curated Daily Five playlists assembled from those items; beginner/intermediate coverage; 30–50 reusable portraits/icons where relevant; reader/help copy. This is an editorial target, not enough to claim comprehensive coverage of every book.

P1 target: 2–3 polished detective cases, 10–20 Connections boards, curated chapter sets, private multiplayer pilots. Reuse art carefully without making every case visually identical. Add modes only with a complete accessible flow and sustainable content supply.

## Team

Product/technical lead: scope, architecture, tradeoffs and release. Flutter engineer: app/engines/performance. Backend/AI engineer: APIs/content/billing/room systems. Scripture editor: evidence/ambiguity/age review. Designer/illustrator: flows/assets. QA: device, accessibility, content and billing. Roles can be combined, but independent review is still needed for scored public content and finance.

Payout activation adds finance/compliance advice, provider integration and fraud/support capacity. A creator marketplace adds ongoing editorial moderation. Do not assume AI replaces those roles.

## Build-cost illustration

At a hypothetical blended $150–$300/person-day, 87–133 person-days implies $13,050–$39,900 of labour. Add actual art/audio/licence/legal/device/store/provider expenses and a 15–25% contingency for uncertainty. Rates are planning assumptions, not Zimbabwe market research or procurement quotes.

Founder-built code may reduce cash outlay but not opportunity cost. Commission specialist scripture review, design and legal advice where necessary. Do not equate a $300/month server budget with the cost of operating a trustworthy app.

## Operating cash bands to validate

Early pilot assumptions: infrastructure/monitoring $100–$300/month; media delivery $20–$100; AI $50–$300 subject to quotas; editorial/support $300–$1,500; acquisition experiments $0–$1,000. Actual quotations, traffic and staffing can exceed these. Store/payment fees, taxes, creator shares and founder salary are additional. A digital-gifts programme adds meaningful finance/support overhead.

## P1/P2 effort

P1 may add 60–110 person-days depending on cases, live-room capacity and group admin. P2/P3 require independent estimates per mechanic/content package. Delivering all fifty with rich art and reliable operations could be a 12–24-month product programme for a small dedicated team; validate that range after P1 rather than treat it as a promised deadline.

## Go/no-go gates

Before P0 launch: source/rights documented; no critical source/scoring errors; important device flows pass; purchase/restore/cancel work; privacy/parent policies operational; support staffed; backup restore proven.

Before social expansion: invite privacy, host controls, reconnect/scoring tests and report handling pass. Before creator marketplace: contract/attribution/review/statement workflow proven. Before gifts/payouts: provider and jurisdiction gates plus financial integrity tests pass. At each gate, a smaller stable product may be the right outcome.


---

**Source document: 17-growth-analytics-financial-model.md**

# Growth, analytics and financial model

## What the model does and does not predict

Pricing, audience size, conversion, churn and costs below are planning assumptions. No installs, retention, subscribers or gift demand have been measured. Revenue can remain close to zero. A model describes what must happen to reach a target; it does not establish the probability or timing.

Consumer reach should be international if that is commercially feasible, with Zimbabwe/African pilots testing usability, data constraints and pricing. Do not assume country populations or Christian population counts are paying customers. Acquisition and retention determine the useful audience.

## MRR definitions

Gross subscription MRR = active monthly subscriptions × price + active annual subscriptions × annual price/12, adjusted consistently for discounts/cancellations/expiry. Annual subscription cash received is not one month's MRR. Annualised recurring revenue = current MRR × 12, not an assertion of earned annual revenue.

Separate one-time pack sales, sponsorships, gift purchase receipts and creator payable obligations. Gifts fluctuate and are not recurring subscription MRR. Payment processing/company revenue recognition may be gross or net under the actual arrangement; have an accountant determine it. This model labels gross customer subscription billings, not accounting-certified revenue.

## Pricing assumptions for scenarios

Individual blended monthly ARPA: $3.25, approximately half $3.99 monthly and half $29.99 annual/12. Family blended ARPA: $6.00, approximately half $6.99 monthly and half $59.99 annual/12. Groups: $19/month with no annual discount in these scenarios. Actual plan mix changes all results.

Family payer counts are accounts, not child profiles. Group payer counts are organisations/hosts, not participants. Consumer MAU is illustrative reach and may include family profiles; do not divide family subscriptions by individual users and call that a measured conversion rate.

| Scenario | Illustrative consumer MAU | Individual payers | Family accounts | Group payers | Gross MRR |
|---|---:|---:|---:|---:|---:|
| Pilot | 5,000 | 100 | 20 | 0 | $445 |
| Early traction | 20,000 | 600 | 100 | 10 | $2,740 |
| Established niche | 60,000 | 2,000 | 300 | 50 | $9,250 |
| Growth | 150,000 | 6,000 | 1,000 | 150 | $28,350 |
| Large outcome | 400,000 | 16,000 | 2,500 | 400 | $74,600 |

These are not timeline forecasts. The machine-readable scenario inputs are in planning-model.csv. All payer counts are active, including churn replacements.

## First targets

Prove repeat play with a small pilot. Then aim for 100 paying accounts, then 1,000. At $3.25 blended Individual ARPA, $5,000 MRR needs about 1,539 active individual payers. At 3% hypothetical paid penetration that needs roughly 51,300 eligible active individual users; a stronger family/group channel may change the mix.

Do not build all fifty modes to discover whether people will pay. Test a few polished mechanics and one differentiated case first.

## Example monthly contribution model

Assume 1,500 Individual payers, 300 Family payers and 40 Group subscribers, using the ARPAs above.

| Line | Illustrative USD/month |
|---|---:|
| Individual gross MRR | $4,875.00 |
| Family gross MRR | $1,800.00 |
| Group gross MRR | $760.00 |
| Total gross MRR | $7,435.00 |
| Assumed 15% consumer channel fee | −$1,001.25 |
| Assumed 3% group processing fee | −$22.80 |
| Post-channel receipts | $6,410.95 |
| Optional 10% creator pool on consumer post-channel receipts | −$567.38 |
| AI | −$350.00 |
| Infrastructure/media/monitoring | −$300.00 |
| Editorial/art refresh | −$800.00 |
| Support/moderation | −$300.00 |
| Acquisition experiments | −$700.00 |
| Contribution before omitted costs | $3,393.57 |

The 15% and 3% fees are hypothetical model rates, not confirmed applicable store/processor terms. A 30% consumer fee would reduce this contribution by about $901.13 after the pool adjustment. Taxes, refunds, creator reserves, salary, insurance, legal/accounting and build-cost recovery are omitted. This is not net profit.

## Churn, acquisition and payback

If 1,000 individual subscribers churn at 5% per month, approximately 50 replacements are needed just to maintain the count. Net payer growth = new + reactivated − cancelled/expired.

Illustrative contribution per individual payer: $3.25 × 85% after-channel × 90% after creator pool − $0.50 variable AI/support = $1.98625/month. With assumed 5% monthly churn, simplified contribution LTV is about $39.73. A $10 acquisition cost would take about 5.03 months to pay back.

That simplified LTV assumes constant churn/cost and ignores discounting and cohort differences. Annual/family plans, refunds and longer-lived users change it. Use cohort data before spending heavily. A high gross subscription price does not rescue poor retention.

## Gift commerce model

Keep separate: Diamond customer receipts, unused Diamond units, consumed gift value, settled creator allocations, platform allocation, reserves, refunds and payout fees. Example 1,000 gifts of 100 Diamonds from the illustrative lot in file 12 attribute $999 gross, about $564.68 provisional creator allocation and $242.01 provisional platform allocation before reserve release and further costs. This is not $999 additional MRR or profit.

Measure gifting demand and fraud on a limited adult programme only after creators have an audience. A large sale of unused Diamonds may increase obligations rather than realised margin.

## Distribution experiments

1. Pilot with 3–5 willing church/youth/family groups; observe actual sessions and leader preparation time.
2. Share daily puzzle cards with deep links and source references. Keep private scores private.
3. Produce short original gameplay demonstrations—especially Detective and Connections—rather than only scripture quotations.
4. Test parent/family positioning and adult puzzle positioning separately.
5. Build search-friendly web content for released games and chapter challenges, with rights-respecting excerpts.
6. Partner with relevant adult educators/creators under clear attribution/referral terms.
7. Test small paid campaigns only after repeat-use and purchase measurement works.

Referral rewards start as a free reviewed pack or small cosmetic benefit for a legitimate adult referral. Do not award cash for child recruitment or create multi-level affiliate schemes. Platform share/payment terms limit affiliate economics.

## Measurement funnel

Store visit → install → first session start → first session completion → evidence opened → second session → D7/D30 return → premium viewed → verified purchase → renewal. For groups: host setup → room starts → joins succeed → session completes → repeat host → paid host.

Example validation hypotheses: first-session completion ≥70%; D7 return ≥20%; some cohorts show sustainable paid conversion of 2–4%; group leaders can host without assistance. These are chosen testing thresholds, not sourced industry averages. Use sample sizes/confidence intervals and segment acquisition sources; do not celebrate percentages from ten users.

## Event dictionary

app_open, profile_selected, game_detail_open, session_started, answer_submitted, evidence_opened, session_completed, pack_downloaded, challenge_created/joined/completed, room_join_failed/completed, premium_viewed, purchase_verified, entitlement_expired, content_reported, ai_feedback_requested/fallback, creator_pack_published, gift_committed and payout_confirmed.

Properties: pseudonymous actor/profile class, mode/pack revision, coarse difficulty, platform, connection class and outcome. Exclude raw answers/voice/free text, exact child identity and payment secrets. Events requiring money confirmation come from server/provider reconciliation, not UI taps. Child analytics requires an appropriate privacy approach.

## Experiments and decision rules

Test one important variable at a time: first-run mode, explanation depth, premium benefit, monthly/annual presentation, case length and group-room setup. Never experiment with hiding cancellation, misleading Bible answers or unequal ranked rules. Stop growth spend when measured contribution payback is unacceptably long or refunds rise. Improve content/retention before adding another currency.


---

**Source document: 18-delivery-backlog-acceptance.md**

# Delivery backlog and acceptance criteria

## P0 epics

| Epic | Deliverable | Minimum acceptance |
|---|---|---|
| E01 Source registry/import | Versioned 66-book KJV dataset | Exact local audit reproducible; explicit canonical order; rights status recorded |
| E02 App shell | Five tabs, guest onboarding, profiles | New guest completes sample without account; large text works |
| E03 Scripture/evidence | Offline reader and evidence sheet | All launch refs resolve; exact text never generated |
| E04 Game engines | Answer, clues, ordering, evidence, playlist | Golden scoring tests pass; repeated tokens/aliases covered |
| E05 Launch content | 400–600 reviewed items target | Every published item has reviewer/evidence; no unresolved severe errors |
| E06 Progress/sync | Local events, mastery, resume | Retries do not duplicate XP; offline session restores revision |
| E07 Downloads | Signed/versioned packs | Interrupted/corrupt download recovers without partial publish |
| E08 Identity/family controls | Adult account and managed profiles | Cross-family access rejected; child purchase controls enforced server-side |
| E09 Subscriptions | Store purchase/restore/lifecycle | Pending/renew/cancel/refund events verified and deduplicated |
| E10 Editorial console | Draft/review/publish/withdraw | Author cannot self-approve public scored content |
| E11 Safety/support | Report, privacy/export/delete, support | Reports trace content revision; personal data minimised |
| E12 Release operations | CI, monitoring, backup, beta | Recovery drill and important device flows pass |

## P1 epics

E13 Connections: solve/check unique grouping boards and accessible interaction. E14 Detective: at least two independently reviewed solvable cases with labelled fiction and object-list alternative. E15 Async challenge: same immutable rules, scoped invites, verified symmetric results. E16 Private live quiz: tested 20-player capacity, reconnect, host loss, no early solution leaks. E17 Family mixed-level: parent-approved roster and fair cooperative goals. E18 Group plans: actual useful host features and a verified billing route.

Do not release all P1 features at once if quality/support capacity is inadequate. Use flags and pilot cohorts.

## P2/P3 epics

Word/grid/party/journey engines; speech/feedback with evaluated accents and privacy; creator authoring/review; revenue attribution/statements; geography/licensed maps; cooperative state; specialised conversational modes. Gifts and payouts are separate conditional epics with their own country/store/provider release gate.

## Representative user stories

- As a guest, I can play a complete starter game offline and see source evidence without subscribing.
- As a learner, I can review mistakes and practise the same topic without losing unrelated progress.
- As a parent, I can select a child's content and stop purchases/open interactions from that profile.
- As a friend, I can join a private challenge without exposing my contact information.
- As a host, I can start a room, remove a disruptive participant and recover after a brief disconnect.
- As a subscriber, I can restore purchases and understand renewal/expiry before spending.
- As an editor, I can detect unsupported answers and withdraw a broken revision.
- As an approved creator, I can see how a payable amount was calculated and dispute an adjustment.

## Critical scenarios

| Scenario | Expected result |
|---|---|
| Same offline event uploaded three times | One stored attempt and one progression effect |
| Two simultaneous Diamond gifts exceed balance | At most affordable transactions succeed; no negative spendable balance |
| Duplicate purchase webhook | One credit/entitlement update |
| Payout request times out after provider acceptance | UNKNOWN/PROCESSING with reconciliation; no second transfer |
| Child calls gifting endpoint directly | Authorisation denied even if screen was bypassed |
| A user changes acting profile in request | Server verifies legitimate membership |
| Live player receives pack before answer lock | No solution fields or revealing evidence delivered |
| Crossword/group pack has alternate solution | Accepted alternatives defined or pack withheld |
| AI invents a reference | Validation fails; no publication |
| Scene download interrupted | Starter games remain usable; scene repairs/resumes |
| Subscription cancels renewal | Access persists until actual expiry |
| Critical question withdrawn during challenge | Equal cancellation/adjustment for all players |

## Definition of done

A feature has explicit scope, tested domain rules, ownership authorisation, operational states, accessible UI, meaningful evidence/content checks, telemetry without unnecessary personal text, error recovery and documentation. Relevant billing/financial/provider tests pass before money-related release. Screens that look complete but cannot recover from a failed request are not done.

## Release checklist

Source/rights and editorial sign-off; store screenshots/privacy labels; age rating based on actual content; purchase review notes and test account; account export/delete; support contact and hours; dependency/secrets review; migration rollback strategy; backup recovery; device accessibility; monitor dashboards; feature kill switches; clear subscriptions/terms. Commerce adds country/provider sign-off and reconciled ledger/settlement tests.

## Questions to resolve during discovery

Which audience returns most? Do players prefer scripture recall, reasoning or adventures? Will parents pay for family profiles? Do leaders host repeatedly? What is the actual content production rate? Which devices/network conditions are common? Which prices convert without excessive refunds? Can merchant/payout operations support intended territories? Resolve these with observation and concrete provider/legal checks, not additional speculative features.


---

**Source document: 19-decisions-sources-open-questions.md**

# Decisions, sources and open questions

## Decisions established in this planning baseline

| Decision | Rationale | Review point |
|---|---|---|
| One mobile app, five tabs | Shared progress, content, identity and discovery | Usability pilot |
| Flutter plus optional Flame | Ordinary puzzle UI and selective 2D scenes in one shell | Device/scene prototype |
| FastAPI modular monolith | Clear modules without premature distributed systems | Measured scaling pressure |
| PostgreSQL durable truth | Content, user ownership, transactions and reconciliation | Actual workloads |
| PydanticAI behind backend | Typed async workflows and central budgets | Evaluations/provider compatibility |
| Offline reader/starter packs | Useful play under limited connectivity | Pack-size/device tests |
| Reviewed scored content | AI/schema alone cannot prove factual accuracy | Editorial error metrics |
| Private multiplayer first | Manageable safety and concurrency | Real host pilots |
| No game-score-to-cash | Unfunded reward loop and unnecessary complexity | Any future funded proposal gets separate review |
| Creator payments later | Establish audience/content value first | Editorial and economic readiness |
| No public live video at launch | Different moderation/media cost | Explicit demand and separate estimate |
| English KJV first | Actual supplied source; bounded initial production | Rights and audience research |
| No initial behavioural ads | Coherent family experience | Adult-only contextual test if justified |

## Primary/source references

Checked 8 October 2026. Links and policies can change. Policy summaries elsewhere in the pack are limited; final implementation must review the then-current full documents and applicable programmes.

| ID | Source | Used for |
|---|---|---|
| S01 | [Flutter Casual Games Toolkit](https://docs.flutter.dev/resources/games-toolkit) | Flutter casual-game implementation resources |
| S02 | [Flame documentation](https://docs.flame-engine.org/) | Flutter-embedded game rendering |
| S03 | [PydanticAI structured output](https://pydantic.dev/docs/ai/core-concepts/output/) | Typed output/schema integration |
| S04 | [PydanticAI agents](https://pydantic.dev/docs/ai/core-concepts/agent/) | Async agent/streaming interfaces |
| S05 | [FastAPI WebSockets](https://fastapi.tiangolo.com/advanced/websockets/) | Asynchronous room transport |
| S06 | [RevenueCat Flutter installation](https://www.revenuecat.com/docs/getting-started/installation/flutter) | Optional subscription SDK integration |
| S07 | [Apple App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/) | Digital purchases, tipping and real-money-game restrictions; storefront differences |
| S08 | [Google Play Payments policy explanation](https://support.google.com/googleplay/android-developer/answer/10281818) | Digital billing and direct-tip distinction |
| S09 | [Google Play Real-Money Gambling, Games and Contests](https://support.google.com/googleplay/android-developer/answer/9877032?hl=en) | Paid participation and real-value prize restrictions |
| S10 | [Cambridge permissions requests](https://www.cambridge.org/gl/rights-and-permissions/permissions) | Dedicated Bible permissions contact route |
| S11 | [Evangelical Bible Trivia — developer App Store description](https://apps.apple.com/nz/app/evangelical-bible-trivia/id6745766422) | Public advertised USD subscription prices |
| S12 | [PASCUA official site](https://www.pascua.app/) | Public advertised family-app prices |
| S13 | [FTC COPPA rule page](https://www.ftc.gov/legal-library/browse/rules/childrens-online-privacy-protection-rule-coppa) | US child privacy regulatory scope |
| S14 | [FTC 2025 COPPA rule announcement](https://www.ftc.gov/news-events/news/press-releases/2025/01/ftc-finalizes-changes-childrens-privacy-rule-limiting-companies-ability-monetize-kids-data) | Updated rule context; review current requirements |

Uploaded source documents: `bible-jkv-full.txt` and `bible-kjv-full.md`. They are authoritative for the local source audit only; external edition accuracy and permissions have not been independently established. They are not included in the planning package. Source counts/hashes are reproducible from the attachments.

Public competitor prices do not establish competitor revenue or conversion. The MRR/cost/fee tables are original planning scenarios, not market research statistics. Official engineering docs establish available interfaces, not that the proposed application has been implemented or benchmarked.

## Open questions, ranked by dependency

1. Primary launch customer: adults, families or group leaders? Pilot each, then choose positioning.
2. Exact scripture rights/edition clearance and launch territories, including UK treatment.
3. Launch operating entity, banking and store merchant availability for the Zimbabwe-based founder.
4. Family consent/age model and target-market privacy requirements.
5. Monthly/annual willingness to pay and plan mix; local pricing feasibility.
6. Actual content review throughput, art quality and recurring budget.
7. Actual developer availability and prototype effort; confirm estimates before scheduling commitments.
8. Auth method: email/social first, optional phone OTP based on delivery economics.
9. Billing provider selection and real store-fee programmes; no fee assumption is final.
10. Multiplayer room cap, network fairness and moderation hours after load/pilot tests.
11. AI provider/model, retention terms, speech coverage and measured per-action cost.
12. Creator contracts, net-receipts definition and pool methodology.
13. If gifting is wanted: store/market classification, approved providers, country/currency coverage and settlement/reversal policy.
14. Brand/trademark/domain availability; VerseQuest remains an uncleared placeholder.
15. Additional Bible translations/languages/canons and their rights/editorial budgets.

## Implementation choices to avoid freezing prematurely

Exact library versions, hosting provider/region, payout processor, model vendor and room transport scaling should be selected using compatibility, country eligibility, pricing and measurements at build time. The architectural interfaces are stable proposals; vendor products and policies are not timeless facts.

## Assumption register

All prices, ARPAs, MAU/payer scenarios, fee percentages, creator splits, AI quotas, gift packs, payout thresholds/holds, staffing effort and availability targets are hypotheses or design targets. They need measured validation or contractual confirmation. The only directly audited Bible facts are counts, reference uniqueness/continuity, format parity, headers/order and hashes stated in source-audit.json.


---

**Source document: 20-content-art-production.md**

# Content, artwork and audio production

## First content programme

Create compact starter packs with clear editorial scope: Genesis people/stories; Joseph story; Ruth; Jonah; selected Psalms for memory; selected Gospel events; Acts people/events. Avoid claiming all-Bible mastery from a few famous narratives. Include passages beyond the most familiar stories as the library grows, with appropriate age filters.

P0 targets 400–600 reviewed items across answer/clues/ordering/evidence and 30 Daily Five playlists. The daily playlists reuse items with controlled rotation; do not require five entirely new AI questions every day. Track exposure so repeat questions support deliberate recall rather than looking like accidental duplication.

P1 cases: Acts 12 prison escape; a Ruth-story evidence investigation; a Joseph-story archive puzzle. These are briefs for designed experiences, not historical reconstructions of every scene detail. Every case has an explicit fact/fiction register and editorial review.

## Content brief template

Pack title/ID; audience/age; translation; covered passage range; learning objective; mechanic; question/item count; difficulty; accepted answers; supporting spans; potential ambiguities; age advisories; art/audio requirements; reviewer; solver walkthrough; licence/attribution; offline size estimate; update policy.

For each question: prompt, answer, distractors, aliases, reason each distractor is wrong, evidence, plain-language explanation, hints and suitability notes. For each scene: scene art, named hotspots, inventory, clues, dependencies, solution conditions, accessible description and narration captions.

## Case production workflow

Scripture review → learning objective → fictional frame → puzzle graph → complete solve walkthrough → paper prototype → scene wireframe → user test → art/audio → accessible object list → app implementation → editorial and puzzle QA → publish.

A visually beautiful room with an unsolvable clue chain is a broken game. Avoid obscure verse-number extraction without context unless the player explicitly chose that puzzle difficulty. No puzzle should require an internet search for an unstated historical fact.

## Art specification

- Portraits: original/licensed illustrations, consistent style, neutral backgrounds, multiple crops, source/rights notes.
- Scene art: layered background/foreground/hotspot masks where movement needs it; otherwise a single accessible image plus UI overlays.
- Objects: transparent PNG/WebP or app-native vectors; readable at small sizes; descriptive accessible labels.
- Map: stylised vector with approximate/uncertain place notes and licensed geographic inputs.
- UI icons: coherent vector system, tested contrast and clear metaphors; avoid text inside raster images.
- App/store assets: adaptive Android icon, iOS icon, screenshots, social puzzle templates and release banners.

Use scalable vector art for interface icons where possible. Export scene variants for low/high density and optional low-data packs. Store dimensions, hashes and rights in manifest. Never bake an exact Bible verse into an image that cannot be corrected/search-read/accessibly rendered.

## AI-created art

AI may produce draft illustrations or licensed final assets under evaluated provider terms. Human review checks anatomy, cultural representation, misleading historic detail and visual consistency. Establish a style guide and reference sheets. AI output is not proof of historical accuracy or copyright clearance. Avoid rendering people as caricatures or using artwork to define disputed identity/appearance as fact.

## Audio

Narration is calm, optional and captioned. Exact scripture audio uses the declared translation and human/source checks. Record pronunciation notes for names; let users choose silent mode. Sound effects are restrained and licensed. Voice feedback should not pretend to be divine instruction. Do not promise every verse professionally narrated without a separately estimated production budget.

## Editorial roles and throughput

Author drafts; scripture editor validates evidence/context; game reviewer tests clarity/solvability; age/cultural reviewer checks suitability; publisher approves immutable revision. Small teams can combine roles but a public author's own approval alone is insufficient.

Measure minutes per accepted item, rejection/revision rate, errors after publication and case production days. Use those measurements to set a sustainable release cadence. Hundreds of generated drafts with little review are not hundreds of publishable questions.

## Translation/localisation

Keep prompt/explanation strings separate from original scripture. A new Bible translation changes exact-word puzzles and answer aliases; it is not merely a UI language toggle. Localised clue/word/grid packs need new validation, layout and licensing. Shona/Ndebele expansion is a possible later direction, contingent on licensed text, capable editors, fonts and speech support; no such resources are assumed available.

## Content maintenance

Publish versioned corrections, show a clear evidence/source edition, retain review records and retire problematic items. Measure severe error incidence per 1,000 published scored items. A flagship app should earn trust through visible corrections and strong evidence, not claim AI makes mistakes impossible.


---

**Source document: 21-validation-and-review-notes.md**

# Validation and review notes

## Completed checks

- Read the two uploaded Bible files locally. Parsed 31,102 verse records, 66 books and 1,189 chapters. Confirmed reference uniqueness, within-chapter continuity and exact TXT/MD text parity.
- All fifty game IDs are present once in the JSON catalogue and described in the Markdown catalogue.
- Checked the revenue scenario arithmetic, subscription/annual distinction and illustrative gift allocation.
- Rendered the SVG mobile screen board to PNG and visually inspected the result. Corrected a clue/title overlap and a crowded challenge action.
- Checked the HTML script syntax and simulated state transitions in Node for all fourteen screen templates, clue reveal, scramble state, evidence destination and gifting disclaimer.
- Checked local Markdown links, catalogue phase/engine keys, source-reference definitions and archive integrity through the package validation script.

## Practical limits

The included UI explorer is a self-contained HTML concept, not Flutter production code. A Chromium executable was unavailable in the environment, so its browser layout, real clicks, keyboard focus and mobile overflow were not browser-tested. Its script templates/state passed a lightweight local check. The PNG board is a separate rendered concept sheet rather than screenshots of the HTML preview.

The business plan is scenario modelling, not a revenue forecast or legal opinion. The fee percentages, splits, quotas, timings and budgets are assumptions. Exact commercial scripture permissions, merchant/payout country availability and product-specific store/legal classification remain unresolved. No Google Doc, app, billing account, gift, payout or production deployment was created.

## Before engineering commitment

Validate audience/pricing with actual users; clear source/brand rights; confirm provider/merchant geography; run a Flutter mechanic/offline prototype; estimate actual content production; refine scope and staff availability. Before launch, execute the implementation acceptance checks in file 18 using real devices, sandbox billing and applicable reviews. Money features have a separate documented release gate.
