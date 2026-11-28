"""Prove the Bible Word Search items are well formed and every word is named in its KJV verse."""

from __future__ import annotations

import re
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "scripts"))

from content_word_search import games  # noqa: E402
from pack_items import books_of, has_word, load_verses, span_text, validate_games  # noqa: E402

SETTINGS = {1: (8, "easy"), 2: (10, "medium"), 3: (12, "hard")}


class WordSearchContentTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.verses = load_verses()
        cls.games = games(cls.verses)
        cls.items = cls.games[0]["items"]

    def test_single_game_shape(self) -> None:
        self.assertEqual(len(self.games), 1)
        game = self.games[0]
        self.assertEqual(game["id"], "word-search")
        self.assertEqual(game["title"], "Bible Word Search")
        self.assertEqual(game["kind"], "grid")
        self.assertEqual(game["mechanic"], "word-search")
        self.assertEqual(game["roundSize"], 3)
        self.assertEqual(game["deal"], 3)
        self.assertGreaterEqual(len(self.items), 10)

    def test_shared_validator_passes(self) -> None:
        self.assertEqual(validate_games(self.games), [])

    def test_words_fit_the_grid(self) -> None:
        for entry in self.items:
            words = entry["words"]
            self.assertTrue(5 <= len(words) <= 7, entry["id"])
            self.assertEqual(len(set(words)), len(words), entry["id"])
            for word in words:
                self.assertRegex(word, r"^[A-Z]{3,9}$", entry["id"])
                self.assertLessEqual(len(word), entry["size"], entry["id"])
            letters = sum(len(word) for word in words)
            self.assertLessEqual(letters, 0.45 * entry["size"] ** 2, entry["id"])
            self.assertNotIn("grid", entry)

    def test_answer_joins_the_words(self) -> None:
        for entry in self.items:
            self.assertEqual(entry["answer"], "|".join(entry["words"]), entry["id"])

    def test_prompt_does_not_name_a_word(self) -> None:
        for entry in self.items:
            for word in entry["words"]:
                self.assertFalse(has_word(entry["prompt"], word), f"{entry['id']} names {word}")

    def test_each_word_is_named_in_its_verse(self) -> None:
        for entry in self.items:
            self.assertEqual(len(entry["evidence"]), len(entry["words"]), entry["id"])
            for word, node in zip(entry["words"], entry["evidence"]):
                source = self.verses[(node["book"], node["chapter"], node["verse"])]
                self.assertEqual(node["text"], source)
                self.assertTrue(has_word(node["text"], word), f"{entry['id']}: {word} not in {node['reference']}")
                if node["spanStart"] is not None:
                    self.assertEqual(span_text(node).upper(), word)
                    self.assertEqual(len(re.findall(rf"(?<!\w){word}(?!\w)", source, re.IGNORECASE)), 1)

    def test_difficulty_sets_size_and_directions(self) -> None:
        for entry in self.items:
            size, directions = SETTINGS[entry["difficulty"]]
            self.assertEqual(entry["size"], size, entry["id"])
            self.assertEqual(entry["directions"], directions, entry["id"])

    def test_spread_of_books_and_difficulties(self) -> None:
        self.assertGreaterEqual(len(books_of(self.items)), 8)
        self.assertEqual({entry["difficulty"] for entry in self.items}, {1, 2, 3})

    def test_ids_prompts_and_themes_are_unique(self) -> None:
        for field in ("id", "prompt", "answer"):
            values = [entry[field] for entry in self.items]
            self.assertEqual(len(set(values)), len(values), field)
        for entry in self.items:
            self.assertTrue(entry["id"].startswith("ws-"))
            self.assertTrue(entry["note"].strip())


if __name__ == "__main__":
    unittest.main()
