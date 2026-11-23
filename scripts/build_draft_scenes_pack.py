"""Build the draft scene rounds from the supplied KJV and the unreviewed pictures.

The pictures stay unlicensed. This pack does not claim a public release.
"""

from __future__ import annotations

import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "scripts"))

from kjv_md import parse_kjv_markdown  # noqa: E402

SOURCE = ROOT / "research" / "content" / "source" / "bible-kjv-full.md"
OUTPUT = ROOT / "apps" / "mobile" / "assets" / "packs" / "draft_scenes_v1.json"
BOOK_IDS = {
    "Genesis": "GEN",
    "Ruth": "RUT",
    "1 Samuel": "1SA",
    "Acts": "ACT",
}


def cite(verses: dict, book: str, chapter: int, verse: int) -> dict:
    text = verses[(book, chapter, verse)]
    return {
        "reference": f"{book} {chapter}:{verse}",
        "verseId": f"kjv-pce-source-v1:{BOOK_IDS[book]}.{chapter}.{verse}",
        "book": book,
        "chapter": chapter,
        "verse": verse,
        "text": text,
        "spanStart": None,
        "spanEnd": None,
    }


def choose(item_id: str, prompt: str, options: list[str], answer: str, note: str, evidence: list[dict], image: str, caption: str) -> dict:
    return {
        "id": item_id,
        "prompt": prompt,
        "options": options,
        "answer": answer,
        "note": note,
        "evidence": evidence,
        "image": image,
        "caption": caption,
        "withdrawn": False,
        "withdrawnReason": None,
    }


