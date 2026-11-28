"""Prove the five scene games are well formed, KJV-backed, and solvable."""

from __future__ import annotations

import copy
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "scripts"))

from content_scenes import games  # noqa: E402
from pack_common import BOOK_IDS  # noqa: E402
from pack_items import books_of, has_word, load_verses, ref_exists, scene_solvable, span_text, validate_games  # noqa: E402

BOOKS = list(BOOK_IDS)
MOBILE = ROOT / "apps" / "mobile"
ORDER = [
    "bible-detective",
    "escape-the-bible-room",
    "journey-through-the-bible",
    "character-quest",
    "artifact-adventure",
]


def scene_items(game: dict) -> list[dict]:
    return [entry for entry in game["items"] if "scene" in entry]


class SceneContentTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.verses = load_verses()
        cls.games = games(cls.verses)
        cls.by_id = {game["id"]: game for game in cls.games}

    def check_scene(self, entry: dict, fewest: int = 5) -> None:
        scene = entry["scene"]
        spots = scene["hotspots"]
        ids = [spot["id"] for spot in spots]
        self.assertEqual(len(set(ids)), len(ids), entry["id"])
        self.assertTrue(fewest <= len(spots) <= 8, f"{entry['id']} has {len(spots)} hotspots")
        inventory = {prop["id"] for prop in scene["inventory"]}
        used = set()
        for spot in spots:
            self.assertTrue(0.06 <= spot["x"] <= 0.94 and 0.06 <= spot["y"] <= 0.94, f"{entry['id']}/{spot['id']}")
            self.assertTrue(spot["label"].strip() and spot["clue"].strip())
            self.assertIn(spot["source"], ("verse", "scenery"))
            if spot["source"] == "verse":
                node = spot["evidence"]
                self.assertEqual(node["text"], self.verses[(node["book"], node["chapter"], node["verse"])], spot["id"])
                if node["spanStart"] is not None:
                    self.assertTrue(span_text(node) in node["text"])
            else:
                self.assertNotIn("evidence", spot)
            if "requires" in spot:
                self.assertIn(spot["requires"], inventory)
                self.assertTrue(spot["lockedText"].strip())
                used.add(spot["requires"])
            if "gives" in spot:
                self.assertIn(spot["gives"], inventory)
                used.add(spot["gives"])
        self.assertEqual(used, inventory, entry["id"])
        for index, first in enumerate(spots):
            for second in spots[index + 1:]:
                gap = abs(first["x"] - second["x"]) + abs(first["y"] - second["y"])
                self.assertGreaterEqual(gap, 0.08, f"{entry['id']}: {first['id']} and {second['id']}")
        self.assertTrue(set(scene["need"]) <= set(ids), entry["id"])
        self.assertTrue(scene_solvable(scene), entry["id"])

    def test_five_games_in_order(self) -> None:
        self.assertEqual([game["id"] for game in self.games], ORDER)
        want = {
            "bible-detective": ("Bible Detective", "choose", 3, "scene"),
            "escape-the-bible-room": ("Escape the Bible Room", "choose", 3, "scene"),
            "journey-through-the-bible": ("Journey Through the Bible", "order", 1, "journey"),
            "character-quest": ("Character Quest", "choose", 4, "quest"),
            "artifact-adventure": ("Artifact Adventure", "choose", 5, "artifact"),
        }
        for game in self.games:
            title, kind, size, mechanic = want[game["id"]]
            self.assertEqual((game["title"], game["kind"], game["roundSize"], game["mechanic"]), (title, kind, size, mechanic))

    def test_counts_books_and_difficulties(self) -> None:
        minimum_books = {"bible-detective": 5, "escape-the-bible-room": 5, "journey-through-the-bible": 8, "character-quest": 6, "artifact-adventure": 6}
        for game in self.games:
            self.assertGreaterEqual(len(game["items"]), 10, game["id"])
            self.assertGreaterEqual(len(books_of(game["items"])), minimum_books[game["id"]], game["id"])
            self.assertEqual({entry["difficulty"] for entry in game["items"]}, {1, 2, 3}, game["id"])

    def test_shared_validator_passes(self) -> None:
        self.assertEqual(validate_games(self.games), [])

    def test_ids_and_prompts_are_unique(self) -> None:
        for game in self.games:
            for field in ("id", "prompt"):
                values = [entry[field] for entry in game["items"]]
                self.assertEqual(len(set(values)), len(values), f"{game['id']} {field}")
            for entry in game["items"]:
                self.assertTrue(entry["note"].strip(), entry["id"])
                self.assertFalse(entry["withdrawn"])

    def test_every_evidence_node_is_the_kjv(self) -> None:
        for game in self.games:
            for entry in game["items"]:
                for node in entry["evidence"]:
                    self.assertEqual(node["text"], self.verses[(node["book"], node["chapter"], node["verse"])], entry["id"])

    def test_pictures_use_neutral_caption_and_exist(self) -> None:
        pictured = 0
        for game in self.games:
            for entry in game["items"]:
                if "image" in entry:
                    pictured += 1
                    self.assertEqual(entry["caption"], "Illustration", entry["id"])
                    self.assertTrue((MOBILE / entry["image"]).is_file(), entry["image"])
                    self.assertNotIn("historically accurate", entry["caption"].lower(), entry["id"])
                else:
                    self.assertEqual(entry["caption"], "", entry["id"])
        self.assertGreaterEqual(pictured, 20)

    def test_no_timers_or_emoji_in_authored_text(self) -> None:
        for game in self.games:
            for entry in game["items"]:
                text = [entry["prompt"], entry["note"], entry.get("journal", "")]
                text += [option for option in entry["options"] if isinstance(option, str)]
                for spot in entry.get("scene", {}).get("hotspots", []):
                    text += [spot["label"], spot["clue"], spot.get("lockedText", "")]
                for line in text:
                    self.assertTrue(line.isascii(), f"{entry['id']}: {line!r}")
                    self.assertNotIn("timer", line.lower(), entry["id"])

    # G21

    def test_detective_scenes(self) -> None:
        game = self.by_id["bible-detective"]
        self.assertGreaterEqual(len(game["items"]), 10)
        for entry in game["items"]:
            self.assertIn("scene", entry)
            self.assertEqual(entry["scene"]["inventory"], [])
            self.assertTrue(entry["scene"]["need"])
            spots = entry["scene"]["hotspots"]
            verse = [spot for spot in spots if spot["source"] == "verse"]
            scenery = [spot for spot in spots if spot["source"] == "scenery"]
            self.assertGreaterEqual(len(verse), 2, entry["id"])
            self.assertGreaterEqual(len(scenery), 2, entry["id"])
            for spot in spots:
                self.assertNotIn("requires", spot)
            if "image" in entry:
                self.check_scene(entry)
            else:
                self.check_scene(entry, fewest=4)
                self.assertLessEqual(len(spots), 6)
                for spot in spots:
                    self.assertIn(spot["x"], (0.2, 0.5, 0.8))
                    self.assertIn(spot["y"], (0.3, 0.7))
            if set(entry["options"]) == {"Yes", "No", "Not stated"}:
                self.assertEqual(entry["answer"], "Not stated")
        pictures = {entry["image"] for entry in game["items"] if "image" in entry}
        self.assertGreaterEqual(len(pictures), 4)
        self.assertGreaterEqual(len(books_of(game["items"])), 4)
        self.assertTrue(any("image" not in entry for entry in game["items"]))
        self.assertTrue(any(set(entry["options"]) == {"Yes", "No", "Not stated"} for entry in game["items"]))

    # G22

    def test_escape_rooms(self) -> None:
        game = self.by_id["escape-the-bible-room"]
        self.assertGreaterEqual(len(game["items"]), 10)
        for entry in game["items"]:
            self.check_scene(entry)
            scene = entry["scene"]
            spots = scene["hotspots"]
            by_id = {spot["id"]: spot for spot in spots}
            self.assertTrue(any("requires" in spot for spot in spots), entry["id"])
            self.assertGreaterEqual(len(scene["inventory"]), 2, entry["id"])
            for prop in scene["inventory"]:
                self.assertIn("fictional prop", prop["label"])
            self.assertGreaterEqual(len([s for s in spots if s["source"] == "verse"]), 2, entry["id"])
            self.assertGreaterEqual(len([s for s in spots if s["source"] == "scenery"]), 2, entry["id"])
            exit_id = scene["need"][-1]
            door = by_id[exit_id]
            self.assertIn(door["label"].split(", ")[-1], ("the way out", "the exit door"), entry["id"])
            final_prop = door["requires"]
            giver = [spot for spot in spots if spot.get("gives") == final_prop]
            self.assertEqual(len(giver), 1, entry["id"])
            self.assertIn("requires", giver[0], entry["id"])
            first_prop = giver[0]["requires"]
            self.assertTrue(any(spot.get("gives") == first_prop and "requires" not in spot for spot in spots), entry["id"])
            broken = copy.deepcopy(scene)
            broken["hotspots"] = [spot for spot in broken["hotspots"] if spot.get("gives") != first_prop]
            self.assertFalse(scene_solvable(broken), entry["id"])
            self.assertTrue(set(scene["need"][:-1]) <= set(by_id), entry["id"])
        pictures = {entry["image"] for entry in game["items"]}
        self.assertGreaterEqual(len(pictures), 3)

    # G23

    def test_journey_routes(self) -> None:
        game = self.by_id["journey-through-the-bible"]
        self.assertGreaterEqual(len(game["items"]), 10)
        for entry in game["items"]:
            self.assertTrue(4 <= len(entry["options"]) <= 5, entry["id"])
            self.assertEqual(len(entry["evidence"]), len(entry["options"]), entry["id"])
            self.assertEqual(entry["answer"], entry["options"], entry["id"])
            self.assertEqual(len({node["book"] for node in entry["evidence"]}), 1, entry["id"])
            places = [(node["chapter"], node["verse"]) for node in entry["evidence"]]
            self.assertEqual(places, sorted(places), entry["id"])
            for stop in entry["options"]:
                tag, colon, rest = stop.partition(": ")
                self.assertTrue(tag and colon and rest, stop)
            self.assertTrue(entry["journal"].strip(), entry["id"])
        pictured = [entry for entry in game["items"] if "image" in entry]
        self.assertEqual([entry["id"] for entry in pictured], ["journey-genesis"])
        genesis = pictured[0]
        self.assertEqual(genesis["scene"]["need"], [])
        self.assertEqual(genesis["scene"]["inventory"], [])
        self.assertEqual([spot["id"] for spot in genesis["scene"]["hotspots"]], ["h1", "h2", "h3", "h4"])
        self.check_scene(genesis, fewest=4)
        for spot, node in zip(genesis["scene"]["hotspots"], genesis["evidence"]):
            self.assertEqual(spot["source"], "verse")
            self.assertEqual(spot["evidence"]["reference"], node["reference"])
        self.assertEqual(len({entry["id"] for entry in game["items"]}), len(game["items"]))
        books = {entry["evidence"][0]["book"] for entry in game["items"]}
        self.assertIn("Genesis", books)

    # G24

    def test_character_quest(self) -> None:
        game = self.by_id["character-quest"]
        self.assertGreaterEqual(len(game["items"]), 12)
        characters: dict[str, list[dict]] = {}
        for entry in game["items"]:
            characters.setdefault(entry["character"], []).append(entry)
            self.assertEqual(len(entry["options"]), 4, entry["id"])
            self.assertTrue(entry["journal"].strip(), entry["id"])
            self.assertEqual(len(entry["evidence"]), 1, entry["id"])
        self.assertGreaterEqual(len(characters), 5)
        self.assertIn("Ruth", characters)
        full = 0
        position = 0
        for name, episodes in characters.items():
            self.assertEqual([entry["episode"] for entry in episodes], [1, 2, 3, 4], name)
            places = [(BOOKS.index(node["book"]), node["chapter"], node["verse"]) for entry in episodes for node in entry["evidence"]]
            self.assertEqual(places, sorted(places), name)
            full += 1
            indices = [game["items"].index(entry) for entry in episodes]
            self.assertEqual(indices, list(range(indices[0], indices[0] + 4)), name)
            self.assertGreaterEqual(indices[0], position, name)
            position = indices[-1]
        self.assertGreaterEqual(full, 3)
        ruth = characters["Ruth"]
        self.assertEqual([entry["image"] for entry in ruth], [f"assets/illustrations/character-quest/ruth-chapter-{n}.png" for n in (1, 2, 3, 4)])
        for name, episodes in characters.items():
            if name != "Ruth":
                for entry in episodes:
                    self.assertNotIn("image", entry)
        for entry in ruth:
            self.assertEqual(entry["caption"], "Illustration")

    # G30

    def test_artifact_adventure(self) -> None:
        game = self.by_id["artifact-adventure"]
        self.assertGreaterEqual(len(game["items"]), 10)
        for entry in game["items"]:
            self.assertTrue(entry["prompt"].startswith("Inspect this object: "), entry["id"])
            self.assertTrue(entry["prompt"].endswith("Which passage connects it to its story?"), entry["id"])
            self.assertEqual(len(entry["options"]), 4, entry["id"])
            for option in entry["options"]:
                self.assertTrue(ref_exists(self.verses, option), option)
            self.assertTrue(ref_exists(self.verses, entry["answer"]))
            self.assertEqual(entry["answer"], entry["evidence"][0]["reference"], entry["id"])
            self.assertNotIn(entry["answer"], entry["prompt"])
            for option in entry["options"]:
                self.assertNotIn(option, entry["prompt"])
            self.assertEqual(entry["caveat"], "A generic reconstruction, not an archaeological artefact.")
            self.assertTrue(entry["object"].strip() and entry["journal"].strip())
            others = [option for option in entry["options"] if option != entry["answer"]]
            self.assertEqual(len(others), 3)
            if entry["id"] != "artifact-sling":
                self.assertNotIn("scene", entry)
                self.assertNotIn("image", entry)
        pictured = [entry for entry in game["items"] if "image" in entry]
        self.assertEqual([entry["id"] for entry in pictured], ["artifact-sling"])
        sling = pictured[0]
        self.assertEqual(sling["answer"], "1 Samuel 17:40")
        self.assertEqual(sling["caption"], "Illustration")
        self.check_scene(sling, fewest=5)
        self.assertGreaterEqual(len([spot for spot in sling["scene"]["hotspots"] if spot["source"] == "verse"]), 2)
        self.assertGreaterEqual(len([spot for spot in sling["scene"]["hotspots"] if spot["source"] == "scenery"]), 2)

    def test_distractor_verses_do_not_name_the_object(self) -> None:
        keys = {
            "artifact-sling": "sling", "artifact-ark": "ark", "artifact-rod": "rod", "artifact-coat": "coat",
            "artifact-horns": "ram", "artifact-pitchers": "pitcher", "artifact-net": "net", "artifact-lamp": "lamp",
            "artifact-flask": "alabaster", "artifact-scroll": "book", "artifact-tables": "tables", "artifact-pot": "manna",
        }
        for entry in self.by_id["artifact-adventure"]["items"]:
            word = keys[entry["id"]]
            self.assertTrue(has_word(entry["evidence"][0]["text"], word) or has_word(entry["evidence"][0]["text"], word + "s"), entry["id"])
            for option in entry["options"]:
                if option == entry["answer"]:
                    continue
                book, rest = option.rsplit(" ", 1)
                chapter, verse = rest.split(":")
                text = self.verses[(book, int(chapter), int(verse))]
                self.assertFalse(has_word(text, word) or has_word(text, word + "s"), f"{entry['id']}: {option}")


if __name__ == "__main__":
    unittest.main()
