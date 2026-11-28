"""No pack is padded. A game with too little real content is hidden, not filled.

This file keeps its old name. Before, it asserted ten items per game, which the
padding script satisfied with templated 1 Chronicles filler. Now it asserts the
opposite: the padding script is gone, no filler id is left, every game that
is not hidden has at least six genuine items, and every hidden game says why.
"""

from __future__ import annotations

import json
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "scripts"))

from pack_common import HIDDEN_GAMES, games_of  # noqa: E402

PACKS = ROOT / "apps" / "mobile" / "assets" / "packs"
MINIMUM_VISIBLE = 6


def _active(items: list[dict]) -> int:
    return sum(1 for item in items if not item.get("withdrawn"))


def _games() -> list[tuple[str, str, list[dict], dict]]:
    found = []
    for path in sorted(PACKS.glob("*.json")):
        pack = json.loads(path.read_text(encoding="utf-8"))
        for game_id, items, holder in games_of(pack):
            found.append((path.name, game_id, items, holder))
    return found


class NoFillerTest(unittest.TestCase):
    def test_padding_script_is_gone_and_unused(self) -> None:
        self.assertFalse((ROOT / "scripts" / "minimum_ten.py").exists())
        for script in (ROOT / "scripts").glob("build_*.py"):
            self.assertNotIn("minimum_ten", script.read_text(encoding="utf-8"), script.name)

    def test_no_item_has_a_filler_id(self) -> None:
        filler = [
            f"{game_id}/{item['id']}"
            for _, game_id, items, _ in _games()
            for item in items
            if "plus-" in str(item["id"])
        ]
        self.assertEqual(filler, [])

    def test_every_visible_game_has_enough_real_items(self) -> None:
        short = [
            f"{game_id} {_active(items)}"
            for _, game_id, items, holder in _games()
            if not holder.get("hidden") and _active(items) < MINIMUM_VISIBLE
        ]
        self.assertEqual(short, [])

    def test_hidden_games_say_why_and_match_the_decision_list(self) -> None:
        hidden = {game_id: holder for _, game_id, _, holder in _games() if holder.get("hidden")}
        for game_id, holder in hidden.items():
            self.assertTrue(holder.get("hiddenReason"), game_id)
            self.assertIn(game_id, HIDDEN_GAMES, game_id)
        for game_id in HIDDEN_GAMES:
            self.assertIn(game_id, hidden, game_id)

    def test_every_item_has_a_difficulty(self) -> None:
        bad = [
            f"{game_id}/{item['id']}"
            for _, game_id, items, _ in _games()
            for item in items
            if item.get("difficulty") not in (1, 2, 3)
        ]
        self.assertEqual(bad, [])


if __name__ == "__main__":
    unittest.main()
