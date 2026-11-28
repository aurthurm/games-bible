"""Pack content for the five illustrated scene games: G21, G22, G23, G24 and G30.

Every quotation and every evidence text comes from the supplied KJV through `verses`.
Hotspot clues and journal lines are original wording. Scene pictures use a neutral
caption and are never offered as historical, as a map, or as a likeness.
"""

from __future__ import annotations

import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "scripts"))

from pack_items import (  # noqa: E402
    choose_item,
    cite,
    cite_ref,
    has_word,
    no_duplicates,
    order_item,
    ref_exists,
    require_spread,
    scene_solvable,
    span_text,
    validate_games,
)

ILLUSTRATION = "Illustration"
ART = "assets/illustrations"
COURTYARD = f"{ART}/detective/acts-12-courtyard.png"
ARCHIVE = f"{ART}/escape/joseph-archive-room.png"
ROUTE = f"{ART}/journey/genesis-story-route.png"
SLING = f"{ART}/artifact/sling.png"
RUTH = [f"{ART}/character-quest/ruth-chapter-{n}.png" for n in (1, 2, 3, 4)]

CAP_COURTYARD = ILLUSTRATION
CAP_ARCHIVE = ILLUSTRATION
CAP_ARCHIVE_ANY = ILLUSTRATION
CAP_FIELD = ILLUSTRATION
CAP_NIGHT = ILLUSTRATION
CAP_GATE = ILLUSTRATION
CAP_SLING = ILLUSTRATION
CAP_RUTH = ILLUSTRATION
CAVEAT = "A generic reconstruction, not an archaeological artefact."

GRID = [(0.2, 0.3), (0.5, 0.3), (0.8, 0.3), (0.2, 0.7), (0.5, 0.7), (0.8, 0.7)]


def spot(verses, spot_id, label, x, y, clue, ref=None, span=None, requires=None, gives=None, locked=None):
    entry = {
        "id": spot_id,
        "label": label,
        "x": x,
        "y": y,
        "clue": clue,
        "source": "verse" if ref else "scenery",
    }
    if ref:
        entry["evidence"] = cite_ref(verses, ref, span)
    if requires:
        if not locked:
            raise SystemExit(f"{spot_id}: a locked hotspot needs lockedText")
        entry["requires"] = requires
        entry["lockedText"] = locked
    if gives:
        entry["gives"] = gives
    return entry


def prop(prop_id: str, label: str) -> dict:
    return {"id": prop_id, "label": f"{label} (fictional prop)"}


def scene(spots: list[dict], need: list[str], inventory: list[dict] | None = None, fewest: int = 5) -> dict:
    data = {"hotspots": spots, "inventory": inventory or [], "need": need}
    ids = [entry["id"] for entry in spots]
    if len(set(ids)) != len(ids) or not fewest <= len(ids) <= 8:
        raise SystemExit(f"bad hotspot count or repeated id in {ids}")
    for entry in spots:
        if not (0.06 <= entry["x"] <= 0.94 and 0.06 <= entry["y"] <= 0.94):
            raise SystemExit(f"{entry['id']} is off the picture")
        if entry["source"] == "verse" and "evidence" not in entry:
            raise SystemExit(f"{entry['id']} needs evidence")
    for index, first in enumerate(spots):
        for second in spots[index + 1:]:
            gap = abs(first["x"] - second["x"]) + abs(first["y"] - second["y"])
            if gap < 0.08:
                raise SystemExit(f"{first['id']} and {second['id']} overlap")
    held = {entry["id"] for entry in data["inventory"]}
    used = {entry[key] for entry in spots for key in ("requires", "gives") if key in entry}
    if used != held:
        raise SystemExit(f"inventory {sorted(held)} does not match {sorted(used)}")
    if not set(need) <= set(ids) or not scene_solvable(data):
        raise SystemExit(f"scene cannot be solved: {need}")
    return data


def cards(spots: list[dict], need: list[str]) -> dict:
    for entry, (x, y) in zip(spots, GRID):
        if (entry["x"], entry["y"]) != (x, y):
            raise SystemExit(f"{entry['id']} is not on the card grid")
    return scene(spots, need, fewest=4)


# ---------------------------------------------------------------- G21


