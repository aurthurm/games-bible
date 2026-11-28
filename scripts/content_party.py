"""Party and duel pack content: Bible Taboo, Charades, Draw and Guess, Team Relay, Adaptive Duel.

Every quotation and every evidence text comes from the supplied KJV source through `verses`.
The prompts, clues and notes are written in plain words and are not scripture.
"""

from __future__ import annotations

import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

from pack_items import (  # noqa: E402
    act_item,
    choose_item,
    cite,
    cite_ref,
    forbid,
    no_duplicates,
    ref_exists,
    require_spread,
    span_text,
)

TABOO_NOTE = "A person in the room judges the forbidden words. The app does not listen. {ref} is the passage."
CHARADE_NOTE = "Pass the phone to the actor. No camera. The others guess; the passage is {ref}."
DRAW_NOTE = "Draw on the phone with a finger or on paper. The others guess. Drawings are not saved. The passage is {ref}."

STOP = {"a", "an", "the", "of", "in", "and", "at", "on", "to", "with", "up", "my", "his", "her"}

# (slug, term, forbidden words, category, evidence [(reference, span)], difficulty)
TABOO = [
    ("noah", "Noah", ["ark", "flood", "boat", "animals"], "person", [("Hebrews 11:7", "Noah")], 1),
    ("david", "David", ["Goliath", "giant", "sling", "king"], "person", [("1 Samuel 16:13", "David")], 1),
    ("moses", "Moses", ["Egypt", "Pharaoh", "commandments", "staff"], "person", [("Exodus 2:10", "Moses")], 1),
    ("jonah", "Jonah", ["fish", "whale", "Nineveh", "swallowed"], "person", [("Jonah 1:17", "swallow up Jonah")], 1),
    ("esther", "Esther", ["queen", "Persia", "Mordecai", "Haman"], "person", [("Esther 2:17", "Esther")], 2),
    ("daniel", "Daniel", ["lions", "den", "Babylon", "king"], "person", [("Daniel 6:16", "brought Daniel")], 1),
    ("ruth", "Ruth", ["Naomi", "Boaz", "Moab", "gleaning"], "person", [("Ruth 1:16", "Ruth")], 2),
    ("zacchaeus", "Zacchaeus", ["tree", "tax", "climbed", "short"], "person", [("Luke 19:2", "Zacchaeus")], 2),
    ("joseph", "Joseph", ["coat", "dreams", "Egypt", "brothers"], "person", [("Genesis 37:28", "sold Joseph")], 2),
    ("red-sea-crossing", "the Red Sea crossing", ["Moses", "Egypt", "water", "Pharaoh"], "event",
     [("Exodus 14:22", "went into the midst of the sea")], 2),
    ("walls-of-jericho", "the walls of Jericho", ["Joshua", "trumpets", "march", "fell"], "event",
     [("Hebrews 11:30", "walls of Jericho")], 2),
    ("five-thousand", "the feeding of the five thousand", ["bread", "fish", "hungry", "baskets"], "event",
     [("Matthew 14:21", "about five thousand men")], 2),
    ("pentecost", "Pentecost", ["Spirit", "fire", "tongues", "Peter"], "event", [("Acts 2:1", "Pentecost")], 3),
    ("cana", "the wedding at Cana", ["wine", "water", "marriage", "jars"], "event",
     [("John 2:1", "Cana of Galilee")], 3),
    ("burning-bush", "the burning bush", ["Moses", "fire", "flames", "sandals"], "object",
     [("Exodus 3:2", "the bush burned with fire")], 1),
    ("ark-of-the-covenant", "the ark of the covenant", ["gold", "chest", "tablets", "priests"], "object",
     [("Joshua 3:6", "Take up the ark of the covenant")], 3),
    ("tower-of-babel", "the tower of Babel", ["languages", "tall", "bricks", "scattered"], "object",
     [("Genesis 11:4", "a city and a tower"), ("Genesis 11:9", "Babel")], 2),
    ("manger", "the manger", ["baby", "Jesus", "hay", "Bethlehem"], "object", [("Luke 2:7", "laid him in a manger")], 1),
    ("garden-of-eden", "the Garden of Eden", ["Adam", "Eve", "serpent", "fruit"], "object",
     [("Genesis 2:8", "a garden eastward in Eden")], 1),
    ("coat-of-many-colours", "the coat of many colours", ["Joseph", "Jacob", "dreamer", "robe"], "object",
     [("Genesis 37:3", "a coat of [many] colours")], 2),
]

