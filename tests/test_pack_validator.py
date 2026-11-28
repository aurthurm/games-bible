"""Run the shared pack validator over every pack, and prove each rule can fail."""

from __future__ import annotations

import copy
import sys
import unittest
import warnings
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "scripts"))

import pack_validator as v  # noqa: E402
from pack_common import finalize  # noqa: E402


def _choose(item_id: str, prompt: str, answer: str, options: list[str], **extra) -> dict:
    return {
        "id": item_id,
        "prompt": prompt,
        "options": options,
        "answer": answer,
        "difficulty": 1,
        "withdrawn": False,
        "withdrawnReason": None,
        **extra,
    }


def _pack(items: list[dict]) -> dict:
    return {"games": [{"id": "demo", "title": "Demo", "kind": "choose", "items": items}]}


def _rules(report: v.Report) -> set[str]:
    return {line[1 : line.index("]")] for line in report.errors}


class RealPacksTest(unittest.TestCase):
    def test_every_pack_passes_the_validator(self) -> None:
        report = v.validate_all()
        for line in report.warnings:
            warnings.warn(line)
        self.assertEqual(report.errors, [])


class RuleTest(unittest.TestCase):
    def _items(self, count: int = 8) -> list[dict]:
        return [
            _choose(f"q{i}", f"Question number {i}?", f"right{i}", [f"right{i}", f"a{i}", f"b{i}", f"c{i}"])
            for i in range(count)
        ]

    def test_clean_pack_passes_once_finalized(self) -> None:
        pack = finalize(_pack(self._items()))
        self.assertEqual(v.validate_pack(pack).errors, [])

    def test_answer_first_everywhere_fails_balance(self) -> None:
        report = v.validate_pack(_pack(self._items()))
        self.assertIn("balance", _rules(report))

    def test_finalize_balances_and_is_deterministic(self) -> None:
        first = finalize(_pack(self._items(12)))
        second = finalize(_pack(self._items(12)))
        self.assertEqual(first, second)
        positions = [item["options"].index(item["answer"]) for item in first["games"][0]["items"]]
        self.assertLessEqual(max(positions.count(p) for p in range(4)), 3)

    def test_duplicate_options(self) -> None:
        items = self._items()
        items[0]["options"] = ["right0", "a0", "a0", "c0"]
        self.assertIn("options", _rules(v.validate_pack(finalize(_pack(items)))))

    def test_answer_leaks_into_prompt(self) -> None:
        items = self._items()
        items[1]["prompt"] = "Is it right1 or not?"
        self.assertIn("leak", _rules(v.validate_pack(finalize(_pack(items)))))

    def test_duplicate_prompts(self) -> None:
        items = self._items()
        items[2]["prompt"] = items[3]["prompt"] = "Same question?"
        items[2]["answer"] = items[3]["answer"] = "x"
        items[2]["options"] = items[3]["options"] = ["x", "y", "z", "w"]
        self.assertIn("duplicates", _rules(v.validate_pack(finalize(_pack(items)))))

    def test_duplicate_ids(self) -> None:
        items = self._items()
        items[1]["id"] = items[0]["id"]
        self.assertIn("duplicates", _rules(v.validate_pack(finalize(_pack(items)))))

    def test_missing_or_bad_difficulty(self) -> None:
        items = self._items()
        items[0]["difficulty"] = 4
        del items[1]["difficulty"]
        report = v.validate_pack(_pack(items))
        self.assertEqual(sum("[difficulty]" in line for line in report.errors), 2)

    def test_too_few_active_items_unless_hidden(self) -> None:
        pack = finalize(_pack(self._items(3)))
        self.assertIn("min-items", _rules(v.validate_pack(pack)))
        hidden = copy.deepcopy(pack)
        hidden["games"][0]["hidden"] = True
        self.assertIn("hidden", _rules(v.validate_pack(hidden)))
        hidden["games"][0]["hiddenReason"] = "thin"
        self.assertEqual(v.validate_pack(hidden).errors, [])

    def test_filler_id_is_rejected(self) -> None:
        items = self._items()
        items[0]["id"] = "plus-q-0"
        self.assertIn("filler", _rules(v.validate_pack(finalize(_pack(items)))))

    def test_single_book_spread_warns(self) -> None:
        items = self._items()
        for item in items:
            item["evidence"] = [{"book": "John", "chapter": 1, "verse": 1}]
        report = v.validate_pack(finalize(_pack(items)))
        self.assertTrue(any("[spread]" in line for line in report.warnings))

    def test_who_am_i_clue_saying_the_name(self) -> None:
        items = [
            {
                "id": f"w{i}",
                "identity": f"Person{i}",
                "aliases": [],
                "clues": [{"text": f"Person{i} was here."}],
                "difficulty": 2,
                "withdrawn": False,
                "withdrawnReason": None,
            }
            for i in range(6)
        ]
        self.assertIn("leak", _rules(v.validate_pack(_pack(items))))

    def test_evidence_must_match_the_kjv(self) -> None:
        verses = {("Genesis", 1, 1): "In the beginning God created the heaven and the earth."}
        items = self._items()
        items[0]["evidence"] = [{"book": "Genesis", "chapter": 1, "verse": 1, "text": "In the beginning."}]
        report = v.validate_pack(finalize(_pack(items)), verses)
        self.assertIn("evidence", _rules(report))


if __name__ == "__main__":
    unittest.main()