def detective(verses: dict) -> dict:
    def ev(ref, span=None):
        return cite_ref(verses, ref, span)

    def s(*args, **kwargs):
        return spot(verses, *args, **kwargs)

    chains = ev("Acts 12:7", "chains fell off")
    items = [
        choose_item(
            "detective-chains",
            "The guard swears the prisoner's chains stayed fast all night. Which line does Acts 12:7 actually give?",
            ["His chains fell off from his hands.", "The lamp on the wall went out.", "The soldiers unlocked the cuffs.", "A stone was rolled away."],
            "His chains fell off from his hands.",
            "Acts 12:7 says his chains fell off from his hands. The lamp, the tree and the jar are only in the picture.",
            [chains],
            1,
            image=COURTYARD,
            caption=CAP_COURTYARD,
            scene=scene(
                [
                    s("h1", "the iron chain on the paving", 0.54, 0.80,
                      "A chain lies loose on the stones. Acts 12:7 says his chains fell off from his hands.",
                      ref="Acts 12:7", span="chains fell off"),
                    s("h2", "the open iron cuff", 0.68, 0.86,
                      "The cuff at the end of the chain is open. Acts 12:6 says Peter slept between two soldiers, bound with two chains.",
                      ref="Acts 12:6", span="bound with two chains"),
                    s("h3", "the wall lamp", 0.58, 0.36,
                      "A lamp hangs from a bracket. It is drawn for atmosphere and is not part of the Acts 12:7 line."),
                    s("h4", "the olive tree", 0.10, 0.17,
                      "A tree leans over the yard. The verse says nothing about it."),
                    s("h5", "the full moon", 0.27, 0.19,
                      "The moon lights the sky. The verse does not describe the sky."),
                    s("h6", "the clay jar", 0.08, 0.72,
                      "A large jar stands against the wall. It is scenery only."),
                ],
                ["h1", "h2"],
            ),
        ),
        choose_item(
            "detective-lamp",
            "A visitor says a lamp hung on the courtyard wall that night. Using only Acts 12:7, does the verse say so?",
            ["Yes", "No", "Not stated"],
            "Not stated",
            "Acts 12:7 speaks of a light that shined in the prison and does not name a lamp or say where one hung. The lamp is scenery.",
            [ev("Acts 12:7", "a light shined in the prison")],
            2,
            image=COURTYARD,
            caption=CAP_COURTYARD,
            scene=scene(
                [
                    s("h1", "the wall lamp", 0.58, 0.36,
                      "The lamp is drawn on a wall bracket. Nothing in the verse mentions it."),
                    s("h2", "the iron chain on the paving", 0.54, 0.80,
                      "Acts 12:7 gives a light shining in the prison and chains falling off. It names no lamp.",
                      ref="Acts 12:7", span="a light shined in the prison"),
                    s("h3", "the barred iron gate", 0.83, 0.46,
                      "Acts 12:10 names the first and second ward and the iron gate to the city. No lamp is named there either.",
                      ref="Acts 12:10", span="iron gate"),
                    s("h4", "the full moon", 0.27, 0.19,
                      "The moon is scenery. The verse does not mention it."),
                    s("h5", "the domed house with lit windows", 0.13, 0.37,
                      "A small house glows in the distance. It is not in the verse."),
                    s("h6", "the stone step by the gate", 0.88, 0.78,
                      "A worn step lies before the gate. It is scenery."),
                ],
                ["h1", "h2"],
            ),
        ),
        choose_item(
            "detective-gate",
            "The sergeant swears the keepers unbarred the iron gate for the prisoners. How does Acts 12:10 say the gate opened?",
            ["Of his own accord", "With the keeper's key", "By the sergeant's order", "After the angel knocked"],
            "Of his own accord",
            "Acts 12:10 says the iron gate opened to them of his own accord. The keyhole plate in the picture is scenery.",
            [ev("Acts 12:10", "which opened to them of his own accord")],
            2,
            image=COURTYARD,
            caption=CAP_COURTYARD,
            scene=scene(
                [
                    s("h1", "the barred iron gate", 0.83, 0.46,
                      "Acts 12:10 says they came to the iron gate that leads to the city, and it opened to them by itself.",
                      ref="Acts 12:10", span="iron gate"),
                    s("h2", "the stone step by the gate", 0.88, 0.78,
                      "Beyond the gate, Acts 12:10 says they went out and passed on through one street.",
                      ref="Acts 12:10", span="passed on through one street"),
                    s("h3", "the keyhole plate on the gate", 0.91, 0.49,
                      "A keyhole plate is drawn on the gate. The verse mentions no key and no lock."),
                    s("h4", "the wall lamp", 0.58, 0.36,
                      "The lamp is scenery. The verse does not mention it."),
                    s("h5", "the low stone wall", 0.34, 0.56,
                      "A wall runs across the yard. It is scenery only."),
                    s("h6", "the dark cypress trees", 0.40, 0.41,
                      "Tall trees stand against the hills. The verse does not name them."),
                ],
                ["h1", "h2"],
            ),
        ),
        choose_item(
            "detective-coat",
            "A clerk's note says the father gave his favourite son a plain belt. What does Genesis 37:3 say he made for him?",
            ["A coat of many colours", "A ring of gold", "A gold chain", "A tent of skins"],
            "A coat of many colours",
            "Genesis 37:3 says Israel made Joseph a coat of many colours. The striped cloth in the picture is only a prop.",
            [ev("Genesis 37:3", "made him a coat")],
            1,
            image=ARCHIVE,
            caption=CAP_ARCHIVE,
            scene=scene(
                [
                    s("h1", "the open scroll on the table", 0.40, 0.68,
                      "The open scroll lists the household. It says Israel loved Joseph more than all his children and made him a coat of many colours.",
                      ref="Genesis 37:3", span="made him a coat"),
                    s("h2", "the scrolls on the right-hand shelf", 0.88, 0.42,
                      "A shelf scroll records the brothers' reaction. They saw their father's love, hated him, and could not speak peaceably to him.",
                      ref="Genesis 37:4", span="hated him"),
                    s("h3", "the striped cloth hanging from the shelf", 0.84, 0.12,
                      "A striped cloth hangs here. It is only scenery, and the verse does not say how the coat looked beyond its colours."),
                    s("h4", "the round clay seal", 0.61, 0.79,
                      "A clay seal lies on the table. It is a prop and is not in the verse."),
                    s("h5", "the burning oil lamp", 0.13, 0.57,
                      "A small lamp lights the table. It is scenery only."),
                    s("h6", "the teal bowl", 0.08, 0.78,
                      "A plain bowl rests at the edge of the table. It is scenery only."),
                ],
                ["h1", "h2"],
            ),
        ),
        choose_item(
            "detective-silver",
            "The ledger-keeper cannot read the price in a record of a sale. What price does Genesis 37:28 give for Joseph?",
            ["Twenty pieces of silver", "Thirty pieces of silver", "Ten pieces of silver", "Fifty pieces of silver"],
            "Twenty pieces of silver",
            "Genesis 37:28 says Joseph was sold to the Ishmeelites for twenty pieces of silver. Thirty is the price in a different account.",
            [ev("Genesis 37:28", "sold Joseph to the Ishmeelites")],
            2,
            image=ARCHIVE,
            caption=CAP_ARCHIVE,
            scene=scene(
                [
                    s("h1", "the open scroll on the table", 0.40, 0.68,
                      "The open scroll says traders drew Joseph out of the pit and sold him to the Ishmeelites for twenty pieces of silver.",
                      ref="Genesis 37:28", span="sold Joseph to the Ishmeelites"),
                    s("h2", "the scrolls on the right-hand shelf", 0.88, 0.42,
                      "A shelf scroll holds Judah's proposal: sell him to the Ishmeelites rather than lay a hand on him.",
                      ref="Genesis 37:27", span="sell him to the Ishmeelites"),
                    s("h3", "the round clay seal", 0.61, 0.79,
                      "A clay seal lies on the cloth. It is a prop and is not in the verse."),
                    s("h4", "the wooden latch box", 0.78, 0.70,
                      "A box with a wooden latch sits by the seal. It is scenery only."),
                    s("h5", "the blue-green pot on the shelf", 0.67, 0.40,
                      "A glazed pot stands among the scrolls. It is scenery only."),
                    s("h6", "the olive branch in the corner", 0.10, 0.10,
                      "A branch leans in from the corner. It is scenery only."),
                ],
                ["h1", "h2"],
            ),
        ),
        choose_item(
            "detective-ring",
            "A clay seal lies on the table, and a guide says Pharaoh gave Joseph a seal. Using only Genesis 41:42, does the verse say so?",
            ["Yes", "No", "Not stated"],
            "Not stated",
            "Genesis 41:42 names a ring, vestures of fine linen and a gold chain. It does not say seal, so the seal on the table is scenery.",
            [ev("Genesis 41:42", "took off his ring from his hand")],
            3,
            image=ARCHIVE,
            caption=CAP_ARCHIVE,
            scene=scene(
                [
                    s("h1", "the open scroll on the table", 0.40, 0.68,
                      "The scroll says Pharaoh took off his ring and put it on Joseph's hand, dressed him in fine linen, and put a gold chain about his neck.",
                      ref="Genesis 41:42", span="took off his ring from his hand"),
                    s("h2", "the scrolls on the middle shelf", 0.59, 0.27,
                      "A shelf scroll adds that he rode in the second chariot while heralds cried before him.",
                      ref="Genesis 41:43", span="second chariot"),
                    s("h3", "the round clay seal", 0.61, 0.79,
                      "A clay seal is drawn on the cloth. Genesis 41:42 never uses the word seal."),
                    s("h4", "the striped woven cloth", 0.80, 0.90,
                      "A striped cloth lies under the seal. The verse names fine linen but gives no stripes."),
                    s("h5", "the wooden latch box", 0.78, 0.70,
                      "A box with a wooden latch sits beside the seal. It is scenery only."),
                    s("h6", "the burning oil lamp", 0.13, 0.57,
                      "A small lamp lights the table. It is scenery only."),
                ],
                ["h1", "h3"],
            ),
        ),
        choose_item(
            "detective-ephah",
            "At nightfall the field-hand reports what she carried home from gleaning. What amount does Ruth 2:17 give?",
            ["About an ephah of barley", "Six measures of barley", "About an ephah of wheat", "Ten sheaves of barley"],
            "About an ephah of barley",
            "Ruth 2:17 says she beat out what she had gleaned and it was about an ephah of barley. The basket in the picture is not in the verse.",
            [ev("Ruth 2:17", "about an ephah of barley")],
            2,
            image=RUTH[1],
            caption=CAP_FIELD,
            scene=scene(
                [
                    s("h1", "the ears of barley held in her hand", 0.40, 0.55,
                      "She holds a few ears. Ruth 2:2 has her ask to go to the field and glean ears of corn after someone in whose sight she might find grace.",
                      ref="Ruth 2:2", span="glean ears of corn"),
                    s("h2", "the loose ears on the ground", 0.78, 0.92,
                      "A few ears lie in the stubble. Ruth 2:17 says she gleaned until even, beat out what she had gleaned, and it was about an ephah of barley.",
                      ref="Ruth 2:17", span="about an ephah of barley"),
                    s("h3", "the bound sheaves at the left", 0.11, 0.38,
                      "Sheaves stand at the field's edge. Ruth 2:7 has her ask to glean and gather after the reapers among the sheaves.",
                      ref="Ruth 2:7", span="among the sheaves"),
                    s("h4", "the woven basket", 0.15, 0.86,
                      "A basket holds a little grain. No basket is named in Ruth 2."),
                    s("h5", "the olive tree", 0.13, 0.11,
                      "A tree shades the field edge. It is scenery only."),
                    s("h6", "the houses on the far hill", 0.87, 0.23,
                      "A small town sits in the distance. It is scenery and not a named place."),
                    s("h7", "the standing barley", 0.85, 0.50,
                      "Ripe barley stands uncut. Ruth 2:23 says she gleaned to the end of barley harvest and of wheat harvest.",
                      ref="Ruth 2:23", span="end of barley harvest"),
                ],
                ["h1", "h2"],
            ),
        ),
        choose_item(
            "detective-measures",
            "A night watchman muddles how much grain Boaz measured into the vail. What amount does Ruth 3:15 give?",
            ["Six measures of barley", "Ten measures of barley", "About an ephah of barley", "Two measures of barley"],
            "Six measures of barley",
            "Ruth 3:15 says Boaz measured six measures of barley and laid it on her. The cloth over the wall in the picture is only scenery.",
            [ev("Ruth 3:15", "measured six")],
            3,
            image=RUTH[2],
            caption=CAP_NIGHT,
            scene=scene(
                [
                    s("h1", "the large heap of threshed grain", 0.52, 0.55,
                      "Grain lies heaped on the floor. Ruth 3:15 says Boaz measured six measures of barley and laid it on her, and she went into the city.",
                      ref="Ruth 3:15", span="measured six"),
                    s("h2", "the heap of grain at the left", 0.13, 0.48,
                      "A second heap lies across the floor. Ruth 3:7 says Boaz went to lie down at the end of the heap of corn.",
                      ref="Ruth 3:7", span="end of the heap of corn"),
                    s("h3", "the bound bundle of ears", 0.16, 0.82,
                      "A bundle lies tied with a cord. Ruth 3:2 says Boaz winnows barley that night in the threshingfloor.",
                      ref="Ruth 3:2", span="threshingfloor"),
                    s("h4", "the small oil lamp on the stone block", 0.87, 0.42,
                      "A lamp burns on a block. It is scenery only."),
                    s("h5", "the tall clay jar", 0.77, 0.39,
                      "A jar stands by the wall. It is scenery only."),
                    s("h6", "the full moon", 0.27, 0.07,
                      "The moon hangs over the hills. Ruth 3:8 says midnight, but the moon itself is scenery."),
                    s("h7", "the dark purple cloth over the stone wall", 0.81, 0.77,
                      "A cloth lies on the wall. Ruth 3:15 names a vail that was held out, but this drawn cloth is only scenery."),
                ],
                ["h1", "h2"],
            ),
        ),
        choose_item(
            "detective-elders",
            "A gate-keeper asks how many of the elders Boaz gathered before the kinsman. What number does Ruth 4:2 give?",
            ["Ten men", "Seven men", "Twelve men", "Three men"],
            "Ten men",
            "Ruth 4:2 says Boaz took ten men of the elders of the city. The picture shows only a few people, and the scroll in it is blank.",
            [ev("Ruth 4:2", "ten men of the elders")],
            1,
            image=RUTH[3],
            caption=CAP_GATE,
            scene=scene(
                [
                    s("h1", "the arched gate with open doors", 0.62, 0.20,
                      "The gate stands open behind the group. Ruth 4:1 says Boaz went up to the gate and sat down there.",
                      ref="Ruth 4:1", span="sat him down there"),
                    s("h2", "the bearded man with folded arms", 0.21, 0.30,
                      "One of several men standing near. Ruth 4:2 says Boaz took ten men of the elders of the city and told them to sit down. The picture shows fewer.",
                      ref="Ruth 4:2", span="ten men of the elders"),
                    s("h3", "the blank scroll", 0.46, 0.66,
                      "A man holds a scroll with nothing on it. The picture carries no verse."),
                    s("h4", "the woman in the white head cloth", 0.10, 0.42,
                      "A woman stands among the group. She is not identified, and the verse does not place her here."),
                    s("h5", "the market awning", 0.94, 0.15,
                      "A striped awning edges the picture. It is scenery only."),
                    s("h6", "the basket at the lower left", 0.06, 0.90,
                      "A basket stands by the group. It is scenery only."),
                    s("h7", "the elder with a hand at his chin", 0.84, 0.31,
                      "A listener weighs the matter. Ruth 4:9 has Boaz tell the elders and all the people, Ye are witnesses this day.",
                      ref="Ruth 4:9", span="witnesses this day"),
                ],
                ["h1", "h2"],
            ),
        ),
        choose_item(
            "detective-stones",
            "A shepherd lad's bag is open on the table. How many smooth stones does 1 Samuel 17:40 say he chose from the brook?",
            ["Five", "Three", "Seven", "Twelve"],
            "Five",
            "1 Samuel 17:40 says he chose five smooth stones out of the brook and put them in his shepherd's bag. The picture shows a sling and no stone.",
            [ev("1 Samuel 17:40", "five smooth stones")],
            1,
            image=SLING,
            caption=CAP_SLING,
            scene=scene(
                [
                    s("h1", "the leather pouch", 0.39, 0.75,
                      "A sling pouch cradles a stone. 1 Samuel 17:40 says he chose five smooth stones out of the brook and put them in his shepherd's bag.",
                      ref="1 Samuel 17:40", span="five smooth stones"),
                    s("h2", "the right-hand cord", 0.93, 0.35,
                      "A cord is whirled to throw. 1 Samuel 17:49 says he took a stone from his bag and slang it.",
                      ref="1 Samuel 17:49", span="slang"),
                    s("h3", "the left-hand cord", 0.19, 0.25,
                      "The other cord loops away from the pouch. The verse gives no material for the cords."),
                    s("h4", "the knot at the top left", 0.36, 0.17,
                      "A knot ends the cord. It is scenery only."),
                    s("h5", "the stitched edge of the pouch", 0.49, 0.85,
                      "A line of stitches runs along the pouch. It is scenery only."),
                    s("h6", "the knot at the lower left", 0.16, 0.63,
                      "A knot joins the cord to the pouch. It is scenery only."),
                ],
                ["h1", "h2"],
            ),
        ),
        choose_item(
            "detective-den",
            "A rumour in Babylon says the king's own guards shut the lions' mouths. Whom does Daniel 6:22 say did it?",
            ["An angel sent by God", "The king's guards", "Daniel's friends", "The sealed stone"],
            "An angel sent by God",
            "Daniel 6:22 says God sent his angel and shut the lions' mouths. The rumour card is not in the text.",
            [ev("Daniel 6:22", "My God hath sent his angel")],
            2,
            caption="",
            scene=cards(
                [
                    s("h1", "Card: into the den", 0.2, 0.3,
                      "The king commanded, and Daniel was cast into the den of lions. He told Daniel that his God would deliver him.",
                      ref="Daniel 6:16", span="cast"),
                    s("h2", "Card: the stone and the signet", 0.5, 0.3,
                      "A stone was laid on the mouth of the den, and the king sealed it with his own signet and the signet of his lords.",
                      ref="Daniel 6:17", span="sealed it with his own signet"),
                    s("h3", "Card: Daniel's own report", 0.8, 0.3,
                      "Daniel says God sent his angel and shut the lions' mouths, and that he was found innocent and was not hurt.",
                      ref="Daniel 6:22", span="My God hath sent his angel"),
                    s("h4", "Card: the morning after", 0.2, 0.7,
                      "The king was glad, and Daniel was taken up out of the den with no manner of hurt found upon him.",
                      ref="Daniel 6:23", span="no manner of hurt"),
                    s("h5", "Card: a street rumour", 0.5, 0.7,
                      "A tale says the guards shut the lions' mouths themselves. No verse on these cards says so."),
                    s("h6", "Card: a storyteller's extra", 0.8, 0.7,
                      "A storyteller adds that the lions lay down like lambs. The text says only that their mouths were shut."),
                ],
                ["h3", "h2"],
            ),
        ),
        choose_item(
            "detective-visitors",
            "A pageant script lists three kings at the house. Using only Matthew 2:1-11, does the text say there were three wise men?",
            ["Yes", "No", "Not stated"],
            "Not stated",
            "Matthew 2 names three gifts, gold and frankincense and myrrh, but it never gives a number of visitors and never calls them kings.",
            [ev("Matthew 2:1", "wise men from the east"), ev("Matthew 2:11", "gold, and frankincense, and myrrh")],
            3,
            caption="",
            scene=cards(
                [
                    s("h1", "Card: the visitors", 0.2, 0.3,
                      "Wise men from the east came to Jerusalem. The verse gives no count.",
                      ref="Matthew 2:1", span="wise men from the east"),
                    s("h2", "Card: the star", 0.5, 0.3,
                      "They say they saw his star in the east and have come to worship him.",
                      ref="Matthew 2:2", span="we have seen his star in the east"),
                    s("h3", "Card: the house and the gifts", 0.8, 0.3,
                      "They came into the house, saw the young child with Mary, and presented gold, frankincense and myrrh. Three gifts are named, not three people.",
                      ref="Matthew 2:11", span="gold, and frankincense, and myrrh"),
                    s("h4", "Card: the star stops", 0.2, 0.7,
                      "The star went before them until it stood over where the young child was.",
                      ref="Matthew 2:9", span="stood over where the young child was"),
                    s("h5", "Card: the pageant script", 0.5, 0.7,
                      "A script lists three kings with camels. That comes from tradition and not from the other cards."),
                    s("h6", "Card: a carol line", 0.8, 0.7,
                      "A carol line gives the visitors a count. A carol is not part of the text."),
                ],
                ["h1", "h3"],
            ),
        ),
    ]
    return {"id": "bible-detective", "title": "Bible Detective", "kind": "choose", "roundSize": 3, "mechanic": "scene", "items": items}


