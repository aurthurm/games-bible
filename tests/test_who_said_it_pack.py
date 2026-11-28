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
        self.assertGreaterEqual(active, 14)

    def test_speakers_are_varied_and_the_pack_spans_both_testaments(self) -> None:
        active = [item for item in self.pack["items"] if not item["withdrawn"]]
        self.assertGreaterEqual(len(active), 14)
        answers = [item["answer"] for item in active]
        self.assertGreaterEqual(len(set(answers)), 8)
        for speaker in set(answers):
            self.assertLessEqual(answers.count(speaker) / len(active), 0.25, speaker)
        books = {item["evidence"]["book"] for item in active}
        old_testament = {"Genesis", "Exodus", "Judges", "Ruth", "1 Samuel", "2 Samuel", "1 Kings", "Esther", "Daniel"}
        new_testament = {"Matthew", "Luke", "John", "Acts"}
        self.assertTrue(books & old_testament)
        self.assertTrue(books & new_testament)
        for book in books:
            share = sum(1 for item in active if item["evidence"]["book"] == book) / len(active)
            self.assertLessEqual(share, 0.45, book)
        self.assertEqual({item["speech"] for item in active}, {"direct", "narration"})
        self.assertEqual(len({item["id"] for item in active}), len(active))
        self.assertEqual(len({item["quotation"] for item in active}), len(active))
        for item in active:
            self.assertEqual(len(item["options"]), 4)
            self.assertEqual(len(set(item["options"])), 4)
            self.assertIn(item["answer"], item["options"])
            self.assertIn(item["difficulty"], (1, 2, 3))


if __name__ == "__main__":
    unittest.main()
