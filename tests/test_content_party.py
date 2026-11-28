"""Prove the party and duel content quotes the supplied KJV and meets its shape rules."""

from __future__ import annotations

import re
import sys
import unittest
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "scripts"))

import content_party  # noqa: E402
from pack_items import books_of, has_word, load_verses, ref_exists, validate_games  # noqa: E402

STOP = {"a", "an", "the", "of", "in", "and", "at", "on", "to", "with", "up", "my", "his", "her"}
OLD_TESTAMENT = {"Genesis", "Exodus", "Joshua", "1 Samuel", "1 Kings", "Nehemiah", "Esther", "Daniel", "Ruth",
                 "Jonah", "Psalm"}
NEW_TESTAMENT = {"Matthew", "Mark", "Luke", "John", "Acts", "Hebrews"}


def words(text: str) -> list[str]:
    return re.findall(r"[a-z']+", text.lower())


class ContentPartyTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.verses = load_verses()
        cls.games = content_party.games(cls.verses)
        cls.by_id = {game["id"]: game for game in cls.games}

    def items(self, game_id: str) -> list[dict]:
        return self.by_id[game_id]["items"]

    def verse_words(self, item: dict) -> set[str]:
        return {word for node in item["evidence"] for word in words(node["text"])}

    def test_order_and_shape(self) -> None:
        self.assertEqual([game["id"] for game in self.games],
                         ["bible-taboo", "charades", "draw-and-guess", "team-relay", "adaptive-duel"])
        shapes = {
            "bible-taboo": ("Bible Taboo", "act", 6, "taboo"),
            "charades": ("Bible Charades", "act", 6, "charades"),
            "draw-and-guess": ("Draw and Guess", "act", 6, "draw"),
            "team-relay": ("Team Bible Relay", "choose", 6, "relay"),
            "adaptive-duel": ("Adaptive Bible Duel", "choose", 5, "duel"),
        }
        for game in self.games:
            title, kind, size, mechanic = shapes[game["id"]]
            self.assertEqual((game["title"], game["kind"], game["roundSize"], game["mechanic"]),
                             (title, kind, size, mechanic))

    def test_shared_validator(self) -> None:
        self.assertEqual(validate_games(self.games), [])

    def test_every_game_basics(self) -> None:
        for game in self.games:
            items = game["items"]
            ids = [item["id"] for item in items]
            prompts = [item["prompt"] for item in items]
            self.assertEqual(len(set(ids)), len(ids), game["id"])
            self.assertEqual(len(set(prompts)), len(prompts), game["id"])
            self.assertEqual({item["difficulty"] for item in items}, {1, 2, 3}, game["id"])
            for item in items:
                self.assertTrue(item["evidence"], item["id"])
                self.assertFalse(item["withdrawn"], item["id"])
                for node in item["evidence"]:
                    self.assertEqual(node["text"], self.verses[(node["book"], node["chapter"], node["verse"])],
                                     item["id"])

    def test_book_spread(self) -> None:
        minimum = {"bible-taboo": 7, "charades": 7, "draw-and-guess": 7, "team-relay": 4, "adaptive-duel": 8}
        for game_id, books in minimum.items():
            used = books_of(self.items(game_id))
            self.assertGreaterEqual(len(used), books, game_id)
        for game_id in ("bible-taboo", "charades", "draw-and-guess", "adaptive-duel"):
            used = books_of(self.items(game_id))
            self.assertTrue(used & OLD_TESTAMENT, game_id)
            self.assertTrue(used & NEW_TESTAMENT, game_id)

    def test_taboo(self) -> None:
        items = self.items("bible-taboo")
        self.assertGreaterEqual(len(items), 12)
        self.assertEqual(len({item["term"] for item in items}), len(items))
        counts = Counter(item["category"] for item in items)
        self.assertGreaterEqual(counts["person"], 5)
        self.assertGreaterEqual(counts["event"], 3)
        self.assertGreaterEqual(counts["object"], 3)
        self.assertEqual(set(counts), {"person", "event", "object"})
        for item in items:
            term, taboo = item["term"], item["taboo"]
            self.assertTrue(item["id"].startswith("taboo-"))
            self.assertEqual(item["prompt"], f"Term: {term}. Do not say: {', '.join(taboo)}.")
            self.assertTrue(3 <= len(taboo) <= 5, item["id"])
            self.assertEqual(len(set(word.lower() for word in taboo)), len(taboo), item["id"])
            term_words = [word for word in words(term) if word not in STOP]
            for word in taboo:
                self.assertNotEqual(word.lower(), term.lower(), item["id"])
                for part in term_words:
                    self.assertNotIn(part, word.lower(), item["id"])
                    self.assertNotIn(word.lower(), words(term), item["id"])
            self.assertIn("does not listen", item["note"])
            self.assertIn("person in the room", item["note"])
            self.assertTrue(any(node["reference"] in item["note"] for node in item["evidence"]), item["id"])
            found = self.verse_words(item)
            if item["category"] == "person":
                self.assertIn(term_words[-1], found, item["id"])
            else:
                self.assertTrue(any(part in found for part in term_words), item["id"])

    def test_charades(self) -> None:
        items = self.items("charades")
        self.assertGreaterEqual(len(items), 12)
        for item in items:
            self.assertTrue(item["id"].startswith("charade-"))
            self.assertEqual(item["prompt"], f"Act out: {item['action']}")
            self.assertIn(item["category"], {"person", "event", "object"})
            self.assertFalse(has_word(item["action"], item["answer"]), item["id"])
            self.assertFalse(has_word(item["prompt"], item["answer"]), item["id"])
            self.assertIn("No camera", item["note"])
            self.assertIn(item["evidence"][0]["reference"], item["note"])

    def test_draw(self) -> None:
        items = self.items("draw-and-guess")
        self.assertGreaterEqual(len(items), 12)
        for item in items:
            self.assertTrue(item["id"].startswith("draw-"))
            self.assertEqual(item["prompt"], f"Draw: {item['drawable']}")
            content = [word for word in words(item["drawable"]) if word not in STOP]
            self.assertTrue(any(word in self.verse_words(item) for word in content), item["id"])
            guesses = item["guesses"]
            self.assertTrue(3 <= len(guesses) <= 4, item["id"])
            for guess in guesses:
                self.assertEqual(guess, guess.lower(), item["id"])
                self.assertNotIn(guess, content, item["id"])
                self.assertNotEqual(guess, item["drawable"].lower(), item["id"])
            self.assertIn("not saved", item["note"])
            self.assertIn(item["evidence"][0]["reference"], item["note"])

    def test_relay(self) -> None:
        items = self.items("team-relay")
        self.assertEqual(len(items), 12)
        chains = [item["chain"] for item in items]
        self.assertEqual(len(set(chains)), 4)
        for start in range(0, 12, 3):
            group = items[start:start + 3]
            self.assertEqual(len({item["chain"] for item in group}), 1)
            self.assertEqual([item["stage"] for item in group], [1, 2, 3])
            for item in group:
                self.assertEqual(item["id"], f"relay-{item['chain'].lower()}-{item['stage']}")
        labels = {1: "Stage 1: Name the person", 2: "Stage 2: Finish the verse order",
                  3: "Stage 3: Find the evidence"}
        for item in items:
            self.assertEqual(item["stageLabel"], labels[item["stage"]])
            self.assertEqual(len(item["options"]), 4)
            self.assertIn(item["answer"], item["options"])
            if item["stage"] == 3:
                for option in item["options"]:
                    self.assertTrue(ref_exists(self.verses, option), option)
                self.assertIn(item["answer"], {node["reference"] for node in item["evidence"]})
            if item["stage"] == 2:
                texts = [node["text"] for node in item["evidence"]]
                self.assertTrue(any(item["answer"] in text for text in texts), item["id"])
                book = item["evidence"][0]["book"]
                book_text = " ".join(text for key, text in self.verses.items() if key[0] == book)
                for option in item["options"]:
                    self.assertIn(option, book_text, item["id"])
        self.assertGreaterEqual(len(books_of(items)), 4)

    def test_duel(self) -> None:
        items = self.items("adaptive-duel")
        self.assertEqual(len(items), 15)
        counts = Counter(item["difficulty"] for item in items)
        self.assertEqual(counts, {1: 5, 2: 5, 3: 5})
        for item in items:
            self.assertTrue(item["id"].startswith("duel-"))
            self.assertEqual(len(item["options"]), 4)
            self.assertIn(item["answer"], item["options"])
            self.assertNotRegex(item["prompt"], r"(?i)\b(level|opponent|bot)\b")
        self.assertGreaterEqual(len(books_of(items)), 8)

    def test_answers_are_balanced(self) -> None:
        import copy

        from pack_common import finalize

        pack = finalize({"games": copy.deepcopy(self.games)})
        for game_id in ("team-relay", "adaptive-duel"):
            game = next(entry for entry in pack["games"] if entry["id"] == game_id)
            positions = Counter(item["options"].index(item["answer"]) for item in game["items"])
            self.assertLessEqual(max(positions.values()) / len(game["items"]), 0.5, game_id)


if __name__ == "__main__":
    unittest.main()