# ---------------------------------------------------------------- G22


def escape(verses: dict) -> dict:
    def ev(ref, span=None):
        return cite_ref(verses, ref, span)

    def s(*args, **kwargs):
        return spot(verses, *args, **kwargs)

    def room(item_id, image, caption, prompt, options, answer, note, evidence, difficulty, spots, need, inventory):
        return choose_item(
            item_id, prompt, options, answer, note, evidence, difficulty,
            image=image, caption=caption, scene=scene(spots, need, inventory),
        )

    exit_open = "The way out is clear. Enter the door code."
    items = [
        room(
            "escape-pit", ARCHIVE, CAP_ARCHIVE,
            "The way out asks for a code word. Genesis 37:24 calls the pit empty and says something was not in it. What?",
            ["Water", "Bread", "Stones", "Rope"], "Water",
            "Genesis 37:24 says the pit was empty and that there was no water in it.",
            [ev("Genesis 37:24", "no water in it")], 1,
            [
                s("h1", "the round clay seal", 0.61, 0.79,
                  "You pick up the clay seal.", gives="seal"),
                s("h2", "the wooden latch box", 0.78, 0.70,
                  "Inside the box lies a wooden pin that fits the way out.",
                  requires="seal", gives="pin", locked="The latch box has a round hollow in its lid. Something must fit it."),
                s("h3", "the open scroll on the table", 0.40, 0.68,
                  "The scroll says the brothers took him and cast him into a pit, and the pit was empty, with no water in it.",
                  ref="Genesis 37:24", span="no water in it"),
                s("h4", "the scrolls on the middle shelf", 0.59, 0.27,
                  "A shelf scroll says the brothers stripped Joseph out of his coat of many colours before they cast him in.",
                  ref="Genesis 37:23", span="stript Joseph out of his coat"),
                s("h5", "the burning oil lamp", 0.13, 0.57, "A small lamp lights the table. It is scenery only."),
                s("h6", "the teal bowl", 0.08, 0.78, "A plain bowl rests at the table edge. It is scenery only."),
                s("h7", "the arched opening, the way out", 0.20, 0.27, exit_open,
                  requires="pin", locked="The way out is held fast by a wooden pin."),
            ],
            ["h3", "h4", "h7"],
            [prop("seal", "a clay seal"), prop("pin", "a wooden latch pin")],
        ),
        room(
            "escape-officer", ARCHIVE, CAP_ARCHIVE,
            "The way out asks for a name. Genesis 39:1 says an officer of Pharaoh, captain of the guard, bought Joseph. What was his name?",
            ["Potiphar", "Potipherah", "Jethro", "Hamor"], "Potiphar",
            "Genesis 39:1 names Potiphar, an officer of Pharaoh and captain of the guard. Potipherah is the priest of On in Genesis 41:45.",
            [ev("Genesis 39:1", "Potiphar")], 2,
            [
                s("h1", "the burning oil lamp", 0.13, 0.57,
                  "You trim the lamp and take a spare wick.", gives="wick"),
                s("h2", "the scrolls on the lower shelf", 0.52, 0.53,
                  "Behind the scrolls lies a small bone hook.",
                  requires="wick", gives="hook", locked="The lower shelf is too dim to search."),
                s("h3", "the open scroll on the table", 0.40, 0.68,
                  "The scroll says Joseph was brought down to Egypt, and that an officer of Pharaoh, captain of the guard, an Egyptian, bought him from the Ishmeelites.",
                  ref="Genesis 39:1", span="Potiphar"),
                s("h4", "the scrolls on the right-hand shelf", 0.88, 0.42,
                  "A shelf scroll says Joseph's master put him into the prison, a place where the king's prisoners were bound.",
                  ref="Genesis 39:20", span="put him into the prison"),
                s("h5", "the jar in the wall niche", 0.36, 0.29, "A small jar sits in the niche. It is scenery only."),
                s("h6", "the striped cloth hanging from the shelf", 0.84, 0.12, "A striped cloth hangs here. It is scenery only."),
                s("h7", "the arched opening, the way out", 0.20, 0.27, exit_open,
                  requires="hook", locked="A knotted cord holds the way shut. A hook might pick it loose."),
            ],
            ["h3", "h4", "h7"],
            [prop("wick", "a spare lamp wick"), prop("hook", "a small bone hook")],
        ),
        room(
            "escape-thirty", ARCHIVE, CAP_ARCHIVE,
            "The way out asks for an age. Genesis 41:46 gives Joseph's age when he stood before Pharaoh. How old was he?",
            ["Thirty years old", "Seventeen years old", "Forty years old", "An hundred and ten years old"], "Thirty years old",
            "Genesis 41:46 says Joseph was thirty years old when he stood before Pharaoh king of Egypt.",
            [ev("Genesis 41:46", "thirty years old")], 2,
            [
                s("h1", "the striped cloth on the table", 0.80, 0.90,
                  "Wrapped in the cloth is a small bronze key.", gives="key"),
                s("h2", "the wooden latch box", 0.78, 0.70,
                  "Inside the box lies an iron ring that fits the way out.",
                  requires="key", gives="ring", locked="The latch box is locked fast."),
                s("h3", "the open scroll on the table", 0.40, 0.68,
                  "The scroll says Joseph was thirty years old when he stood before Pharaoh king of Egypt.",
                  ref="Genesis 41:46", span="thirty years old"),
                s("h4", "the scrolls on the middle shelf", 0.59, 0.27,
                  "A shelf scroll says Pharaoh told him, I have set thee over all the land of Egypt.",
                  ref="Genesis 41:41", span="over all the land of Egypt"),
                s("h5", "the blue-green pot on the shelf", 0.67, 0.40, "A glazed pot stands among the scrolls. It is scenery only."),
                s("h6", "the burning oil lamp", 0.13, 0.57, "A small lamp lights the table. It is scenery only."),
                s("h7", "the arched opening, the way out", 0.20, 0.27, exit_open,
                  requires="ring", locked="The way out has no handle. Something must be fitted to it."),
            ],
            ["h3", "h4", "h7"],
            [prop("key", "a small bronze key"), prop("ring", "an iron ring")],
        ),
        room(
            "escape-sent", ARCHIVE, CAP_ARCHIVE,
            "The way out asks for a purpose. In Genesis 45:5 Joseph says God sent him before his brothers. For what?",
            ["To preserve life", "To build a granary", "To avenge the pit", "To rule his brothers"], "To preserve life",
            "Genesis 45:5 says God did send him before them to preserve life.",
            [ev("Genesis 45:5", "to preserve life")], 3,
            [
                s("h1", "the pot above the scrolls", 0.54, 0.08,
                  "You find a flask of lamp oil.", gives="oil"),
                s("h2", "the burning oil lamp", 0.13, 0.57,
                  "The lamp burns again, and you light a taper from it.",
                  requires="oil", gives="taper", locked="The lamp is nearly dry."),
                s("h3", "the open scroll on the table", 0.40, 0.68,
                  "The scroll says Joseph told his brothers not to be grieved or angry that they sold him, for God sent him before them to preserve life.",
                  ref="Genesis 45:5", span="to preserve life"),
                s("h4", "the scrolls on the right-hand shelf", 0.88, 0.42,
                  "A shelf scroll says Joseph told them to come near, and that he was Joseph their brother, whom they sold into Egypt.",
                  ref="Genesis 45:4", span="whom ye sold into Egypt"),
                s("h5", "the teal bowl", 0.08, 0.78, "A plain bowl rests at the table edge. It is scenery only."),
                s("h6", "the striped cloth on the table", 0.80, 0.90, "A striped cloth lies across the table end. It is scenery only."),
                s("h7", "the arched opening, the way out", 0.20, 0.27, exit_open,
                  requires="taper", locked="The way beyond is too dark to enter."),
            ],
            ["h3", "h4", "h7"],
            [prop("oil", "a flask of lamp oil"), prop("taper", "a lit taper")],
        ),
        room(
            "escape-chronicles", ARCHIVE, CAP_ARCHIVE_ANY,
            "The way out asks what was read. On the night the king could not sleep, what did he command to be brought and read before him?",
            ["The book of records of the chronicles", "The book of the law", "The letters of the governors", "A roll of the king's treasures"],
            "The book of records of the chronicles",
            "Esther 6:1 says the king could not sleep and commanded the book of records of the chronicles to be brought and read before him.",
            [ev("Esther 6:1", "the book of records of the chronicles")], 1,
            [
                s("h1", "the striped cloth on the table", 0.80, 0.90,
                  "Wrapped in the cloth is a small bronze key.", gives="key"),
                s("h2", "the wooden latch box", 0.78, 0.70,
                  "Inside the box lies a wooden pin that fits the way out.",
                  requires="key", gives="pin", locked="The latch box is locked fast."),
                s("h3", "the open scroll on the table", 0.40, 0.68,
                  "The scroll says the king could not sleep that night and commanded the book of records of the chronicles to be brought, and it was read before him.",
                  ref="Esther 6:1", span="the book of records of the chronicles"),
                s("h4", "the scrolls on the middle shelf", 0.59, 0.27,
                  "A shelf scroll says it was found written that Mordecai had told of two of the king's chamberlains who sought to lay hand on the king.",
                  ref="Esther 6:2", span="Mordecai had told"),
                s("h5", "the burning oil lamp", 0.13, 0.57, "A small lamp lights the table. It is scenery only."),
                s("h6", "the olive branch in the corner", 0.10, 0.10, "A branch leans in from the corner. It is scenery only."),
                s("h7", "the arched opening, the way out", 0.20, 0.27, exit_open,
                  requires="pin", locked="The way out is held fast by a wooden pin."),
            ],
            ["h3", "h4", "h7"],
            [prop("key", "a small bronze key"), prop("pin", "a wooden latch pin")],
        ),
        room(
            "escape-ring", ARCHIVE, CAP_ARCHIVE_ANY,
            "The way out asks what seals a royal writing. Esther 8:8 says a writing sealed with this may not be reversed. With what?",
            ["The king's ring", "The king's crown", "A clay tablet", "The governor's staff"], "The king's ring",
            "Esther 8:8 says the writing is sealed with the king's ring and that no man may reverse it.",
            [ev("Esther 8:8", "sealed with the king’s ring")], 2,
            [
                s("h1", "the teal bowl", 0.08, 0.78,
                  "In the bowl lies a lump of sealing wax.", gives="wax"),
                s("h2", "the round clay seal", 0.61, 0.79,
                  "Pressed in the wax, the seal leaves a clear mark that fits the way out.",
                  requires="wax", gives="mark", locked="The seal needs something soft to press into."),
                s("h3", "the open scroll on the table", 0.40, 0.68,
                  "The scroll says writings in the king's name are sealed with the king's ring, and no man may reverse them.",
                  ref="Esther 8:8", span="sealed with the king’s ring"),
                s("h4", "the scrolls on the right-hand shelf", 0.88, 0.42,
                  "A shelf scroll says a writing was sent out in the name of king Ahasuerus and sealed with the king's ring.",
                  ref="Esther 3:12", span="sealed with the king’s ring"),
                s("h5", "the jar in the wall niche", 0.36, 0.29, "A small jar sits in the niche. It is scenery only."),
                s("h6", "the burning oil lamp", 0.13, 0.57, "A small lamp lights the table. It is scenery only."),
                s("h7", "the arched opening, the way out", 0.20, 0.27, exit_open,
                  requires="mark", locked="The way out bears a blank sealing panel."),
            ],
            ["h3", "h4", "h7"],
            [prop("wax", "a lump of sealing wax"), prop("mark", "a wax impression")],
        ),
        room(
            "escape-vessel", ARCHIVE, CAP_ARCHIVE_ANY,
            "The way out asks where deeds were stored. In Jeremiah 32:14, where are the evidences to be put so that they last many days?",
            ["In an earthen vessel", "In a coffer of gold", "In the treasure house", "In a cedar chest"], "In an earthen vessel",
            "Jeremiah 32:14 says to put the sealed and open evidences in an earthen vessel so that they may continue many days.",
            [ev("Jeremiah 32:14", "put them in an earthen vessel")], 3,
            [
                s("h1", "the scrolls on the lower shelf", 0.52, 0.53,
                  "Between the scrolls lies a small bronze key.", gives="key"),
                s("h2", "the jar in the wall niche", 0.36, 0.29,
                  "The jar opens, and a clay stopper lies inside that fits the way out.",
                  ref="Jeremiah 32:14", span="put them in an earthen vessel",
                  requires="key", gives="stopper", locked="The jar's lid is stuck fast. It has a small lock."),
                s("h3", "the open scroll on the table", 0.40, 0.68,
                  "The scroll says Jeremiah signed the evidence, sealed it, took witnesses, and weighed the money in the balances.",
                  ref="Jeremiah 32:10", span="subscribed the evidence"),
                s("h4", "the scrolls on the right-hand shelf", 0.88, 0.42,
                  "A shelf scroll says he took the evidence of the purchase, both the sealed copy and the open one.",
                  ref="Jeremiah 32:11", span="that which was open"),
                s("h5", "the burning oil lamp", 0.13, 0.57, "A small lamp lights the table. It is scenery only."),
                s("h6", "the teal bowl", 0.08, 0.78, "A plain bowl rests at the table edge. It is scenery only."),
                s("h7", "the arched opening, the way out", 0.20, 0.27, exit_open,
                  requires="stopper", locked="The way out is sealed with a clay stopper hole. A matching stopper is needed."),
            ],
            ["h3", "h4", "h2", "h7"],
            [prop("key", "a small bronze key"), prop("stopper", "a clay stopper")],
        ),
        room(
            "escape-law", ARCHIVE, CAP_ARCHIVE_ANY,
            "The way out asks what was found. What did Hilkiah the high priest say he had found in the house of the LORD in 2 Kings 22:8?",
            ["The book of the law", "The golden candlestick", "The ark of the testimony", "The king's seal"], "The book of the law",
            "2 Kings 22:8 says Hilkiah found the book of the law in the house of the LORD and gave it to Shaphan, who read it.",
            [ev("2 Kings 22:8", "the book of the law")], 3,
            [
                s("h1", "the pot above the scrolls", 0.54, 0.08,
                  "In the pot lies a pair of small bronze tongs.", gives="tongs"),
                s("h2", "the blue-green pot on the shelf", 0.67, 0.40,
                  "The tongs lift out a bone stylus that fits the way out.",
                  requires="tongs", gives="stylus", locked="The pot's mouth is too narrow for a hand."),
                s("h3", "the open scroll on the table", 0.40, 0.68,
                  "The scroll says Hilkiah told Shaphan the scribe that he had found the book of the law in the house of the LORD, and gave it to him, and he read it.",
                  ref="2 Kings 22:8", span="the book of the law"),
                s("h4", "the scrolls on the middle shelf", 0.59, 0.27,
                  "A shelf scroll says Shaphan showed the king that the priest had delivered him a book, and read it before the king.",
                  ref="2 Kings 22:10", span="read it before the king"),
                s("h5", "the round clay seal", 0.61, 0.79, "A clay seal lies on the cloth. It is a prop and is not in the verses."),
                s("h6", "the burning oil lamp", 0.13, 0.57, "A small lamp lights the table. It is scenery only."),
                s("h7", "the arched opening, the way out", 0.20, 0.27, exit_open,
                  requires="stylus", locked="A thin bar holds the way shut. A narrow tool is needed."),
            ],
            ["h3", "h4", "h7"],
            [prop("tongs", "a pair of bronze tongs"), prop("stylus", "a bone stylus")],
        ),
        room(
            "escape-two-chains", COURTYARD, CAP_COURTYARD,
            "The gate asks how many. How many chains bound Peter as he slept between two soldiers in Acts 12:6?",
            ["Two chains", "One chain", "Three chains", "Seven chains"], "Two chains",
            "Acts 12:6 says Peter was sleeping between two soldiers, bound with two chains.",
            [ev("Acts 12:6", "bound with two chains")], 1,
            [
                s("h1", "the clay jar", 0.08, 0.72,
                  "In the jar you find a small flask of oil.", gives="oil"),
                s("h2", "the keyhole plate on the gate", 0.91, 0.49,
                  "The oil frees the plate, and an iron key drops into your hand.",
                  requires="oil", gives="key", locked="The keyhole plate is stiff with rust."),
                s("h3", "the iron chain on the paving", 0.54, 0.80,
                  "Acts 12:6 says Peter was sleeping between two soldiers, bound with two chains.",
                  ref="Acts 12:6", span="bound with two chains"),
                s("h4", "the open iron cuff", 0.68, 0.86,
                  "The cuff is open. Acts 12:7 says his chains fell off from his hands.",
                  ref="Acts 12:7", span="chains fell off"),
                s("h5", "the wall lamp", 0.58, 0.36, "The lamp is scenery. The verses do not mention it."),
                s("h6", "the olive tree", 0.10, 0.17, "A tree leans over the yard. It is scenery only."),
                s("h7", "the barred iron gate, the exit door", 0.83, 0.46, exit_open,
                  requires="key", locked="The gate is locked. It needs a key."),
            ],
            ["h3", "h4", "h7"],
            [prop("oil", "a small flask of oil"), prop("key", "an iron key")],
        ),
        room(
            "escape-rhoda", COURTYARD, CAP_COURTYARD,
            "The gate asks for a name. In Acts 12:13 Peter knocked at the door of the gate, and a young woman came to listen. What was her name?",
            ["Rhoda", "Dorcas", "Lydia", "Priscilla"], "Rhoda",
            "Acts 12:13 says a damsel named Rhoda came to hearken when Peter knocked.",
            [ev("Acts 12:13", "Rhoda")], 2,
            [
                s("h1", "the low stone wall", 0.34, 0.56,
                  "You pry a loose stone from the wall.", gives="stone"),
                s("h2", "the keyhole plate on the gate", 0.91, 0.49,
                  "Struck with the stone, the plate falls away and an iron door ring lies behind it.",
                  requires="stone", gives="ring", locked="The plate is rusted shut."),
                s("h3", "the stone step by the gate", 0.88, 0.78,
                  "Acts 12:13 says Peter knocked at the door of the gate, and a damsel named Rhoda came to hearken.",
                  ref="Acts 12:13", span="Rhoda"),
                s("h4", "the domed house with lit windows", 0.13, 0.37,
                  "Acts 12:12 says Peter came to the house of Mary the mother of John Mark, where many were gathered praying. The house in the picture is not that house.",
                  ref="Acts 12:12", span="where many were gathered together praying"),
                s("h5", "the wall lamp", 0.58, 0.36, "The lamp is scenery. The verses do not mention it."),
                s("h6", "the full moon", 0.27, 0.19, "The moon is scenery. The verses do not mention it."),
                s("h7", "the barred iron gate, the exit door", 0.83, 0.46, exit_open,
                  requires="ring", locked="The gate has no ring to pull it."),
            ],
            ["h3", "h4", "h7"],
            [prop("stone", "a loose wall stone"), prop("ring", "an iron door ring")],
        ),
        room(
            "escape-first-husband", RUTH[3], CAP_GATE,
            "The gate asks for a name. In Ruth 4:10 Boaz says he has bought Ruth to be his wife. Whose wife had she been?",
            ["Mahlon", "Chilion", "Elimelech", "Boaz"], "Mahlon",
            "Ruth 4:10 calls Ruth the wife of Mahlon. Chilion was his brother and Elimelech their father.",
            [ev("Ruth 4:10", "the wife of Mahlon")], 3,
            [
                s("h1", "the basket at the lower left", 0.06, 0.90,
                  "In the basket lies a cord of plaited reeds.", gives="cord"),
                s("h2", "the blank scroll", 0.46, 0.66,
                  "The cord loosens the roll, and a blank clay tag falls out.",
                  requires="cord", gives="tag", locked="The scroll is rolled tight and tied."),
                s("h3", "the elder with a hand at his chin", 0.84, 0.31,
                  "Ruth 4:10 has Boaz say Ruth the Moabitess, the wife of Mahlon, is bought to be his wife, to raise up the name of the dead.",
                  ref="Ruth 4:10", span="the wife of Mahlon"),
                s("h4", "the bearded man with folded arms", 0.21, 0.30,
                  "Ruth 4:9 has Boaz tell the elders he has bought all that was Elimelech's, Chilion's and Mahlon's, from the hand of Naomi.",
                  ref="Ruth 4:9", span="Elimelech’s"),
                s("h5", "the market awning", 0.94, 0.15, "A striped awning edges the picture. It is scenery only."),
                s("h6", "the olive branch at the top left", 0.13, 0.07, "A branch leans in from the corner. It is scenery only."),
                s("h7", "the arched gate, the exit door", 0.62, 0.20, exit_open,
                  requires="tag", locked="The gate is barred. A marked tag is needed to lift the bar."),
            ],
            ["h3", "h4", "h7"],
            [prop("cord", "a cord of plaited reeds"), prop("tag", "a blank clay tag")],
        ),
        room(
            "escape-obed", RUTH[3], CAP_GATE,
            "The gate asks for a name. The neighbouring women named the child in Ruth 4:17, the father of Jesse. What name did they give him?",
            ["Obed", "Jesse", "Mahlon", "Boaz"], "Obed",
            "Ruth 4:17 says they called his name Obed, the father of Jesse, the father of David.",
            [ev("Ruth 4:17", "they called his name Obed")], 2,
            [
                s("h1", "the market awning", 0.94, 0.15,
                  "You unhook a tent pole from the awning.", gives="pole"),
                s("h2", "the worn paving at the foot of the gate", 0.60, 0.86,
                  "The pole lifts a loose flagstone, and an iron latch lies beneath it.",
                  requires="pole", gives="latch", locked="A flagstone sits crooked and too heavy to lift by hand."),
                s("h3", "the bearded man holding the scroll", 0.43, 0.27,
                  "Ruth 4:13 says Boaz took Ruth and she was his wife, and she bare a son.",
                  ref="Ruth 4:13", span="she bare a son"),
                s("h4", "the woman in the white head cloth", 0.10, 0.42,
                  "Ruth 4:14 says the women told Naomi, Blessed be the LORD, who has not left her without a kinsman.",
                  ref="Ruth 4:14", span="without a kinsman"),
                s("h5", "the blank scroll", 0.46, 0.66, "The scroll has nothing written on it. The picture carries no verse."),
                s("h6", "the basket at the lower left", 0.06, 0.90, "A basket stands by the group. It is scenery only."),
                s("h7", "the arched gate, the exit door", 0.62, 0.20, exit_open,
                  requires="latch", locked="The gate has no latch to open it."),
            ],
            ["h3", "h4", "h7"],
            [prop("pole", "a tent pole"), prop("latch", "an iron latch")],
        ),
    ]
    return {"id": "escape-the-bible-room", "title": "Escape the Bible Room", "kind": "choose", "roundSize": 3, "mechanic": "scene", "items": items}


