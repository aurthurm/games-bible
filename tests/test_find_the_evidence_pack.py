"""Prove Find the Evidence quotes the supplied KJV and keeps one supporting span."""

from __future__ import annotations

import json
import sys
from collections import Counter
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "scripts"))

from kjv_md import parse_kjv_markdown  # noqa: E402

SOURCE = ROOT / "research" / "content" / "source" / "bible-kjv-full.md"
PACK = ROOT / "apps" / "mobile" / "assets" / "packs" / "find_the_evidence_v1.json"


class FindTheEvidencePackTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.verses = parse_kjv_markdown(SOURCE)
        cls.pack = json.loads(PACK.read_text(encoding="utf-8"))

    def test_one_span_supports_each_active_claim(self) -> None:
        self.assertFalse(self.pack["independentReview"])
        self.assertFalse(self.pack["explanationMode"])
        self.assertTrue(self.pack["practiceOnly"])
        self.assertEqual(self.pack["rightsStatus"], "public-domain")
        self.assertEqual(self.pack["scoring"], {"correct": 100, "incorrect": 0})
        active = 0
        for item in self.pack["items"]:
            self.assertEqual(len(item["passages"]), 3)
            if item["withdrawn"]:
                self.assertTrue(item["withdrawnReason"])
                continue
            active += 1
            spans = []
            for passage in item["passages"]:
                source = self.verses[(passage["book"], passage["chapter"], passage["verse"])]
                self.assertEqual(passage["text"], source)
                if passage["passageId"] == item["correctPassageId"]:
                    start, end = passage["spanStart"], passage["spanEnd"]
                    span = source[start:end]
                    self.assertEqual(source.find(span), start)
                    self.assertLess(source.find(span, start + 1), 0)
                    spans.append(span)
                else:
                    self.assertIsNone(passage["spanStart"])
            self.assertEqual(len(spans), 1)
            for passage in item["passages"]:
                if passage["passageId"] != item["correctPassageId"]:
                    self.assertNotIn(spans[0], passage["text"])
        self.assertGreaterEqual(active, 28)

    def test_john_claims_have_one_supporting_verse(self) -> None:
        john = [item for item in self.pack["items"] if item.get("book") == "John"]
        active = [item for item in john if not item["withdrawn"]]
        self.assertGreaterEqual(len(active), 12)
        wine = next(item for item in john if item["id"] == "evidence-jhn-cana-wine")
        self.assertTrue(wine["withdrawn"])
        self.assertIn("4:46", wine["withdrawnReason"])
        self.assertIn("2:9", wine["withdrawnReason"])
        for item in active:
            correct = next(
                passage
                for passage in item["passages"]
                if passage["passageId"] == item["correctPassageId"]
            )
            self.assertEqual(correct["book"], "John")
            self.assertTrue(correct["verseId"].startswith("kjv-pce-source-v1:JHN."))
            span = correct["text"][correct["spanStart"] : correct["spanEnd"]]
            hits = [
                key
                for key, text in self.verses.items()
                if span in text
            ]
            self.assertEqual(
                hits,
                [(correct["book"], correct["chapter"], correct["verse"])],
                item["id"],
            )

    def test_active_items_have_teaching_and_withdrawn_items_stay_out(self) -> None:
        active = 0
        for item in self.pack["items"]:
            self.assertNotIn("learned", item)
            if item["withdrawn"]:
                self.assertTrue(item["withdrawnReason"])
                self.assertNotIn("teaching", item)
                continue
            active += 1
            teaching = item["teaching"]
            self.assertIsInstance(teaching, str)
            self.assertTrue(teaching.strip())
        self.assertGreaterEqual(active, 28)
        wine = next(item for item in self.pack["items"] if item["id"] == "evidence-jhn-cana-wine")
        ark = next(item for item in self.pack["items"] if item["id"] == "evidence-ark-withdrawn")
        self.assertTrue(wine["withdrawn"])
        self.assertTrue(ark["withdrawn"])

    def test_distractors_are_varied_and_every_claim_has_difficulty(self) -> None:
        uses: Counter[str] = Counter()
        for item in self.pack["items"]:
            self.assertIn(item["difficulty"], (1, 2, 3), item["id"])
            for passage in item["passages"]:
                if passage["passageId"] != item["correctPassageId"]:
                    uses[passage["passageId"]] += 1
        too_many = {key: count for key, count in uses.items() if count > 2}
        self.assertEqual(too_many, {})
        for common in ("GEN.1.1", "JHN.11.35"):
            self.assertLessEqual(uses[common], 2)
        active = [item for item in self.pack["items"] if not item["withdrawn"]]
        books = Counter(
            next(p for p in item["passages"] if p["passageId"] == item["correctPassageId"])["book"]
            for item in active
        )
        for book, count in books.items():
            self.assertLessEqual(count / len(active), 0.45, book)
        self.assertGreaterEqual(len(books), 8)

    def test_ambiguous_claims_have_one_supporting_passage(self) -> None:
        by_id = {item["id"]: item for item in self.pack["items"]}
        sold = by_id["evidence-joseph-sold"]
        self.assertFalse(sold["withdrawn"])
        self.assertIn("twenty pieces of silver", sold["claim"])
        self.assertEqual(sold["correctPassageId"], "GEN.37.28")
        self.assertEqual(
            {p["passageId"] for p in sold["passages"]} & {"GEN.37.27", "GEN.39.1"}, set()
        )
        gopher = by_id["evidence-noah-gopher-wood"]
        self.assertFalse(gopher["withdrawn"])
        self.assertEqual(gopher["correctPassageId"], "GEN.6.14")
        for passage in gopher["passages"]:
            if passage["passageId"] != "GEN.6.14":
                self.assertNotIn("gopher", passage["text"])
        # Every active claim: its supporting span occurs only in the correct verse of the whole Bible.
        for item in self.pack["items"]:
            if item["withdrawn"]:
                continue
            correct = next(p for p in item["passages"] if p["passageId"] == item["correctPassageId"])
            span = correct["text"][correct["spanStart"] : correct["spanEnd"]]
            hits = [key for key, text in self.verses.items() if span in text]
            self.assertEqual(hits, [(correct["book"], correct["chapter"], correct["verse"])], item["id"])


if __name__ == "__main__":
    unittest.main()
