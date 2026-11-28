"""Build the scene rounds from the supplied KJV and the project illustrations.

Each scene item carries tap targets placed on its picture, an inventory where a
lock needs one, and the question that opens once the needed clues are read.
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
import content_scenes  # noqa: E402

SOURCE = ROOT / "research" / "content" / "source" / "bible-kjv-full.md"
OUTPUT = ROOT / "apps" / "mobile" / "assets" / "packs" / "draft_scenes_v1.json"


def build() -> dict:
    verses = parse_kjv_markdown(SOURCE)
    pack = {
        "packId": "draft-scenes",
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
        "games": take(
            content_scenes.games(verses),
            "bible-detective",
            "escape-the-bible-room",
            "journey-through-the-bible",
            "character-quest",
            "artifact-adventure",
        ),
    }
    return finalize(pack)


def main() -> None:
    OUTPUT.write_text(json.dumps(build(), indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    print(f"wrote {OUTPUT}")


if __name__ == "__main__":
    main()