# ---------------------------------------------------------------- G23


ROUTES = [
    (
        "journey-exodus", "Exodus", 1,
        [
            ("A basket: an ark of bulrushes in the flags", "Exodus 2:3"),
            ("A bush: a flame of fire, and not consumed", "Exodus 3:2"),
            ("A sea: the waters were divided", "Exodus 14:21"),
            ("Dew: a small round thing on the wilderness", "Exodus 16:14"),
            ("A mountain: two tables of stone", "Exodus 31:18"),
        ],
        "The route follows Exodus 2, then 3, then 14, then 16, then 31.",
        "The route runs from a child laid among the flags to tables of stone on the mountain.",
    ),
    (
        "journey-joshua", "Joshua", 2,
        [
            ("A river: go over this Jordan", "Joshua 1:2"),
            ("Dry ground: the priests stood firm in Jordan", "Joshua 3:17"),
            ("A heap: twelve stones set up in Jordan", "Joshua 4:9"),
            ("A wall: it fell down flat", "Joshua 6:20"),
            ("A choice: whom to serve this day", "Joshua 24:15"),
        ],
        "The route follows Joshua 1, then 3, then 4, then 6, then 24.",
        "The route runs from the word to cross the Jordan to the people hearing whom they must choose to serve.",
    ),
    (
        "journey-judges", "Judges", 2,
        [
            ("A winepress: wheat threshed to hide it", "Judges 6:11"),
            ("A floor: a fleece of wool", "Judges 6:37"),
            ("A choosing: three hundred men that lapped", "Judges 7:7"),
            ("A night camp: empty pitchers with lamps within", "Judges 7:16"),
            ("A cry: the sword of the LORD and of Gideon", "Judges 7:20"),
        ],
        "The route follows Judges 6, then 6, then 7, then 7, then 7, in Gideon's story.",
        "Gideon's route goes from hiding wheat at a winepress to a cry shouted with trumpets, pitchers and lamps.",
    ),
    (
        "journey-1-samuel", "1 Samuel", 2,
        [
            ("A night call: the LORD called Samuel", "1 Samuel 3:4"),
            ("A vial: oil poured upon a head", "1 Samuel 10:1"),
            ("A horn: David anointed among his brethren", "1 Samuel 16:13"),
            ("A brook: five smooth stones and a sling", "1 Samuel 17:40"),
            ("A battle: Saul died with his three sons", "1 Samuel 31:6"),
        ],
        "The route follows 1 Samuel 3, then 10, then 16, then 17, then 31.",
        "The route begins with a child hearing his name in the night and ends with a king and his sons falling together.",
    ),
    (
        "journey-2-samuel", "2 Samuel", 3,
        [
            ("Hebron: the elders anoint David king over Israel", "2 Samuel 5:3"),
            ("A road: the ark brought up with gladness", "2 Samuel 6:12"),
            ("A palace: a house of cedar beside the ark", "2 Samuel 7:2"),
            ("A roof: a woman washing herself", "2 Samuel 11:2"),
            ("A reply: a prophet says, thou art the man", "2 Samuel 12:7"),
        ],
        "The route follows 2 Samuel 5, then 6, then 7, then 11, then 12.",
        "David's route rises from an anointing at Hebron and turns when the prophet Nathan confronts him.",
    ),
    (
        "journey-1-kings", "1 Kings", 3,
        [
            ("A prayer: an understanding heart to judge the people", "1 Kings 3:9"),
            ("A house: finished after seven years of building", "1 Kings 6:38"),
            ("A brook: ravens bring bread and flesh", "1 Kings 17:6"),
            ("A sacrifice: the fire of the LORD fell", "1 Kings 18:38"),
            ("A quiet: a still small voice after the fire", "1 Kings 19:12"),
        ],
        "The route follows 1 Kings 3, then 6, then 17, then 18, then 19.",
        "Solomon asks for wisdom and the house is finished, then the route ends not in the fire but in a still small voice.",
    ),
    (
        "journey-luke", "Luke", 1,
        [
            ("A reply: Mary answers the angel's word", "Luke 1:38"),
            ("A manger: wrapped in swaddling clothes", "Luke 2:7"),
            ("The temple: sitting among the doctors", "Luke 2:46"),
            ("Calvary: the place where they crucified him", "Luke 23:33"),
            ("An empty place: he is not here, but is risen", "Luke 24:6"),
        ],
        "The route follows Luke 1, then 2, then 2, then 23, then 24.",
        "The route runs from Mary's answer to the angel to the message that he is risen.",
    ),
    (
        "journey-acts", "Acts", 2,
        [
            ("A cloud: he was taken up out of their sight", "Acts 1:9"),
            ("Tongues: filled with the Holy Ghost", "Acts 2:4"),
            ("A light: from heaven near Damascus", "Acts 9:3"),
            ("A prison: his chains fell off", "Acts 12:7"),
            ("An earthquake: the doors were opened", "Acts 16:26"),
        ],
        "The route follows Acts 1, then 2, then 9, then 12, then 16.",
        "The route moves from a cloud and new tongues to a light on the road and two prisons that open.",
    ),
    (
        "journey-daniel", "Daniel", 2,
        [
            ("A table: he would not defile himself with the king's meat", "Daniel 1:8"),
            ("A furnace: four men loose, walking in the fire", "Daniel 3:25"),
            ("A wall: fingers of a man's hand wrote", "Daniel 5:5"),
            ("A den: cast in among the lions", "Daniel 6:16"),
            ("An angel: God shut the lions' mouths", "Daniel 6:22"),
        ],
        "The route follows Daniel 1, then 3, then 5, then 6, then 6.",
        "The route moves from a refused table to a den where God shut the lions' mouths.",
    ),
    (
        "journey-esther", "Esther", 3,
        [
            ("A crown: set upon her head", "Esther 2:17"),
            ("A plan: Haman sought to destroy all the Jews", "Esther 3:6"),
            ("A warning: for such a time as this", "Esther 4:14"),
            ("A court: the golden sceptre held out", "Esther 5:2"),
            ("A gallows: they hanged Haman on it", "Esther 7:10"),
        ],
        "The route follows Esther 2, then 3, then 4, then 5, then 7.",
        "The route goes from a crown to a plot, then to a queen in the court and the plot turned back on Haman.",
    ),
    (
        "journey-ruth", "Ruth", 1,
        [
            ("A road: whither thou goest, I will go", "Ruth 1:16"),
            ("A field: about an ephah of barley gleaned", "Ruth 2:17"),
            ("A threshing floor: six measures of barley", "Ruth 3:15"),
            ("A gate: Boaz went up and sat down", "Ruth 4:1"),
            ("A birth: they called his name Obed", "Ruth 4:17"),
        ],
        "The route follows Ruth 1, then 2, then 3, then 4, then 4.",
        "The route runs from a promise on the road to a field, a threshing floor, a gate, and a baby named Obed.",
    ),
]


