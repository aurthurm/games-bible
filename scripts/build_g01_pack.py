"""Build the local Finish the Verse pack from the supplied KJV markdown.

Verse text is copied exactly. Distractors are rejected when they already
occur as whole words in that verse. One item is marked withdrawn so the
app can prove unpublished items are never served.
"""

from __future__ import annotations

import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "scripts"))

from kjv_md import parse_kjv_markdown, unique_span  # noqa: E402

SOURCE = ROOT / "research" / "content" / "source" / "bible-kjv-full.md"
OUTPUT = (
    ROOT
    / "apps"
    / "mobile"
    / "assets"
    / "packs"
    / "finish_the_verse_v1.json"
)

BOOK_IDS = {
    "Genesis": "GEN",
    "Joshua": "JOS",
    "Psalm": "PSA",
    "Proverbs": "PRO",
    "Micah": "MIC",
    "Matthew": "MAT",
    "John": "JHN",
    "Philippians": "PHP",
}

WORD = __import__("re").compile(r"[A-Za-z']+")


def words(text: str) -> set[str]:
    return {match.group(0).casefold() for match in WORD.finditer(text)}


def blank(text: str, phrase: str, options: list[str], aliases: list[str] | None = None) -> dict:
    start, end = unique_span(text, phrase)
    if text[start:end] != phrase:
        raise ValueError(f"span mismatch for {phrase!r}")
    present = words(text)
    answer = phrase
    if options:
        if answer not in options:
            raise ValueError(f"{answer!r} missing from options")
        if len(options) != len(set(options)):
            raise ValueError(f"duplicate options for {answer!r}")
        if len(options) != 4:
            raise ValueError(f"{answer!r} needs 4 options")
        for option in options:
            if option != answer and option.casefold() in present:
                raise ValueError(f"distractor {option!r} already appears in the verse")
    return {
        "start": start,
        "end": end,
        "answer": answer,
        "aliases": aliases or [],
        "options": options,
    }


def item(
    *,
    item_id: str,
    book: str,
    chapter: int,
    verse: int,
    kind: str,
    blanks: list[dict],
    verses: dict,
    withdrawn: bool = False,
    withdrawn_reason: str | None = None,
    teaching: str | None = None,
) -> dict:
    text = verses[(book, chapter, verse)]
    line = (teaching or "").strip()
    if withdrawn:
        line = ""
    elif not line:
        raise SystemExit(f"{item_id} needs a teaching line")
    built = {
        "id": item_id,
        "reference": f"{book} {chapter}:{verse}",
        "verseId": f"kjv-pce-source-v1:{BOOK_IDS[book]}.{chapter}.{verse}",
        "book": book,
        "chapter": chapter,
        "verse": verse,
        "text": text,
        "kind": kind,
        "blanks": blanks,
    }
    if line:
        built["teaching"] = line
    built["withdrawn"] = withdrawn
    built["withdrawnReason"] = withdrawn_reason
    return built