def build() -> dict:
    verses = parse_kjv_markdown(SOURCE)
    chains = cite(verses, "Acts", 12, 7)
    sold = cite(verses, "Genesis", 37, 28)
    created = cite(verses, "Genesis", 1, 1)
    ark = cite(verses, "Genesis", 6, 14)
    tent = cite(verses, "Genesis", 12, 8)
    corn = cite(verses, "Genesis", 41, 49)
    ruth_goes = cite(verses, "Ruth", 1, 16)
    glean = cite(verses, "Ruth", 2, 2)
    floor = cite(verses, "Ruth", 3, 2)
    gate = cite(verses, "Ruth", 4, 1)
    sling = cite(verses, "1 Samuel", 17, 40)
    if "lamp" in chains["text"].lower():
        raise SystemExit("Acts 12:7 names a lamp, so the picture question is no longer silent")
    if "sling" not in sling["text"]:
        raise SystemExit("1 Samuel 17:40 does not name a sling")
    draft = "Unreviewed draft."
    return {
        "packId": "draft-scenes",
        "revision": 1,
        "translationId": "kjv-pce-source-v1",
        "editionLabel": "King James Bible, Pure Cambridge Edition (supplied source)",
        "rightsStatus": "unresolved-not-for-public-distribution",
        "practiceOnly": True,
        "independentReview": False,
        "licensed": False,
        "publicRelease": False,
        "scoring": {"correct": 100, "incorrect": 0},
        "reviewedBy": "local-engineering-pack",
        "reviewedAt": "2026-11-23",
        "blocked": [],
        "games": [
            {
                "id": "bible-detective",
                "title": "Bible Detective",
                "kind": "choose",
                "roundSize": 2,
                "items": [
                    choose(
                        "detective-chains",
                        "The courtyard is fictional. Which line is in Acts 12:7?",
                        ["An olive tree stood in the yard.", "His chains fell off from his hands.", "A lamp hung on the wall."],
                        "His chains fell off from his hands.",
                        "Acts 12:7 says his chains fell off. The tree and the lamp are only in the picture.",
                        [chains],
                        "assets/illustrations/detective/acts-12-courtyard.png",
                        f"{draft} Fictional courtyard, not a reconstruction.",
                    ),
                    choose(
                        "detective-lamp",
                        "The picture shows a lamp. Using only Acts 12:7, does the verse mention a lamp?",
                        ["Yes", "No", "Not stated"],
                        "Not stated",
                        "Not stated means Acts 12:7 does not mention a lamp. The lamp is scenery.",
                        [chains],
                        "assets/illustrations/detective/acts-12-courtyard.png",
                        f"{draft} Fictional courtyard, not a reconstruction.",
                    ),
                ],
            },
            {
                "id": "escape-the-bible-room",
                "title": "Escape the Bible Room",
                "kind": "choose",
                "roundSize": 2,
                "items": [
                    choose(
                        "escape-sold",
                        "The wooden lock is a prop. Who does Genesis 37:28 say was sold?",
                        ["Moses", "Joseph", "Aaron"],
                        "Joseph",
                        "The verse says Joseph was sold. The lock does not open the room.",
                        [sold],
                        "assets/illustrations/escape/joseph-archive-room.png",
                        f"{draft} This room is invented.",
                    ),
                    choose(
                        "escape-verse",
                        "Which words are in Genesis 37:28, rather than only in the picture?",
                        ["a wooden lock", "sold Joseph to the Ishmeelites", "a clay seal"],
                        "sold Joseph to the Ishmeelites",
                        "The lock and the seal are props. The verse names Joseph and the Ishmeelites.",
                        [sold],
                        "assets/illustrations/escape/joseph-archive-room.png",
                        f"{draft} This room is invented.",
                    ),
                ],
            },
            {
                "id": "journey-through-the-bible",
                "title": "Journey Through the Bible",
                "kind": "order",
                "roundSize": 1,
                "items": [
                    {
                        "id": "journey-genesis",
                        "prompt": "Put these stops in the order Genesis tells them. This picture is not a map.",
                        "options": [
                            "Dawn: the heaven and the earth",
                            "A boat: an ark of gopher wood",
                            "A tent: Abram pitched his tent",
                            "Grain: Joseph gathered corn",
                        ],
                        "answer": [
                            "Dawn: the heaven and the earth",
                            "A boat: an ark of gopher wood",
                            "A tent: Abram pitched his tent",
                            "Grain: Joseph gathered corn",
                        ],
                        "note": "The path follows Genesis 1, then 6, then 12, then 41. It does not show a country.",
                        "evidence": [created, ark, tent, corn],
                        "image": "assets/illustrations/journey/genesis-story-route.png",
                        "caption": f"{draft} A story path, not a map.",
                        "withdrawn": False,
                        "withdrawnReason": None,
                    }
                ],
            },
            {
                "id": "character-quest",
                "title": "Character Quest",
                "kind": "choose",
                "roundSize": 4,
                "items": [
                    choose(
                        "ruth-1",
                        "Who says, whither thou goest, I will go?",
                        ["Naomi", "Ruth", "Boaz", "Orpah"],
                        "Ruth",
                        "Ruth 1:16 names Ruth as the speaker. The picture is not her face.",
                        [ruth_goes],
                        "assets/illustrations/character-quest/ruth-chapter-1.png",
                        f"{draft} Not a claim about how Ruth looked.",
                    ),
                    choose(
                        "ruth-2",
                        "In Ruth 2:2, what does she ask to gather in the field?",
                        ["a tent", "ears of corn", "a sling"],
                        "ears of corn",
                        "Ruth 2:2 says glean ears of corn. The field in the picture is a drawing.",
                        [glean],
                        "assets/illustrations/character-quest/ruth-chapter-2.png",
                        f"{draft} Not a claim about how Ruth looked.",
                    ),
                    choose(
                        "ruth-3",
                        "Where does Ruth 3:2 say Boaz winnows barley tonight?",
                        ["at the town gate", "in the threshingfloor", "on the road"],
                        "in the threshingfloor",
                        "Ruth 3:2 names the threshingfloor. The night picture is a drawing.",
                        [floor],
                        "assets/illustrations/character-quest/ruth-chapter-3.png",
                        f"{draft} Not a claim about how Ruth looked.",
                    ),
                    choose(
                        "ruth-4",
                        "Where does Ruth 4:1 say Boaz sat down?",
                        ["in the field", "in the threshingfloor", "at the gate"],
                        "at the gate",
                        "Ruth 4:1 says Boaz went up to the gate and sat down. The scroll in the picture has no verse on it.",
                        [gate],
                        "assets/illustrations/character-quest/ruth-chapter-4.png",
                        f"{draft} Not a claim about how Ruth looked.",
                    ),
                ],
            },
            {
                "id": "artifact-adventure",
                "title": "Artifact Adventure",
                "kind": "choose",
                "roundSize": 1,
                "items": [
                    choose(
                        "sling-david",
                        "This drawing is a generic sling. Which passage says his sling was in his hand?",
                        ["Genesis 1:1", "1 Samuel 17:40", "Ruth 1:16"],
                        "1 Samuel 17:40",
                        "1 Samuel 17:40 says his sling was in his hand. The drawing is not an archaeological artefact.",
                        [sling],
                        "assets/illustrations/artifact/sling.png",
                        f"{draft} A generic sling, not an archaeological artefact.",
                    )
                ],
            },
        ],
    }


def main() -> None:
    OUTPUT.write_text(json.dumps(build(), indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    print(f"wrote {OUTPUT}")


if __name__ == "__main__":
    main()