def journey(verses: dict) -> dict:
    def s(*args, **kwargs):
        return spot(verses, *args, **kwargs)

    created = cite(verses, "Genesis", 1, 1)
    ark = cite(verses, "Genesis", 6, 14)
    tent = cite(verses, "Genesis", 12, 8)
    corn = cite(verses, "Genesis", 41, 49)
    stops = [
        "Dawn: the heaven and the earth",
        "A boat: an ark of gopher wood",
        "A tent: Abram pitched his tent",
        "Grain: Joseph gathered corn",
    ]
    genesis = order_item(
        "journey-genesis",
        "Put these stops in the order Genesis tells them. This picture is not a map.",
        stops,
        "The path follows Genesis 1, then 6, then 12, then 41. It does not show a country.",
        [created, ark, tent, corn],
        1,
        image=ROUTE,
        caption=ILLUSTRATION,
        journal="The path runs from the first dawn to the stored grain, four scenes drawn from one book.",
        scene=scene(
            [
                s("h1", "the sunrise over the hills", 0.11, 0.43,
                  "The sun rises over the hills. The first stop is the beginning, when God created the heaven and the earth.",
                  ref="Genesis 1:1", span="God created the heaven and the earth"),
                s("h2", "the wooden boat on the water", 0.36, 0.60,
                  "A boat rides the waves. The second stop has God telling Noah to make an ark of gopher wood.",
                  ref="Genesis 6:14", span="an ark of gopher wood"),
                s("h3", "the striped tent", 0.61, 0.43,
                  "A tent stands on dry ground. The third stop has Abram pitching his tent with Bethel on the west and Hai on the east.",
                  ref="Genesis 12:8", span="pitched his tent"),
                s("h4", "the sack of grain", 0.87, 0.57,
                  "A sack of grain stands with ears of wheat. The last stop has Joseph gathering corn as the sand of the sea.",
                  ref="Genesis 41:49", span="gathered corn"),
            ],
            [],
            fewest=4,
        ),
    )
    items = [genesis]
    for item_id, book, difficulty, route, note, journal in ROUTES:
        labels = [label for label, _ in route]
        evidence = [cite_ref(verses, ref) for _, ref in route]
        if not 4 <= len(route) <= 5 or any(node["book"] != book for node in evidence):
            raise SystemExit(f"{item_id}: bad route")
        order = [(node["chapter"], node["verse"]) for node in evidence]
        if order != sorted(order):
            raise SystemExit(f"{item_id}: stops are out of book order")
        items.append(
            order_item(
                item_id,
                f"Put these {book} stops in the order the book tells them.",
                labels,
                note,
                evidence,
                difficulty,
                caption="",
                journal=journal,
            )
        )
    return {"id": "journey-through-the-bible", "title": "Journey Through the Bible", "kind": "order", "roundSize": 1, "mechanic": "journey", "items": items}


