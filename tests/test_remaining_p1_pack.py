"""Prove the remaining local P1 pack quotes the supplied KJV and has real depth."""

from __future__ import annotations

import json
import re
import sys
import unittest
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "scripts"))

from kjv_md import parse_kjv_markdown  # noqa: E402

SOURCE = ROOT / "research" / "content" / "source" / "bible-kjv-full.md"
PACK = ROOT / "apps" / "mobile" / "assets" / "packs" / "remaining_p1_v1.json"

# Modes that must carry real content, with the smallest number of active items.
DEEP_MODES = {
    "true-false": 10,
    "odd-one-out": 6,
    "before-after": 6,
    "missing-name": 6,
    "name-unscrambler": 6,
    "verse-repair": 6,
    "what-happens-next": 6,
    "spot-invented": 6,
    "build-the-timeline": 6,
    "word-guess": 6,
}
OLD_TESTAMENT = {
    "Genesis", "Exodus", "Numbers", "Joshua", "Ruth", "1 Samuel", "Psalm",
    "Proverbs", "Daniel", "Jonah",
}
FIXED = {"True", "False", "Not stated"}


def _has_word(text: str, word: str) -> bool:
    return re.search(rf"(?<!\w){re.escape(word)}(?!\w)", text, re.IGNORECASE) is not None


class RemainingP1PackTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.verses = parse_kjv_markdown(SOURCE)
        cls.pack = json.loads(PACK.read_text(encoding="utf-8"))
        cls.games = {game["id"]: game for game in cls.pack["games"]}

    def active(self, game_id: str) -> list[dict]:
        return [item for item in self.games[game_id]["items"] if not item["withdrawn"]]

    def test_evidence_matches_the_source_and_blocked_modes_stay_out(self) -> None:
        self.assertFalse(self.pack["independentReview"])
        blocked = {entry["id"] for entry in self.pack["blocked"]}
        self.assertEqual(
            blocked,
            {"challenge-a-friend", "live-quiz", "family-mixed"},
        )
        ids = {game["id"] for game in self.pack["games"]}
        self.assertTrue(blocked.isdisjoint(ids))
        for game in self.pack["games"]:
            for item in game["items"]:
                self.assertTrue(item["evidence"], item["id"])
                for evidence in item["evidence"]:
                    source = self.verses[(evidence["book"], evidence["chapter"], evidence["verse"])]
                    self.assertEqual(evidence["text"], source)
                if item["withdrawn"]:
                    self.assertTrue(item["withdrawnReason"])

    def test_every_deep_mode_has_enough_active_items_from_enough_books(self) -> None:
        for game_id, minimum in DEEP_MODES.items():
            items = self.active(game_id)
            self.assertGreaterEqual(len(items), minimum, game_id)
            books: Counter = Counter()
            for item in items:
                for book in {evidence["book"] for evidence in item["evidence"]}:
                    books[book] += 1
            self.assertGreaterEqual(len(books), 4, f"{game_id} uses {sorted(books)}")
            self.assertLessEqual(books.most_common(1)[0][1] / len(items), 0.5, f"{game_id} leans on one book")
            self.assertTrue(set(books) & OLD_TESTAMENT, game_id)
            self.assertTrue(set(books) - OLD_TESTAMENT, f"{game_id} has no New Testament item")

    def test_ids_and_prompts_are_unique_and_difficulty_is_explicit(self) -> None:
        for game in self.pack["games"]:
            ids = [item["id"] for item in game["items"]]
            self.assertEqual(len(ids), len(set(ids)), game["id"])
            prompts = [item["prompt"] for item in game["items"] if not item["withdrawn"]]
            self.assertEqual(len(prompts), len(set(prompts)), game["id"])
            for item in game["items"]:
                self.assertIn(item["difficulty"], (1, 2, 3), item["id"])
                self.assertNotIsInstance(item["difficulty"], bool, item["id"])

    def test_pick_one_items_are_well_formed(self) -> None:
        for game in self.pack["games"]:
            if game["kind"] != "choose":
                continue
            for item in game["items"]:
                options = item["options"]
                self.assertEqual(len(options), len(set(options)), item["id"])
                self.assertIn(item["answer"], options, item["id"])
                if set(options) != FIXED:
                    self.assertFalse(_has_word(item["prompt"], item["answer"]), item["id"])

    def test_true_false_has_a_balanced_mix(self) -> None:
        answers = Counter(item["answer"] for item in self.active("true-false"))
        for label in FIXED:
            self.assertGreaterEqual(answers[label], 3, label)

    def test_typed_and_spelled_answers_stay_out_of_the_prompt_and_in_the_verse(self) -> None:
        for game_id in ("word-guess", "name-unscrambler"):
            for item in self.active(game_id):
                self.assertFalse(_has_word(item["prompt"], item["answer"]), item["id"])
                verse_text = " ".join(evidence["text"] for evidence in item["evidence"])
                self.assertTrue(_has_word(verse_text, item["answer"]), item["id"])
        for item in self.active("word-guess"):
            self.assertIsInstance(item["aliases"], list, item["id"])
        self.assertTrue(
            any(item["aliases"] for item in self.active("word-guess")),
            "word-guess should show at least one spelling alias",
        )

    def test_missing_name_answers_are_the_name_in_the_verse(self) -> None:
        for item in self.active("missing-name"):
            self.assertIn("____", item["prompt"], item["id"])
            verse_text = " ".join(evidence["text"] for evidence in item["evidence"])
            self.assertTrue(_has_word(verse_text, item["answer"]), item["id"])

    def test_timelines_follow_the_book_order_of_their_evidence(self) -> None:
        for item in self.active("build-the-timeline"):
            self.assertEqual(sorted(item["options"]), sorted(item["answer"]), item["id"])
            self.assertNotEqual(item["options"], item["answer"], item["id"])
            self.assertGreaterEqual(len(item["answer"]), 3, item["id"])
            self.assertEqual(len(item["evidence"]), len(item["answer"]), item["id"])
            books = {evidence["book"] for evidence in item["evidence"]}
            self.assertEqual(len(books), 1, f"{item['id']} mixes books")
            places = [(evidence["chapter"], evidence["verse"]) for evidence in item["evidence"]]
            self.assertEqual(places, sorted(places), item["id"])
            self.assertEqual(len(places), len(set(places)), item["id"])

    def test_before_after_and_next_items_put_the_answer_first_in_the_book(self) -> None:
        for item in self.active("before-after"):
            first, second = item["evidence"]
            self.assertEqual(first["book"], second["book"], item["id"])
            self.assertLess((first["chapter"], first["verse"]), (second["chapter"], second["verse"]), item["id"])
            self.assertEqual(len(item["options"]), 2, item["id"])
        for item in self.active("what-happens-next"):
            first, second = item["evidence"]
            self.assertEqual(first["book"], second["book"], item["id"])
            self.assertLess((first["chapter"], first["verse"]), (second["chapter"], second["verse"]), item["id"])
            self.assertEqual(len(item["options"]), 4, item["id"])


if __name__ == "__main__":
    unittest.main()
