"""Build the remaining local modes from the supplied KJV.

Open answers are marked for a separate word check. This pack does not grade them.
"""

from __future__ import annotations

import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "scripts"))

from kjv_md import parse_kjv_markdown  # noqa: E402

SOURCE = ROOT / "research" / "content" / "source" / "bible-kjv-full.md"
OUTPUT = ROOT / "apps" / "mobile" / "assets" / "packs" / "remaining_modes_v1.json"
BOOK_IDS = {"Jonah": "JON", "Ruth": "RUT", "Genesis": "GEN", "Acts": "ACT"}


def cite(verses: dict, book: str, chapter: int, verse: int) -> dict:
    text = verses[(book, chapter, verse)]
    return {
        "reference": f"{book} {chapter}:{verse}",
        "verseId": f"kjv-pce-source-v1:{BOOK_IDS[book]}.{chapter}.{verse}",
        "book": book,
        "chapter": chapter,
        "verse": verse,
        "text": text,
        "spanStart": None,
        "spanEnd": None,
    }


def build() -> dict:
    verses = parse_kjv_markdown(SOURCE)
    fish = cite(verses, "Jonah", 1, 17)
    died = cite(verses, "Ruth", 1, 3)
    goes = cite(verses, "Ruth", 1, 16)
    kissed = cite(verses, "Genesis", 45, 15)
    chains = cite(verses, "Acts", 12, 7)
    return {
        "packId": "remaining-modes",
        "revision": 1,
        "translationId": "kjv-pce-source-v1",
        "editionLabel": "King James Bible, Pure Cambridge Edition (supplied source)",
        "rightsStatus": "unresolved-not-for-public-distribution",
        "practiceOnly": True,
        "independentReview": False,
        "licensed": False,
        "publicRelease": False,
        "scoring": {"correct": 100, "incorrect": 0},
        "reviewedBy": "local-engineering-pack",
        "reviewedAt": "2026-11-23",
        "blocked": [],
        "games": [
            {
                "id": "explain-it-simply",
                "title": "Explain It Simply",
                "kind": "choose",
                "roundSize": 1,
                "items": [
                    {
                        "id": "explain-jonah",
                        "prompt": "Which point does Jonah 1:17 make? Your own explanation is not a new verse.",
                        "options": ["A great fish swallowed Jonah.", "Jonah preached from the ship.", "The fish was a boat."],
                        "answer": "A great fish swallowed Jonah.",
                        "note": "The choice is checked against Jonah 1:17. Your own words are checked only by the word check, against this supplied verse.",
                        "evidence": [fish],
                        "reflect": True,
                        "withdrawn": False,
                        "withdrawnReason": None,
                    }
                ],
            },
            {
                "id": "retell-the-story",
                "title": "Retell the Story",
                "kind": "order",
                "roundSize": 1,
                "items": [
                    {
                        "id": "retell-ruth-1",
                        "prompt": "Put these Ruth 1 events in the order the chapter tells them. A typed retelling is not graded by itself.",
                        "options": ["Naomi's husband died", "Ruth says she will go"],
                        "answer": ["Naomi's husband died", "Ruth says she will go"],
                        "note": "Ruth 1:3 comes before Ruth 1:16. The order is the score. Your own words are a separate check.",
                        "evidence": [died, goes],
                        "reflect": True,
                        "withdrawn": False,
                        "withdrawnReason": None,
                    }
                ],
            },
            {
                "id": "bible-analogy",
                "title": "Bible Analogy Challenge",
                "kind": "choose",
                "roundSize": 1,
                "items": [
                    {
                        "id": "analogy-meal",
                        "prompt": "This scene is made up: two neighbours share a meal after a long silence. Which reviewed story was it written to match?",
                        "options": ["Jonah and a great fish", "Joseph and his brothers", "The heaven and the earth"],
                        "answer": "Joseph and his brothers",
                        "note": "The made-up scene is not scripture. The match is Genesis 45:15. Another comparison is not scored.",
                        "evidence": [kissed],
                        "reflect": True,
                        "withdrawn": False,
                        "withdrawnReason": None,
                    }
                ],
            },
            {
                "id": "witness-interview",
                "title": "Witness Interview",
                "kind": "choose",
                "roundSize": 1,
                "items": [
                    {
                        "id": "witness-chains",
                        "prompt": "A fictional witness is asked what Acts 12:7 says happened to the chains. The witness has no other lines.",
                        "options": ["His chains fell off from his hands.", "A lamp was lit in the yard.", "An olive tree stood by the gate."],
                        "answer": "His chains fell off from his hands.",
                        "note": "The witness does not speak generated scripture. The answer is the supplied verse.",
                        "evidence": [chains],
                        "reflect": False,
                        "withdrawn": False,
                        "withdrawnReason": None,
                    }
                ],
            },
        ],
    }


def main() -> None:
    OUTPUT.write_text(json.dumps(build(), indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    print(f"wrote {OUTPUT}")


if __name__ == "__main__":
    main()
