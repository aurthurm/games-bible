"""Prove Name That Book quotes the supplied KJV and does not name the book."""

from __future__ import annotations

import json
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "scripts"))

from kjv_md import parse_kjv_markdown, unique_span  # noqa: E402

SOURCE = ROOT / "research" / "content" / "source" / "bible-kjv-full.md"
PACK = ROOT / "apps" / "mobile" / "assets" / "packs" / "name_that_book_v1.json"


class NameThatBookPackTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.verses = parse_kjv_markdown(SOURCE)
        cls.pack = json.loads(PACK.read_text(encoding="utf-8"))

    def test_each_active_line_belongs_to_one_book(self) -> None:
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
            self.assertNotIn(item["answer"].lower(), item["quotation"].lower())
            books = {key[0] for key, text in self.verses.items() if item["quotation"] in text}
            self.assertEqual(books, {evidence["book"]})
        self.assertGreaterEqual(active, 3)


if __name__ == "__main__":
    unittest.main()
