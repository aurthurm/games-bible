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

from pack_common import BOOK_IDS, finalize  # noqa: E402
from kjv_md import parse_kjv_markdown  # noqa: E402

SOURCE = ROOT / "research" / "content" / "source" / "bible-kjv-full.md"
OUTPUT = ROOT / "apps" / "mobile" / "assets" / "packs" / "verse_scramble_v1.json"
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
    difficulty: int | None = None,
) -> dict:
    if difficulty is not None and (isinstance(difficulty, bool) or difficulty not in (1, 2, 3)):
        raise SystemExit(f"{item_id} difficulty must be 1, 2 or 3")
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
    if difficulty is not None:
        built["difficulty"] = difficulty
    built["withdrawn"] = withdrawn
    built["withdrawnReason"] = withdrawn_reason
    return built


# (id, book, chapter, verse, difficulty, teaching). Difficulty follows length:
# up to 10 words is 1, up to 16 is 2, longer is 3.
OLD_TESTAMENT_SPECS = [
    ("scramble-psa-56-3", "Psalm", 56, 3, 1,
     "This verse says that when the speaker is afraid, he will trust in God."),
    ("scramble-psa-119-11", "Psalm", 119, 11, 2,
     "This verse says the speaker has hid God's word in his heart so that he might not sin against God."),
    ("scramble-psa-51-10", "Psalm", 51, 10, 2,
     "This verse is a prayer for God to create a clean heart and renew a right spirit within the speaker."),
    ("scramble-psa-37-4", "Psalm", 37, 4, 2,
     "This verse says that whoever delights in the LORD shall be given the desires of his heart."),
    ("scramble-psa-150-6", "Psalm", 150, 6, 2,
     "This verse calls everything that has breath to praise the LORD."),
    ("scramble-pro-3-6", "Proverbs", 3, 6, 2,
     "This verse says that if the hearer acknowledges God in all his ways, God shall direct his paths."),
    ("scramble-pro-15-1", "Proverbs", 15, 1, 2,
     "This verse says a soft answer turns away wrath, while grievous words stir up anger."),
    ("scramble-pro-22-6", "Proverbs", 22, 6, 3,
     "This verse says to train up a child in the way he should go, and that when he is old he will not depart from it."),
    ("scramble-pro-17-17", "Proverbs", 17, 17, 2,
     "This verse says a friend loves at all times, and a brother is born for adversity."),
    ("scramble-pro-16-18", "Proverbs", 16, 18, 2,
     "This verse says pride goes before destruction and a haughty spirit before a fall."),
    ("scramble-pro-27-17", "Proverbs", 27, 17, 2,
     "This verse says that iron sharpens iron, and so a man sharpens the countenance of his friend."),
    ("scramble-isa-40-8", "Isaiah", 40, 8, 2,
     "This verse says the grass withers and the flower fades, but the word of our God shall stand for ever."),
    ("scramble-isa-55-8", "Isaiah", 55, 8, 2,
     "This verse says that God's thoughts are not our thoughts, and his ways are not our ways."),
    ("scramble-isa-12-3", "Isaiah", 12, 3, 2,
     "This verse says people shall draw water with joy out of the wells of salvation."),
    ("scramble-jer-33-3", "Jeremiah", 33, 3, 3,
     "This verse says the LORD invites the hearer to call, and promises to answer and show great and mighty things he knows not."),
    ("scramble-jer-17-7", "Jeremiah", 17, 7, 2,
     "This verse says the man who trusts in the LORD is blessed, and that the LORD is his hope."),
    ("scramble-deu-6-5", "Deuteronomy", 6, 5, 3,
     "This verse says to love the LORD thy God with all thine heart, with all thy soul, and with all thy might."),
    ("scramble-deu-6-4", "Deuteronomy", 6, 4, 1,
     "This verse tells Israel to hear that the LORD our God is one LORD."),
    ("scramble-exo-14-14", "Exodus", 14, 14, 2,
     "This verse says the LORD shall fight for his people while they hold their peace."),
    ("scramble-exo-20-3", "Exodus", 20, 3, 1,
     "This verse commands that the hearer shall have no other gods before the LORD."),
    ("scramble-amo-5-24", "Amos", 5, 24, 2,
     "This verse says to let judgment run down as waters, and righteousness as a mighty stream."),
    ("scramble-hos-6-6", "Hosea", 6, 6, 2,
     "This verse says God desired mercy and not sacrifice, and the knowledge of God more than burnt offerings."),
    ("scramble-hab-2-14", "Habakkuk", 2, 14, 3,
     "This verse says the earth shall be filled with the knowledge of the glory of the LORD, as the waters cover the sea."),
    ("scramble-lam-3-23", "Lamentations", 3, 23, 1,
     "This verse says that God's mercies are new every morning, and calls his faithfulness great."),
    ("scramble-ecc-3-1", "Ecclesiastes", 3, 1, 2,
     "This verse says that to every thing there is a season, and a time to every purpose under the heaven."),
    ("scramble-mal-3-6", "Malachi", 3, 6, 2,
     "This verse says the LORD does not change, and that is why the sons of Jacob are not consumed."),
    ("scramble-num-6-24", "Numbers", 6, 24, 1,
     "This verse is the first line of a blessing: the LORD bless thee, and keep thee."),
    ("scramble-job-19-25", "Job", 19, 25, 3,
     "This verse says Job knows that his redeemer liveth and shall stand at the latter day upon the earth."),
]