# (slug, action, answer, words the action must not say, category, (reference, span), difficulty)
CHARADES = [
    ("noah", "Hammering and sawing planks to build a huge boat, then herding pairs of animals aboard",
     "Noah", ["Noah", "ark"], "person", ("Hebrews 11:7", "prepared an ark"), 1),
    ("david", "Choosing smooth stones from a stream, then swinging a leather strap round your head",
     "David", ["David"], "person", ("1 Samuel 17:40", "his sling [was] in his hand"), 1),
    ("jonah", "Being swallowed by a huge fish, sitting in the dark, then landing on dry ground",
     "Jonah", ["Jonah"], "person", ("Jonah 1:17", "a great fish to swallow up Jonah"), 1),
    ("sower", "Walking along scattering handfuls of seed from a bag",
     "the sower", ["sower", "sow"], "person", ("Matthew 13:3", "a sower went forth to sow"), 1),
    ("zacchaeus", "Climbing a tree to see over a crowd, then waving at someone below",
     "Zacchaeus", ["Zacchaeus"], "person", ("Luke 19:4", "climbed up into a sycomore tree"), 2),
    ("red-sea", "Holding your arms out wide as walls of water pile up on both sides while people walk through",
     "the Red Sea crossing", ["Red Sea", "Moses"], "event", ("Exodus 14:22", "the waters [were] a wall unto them"), 2),
    ("jericho", "Marching around in a circle, blowing a trumpet, then shouting as a wall falls down",
     "the fall of Jericho", ["Jericho"], "event", ("Joshua 6:20", "the wall fell down flat"), 2),
    ("daniel", "Kneeling to pray calmly while growling big cats prowl around you",
     "Daniel", ["Daniel"], "person", ("Daniel 6:22", "hath shut the lions’ mouths"), 2),
    ("lost-sheep", "Lifting a lost lamb onto your shoulders with a big smile",
     "the lost sheep", ["sheep"], "event", ("Luke 15:5", "he layeth [it] on his shoulders"), 2),
    ("walking-on-water", "Carefully stepping across a rough lake as if the surface were solid ground",
     "Jesus walking on the sea", ["Jesus", "sea"], "event", ("Matthew 14:25", "walking on the sea"), 2),
    ("good-samaritan", "Bandaging an injured traveller and lifting him onto a donkey",
     "the Good Samaritan", ["Samaritan"], "person", ("Luke 10:34", "bound up his wounds"), 2),
    ("prodigal-son", "Running down a road to throw your arms around someone coming home",
     "the Prodigal Son", ["prodigal"], "event", ("Luke 15:20", "ran, and fell on his neck, and kissed him"), 2),
    ("esther", "Stepping slowly toward a king and touching the tip of his golden staff",
     "Esther", ["Esther"], "person", ("Esther 5:2", "Esther drew near, and touched the top of the sceptre"), 2),
    ("five-thousand", "Sharing a small packed lunch of bread and fish with a huge crowd",
     "the feeding of the five thousand", ["thousand"], "event",
     ("John 6:9", "five barley loaves, and two small fishes"), 2),
    ("elijah", "Sitting beside a stream while big black birds bring you food",
     "Elijah", ["Elijah"], "person", ("1 Kings 17:6", "the ravens brought him bread and flesh"), 3),
    ("nehemiah", "Stacking stones into a long wall while holding a tool",
     "Nehemiah", ["Nehemiah"], "person", ("Nehemiah 4:6", "So built we the wall"), 3),
    ("ruth", "Bending down in a field to pick up leftover grain behind the harvesters",
     "Ruth", ["Ruth"], "person", ("Ruth 2:3", "gleaned in the field after the reapers"), 3),
]

