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
