"""Prove Verse Scramble tiles quote the supplied KJV without changing words."""

from __future__ import annotations

import json
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
import sys

sys.path.insert(0, str(ROOT / "scripts"))

from kjv_md import parse_kjv_markdown  # noqa: E402

SOURCE = ROOT / "research" / "content" / "source" / "bible-kjv-full.md"
PACK = ROOT / "apps" / "mobile" / "assets" / "packs" / "verse_scramble_v1.json"


class VerseScramblePackTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.verses = parse_kjv_markdown(SOURCE)
        cls.pack = json.loads(PACK.read_text(encoding="utf-8"))

    def test_tiles_match_the_source_and_keep_repeated_words(self) -> None:
        self.assertFalse(self.pack["independentReview"])
        self.assertTrue(self.pack["practiceOnly"])
        self.assertEqual(self.pack["rightsStatus"], "public-domain")
        self.assertEqual(
            self.pack["scoring"],
            {"correct": 100, "correctWithHint": 60, "incorrect": 0},
        )
        active = 0
        for item in self.pack["items"]:
            source = self.verses[(item["book"], item["chapter"], item["verse"])]
            self.assertEqual(item["text"], source)
            tiles = [token["text"] for token in item["tokens"]]
            self.assertEqual(" ".join(tiles), source)
            self.assertEqual(len(tiles), len({token["id"] for token in item["tokens"]}))
            if item["withdrawn"]:
                self.assertTrue(item["withdrawnReason"])
            else:
                active += 1
        creation = [token["text"] for token in next(item for item in self.pack["items"] if item["id"] == "scramble-gen-1-1")["tokens"]]
        self.assertGreater(creation.count("the"), 1)
        marked = next(item for item in self.pack["items"] if item["id"] == "scramble-gen-1-3")
        texts = [token["text"] for token in marked["tokens"]]
        self.assertIn("And", texts)
        self.assertIn("and", texts)
        self.assertIn("light:", texts)
        self.assertIn("light.", texts)
        self.assertGreaterEqual(active, 3)
        john = [
            item
            for item in self.pack["items"]
            if item["book"] == "John" and not item["withdrawn"]
        ]
        self.assertGreaterEqual(len(john), 24)
        verses = {(item["chapter"], item["verse"]) for item in john}
        self.assertEqual(len(verses), len(john))
        for item in john:
            self.assertTrue(item["verseId"].startswith("kjv-pce-source-v1:JHN."))
            self.assertIn(item["tileKind"], {"word", "phrase"})

    def test_active_items_have_teaching_and_withdrawn_items_stay_out(self) -> None:
        active = 0
        for item in self.pack["items"]:
            self.assertNotIn("learned", item)
            if item["withdrawn"]:
                self.assertTrue(item["withdrawnReason"])
                self.assertNotIn("teaching", item)
                continue
            active += 1
            teaching = item["teaching"]
            self.assertIsInstance(teaching, str)
            self.assertTrue(teaching.strip())
            self.assertNotEqual(teaching, item["text"])
        self.assertGreaterEqual(active, 28)

    def test_old_testament_spread_and_difficulty(self) -> None:
        active = [item for item in self.pack["items"] if not item["withdrawn"]]
        new_testament = {"Matthew", "Mark", "Luke", "John", "Acts", "Romans", "Revelation"}
        old = [item for item in active if item["book"] not in new_testament]
        self.assertGreaterEqual(len(old), 15)
        self.assertGreaterEqual(len({item["book"] for item in old}), 10)
        john = [item for item in active if item["book"] == "John"]
        self.assertLess(len(john) / len(active), 0.45)
        keys = {(item["book"], item["chapter"], item["verse"]) for item in active}
        self.assertEqual(len(keys), len(active))
        for item in active:
            self.assertIn(item["difficulty"], (1, 2, 3))


if __name__ == "__main__":
    unittest.main()
