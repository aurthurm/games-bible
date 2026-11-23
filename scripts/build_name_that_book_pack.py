"""Build Name That Book from the supplied KJV markdown.

The shown words must not contain the book name, and the same words must not
occur in another book. The reference is revealed after the answer. A
withdrawn item is not dealt.
"""

from __future__ import annotations

import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "scripts"))

from kjv_md import parse_kjv_markdown, unique_span  # noqa: E402

SOURCE = ROOT / "research" / "content" / "source" / "bible-kjv-full.md"
OUTPUT = ROOT / "apps" / "mobile" / "assets" / "packs" / "name_that_book_v1.json"
BOOK_IDS = {
    "Genesis": "GEN",
    "Ruth": "RUT",
    "Esther": "EST",
    "Daniel": "DAN",
    "Jonah": "JON",
    "Matthew": "MAT",
}


def item(
    verses: dict,
    *,
    item_id: str,
    quotation: str,
    options: list[str],
    answer: str,
    book: str,
    chapter: int,
    verse: int,
    withdrawn: bool = False,
    withdrawn_reason: str | None = None,
) -> dict:
    if answer not in options or len(options) != 4 or len(set(options)) != 4:
        raise SystemExit(f"{item_id} needs four book options, including the answer")
    text = verses[(book, chapter, verse)]
    start, end = unique_span(text, quotation)
    if not withdrawn:
        if answer.lower() in quotation.lower():
            raise SystemExit(f"{item_id} quotation contains the book name")
        books = {key[0] for key, verse_text in verses.items() if quotation in verse_text}
        if books != {book}:
            raise SystemExit(f"{item_id} quotation is in {sorted(books)}")
    if withdrawn and not withdrawn_reason:
        raise SystemExit(f"{item_id} needs a withdrawn reason")
    book_id = BOOK_IDS[book]
    return {
        "id": item_id,
        "quotation": quotation,
        "options": options,
        "answer": answer,
        "withdrawn": withdrawn,
        "withdrawnReason": withdrawn_reason,
        "evidence": {
            "reference": f"{book} {chapter}:{verse}",
            "verseId": f"kjv-pce-source-v1:{book_id}.{chapter}.{verse}",
            "book": book,
            "chapter": chapter,
            "verse": verse,
            "text": text,
            "spanStart": start,
            "spanEnd": end,
        },
    }


def build() -> dict:
    verses = parse_kjv_markdown(SOURCE)
    return {
        "packId": "name-that-book-starter",
        "revision": 1,
        "gameId": "g04-name-that-book",
        "engine": "answer",
        "ruleVersion": 1,
        "translationId": "kjv-pce-source-v1",
        "editionLabel": "King James Bible, Pure Cambridge Edition (supplied source)",
        "rightsStatus": "unresolved-not-for-public-distribution",
        "language": "en",
        "offline": True,
        "practiceOnly": True,
        "independentReview": False,
        "reviewedBy": "local-engineering-pack",
        "reviewedAt": "2026-11-23",
        "scoring": {"correct": 100, "incorrect": 0},
        "items": [
            item(
                verses,
                item_id="book-genesis-beginning",
                quotation="In the beginning God created the heaven and the earth.",
                options=["Genesis", "Exodus", "John", "Isaiah"],
                answer="Genesis",
                book="Genesis",
                chapter=1,
                verse=1,
            ),
            item(
                verses,
                item_id="book-ruth-goest",
                quotation="whither thou goest, I will go",
                options=["Ruth", "Esther", "Judges", "Nehemiah"],
                answer="Ruth",
                book="Ruth",
                chapter=1,
                verse=16,
            ),
            item(
                verses,
                item_id="book-esther-kingdom",
                quotation="who knoweth whether thou art come to the kingdom for [such] a time as this?",
                options=["Esther", "Ruth", "Nehemiah", "Ezra"],
                answer="Esther",
                book="Esther",
                chapter=4,
                verse=14,
            ),
            item(
                verses,
                item_id="book-matthew-light",
                quotation="Ye are the light of the world.",
                options=["Matthew", "John", "Luke", "Mark"],
                answer="Matthew",
                book="Matthew",
                chapter=5,
                verse=14,
            ),
            item(
                verses,
                item_id="book-jonah-fish",
                quotation="Now the LORD had prepared a great fish to swallow up Jonah.",
                options=["Jonah", "Genesis", "Daniel", "Job"],
                answer="Jonah",
                book="Jonah",
                chapter=1,
                verse=17,
                withdrawn=True,
                withdrawn_reason="The quotation names Jonah, so the book is given away.",
            ),
        ],
    }


def main() -> None:
    OUTPUT.write_text(json.dumps(build(), indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    print(f"wrote {OUTPUT}")


if __name__ == "__main__":
    main()
