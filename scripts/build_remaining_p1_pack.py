"""Build the remaining local P1 modes from the supplied KJV markdown.

Detective, friend challenges, live quizzes, family profiles, voice, AI, and
payouts are not in this pack. Every quotation is checked against the source.
"""

from __future__ import annotations

import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "scripts"))

from kjv_md import parse_kjv_markdown, unique_span  # noqa: E402

SOURCE = ROOT / "research" / "content" / "source" / "bible-kjv-full.md"
OUTPUT = ROOT / "apps" / "mobile" / "assets" / "packs" / "remaining_p1_v1.json"
BOOK_IDS = {
    "Genesis": "GEN",
    "Ruth": "RUT",
    "Psalm": "PSA",
    "Daniel": "DAN",
    "Jonah": "JON",
    "Matthew": "MAT",
    "John": "JHN",
}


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


def choose(item_id: str, prompt: str, options: list[str], answer: str, note: str, evidence: list[dict], **extra) -> dict:
    if answer not in options or len(set(options)) != len(options):
        raise SystemExit(f"{item_id} has a bad option list")
    return {
        "id": item_id,
        "prompt": prompt,
        "options": options,
        "answer": answer,
        "note": note,
        "evidence": evidence,
        "withdrawn": extra.get("withdrawn", False),
        "withdrawnReason": extra.get("withdrawn_reason"),
    }


