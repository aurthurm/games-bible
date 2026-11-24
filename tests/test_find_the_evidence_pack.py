"""Prove Find the Evidence quotes the supplied KJV and keeps one supporting span."""

from __future__ import annotations

import json
import sys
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
        self.assertEqual(self.pack["rightsStatus"], "unresolved-not-for-public-distribution")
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
        self.assertGreaterEqual(active, 3)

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
        self.assertGreaterEqual(active, 18)
        wine = next(item for item in self.pack["items"] if item["id"] == "evidence-jhn-cana-wine")
        ark = next(item for item in self.pack["items"] if item["id"] == "evidence-ark-withdrawn")
        self.assertTrue(wine["withdrawn"])
        self.assertTrue(ark["withdrawn"])


if __name__ == "__main__":
    unittest.main()