# (slug, drawable, answer, guesses, (reference, span), difficulty)
DRAW = [
    ("great-fish", "a great fish", "Jonah", ["jonah", "whale", "nineveh"], ("Jonah 1:17", "a great fish"), 1),
    ("ark", "an ark", "Noah's ark", ["noah", "flood", "boat"], ("Genesis 6:14", "an ark of gopher wood"), 1),
    ("lions", "a den of lions", "Daniel", ["daniel", "prayer", "king"], ("Daniel 6:16", "den of lions"), 1),
    ("burning-bush", "a burning bush", "Moses at the burning bush", ["moses", "flames", "sandals", "horeb"],
     ("Exodus 3:2", "the bush burned with fire"), 1),
    ("sling", "a sling and a stone", "David and Goliath", ["david", "goliath", "giant", "shepherd"],
     ("1 Samuel 17:40", "his sling [was] in his hand"), 1),
    ("coat", "a coat of many colours", "Joseph", ["joseph", "dreamer", "jacob"],
     ("Genesis 37:3", "a coat of [many] colours"), 1),
    ("manger", "a manger", "the birth of Jesus", ["jesus", "baby", "nativity", "bethlehem"],
     ("Luke 2:7", "laid him in a manger"), 1),
    ("ladder", "a ladder reaching up", "Jacob's ladder", ["jacob", "dream", "angels"],
     ("Genesis 28:12", "a ladder set up on the earth"), 2),
    ("lamp", "a lamp", "God's word is a lamp", ["bible", "light", "path"],
     ("Psalm 119:105", "a lamp unto my feet"), 2),
    ("bow", "a bow in the cloud", "the rainbow", ["rainbow", "noah", "covenant"],
     ("Genesis 9:13", "I do set my bow in the cloud"), 2),
    ("star", "a bright star", "the wise men", ["wise", "magi", "bethlehem"],
     ("Matthew 2:2", "his star in the east"), 2),
    ("seed", "a tiny seed", "faith like a mustard seed", ["mustard", "faith", "parable"],
     ("Matthew 17:20", "a grain of mustard seed"), 2),
    ("storm", "a ship in a storm", "Jesus calming the storm", ["jesus", "calm", "waves", "disciples"],
     ("Mark 4:37", "a great storm of wind"), 2),
    ("tablets", "two stone tablets", "the Ten Commandments", ["commandments", "moses", "sinai", "law"],
     ("Exodus 31:18", "tables of stone"), 2),
    ("wall", "a wall falling down", "the fall of Jericho", ["jericho", "joshua", "trumpets"],
     ("Joshua 6:20", "the wall fell down flat"), 2),
    ("loaves", "five loaves and two fishes", "the feeding of the five thousand", ["lunch", "crowd", "jesus", "miracle"],
     ("John 6:9", "five barley loaves, and two small fishes"), 2),
    ("tower", "a very tall tower", "the Tower of Babel", ["babel", "bricks", "languages"],
     ("Genesis 11:4", "a city and a tower"), 2),
    ("net", "a net full of fish", "Peter's big catch", ["peter", "fishermen", "catch"],
     ("Luke 5:6", "their net brake"), 3),
    ("pasture", "green pastures", "the shepherd psalm", ["shepherd", "psalm", "sheep"],
     ("Psalm 23:2", "green pastures"), 3),
]


def _words(text: str) -> list[str]:
    return re.findall(r"[a-z']+", text.lower())


