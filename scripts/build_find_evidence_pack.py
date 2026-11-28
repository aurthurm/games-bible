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

from pack_common import BOOK_IDS, finalize  # noqa: E402
from kjv_md import parse_kjv_markdown  # noqa: E402

SOURCE = ROOT / "research" / "content" / "source" / "bible-kjv-full.md"
OUTPUT = ROOT / "apps" / "mobile" / "assets" / "packs" / "find_the_evidence_v1.json"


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
    difficulty: int | None = None,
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
    if difficulty is not None:
        built["difficulty"] = difficulty
    built["withdrawn"] = withdrawn
    built["withdrawnReason"] = withdrawn_reason
    return built


ITEMS = [
    dict(
        item_id="evidence-joseph-sold",
        claim="Joseph was sold to the Ishmeelites for twenty pieces of silver.",
        correct=("Genesis", 37, 28, "sold Joseph to the Ishmeelites for twenty [pieces] of silver"),
        distractors=[("Genesis", 37, 24), ("Genesis", 37, 31)],
        teaching="The supporting verse says Joseph was lifted out of the pit and sold to the Ishmeelites for twenty pieces of silver, and brought into Egypt.",
        difficulty=2,
    ),
    dict(
        item_id="evidence-moses-water",
        claim="Moses was named because he was drawn out of the water.",
        correct=("Exodus", 2, 10, "I drew him out of the water"),
        distractors=[("Exodus", 2, 2), ("Exodus", 2, 5)],
        teaching="The supporting verse says she called him Moses because she drew him out of the water.",
        difficulty=1,
    ),
    dict(
        item_id="evidence-david-stone",
        claim="A stone struck the Philistine in the forehead.",
        correct=("1 Samuel", 17, 49, "smote the Philistine in his forehead"),
        distractors=[("1 Samuel", 17, 40), ("1 Samuel", 17, 51)],
        teaching="The supporting verse says David slung a stone and smote the Philistine in his forehead.",
        difficulty=1,
    ),
    dict(
        item_id="evidence-ruth-people",
        claim="Ruth said that Naomi's people would be her people.",
        correct=("Ruth", 1, 16, "thy people [shall be] my people"),
        distractors=[("Ruth", 1, 14), ("Ruth", 1, 17)],
        teaching="The supporting verse says Ruth told Naomi that Naomi's people would be her people.",
        difficulty=1,
    ),
    dict(
        item_id="evidence-manger",
        claim="The child was laid in a manger.",
        correct=("Luke", 2, 7, "laid him in a manger"),
        distractors=[("Luke", 2, 4), ("Matthew", 2, 11)],
        teaching="The supporting verse says she laid her firstborn son in a manger because there was no room in the inn.",
        difficulty=1,
    ),
    dict(
        item_id="evidence-lions",
        claim="Daniel was cast into a den of lions.",
        correct=("Daniel", 6, 16, "cast [him] into the den of lions"),
        distractors=[("Daniel", 3, 21), ("Daniel", 6, 10)],
        teaching="The supporting verse says they cast Daniel into the den of lions.",
        difficulty=1,
    ),
    dict(
        item_id="evidence-ark-withdrawn",
        claim="Someone was associated with an ark.",
        correct=("Genesis", 7, 7, "into the ark"),
        distractors=[("Exodus", 2, 3), ("Exodus", 25, 10)],
        withdrawn=True,
        withdrawn_reason=(
            "Withdrawn before publication. Noah enters an ark and the child "
            "is laid in an ark of bulrushes, so this claim is not a single passage."
        ),
        difficulty=1,
    ),
    dict(
        item_id="evidence-noah-gopher-wood",
        claim="Noah was told to make an ark of gopher wood.",
        correct=("Genesis", 6, 14, "an ark of gopher wood"),
        distractors=[("Genesis", 6, 19), ("Genesis", 8, 4)],
        teaching="The supporting verse is the instruction to make an ark of gopher wood and to pitch it within and without.",
        difficulty=1,
    ),
    dict(
        item_id="evidence-let-there-be-light",
        claim="God said, Let there be light, and there was light.",
        correct=("Genesis", 1, 3, "Let there be light: and there was light"),
        distractors=[("Genesis", 1, 9), ("Genesis", 1, 11)],
        teaching="The supporting verse records God saying Let there be light, and there was light.",
        difficulty=1,
    ),
    dict(
        item_id="evidence-abraham-leave-country",
        claim="The LORD told Abram to leave his country, his kindred and his father's house.",
        correct=("Genesis", 12, 1, "Get thee out of thy country, and from thy kindred, and from thy father’s house"),
        distractors=[("Genesis", 11, 31), ("Genesis", 13, 14)],
        teaching="The supporting verse is the LORD's word to Abram to get out of his country, from his kindred and from his father's house, to a land he would be shown.",
        difficulty=2,
    ),
    dict(
        item_id="evidence-jacob-ladder",
        claim="Jacob dreamed of a ladder with angels going up and down on it.",
        correct=("Genesis", 28, 12, "a ladder set up on the earth"),
        distractors=[("Genesis", 28, 18), ("Genesis", 32, 24)],
        teaching="The supporting verse says Jacob dreamed of a ladder set up on the earth, with its top reaching to heaven and the angels of God ascending and descending.",
        difficulty=2,
    ),
    dict(
        item_id="evidence-elijah-ravens",
        claim="Ravens brought bread and flesh to Elijah morning and evening.",
        correct=("1 Kings", 17, 6, "the ravens brought him bread and flesh in the morning"),
        distractors=[("1 Kings", 17, 9), ("1 Kings", 19, 6)],
        teaching="The supporting verse says the ravens brought Elijah bread and flesh in the morning and in the evening, and he drank from the brook.",
        difficulty=1,
    ),
    dict(
        item_id="evidence-jericho-wall",
        claim="The wall of the city fell down flat when the people shouted.",
        correct=("Joshua", 6, 20, "the wall fell down flat"),
        distractors=[("Joshua", 6, 1), ("Joshua", 6, 15)],
        teaching="The supporting verse says the people shouted with a great shout when the trumpets blew, and the wall fell down flat.",
        difficulty=1,
    ),
    dict(
        item_id="evidence-gideon-three-hundred",
        claim="The LORD said he would save Israel by the three hundred men that lapped.",
        correct=("Judges", 7, 7, "By the three hundred men that lapped will I save you"),
        distractors=[("Judges", 7, 3), ("Judges", 7, 16)],
        teaching="The supporting verse says the LORD told Gideon he would save Israel by the three hundred men that lapped.",
        difficulty=2,
    ),
    dict(
        item_id="evidence-samson-jawbone",
        claim="Samson slew a thousand men with the jawbone of an ass.",
        correct=("Judges", 15, 15, "slew a thousand men therewith"),
        distractors=[("Judges", 14, 19), ("Judges", 16, 3)],
        teaching="The supporting verse says he found a new jawbone of an ass and slew a thousand men with it.",
        difficulty=2,
    ),
    dict(
        item_id="evidence-hannah-asked-of-the-lord",
        claim="Hannah named her son Samuel because she had asked him of the LORD.",
        correct=("1 Samuel", 1, 20, "Because I have asked him of the LORD"),
        distractors=[("1 Samuel", 1, 11), ("1 Samuel", 2, 21)],
        teaching="The supporting verse says Hannah bore a son and called his name Samuel, saying she had asked him of the LORD.",
        difficulty=2,
    ),
    dict(
        item_id="evidence-solomon-understanding-heart",
        claim="Solomon asked the LORD for an understanding heart to judge his people.",
        correct=("1 Kings", 3, 9, "an understanding heart to judge thy people"),
        distractors=[("1 Kings", 3, 5), ("1 Kings", 4, 29)],
        teaching="The supporting verse is Solomon's prayer for an understanding heart to judge God's people and to discern between good and bad.",
        difficulty=2,
    ),
    dict(
        item_id="evidence-esther-three-day-fast",
        claim="Esther asked the Jews to fast for three days, night or day.",
        correct=("Esther", 4, 16, "neither eat nor drink three days, night or day"),
        distractors=[("Esther", 4, 3), ("Esther", 5, 1)],
        teaching="The supporting verse says Esther asked the Jews in Shushan to fast three days, night or day, before she went in to the king.",
        difficulty=2,
    ),
    dict(
        item_id="evidence-nehemiah-wall-finished",
        claim="The wall was finished in fifty and two days.",
        correct=("Nehemiah", 6, 15, "in fifty and two days"),
        distractors=[("Nehemiah", 2, 11), ("Nehemiah", 4, 6)],
        teaching="The supporting verse says the wall was finished on the twenty and fifth day of Elul, in fifty and two days.",
        difficulty=3,
    ),
    dict(
        item_id="evidence-job-three-friends",
        claim="Job's three friends came to mourn with him and to comfort him.",
        correct=("Job", 2, 11, "to mourn with him and to comfort him"),
        distractors=[("Job", 1, 2), ("Job", 2, 9)],
        teaching="The supporting verse says Eliphaz, Bildad and Zophar made an appointment together to come to mourn with Job and to comfort him.",
        difficulty=3,
    ),
    dict(
        item_id="evidence-psalm-lord-my-shepherd",
        claim="The LORD is my shepherd, so I shall not want.",
        correct=("Psalm", 23, 1, "The LORD [is] my shepherd; I shall not want"),
        distractors=[("Psalm", 24, 1), ("Psalm", 27, 1)],
        teaching="The supporting verse is the opening of the psalm: The LORD is my shepherd; I shall not want.",
        difficulty=1,
    ),
]

