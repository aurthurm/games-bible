"""Prove Who Am I? evidence quotes the supplied KJV and clues hide the name."""

from __future__ import annotations

import json
import re
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "scripts"))

from kjv_md import parse_kjv_markdown  # noqa: E402

SOURCE = ROOT / "research" / "content" / "source" / "bible-kjv-full.md"
PACK = ROOT / "apps" / "mobile" / "assets" / "packs" / "who_am_i_v1.json"


def leaks(text: str, name: str) -> bool:
    return re.search(rf"\b{re.escape(name)}\b", text, re.IGNORECASE) is not None


class WhoAmIPackTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.verses = parse_kjv_markdown(SOURCE)
        cls.pack = json.loads(PACK.read_text(encoding="utf-8"))

    def test_evidence_is_exact_and_clues_hide_the_name(self) -> None:
        self.assertFalse(self.pack["portraits"])
        self.assertFalse(self.pack["independentReview"])
        self.assertTrue(self.pack["practiceOnly"])
        self.assertEqual(self.pack["rightsStatus"], "public-domain")
        self.assertEqual(self.pack["scoring"]["byCluesRevealed"], [100, 80, 60, 40, 20])
        self.assertEqual(self.pack["scoring"]["incorrect"], 0)
        active = 0
        for item in self.pack["items"]:
            self.assertEqual(len(item["clues"]), 5)
            if item["withdrawn"]:
                self.assertTrue(item["withdrawnReason"])
            else:
                active += 1
            hidden = [item["identity"], *item["aliases"], *item.get("hidden", [])]
            for entry in item["clues"]:
                evidence = self.verses[(entry["book"], entry["chapter"], entry["verse"])]
                self.assertEqual(entry["evidence"], evidence)
                for name in hidden:
                    self.assertFalse(leaks(entry["text"], name), f"{item['id']} leaks {name}")
        self.assertGreaterEqual(active, 3)

    def test_john_people_hide_ambiguous_names(self) -> None:
        john = [
            item
            for item in self.pack["items"]
            if item.get("book") == "John" and not item["withdrawn"]
        ]
        self.assertGreaterEqual(len(john), 12)
        by_id = {item["id"]: item for item in john}
        bare_names = {
            "who-jhn-mary-bethany": "Mary",
            "who-jhn-mary-magdalene": "Mary",
            "who-jhn-baptist": "John",
            "who-jhn-judas": "Judas",
        }
        for item in john:
            self.assertEqual(len(item["clues"]), 5)
            for entry in item["clues"]:
                self.assertEqual(entry["book"], "John")
                self.assertTrue(entry["verseId"].startswith("kjv-pce-source-v1:JHN."))
        for item_id, bare in bare_names.items():
            item = by_id[item_id]
            self.assertNotIn(bare, [item["identity"], *item["aliases"]])
            self.assertIn(bare, item["hidden"])
            self.assertIn(bare, item["rejected"])

    def test_active_items_have_teaching_and_withdrawn_items_stay_out(self) -> None:
        active = 0
        for item in self.pack["items"]:
            self.assertNotIn("learned", item)
            hidden = [item["identity"], *item["aliases"], *item.get("hidden", [])]
            if item["withdrawn"]:
                self.assertTrue(item["withdrawnReason"])
                self.assertNotIn("teaching", item)
                continue
            active += 1
            teaching = item["teaching"]
            self.assertIsInstance(teaching, str)
            self.assertTrue(teaching.strip())
            for entry in item["clues"]:
                for name in hidden:
                    self.assertFalse(leaks(entry["text"], name), f"{item['id']} leaks {name}")
        self.assertGreaterEqual(active, 30)

    def test_old_testament_people_are_present_and_clues_get_easier(self) -> None:
        old_testament_books = {
            "Genesis", "Exodus", "Joshua", "Judges", "Ruth", "1 Samuel", "2 Samuel",
            "1 Kings", "2 Kings", "Nehemiah", "Esther", "Job", "Daniel",
        }
        active = [item for item in self.pack["items"] if not item["withdrawn"]]
        old_testament = [
            item for item in active
            if item["clues"][-1]["book"] in old_testament_books
        ]
        self.assertGreaterEqual(len(old_testament), 20)
        ids = {item["id"] for item in active}
        self.assertEqual(len(ids), len(active))
        for needed in ("who-abraham", "who-esther", "who-daniel", "who-elijah", "who-noah"):
            self.assertIn(needed, ids)
        for item in active:
            self.assertIn(item["difficulty"], (1, 2, 3), item["id"])
            self.assertGreaterEqual(len(item["clues"]), 4)

    def test_first_clue_does_not_give_the_person_away(self) -> None:
        by_id = {item["id"]: item for item in self.pack["items"]}
        mary = by_id["who-mary-mother-of-jesus"]
        first = mary["clues"][0]["text"]
        self.assertNotIn("conceive", first)
        self.assertNotIn("call him Jesus", first)
        self.assertEqual(mary["clues"][-1]["reference"], "Luke 1:31")
        # The first clue must not already carry a giveaway marker word.
        giveaways = {
            "who-moses": ["bulrushes", "Pharaoh"],
            "who-paul": ["Damascus", "Tarsus", "Gamaliel"],
            "who-jhn-judas": ["betray"],
            "who-joseph-son-of-jacob": ["coat of many colours"],
            "who-jhn-mary-bethany": ["anointed", "ointment"],
        }
        for item_id, words in giveaways.items():
            first = by_id[item_id]["clues"][0]["text"]
            for word in words:
                self.assertNotIn(word.lower(), first.lower(), item_id)


if __name__ == "__main__":
    unittest.main()
