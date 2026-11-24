"""Build Find the Evidence from the supplied KJV markdown.

Each active claim has one supporting span. That span must occur once in the
correct verse and must not occur in either distractor. A vague claim that
more than one passage could support is stored withdrawn and is not dealt.
"""

from __future__ import annotations

import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "scripts"))

from kjv_md import parse_kjv_markdown  # noqa: E402

SOURCE = ROOT / "research" / "content" / "source" / "bible-kjv-full.md"
OUTPUT = ROOT / "apps" / "mobile" / "assets" / "packs" / "find_the_evidence_v1.json"
BOOK_IDS = {
    "Genesis": "GEN",
    "Exodus": "EXO",
    "Ruth": "RUT",
    "1 Samuel": "1SA",
    "Esther": "EST",
    "Daniel": "DAN",
    "Jonah": "JON",
    "Matthew": "MAT",
    "Luke": "LUK",
    "John": "JHN",
    "Acts": "ACT",
    "Psalm": "PSA",
}


def passage(verses: dict, book: str, chapter: int, verse: int, span: str | None = None) -> dict:
    text = verses[(book, chapter, verse)]
    start = end = None
    if span is not None:
        found = text.find(span)
        if found < 0 or text.find(span, found + 1) >= 0:
            raise SystemExit(f"{span!r} is not unique in {book} {chapter}:{verse}")
        start, end = found, found + len(span)
    return {
        "passageId": f"{BOOK_IDS[book]}.{chapter}.{verse}",
        "reference": f"{book} {chapter}:{verse}",
        "verseId": f"kjv-pce-source-v1:{BOOK_IDS[book]}.{chapter}.{verse}",
        "book": book,
        "chapter": chapter,
        "verse": verse,
        "text": text,
        "spanStart": start,
        "spanEnd": end,
    }


def item(
    verses: dict,
    *,
    item_id: str,
    claim: str,
    correct: tuple[str, int, int, str],
    distractors: list[tuple[str, int, int]],
    withdrawn: bool = False,
    withdrawn_reason: str | None = None,
    teaching: str | None = None,
) -> dict:
    correct_passage = passage(verses, correct[0], correct[1], correct[2], correct[3])
    others = [passage(verses, book, chapter, verse) for book, chapter, verse in distractors]
    if len(others) != 2:
        raise SystemExit(f"{item_id} needs two distractors")
    ids = [correct_passage["passageId"], *(entry["passageId"] for entry in others)]
    if len(set(ids)) != 3:
        raise SystemExit(f"{item_id} reuses a passage")
    span = correct[3]
    if not withdrawn:
        for entry in others:
            if span in entry["text"]:
                raise SystemExit(f"{item_id} distractor {entry['reference']} also contains {span!r}")
    line = (teaching or "").strip()
    if withdrawn:
        line = ""
    elif not line:
        raise SystemExit(f"{item_id} needs a teaching line")
    built = {
        "id": item_id,
        "claim": claim,
        "correctPassageId": correct_passage["passageId"],
        "passages": [correct_passage, *others],
    }
    if line:
        built["teaching"] = line
    built["withdrawn"] = withdrawn
    built["withdrawnReason"] = withdrawn_reason
    return built


def build() -> dict:
    verses = parse_kjv_markdown(SOURCE)
    from john_gospel import find_the_evidence_items  # noqa: E402

    items = [
        item(
            verses,
            item_id="evidence-joseph-sold",
            claim="Joseph was sold to the Ishmeelites.",
            correct=("Genesis", 37, 28, "sold Joseph to the Ishmeelites"),
            distractors=[("Genesis", 1, 1), ("John", 11, 35)],
            teaching="The supporting verse says Joseph was sold to the Ishmeelites and brought into Egypt.",
        ),
        item(
            verses,
            item_id="evidence-moses-water",
            claim="Moses was named because he was drawn out of the water.",
            correct=("Exodus", 2, 10, "I drew him out of the water"),
            distractors=[("Genesis", 1, 3), ("Psalm", 117, 1)],
            teaching="The supporting verse says she called him Moses because she drew him out of the water.",
        ),
        item(
            verses,
            item_id="evidence-david-stone",
            claim="A stone struck the Philistine in the forehead.",
            correct=("1 Samuel", 17, 49, "smote the Philistine in his forehead"),
            distractors=[("Ruth", 2, 2), ("Luke", 1, 31)],
            teaching="The supporting verse says David slung a stone and smote the Philistine in his forehead.",
        ),
        item(
            verses,
            item_id="evidence-ruth-people",
            claim="Ruth said that Naomi's people would be her people.",
            correct=("Ruth", 1, 16, "thy people [shall be] my people"),
            distractors=[("Esther", 4, 16), ("Daniel", 1, 6)],
            teaching="The supporting verse says Ruth told Naomi that Naomi's people would be her people.",
        ),
        item(
            verses,
            item_id="evidence-manger",
            claim="The child was laid in a manger.",
            correct=("Luke", 2, 7, "laid him in a manger"),
            distractors=[("Genesis", 6, 14), ("Acts", 9, 3)],
            teaching="The supporting verse says she laid her firstborn son in a manger because there was no room in the inn.",
        ),
        item(
            verses,
            item_id="evidence-lions",
            claim="Daniel was cast into a den of lions.",
            correct=("Daniel", 6, 16, "cast [him] into the den of lions"),
            distractors=[("Jonah", 1, 17), ("Matthew", 4, 18)],
            teaching="The supporting verse says they cast Daniel into the den of lions.",
        ),
        item(
            verses,
            item_id="evidence-ark-withdrawn",
            claim="Someone was associated with an ark.",
            correct=("Genesis", 7, 7, "into the ark"),
            distractors=[("Exodus", 2, 3), ("John", 11, 35)],
            withdrawn=True,
            withdrawn_reason=(
                "Withdrawn before publication. Noah enters an ark and the child "
                "is laid in an ark of bulrushes, so this claim is not a single passage."
            ),
        ),
    ]
    items.extend(find_the_evidence_items(verses))
    return {
        "packId": "find-the-evidence-starter",
        "revision": 1,
        "gameId": "g28-find-the-evidence",
        "engine": "evidence",
        "ruleVersion": 1,
        "translationId": "kjv-pce-source-v1",
        "editionLabel": "King James Bible, Pure Cambridge Edition (supplied source)",
        "rightsStatus": "unresolved-not-for-public-distribution",
        "language": "en",
        "offline": True,
        "practiceOnly": True,
        "independentReview": False,
        "explanationMode": False,
        "reviewedBy": "local-engineering-pack",
        "reviewedAt": "2026-11-22",
        "scoring": {"correct": 100, "incorrect": 0},
        "items": items,
    }


def main() -> None:
    pack = build()
    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    OUTPUT.write_text(json.dumps(pack, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    print(f"wrote {OUTPUT} ({len(pack['items'])} items)")


if __name__ == "__main__":
    main()