def _taboo(verses: dict) -> dict:
    items = []
    for slug, term, taboo, category, evidence, difficulty in TABOO:
        item_id = f"taboo-{slug}"
        term_words = [word for word in _words(term) if word not in STOP]
        for word in taboo:
            if any(part in word.lower() for part in term_words) or word.lower() in term.lower():
                raise SystemExit(f"{item_id}: forbidden word {word!r} is part of the term")
        nodes = [cite_ref(verses, reference, span) for reference, span in evidence]
        items.append(act_item(
            item_id,
            f"Term: {term}. Do not say: {', '.join(taboo)}.",
            TABOO_NOTE.format(ref=" and ".join(reference for reference, _ in evidence)),
            nodes,
            difficulty,
            term=term,
            taboo=list(taboo),
            category=category,
        ))
    no_duplicates("bible-taboo", items)
    if len({entry["term"] for entry in items}) != len(items):
        raise SystemExit("bible-taboo: repeated term")
    require_spread("bible-taboo", items, minimum_books=7, minimum_items=12)
    return {"id": "bible-taboo", "title": "Bible Taboo", "kind": "act", "roundSize": 6,
            "mechanic": "taboo", "items": items}


def _charades(verses: dict) -> dict:
    items = []
    for slug, action, answer, avoid, category, (reference, span), difficulty in CHARADES:
        item_id = f"charade-{slug}"
        prompt = f"Act out: {action}"
        forbid(item_id, "prompt", prompt, [answer, *avoid])
        items.append(act_item(
            item_id,
            prompt,
            CHARADE_NOTE.format(ref=reference),
            [cite_ref(verses, reference, span)],
            difficulty,
            action=action,
            category=category,
            answer=answer,
        ))
    no_duplicates("charades", items)
    require_spread("charades", items, minimum_books=7, minimum_items=12)
    return {"id": "charades", "title": "Bible Charades", "kind": "act", "roundSize": 6,
            "mechanic": "charades", "items": items}


def _draw(verses: dict) -> dict:
    items = []
    for slug, drawable, answer, guesses, (reference, span), difficulty in DRAW:
        item_id = f"draw-{slug}"
        node = cite_ref(verses, reference, span)
        content = [word for word in _words(drawable) if word not in STOP]
        if not any(word in _words(node["text"]) for word in content):
            raise SystemExit(f"{item_id}: nothing in {drawable!r} appears in {reference}")
        if not 3 <= len(guesses) <= 4 or any(guess != guess.lower() for guess in guesses):
            raise SystemExit(f"{item_id}: guesses must be 3 or 4 lowercase words")
        if any(guess in content or guess == drawable.lower() for guess in guesses):
            raise SystemExit(f"{item_id}: a guess repeats the drawing instruction")
        items.append(act_item(
            item_id,
            f"Draw: {drawable}",
            DRAW_NOTE.format(ref=reference),
            [node],
            difficulty,
            drawable=drawable,
            answer=answer,
            guesses=list(guesses),
        ))
    no_duplicates("draw-and-guess", items)
    require_spread("draw-and-guess", items, minimum_books=7, minimum_items=12)
    return {"id": "draw-and-guess", "title": "Draw and Guess", "kind": "act", "roundSize": 6,
            "mechanic": "draw", "items": items}


STAGE_LABELS = {
    1: "Stage 1: Name the person",
    2: "Stage 2: Finish the verse order",
    3: "Stage 3: Find the evidence",
}


