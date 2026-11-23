"""Build the local P2 modes from the supplied KJV markdown.

Voice, AI scripture, creator tools, and payouts are not in this pack.
Hidden Bible Names uses an original sentence and says it is not scripture.
"""

from __future__ import annotations

import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "scripts"))

from kjv_md import parse_kjv_markdown, unique_span  # noqa: E402

SOURCE = ROOT / "research" / "content" / "source" / "bible-kjv-full.md"
OUTPUT = ROOT / "apps" / "mobile" / "assets" / "packs" / "local_p2_v1.json"
BOOK_IDS = {"Genesis": "GEN", "Psalm": "PSA", "Ruth": "RUT", "Jonah": "JON"}
FICTION = "Call Jon ahead of the others."


def cite(verses: dict, book: str, chapter: int, verse: int, span: str | None = None) -> dict:
    text = verses[(book, chapter, verse)]
    start = end = None
    if span is not None:
        start, end = unique_span(text, span)
    book_id = BOOK_IDS[book]
    return {
        "reference": f"{book} {chapter}:{verse}",
        "verseId": f"kjv-pce-source-v1:{book_id}.{chapter}.{verse}",
        "book": book,
        "chapter": chapter,
        "verse": verse,
        "text": text,
        "spanStart": start,
        "spanEnd": end,
    }


def build() -> dict:
    verses = parse_kjv_markdown(SOURCE)
    if any(FICTION in text for text in verses.values()):
        raise SystemExit("The fictional sentence appears in the supplied Bible")
    folded = re.sub(r"[^a-z]", "", FICTION.lower())
    if folded.count("jonah") != 1:
        raise SystemExit("Jonah must cross the fictional words once")
    want = "I shall not want."
    books = {key[0] for key, text in verses.items() if want in text}
    if books != {"Psalm"}:
        raise SystemExit(f"{want} is in {sorted(books)}")
    created = cite(verses, "Genesis", 1, 1, "In the beginning God created the heaven and the earth.")
    second = cite(verses, "Genesis", 1, 2)
    third = cite(verses, "Genesis", 1, 3)
    ruth = cite(verses, "Ruth", 1, 16, "Ruth")
    shepherd = cite(verses, "Psalm", 23, 1, want)
    ark = cite(verses, "Genesis", 6, 14, "an ark of gopher wood")
    return {
        "packId": "local-p2",
        "revision": 1,
        "translationId": "kjv-pce-source-v1",
        "editionLabel": "King James Bible, Pure Cambridge Edition (supplied source)",
        "rightsStatus": "unresolved-not-for-public-distribution",
        "practiceOnly": True,
        "independentReview": False,
        "scoring": {"correct": 100, "incorrect": 0},
        "reviewedBy": "local-engineering-pack",
        "reviewedAt": "2026-11-23",
        "blocked": [],
        "games": [
            {
                "id": "verse-reference",
                "title": "Verse Reference Challenge",
                "kind": "choose",
                "roundSize": 1,
                "items": [
                    {
                        "id": "ref-psalm-23",
                        "prompt": f"Which reference contains these words? {want}",
                        "options": ["Psalm 23", "Psalm 1", "Psalm 100", "Psalm 117"],
                        "answer": "Psalm 23",
                        "note": "Easy reference play asks for the chapter. These words are in Psalm 23:1 and not in another book.",
                        "evidence": [shepherd],
                        "withdrawn": False,
                        "withdrawnReason": None,
                    }
                ],
            },
            {
                "id": "bible-crossword",
                "title": "Bible Crossword",
                "kind": "type",
                "roundSize": 1,
                "items": [
                    {
                        "id": "cross-ruth",
                        "prompt": "Across, four letters: she says she will go where the other person goes.",
                        "answer": "Ruth",
                        "aliases": [],
                        "note": "This pack has one across answer, not a large grid. Ruth 1:16 names her.",
                        "evidence": [ruth],
                        "withdrawn": False,
                        "withdrawnReason": None,
                    }
                ],
            },
            {
                "id": "passage-jigsaw",
                "title": "Passage Jigsaw",
                "kind": "order",
                "roundSize": 1,
                "items": [
                    {
                        "id": "jigsaw-genesis-1",
                        "prompt": "Put these Genesis 1 verses in the order the book tells them.",
                        "options": [created["text"], second["text"], third["text"]],
                        "answer": [created["text"], second["text"], third["text"]],
                        "note": "The order is Genesis 1:1, then 1:2, then 1:3.",
                        "evidence": [created, second, third],
                        "withdrawn": False,
                        "withdrawnReason": None,
                    }
                ],
            },
            {
                "id": "hidden-bible-names",
                "title": "Hidden Bible Names",
                "kind": "type",
                "roundSize": 1,
                "items": [
                    {
                        "id": "hidden-jonah",
                        "prompt": f"This sentence is not scripture. Spaces and punctuation do not count. Type the Bible name that crosses two words: {FICTION}",
                        "answer": "Jonah",
                        "aliases": [],
                        "note": "Jon and the start of ahead spell Jonah when the space is ignored. Jonah 1:17 is the verse that names him. The sentence itself is not Bible text.",
                        "evidence": [cite(verses, "Jonah", 1, 17, "a great fish to swallow up Jonah")],
                        "withdrawn": False,
                        "withdrawnReason": None,
                    }
                ],
            },
            {
                "id": "bible-taboo",
                "title": "Bible Taboo",
                "kind": "act",
                "roundSize": 2,
                "items": [
                    {
                        "id": "taboo-noah",
                        "prompt": "Term: Noah. Do not say: ark, flood, boat.",
                        "note": "A person in the room judges the forbidden words. The app does not listen. Genesis 6:14 is the passage.",
                        "evidence": [ark],
                        "withdrawn": False,
                        "withdrawnReason": None,
                    },
                    {
                        "id": "taboo-shepherd",
                        "prompt": "Term: shepherd. Do not say: LORD, sheep, want.",
                        "note": "A person in the room judges the forbidden words. The app does not listen. Psalm 23:1 is the passage.",
                        "evidence": [shepherd],
                        "withdrawn": False,
                        "withdrawnReason": None,
                    },
                ],
            },
        ],
    }


def main() -> None:
    OUTPUT.write_text(json.dumps(build(), indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    print(f"wrote {OUTPUT}")


if __name__ == "__main__":
    main()