# ---------------------------------------------------------------- G24


def quest(verses: dict) -> dict:
    def ev(ref, span=None):
        return cite_ref(verses, ref, span)

    def episode(character, number, item_id, prompt, options, answer, note, evidence, difficulty, journal, image=None, caption=""):
        extra = {"character": character, "episode": number, "journal": journal, "caption": caption}
        if image:
            extra["image"] = image
        return choose_item(item_id, prompt, options, answer, note, [evidence], difficulty, **extra)

    quote = span_text(ev("Ruth 1:16", "whither thou goest, I will go"))
    items = [
        episode("Ruth", 1, "ruth-1", f"Who says, {quote}?",
                ["Naomi", "Ruth", "Boaz", "Orpah"], "Ruth",
                "Ruth 1:16 names Ruth as the speaker. The picture is not her face.",
                ev("Ruth 1:16", "whither thou goest, I will go"), 1,
                "Ruth chose to follow Naomi and made Naomi's people and God her own.", RUTH[0], CAP_RUTH),
        episode("Ruth", 2, "ruth-2", "In Ruth 2:2, what does she ask to gather in the field?",
                ["a tent", "ears of corn", "a sling", "a basket of figs"], "ears of corn",
                "Ruth 2:2 says glean ears of corn. The field in the picture is a drawing.",
                ev("Ruth 2:2", "glean ears of corn"), 1,
                "In the fields she asked leave to glean ears of corn, hoping to find grace in someone's sight.", RUTH[1], CAP_RUTH),
        episode("Ruth", 3, "ruth-3", "Where does Ruth 3:2 say Boaz winnows barley tonight?",
                ["at the town gate", "in the threshingfloor", "on the road", "by the well"], "in the threshingfloor",
                "Ruth 3:2 names the threshingfloor. The night picture is a drawing.",
                ev("Ruth 3:2", "threshingfloor"), 2,
                "Naomi told Ruth that Boaz would be winnowing barley that night in the threshingfloor.", RUTH[2], CAP_RUTH),
        episode("Ruth", 4, "ruth-4", "Where does Ruth 4:1 say Boaz sat down?",
                ["in the field", "in the threshingfloor", "at the gate", "in the house"], "at the gate",
                "Ruth 4:1 says Boaz went up to the gate and sat down. The scroll in the picture has no verse on it.",
                ev("Ruth 4:1", "went Boaz up to the gate"), 2,
                "At the city gate Boaz sat down and waited for the kinsman to come by.", RUTH[3], CAP_RUTH),
        episode("Joseph", 1, "joseph-1", "In Genesis 37:3, what did Israel make for the son of his old age?",
                ["a coat of many colours", "a chain of gold", "a staff of olive wood", "a tent of skins"], "a coat of many colours",
                "Genesis 37:3 says Israel made him a coat of many colours.",
                ev("Genesis 37:3", "made him a coat"), 1,
                "Joseph's father loved him more than all his children and made him a coat of many colours."),
        episode("Joseph", 2, "joseph-2", "Where, according to Genesis 39:20, did Joseph's master put him?",
                ["into the prison", "into a pit", "into a house of stone", "into the king's court"], "into the prison",
                "Genesis 39:20 says his master put him into the prison, a place where the king's prisoners were bound.",
                ev("Genesis 39:20", "put him into the prison"), 2,
                "Joseph's master put him into the prison, where the king's prisoners were bound."),
        episode("Joseph", 3, "joseph-3", "What did Pharaoh say he had set Joseph over, in Genesis 41:41?",
                ["all the land of Egypt", "the house of the captain of the guard", "the king's army", "the storehouses only"], "all the land of Egypt",
                "Genesis 41:41 says Pharaoh set him over all the land of Egypt.",
                ev("Genesis 41:41", "over all the land of Egypt"), 2,
                "Pharaoh set Joseph over all the land of Egypt."),
        episode("Joseph", 4, "joseph-4", "How old does Genesis 50:26 say Joseph was when he died?",
                ["an hundred and ten years", "an hundred and twenty years", "an hundred and forty years", "ninety years"], "an hundred and ten years",
                "Genesis 50:26 says Joseph died being an hundred and ten years old.",
                ev("Genesis 50:26", "an hundred and ten years old"), 3,
                "Joseph died at an hundred and ten years old and was put in a coffin in Egypt."),
        episode("Esther", 1, "esther-1", "What did the king set upon her head when he made her queen instead of Vashti, in Esther 2:17?",
                ["the royal crown", "a wreath of olive", "a veil of fine linen", "a chain of gold"], "the royal crown",
                "Esther 2:17 says the king set the royal crown upon her head and made her queen instead of Vashti.",
                ev("Esther 2:17", "set the royal crown upon her head"), 1,
                "The king loved Esther above all the women and made her queen in place of Vashti."),
        episode("Esther", 2, "esther-2", "Mordecai wonders whether she came to the kingdom for what, in Esther 4:14?",
                ["for such a time as this", "for the king's pleasure", "for her father's house", "for a feast of joy"], "for such a time as this",
                "Esther 4:14 asks who knows whether she came to the kingdom for such a time as this.",
                ev("Esther 4:14", "a time as this"), 2,
                "Mordecai asked who knew whether she had come to the kingdom for such a time as this."),
        episode("Esther", 3, "esther-3", "What did the king hold out to Esther when she stood in the court, in Esther 5:2?",
                ["the golden sceptre", "his signet ring", "a cup of wine", "the book of records"], "the golden sceptre",
                "Esther 5:2 says the king held out to Esther the golden sceptre that was in his hand.",
                ev("Esther 5:2", "held out to Esther the golden sceptre"), 1,
                "When the king saw her in the court she found favour, and he held out the golden sceptre."),
        episode("Esther", 4, "esther-4", "What name were the days given in Esther 9:26?",
                ["Purim", "Passover", "Pentecost", "Tabernacles"], "Purim",
                "Esther 9:26 says they called these days Purim after the name of Pur.",
                ev("Esther 9:26", "Purim"), 2,
                "The days of remembrance were called Purim, after the name of Pur."),
        episode("David", 1, "david-1", "What did Samuel take to anoint the one chosen from among his brethren, in 1 Samuel 16:13?",
                ["the horn of oil", "a vial of oil", "a branch of olive", "a cup of wine"], "the horn of oil",
                "1 Samuel 16:13 says Samuel took the horn of oil and anointed him. The vial is from Saul's anointing.",
                ev("1 Samuel 16:13", "the horn of oil"), 1,
                "Samuel took the horn of oil and anointed David among his brethren, and the Spirit of the LORD came upon him."),
        episode("David", 2, "david-2", "Where does 1 Samuel 17:49 say the stone struck the Philistine?",
                ["in his forehead", "in his shoulder", "upon his shield", "in his hand"], "in his forehead",
                "1 Samuel 17:49 says David slang the stone and smote the Philistine in his forehead.",
                ev("1 Samuel 17:49", "smote the Philistine in his forehead"), 2,
                "David took a stone from his bag, slung it, and struck the Philistine in his forehead."),
        episode("David", 3, "david-3", "What did David cut off from Saul without being seen, according to 1 Samuel 24:4?",
                ["the skirt of his robe", "a lock of his hair", "his sword belt", "his royal seal"], "the skirt of his robe",
                "1 Samuel 24:4 says David arose and cut off the skirt of Saul's robe privily.",
                ev("1 Samuel 24:4", "cut off the skirt of Saul’s robe privily"), 2,
                "David cut off the skirt of Saul's robe in secret, though his men urged him to deal with his enemy."),
        episode("David", 4, "david-4", "How long does 2 Samuel 5:5 say David reigned in Hebron over Judah?",
                ["seven years and six months", "thirty and three years", "forty years", "three years and six months"], "seven years and six months",
                "2 Samuel 5:5 says in Hebron he reigned over Judah seven years and six months.",
                ev("2 Samuel 5:5", "seven years and six months"), 3,
                "David reigned in Hebron over Judah seven years and six months, then thirty-three years in Jerusalem over all Israel and Judah."),
        episode("Daniel", 1, "daniel-1", "What did Daniel purpose in his heart not to be defiled with, in Daniel 1:8?",
                ["the portion of the king's meat", "the work of the sabbath", "the idols of the temple", "the water of the river"], "the portion of the king's meat",
                "Daniel 1:8 says he purposed not to defile himself with the portion of the king's meat.",
                ev("Daniel 1:8", "the portion of the king’s meat"), 2,
                "Daniel purposed in his heart not to defile himself with the portion of the king's meat."),
        episode("Daniel", 2, "daniel-2", "In what way was the secret revealed to Daniel in Daniel 2:19?",
                ["in a night vision", "by a letter from the king", "by an angel at the gate", "by the king's own telling"], "in a night vision",
                "Daniel 2:19 says the secret was revealed to Daniel in a night vision.",
                ev("Daniel 2:19", "in a night vision"), 3,
                "The secret was revealed to Daniel in a night vision, and he blessed the God of heaven."),
        episode("Daniel", 3, "daniel-3", "How often each day does Daniel 6:10 say Daniel kneeled upon his knees and prayed?",
                ["three times a day", "once a day", "seven times a day", "twice a day"], "three times a day",
                "Daniel 6:10 says he kneeled upon his knees three times a day, and prayed, and gave thanks before his God.",
                ev("Daniel 6:10", "three times a day"), 1,
                "Daniel went into his house with his windows open toward Jerusalem and kneeled three times a day to pray."),
        episode("Daniel", 4, "daniel-4", "What does Daniel 6:22 say God's angel shut so that Daniel was not hurt?",
                ["the lions' mouths", "the den's door", "the king's gates", "the lions' eyes"], "the lions' mouths",
                "Daniel 6:22 says God sent his angel and shut the lions' mouths.",
                ev("Daniel 6:22", "shut the lions’ mouths"), 2,
                "Daniel said God had sent his angel and shut the lions' mouths, so that he was not hurt."),
        episode("Moses", 1, "moses-1", "What reason does Pharaoh's daughter give for the name Moses in Exodus 2:10?",
                ["Because she drew him out of the water", "Because he was born in Egypt", "Because the LORD named him", "Because he was a shepherd"], "Because she drew him out of the water",
                "Exodus 2:10 says she called his name Moses, because she drew him out of the water.",
                ev("Exodus 2:10", "Because I drew him out of the water"), 2,
                "Pharaoh's daughter named the child Moses, because she drew him out of the water."),
        episode("Moses", 2, "moses-2", "What does Exodus 3:2 say about the bush that burned with fire?",
                ["it was not consumed", "it grew back each morning", "it fell to ash at once", "it burned through the night"], "it was not consumed",
                "Exodus 3:2 says the bush burned with fire and the bush was not consumed.",
                ev("Exodus 3:2", "not consumed"), 1,
                "An angel of the LORD appeared to him in a flame of fire from a bush that burned and was not consumed."),
        episode("Moses", 3, "moses-3", "What does Exodus 14:21 say the LORD used to make the sea go back?",
                ["a strong east wind", "a strong west wind", "a great earthquake", "a sudden frost"], "a strong east wind",
                "Exodus 14:21 says the LORD caused the sea to go back by a strong east wind all that night.",
                ev("Exodus 14:21", "a strong east wind"), 2,
                "Moses stretched out his hand over the sea, and the LORD made the sea go back so that the waters were divided."),
        episode("Moses", 4, "moses-4", "How long does Exodus 34:28 say he stayed with the LORD, without bread or water?",
                ["forty days and forty nights", "seven days", "three days and three nights", "forty years"], "forty days and forty nights",
                "Exodus 34:28 says he was there with the LORD forty days and forty nights and neither ate bread nor drank water.",
                ev("Exodus 34:28", "forty days and forty nights"), 3,
                "He stayed with the LORD forty days and forty nights and wrote the words of the covenant on the tables."),
    ]
    return {"id": "character-quest", "title": "Character Quest", "kind": "choose", "roundSize": 4, "mechanic": "quest", "items": items}


