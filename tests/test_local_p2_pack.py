"""Prove the local P2 pack quotes the supplied KJV and labels fiction."""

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
PACK = ROOT / "apps" / "mobile" / "assets" / "packs" / "local_p2_v1.json"

AUTHORED = (
    "verse-reference",
    "bible-crossword",
    "passage-jigsaw",
    "hidden-bible-names",
    "theme-trail",
    "treasure-hunt",
)


class LocalP2PackTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.verses = parse_kjv_markdown(SOURCE)
        cls.pack = json.loads(PACK.read_text(encoding="utf-8"))

    def game(self, game_id: str) -> dict:
        return next(game for game in self.pack["games"] if game["id"] == game_id)

    def active(self, game_id: str) -> list[dict]:
        return [item for item in self.game(game_id)["items"] if not item["withdrawn"]]

    def test_evidence_is_source_text(self) -> None:
        self.assertFalse(self.pack["independentReview"])
        for game in self.pack["games"]:
            for item in game["items"]:
                self.assertTrue(item["evidence"], item["id"])
                for evidence in item["evidence"]:
                    source = self.verses[(evidence["book"], evidence["chapter"], evidence["verse"])]
                    self.assertEqual(evidence["text"], source, item["id"])
                    if evidence["spanStart"] is not None:
                        self.assertTrue(
                            0 <= evidence["spanStart"] < evidence["spanEnd"] <= len(source), item["id"]
                        )

    def test_authored_modes_have_enough_genuine_items(self) -> None:
        for game_id in AUTHORED:
            items = self.active(game_id)
            self.assertGreaterEqual(len(items), 6, game_id)
            books = Counter(item["evidence"][0]["book"] for item in items)
            self.assertLessEqual(max(books.values()), len(items) / 2, f"{game_id} leans on one book")
            self.assertEqual(len({item["id"] for item in items}), len(items), game_id)
            self.assertEqual(len({item["prompt"] for item in items}), len(items), game_id)

    def test_every_item_has_a_difficulty(self) -> None:
        for game in self.pack["games"]:
            for item in game["items"]:
                self.assertIn(item["difficulty"], (1, 2, 3), item["id"])
                self.assertNotIsInstance(item["difficulty"], bool)

    def test_pick_one_items_are_sound(self) -> None:
        for game in self.pack["games"]:
            if game["kind"] != "choose":
                continue
            for item in game["items"]:
                self.assertEqual(len(set(item["options"])), len(item["options"]), item["id"])
                self.assertIn(item["answer"], item["options"], item["id"])
                if game["id"] != "yes-no-unknown":
                    self.assertIsNone(
                        re.search(rf"\b{re.escape(item['answer'])}\b", item["prompt"], re.I), item["id"]
                    )

    def test_references_are_real_and_quotes_sit_in_one_verse(self) -> None:
        for game_id in ("verse-reference", "theme-trail", "treasure-hunt"):
            for item in self.active(game_id):
                for option in item["options"]:
                    match = re.fullmatch(r"(.+) (\d+)(?::(\d+))?", option)
                    self.assertIsNotNone(match, option)
                    book, chapter, verse = match.group(1), int(match.group(2)), match.group(3)
                    if verse:
                        self.assertIn((book, chapter, int(verse)), self.verses, option)
                    else:
                        self.assertTrue(any(k[0] == book and k[1] == chapter for k in self.verses), option)
                evidence = item["evidence"][0]
                self.assertEqual(
                    item["answer"],
                    evidence["reference"] if ":" in item["answer"] else f"{evidence['book']} {evidence['chapter']}",
                    item["id"],
                )
        for item in self.active("verse-reference"):
            evidence = item["evidence"][0]
            phrase = evidence["text"][evidence["spanStart"]:evidence["spanEnd"]]
            self.assertIn(phrase, item["prompt"])
            holders = [key for key, text in self.verses.items() if phrase in text]
            self.assertEqual(
                holders, [(evidence["book"], evidence["chapter"], evidence["verse"])], item["id"]
            )

    def test_crossword_clues_match_their_answers(self) -> None:
        items = self.active("bible-crossword")
        ruth = next(item for item in items if item["id"] == "cross-ruth")
        self.assertEqual(ruth["answer"], "Ruth")
        counts = {1: "one", 3: "three", 4: "four", 5: "five", 6: "six", 7: "seven"}
        for item in items:
            answer = item["answer"]
            self.assertTrue(item["prompt"].startswith(f"Across, {counts[len(answer)]} letters: "), item["id"])
            self.assertIsNone(re.search(rf"\b{answer}\b", item["prompt"], re.I), item["id"])
            self.assertIn(answer, item["evidence"][0]["text"], item["id"])

    def test_jigsaw_answers_are_consecutive_verses_in_order(self) -> None:
        for item in self.active("passage-jigsaw"):
            evidence = item["evidence"]
            self.assertIn(len(evidence), (3, 4), item["id"])
            self.assertEqual(item["answer"], [entry["text"] for entry in evidence], item["id"])
            self.assertEqual(sorted(item["options"]), sorted(item["answer"]), item["id"])
            self.assertEqual(len(set(item["options"])), len(item["options"]), item["id"])
            self.assertEqual({(e["book"], e["chapter"]) for e in evidence}.__len__(), 1, item["id"])
            verse_numbers = [entry["verse"] for entry in evidence]
            self.assertEqual(verse_numbers, list(range(verse_numbers[0], verse_numbers[0] + len(verse_numbers))))

    def test_hidden_names_hide_one_name_in_a_sentence_that_is_not_scripture(self) -> None:
        items = self.active("hidden-bible-names")
        self.assertGreaterEqual(len({item["answer"] for item in items}), 6)
        jonah = next(item for item in items if item["id"] == "hidden-jonah")
        self.assertEqual(jonah["answer"], "Jonah")
        for item in items:
            self.assertIn("not scripture", item["prompt"])
            sentence = item["prompt"].split("hidden across the words: ", 1)[1]
            self.assertFalse(any(sentence in text for text in self.verses.values()), sentence)
            folded = re.sub(r"[^a-z]", "", sentence.lower())
            name = item["answer"].lower()
            self.assertEqual(folded.count(name), 1, sentence)
            words = re.findall(r"[a-z']+", sentence.lower())
            self.assertFalse(any(name in word for word in words), sentence)
            self.assertIn(item["answer"], item["evidence"][0]["text"], item["id"])

    def test_the_old_filler_is_gone(self) -> None:
        text = PACK.read_text(encoding="utf-8")
        self.assertNotIn("Call Jon ahead of the others", text)
        for game in self.pack["games"]:
            for item in game["items"]:
                self.assertNotEqual(item["evidence"][0]["book"], "1 Chronicles", item["id"])


if __name__ == "__main__":
    unittest.main()