def _relay(verses: dict) -> dict:
    items: list[dict] = []

    def stage(chain: str, number: int, prompt: str, options: list[str], answer: str, note: str,
              evidence: list[dict], difficulty: int) -> None:
        items.append(choose_item(
            f"relay-{chain.lower()}-{number}", prompt, options, answer, note, evidence, difficulty,
            chain=chain, stage=number, stageLabel=STAGE_LABELS[number],
        ))

    def next_verse(chain: str, previous: str, following: str, wrong: list[str], note: str, difficulty: int) -> None:
        settle = cite_ref(verses, following)
        options = [span_text(settle), *(span_text(cite_ref(verses, ref)) for ref in wrong)]
        stage(chain, 2, f"Which of these verses comes right after {previous}?", options, span_text(settle),
              note, [settle, cite_ref(verses, previous)], difficulty)

    def belongs_in(chain: str, reference: str, span: str, wrong: list[tuple[str, str]], note: str,
                   difficulty: int) -> None:
        settle = cite_ref(verses, reference, span)
        if any(phrase in settle["text"] for _, phrase in wrong):
            raise SystemExit(f"relay-{chain}: a wrong span is also in {reference}")
        options = [span, *(span_text(cite_ref(verses, ref, phrase)) for ref, phrase in wrong)]
        stage(chain, 2, f"Which of these words belong in {reference}?", options, span, note, [settle], difficulty)

    def find(chain: str, claim: str, reference: str, span: str, wrong: list[str], note: str, difficulty: int) -> None:
        options = [reference, *wrong]
        for option in options:
            if not ref_exists(verses, option):
                raise SystemExit(f"relay-{chain}: {option} is not in the supplied Bible")
        stage(chain, 3, f"Which reference says {claim}?", options, reference, note,
              [cite_ref(verses, reference, span)], difficulty)

    stage("Joseph", 1,
          "Which son of Jacob did his father love more than all his children, making him a coat of many colours?",
          ["Joseph", "Benjamin", "Reuben", "Judah"], "Joseph",
          "Genesis 37:3 says Israel loved Joseph more than all his children and made him a coat of many colours.",
          [cite(verses, "Genesis", 37, 3, "Israel loved Joseph")], 1)
    next_verse("Joseph", "Genesis 37:3", "Genesis 37:4", ["Genesis 37:8", "Genesis 37:23", "Genesis 37:27"],
               "Genesis 37:4 follows: his brethren saw that their father loved him more, and they hated him.", 1)
    find("Joseph", "that Pharaoh said, I have set thee over all the land of Egypt", "Genesis 41:41",
         "I have set thee over all the land of Egypt", ["Genesis 41:14", "Genesis 39:20", "Genesis 50:26"],
         "Genesis 41:41 has Pharaoh setting Joseph over all the land of Egypt. The others tell of the dungeon, the prison and his death.",
         2)

    stage("Ruth", 1,
          "Which woman from Moab told her mother-in-law that her people would be her people and her God her God?",
          ["Ruth", "Orpah", "Esther", "Naomi"], "Ruth",
          "Ruth 1:16 has Ruth telling Naomi: thy people shall be my people, and thy God my God.",
          [cite(verses, "Ruth", 1, 16, "Ruth")], 1)
    belongs_in("Ruth", "Ruth 1:16", "Intreat me not to leave thee",
               [("Ruth 2:12", "under whose wings thou art come to trust"),
                ("Ruth 2:8", "Go not to glean in another field"),
                ("Ruth 4:13", "the LORD gave her conception")],
               "Ruth 1:16 begins Intreat me not to leave thee. The other words are from chapters 2 and 4.", 2)
    find("Ruth", "that Booz begat Obed of Ruth", "Matthew 1:5", "Booz begat Obed of Ruth",
         ["Ruth 4:17", "Ruth 2:8", "Luke 3:32"],
         "Matthew 1:5 is the only verse that says Booz begat Obed of Ruth. Ruth 4:17 names Obed but not that line, and Luke 3:32 does not name Ruth.",
         3)

    stage("David", 1,
          "Which youngest son of Jesse kept the sheep and was brought in so that Samuel could anoint him?",
          ["David", "Eliab", "Jonathan", "Saul"], "David",
          "1 Samuel 16:11 says the youngest keepeth the sheep, and 16:13 says Samuel anointed him and the Spirit came upon David.",
          [cite(verses, "1 Samuel", 16, 11, "the youngest"), cite(verses, "1 Samuel", 16, 13, "David")], 1)
    belongs_in("David", "1 Samuel 17:40", "chose him five smooth stones out of the brook",
               [("1 Samuel 16:11", "There remaineth yet the youngest"),
                ("1 Samuel 16:23", "David took an harp, and played with his hand"),
                ("1 Samuel 3:10", "Speak; for thy servant heareth")],
               "1 Samuel 17:40 says he chose five smooth stones out of the brook. The other words come from earlier chapters.", 2)
    find("David", "that David took an harp and played with his hand, so that Saul was refreshed", "1 Samuel 16:23",
         "David took an harp, and played with his hand", ["1 Samuel 16:11", "1 Samuel 16:13", "1 Samuel 17:40"],
         "1 Samuel 16:23 has David playing the harp for Saul. The others are the anointing and the five smooth stones.", 2)

    stage("Jonah", 1,
          "Which prophet rose up to flee to Tarshish and found a ship going there?",
          ["Jonah", "Amos", "Micah", "Hosea"], "Jonah",
          "Jonah 1:3 says Jonah rose up to flee unto Tarshish and found a ship going to Tarshish.",
          [cite(verses, "Jonah", 1, 3, "Jonah rose up to flee unto Tarshish")], 1)
    next_verse("Jonah", "Jonah 1:17", "Jonah 2:1", ["Jonah 1:15", "Jonah 1:16", "Jonah 3:1"],
               "Jonah 2:1 follows: Jonah prayed unto the LORD his God out of the fish's belly.", 2)
    find("Jonah", "that the people of Nineveh believed God", "Jonah 3:5", "the people of Nineveh believed God",
         ["Jonah 3:3", "Jonah 3:4", "Jonah 3:10"],
         "Jonah 3:5 says the people of Nineveh believed God. Verse 3 is Jonah going, verse 4 is his cry, and verse 10 is God seeing their works.",
         3)

    if [(entry["chain"], entry["stage"]) for entry in items] != [
        (chain, number) for chain in ("Joseph", "Ruth", "David", "Jonah") for number in (1, 2, 3)
    ]:
        raise SystemExit("team-relay: chains out of order")
    no_duplicates("team-relay", items)
    require_spread("team-relay", items, minimum_books=4, minimum_items=12)
    return {"id": "team-relay", "title": "Team Bible Relay", "kind": "choose", "roundSize": 6,
            "mechanic": "relay", "items": items}


