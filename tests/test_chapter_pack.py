"""Prove Who Knows the Chapter? quotes the supplied KJV and stays open book."""

from __future__ import annotations

import json
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "scripts"))

from kjv_md import parse_kjv_markdown, unique_span  # noqa: E402

SOURCE = ROOT / "research" / "content" / "source" / "bible-kjv-full.md"
PACK = ROOT / "apps" / "mobile" / "assets" / "packs" / "who_knows_the_chapter_v1.json"


class ChapterPackTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.verses = parse_kjv_markdown(SOURCE)
        cls.pack = json.loads(PACK.read_text(encoding="utf-8"))

    def test_open_book_questions_quote_the_chapter(self) -> None:
        self.assertTrue(self.pack["openBook"])
        self.assertFalse(self.pack["independentReview"])
        self.assertEqual(self.pack["rightsStatus"], "unresolved-not-for-public-distribution")
        active = 0
        for item in self.pack["items"]:
            for verse in item["verses"]:
                source = self.verses[(item["book"], item["chapter"], verse["verse"])]
                self.assertEqual(verse["text"], source)
            if item["withdrawn"]:
                self.assertTrue(item["withdrawnReason"])
                continue
            active += 1
            for question in item["questions"]:
                self.assertNotIn(question["answer"], question["prompt"])
                evidence = question["evidence"]
                source = self.verses[(item["book"], item["chapter"], evidence["verse"])]
                self.assertEqual(evidence["text"], source)
                start, end = unique_span(source, question["answer"])
                self.assertEqual(evidence["spanStart"], start)
                self.assertEqual(evidence["spanEnd"], end)
        self.assertGreaterEqual(active, 1)


if __name__ == "__main__":
    unittest.main()
