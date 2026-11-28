"""Prove Name That Book quotes the supplied KJV and does not name the book."""

from __future__ import annotations

import json
import re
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
            self.assertIsNone(
                re.search(rf"\b{re.escape(item['answer'])}\b", item["quotation"], re.IGNORECASE),
                item["id"],
            )
            books = {key[0] for key, text in self.verses.items() if item["quotation"] in text}
            self.assertEqual(books, {evidence["book"]})
        self.assertGreaterEqual(active, 14)

    def test_pack_covers_many_books_and_every_item_has_difficulty(self) -> None:
        active = [item for item in self.pack["items"] if not item["withdrawn"]]
        books = [item["evidence"]["book"] for item in active]
        self.assertGreaterEqual(len(set(books)), 10)
        for book in set(books):
            self.assertLessEqual(books.count(book) / len(active), 0.45, book)
        old = {"Genesis", "Ruth", "Esther", "Psalm", "Isaiah", "Daniel", "Jonah", "Micah"}
        new = {"Matthew", "John", "Acts", "Romans", "Hebrews", "Revelation"}
        self.assertTrue(set(books) & old)
        self.assertTrue(set(books) & new)
        self.assertEqual(len({item["id"] for item in active}), len(active))
        self.assertEqual(len({item["quotation"] for item in active}), len(active))
        for item in self.pack["items"]:
            self.assertIn(item["difficulty"], (1, 2, 3), item["id"])
        for item in active:
            self.assertEqual(len(set(item["options"])), 4, item["id"])
            self.assertIn(item["answer"], item["options"])
        jonah = next(item for item in self.pack["items"] if item["id"] == "book-jonah-fish")
        self.assertTrue(jonah["withdrawn"])
        replacement = next(item for item in active if item["answer"] == "Jonah")
        self.assertNotIn("jonah", replacement["quotation"].lower())


if __name__ == "__main__":
    unittest.main()
