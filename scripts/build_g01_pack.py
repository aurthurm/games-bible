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

from pack_common import BOOK_IDS, finalize  # noqa: E402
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
    difficulty: int | None = None,
) -> dict:
    if difficulty is not None and (isinstance(difficulty, bool) or difficulty not in (1, 2, 3)):
        raise SystemExit(f"{item_id} difficulty must be 1, 2 or 3")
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
    if difficulty is not None:
        built["difficulty"] = difficulty
    built["withdrawn"] = withdrawn
    built["withdrawnReason"] = withdrawn_reason
    return built


# (id, book, chapter, verse, kind, difficulty, [(phrase, options)], teaching)
# Options are empty for typed recall. Verse text always comes from the source.
OLD_TESTAMENT_SPECS = [
    ("psa-46-10-still", "Psalm", 46, 10, "select-one", 1,
     [("still", ["still", "quiet", "silent", "patient"])],
     "This verse tells the hearer to be still and know that the speaker is God."),
    ("psa-119-11-hid", "Psalm", 119, 11, "select-one", 2,
     [("hid", ["hid", "found", "wrote", "sung"])],
     "This verse says the speaker has hid God's word in his heart so that he might not sin against God."),
    ("psa-51-10-clean", "Psalm", 51, 10, "typed-recall", 2,
     [("clean", [])],
     "This verse is a prayer for God to create a clean heart and renew a right spirit within the speaker."),
    ("pro-3-6-acknowledge", "Proverbs", 3, 6, "select-one", 2,
     [("acknowledge", ["acknowledge", "forget", "deny", "question"])],
     "This verse says that if the hearer acknowledges God in all his ways, God shall direct his paths."),
    ("pro-15-1-soft-wrath", "Proverbs", 15, 1, "select-multiple", 2,
     [("soft", ["soft", "loud", "harsh", "quick"]),
      ("wrath", ["wrath", "sorrow", "pride", "envy"])],
     "This verse says a soft answer turns away wrath, while grievous words stir up anger."),
    ("pro-22-6-train-up", "Proverbs", 22, 6, "typed-recall", 3,
     [("Train up", [])],
     "This verse says to train up a child in the way he should go, and that when he is old he will not depart from it."),
    ("isa-40-31-renew-eagles", "Isaiah", 40, 31, "select-multiple", 3,
     [("renew", ["renew", "restore", "lose", "hide"]),
      ("eagles", ["eagles", "doves", "sparrows", "ravens"])],
     "This verse says those who wait upon the LORD shall renew their strength and mount up with wings as eagles."),
    ("isa-41-10-uphold", "Isaiah", 41, 10, "select-one", 3,
     [("uphold", ["uphold", "deliver", "carry", "shelter"])],
     "This verse tells the hearer not to fear, because God is with him, will strengthen him, and will uphold him with the right hand of his righteousness."),
    ("isa-53-6-sheep", "Isaiah", 53, 6, "select-one", 2,
     [("sheep", ["sheep", "goats", "oxen", "lambs"])],
     "This verse says all of us like sheep have gone astray, and that the LORD has laid the iniquity of us all on him."),
    ("jer-29-11-peace", "Jeremiah", 29, 11, "select-one", 2,
     [("peace", ["peace", "joy", "wealth", "glory"])],
     "This verse says the LORD knows the thoughts he thinks toward his people, thoughts of peace and not of evil, to give them an expected end."),
    ("jer-33-3-call-mighty", "Jeremiah", 33, 3, "select-multiple", 3,
     [("Call", ["Call", "Write", "Look", "Listen"]),
      ("mighty", ["mighty", "hidden", "ancient", "secret"])],
     "This verse says the LORD invites the hearer to call, and promises to answer and show great and mighty things he knows not."),
    ("jos-24-15-choose", "Joshua", 24, 15, "typed-recall", 3,
     [("choose", [])],
     "This verse tells the hearers to choose this day whom they will serve, and Joshua says that he and his house will serve the LORD."),
    ("deu-6-5-might", "Deuteronomy", 6, 5, "select-one", 3,
     [("might", ["might", "wealth", "wisdom", "courage"])],
     "This verse says to love the LORD thy God with all thine heart, with all thy soul, and with all thy might."),
    ("ecc-3-1-season", "Ecclesiastes", 3, 1, "select-one", 1,
     [("season", ["season", "harvest", "journey", "feast"])],
     "This verse says that to every thing there is a season, and a time to every purpose under the heaven."),
    ("ecc-12-13-fear", "Ecclesiastes", 12, 13, "select-one", 3,
     [("Fear", ["Fear", "Love", "Praise", "Trust"])],
     "This verse gives the conclusion of the whole matter: fear God and keep his commandments, for this is the whole duty of man."),
    ("lam-3-23-morning-faithfulness", "Lamentations", 3, 23, "select-multiple", 1,
     [("morning", ["morning", "evening", "sabbath", "harvest"]),
      ("faithfulness", ["faithfulness", "anger", "wisdom", "patience"])],
     "This verse says that God's mercies are new every morning, and calls his faithfulness great."),
    ("hab-2-4-faith", "Habakkuk", 2, 4, "select-one", 2,
     [("faith", ["faith", "works", "wealth", "zeal"])],
     "This verse says the just shall live by his faith, in contrast to the soul that is lifted up and not upright."),
    ("mal-3-10-tithes", "Malachi", 3, 10, "select-one", 3,
     [("tithes", ["tithes", "firstfruits", "sacrifices", "gifts"])],
     "This verse tells the hearers to bring all the tithes into the storehouse, and promises that the LORD will open the windows of heaven and pour out a blessing."),
    ("gen-12-2-blessing", "Genesis", 12, 2, "select-one", 2,
     [("blessing", ["blessing", "curse", "warning", "burden"])],
     "This verse records God's promise to make of Abram a great nation, to bless him, to make his name great, and to make him a blessing."),
    ("exo-14-14-fight", "Exodus", 14, 14, "select-one", 1,
     [("fight", ["fight", "pray", "plead", "labour"])],
     "This verse says the LORD shall fight for his people while they hold their peace."),
    ("exo-20-12-honour", "Exodus", 20, 12, "typed-recall", 2,
     [("Honour", [])],
     "This verse commands the hearer to honour his father and his mother, so that his days may be long upon the land."),
    ("joel-2-28-visions", "Joel", 2, 28, "select-one", 3,
     [("visions", ["visions", "songs", "riddles", "proverbs"])],
     "This verse says God will pour out his spirit upon all flesh, and that young men shall see visions."),
    ("zep-3-17-mighty", "Zephaniah", 3, 17, "select-one", 3,
     [("mighty", ["mighty", "gentle", "patient", "faithful"])],
     "This verse says the LORD thy God in the midst of his people is mighty, and that he will save and rejoice over them."),
    ("1sa-16-7-outward-appearance", "1 Samuel", 16, 7, "typed-recall", 3,
     [("outward appearance", [])],
     "This verse says man looks on the outward appearance, but the LORD looks on the heart."),
    ("amo-5-24-righteousness", "Amos", 5, 24, "select-one", 2,
     [("righteousness", ["righteousness", "kindness", "wisdom", "worship"])],
     "This verse says to let judgment run down as waters, and righteousness as a mighty stream."),
    ("hos-6-6-mercy", "Hosea", 6, 6, "select-one", 2,
     [("mercy", ["mercy", "fasting", "tribute", "silver"])],
     "This verse says God desired mercy and not sacrifice, and the knowledge of God more than burnt offerings."),
    ("job-19-25-redeemer", "Job", 19, 25, "select-one", 2,
     [("redeemer", ["redeemer", "shepherd", "teacher", "deliverer"])],
     "This verse says Job knows that his redeemer liveth and shall stand at the latter day upon the earth."),
    ("rut-1-16-whither", "Ruth", 1, 16, "typed-recall", 3,
     [("whither thou goest", [])],
     "This verse is Ruth's pledge to Naomi: she will go where Naomi goes, lodge where she lodges, and take Naomi's people and God as her own."),
]


