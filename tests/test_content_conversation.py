"""Prove the conversation games quote the supplied KJV and never leak their answers."""

from __future__ import annotations

import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "scripts"))

from content_conversation import games  # noqa: E402
from pack_items import books_of, has_word, load_verses, span_text, validate_games  # noqa: E402

ASK_ALIASES = {
    "ask-joseph": ["Joseph"],
    "ask-david": ["David"],
    "ask-esther": ["Esther", "Hadassah"],
    "ask-ruth": ["Ruth"],
    "ask-daniel": ["Daniel"],
    "ask-jonah": ["Jonah", "Jonas"],
    "ask-paul": ["Paul", "Saul"],
    "ask-elijah": ["Elijah", "Elias"],
    "ask-noahs-ark": ["Noah's ark", "the ark", "ark", "Noah"],
    "ask-jordan": ["The Jordan", "Jordan", "the river Jordan"],
}


class ConversationContentTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.verses = load_verses()
        cls.games = games(cls.verses)
        cls.by_id = {game["id"]: game for game in cls.games}

    def verse(self, node: dict) -> str:
        return self.verses[(node["book"], node["chapter"], node["verse"])]

    def test_game_order_and_shape(self) -> None:
        self.assertEqual([game["id"] for game in self.games],
                         ["yes-no-unknown", "witness-interview", "reviewed-riddle"])
        expected = {
            "yes-no-unknown": ("Ask Twenty Questions", 5, "ask"),
            "witness-interview": ("Witness Interview", 4, "interview"),
            "reviewed-riddle": ("Bible Riddles", 5, "riddle"),
        }
        for game in self.games:
            title, size, mechanic = expected[game["id"]]
            self.assertEqual(game["title"], title)
            self.assertEqual(game["kind"], "choose")
            self.assertEqual(game["roundSize"], size)
            self.assertEqual(game["mechanic"], mechanic)

    def test_shared_rules_hold_for_each_game(self) -> None:
        for game in self.games:
            items = game["items"]
            with self.subTest(game=game["id"]):
                self.assertGreaterEqual(len(items), 10)
                self.assertEqual(validate_games([game]), [])
                books = books_of(items)
                self.assertGreaterEqual(len(books), 6)
                self.assertEqual({item["difficulty"] for item in items}, {1, 2, 3})
                self.assertEqual(len({item["id"] for item in items}), len(items))
                self.assertEqual(len({item["prompt"] for item in items}), len(items))

    def test_every_game_cites_both_testaments(self) -> None:
        new = {"Matthew", "Mark", "Luke", "John", "Acts", "Romans", "Philippians", "1 Corinthians"}
        for game in self.games:
            books = books_of(game["items"])
            with self.subTest(game=game["id"]):
                self.assertTrue(books & new, "no New Testament evidence")
                self.assertTrue(books - new, "no Old Testament evidence")

    def test_item_evidence_is_the_kjv(self) -> None:
        for game in self.games:
            for entry in game["items"]:
                self.assertTrue(entry["evidence"])
                for node in entry["evidence"]:
                    self.assertEqual(node["text"], self.verse(node), entry["id"])

    def test_ask_menus(self) -> None:
        items = self.by_id["yes-no-unknown"]["items"]
        self.assertGreaterEqual(len(items), 10)
        for entry in items:
            item_id = entry["id"]
            names = ASK_ALIASES[item_id]
            ask = entry["ask"]
            questions = ask["questions"]
            with self.subTest(item=item_id):
                self.assertEqual(ask["limit"], 6)
                self.assertEqual(len(entry["options"]), 5)
                self.assertGreaterEqual(len(entry["evidence"]), 2)
                self.assertTrue(12 <= len(questions) <= 14)
                counts = {"yes": 0, "no": 0, "unknown": 0}
                ruled = {name: 0 for name in entry["options"] if name != entry["answer"]}
                self.assertEqual(len({question["id"] for question in questions}), len(questions))
                for question in questions:
                    counts[question["answer"]] += 1
                    for name in names:
                        self.assertFalse(has_word(question["text"], name), question["text"])
                        self.assertFalse(has_word(question["reply"], name), question["reply"])
                    self.assertTrue(question["reply"])
                    if question["answer"] == "unknown":
                        self.assertEqual(question["evidence"], [])
                        self.assertEqual(question["rulesOut"], [])
                        continue
                    self.assertIn(question["answer"], ("yes", "no"))
                    self.assertTrue(question["evidence"], question["text"])
                    for node in question["evidence"]:
                        self.assertEqual(node["text"], self.verse(node))
                    for name in question["rulesOut"]:
                        self.assertIn(name, ruled)
                        ruled[name] += 1
                self.assertGreaterEqual(counts["yes"], 4)
                self.assertGreaterEqual(counts["no"], 3)
                self.assertGreaterEqual(counts["unknown"], 3)
                for name, count in ruled.items():
                    self.assertGreaterEqual(count, 2, f"{item_id}: {name}")

    def test_ask_covers_persons_and_things(self) -> None:
        answers = {entry["answer"] for entry in self.by_id["yes-no-unknown"]["items"]}
        self.assertIn("Noah's ark", answers)
        self.assertIn("The Jordan", answers)
        self.assertGreaterEqual(len(answers), 10)

    def test_witness_interviews(self) -> None:
        items = self.by_id["witness-interview"]["items"]
        self.assertGreaterEqual(len(items), 10)
        for entry in items:
            item_id = entry["id"]
            answer = entry["answer"]
            interview = entry["interview"]
            questions = interview["questions"]
            with self.subTest(item=item_id):
                self.assertTrue(entry["prompt"].startswith("Case file (fictional witness):"))
                self.assertFalse(has_word(entry["prompt"], answer))
                self.assertIn("fictional", entry["witness"]["intro"])
                self.assertFalse(has_word(entry["witness"]["intro"], answer))
                self.assertTrue(entry["witness"]["name"].startswith("A fictional"))
                self.assertEqual(len(entry["options"]), 4)
                self.assertEqual(interview["limit"], 3)
                self.assertEqual(len(questions), 6)
                ids = [question["id"] for question in questions]
                self.assertEqual(len(set(ids)), 6)
                self.assertTrue(set(interview["keys"]) <= set(ids))
                self.assertGreaterEqual(len(interview["keys"]), 2)
                self.assertEqual(interview["keys"], [q["id"] for q in questions if q["clue"]])
                for question in questions:
                    node = question["evidence"]
                    self.assertIsInstance(node, dict)
                    self.assertEqual(node["text"], self.verse(node))
                    self.assertEqual(question["reply"], span_text(node))
                    self.assertIn(question["reply"], self.verse(node))
                    self.assertTrue(5 <= len(question["reply"].split()) <= 25, question["reply"])
                    self.assertFalse(has_word(question["text"], answer), question["text"])
                    if not question["clue"]:
                        self.assertFalse(has_word(question["reply"], answer), question["reply"])
                cited = {(node["book"], node["chapter"], node["verse"]) for node in entry["evidence"]}
                for question in questions:
                    node = question["evidence"]
                    self.assertIn((node["book"], node["chapter"], node["verse"]), cited)

    def test_riddles(self) -> None:
        items = self.by_id["reviewed-riddle"]["items"]
        self.assertGreaterEqual(len(items), 10)
        for entry in items:
            hidden = [entry["answer"], *entry.get("aliases", [])]
            with self.subTest(item=entry["id"]):
                self.assertEqual(len(entry["hints"]), 3)
                self.assertEqual(len(set(entry["hints"])), 3)
                self.assertEqual(len(entry["options"]), 4)
                for name in hidden:
                    self.assertFalse(has_word(entry["prompt"], name), entry["prompt"])
                    for hint in entry["hints"]:
                        self.assertFalse(has_word(hint, name), hint)
                self.assertTrue(entry["prompt"].rstrip().endswith("?"))


if __name__ == "__main__":
    unittest.main()