def old_testament_items(verses: dict) -> list[dict]:
    return [
        item(
            verses,
            item_id=item_id,
            book=book,
            chapter=chapter,
            verse=verse,
            difficulty=difficulty,
            teaching=teaching,
        )
        for item_id, book, chapter, verse, difficulty, teaching in OLD_TESTAMENT_SPECS
    ]


def build() -> dict:
    verses = parse_kjv_markdown(SOURCE)
    from john_gospel import verse_scramble_items  # noqa: E402

    items = [
        item(
            verses,
            item_id="scramble-gen-1-1",
            difficulty=1,
            book="Genesis",
            chapter=1,
            verse=1,
            teaching="This verse says that in the beginning God created the heaven and the earth.",
        ),
        item(
            verses,
            item_id="scramble-gen-1-3",
            difficulty=2,
            book="Genesis",
            chapter=1,
            verse=3,
            teaching="This verse says God said, Let there be light, and there was light.",
        ),
        item(
            verses,
            item_id="scramble-jhn-11-35",
            difficulty=1,
            book="John",
            chapter=11,
            verse=35,
            teaching="This verse says that Jesus wept.",
        ),
        item(
            verses,
            item_id="scramble-psa-117-1",
            difficulty=2,
            book="Psalm",
            chapter=117,
            verse=1,
            teaching="This verse calls all nations and all people to praise the LORD.",
        ),
        item(
            verses,
            item_id="scramble-mat-5-14",
            difficulty=3,
            book="Matthew",
            chapter=5,
            verse=14,
            teaching="This verse says the hearers are the light of the world, and that a city set on a hill cannot be hid.",
        ),
        item(
            verses,
            item_id="scramble-jhn-14-6",
            difficulty=3,
            book="John",
            chapter=14,
            verse=6,
            teaching="This verse says Jesus is the way, the truth, and the life, and that no man comes to the Father but by him.",
        ),
        item(
            verses,
            item_id="scramble-psa-23-1-withdrawn",
            difficulty=1,
            book="Psalm",
            chapter=23,
            verse=1,
            withdrawn=True,
            withdrawn_reason="Withdrawn before publication so an unpublished scramble is never dealt.",
        ),
    ]
    items.extend(verse_scramble_items(verses))
    items.extend(old_testament_items(verses))
    return {
        "packId": "verse-scramble-starter",
        "revision": 1,
        "gameId": "g11-verse-scramble",
        "engine": "ordering",
        "ruleVersion": 1,
        "translationId": "kjv-pce-source-v1",
        "editionLabel": "King James Bible, Pure Cambridge Edition (supplied source)",
        "rightsStatus": "public-domain",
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
    pack = finalize(build())
    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    OUTPUT.write_text(json.dumps(pack, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    print(f"wrote {OUTPUT} ({len(pack['items'])} items)")


if __name__ == "__main__":
    main()
