"""Build the Verse Scramble pack from the supplied KJV markdown.

Word tiles keep original case and punctuation. A verse longer than 11 words
is cut into phrase tiles so the board stays usable. Joining the tiles with
single spaces must reproduce the verse exactly.
"""

from __future__ import annotations

import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "scripts"))

from kjv_md import parse_kjv_markdown  # noqa: E402

SOURCE = ROOT / "research" / "content" / "source" / "bible-kjv-full.md"
OUTPUT = ROOT / "apps" / "mobile" / "assets" / "packs" / "verse_scramble_v1.json"
BOOK_IDS = {
    "Genesis": "GEN",
    "Psalm": "PSA",
    "Matthew": "MAT",
    "John": "JHN",
}
WORD_LIMIT = 11


def tiles_for(text: str) -> tuple[str, list[str]]:
    words = text.split(" ")
    if any(word == "" for word in words):
        raise SystemExit(f"unexpected spacing in {text!r}")
    if len(words) <= WORD_LIMIT:
        chunks = words
        kind = "word"
    else:
        chunks = [" ".join(words[index : index + 4]) for index in range(0, len(words), 4)]
        kind = "phrase"
    if " ".join(chunks) != text:
        raise SystemExit("tiles do not rebuild the verse")
    return kind, chunks


def item(
    verses: dict,
    *,
    item_id: str,
    book: str,
    chapter: int,
    verse: int,
    withdrawn: bool = False,
    withdrawn_reason: str | None = None,
    teaching: str | None = None,
) -> dict:
    text = verses[(book, chapter, verse)]
    kind, chunks = tiles_for(text)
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
        "tileKind": kind,
        "tokens": [
            {"id": f"{item_id}-{index}", "text": chunk} for index, chunk in enumerate(chunks)
        ],
    }
    if line:
        built["teaching"] = line
    built["withdrawn"] = withdrawn
    built["withdrawnReason"] = withdrawn_reason
    return built


def build() -> dict:
    verses = parse_kjv_markdown(SOURCE)
    from john_gospel import verse_scramble_items  # noqa: E402

    items = [
        item(
            verses,
            item_id="scramble-gen-1-1",
            book="Genesis",
            chapter=1,
            verse=1,
            teaching="This verse says that in the beginning God created the heaven and the earth.",
        ),
        item(
            verses,
            item_id="scramble-gen-1-3",
            book="Genesis",
            chapter=1,
            verse=3,
            teaching="This verse says God said, Let there be light, and there was light.",
        ),
        item(
            verses,
            item_id="scramble-jhn-11-35",
            book="John",
            chapter=11,
            verse=35,
            teaching="This verse says that Jesus wept.",
        ),
        item(
            verses,
            item_id="scramble-psa-117-1",
            book="Psalm",
            chapter=117,
            verse=1,
            teaching="This verse calls all nations and all people to praise the LORD.",
        ),
        item(
            verses,
            item_id="scramble-mat-5-14",
            book="Matthew",
            chapter=5,
            verse=14,
            teaching="This verse says the hearers are the light of the world, and that a city set on a hill cannot be hid.",
        ),
        item(
            verses,
            item_id="scramble-jhn-14-6",
            book="John",
            chapter=14,
            verse=6,
            teaching="This verse says Jesus is the way, the truth, and the life, and that no man comes to the Father but by him.",
        ),
        item(
            verses,
            item_id="scramble-psa-23-1-withdrawn",
            book="Psalm",
            chapter=23,
            verse=1,
            withdrawn=True,
            withdrawn_reason="Withdrawn before publication so an unpublished scramble is never dealt.",
        ),
    ]
    items.extend(verse_scramble_items(verses))
    return {
        "packId": "verse-scramble-starter",
        "revision": 1,
        "gameId": "g11-verse-scramble",
        "engine": "ordering",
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