# Difficulty for the John claims, which come from john_gospel.
JOHN_DIFFICULTY = {
    "evidence-jhn-word-was-god": 1,
    "evidence-jhn-born-again": 2,
    "evidence-jhn-god-so-loved": 1,
    "evidence-jhn-five-husbands": 2,
    "evidence-jhn-never-hunger": 2,
    "evidence-jhn-spat-clay": 2,
    "evidence-jhn-jesus-wept": 1,
    "evidence-jhn-resurrection": 2,
    "evidence-jhn-new-commandment": 3,
    "evidence-jhn-way-truth-life": 1,
    "evidence-jhn-it-is-finished": 1,
    "evidence-jhn-my-lord": 2,
    "evidence-jhn-cana-wine": 2,
}


def build() -> dict:
    verses = parse_kjv_markdown(SOURCE)
    from john_gospel import find_the_evidence_items  # noqa: E402

    items = [item(verses, **entry) for entry in ITEMS]
    john_items = find_the_evidence_items(verses)
    for entry in john_items:
        if entry["id"] in JOHN_DIFFICULTY:
            entry["difficulty"] = JOHN_DIFFICULTY[entry["id"]]
    items.extend(john_items)
    return {
        "packId": "find-the-evidence-starter",
        "revision": 1,
        "gameId": "g28-find-the-evidence",
        "engine": "evidence",
        "ruleVersion": 1,
        "translationId": "kjv-pce-source-v1",
        "editionLabel": "King James Bible, Pure Cambridge Edition (supplied source)",
        "rightsStatus": "public-domain",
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
    pack = finalize(build())
    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    OUTPUT.write_text(json.dumps(pack, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    print(f"wrote {OUTPUT} ({len(pack['items'])} items)")


if __name__ == "__main__":
    main()
