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
import re  # noqa: E402

from pack_common import BOOK_IDS, finalize  # noqa: E402

SOURCE = ROOT / "research" / "content" / "source" / "bible-kjv-full.md"
OUTPUT = ROOT / "apps" / "mobile" / "assets" / "packs" / "name_that_book_v1.json"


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
    difficulty: int | None = None,
) -> dict:
    if answer not in options or len(options) != 4 or len(set(options)) != 4:
        raise SystemExit(f"{item_id} needs four book options, including the answer")
    text = verses[(book, chapter, verse)]
    start, end = unique_span(text, quotation)
    if not withdrawn:
        if re.search(rf"\b{re.escape(answer)}\b", quotation, re.IGNORECASE):
            raise SystemExit(f"{item_id} quotation contains the book name")
        books = {key[0] for key, verse_text in verses.items() if quotation in verse_text}
        if books != {book}:
            raise SystemExit(f"{item_id} quotation is in {sorted(books)}")
    if withdrawn and not withdrawn_reason:
        raise SystemExit(f"{item_id} needs a withdrawn reason")
    book_id = BOOK_IDS[book]
    built = {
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
    if difficulty is not None:
        built["difficulty"] = difficulty
    return built


ITEMS = [
    dict(item_id="book-genesis-beginning", quotation="In the beginning God created the heaven and the earth.",
         options=["Genesis", "Exodus", "John", "Isaiah"], answer="Genesis",
         book="Genesis", chapter=1, verse=1, difficulty=1),
    dict(item_id="book-ruth-goest", quotation="whither thou goest, I will go",
         options=["Ruth", "Esther", "Judges", "Nehemiah"], answer="Ruth",
         book="Ruth", chapter=1, verse=16, difficulty=2),
    dict(item_id="book-esther-kingdom", quotation="who knoweth whether thou art come to the kingdom for [such] a time as this?",
         options=["Esther", "Ruth", "Nehemiah", "Ezra"], answer="Esther",
         book="Esther", chapter=4, verse=14, difficulty=2),
    dict(item_id="book-matthew-light", quotation="Ye are the light of the world.",
         options=["Matthew", "John", "Luke", "Mark"], answer="Matthew",
         book="Matthew", chapter=5, verse=14, difficulty=2),
    dict(item_id="book-jonah-fish", quotation="Now the LORD had prepared a great fish to swallow up Jonah.",
         options=["Jonah", "Genesis", "Daniel", "Job"], answer="Jonah",
         book="Jonah", chapter=1, verse=17, difficulty=1,
         withdrawn=True, withdrawn_reason="The quotation names Jonah, so the book is given away."),
    dict(item_id="book-jonah-vomited", quotation="spake unto the fish, and it vomited out",
         options=["Jonah", "Nahum", "Micah", "Hosea"], answer="Jonah",
         book="Jonah", chapter=2, verse=10, difficulty=1),
    dict(item_id="book-psalms-shepherd", quotation="The LORD [is] my shepherd; I shall not want.",
         options=["Psalms", "Proverbs", "Isaiah", "Ecclesiastes"], answer="Psalms",
         book="Psalm", chapter=23, verse=1, difficulty=1),
    dict(item_id="book-proverbs-lean-not", quotation="lean not unto thine own understanding",
         options=["Proverbs", "Psalms", "Ecclesiastes", "Job"], answer="Proverbs",
         book="Proverbs", chapter=3, verse=5, difficulty=1),
    dict(item_id="book-ecclesiastes-a-time", quotation="a time to every purpose under the heaven",
         options=["Ecclesiastes", "Proverbs", "Song of Solomon", "Psalms"], answer="Ecclesiastes",
         book="Ecclesiastes", chapter=3, verse=1, difficulty=2),
    dict(item_id="book-isaiah-wings-as-eagles", quotation="they shall mount up with wings as eagles",
         options=["Isaiah", "Jeremiah", "Psalms", "Ezekiel"], answer="Isaiah",
         book="Isaiah", chapter=40, verse=31, difficulty=1),
    dict(item_id="book-jeremiah-thoughts-of-peace", quotation="For I know the thoughts that I think toward you",
         options=["Jeremiah", "Isaiah", "Lamentations", "Ezekiel"], answer="Jeremiah",
         book="Jeremiah", chapter=29, verse=11, difficulty=2),
    dict(item_id="book-daniel-writing-on-the-wall", quotation="MENE, MENE, TEKEL, UPHARSIN",
         options=["Daniel", "Ezekiel", "Esther", "Jeremiah"], answer="Daniel",
         book="Daniel", chapter=5, verse=25, difficulty=2),
    dict(item_id="book-micah-do-justly", quotation="to do justly, and to love mercy, and to walk humbly with thy God",
         options=["Micah", "Amos", "Hosea", "Zechariah"], answer="Micah",
         book="Micah", chapter=6, verse=8, difficulty=2),
    dict(item_id="book-habakkuk-the-just", quotation="the just shall live by his faith",
         options=["Habakkuk", "Nahum", "Zephaniah", "Haggai"], answer="Habakkuk",
         book="Habakkuk", chapter=2, verse=4, difficulty=3),
    dict(item_id="book-job-my-redeemer-liveth", quotation="my redeemer liveth",
         options=["Job", "Psalms", "Isaiah", "Ruth"], answer="Job",
         book="Job", chapter=19, verse=25, difficulty=2),
    dict(item_id="book-joshua-have-not-i-commanded", quotation="Have not I commanded thee?",
         options=["Joshua", "Judges", "Deuteronomy", "Numbers"], answer="Joshua",
         book="Joshua", chapter=1, verse=9, difficulty=3),
    dict(item_id="book-john-whosoever-believeth", quotation="whosoever believeth in him should not perish",
         options=["John", "Matthew", "Luke", "Romans"], answer="John",
         book="John", chapter=3, verse=16, difficulty=1),
    dict(item_id="book-acts-witnesses-unto-me", quotation="ye shall be witnesses unto me both in Jerusalem",
         options=["Acts", "Luke", "Romans", "Revelation"], answer="Acts",
         book="Acts", chapter=1, verse=8, difficulty=2),
    dict(item_id="book-romans-all-things-work-together", quotation="all things work together for good to them that love God",
         options=["Romans", "Galatians", "Ephesians", "Hebrews"], answer="Romans",
         book="Romans", chapter=8, verse=28, difficulty=2),
    dict(item_id="book-1corinthians-the-greatest-of-these", quotation="these three; but the greatest of these",
         options=["1 Corinthians", "2 Corinthians", "Romans", "James"], answer="1 Corinthians",
         book="1 Corinthians", chapter=13, verse=13, difficulty=2),
    dict(item_id="book-philippians-all-things-through-christ", quotation="I can do all things through Christ which strengtheneth me.",
         options=["Philippians", "Colossians", "Ephesians", "Galatians"], answer="Philippians",
         book="Philippians", chapter=4, verse=13, difficulty=1),
    dict(item_id="book-hebrews-substance-of-things-hoped-for", quotation="faith is the substance of things hoped for",
         options=["Hebrews", "James", "Romans", "1 Peter"], answer="Hebrews",
         book="Hebrews", chapter=11, verse=1, difficulty=2),
    dict(item_id="book-revelation-no-more-death", quotation="there shall be no more death, neither sorrow, nor crying",
         options=["Revelation", "Isaiah", "1 John", "Jude"], answer="Revelation",
         book="Revelation", chapter=21, verse=4, difficulty=2),
]


def build() -> dict:
    verses = parse_kjv_markdown(SOURCE)
    pack = {
        "packId": "name-that-book-starter",
        "revision": 1,
        "gameId": "g04-name-that-book",
        "engine": "answer",
        "ruleVersion": 1,
        "translationId": "kjv-pce-source-v1",
        "editionLabel": "King James Bible, Pure Cambridge Edition (supplied source)",
        "rightsStatus": "public-domain",
        "language": "en",
        "offline": True,
        "practiceOnly": True,
        "independentReview": False,
        "reviewedBy": "local-engineering-pack",
        "reviewedAt": "2026-11-23",
        "scoring": {"correct": 100, "incorrect": 0},
        "items": [item(verses, **entry) for entry in ITEMS],
    }
    return finalize(pack)


def main() -> None:
    OUTPUT.write_text(json.dumps(build(), indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    print(f"wrote {OUTPUT}")


if __name__ == "__main__":
    main()
