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
