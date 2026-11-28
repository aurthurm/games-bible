"""Build the open-answer and conversation modes from the supplied KJV.

Each mode has a scored pick-one or ordering part. Own words are not scored by
this pack; the room server compares them with the supplied verses when it can.
"""

from __future__ import annotations

import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "scripts"))

from kjv_md import parse_kjv_markdown  # noqa: E402
from pack_common import finalize  # noqa: E402
from pack_items import take  # noqa: E402
import content_conversation  # noqa: E402
import content_open_answer  # noqa: E402

SOURCE = ROOT / "research" / "content" / "source" / "bible-kjv-full.md"
OUTPUT = ROOT / "apps" / "mobile" / "assets" / "packs" / "remaining_modes_v1.json"


def build() -> dict:
    verses = parse_kjv_markdown(SOURCE)
    authored = content_open_answer.games(verses) + content_conversation.games(verses)
    pack = {
        "packId": "remaining-modes",
        "revision": 2,
        "translationId": "kjv-pce-source-v1",
        "editionLabel": "King James Bible, Pure Cambridge Edition (supplied source)",
        "rightsStatus": "public-domain",
        "practiceOnly": True,
        "independentReview": False,
        "licensed": True,
        "publicRelease": True,
        "scoring": {"correct": 100, "incorrect": 0},
        "reviewedBy": "local-engineering-pack",
        "reviewedAt": "2026-11-28",
        "blocked": [],
        "games": take(authored, "explain-it-simply", "retell-the-story", "bible-analogy", "witness-interview"),
    }
    return finalize(pack)


def main() -> None:
    OUTPUT.write_text(json.dumps(build(), indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    print(f"wrote {OUTPUT}")


if __name__ == "__main__":
    main()