def _duel(verses: dict) -> dict:
    items: list[dict] = []

    def q(slug: str, prompt: str, options: list[str], answer: str, note: str, reference: str, span: str,
          difficulty: int, extra: list[dict] | None = None) -> None:
        items.append(choose_item(f"duel-{slug}", prompt, options, answer, note,
                                 [cite_ref(verses, reference, span), *(extra or [])], difficulty))

    q("ark-builder", "Which man, warned by God of things not yet seen, prepared an ark to save his household?",
      ["Noah", "Abraham", "Enoch", "Moses"], "Noah",
      "Hebrews 11:7 says Noah prepared an ark to the saving of his house.", "Hebrews 11:7", "Noah", 1)
    q("born-where", "In which town was Jesus born, according to Matthew 2:1?",
      ["Bethlehem", "Nazareth", "Capernaum", "Jericho"], "Bethlehem",
      "Matthew 2:1 says Jesus was born in Bethlehem of Judaea.", "Matthew 2:1", "Bethlehem", 1)
    q("harp-player", "Which shepherd played the harp so that King Saul was refreshed?",
      ["David", "Jonathan", "Samuel", "Eliab"], "David",
      "1 Samuel 16:23 says David took an harp and played, and Saul was refreshed.",
      "1 Samuel 16:23", "David took an harp", 1)
    q("swallowed", "According to Jonah 1:17, what did the LORD prepare to swallow up Jonah?",
      ["A great fish", "A great wave", "A great beast", "A great serpent"], "A great fish",
      "Jonah 1:17 says the LORD prepared a great fish to swallow up Jonah.", "Jonah 1:17", "a great fish", 1)
    q("so-loved", "In John 3:16, what did God so love that he gave his only begotten Son?",
      ["The world", "The church", "Israel", "His prophets"], "The world",
      "John 3:16 says God so loved the world.", "John 3:16", "God so loved the world", 1)

    q("words-to-sea", "In Mark 4:39, what words did Jesus say to the sea after he rebuked the wind?",
      ["Peace, be still", "Fear not", "Follow me", "Let there be light"], "Peace, be still",
      "Mark 4:39 says he said unto the sea, Peace, be still.", "Mark 4:39", "Peace, be still", 2)
    q("joseph-sold", "To whom was Joseph sold for twenty pieces of silver in Genesis 37:28?",
      ["The Ishmeelites", "The Philistines", "The Amorites", "The Hittites"], "The Ishmeelites",
      "Genesis 37:28 says Joseph was sold to the Ishmeelites for twenty pieces of silver.",
      "Genesis 37:28", "sold Joseph to the Ishmeelites for twenty [pieces] of silver", 2)
    q("daniel-three-times", "What does Daniel 6:10 say Daniel did three times a day?",
      ["He kneeled upon his knees and prayed", "He read the law aloud", "He fasted and wept",
       "He sang in the temple"], "He kneeled upon his knees and prayed",
      "Daniel 6:10 says he kneeled upon his knees three times a day, and prayed, and gave thanks before his God.",
      "Daniel 6:10", "he kneeled upon his knees three times a day, and prayed", 2)
    q("ruth-god", "In Ruth 1:16, Ruth says thy people shall be my people. What does she say next?",
      ["And thy God my God", "And thy land my land", "And thy home my home", "And thy ways my ways"],
      "And thy God my God",
      "Ruth 1:16 ends thy people shall be my people, and thy God my God.",
      "Ruth 1:16", "thy God my God", 2)
    q("solomon-asks", "In 1 Kings 3:9, what did Solomon ask God to give his servant to judge the people?",
      ["An understanding heart", "Long life", "Great riches", "Victory over his enemies"], "An understanding heart",
      "1 Kings 3:9 asks for an understanding heart. Verse 11 says he did not ask for long life, riches or the life of his enemies.",
      "1 Kings 3:9", "an understanding heart to judge thy people", 2)

    q("barley-loaves", "How many barley loaves did the lad have in John 6:9?",
      ["Five", "Three", "Seven", "Twelve"], "Five",
      "John 6:9 says the lad had five barley loaves and two small fishes.", "John 6:9", "five barley loaves", 3)
    q("goliath-height", "How tall was the champion of Gath, according to 1 Samuel 17:4?",
      ["Six cubits and a span", "Four cubits and a span", "Nine cubits and a span", "Six cubits and a hand"],
      "Six cubits and a span",
      "1 Samuel 17:4 gives his height as six cubits and a span.", "1 Samuel 17:4", "six cubits and a span", 3)
    q("rachel-years", "How many years did Jacob first serve for Rachel, according to Genesis 29:20?",
      ["Seven years", "Three years", "Twelve years", "Forty years"], "Seven years",
      "Genesis 29:20 says Jacob served seven years for Rachel.", "Genesis 29:20", "served seven years for Rachel", 3)
    q("twelfth-apostle", "Who was numbered with the eleven apostles after the lot fell upon him?",
      ["Matthias", "Barnabas", "Silas", "Timothy"], "Matthias",
      "Acts 1:26 says the lot fell upon Matthias and he was numbered with the eleven apostles.",
      "Acts 1:26", "the lot fell upon Matthias", 3)
    q("great-lights-day", "On which day of creation did God make the two great lights, the greater to rule the day and the lesser to rule the night?",
      ["The fourth day", "The first day", "The third day", "The sixth day"], "The fourth day",
      "Genesis 1:16 tells of the two great lights, and Genesis 1:19 says the evening and the morning were the fourth day.",
      "Genesis 1:16", "two great lights", 3, [cite(verses, "Genesis", 1, 19, "the fourth day")])

    no_duplicates("adaptive-duel", items)
    require_spread("adaptive-duel", items, minimum_books=8, minimum_items=15)
    return {"id": "adaptive-duel", "title": "Adaptive Bible Duel", "kind": "choose", "roundSize": 5,
            "mechanic": "duel", "items": items}


def games(verses: dict) -> list[dict]:
    return [_taboo(verses), _charades(verses), _draw(verses), _relay(verses), _duel(verses)]
