"""Prove Who Am I? evidence quotes the supplied KJV and clues hide the name."""

from __future__ import annotations

import json
import re
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "scripts"))

from kjv_md import parse_kjv_markdown  # noqa: E402

SOURCE = ROOT / "research" / "content" / "source" / "bible-kjv-full.md"
PACK = ROOT / "apps" / "mobile" / "assets" / "packs" / "who_am_i_v1.json"


def leaks(text: str, name: str) -> bool:
    return re.search(rf"\b{re.escape(name)}\b", text, re.IGNORECASE) is not None


class WhoAmIPackTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.verses = parse_kjv_markdown(SOURCE)
        cls.pack = json.loads(PACK.read_text(encoding="utf-8"))

    def test_evidence_is_exact_and_clues_hide_the_name(self) -> None:
        self.assertFalse(self.pack["portraits"])
        self.assertFalse(self.pack["independentReview"])
        self.assertTrue(self.pack["practiceOnly"])
        self.assertEqual(self.pack["rightsStatus"], "unresolved-not-for-public-distribution")
        self.assertEqual(self.pack["scoring"]["byCluesRevealed"], [100, 80, 60, 40, 20])
        self.assertEqual(self.pack["scoring"]["incorrect"], 0)
        active = 0
        for item in self.pack["items"]:
            self.assertEqual(len(item["clues"]), 5)
            if item["withdrawn"]:
                self.assertTrue(item["withdrawnReason"])
            else:
                active += 1
            hidden = [item["identity"], *item["aliases"]]
            for entry in item["clues"]:
                evidence = self.verses[(entry["book"], entry["chapter"], entry["verse"])]
                self.assertEqual(entry["evidence"], evidence)
                for name in hidden:
                    self.assertFalse(leaks(entry["text"], name), f"{item['id']} leaks {name}")
        self.assertGreaterEqual(active, 3)


if __name__ == "__main__":
    unittest.main()