def old_testament_items(verses: dict) -> list[dict]:
    built = []
    for item_id, book, chapter, verse, kind, difficulty, blanks, teaching in OLD_TESTAMENT_SPECS:
        text = verses[(book, chapter, verse)]
        built.append(
            item(
                item_id=item_id,
                book=book,
                chapter=chapter,
                verse=verse,
                kind=kind,
                difficulty=difficulty,
                verses=verses,
                blanks=[blank(text, phrase, options) for phrase, options in blanks],
                teaching=teaching,
            )
        )
    return built


def build() -> dict:
    verses = parse_kjv_markdown(SOURCE)

    def text_of(book: str, chapter: int, verse: int) -> str:
        return verses[(book, chapter, verse)]

    items = [
        item(
            item_id="jhn-3-16-begotten",
            difficulty=1,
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
            difficulty=1,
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
            difficulty=1,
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
            difficulty=1,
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
            difficulty=2,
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
            difficulty=2,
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
            difficulty=2,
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
            difficulty=2,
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
            difficulty=3,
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
            item_id="php-4-13-type-all-things",
            difficulty=3,
            book="Philippians",
            chapter=4,
            verse=13,
            kind="typed-recall",
            verses=verses,
            blanks=[blank(text_of("Philippians", 4, 13), "all things", [])],
            teaching="This verse says the speaker can do all things through Christ, who strengtheneth him.",
        ),
        item(
            item_id="jos-1-9-dismayed",
            difficulty=3,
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
            difficulty=2,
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
            difficulty=1,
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
    items.extend(old_testament_items(verses))
    return {
        "packId": "finish-the-verse-starter",
        "revision": 1,
        "gameId": "g01-finish-the-verse",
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
