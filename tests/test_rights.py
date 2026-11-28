"""Prove every shipped pack and the illustration manifest carry the cleared rights status."""

from __future__ import annotations

import json
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "scripts"))

from pack_common import RIGHTS_STATUS  # noqa: E402

ASSETS = ROOT / "apps" / "mobile" / "assets"


class RightsTest(unittest.TestCase):
    def test_every_pack_is_cleared(self) -> None:
        packs = sorted((ASSETS / "packs").glob("*.json"))
        self.assertTrue(packs)
        for path in packs:
            pack = json.loads(path.read_text(encoding="utf-8"))
            self.assertEqual(pack["rightsStatus"], RIGHTS_STATUS, path.name)
            for flag in ("licensed", "publicRelease"):
                if flag in pack:
                    self.assertTrue(pack[flag], f"{path.name} {flag}")

    def test_illustrations_belong_to_the_project(self) -> None:
        manifest = json.loads((ASSETS / "illustrations" / "manifest.json").read_text(encoding="utf-8"))
        self.assertTrue(manifest["licensed"])
        self.assertTrue(manifest["publicRelease"])
        self.assertEqual(manifest["generator"], "Gemini")
        self.assertEqual(manifest["owner"], "project")


if __name__ == "__main__":
    unittest.main()