# ---------------------------------------------------------------- G30


OBJECTS = [
    (
        "artifact-sling", "a sling", ("sling",), "1 Samuel 17:40", 1,
        "a sling of two cords joined by a pouch, the kind a shepherd whirls to throw a stone",
        ["1 Samuel 17:4", "1 Samuel 17:38", "1 Samuel 16:23"],
        "1 Samuel 17:40 says his sling was in his hand as he drew near to the Philistine.",
        "The sling was in his hand as he went out; its cords were whirled and a stone was thrown.",
    ),
    (
        "artifact-ark", "an ark of wood", ("ark",), "Exodus 25:10", 2,
        "a wooden chest built to exact measurements, longer than it is wide",
        ["Exodus 25:9", "Exodus 25:23", "Exodus 25:31"],
        "Exodus 25:10 gives the make and measurements of an ark of shittim wood. The table and the candlestick are other furnishings.",
        "The chest was to be made of shittim wood to a set length, breadth and height.",
    ),
    (
        "artifact-rod", "a shepherd's rod", ("rod",), "Exodus 4:2", 1,
        "a plain wooden rod such as a keeper of flocks might hold in his hand",
        ["Exodus 3:1", "Exodus 4:1", "Exodus 4:6"],
        "Exodus 4:2 has the LORD ask what is in his hand, and the answer is a rod.",
        "Asked what was in his hand, he could answer with one word: a rod.",
    ),
    (
        "artifact-coat", "a many-coloured coat", ("coat",), "Genesis 37:3", 1,
        "a long garment sewn from bands of many different colours",
        ["Genesis 37:2", "Genesis 37:5", "Genesis 37:28"],
        "Genesis 37:3 says Israel made Joseph a coat of many colours. Verse 23 repeats it, but verse 3 is where it is made.",
        "A father's gift to the son of his old age was a coat of many colours.",
    ),
    (
        "artifact-horns", "a ram's horn trumpet", ("trumpet", "ram", "rams"), "Joshua 6:4", 2,
        "a curved horn from a ram, hollowed out and blown as a trumpet",
        ["Joshua 6:1", "Joshua 6:2", "Joshua 6:3"],
        "Joshua 6:4 has seven priests bearing seven trumpets of rams' horns before the ark.",
        "Seven priests were to carry seven trumpets of rams' horns and blow them on the seventh day.",
    ),
    (
        "artifact-pitchers", "a pitcher with a lamp inside", ("pitcher", "pitchers", "lamp", "lamps"), "Judges 7:16", 3,
        "a clay pitcher, empty of water, with a small lit lamp hidden inside it",
        ["Judges 7:7", "Judges 7:15", "Judges 7:17"],
        "Judges 7:16 gives every man a trumpet, with empty pitchers and lamps within the pitchers.",
        "Three hundred men each carried a trumpet and an empty pitcher with a lamp inside.",
    ),
    (
        "artifact-net", "a fishing net", ("net",), "John 21:6", 2,
        "a mesh of knotted cords, weighted at the edges, for hauling in fish",
        ["John 21:3", "John 21:4", "John 21:5"],
        "John 21:6 says to cast the net on the right side of the ship.",
        "A net cast on the right side of the boat filled with more fish than could be drawn in.",
    ),
    (
        "artifact-lamp", "a clay oil lamp", ("lamp", "lamps"), "Matthew 25:1", 2,
        "a small clay oil lamp with a pinched spout for the wick, of a kind carried by a guest waiting through the night",
        ["Matthew 24:42", "Matthew 25:14", "Matthew 25:31"],
        "Matthew 25:1 has ten virgins taking their lamps to meet the bridegroom.",
        "Ten waiting guests took their lamps and went out to meet the bridegroom.",
    ),
    (
        "artifact-flask", "an alabaster flask", ("alabaster", "box"), "Matthew 26:7", 3,
        "a small stone flask with a narrow neck, made to hold costly perfumed oil",
        ["Matthew 26:14", "Matthew 26:17", "Matthew 26:20"],
        "Matthew 26:7 has a woman bringing an alabaster box of very precious ointment.",
        "A woman brought an alabaster box of very precious ointment and poured it on his head.",
    ),
    (
        "artifact-scroll", "a scroll", ("book", "roll"), "Luke 4:17", 2,
        "a long roll of writing wound on rods, unrolled to find a place to read",
        ["Luke 4:1", "Luke 4:2", "Luke 4:14"],
        "Luke 4:17 says the book of the prophet Esaias was delivered to him and he opened it.",
        "The book of the prophet was handed to him, and he opened it and found the place.",
    ),
    (
        "artifact-tables", "two stone tables", ("tables", "stone"), "Exodus 31:18", 1,
        "two flat slabs of stone with writing cut into them",
        ["Exodus 31:16", "Exodus 31:17", "Exodus 32:1"],
        "Exodus 31:18 says he gave Moses two tables of testimony, tables of stone, written with the finger of God.",
        "At the end of the speaking on the mountain, two tables of stone were given.",
    ),
    (
        "artifact-pot", "a jar of manna", ("manna", "pot"), "Exodus 16:33", 3,
        "a pot holding a measured amount of a wilderness food, kept for later generations",
        ["Exodus 16:1", "Exodus 15:27", "Exodus 17:1"],
        "Exodus 16:33 has Moses tell Aaron to take a pot and put an omer full of manna in it, to be kept for generations.",
        "A pot held an omer of manna, laid up to be kept for the generations to come.",
    ),
]


