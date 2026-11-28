"""Prove Who Knows the Chapter? quotes the supplied KJV and stays open book."""

from __future__ import annotations

import json
import re
import sys
import unittest
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "scripts"))

from kjv_md import parse_kjv_markdown, unique_span  # noqa: E402
from pack_validator import validate_pack  # noqa: E402

SOURCE = ROOT / "research" / "content" / "source" / "bible-kjv-full.md"
PACK = ROOT / "apps" / "mobile" / "assets" / "packs" / "who_knows_the_chapter_v1.json"
MAX_VERSES = 35
MAX_PER_VERSE = 3


def has_word(text: str, word: str) -> bool:
    return re.search(rf"(?<!\w){re.escape(word)}(?!\w)", text, re.IGNORECASE) is not None


class ChapterPackTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.verses = parse_kjv_markdown(SOURCE)
        cls.pack = json.loads(PACK.read_text(encoding="utf-8"))
        cls.active = [item for item in cls.pack["items"] if not item["withdrawn"]]

    def test_open_book_questions_quote_the_chapter(self) -> None:
        self.assertTrue(self.pack["openBook"])
        self.assertFalse(self.pack["independentReview"])
        self.assertEqual(self.pack["rightsStatus"], "public-domain")
        for item in self.pack["items"]:
            for verse in item["verses"]:
                source = self.verses[(item["book"], item["chapter"], verse["verse"])]
                self.assertEqual(verse["text"], source)
            if item["withdrawn"]:
                self.assertTrue(item["withdrawnReason"])
                continue
            for question in item["questions"]:
                self.assertFalse(has_word(question["prompt"], question["answer"]), question["id"])
                evidence = question["evidence"]
                source = self.verses[(item["book"], item["chapter"], evidence["verse"])]
                self.assertEqual(evidence["text"], source)
                start, end = unique_span(source, question["answer"])
                self.assertEqual(evidence["spanStart"], start)
                self.assertEqual(evidence["spanEnd"], end)
                self.assertEqual(source[start:end], question["answer"])

    def test_no_withdrawn_chapters_remain(self) -> None:
        self.assertEqual(len(self.active), len(self.pack["items"]))

    def test_enough_chapters_and_books(self) -> None:
        self.assertGreaterEqual(len(self.active), 10)
        self.assertGreaterEqual(len({item["book"] for item in self.active}), 8)
        self.assertEqual(len({item["id"] for item in self.active}), len(self.active))
        self.assertEqual(len({item["reference"] for item in self.active}), len(self.active))

    def test_chapters_list_every_verse_in_order(self) -> None:
        for item in self.active:
            real = sorted(key[2] for key in self.verses if key[0] == item["book"] and key[1] == item["chapter"])
            self.assertEqual([verse["verse"] for verse in item["verses"]], real, item["id"])
            self.assertEqual(len(item["verses"]), len(real))
            self.assertLessEqual(len(item["verses"]), MAX_VERSES, item["id"])
            self.assertEqual(item["reference"], f"{item['book']} {item['chapter']}")

    def test_each_chapter_has_ten_questions(self) -> None:
        for item in self.active:
            self.assertEqual(len(item["questions"]), 10, item["id"])
            prompts = [question["prompt"] for question in item["questions"]]
            self.assertEqual(len(set(prompts)), len(prompts), item["id"])

    def test_options_are_distinct_and_hold_the_answer(self) -> None:
        for item in self.active:
            for question in item["questions"]:
                options = question["options"]
                self.assertEqual(len(options), 4, question["id"])
                self.assertEqual(len(set(options)), 4, question["id"])
                self.assertEqual(options.count(question["answer"]), 1, question["id"])

    def test_question_ids_are_unique_and_prefixed(self) -> None:
        ids = [question["id"] for item in self.active for question in item["questions"]]
        self.assertEqual(len(ids), len(set(ids)))
        for item in self.active:
            for question in item["questions"]:
                self.assertTrue(question["id"].startswith(f"{item['id']}-"), question["id"])

    def test_evidence_belongs_to_the_chapter_and_spreads(self) -> None:
        for item in self.active:
            numbers = {verse["verse"] for verse in item["verses"]}
            per_verse = Counter()
            for question in item["questions"]:
                evidence = question["evidence"]
                self.assertIn(evidence["verse"], numbers, question["id"])
                self.assertEqual(evidence["reference"], f"{item['book']} {item['chapter']}:{evidence['verse']}")
                per_verse[evidence["verse"]] += 1
            self.assertLessEqual(max(per_verse.values()), MAX_PER_VERSE, item["id"])

    def test_pack_passes_the_shared_validator(self) -> None:
        report = validate_pack(self.pack, self.verses, "who-knows-the-chapter")
        self.assertEqual(report.errors, [])

    def test_answers_are_not_stored_first_only(self) -> None:
        positions = Counter(
            question["options"].index(question["answer"]) for item in self.active for question in item["questions"]
        )
        self.assertGreater(len(positions), 1)
        self.assertLess(max(positions.values()), 0.5 * sum(positions.values()))


if __name__ == "__main__":
    unittest.main()
