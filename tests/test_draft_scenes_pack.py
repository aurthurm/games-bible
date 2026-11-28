"""Prove the draft scene pack quotes the supplied KJV and carries the cleared rights flags."""

from __future__ import annotations

import json
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "scripts"))

from kjv_md import parse_kjv_markdown  # noqa: E402

SOURCE = ROOT / "research" / "content" / "source" / "bible-kjv-full.md"
PACK = ROOT / "apps" / "mobile" / "assets" / "packs" / "draft_scenes_v1.json"
PICTURES = ROOT / "apps" / "mobile" / "assets" / "illustrations"


class DraftScenesPackTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.verses = parse_kjv_markdown(SOURCE)
        cls.pack = json.loads(PACK.read_text(encoding="utf-8"))

    def test_pictures_and_verses_match_the_source(self) -> None:
        self.assertFalse(self.pack["independentReview"])
        self.assertTrue(self.pack["licensed"])
        self.assertTrue(self.pack["publicRelease"])
        ids = [game["id"] for game in self.pack["games"]]
        self.assertEqual(
            ids,
            [
                "bible-detective",
                "escape-the-bible-room",
                "journey-through-the-bible",
                "character-quest",
                "artifact-adventure",
            ],
        )
        for game in self.pack["games"]:
            for item in game["items"]:
                for evidence in item["evidence"]:
                    source = self.verses[(evidence["book"], evidence["chapter"], evidence["verse"])]
                    self.assertEqual(evidence["text"], source)
                if "image" not in item:
                    self.assertEqual(item["caption"], "", item["id"])
                    continue
                self.assertEqual(item["caption"], "Illustration", item["id"])
                picture = ROOT / "apps" / "mobile" / item["image"]
                self.assertTrue(picture.is_file(), item["image"])
                self.assertTrue(str(picture).startswith(str(PICTURES)))
        journey = next(game for game in self.pack["games"] if game["id"] == "journey-through-the-bible")
        self.assertEqual(journey["items"][0]["caption"], "Illustration")
        self.assertIn("not a map", journey["items"][0]["prompt"])
        sling = next(game for game in self.pack["games"] if game["id"] == "artifact-adventure")
        self.assertNotIn("1 Samuel 17:40", sling["items"][0]["prompt"])


if __name__ == "__main__":
    unittest.main()
