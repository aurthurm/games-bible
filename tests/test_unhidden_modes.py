"""Every mode that was hidden for want of content is now authored, and none is hidden."""

from __future__ import annotations

import json
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "scripts"))

from pack_common import HIDDEN_GAMES, games_of  # noqa: E402

PACKS = ROOT / "apps" / "mobile" / "assets" / "packs"

MECHANICS = {
    "word-search": "word-search",
    "yes-no-unknown": "ask",
    "reviewed-riddle": "riddle",
    "witness-interview": "interview",
    "explain-it-simply": "explain",
    "teach-the-scholar": "scholar",
    "bible-analogy": "analogy",
    "adaptive-duel": "duel",
    "team-relay": "relay",
    "bible-detective": "scene",
    "escape-the-bible-room": "scene",
    "journey-through-the-bible": "journey",
    "character-quest": "quest",
    "artifact-adventure": "artifact",
    "retell-the-story": "retell",
    "bible-taboo": "taboo",
    "charades": "charades",
    "draw-and-guess": "draw",
}

CHAPTER_GAME = "g43-who-knows-the-chapter"


def _games() -> dict[str, tuple[list[dict], dict]]:
    found = {}
    for path in sorted(PACKS.glob("*.json")):
        pack = json.loads(path.read_text(encoding="utf-8"))
        for game_id, items, holder in games_of(pack):
            found[game_id] = ([item for item in items if not item.get("withdrawn")], holder)
    return found


def _books(items: list[dict]) -> set[str]:
    books = set()
    for item in items:
        for node in item.get("evidence", []):
            books.add(node["book"])
        if item.get("book"):
            books.add(item["book"])
    return books


class UnhiddenModesTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.games = _games()

    def test_nothing_is_hidden_any_more(self) -> None:
        self.assertEqual(HIDDEN_GAMES, {})
        for game_id, (_, holder) in self.games.items():
            self.assertFalse(holder.get("hidden"), game_id)
            self.assertNotIn("hiddenReason", holder, game_id)

    def test_each_mode_has_ten_genuine_items_across_books_and_levels(self) -> None:
        for game_id in MECHANICS:
            items, _ = self.games[game_id]
            self.assertGreaterEqual(len(items), 10, game_id)
            self.assertGreaterEqual(len(_books(items)), 4, game_id)
            self.assertEqual({item["difficulty"] for item in items}, {1, 2, 3}, game_id)
            self.assertEqual(len({item["id"] for item in items}), len(items), game_id)

    def test_each_mode_names_its_mechanic(self) -> None:
        for game_id, mechanic in MECHANICS.items():
            _, holder = self.games[game_id]
            self.assertEqual(holder.get("mechanic"), mechanic, game_id)

    def test_who_knows_the_chapter_has_ten_questions_in_at_least_eight_chapters(self) -> None:
        items, holder = self.games[CHAPTER_GAME]
        self.assertFalse(holder.get("hidden"))
        self.assertGreaterEqual(len(items), 8)
        self.assertGreaterEqual(len({item["book"] for item in items}), 6)
        for chapter in items:
            self.assertEqual(len(chapter["questions"]), 10, chapter["id"])

    def test_party_modes_are_acts_and_carry_their_prompt_fields(self) -> None:
        for game_id, field in (("bible-taboo", "term"), ("charades", "action"), ("draw-and-guess", "drawable")):
            items, _ = self.games[game_id]
            for item in items:
                self.assertTrue(item.get(field), f"{game_id}/{item['id']}")
        for item in self.games["bible-taboo"][0]:
            self.assertGreaterEqual(len(item["taboo"]), 3, item["id"])

    def test_the_relay_is_four_chains_of_three_stages(self) -> None:
        items, _ = self.games["team-relay"]
        self.assertEqual(len(items), 12)
        self.assertEqual([item["stage"] for item in items], [1, 2, 3] * 4)
        self.assertEqual(len({item["chain"] for item in items}), 4)

    def test_the_duel_pool_is_split_over_the_three_levels(self) -> None:
        items, _ = self.games["adaptive-duel"]
        for level in (1, 2, 3):
            self.assertGreaterEqual(sum(1 for item in items if item["difficulty"] == level), 4, level)

    def test_scene_modes_carry_hotspots_and_a_solution_path(self) -> None:
        for game_id in ("bible-detective", "escape-the-bible-room"):
            for item in self.games[game_id][0]:
                scene = item["scene"]
                ids = [spot["id"] for spot in scene["hotspots"]]
                self.assertEqual(len(set(ids)), len(ids), item["id"])
                self.assertTrue(set(scene["need"]) <= set(ids), item["id"])
                self.assertTrue(scene["need"], item["id"])

    def test_character_quest_follows_more_than_ruth(self) -> None:
        people = {item["character"] for item in self.games["character-quest"][0]}
        self.assertIn("Ruth", people)
        self.assertGreaterEqual(len(people), 3)


if __name__ == "__main__":
    unittest.main()
