"""Prove Bible Connections quotes the supplied KJV and keeps unique groups."""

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

SOURCE = ROOT / "research" / "content" / "source" / "bible-kjv-full.md"
PACK = ROOT / "apps" / "mobile" / "assets" / "packs" / "bible_connections_v1.json"


class ConnectionsPackTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.verses = parse_kjv_markdown(SOURCE)
        cls.pack = json.loads(PACK.read_text(encoding="utf-8"))

    def test_each_word_is_in_its_own_group_evidence(self) -> None:
        self.assertFalse(self.pack["independentReview"])
        self.assertTrue(self.pack["explicitCategories"])
        self.assertEqual(self.pack["rightsStatus"], "public-domain")
        active = 0
        for item in self.pack["items"]:
            self.assertIn(item["difficulty"], (1, 2, 3))
            self.assertIsInstance(item["difficulty"], int)
            self.assertEqual(len(item["groups"]), 4)
            if item["withdrawn"]:
                self.assertTrue(item["withdrawnReason"])
                continue
            active += 1
            seen = set()
            for group in item["groups"]:
                self.assertEqual(len(group["words"]), 4)
                combined = "\n".join(entry["text"] for entry in group["evidence"])
                for word in group["words"]:
                    self.assertNotIn(word, seen)
                    seen.add(word)
                    unique_span(combined, word)
                for entry in group["evidence"]:
                    source = self.verses[(entry["book"], entry["chapter"], entry["verse"])]
                    self.assertEqual(entry["text"], source)
        self.assertGreaterEqual(active, 30)

    def test_every_board_has_a_difficulty_and_unique_ids(self) -> None:
        ids = [item["id"] for item in self.pack["items"]]
        self.assertEqual(len(ids), len(set(ids)))
        self.assertNotIn("connections-duplicate-kings", ids)
        for item in self.pack["items"]:
            self.assertIn(item["difficulty"], (1, 2, 3))
            self.assertFalse(item["withdrawn"])

    def test_no_two_groups_or_boards_share_a_word_set(self) -> None:
        groups: dict[frozenset[str], str] = {}
        boards: dict[frozenset[str], str] = {}
        for item in self.pack["items"]:
            words = frozenset(word for group in item["groups"] for word in group["words"])
            self.assertEqual(len(words), 16, item["id"])
            self.assertNotIn(words, boards, f"{item['id']} repeats {boards.get(words)}")
            boards[words] = item["id"]
            for group in item["groups"]:
                key = frozenset(group["words"])
                self.assertNotIn(key, groups, f"{item['id']}/{group['id']} repeats {groups.get(key)}")
                groups[key] = f"{item['id']}/{group['id']}"

    def test_labels_are_named_unique_and_do_not_give_words_away(self) -> None:
        for item in self.pack["items"]:
            labels = [group["label"].lower() for group in item["groups"]]
            self.assertEqual(len(labels), len(set(labels)), item["id"])
            for group in item["groups"]:
                label = group["label"].lower()
                self.assertGreater(len(label.split()), 0)
                for word in group["words"]:
                    folded = " ".join(word.lower().split())
                    self.assertIsNone(
                        re.search(rf"\b{re.escape(folded)}\b", label),
                        f"{item['id']}: label {group['label']!r} contains {word!r}",
                    )

    def test_pack_spreads_across_books(self) -> None:
        counts: Counter[str] = Counter()
        for item in self.pack["items"]:
            for group in item["groups"]:
                for entry in group["evidence"]:
                    counts[entry["book"]] += 1
        self.assertGreaterEqual(len(counts), 6)
        self.assertLessEqual(max(counts.values()) / sum(counts.values()), 0.40)


if __name__ == "__main__":
    unittest.main()
