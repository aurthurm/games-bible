"""Build Who Said It? from the supplied KJV markdown.

The quotation is shown before the answer. It must not contain the speaker's
name. The evidence verse must name the speaker. No portrait is used. A
withdrawn item is not dealt.
"""

from __future__ import annotations

import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "scripts"))

from kjv_md import parse_kjv_markdown, unique_span  # noqa: E402

SOURCE = ROOT / "research" / "content" / "source" / "bible-kjv-full.md"
OUTPUT = ROOT / "apps" / "mobile" / "assets" / "packs" / "who_said_it_v1.json"
BOOK_IDS = {
    "Exodus": "EXO",
    "Matthew": "MAT",
    "Luke": "LUK",
    "John": "JHN",
}


def item(
    verses: dict,
    *,
    item_id: str,
    quotation: str,
    speech: str,
    note: str,
    options: list[str],
    answer: str,
    speaker_note: str,
    book: str,
    chapter: int,
    verse: int,
    withdrawn: bool = False,
    withdrawn_reason: str | None = None,
) -> dict:
    if speech not in {"narration", "direct"}:
        raise SystemExit(f"{item_id} speech must be narration or direct")
    if answer not in options or len(options) != 4 or len(set(options)) != 4:
        raise SystemExit(f"{item_id} needs four options, including the answer")
    if answer in quotation or answer in note:
        raise SystemExit(f"{item_id} shows the speaker before the answer")
    text = verses[(book, chapter, verse)]
    start, end = unique_span(text, quotation)
    if not withdrawn:
        if answer not in text:
            raise SystemExit(f"{item_id} evidence does not name {answer}")
        if not speaker_note:
            raise SystemExit(f"{item_id} needs a speaker note")
    book_id = BOOK_IDS[book]
    return {
        "id": item_id,
        "quotation": quotation,
        "speech": speech,
        "note": note,
        "options": options,
        "answer": answer,
        "speakerNote": speaker_note,
        "withdrawn": withdrawn,
        "withdrawnReason": withdrawn_reason,
        "evidence": {
            "reference": f"{book} {chapter}:{verse}",
            "verseId": f"kjv-pce-source-v1:{book_id}.{chapter}.{verse}",
            "book": book,
            "chapter": chapter,
            "verse": verse,
            "text": text,
            "spanStart": start,
            "spanEnd": end,
        },
    }


def build() -> dict:
    verses = parse_kjv_markdown(SOURCE)
    return {
        "packId": "who-said-it-starter",
        "revision": 1,
        "gameId": "g02-who-said-it",
        "engine": "answer",
        "ruleVersion": 1,
        "translationId": "kjv-pce-source-v1",
        "editionLabel": "King James Bible, Pure Cambridge Edition (supplied source)",
        "rightsStatus": "unresolved-not-for-public-distribution",
        "language": "en",
        "offline": True,
        "practiceOnly": True,
        "independentReview": False,
        "portraits": False,
        "reviewedBy": "local-engineering-pack",
        "reviewedAt": "2026-11-23",
        "scoring": {"correct": 100, "incorrect": 0},
        "items": [
            item(
                verses,
                item_id="said-let-my-people-go",
                quotation="Let my people go, that they may hold a feast unto me in the wilderness.",
                speech="narration",
                note="Narration says these words were told to Pharaoh.",
                options=["Pharaoh", "Moses and Aaron", "Joshua", "Joseph"],
                answer="Moses and Aaron",
                speaker_note="The verse names Moses and Aaron as the ones who told Pharaoh. They are reporting what the LORD saith.",
                book="Exodus",
                chapter=5,
                verse=1,
            ),
            item(
                verses,
                item_id="said-thou-art-the-christ",
                quotation="Thou art the Christ, the Son of the living God.",
                speech="direct",
                note="The verse says the speaker answered with these words.",
                options=["Jesus", "John", "Judas", "Simon Peter"],
                answer="Simon Peter",
                speaker_note="Simon Peter speaks. The verse says he answered and said this.",
                book="Matthew",
                chapter=16,
                verse=16,
            ),
            item(
                verses,
                item_id="said-lamb-of-god",
                quotation="Behold the Lamb of God, which taketh away the sin of the world.",
                speech="direct",
                note="The verse says the speaker saith these words while seeing Jesus.",
                options=["Jesus", "Peter", "Andrew", "John"],
                answer="John",
                speaker_note="John speaks. Jesus is the one he sees, not the speaker.",
                book="John",
                chapter=1,
                verse=29,
            ),
            item(
                verses,
                item_id="said-magnify-the-lord",
                quotation="My soul doth magnify the Lord",
                speech="direct",
                note="The verse says the speaker said these words.",
                options=["Elisabeth", "Mary", "Zacharias", "Anna"],
                answer="Mary",
                speaker_note="Mary speaks. The verse says Mary said this.",
                book="Luke",
                chapter=1,
                verse=46,
            ),
            item(
                verses,
                item_id="said-she-believes",
                quotation="I believe that thou art the Christ, the Son of God, which should come into the world.",
                speech="direct",
                note="The verse says she saith these words.",
                options=["Mary", "Martha", "Peter", "John"],
                answer="Martha",
                speaker_note="This verse only says she. It does not name the speaker.",
                book="John",
                chapter=11,
                verse=27,
                withdrawn=True,
                withdrawn_reason="The verse says she and does not name the speaker.",
            ),
        ],
    }


def main() -> None:
    OUTPUT.write_text(json.dumps(build(), indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    print(f"wrote {OUTPUT}")


if __name__ == "__main__":
    main()
