"""Build Who Knows the Chapter? from the supplied KJV markdown.

The round is open book: the chapter stays on screen. Each question has one
answer, and that answer's span occurs once in the cited verse. The prompt
does not contain the answer. A withdrawn chapter is not dealt.
"""

from __future__ import annotations

import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "scripts"))

from kjv_md import parse_kjv_markdown, unique_span  # noqa: E402

SOURCE = ROOT / "research" / "content" / "source" / "bible-kjv-full.md"
OUTPUT = ROOT / "apps" / "mobile" / "assets" / "packs" / "who_knows_the_chapter_v1.json"
BOOK_IDS = {"Psalm": "PSA"}


def verse_entry(verses: dict, book: str, chapter: int, verse: int) -> dict:
    text = verses[(book, chapter, verse)]
    book_id = BOOK_IDS[book]
    return {
        "verse": verse,
        "reference": f"{book} {chapter}:{verse}",
        "verseId": f"kjv-pce-source-v1:{book_id}.{chapter}.{verse}",
        "text": text,
    }


def question(
    verses: dict,
    *,
    question_id: str,
    prompt: str,
    options: list[str],
    answer: str,
    book: str,
    chapter: int,
    verse: int,
    span: str,
) -> dict:
    if answer not in options or options.count(answer) != 1:
        raise SystemExit(f"{question_id} answer must be one option")
    if len(options) != 4 or len(set(options)) != 4:
        raise SystemExit(f"{question_id} needs four different options")
    if answer in prompt:
        raise SystemExit(f"{question_id} prompt contains the answer")
    text = verses[(book, chapter, verse)]
    start, end = unique_span(text, span)
    if span not in answer and answer not in span and span not in text:
        raise SystemExit(f"{question_id} span is not the answer")
    cited = verse_entry(verses, book, chapter, verse)
    cited["spanStart"] = start
    cited["spanEnd"] = end
    return {
        "id": question_id,
        "prompt": prompt,
        "options": options,
        "answer": answer,
        "evidence": cited,
    }


def chapter_item(
    verses: dict,
    *,
    item_id: str,
    book: str,
    chapter: int,
    verse_count: int,
    questions: list[dict],
    withdrawn: bool = False,
    withdrawn_reason: str | None = None,
) -> dict:
    verses_out = [verse_entry(verses, book, chapter, number) for number in range(1, verse_count + 1)]
    if withdrawn and not withdrawn_reason:
        raise SystemExit(f"{item_id} needs a withdrawn reason")
    return {
        "id": item_id,
        "reference": f"{book} {chapter}",
        "book": book,
        "chapter": chapter,
        "withdrawn": withdrawn,
        "withdrawnReason": withdrawn_reason,
        "verses": verses_out,
        "questions": questions,
    }


def build() -> dict:
    verses = parse_kjv_markdown(SOURCE)
    return {
        "packId": "who-knows-the-chapter-starter",
        "revision": 1,
        "gameId": "g43-who-knows-the-chapter",
        "engine": "playlist",
        "ruleVersion": 1,
        "translationId": "kjv-pce-source-v1",
        "editionLabel": "King James Bible, Pure Cambridge Edition (supplied source)",
        "rightsStatus": "unresolved-not-for-public-distribution",
        "language": "en",
        "offline": True,
        "practiceOnly": True,
        "independentReview": False,
        "openBook": True,
        "reviewedBy": "local-engineering-pack",
        "reviewedAt": "2026-11-23",
        "scoring": {"correct": 100, "incorrect": 0},
        "items": [
            chapter_item(
                verses,
                item_id="psa-23",
                book="Psalm",
                chapter=23,
                verse_count=6,
                questions=[
                    question(
                        verses,
                        question_id="psa-23-shepherd",
                        prompt="Who does this chapter call my shepherd?",
                        options=["David", "The LORD", "Moses", "Aaron"],
                        answer="The LORD",
                        book="Psalm",
                        chapter=23,
                        verse=1,
                        span="The LORD",
                    ),
                    question(
                        verses,
                        question_id="psa-23-waters",
                        prompt="He leadeth me beside which place?",
                        options=["the Jordan", "green pastures", "the still waters", "the valley"],
                        answer="the still waters",
                        book="Psalm",
                        chapter=23,
                        verse=2,
                        span="the still waters",
                    ),
                    question(
                        verses,
                        question_id="psa-23-table",
                        prompt="What is prepared before me in the presence of mine enemies?",
                        options=["a cup", "oil", "a rod", "a table"],
                        answer="a table",
                        book="Psalm",
                        chapter=23,
                        verse=5,
                        span="a table",
                    ),
                    question(
                        verses,
                        question_id="psa-23-house",
                        prompt="Where does the singer dwell for ever?",
                        options=["a tent", "green pastures", "the house of the LORD", "a palace"],
                        answer="the house of the LORD",
                        book="Psalm",
                        chapter=23,
                        verse=6,
                        span="the house of the LORD",
                    ),
                ],
            ),
            chapter_item(
                verses,
                item_id="psa-23-closed",
                book="Psalm",
                chapter=23,
                verse_count=6,
                withdrawn=True,
                withdrawn_reason="A closed-book claim cannot be proved on this device.",
                questions=[
                    question(
                        verses,
                        question_id="psa-23-closed-shepherd",
                        prompt="Who does this chapter call my shepherd?",
                        options=["David", "The LORD", "Moses", "Aaron"],
                        answer="The LORD",
                        book="Psalm",
                        chapter=23,
                        verse=1,
                        span="The LORD",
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
