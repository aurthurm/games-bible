"""Prove Bible Connections quotes the supplied KJV and keeps unique groups."""

from __future__ import annotations

import json
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "scripts"))

from kjv_md import parse_kjv_markdown, unique_span  # noqa: E402

SOURCE = ROOT / "research" / "content" / "source" / "bible-kjv-full.md"
PACK = ROOT / "apps" / "mobile" / "assets" / "packs" / "bible_connections_v1.json"


class ConnectionsPackTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.verses = parse_kjv_markdown(SOURCE)
        cls.pack = json.loads(PACK.read_text(encoding="utf-8"))

    def test_each_word_is_in_its_own_group_evidence(self) -> None:
        self.assertFalse(self.pack["independentReview"])
        self.assertTrue(self.pack["explicitCategories"])
        self.assertEqual(self.pack["rightsStatus"], "unresolved-not-for-public-distribution")
        active = 0
        for item in self.pack["items"]:
            self.assertEqual(len(item["groups"]), 4)
            if item["withdrawn"]:
                self.assertTrue(item["withdrawnReason"])
                continue
            active += 1
            seen = set()
            for group in item["groups"]:
                self.assertEqual(len(group["words"]), 4)
                combined = "\n".join(entry["text"] for entry in group["evidence"])
                for word in group["words"]:
                    self.assertNotIn(word, seen)
                    seen.add(word)
                    unique_span(combined, word)
                for entry in group["evidence"]:
                    source = self.verses[(entry["book"], entry["chapter"], entry["verse"])]
                    self.assertEqual(entry["text"], source)
        self.assertGreaterEqual(active, 2)


if __name__ == "__main__":
    unittest.main()
