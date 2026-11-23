"""Prove the local P2 pack quotes the supplied KJV and labels fiction."""

from __future__ import annotations

import json
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "scripts"))

from kjv_md import parse_kjv_markdown  # noqa: E402

SOURCE = ROOT / "research" / "content" / "source" / "bible-kjv-full.md"
PACK = ROOT / "apps" / "mobile" / "assets" / "packs" / "local_p2_v1.json"


class LocalP2PackTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.verses = parse_kjv_markdown(SOURCE)
        cls.pack = json.loads(PACK.read_text(encoding="utf-8"))

    def test_evidence_is_source_text_and_the_puzzle_sentence_is_not(self) -> None:
        self.assertFalse(self.pack["independentReview"])
        fiction = "Call Jon ahead of the others."
        self.assertFalse(any(fiction in text for text in self.verses.values()))
        for game in self.pack["games"]:
            for item in game["items"]:
                for evidence in item["evidence"]:
                    source = self.verses[(evidence["book"], evidence["chapter"], evidence["verse"])]
                    self.assertEqual(evidence["text"], source)
        hidden = next(game for game in self.pack["games"] if game["id"] == "hidden-bible-names")
        self.assertIn("not scripture", hidden["items"][0]["prompt"])
        crossword = next(game for game in self.pack["games"] if game["id"] == "bible-crossword")
        self.assertNotIn("Ruth", crossword["items"][0]["prompt"])


if __name__ == "__main__":
    unittest.main()