def artifacts(verses: dict) -> dict:
    def s(*args, **kwargs):
        return spot(verses, *args, **kwargs)

    items = []
    for item_id, name, words, reference, difficulty, description, near, note, journal in OBJECTS:
        for ref in [reference, *near]:
            if not ref_exists(verses, ref):
                raise SystemExit(f"{item_id}: {ref} is not in the KJV source")
        evidence = cite_ref(verses, reference)
        for ref in near:
            if any(has_word(verses[_split(ref)], word) for word in words):
                raise SystemExit(f"{item_id}: distractor {ref} names the object")
        extra = {"object": name, "journal": journal, "caveat": CAVEAT, "caption": ""}
        if item_id == "artifact-sling":
            extra["image"] = SLING
            extra["caption"] = CAP_SLING
            extra["scene"] = scene(
                [
                    s("h1", "the leather pouch", 0.39, 0.75,
                      "The pouch holds the stone. The verse names the sling and a shepherd's bag for the stones, not this pouch."),
                    s("h2", "the left-hand cord", 0.19, 0.25,
                      "The cord is held in the hand. 1 Samuel 17:40 says his sling was in his hand.",
                      ref="1 Samuel 17:40", span="his sling"),
                    s("h3", "the right-hand cord", 0.93, 0.35,
                      "The loose cord is whirled to throw. 1 Samuel 17:49 says he took a stone from his bag and slang it.",
                      ref="1 Samuel 17:49", span="slang"),
                    s("h4", "the knot at the top left", 0.36, 0.17,
                      "A knot ends the cord. It is scenery only."),
                    s("h5", "the stitched edge of the pouch", 0.49, 0.85,
                      "A line of stitches runs along the pouch. It is scenery only."),
                    s("h6", "the knot at the lower left", 0.16, 0.63,
                      "A knot joins the cord to the pouch. It is scenery only."),
                ],
                ["h2", "h3"],
            )
        items.append(
            choose_item(
                item_id,
                f"Inspect this object: {description}. Which passage connects it to its story?",
                [reference, *near],
                reference,
                note,
                [evidence],
                difficulty,
                **extra,
            )
        )
    return {"id": "artifact-adventure", "title": "Artifact Adventure", "kind": "choose", "roundSize": 5, "mechanic": "artifact", "items": items}


def _split(reference: str) -> tuple[str, int, int]:
    book, rest = reference.rsplit(" ", 1)
    chapter, verse = rest.split(":")
    return book, int(chapter), int(verse)


# ---------------------------------------------------------------- build


def games(verses: dict) -> list[dict]:
    built = [detective(verses), escape(verses), journey(verses), quest(verses), artifacts(verses)]
    minimums = {"bible-detective": 5, "escape-the-bible-room": 5, "journey-through-the-bible": 5, "character-quest": 6, "artifact-adventure": 6}
    for game in built:
        no_duplicates(game["id"], game["items"])
        require_spread(game["id"], game["items"], minimum_books=minimums[game["id"]])
    return built


def main() -> None:
    from pack_items import load_verses

    built = games(load_verses())
    errors = validate_games(built)
    for game in built:
        print(f"{game['id']}: {len(game['items'])} items")
    print(f"{len(errors)} errors")
    for line in errors:
        print(line)


if __name__ == "__main__":
    main()
