"""Build Bible Connections from the supplied KJV markdown.

Each active board has four groups of four words. Every word occurs once on
the board and once, as a whole word, in that group's evidence. A withdrawn
board is stored and is not dealt.
"""

from __future__ import annotations

import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "scripts"))

from kjv_md import parse_kjv_markdown, unique_span  # noqa: E402

SOURCE = ROOT / "research" / "content" / "source" / "bible-kjv-full.md"
OUTPUT = ROOT / "apps" / "mobile" / "assets" / "packs" / "bible_connections_v1.json"
BOOK_IDS = {
    "Genesis": "GEN",
    "Exodus": "EXO",
    "1 Chronicles": "1CH",
    "Ezekiel": "EZK",
    "Daniel": "DAN",
}


def passage(verses: dict, book: str, chapter: int, verse: int) -> dict:
    text = verses[(book, chapter, verse)]
    book_id = BOOK_IDS[book]
    return {
        "passageId": f"{book_id}.{chapter}.{verse}",
        "reference": f"{book} {chapter}:{verse}",
        "verseId": f"kjv-pce-source-v1:{book_id}.{chapter}.{verse}",
        "book": book,
        "chapter": chapter,
        "verse": verse,
        "text": text,
    }


def group(
    verses: dict,
    *,
    group_id: str,
    label: str,
    words: list[str],
    cites: list[tuple[str, int, int]],
) -> dict:
    if len(words) != 4 or len(set(words)) != 4:
        raise SystemExit(f"{group_id} needs four different words")
    evidence = [passage(verses, book, chapter, verse) for book, chapter, verse in cites]
    combined = "\n".join(entry["text"] for entry in evidence)
    for word in words:
        unique_span(combined, word)
    return {"id": group_id, "label": label, "words": words, "evidence": evidence}


def board(
    verses: dict,
    *,
    board_id: str,
    title: str,
    groups: list[dict],
    withdrawn: bool = False,
    withdrawn_reason: str | None = None,
) -> dict:
    if len(groups) != 4:
        raise SystemExit(f"{board_id} needs four groups")
    words = [word for entry in groups for word in entry["words"]]
    if len(words) != len(set(words)):
        raise SystemExit(f"{board_id} repeats a word")
    if withdrawn and not withdrawn_reason:
        raise SystemExit(f"{board_id} needs a withdrawn reason")
    return {
        "id": board_id,
        "title": title,
        "groups": groups,
        "withdrawn": withdrawn,
        "withdrawnReason": withdrawn_reason,
    }


def build() -> dict:
    verses = parse_kjv_markdown(SOURCE)
    return {
        "packId": "bible-connections-starter",
        "revision": 1,
        "gameId": "g18-bible-connections",
        "engine": "grouping",
        "ruleVersion": 1,
        "translationId": "kjv-pce-source-v1",
        "editionLabel": "King James Bible, Pure Cambridge Edition (supplied source)",
        "rightsStatus": "unresolved-not-for-public-distribution",
        "language": "en",
        "offline": True,
        "practiceOnly": True,
        "independentReview": False,
        "explicitCategories": True,
        "reviewedBy": "local-engineering-pack",
        "reviewedAt": "2026-11-23",
        "scoring": {"correct": 100, "incorrect": 0},
        "items": [
            board(
                verses,
                board_id="connections-names",
                title="Four named sets",
                groups=[
                    group(
                        verses,
                        group_id="rivers",
                        label="The four rivers from Eden",
                        words=["Pison", "Gihon", "Hiddekel", "Euphrates"],
                        cites=[("Genesis", 2, 11), ("Genesis", 2, 13), ("Genesis", 2, 14)],
                    ),
                    group(
                        verses,
                        group_id="faces",
                        label="The four faces in Ezekiel",
                        words=["man", "lion", "ox", "eagle"],
                        cites=[("Ezekiel", 1, 10)],
                    ),
                    group(
                        verses,
                        group_id="judah",
                        label="Named together from Judah",
                        words=["Daniel", "Hananiah", "Mishael", "Azariah"],
                        cites=[("Daniel", 1, 6)],
                    ),
                    group(
                        verses,
                        group_id="noah",
                        label="Named together with Noah",
                        words=["Noah", "Shem", "Ham", "Japheth"],
                        cites=[("1 Chronicles", 1, 4)],
                    ),
                ],
            ),
            board(
                verses,
                board_id="connections-kings",
                title="Four more named sets",
                groups=[
                    group(
                        verses,
                        group_id="kings",
                        label="The four kings in Genesis 14",
                        words=["Amraphel", "Arioch", "Chedorlaomer", "Tidal"],
                        cites=[("Genesis", 14, 1)],
                    ),
                    group(
                        verses,
                        group_id="ham",
                        label="The sons of Ham",
                        words=["Cush", "Mizraim", "Put", "Canaan"],
                        cites=[("1 Chronicles", 1, 8)],
                    ),
                    group(
                        verses,
                        group_id="reuben",
                        label="The sons of Reuben",
                        words=["Hanoch", "Pallu", "Hezron", "Carmi"],
                        cites=[("Exodus", 6, 14)],
                    ),
                    group(
                        verses,
                        group_id="given-names",
                        label="Names given in Babylon",
                        words=["Belteshazzar", "Shadrach", "Meshach", "Abednego"],
                        cites=[("Daniel", 1, 7)],
                    ),
                ],
            ),
            board(
                verses,
                board_id="connections-duplicate-kings",
                title="Repeated kings",
                withdrawn=True,
                withdrawn_reason="The same four kings are already an active board.",
                groups=[
                    group(
                        verses,
                        group_id="kings-again",
                        label="The four kings in Genesis 14",
                        words=["Amraphel", "Arioch", "Chedorlaomer", "Tidal"],
                        cites=[("Genesis", 14, 1)],
                    ),
                    group(
                        verses,
                        group_id="ham-again",
                        label="The sons of Ham",
                        words=["Cush", "Mizraim", "Put", "Canaan"],
                        cites=[("1 Chronicles", 1, 8)],
                    ),
                    group(
                        verses,
                        group_id="reuben-again",
                        label="The sons of Reuben",
                        words=["Hanoch", "Pallu", "Hezron", "Carmi"],
                        cites=[("Exodus", 6, 14)],
                    ),
                    group(
                        verses,
                        group_id="given-again",
                        label="Names given in Babylon",
                        words=["Belteshazzar", "Shadrach", "Meshach", "Abednego"],
                        cites=[("Daniel", 1, 7)],
                    ),
                ],
            ),
        ],
    }


def main() -> None:
    pack = build()
    OUTPUT.write_text(json.dumps(pack, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    print(f"wrote {OUTPUT}")


if __name__ == "__main__":
    main()
