"""Prove the Finish the Verse pack quotes the supplied KJV source exactly."""

from __future__ import annotations

import hashlib
import json
import re
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "scripts"))

from kjv_md import parse_kjv_markdown  # noqa: E402

SOURCE = ROOT / "research" / "content" / "source" / "bible-kjv-full.md"
AUDIT = ROOT / "research" / "source-audit.json"
PACK = ROOT / "apps" / "mobile" / "assets" / "packs" / "finish_the_verse_v1.json"

CANONICAL_SOURCE_NAMES = [
    "Genesis",
    "Exodus",
    "Leviticus",
    "Numbers",
    "Deuteronomy",
    "Joshua",
    "Judges",
    "Ruth",
    "1 Samuel",
    "2 Samuel",
    "1 Kings",
    "2 Kings",
    "1 Chronicles",
    "2 Chronicles",
    "Ezra",
    "Nehemiah",
    "Esther",
    "Job",
    "Psalm",
    "Proverbs",
    "Ecclesiastes",
    "Song of Solomon",
    "Isaiah",
    "Jeremiah",
    "Lamentations",
    "Ezekiel",
    "Daniel",
    "Hosea",
    "Joel",
    "Amos",
    "Obadiah",
    "Jonah",
    "Micah",
    "Nahum",
    "Habakkuk",
    "Zephaniah",
    "Haggai",
    "Zechariah",
    "Malachi",
    "Matthew",
    "Mark",
    "Luke",
    "John",
    "Acts",
    "Romans",
    "1 Corinthians",
    "2 Corinthians",
    "Galatians",
    "Ephesians",
    "Philippians",
    "Colossians",
    "1 Thessalonians",
    "2 Thessalonians",
    "1 Timothy",
    "2 Timothy",
    "Titus",
    "Philemon",
    "Hebrews",
    "James",
    "1 Peter",
    "2 Peter",
    "1 John",
    "2 John",
    "3 John",
    "Jude",
    "Revelation",
]

WORD = re.compile(r"[A-Za-z']+")


class FinishTheVersePackTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.audit = json.loads(AUDIT.read_text(encoding="utf-8"))
        cls.verses = parse_kjv_markdown(SOURCE)
        cls.pack = json.loads(PACK.read_text(encoding="utf-8"))

    def test_source_hash_and_canonical_books(self) -> None:
        digest = hashlib.sha256(SOURCE.read_bytes()).hexdigest()
        self.assertEqual(digest, self.audit["md_sha256"])
        self.assertEqual(len(self.verses), self.audit["verses"])
        books = {book for book, _, _ in self.verses}
        self.assertEqual(books, set(CANONICAL_SOURCE_NAMES))
        self.assertEqual(len(CANONICAL_SOURCE_NAMES), 66)
        self.assertNotEqual(self.audit["input_book_order"], CANONICAL_SOURCE_NAMES)

    def test_pack_quotes_are_exact_and_unambiguous(self) -> None:
        self.assertEqual(self.pack["rightsStatus"], "public-domain")
        self.assertFalse(self.pack["independentReview"])
        self.assertTrue(self.pack["practiceOnly"])
        self.assertEqual(self.pack["scoring"], {"correct": 100, "correctWithHint": 60, "incorrect": 0})
        active_kinds: dict[str, int] = {}
        for item in self.pack["items"]:
            text = self.verses[(item["book"], item["chapter"], item["verse"])]
            self.assertEqual(item["text"], text)
            if item["withdrawn"]:
                self.assertTrue(item["withdrawnReason"])
                continue
            active_kinds[item["kind"]] = active_kinds.get(item["kind"], 0) + 1
            verse_words = {match.group(0).casefold() for match in WORD.finditer(text)}
            for blank in item["blanks"]:
                self.assertEqual(text[blank["start"] : blank["end"]], blank["answer"])
                if item["kind"] == "typed-recall":
                    self.assertEqual(blank["options"], [])
                    continue
                self.assertIn(blank["answer"], blank["options"])
                self.assertEqual(len(blank["options"]), 4)
                for option in blank["options"]:
                    if option != blank["answer"]:
                        self.assertNotIn(option.casefold(), verse_words)
        self.assertGreaterEqual(active_kinds.get("select-one", 0), 2)
        self.assertGreaterEqual(active_kinds.get("select-multiple", 0), 2)
        self.assertGreaterEqual(active_kinds.get("typed-recall", 0), 2)

    def test_john_set_has_a_full_round_of_each_kind(self) -> None:
        active = [
            item
            for item in self.pack["items"]
            if item["book"] == "John" and not item["withdrawn"]
        ]
        self.assertGreaterEqual(len(active), 24)
        kinds: dict[str, int] = {}
        seen: set[str] = set()
        for item in active:
            self.assertTrue(item["verseId"].startswith("kjv-pce-source-v1:JHN."))
            self.assertEqual(item["reference"].split(" ", 1)[0], "John")
            self.assertNotIn(item["id"], seen)
            seen.add(item["id"])
            kinds[item["kind"]] = kinds.get(item["kind"], 0) + 1
        self.assertGreaterEqual(kinds.get("select-one", 0), 8)
        self.assertGreaterEqual(kinds.get("select-multiple", 0), 8)
        self.assertGreaterEqual(kinds.get("typed-recall", 0), 8)
        withdrawn = next(item for item in self.pack["items"] if item["id"] == "jhn-1-1-withdrawn")
        self.assertTrue(withdrawn["withdrawn"])
        self.assertEqual(withdrawn["book"], "John")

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
        self.assertGreaterEqual(active, 33)

    def test_old_testament_spread_and_difficulty(self) -> None:
        active = [item for item in self.pack["items"] if not item["withdrawn"]]
        ot_books = set(CANONICAL_SOURCE_NAMES[:39])
        old = [item for item in active if item["book"] in ot_books]
        self.assertGreaterEqual(len(old), 15)
        self.assertGreaterEqual(len({item["book"] for item in old}), 10)
        john = [item for item in active if item["book"] == "John"]
        self.assertLess(len(john) / len(active), 0.45)
        seen: set[tuple] = set()
        for item in active:
            self.assertIn(item["difficulty"], (1, 2, 3))
            key = (item["book"], item["chapter"], item["verse"], tuple(b["answer"] for b in item["blanks"]))
            self.assertNotIn(key, seen)
            seen.add(key)


if __name__ == "__main__":
    unittest.main()
