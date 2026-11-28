"""Prove the open-answer content quotes the supplied KJV and keeps its answers out of the prompts."""

from __future__ import annotations

import re
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "scripts"))

from content_open_answer import games  # noqa: E402
from pack_items import books_of, has_word, load_verses, validate_games  # noqa: E402

ORDER = ["explain-it-simply", "teach-the-scholar", "bible-analogy", "retell-the-story"]

ANALOGY_NAMES = {
    "analogy-years-later": ["Joseph", "Jacob", "Egypt"],
    "analogy-quiet-prayer": ["Hannah", "Eli", "Samuel"],
    "analogy-office-door": ["Esther", "Mordecai", "Haman", "Ahasuerus"],
    "analogy-bus-home": ["prodigal", "father", "son"],
    "analogy-shared-snack": ["Jesus", "Andrew", "disciples", "loaves", "fishes"],
    "analogy-wise-mayor": ["Solomon", "David", "Gibeon"],
    "analogy-helper-cleaner": ["Naaman", "Elisha", "Syria", "leprosy"],
    "analogy-lost-bead": ["coin", "silver", "candle"],
    "analogy-wrong-bus": ["Jonah", "Nineveh", "Tarshish"],
    "analogy-open-window": ["Daniel", "Darius", "lions"],
    "analogy-staying-put": ["Ruth", "Naomi", "Moab", "Orpah"],
    "analogy-borrowed-gear": ["David", "Goliath", "Saul", "sling"],
}


class OpenAnswerContentTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.verses = load_verses()
        cls.games = {game["id"]: game for game in games(cls.verses)}

    def test_four_games_in_order(self) -> None:
        self.assertEqual(list(self.games), ORDER)
        self.assertEqual(self.games["explain-it-simply"]["title"], "Explain It Simply")
        self.assertEqual(self.games["teach-the-scholar"]["title"], "Teach the Confused Scholar")
        self.assertEqual(self.games["bible-analogy"]["title"], "Bible Analogy Challenge")
        self.assertEqual(self.games["retell-the-story"]["title"], "Retell the Story")
        for game_id, kind, size, mechanic in [
            ("explain-it-simply", "choose", 5, "explain"),
            ("teach-the-scholar", "choose", 5, "scholar"),
            ("bible-analogy", "choose", 5, "analogy"),
            ("retell-the-story", "order", 3, "retell"),
        ]:
            game = self.games[game_id]
            self.assertEqual((game["kind"], game["roundSize"], game["mechanic"]), (kind, size, mechanic))

    def test_shared_shape(self) -> None:
        self.assertEqual(validate_games(list(self.games.values())), [])
        for game_id, game in self.games.items():
            items = game["items"]
            self.assertGreaterEqual(len(items), 10, game_id)
            self.assertGreaterEqual(len(books_of(items)), 7, game_id)
            self.assertEqual({entry["difficulty"] for entry in items}, {1, 2, 3}, game_id)
            self.assertEqual(len({entry["id"] for entry in items}), len(items), game_id)
            self.assertEqual(len({entry["prompt"] for entry in items}), len(items), game_id)
            for entry in items:
                self.assertIs(entry["reflect"], True, entry["id"])
                self.assertFalse(entry["withdrawn"], entry["id"])
                for node in entry["evidence"]:
                    key = (node["book"], node["chapter"], node["verse"])
                    self.assertEqual(node["text"], self.verses[key], entry["id"])

    def test_books_cover_both_testaments(self) -> None:
        new_testament = {"Matthew", "Mark", "Luke", "John", "Acts", "Romans", "Philippians", "James"}
        for game_id, game in self.games.items():
            books = books_of(game["items"])
            self.assertTrue(books & new_testament, game_id)
            self.assertTrue(books - new_testament, game_id)

    def test_explain_it_simply(self) -> None:
        for entry in self.games["explain-it-simply"]["items"]:
            self.assertTrue(entry["id"].startswith("explain-"))
            self.assertIs(entry["showPassage"], True)
            self.assertTrue(entry["prompt"].endswith("Which sentence says the main point in plain words?"))
            self.assertEqual(len(entry["options"]), 4)
            self.assertNotIn(entry["answer"], entry["prompt"])
            self.assertLessEqual(len(entry["evidence"]), 4)
            first = entry["evidence"][0]
            for node in entry["evidence"]:
                self.assertEqual(node["book"], first["book"], entry["id"])
                self.assertEqual(node["chapter"], first["chapter"], entry["id"])
            verse_numbers = [node["verse"] for node in entry["evidence"]]
            self.assertEqual(verse_numbers, sorted(set(verse_numbers)), entry["id"])
            self.assertIn(f"Read {first['book']} {first['chapter']}:", entry["prompt"])

    def test_teach_the_scholar(self) -> None:
        for entry in self.games["teach-the-scholar"]["items"]:
            self.assertTrue(entry["id"].startswith("scholar-"))
            self.assertEqual(len(entry["options"]), 4, entry["id"])
            self.assertTrue(entry["prompt"].startswith("A study note says: '"), entry["id"])
            self.assertRegex(entry["prompt"], r"Which correction does .+ support\?$")
            self.assertNotIn(entry["answer"], entry["prompt"])
            self.assertTrue(entry["note"].startswith("Thank"), entry["id"])
            claim = re.match(r"A study note says: '(.*)' Which correction", entry["prompt"]).group(1)
            self.assertNotIn(claim, entry["options"], entry["id"])

    def test_bible_analogy(self) -> None:
        items = self.games["bible-analogy"]["items"]
        self.assertEqual({entry["id"] for entry in items}, set(ANALOGY_NAMES))
        for entry in items:
            self.assertIn("made up", entry["prompt"])
            self.assertEqual(len(entry["options"]), 4)
            self.assertEqual(len(set(entry["options"])), 4)
            for name in ANALOGY_NAMES[entry["id"]]:
                self.assertFalse(has_word(entry["prompt"], name), f"{entry['id']} names {name}")
            self.assertTrue(entry["note"].startswith("The scene is not scripture."))
            self.assertIn("Other comparisons are possible", entry["note"])

    def test_retell_the_story(self) -> None:
        for entry in self.games["retell-the-story"]["items"]:
            self.assertTrue(entry["id"].startswith("retell-"))
            steps = entry["answer"]
            self.assertIn(len(steps), (4, 5), entry["id"])
            self.assertEqual(entry["options"], steps)
            self.assertEqual(len(set(steps)), len(steps))
            self.assertEqual(len(entry["evidence"]), len(steps), entry["id"])
            positions = [(node["chapter"], node["verse"]) for node in entry["evidence"]]
            self.assertEqual(positions, sorted(set(positions)), entry["id"])
            self.assertEqual(len({node["book"] for node in entry["evidence"]}), 1, entry["id"])
            for step in steps:
                self.assertIsNone(re.search(r"\d", step), step)
                self.assertIsNone(re.search(r"\b(first|then|next|finally|last)\b", step, re.IGNORECASE), step)


if __name__ == "__main__":
    unittest.main()