def build() -> dict:
    verses = parse_kjv_markdown(SOURCE)
    gen11 = cite(verses, "Genesis", 1, 1, "the heaven and the earth")
    wept = cite(verses, "John", 11, 35, "Jesus wept")
    sold = cite(verses, "Genesis", 37, 28, "sold Joseph to the Ishmeelites")
    ruler = cite(verses, "Genesis", 41, 41, "set thee over all the land of Egypt")
    apostles = cite(verses, "Matthew", 10, 2, "Simon")
    amraphel = cite(verses, "Genesis", 14, 1, "Amraphel")
    ruth = cite(verses, "Ruth", 1, 16, "Ruth")
    shepherd = cite(verses, "Psalm", 23, 1, "I shall not want")
    jonah = cite(verses, "Jonah", 1, 17, "a great fish to swallow up Jonah")
    return {
        "packId": "remaining-p1",
        "revision": 1,
        "translationId": "kjv-pce-source-v1",
        "editionLabel": "King James Bible, Pure Cambridge Edition (supplied source)",
        "rightsStatus": "unresolved-not-for-public-distribution",
        "practiceOnly": True,
        "independentReview": False,
        "scoring": {"correct": 100, "incorrect": 0},
        "reviewedBy": "local-engineering-pack",
        "reviewedAt": "2026-11-23",
        "blocked": [
            {"id": "bible-detective", "reason": "Needs reviewed scene art."},
            {"id": "challenge-a-friend", "reason": "Needs another player and a server."},
            {"id": "live-quiz", "reason": "Needs a host, a room, and a server."},
            {"id": "family-mixed", "reason": "Needs parent-managed profiles."},
        ],
        "games": [
            {
                "id": "true-false",
                "title": "True, False, or Not Stated?",
                "kind": "choose",
                "roundSize": 3,
                "items": [
                    choose(
                        "tf-created",
                        "Using only Genesis 1:1, the claim is: God created the heaven and the earth.",
                        ["True", "False", "Not stated"],
                        "True",
                        "Genesis 1:1 says God created the heaven and the earth.",
                        [gen11],
                    ),
                    choose(
                        "tf-wept",
                        "Using only John 11:35, the claim is: Jesus wept.",
                        ["True", "False", "Not stated"],
                        "True",
                        "John 11:35 is the whole sentence: Jesus wept.",
                        [wept],
                    ),
                    choose(
                        "tf-sea",
                        "Using only Genesis 1:1, the claim is: God created the heaven and the sea.",
                        ["True", "False", "Not stated"],
                        "False",
                        "This verse says the heaven and the earth, not the sea.",
                        [gen11],
                    ),
                    choose(
                        "tf-sun",
                        "Using only Genesis 1:1, the claim is: the sun stood still.",
                        ["True", "False", "Not stated"],
                        "Not stated",
                        "Not stated means this verse does not say it. Genesis 1:1 does not mention the sun.",
                        [gen11],
                    ),
                    choose(
                        "tf-shepherd-dispute",
                        "Using only Psalm 23:1, the claim is: David is my shepherd.",
                        ["True", "False", "Not stated"],
                        "False",
                        "The line names David in the title and the LORD as the shepherd, so the claim is disputable.",
                        [shepherd],
                        withdrawn=True,
                        withdrawn_reason="The title names David and the next clause names the LORD, so the claim is disputable.",
                    ),
                ],
            },
            {
                "id": "odd-one-out",
                "title": "Bible Odd One Out",
                "kind": "choose",
                "roundSize": 1,
                "items": [
                    choose(
                        "odd-amraphel",
                        "Who is not named in Matthew 10:2?",
                        ["Simon", "Andrew", "James", "Amraphel"],
                        "Amraphel",
                        "Simon, Andrew, and James are named in Matthew 10:2. Amraphel is a king in Genesis 14:1.",
                        [apostles, amraphel],
                    ),
                ],
            },
            {
                "id": "before-after",
                "title": "Before or After?",
                "kind": "choose",
                "roundSize": 1,
                "items": [
                    choose(
                        "order-joseph",
                        "In Genesis, which does the book tell first?",
                        ["Joseph is sold to the Ishmeelites", "Pharaoh sets Joseph over all the land of Egypt"],
                        "Joseph is sold to the Ishmeelites",
                        "Genesis tells the sale in chapter 37 and Pharaoh's words in chapter 41. This uses book order, not a date.",
                        [sold, ruler],
                    ),
                ],
            },
            {
                "id": "missing-name",
                "title": "Missing Name",
                "kind": "choose",
                "roundSize": 1,
                "items": [
                    choose(
                        "name-ruth",
                        "And ____ said, Intreat me not to leave thee.",
                        ["Ruth", "Orpah", "Naomi", "Boaz"],
                        "Ruth",
                        "Ruth 1:16 says And Ruth said.",
                        [ruth],
                    ),
                ],
            },
            {
                "id": "verse-repair",
                "title": "Verse Repair",
                "kind": "choose",
                "roundSize": 1,
                "items": [
                    choose(
                        "repair-earth",
                        "The line was changed to sky. Which word is in Genesis 1:1 instead?",
                        ["earth", "sea", "moon", "stars"],
                        "earth",
                        "Genesis 1:1 says the heaven and the earth.",
                        [gen11],
                    ),
                ],
            },
            {
                "id": "what-happens-next",
                "title": "What Happens Next?",
                "kind": "choose",
                "roundSize": 1,
                "items": [
                    choose(
                        "next-joseph",
                        "Genesis has told that Joseph was sold to the Ishmeelites. Which does the same book tell later?",
                        [
                            "Pharaoh sets Joseph over all the land of Egypt",
                            "Joseph becomes Pharaoh",
                            "The pit is never mentioned",
                            "Genesis ends at the sale",
                        ],
                        "Pharaoh sets Joseph over all the land of Egypt",
                        "Genesis 41:41 comes after Genesis 37:28. Pharaoh sets Joseph over Egypt. Joseph does not become Pharaoh.",
                        [sold, ruler],
                    ),
                ],
            },
            {
                "id": "build-the-timeline",
                "title": "Build the Timeline",
                "kind": "order",
                "roundSize": 1,
                "items": [
                    {
                        "id": "timeline-genesis",
                        "prompt": "Put these in the order Genesis tells them.",
                        "options": [
                            "God created the heaven and the earth",
                            "Joseph is sold to the Ishmeelites",
                            "Pharaoh sets Joseph over all the land of Egypt",
                        ],
                        "answer": [
                            "God created the heaven and the earth",
                            "Joseph is sold to the Ishmeelites",
                            "Pharaoh sets Joseph over all the land of Egypt",
                        ],
                        "note": "The order is Genesis 1, then chapter 37, then chapter 41. This is book order, not a calendar date.",
                        "evidence": [gen11, sold, ruler],
                        "withdrawn": False,
                        "withdrawnReason": None,
                    }
                ],
            },
            {
                "id": "spot-invented",
                "title": "Spot the Invented Detail",
                "kind": "choose",
                "roundSize": 1,
                "items": [
                    choose(
                        "invented-sun",
                        "Genesis 1:1 is on screen. Which detail is not in that verse?",
                        ["In the beginning", "the heaven and the earth", "the sun stood still", "God created"],
                        "the sun stood still",
                        "Genesis 1:1 does not mention the sun. The other words are in the verse.",
                        [gen11],
                    ),
                ],
            },
            {
                "id": "word-guess",
                "title": "Bible Word Guess",
                "kind": "type",
                "roundSize": 1,
                "items": [
                    {
                        "id": "guess-want",
                        "prompt": "I shall not ____.",
                        "answer": "want",
                        "aliases": [],
                        "note": "Psalm 23:1 says I shall not want.",
                        "evidence": [shepherd],
                        "withdrawn": False,
                        "withdrawnReason": None,
                    }
                ],
            },
            {
                "id": "name-unscrambler",
                "title": "Name Unscrambler",
                "kind": "spell",
                "roundSize": 1,
                "items": [
                    {
                        "id": "spell-jonah",
                        "prompt": "Spell the name of the person a great fish swallows.",
                        "answer": "Jonah",
                        "note": "Jonah 1:17 names Jonah.",
                        "evidence": [jonah],
                        "withdrawn": False,
                        "withdrawnReason": None,
                    }
                ],
            },
            {
                "id": "word-search",
                "title": "Bible Word Search",
                "kind": "grid",
                "roundSize": 1,
                "items": [
                    {
                        "id": "grid-ruth",
                        "prompt": "Find RUTH. Move across, down, or on a diagonal.",
                        "answer": "RUTH",
                        "grid": [
                            "RUTHX",
                            "ABCDE",
                            "FGIMN",
                            "LOPQS",
                            "VWYZA",
                        ],
                        "note": "Ruth 1:16 names Ruth.",
                        "evidence": [ruth],
                        "withdrawn": False,
                        "withdrawnReason": None,
                    }
                ],
            },
            {
                "id": "charades",
                "title": "Bible Charades",
                "kind": "act",
                "roundSize": 2,
                "items": [
                    {
                        "id": "act-jonah",
                        "prompt": "A great fish swallows Jonah.",
                        "note": "Untimed. No camera. The room decides. Jonah 1:17 is the passage.",
                        "evidence": [jonah],
                        "withdrawn": False,
                        "withdrawnReason": None,
                    },
                    {
                        "id": "act-create",
                        "prompt": "God creates the heaven and the earth.",
                        "note": "Untimed. No camera. Genesis 1:1 is the passage.",
                        "evidence": [gen11],
                        "withdrawn": False,
                        "withdrawnReason": None,
                    },
                    {
                        "id": "act-ruth",
                        "prompt": "Ruth asks to go where someone else goes.",
                        "note": "Untimed. No camera. Ruth 1:16 is the passage.",
                        "evidence": [ruth],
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
