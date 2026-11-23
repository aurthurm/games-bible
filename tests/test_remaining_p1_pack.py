"""Prove the remaining local P1 pack quotes the supplied KJV."""

from __future__ import annotations

import json
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "scripts"))

from kjv_md import parse_kjv_markdown  # noqa: E402

SOURCE = ROOT / "research" / "content" / "source" / "bible-kjv-full.md"
PACK = ROOT / "apps" / "mobile" / "assets" / "packs" / "remaining_p1_v1.json"


class RemainingP1PackTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.verses = parse_kjv_markdown(SOURCE)
        cls.pack = json.loads(PACK.read_text(encoding="utf-8"))

    def test_evidence_matches_the_source_and_blocked_modes_stay_out(self) -> None:
        self.assertFalse(self.pack["independentReview"])
        blocked = {entry["id"] for entry in self.pack["blocked"]}
        self.assertEqual(
            blocked,
            {"bible-detective", "challenge-a-friend", "live-quiz", "family-mixed"},
        )
        ids = {game["id"] for game in self.pack["games"]}
        self.assertTrue(blocked.isdisjoint(ids))
        for game in self.pack["games"]:
            for item in game["items"]:
                for evidence in item["evidence"]:
                    source = self.verses[(evidence["book"], evidence["chapter"], evidence["verse"])]
                    self.assertEqual(evidence["text"], source)
                if item["withdrawn"]:
                    self.assertTrue(item["withdrawnReason"])


if __name__ == "__main__":
    unittest.main()
