"""Prove Who Said It? quotes the supplied KJV and hides the speaker."""

from __future__ import annotations

import json
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "scripts"))

from kjv_md import parse_kjv_markdown, unique_span  # noqa: E402

SOURCE = ROOT / "research" / "content" / "source" / "bible-kjv-full.md"
PACK = ROOT / "apps" / "mobile" / "assets" / "packs" / "who_said_it_v1.json"


class WhoSaidItPackTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.verses = parse_kjv_markdown(SOURCE)
        cls.pack = json.loads(PACK.read_text(encoding="utf-8"))

    def test_quotations_match_the_source_and_hide_the_speaker(self) -> None:
        self.assertFalse(self.pack["portraits"])
        self.assertFalse(self.pack["independentReview"])
        active = 0
        for item in self.pack["items"]:
            evidence = item["evidence"]
            source = self.verses[(evidence["book"], evidence["chapter"], evidence["verse"])]
            self.assertEqual(evidence["text"], source)
            start, end = unique_span(source, item["quotation"])
            self.assertEqual((evidence["spanStart"], evidence["spanEnd"]), (start, end))
            if item["withdrawn"]:
                self.assertTrue(item["withdrawnReason"])
                continue
            active += 1
            self.assertNotIn(item["answer"], item["quotation"])
            self.assertNotIn(item["answer"], item["note"])
            self.assertIn(item["answer"], source)
        self.assertGreaterEqual(active, 3)


if __name__ == "__main__":
    unittest.main()