def build() -> dict:
    verses = parse_kjv_markdown(SOURCE)

    def text_of(book: str, chapter: int, verse: int) -> str:
        return verses[(book, chapter, verse)]

    items = [
        item(
            item_id="jhn-3-16-begotten",
            book="John",
            chapter=3,
            verse=16,
            kind="select-one",
            verses=verses,
            blanks=[
                blank(
                    text_of("John", 3, 16),
                    "begotten",
                    ["begotten", "beloved", "righteous", "holy"],
                )
            ],
            teaching="This verse says God loved the world and gave his only begotten Son so that believers would not perish, but have everlasting life.",
        ),
        item(
            item_id="gen-1-1-created",
            book="Genesis",
            chapter=1,
            verse=1,
            kind="select-one",
            verses=verses,
            blanks=[
                blank(
                    text_of("Genesis", 1, 1),
                    "created",
                    ["created", "imagined", "copied", "borrowed"],
                )
            ],
            teaching="This verse says that in the beginning God created the heaven and the earth.",
        ),
        item(
            item_id="php-4-13-strengtheneth",
            book="Philippians",
            chapter=4,
            verse=13,
            kind="select-one",
            verses=verses,
            blanks=[
                blank(
                    text_of("Philippians", 4, 13),
                    "strengtheneth",
                    ["strengtheneth", "weakeneth", "forsaketh", "hideth"],
                )
            ],
            teaching="This verse says the speaker can do all things through Christ, who strengtheneth him.",
        ),
        item(
            item_id="pro-3-5-heart",
            book="Proverbs",
            chapter=3,
            verse=5,
            kind="select-one",
            verses=verses,
            blanks=[
                blank(
                    text_of("Proverbs", 3, 5),
                    "heart",
                    ["heart", "mind", "soul", "hands"],
                )
            ],
            teaching="This verse says to trust in the LORD with all the heart, and not to lean on one's own understanding.",
        ),
        item(
            item_id="jhn-14-6-way-truth",
            book="John",
            chapter=14,
            verse=6,
            kind="select-multiple",
            verses=verses,
            blanks=[
                blank(
                    text_of("John", 14, 6),
                    "way",
                    ["way", "door", "gate", "road"],
                ),
                blank(
                    text_of("John", 14, 6),
                    "truth",
                    ["truth", "light", "law", "hope"],
                ),
            ],
            teaching="This verse says Jesus is the way, the truth, and the life, and that no man comes to the Father but by him.",
        ),
        item(
            item_id="psa-23-1-shepherd-want",
            book="Psalm",
            chapter=23,
            verse=1,
            kind="select-multiple",
            verses=verses,
            blanks=[
                blank(
                    text_of("Psalm", 23, 1),
                    "shepherd",
                    ["shepherd", "king", "priest", "prophet"],
                ),
                blank(
                    text_of("Psalm", 23, 1),
                    "want",
                    ["want", "fear", "hunger", "wander"],
                ),
            ],
            teaching="This verse calls the LORD the speaker's shepherd and says the speaker shall not want.",
        ),
        item(
            item_id="mic-6-8-justly-mercy",
            book="Micah",
            chapter=6,
            verse=8,
            kind="select-multiple",
            verses=verses,
            blanks=[
                blank(
                    text_of("Micah", 6, 8),
                    "justly",
                    ["justly", "proudly", "loudly", "secretly"],
                ),
                blank(
                    text_of("Micah", 6, 8),
                    "mercy",
                    ["mercy", "gold", "power", "fame"],
                ),
            ],
            teaching="This verse says what the LORD requires: to do justly, to love mercy, and to walk humbly with thy God.",
        ),
        item(
            item_id="mat-5-14-light-city",
            book="Matthew",
            chapter=5,
            verse=14,
            kind="select-multiple",
            verses=verses,
            blanks=[
                blank(
                    text_of("Matthew", 5, 14),
                    "light",
                    ["light", "salt", "seed", "sword"],
                ),
                blank(
                    text_of("Matthew", 5, 14),
                    "city",
                    ["city", "river", "mountain", "garden"],
                ),
            ],
            teaching="This verse says the hearers are the light of the world, and that a city set on a hill cannot be hid.",
        ),
        item(
            item_id="jhn-3-16-only-begotten",
            book="John",
            chapter=3,
            verse=16,
            kind="typed-recall",
            verses=verses,
            blanks=[
                blank(
                    text_of("John", 3, 16),
                    "only begotten",
                    [],
                    ["only-begotten"],
                )
            ],
            teaching="This verse says God gave his only begotten Son so that whoever believes in him should have everlasting life.",
        ),
        item(
            item_id="php-4-13-type-strengtheneth",
            book="Philippians",
            chapter=4,
            verse=13,
            kind="typed-recall",
            verses=verses,
            blanks=[blank(text_of("Philippians", 4, 13), "strengtheneth", [])],
            teaching="This verse ties what the speaker can do to Christ, who strengtheneth him.",
        ),
        item(
            item_id="jos-1-9-dismayed",
            book="Joshua",
            chapter=1,
            verse=9,
            kind="typed-recall",
            verses=verses,
            blanks=[blank(text_of("Joshua", 1, 9), "dismayed", [])],
            teaching="This verse says to be strong and of a good courage, and not dismayed, because the LORD is with the hearer wherever he goes.",
        ),
        item(
            item_id="psa-119-105-lamp",
            book="Psalm",
            chapter=119,
            verse=105,
            kind="typed-recall",
            verses=verses,
            blanks=[blank(text_of("Psalm", 119, 105), "lamp", [])],
            teaching="This verse calls the word a lamp unto the feet and a light unto the path.",
        ),
        item(
            item_id="jhn-1-1-withdrawn",
            book="John",
            chapter=1,
            verse=1,
            kind="select-one",
            verses=verses,
            withdrawn=True,
            withdrawn_reason=(
                "Withdrawn before publication. This item is kept in the pack "
                "so the game can prove unpublished questions are never served."
            ),
            blanks=[
                blank(
                    text_of("John", 1, 1),
                    "beginning",
                    ["beginning", "ending", "middle", "evening"],
                )
            ],
        ),
    ]
    from john_gospel import finish_the_verse_items  # noqa: E402

    items.extend(finish_the_verse_items(verses))
    return {
        "packId": "finish-the-verse-starter",
        "revision": 1,
        "gameId": "g01-finish-the-verse",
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
        "reviewedAt": "2026-11-22",
        "scoring": {"correct": 100, "correctWithHint": 60, "incorrect": 0},
        "items": items,
    }


def main() -> None:
    pack = build()
    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    OUTPUT.write_text(json.dumps(pack, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    print(f"wrote {OUTPUT} ({len(pack['items'])} items)")


if __name__ == "__main__":
    main()
