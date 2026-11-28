"""Conversation pack content: Ask Twenty Questions, Witness Interview, Bible Riddles.

Every quotation and every evidence text comes from the supplied KJV source through `verses`.
Questions, replies, hints, riddles and notes are written in plain words and are not scripture.
Witness Interview replies are the one exception: each is a verbatim span of a cited KJV verse.
"""

from __future__ import annotations

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

from pack_items import (  # noqa: E402
    choose_item,
    cite_ref,
    forbid,
    no_duplicates,
    require_spread,
    span_text,
)

UNKNOWN_REPLY = "Unknown. The verses cited do not say."

MIN_QUESTIONS = 12
MAX_QUESTIONS = 14


def Y(text: str, reply: str, refs: list[str], rules: list[str]) -> tuple:
    return (text, "yes", reply, refs, rules)


def N(text: str, reply: str, refs: list[str], rules: list[str]) -> tuple:
    return (text, "no", reply, refs, rules)


def U(text: str) -> tuple:
    return (text, "unknown", UNKNOWN_REPLY, [], [])


# Ask Twenty Questions. (slug, answer, aliases, prompt, candidates, difficulty, note,
# evidence references, questions). Each question is Y/N/U: text, reply, references, rulesOut.
ASK = [
    (
        "joseph", "Joseph", ["Joseph"],
        "I am a man in the Bible. You may ask 6 questions. Then say who I am.",
        ["Joseph", "Benjamin", "Reuben", "Judah", "Esau"], 2,
        "Genesis 37:3, 41:41 and 45:4 describe Joseph, the son of Jacob who was sold into Egypt and later ruled there.",
        ["Genesis 37:3", "Genesis 41:41", "Genesis 45:4"],
        [
            Y("Was I sold into Egypt?", "Yes. Traders took me there.",
              ["Genesis 37:28", "Genesis 45:4"], ["Benjamin", "Reuben", "Judah", "Esau"]),
            N("Was I my father's firstborn son?", "No. Another of my father's sons came first.",
              ["Genesis 35:23", "Genesis 35:24"], ["Reuben", "Esau"]),
            U("Was I taller than my brothers?"),
            Y("Did my father make me a coat of many colours?", "Yes. My father made it for me.",
              ["Genesis 37:3"], ["Reuben", "Judah", "Esau"]),
            N("Was my mother Leah?", "No. My mother was Rachel.",
              ["Genesis 30:24", "Genesis 35:24"], ["Reuben", "Judah"]),
            Y("Did I rule over the land of Egypt under Pharaoh?", "Yes. Pharaoh set me over the whole land.",
              ["Genesis 41:41"], ["Benjamin", "Reuben", "Judah", "Esau"]),
            U("Was I left-handed?"),
            N("Was I the youngest of my father's twelve sons?", "No. A brother of mine was the youngest.",
              ["Genesis 42:13"], ["Benjamin"]),
            Y("Was I put into a prison in Egypt?", "Yes. My master put me there.",
              ["Genesis 39:20"], ["Benjamin", "Reuben", "Judah", "Esau"]),
            N("Did I die in the land of Canaan?", "No. I died in Egypt.",
              ["Genesis 50:26"], []),
            Y("Did I explain Pharaoh's dream to him?", "Yes. I told him what God had shown him.",
              ["Genesis 41:25"], ["Benjamin", "Reuben", "Judah", "Esau"]),
            U("Was I born at night?"),
        ],
    ),
    (
        "david", "David", ["David"],
        "I am a man in the Bible. You may ask 6 questions. Then name me.",
        ["David", "Saul", "Solomon", "Jonathan", "Samuel"], 1,
        "1 Samuel 16:23, 17:4 and 2 Samuel 5:5 describe David, the shepherd who played the harp, defeated the Philistine champion and reigned in Jerusalem.",
        ["1 Samuel 16:23", "1 Samuel 17:50", "2 Samuel 5:5"],
        [
            Y("Did I defeat a Philistine champion who stood over six cubits tall?", "Yes. He fell to me.",
              ["1 Samuel 17:4", "1 Samuel 17:50"], ["Saul", "Solomon", "Jonathan", "Samuel"]),
            N("Was I the first king over Israel?", "No. Another man was made king before me.",
              ["1 Samuel 11:15"], ["Saul"]),
            Y("Did I play a harp to calm an unhappy king?", "Yes. It brought him relief.",
              ["1 Samuel 16:23"], ["Saul", "Jonathan", "Samuel"]),
            U("Was I left-handed?"),
            N("Was my father a king?", "No. My father was a man of Bethlehem.",
              ["1 Samuel 17:12"], ["Solomon", "Jonathan"]),
            Y("Did I reign thirty-three years in Jerusalem?", "Yes. That is how long my reign there lasted.",
              ["2 Samuel 5:5"], ["Saul", "Solomon", "Jonathan", "Samuel"]),
            U("Was my mother born in Bethlehem?"),
            Y("Was I the youngest son in my family?", "Yes. My brothers were older.",
              ["1 Samuel 17:14"], []),
            N("Was my father named Kish?", "No. My father had another name.",
              ["1 Samuel 17:12", "1 Samuel 9:2"], ["Saul"]),
            Y("Did I keep sheep for my father?", "Yes. I guarded his flock.",
              ["1 Samuel 17:34"], []),
            N("Did I build the house of the LORD in Jerusalem?", "No. That work was left to my son.",
              ["1 Chronicles 28:3", "1 Kings 6:1"], ["Solomon"]),
            U("Did I give a name to any of my sheep?"),
        ],
    ),
    (
        "esther", "Esther", ["Esther", "Hadassah"],
        "I am a woman in the Bible. You may ask 6 questions. Then say who I am.",
        ["Esther", "Ruth", "Vashti", "Deborah", "Hannah"], 2,
        "Esther 2:7, 2:17 and 5:2 describe Esther, the orphan raised by Mordecai who became queen and came before the king uninvited.",
        ["Esther 2:7", "Esther 2:17", "Esther 5:2"],
        [
            Y("Did I become a king's queen?", "Yes. He crowned me.",
              ["Esther 2:17"], ["Ruth", "Deborah", "Hannah"]),
            N("Was I a woman of Moab?", "No. I was a Jewess.",
              ["Esther 2:5", "Esther 2:7"], ["Ruth"]),
            U("Did I have a sister?"),
            Y("Was I gathered with other young women to the palace at Shushan?", "Yes. I was taken to the king's house.",
              ["Esther 2:8"], ["Ruth", "Deborah", "Hannah"]),
            N("Did I live in the days when the judges ruled?", "No. My story belongs to a later age.",
              ["Esther 1:1"], ["Ruth", "Deborah"]),
            Y("Did a relative bring me up after my parents died?", "Yes. He took me as his own daughter.",
              ["Esther 2:7"], []),
            U("Did I have children?"),
            Y("Did I go before the king without being called?", "Yes. I went in and he received me.",
              ["Esther 5:1", "Esther 5:2"], ["Vashti", "Ruth"]),
            N("Were my parents still living when I came to the king's house?", "No. I had lost both of them.",
              ["Esther 2:7"], []),
            Y("Did I prepare a banquet for a king?", "Yes. I invited him to one.",
              ["Esther 5:4"], ["Ruth", "Deborah", "Hannah", "Vashti"]),
            N("Was I set aside as queen for refusing a command?", "No. I was crowned and kept in favour.",
              ["Esther 2:17", "Esther 5:2"], ["Vashti"]),
            U("Was I left-handed?"),
        ],
    ),
    (
        "ruth", "Ruth", ["Ruth"],
        "I am a woman in the Bible. You have 6 questions. Then name me.",
        ["Ruth", "Orpah", "Naomi", "Rahab", "Esther"], 2,
        "Ruth 1:16, 2:2 and 4:13 describe Ruth, the Moabitess who followed Naomi to Bethlehem, gleaned in the fields and married Boaz.",
        ["Ruth 1:16", "Ruth 2:2", "Ruth 4:13"],
        [
            Y("Was I a woman of Moab?", "Yes. I came from that country.",
              ["Ruth 1:4", "Ruth 2:2"], ["Naomi", "Rahab", "Esther"]),
            N("Did I turn back to my own people?", "No. I stayed with my husband's mother.",
              ["Ruth 1:14", "Ruth 1:16"], ["Orpah"]),
            U("Did my first husband die in battle?"),
            Y("Did I glean ears of corn in a field?", "Yes. I gathered grain after the reapers.",
              ["Ruth 2:2", "Ruth 2:3"], ["Orpah", "Rahab", "Esther"]),
            N("Did I live in the city of Jericho?", "No. I lived in Bethlehem.",
              ["Ruth 1:19"], ["Rahab"]),
            Y("Did I travel with my mother-in-law to Bethlehem?", "Yes. We went the whole way together.",
              ["Ruth 1:19", "Ruth 1:22"], ["Orpah", "Rahab", "Esther"]),
            U("Did I have a sister?"),
            N("Was I the mother-in-law in the story?", "No. I was the daughter-in-law.",
              ["Ruth 1:22"], ["Naomi"]),
            Y("Did I marry a man named Boaz?", "Yes. He took me as his wife.",
              ["Ruth 4:13"], ["Orpah", "Naomi", "Rahab", "Esther"]),
            N("Did I live in the days of King Ahasuerus?", "No. I lived in an earlier age.",
              ["Ruth 1:1"], ["Esther"]),
            Y("Am I named in the family line that leads to Jesus?", "Yes. A Gospel lists me.",
              ["Matthew 1:5"], ["Orpah", "Naomi", "Esther"]),
            U("Was I left-handed?"),
        ],
    ),
    (
        "daniel", "Daniel", ["Daniel"],
        "I am a man in the Bible. You may ask 6 questions. Then tell me who I am.",
        ["Daniel", "Joseph", "Ezekiel", "Mordecai", "Nehemiah"], 2,
        "Daniel 1:8, 2:48 and 6:22 describe Daniel, who refused the king's meat, ruled in Babylon and was kept safe among the lions.",
        ["Daniel 1:8", "Daniel 2:48", "Daniel 6:22"],
        [
            Y("Was I thrown to lions?", "Yes. I spent a night with them.",
              ["Daniel 6:16"], ["Joseph", "Ezekiel", "Mordecai", "Nehemiah"]),
            N("Did I see my visions beside the river Chebar?", "No. My visions came by other rivers.",
              ["Daniel 8:2", "Daniel 10:4"], ["Ezekiel"]),
            U("Was I ever married?"),
            Y("Was I made ruler over the whole province of Babylon?", "Yes. The king raised me high.",
              ["Daniel 2:48"], ["Joseph", "Ezekiel", "Mordecai", "Nehemiah"]),
            N("Was I of the tribe of Benjamin?", "No. I was of another tribe.",
              ["Daniel 1:6"], ["Mordecai"]),
            Y("Did I refuse the king's meat and wine?", "Yes. I would not defile myself with them.",
              ["Daniel 1:8"], []),
            U("Was I born in Jerusalem?"),
            N("Did I rule in Egypt?", "No. My high office was in Babylon.",
              ["Daniel 2:48"], ["Joseph"]),
            Y("Did I make known a dream that the king himself could not recall?", "Yes. The secret was revealed to me.",
              ["Daniel 2:5", "Daniel 2:19"], ["Joseph", "Ezekiel", "Mordecai", "Nehemiah"]),
            N("Was I the king's cupbearer?", "No. I was set over the wise men.",
              ["Daniel 2:48"], ["Nehemiah"]),
            Y("Did I pray three times a day toward Jerusalem?", "Yes. My windows stood open for it.",
              ["Daniel 6:10"], []),
            N("Did the beasts harm me?", "No. I came out unhurt.",
              ["Daniel 6:22", "Daniel 6:23"], []),
            U("Was I left-handed?"),
        ],
    ),
    (
        "jonah", "Jonah", ["Jonah", "Jonas"],
        "I am a prophet in the Bible. You may ask 6 questions. Then say who I am.",
        ["Jonah", "Elijah", "Elisha", "Amos", "Hosea"], 1,
        "Jonah 1:3, 1:17 and 3:3 describe Jonah, the son of Amittai who fled toward Tarshish, was swallowed by a great fish and then preached in Nineveh.",
        ["Jonah 1:3", "Jonah 1:17", "Jonah 3:3"],
        [
            Y("Did a great fish swallow me?", "Yes. I was inside it three days.",
              ["Jonah 1:17"], ["Elijah", "Elisha", "Amos", "Hosea"]),
            N("Was I glad when the city was spared?", "No. I was angry about it.",
              ["Jonah 4:1"], []),
            U("Was I married?"),
            Y("Did I take a ship toward Tarshish?", "Yes. I was running away.",
              ["Jonah 1:3"], ["Elijah", "Elisha", "Amos", "Hosea"]),
            N("Did I stay inside the fish for forty days?", "No. It was a shorter time.",
              ["Jonah 1:17"], []),
            Y("Did I go to the great city of Nineveh?", "Yes. I went and spoke against it.",
              ["Jonah 3:3", "Jonah 3:4"], ["Elijah", "Elisha", "Amos", "Hosea"]),
            N("Was I a herdman of Tekoa?", "No. My home town was Gathhepher.",
              ["2 Kings 14:25"], ["Amos"]),
            U("Did I speak the language of the Ninevites?"),
            Y("Was my father named Amittai?", "Yes. That is his name.",
              ["Jonah 1:1", "2 Kings 14:25"], ["Elisha", "Hosea"]),
            N("Did a whirlwind carry me up into heaven?", "No. I even asked to die.",
              ["Jonah 4:3"], ["Elijah"]),
            Y("Did the LORD prepare a gourd to shade me?", "Yes. I was very glad of it.",
              ["Jonah 4:6"], []),
            N("Was I told to take a wife of whoredoms?", "No. My errand was to a city.",
              ["Jonah 1:2"], ["Hosea"]),
            U("Was I left-handed?"),
        ],
    ),
    (
        "paul", "Paul", ["Paul", "Saul"],
        "I am a man of the New Testament. You may ask 6 questions. Then say who I am.",
        ["Paul", "Peter", "Barnabas", "Timothy", "Silas"], 2,
        "Acts 9:9, 18:3 and 22:3 describe Paul: a tentmaker born in Tarsus who was blind for three days after meeting the Lord on the road to Damascus.",
        ["Acts 9:9", "Acts 18:3", "Acts 22:3"],
        [
            Y("Was I born in Tarsus?", "Yes. I was born in that city of Cilicia.",
              ["Acts 22:3", "Acts 21:39"], ["Peter", "Barnabas", "Timothy"]),
            N("Was I a fisherman by trade?", "No. I worked with my hands in another craft.",
              ["Acts 18:3"], ["Peter"]),
            U("Was my thorn in the flesh a limp?"),
            Y("Did I work as a tentmaker?", "Yes. I worked at it beside friends.",
              ["Acts 18:3"], ["Peter"]),
            N("Was I a Levite from Cyprus?", "No. I came from another country.",
              ["Acts 22:3"], ["Barnabas"]),
            Y("Was I struck blind for three days?", "Yes. I could not see for that time.",
              ["Acts 9:9"], ["Peter", "Barnabas", "Timothy", "Silas"]),
            U("Was I put to death by the sword?"),
            N("Was my father a Greek?", "No. I was a Hebrew of the Hebrews.",
              ["Philippians 3:5"], ["Timothy"]),
            Y("Did witnesses lay their clothes at my feet when Stephen was stoned?", "Yes. I stood by and watched.",
              ["Acts 7:58"], ["Peter", "Barnabas", "Timothy", "Silas"]),
            N("Did I follow the Lord as one of his first disciples?", "No. I saw him last of all.",
              ["1 Corinthians 15:8"], ["Peter"]),
            Y("Did my sister's son warn me of a plot?", "Yes. He went and told me.",
              ["Acts 23:16"], []),
            U("Was I left-handed?"),
        ],
    ),
    (
        "elijah", "Elijah", ["Elijah", "Elias"],
        "I am a prophet in the Bible. You have 6 questions. Then name me.",
        ["Elijah", "Elisha", "Samuel", "Isaiah", "Jeremiah"], 3,
        "1 Kings 17:1 and 17:6, 18:19 and 2 Kings 2:11 describe Elijah the Tishbite, who was fed by ravens, met the prophets of Baal and went up by a whirlwind.",
        ["1 Kings 17:1", "1 Kings 17:6", "2 Kings 2:11"],
        [
            Y("Was I fed by ravens?", "Yes. They brought me bread and flesh.",
              ["1 Kings 17:6"], ["Elisha", "Samuel", "Isaiah", "Jeremiah"]),
            N("Did I die and get buried?", "No. I was taken away alive.",
              ["2 Kings 2:11"], ["Elisha", "Samuel"]),
            U("Was I married?"),
            Y("Did I call the prophets of Baal to a mountain for a contest?", "Yes. They gathered where I told them.",
              ["1 Kings 18:19"], ["Elisha", "Samuel", "Isaiah", "Jeremiah"]),
            N("Did I ask for a double portion of another man's spirit?", "No. I was the one who was asked.",
              ["2 Kings 2:9", "2 Kings 2:10"], ["Elisha"]),
            Y("Was I taken up by a whirlwind into heaven?", "Yes. A chariot of fire parted me from my friend.",
              ["2 Kings 2:11"], ["Elisha", "Samuel"]),
            U("Was I over eighty years old when I was taken up?"),
            N("Did I minister as a child before the priest Eli?", "No. My home was in Gilead.",
              ["1 Kings 17:1"], ["Samuel"]),
            Y("Was I a Tishbite?", "Yes. That was my town.",
              ["1 Kings 17:1"], ["Elisha", "Samuel"]),
            N("Did I prophesy in the days of Hezekiah?", "No. I served in an earlier reign.",
              ["1 Kings 17:1"], ["Isaiah"]),
            Y("Did I tell King Ahab that rain would be withheld?", "Yes. I said it to his face.",
              ["1 Kings 17:1"], ["Samuel", "Isaiah", "Jeremiah"]),
            U("Was I left-handed?"),
        ],
    ),
    (
        "noahs-ark", "Noah's ark", ["Noah's ark", "the ark", "ark", "Noah"],
        "I am an object in the Bible. You may ask 6 questions. Then say what I am.",
        ["Noah's ark", "The ark of the covenant", "The tabernacle", "The ark of bulrushes", "Jacob's ladder"], 1,
        "Genesis 6:14, 6:15 and 8:4 describe Noah's ark: gopher wood sealed with pitch, three hundred cubits long, resting on the mountains of Ararat.",
        ["Genesis 6:14", "Genesis 6:15", "Genesis 8:4"],
        [
            Y("Was I made of gopher wood?", "Yes. That was the wood.",
              ["Genesis 6:14"], ["The ark of the covenant", "The tabernacle", "The ark of bulrushes", "Jacob's ladder"]),
            N("Was I overlaid with pure gold?", "No. I was sealed with pitch instead.",
              ["Genesis 6:14"], ["The ark of the covenant"]),
            U("Did I have a rudder?"),
            Y("Was I sealed with pitch inside and out?", "Yes. It covered me both ways.",
              ["Genesis 6:14"], ["The ark of the covenant", "The tabernacle", "Jacob's ladder"]),
            N("Was I carried on poles passed through rings?", "No. I floated on the waters.",
              ["Genesis 7:18"], ["The ark of the covenant"]),
            Y("Was I three hundred cubits long?", "Yes. That was my length.",
              ["Genesis 6:15"], ["The ark of the covenant", "The tabernacle", "The ark of bulrushes", "Jacob's ladder"]),
            U("Did I have sails?"),
            N("Did I lie among the flags at a river's brink?", "No. I came to rest on a mountain.",
              ["Genesis 8:4"], ["The ark of bulrushes"]),
            Y("Did I come to rest upon the mountains of Ararat?", "Yes. That is where I settled.",
              ["Genesis 8:4"], ["The ark of the covenant", "The tabernacle", "The ark of bulrushes", "Jacob's ladder"]),
            N("Was my top said to reach to heaven?", "No. My height was thirty cubits.",
              ["Genesis 6:15"], ["Jacob's ladder"]),
            Y("Did I carry male and female of every sort of living thing?", "Yes. They came in two by two.",
              ["Genesis 6:19"], ["The ark of the covenant", "The tabernacle", "The ark of bulrushes", "Jacob's ladder"]),
            U("Was I painted a colour?"),
        ],
    ),
    (
        "jordan", "The Jordan", ["The Jordan", "Jordan", "the river Jordan"],
        "I am a river in the Bible. You may ask 6 questions. Then say which river I am.",
        ["The Jordan", "The Nile", "The Jabbok", "The Euphrates", "The Kishon"], 3,
        "Joshua 3:16, 2 Kings 5:14 and Matthew 3:13 describe the Jordan: Israel crossed it on dry ground, Naaman washed in it and Jesus came to it to be baptized.",
        ["Joshua 3:16", "2 Kings 5:14", "Matthew 3:13"],
        [
            Y("Did my waters stand up in a heap when priests carrying the covenant chest touched them?", "Yes. The flow from above was cut off.",
              ["Joshua 3:13", "Joshua 3:16"], ["The Nile", "The Jabbok", "The Euphrates", "The Kishon"]),
            N("Did my waters turn to blood?", "No. That happened to another river.",
              ["Exodus 7:20"], ["The Nile"]),
            U("Did a bridge ever stand over me?"),
            Y("Was a leper told to wash in me seven times?", "Yes. He was made clean.",
              ["2 Kings 5:10", "2 Kings 5:14"], ["The Nile", "The Jabbok", "The Euphrates", "The Kishon"]),
            N("Did Jacob cross me by night with his wives and sons?", "No. That crossing was at another ford.",
              ["Genesis 32:22"], ["The Jabbok"]),
            Y("Did an axe head float in me?", "Yes. The iron swam.",
              ["2 Kings 6:6"], ["The Nile", "The Jabbok", "The Euphrates", "The Kishon"]),
            U("Did a ship ever sail on me?"),
            N("Was I named as the fourth river of the garden?", "No. Another river holds that place.",
              ["Genesis 2:14"], ["The Euphrates"]),
            Y("Did Jesus come to me to be baptized?", "Yes. He came from Galilee.",
              ["Matthew 3:13"], ["The Nile", "The Jabbok", "The Euphrates", "The Kishon"]),
            N("Did my waters sweep away an enemy army?", "No. That was another river.",
              ["Judges 5:21"], ["The Kishon"]),
            Y("Did a prophet strike my waters with his mantle so that they divided?", "Yes. He and his friend crossed on dry ground.",
              ["2 Kings 2:8"], ["The Nile", "The Jabbok", "The Euphrates", "The Kishon"]),
            U("Did people fish in me?"),
        ],
    ),
]


def _ask_item(verses: dict, spec: tuple) -> dict:
    slug, answer, aliases, prompt, candidates, difficulty, note, evidence_refs, questions = spec
    item_id = f"ask-{slug}"
    if not MIN_QUESTIONS <= len(questions) <= MAX_QUESTIONS:
        raise SystemExit(f"{item_id}: {len(questions)} questions")
    names = list(aliases)
    wrong = [name for name in candidates if name != answer]
    built = []
    counts = {"yes": 0, "no": 0, "unknown": 0}
    ruled: dict[str, int] = {name: 0 for name in wrong}
    for number, (text, truth, reply, refs, rules) in enumerate(questions, 1):
        forbid(item_id, f"question {number}", text, names)
        forbid(item_id, f"reply {number}", reply, names)
        counts[truth] += 1
        if truth == "unknown":
            if refs or rules:
                raise SystemExit(f"{item_id}: unknown question {number} has evidence or rulesOut")
        else:
            if not refs:
                raise SystemExit(f"{item_id}: question {number} needs evidence")
            for name in rules:
                if name not in ruled:
                    raise SystemExit(f"{item_id}: rulesOut {name!r} is not a wrong candidate")
                ruled[name] += 1
        built.append({
            "id": f"q{number}",
            "text": text,
            "answer": truth,
            "reply": reply,
            "evidence": [cite_ref(verses, ref) for ref in refs],
            "rulesOut": list(rules),
        })
    if counts["yes"] < 4 or counts["no"] < 3 or counts["unknown"] < 3:
        raise SystemExit(f"{item_id}: answer mix {counts}")
    for name, count in ruled.items():
        if count < 2:
            raise SystemExit(f"{item_id}: {name} is ruled out by only {count} questions")
    return choose_item(
        item_id, prompt, list(candidates), answer, note,
        [cite_ref(verses, ref) for ref in evidence_refs], difficulty,
        ask={"limit": 6, "questions": built},
    )


def _ask(verses: dict) -> dict:
    items = [_ask_item(verses, spec) for spec in ASK]
    no_duplicates("yes-no-unknown", items)
    require_spread("yes-no-unknown", items, 6)
    return {"id": "yes-no-unknown", "title": "Ask Twenty Questions", "kind": "choose",
            "roundSize": 5, "mechanic": "ask", "items": items}


# Witness Interview. (slug, case text, deduction question, witness name, options, answer, difficulty,
# note, [(question text, reference, span, clue)]). Replies are the spans, copied from the verse.
WITNESS = [
    (
        "prison-escape",
        "A guard at Herod's prison finds the prisoner gone at daybreak.",
        "Who led the prisoner out of the prison?",
        "A fictional prison guard",
        ["An angel of the Lord", "The church that was praying", "A guard who was bribed", "A maid named Rhoda"],
        "An angel of the Lord", 2,
        "Acts 12:9 and 12:10 name the one who led Peter out. The prayer of the church, the soldiers and Rhoda are scenery.",
        [
            ("What was going on outside the prison?", "Acts 12:5",
             "prayer was made without ceasing of the church unto God for him", False),
            ("How was the prisoner kept that night?", "Acts 12:6",
             "Peter was sleeping between two soldiers, bound with two chains", False),
            ("What happened inside the cell?", "Acts 12:7",
             "a light shined in the prison: and he smote Peter on the side, and raised him up, saying, Arise up quickly", False),
            ("What did the prisoner think of it all?", "Acts 12:9",
             "he went out, and followed him; and wist not that it was true which was done by the angel", True),
            ("What became of the one who led him?", "Acts 12:10",
             "forthwith the angel departed from him", True),
            ("Who answered the door at the house?", "Acts 12:13",
             "as Peter knocked at the door of the gate, a damsel came to hearken, named Rhoda", False),
        ],
    ),
    (
        "lions-den",
        "A palace servant describes the night a prisoner was sealed in the king's den of beasts.",
        "Why was the prisoner found unharmed at dawn?",
        "A fictional palace servant",
        ["God sent his angel to shut the lions' mouths", "The lions had been fed that morning",
         "The king had the lions removed in the night", "The den was too deep for the lions to reach him"],
        "God sent his angel to shut the lions' mouths", 1,
        "Daniel 6:22 and 6:23 give the reason. The stone, the king's sleepless night and the prayers are scenery.",
        [
            ("What did the prisoner do each day before this?", "Daniel 6:10",
             "he kneeled upon his knees three times a day, and prayed, and gave thanks before his God", False),
            ("How was the den closed?", "Daniel 6:17",
             "a stone was brought, and laid upon the mouth of the den", False),
            ("How did the king spend the night?", "Daniel 6:18",
             "the king went to his palace, and passed the night fasting", False),
            ("When did the king come back?", "Daniel 6:19",
             "the king arose very early in the morning, and went in haste unto the den of lions", False),
            ("What did the prisoner say in the morning?", "Daniel 6:22",
             "My God hath sent his angel", True),
            ("What was found upon the prisoner?", "Daniel 6:23",
             "no manner of hurt was found upon him, because he believed in his God", True),
        ],
    ),
    (
        "storm-at-sea",
        "A deckhand tells of a violent storm that nearly broke up the ship.",
        "What made the crew single out one passenger as the cause of the storm?",
        "A fictional deckhand",
        ["The lot fell on him, and he had told them he was fleeing from the LORD",
         "He had stolen from the ship's cargo", "He had insulted the shipmaster",
         "He had refused to pray to the crew's gods"],
        "The lot fell on him, and he had told them he was fleeing from the LORD", 2,
        "Jonah 1:7 and 1:10 settle it. The wind, the prayers of the crew and the passenger's creed do not.",
        [
            ("What came upon the sea?", "Jonah 1:4",
             "the LORD sent out a great wind into the sea, and there was a mighty tempest in the sea", False),
            ("What did the sailors do?", "Jonah 1:5",
             "the mariners were afraid, and cried every man unto his god", False),
            ("What did the shipmaster say to the sleeper?", "Jonah 1:6",
             "What meanest thou, O sleeper? arise, call upon thy God", False),
            ("How did the crew try to learn whose fault it was?", "Jonah 1:7",
             "they cast lots, and the lot fell upon Jonah", True),
            ("What did the passenger say of his faith?", "Jonah 1:9",
             "and I fear the LORD, the God of heaven", False),
            ("What did the men know about him?", "Jonah 1:10",
             "the men knew that he fled from the presence of the LORD, because he had told them", True),
        ],
    ),
    (
        "spies-in-the-city",
        "A neighbour watched the king's messengers search a house on the city wall.",
        "How did the woman keep the king's men from finding the spies?",
        "A fictional neighbour",
        ["She hid them under flax on the roof and sent the pursuers away",
         "She let them out by the gate before the search began",
         "She locked them in a cellar and kept the key",
         "She dressed them as her own servants"],
        "She hid them under flax on the roof and sent the pursuers away", 2,
        "Joshua 2:5 and 2:6 together give the answer. The king's message and the cord at the window do not.",
        [
            ("What did the king send to say?", "Joshua 2:3",
             "the king of Jericho sent unto Rahab, saying, Bring forth the men that are come to thee", False),
            ("What had she done with the two men?", "Joshua 2:4",
             "the woman took the two men, and hid them", False),
            ("What did she tell the messengers about where the men went?", "Joshua 2:5",
             "whither the men went I wot not: pursue after them quickly", True),
            ("Where had she really put them?", "Joshua 2:6",
             "she had brought them up to the roof of the house, and hid them with the stalks of flax", True),
            ("How did the men leave the house later?", "Joshua 2:15",
             "she let them down by a cord through the window", False),
            ("Whose house did the men go into?", "Joshua 2:1",
             "named Rahab, and lodged there", False),
        ],
    ),
    (
        "the-offering",
        "A servant who travelled with a father and son tells what happened on the mountain.",
        "What did the father offer on the altar in the place of his son?",
        "A fictional servant",
        ["A ram", "A lamb", "A bullock", "A kid of the goats"],
        "A ram", 1,
        "Genesis 22:13 shows what was offered. The wood, the fire and the spoken hope of a lamb are not the offering.",
        [
            ("What did they bring on the journey?", "Genesis 22:3",
             "took two of his young men with him, and Isaac his son, and clave the wood for the burnt offering", False),
            ("What did the son notice they lacked?", "Genesis 22:7",
             "Behold the fire and the wood", False),
            ("What did the father say God would give?", "Genesis 22:8",
             "God will provide himself a lamb for a burnt offering", False),
            ("What was the father told at the last moment?", "Genesis 22:12",
             "Lay not thine hand upon the lad, neither do thou any thing unto him", False),
            ("What did the father see when he looked up?", "Genesis 22:13",
             "a ram caught in a thicket by his horns", True),
            ("What did the father then do?", "Genesis 22:13",
             "went and took the ram, and offered him up for a burnt offering in the stead of his son", True),
        ],
    ),
    (
        "the-champion",
        "A soldier in Israel's camp watched a duel between a shepherd and the enemy's champion.",
        "What struck the champion down?",
        "A fictional soldier",
        ["A stone from a sling", "A sword stroke", "A thrown spear", "An arrow"],
        "A stone from a sling", 1,
        "1 Samuel 17:49 and 17:50 settle it. The spear, the sword and the armour belong to the other side or were put aside.",
        [
            ("Who came out from the enemy camp?", "1 Samuel 17:4",
             "a champion out of the camp of the Philistines, named Goliath, of Gath", False),
            ("What did the champion carry?", "1 Samuel 17:7",
             "the staff of his spear", False),
            ("What did the shepherd try on first?", "1 Samuel 17:39",
             "David girded his sword upon his armour, and he assayed to go", False),
            ("What did the champion say to the shepherd?", "1 Samuel 17:45",
             "Thou comest to me with a sword, and with a spear, and with a shield", False),
            ("What happened to the champion?", "1 Samuel 17:49",
             "smote the Philistine in his forehead, that the stone sunk into his forehead", True),
            ("What was not in the shepherd's hand?", "1 Samuel 17:50",
             "no sword in the hand of David", True),
        ],
    ),
    (
        "the-well",
        "A traveller waiting nearby at midday overheard a stranger speak plainly with a woman at a well in Samaria.",
        "What did the stranger say about her marriages?",
        "A fictional traveller",
        ["She had had five husbands, and the man with her now was not her husband",
         "She had never been married", "She was a widow with five sons",
         "Her husband was away at the harvest"],
        "She had had five husbands, and the man with her now was not her husband", 3,
        "John 4:17 and 4:18 give the answer. The stranger's rest, his request and the depth of the well are scenery.",
        [
            ("Where was the stranger resting?", "John 4:6",
             "sat thus on the well", False),
            ("Who came to the well?", "John 4:7",
             "There cometh a woman of Samaria to draw water", False),
            ("Where were his friends?", "John 4:8",
             "his disciples were gone away unto the city to buy meat", False),
            ("What did the woman say about the well?", "John 4:11",
             "thou hast nothing to draw with, and the well is deep", False),
            ("What did the stranger say to her first answer?", "John 4:17",
             "Thou hast well said, I have no husband", True),
            ("What did he add?", "John 4:18",
             "thou hast had five husbands; and he whom thou now hast is not thy husband", True),
        ],
    ),
    (
        "the-return",
        "A farmhand on a father's land saw the younger son come home from a far country.",
        "How did the father receive his returning son?",
        "A fictional farmhand",
        ["He welcomed him with a kiss, a robe and a feast", "He made him a hired servant",
         "He sent him away from the house", "He made him wait outside until morning"],
        "He welcomed him with a kiss, a robe and a feast", 2,
        "Luke 15:20 and 15:22 show the welcome. The son's own plan to be a hired servant is not the father's answer.",
        [
            ("Where had the son been?", "Luke 15:13",
             "the younger son gathered all together, and took his journey into a far country", False),
            ("What work did he find there?", "Luke 15:15",
             "he sent him into his fields to feed swine", False),
            ("What did the son plan to ask?", "Luke 15:19",
             "make me as one of thy hired servants", False),
            ("What did the father do when he saw him?", "Luke 15:20",
             "his father saw him, and had compassion, and ran, and fell on his neck, and kissed him", True),
            ("What did the father tell the servants?", "Luke 15:22",
             "Bring forth the best robe", True),
            ("Where was the elder brother?", "Luke 15:25",
             "his elder son was in the field", False),
        ],
    ),
    (
        "uninvited",
        "A palace attendant saw the queen enter the inner court, though the king had not sent for her.",
        "How did the king receive her?",
        "A fictional palace attendant",
        ["He held out the golden sceptre to her", "He ordered the law against her to be carried out",
         "He turned her away until she was summoned", "He made her wait outside until evening"],
        "He held out the golden sceptre to her", 2,
        "Esther 5:2 shows the welcome. The law of 4:11 and the banquet are the background.",
        [
            ("When did the queen come?", "Esther 5:1",
             "Now it came to pass on the third day", False),
            ("What was the law for anyone who came uncalled?", "Esther 4:11",
             "whosoever, whether man or woman, shall come unto the king into the inner court, who is not called", False),
            ("How did the king look on her?", "Esther 5:2",
             "she obtained favour in his sight", True),
            ("What did the king do?", "Esther 5:2",
             "the king held out to Esther the golden sceptre", True),
            ("What did the queen ask of him later?", "Esther 5:4",
             "let the king and Haman come this day unto the banquet that I have prepared for him", False),
            ("What had the queen said about her own summons?", "Esther 4:11",
             "I have not been called to come in unto the king these thirty days", False),
        ],
    ),
    (
        "the-crossing",
        "A shepherd boy among the fleeing crowd tells how they got across the sea with the army behind them.",
        "What opened a path through the water?",
        "A fictional shepherd boy",
        ["A strong east wind sent by the LORD, which divided the waters",
         "A low tide that came at dawn", "A causeway of stones the army had laid",
         "A bridge the people built overnight"],
        "A strong east wind sent by the LORD, which divided the waters", 1,
        "Exodus 14:21 gives both the wind and the dividing of the waters. The army and the cloud are the setting.",
        [
            ("Where did the army catch up with them?", "Exodus 14:9",
             "overtook them encamping by the sea, beside Pihahiroth, before Baalzephon", False),
            ("How did the people feel?", "Exodus 14:10",
             "the Egyptians marched after them; and they were sore afraid", False),
            ("Where did the cloud stand?", "Exodus 14:19",
             "the pillar of the cloud went from before their face, and stood behind them", False),
            ("What blew that night?", "Exodus 14:21",
             "by a strong east wind all that night", True),
            ("What became of the waters?", "Exodus 14:21",
             "and the waters were divided", True),
            ("What happened at morning?", "Exodus 14:27",
             "the sea returned to his strength when the morning appeared", False),
        ],
    ),
    (
        "the-travellers",
        "An innkeeper in Jerusalem heard foreign travellers ask for a newborn king and then set out again.",
        "What guided the travellers on the last stage of their road?",
        "A fictional innkeeper",
        ["A star that went before them", "An angel in white robes", "A shepherd from the hills",
         "A pillar of fire by night"],
        "A star that went before them", 1,
        "Matthew 2:2 and 2:9 name what guided them. The king's alarm, the gifts and the dream are not the guide.",
        [
            ("Where had the travellers come from?", "Matthew 2:1",
             "there came wise men from the east to Jerusalem", False),
            ("What did they ask?", "Matthew 2:2",
             "Where is he that is born King of the Jews", False),
            ("What did they say they had seen?", "Matthew 2:2",
             "we have seen his star in the east, and are come to worship him", True),
            ("How did the king take the news?", "Matthew 2:3",
             "he was troubled, and all Jerusalem with him", False),
            ("What went before them on the road?", "Matthew 2:9",
             "the star, which they saw in the east, went before them, till it came and stood over where the young child was", True),
            ("How did they go home?", "Matthew 2:12",
             "they departed into their own country another way", False),
        ],
    ),
    (
        "the-brothers-plan",
        "A herdsman near Dothan overheard brothers argue over what to do with the boy they hated.",
        "Who urged selling the boy to the traders rather than killing him?",
        "A fictional herdsman",
        ["Judah", "Reuben", "Simeon", "Levi"],
        "Judah", 3,
        "Genesis 37:26 and 37:27 together name the brother who proposed the sale. Reuben's words in 37:22 are a different plan.",
        [
            ("What did they say when they saw the boy coming?", "Genesis 37:20",
             "Come now therefore, and let us slay him, and cast him into some pit", False),
            ("What did one brother say about shedding blood?", "Genesis 37:22",
             "And Reuben said unto them, Shed no blood", False),
            ("Who spoke up next?", "Genesis 37:26",
             "And Judah said unto his brethren", True),
            ("What reason was given against killing him?", "Genesis 37:26",
             "if we slay our brother, and conceal his blood", False),
            ("What did he then propose?", "Genesis 37:27",
             "Come, and let us sell him to the Ishmeelites", True),
            ("Who passed by?", "Genesis 37:28",
             "Then there passed by Midianites merchantmen", False),
        ],
    ),
]


def _reply(item_id: str, number: int, node: dict) -> str:
    reply = span_text(node)
    if node["spanStart"] is None or not 5 <= len(reply.split()) <= 25:
        raise SystemExit(f"{item_id}: reply {number} must be a 5 to 25 word span: {reply!r}")
    return reply


def _witness_item(verses: dict, spec: tuple) -> dict:
    slug, case, deduction, witness, options, answer, difficulty, note, questions = spec
    item_id = f"witness-{slug}"
    prompt = f"Case file (fictional witness): {case} Interview the witness, then answer: {deduction}"
    intro = (
        f"{witness}, invented for this case file. They only repeat the written verses and add nothing of their own."
    )
    forbid(item_id, "intro", intro, [answer])
    forbid(item_id, "case", case, [answer])
    forbid(item_id, "deduction", deduction, [answer])
    if len(questions) != 6:
        raise SystemExit(f"{item_id}: {len(questions)} questions, want 6")
    built = []
    keys = []
    refs: list[str] = []
    for number, (text, reference, span, clue) in enumerate(questions, 1):
        forbid(item_id, f"question {number}", text, [answer])
        node = cite_ref(verses, reference, span)
        qid = f"w{number}"
        built.append({"id": qid, "text": text, "reply": _reply(item_id, number, node),
                      "evidence": node, "clue": clue})
        if clue:
            keys.append(qid)
        if reference not in refs:
            refs.append(reference)
    if not 2 <= len(keys) <= 3:
        raise SystemExit(f"{item_id}: {len(keys)} clue questions")
    return choose_item(
        item_id, prompt, list(options), answer, note,
        [cite_ref(verses, reference) for reference in refs], difficulty,
        witness={"name": witness, "intro": intro},
        interview={"limit": 3, "questions": built, "keys": keys},
    )


def _witness(verses: dict) -> dict:
    items = [_witness_item(verses, spec) for spec in WITNESS]
    no_duplicates("witness-interview", items)
    require_spread("witness-interview", items, 6)
    return {"id": "witness-interview", "title": "Witness Interview", "kind": "choose",
            "roundSize": 4, "mechanic": "interview", "items": items}


# Bible Riddles. (slug, answer, aliases, words kept out of the text, riddle lines, options,
# difficulty, note, evidence references, hints).
RIDDLES = [
    (
        "jonah", "Jonah", ["Jonas"], ["Jonah", "Jonas"],
        ["God sent me to a great city, but I boarded a ship bound the other way.",
         "A storm rose, and the sailors cast me into the sea.",
         "Three days and three nights I spent where no man can live.",
         "Then I was set down upon dry land. Who am I?"],
        ["Jonah", "Amos", "Micah", "Obadiah"], 1,
        "Jonah 1:17 and 2:10 tell of the great fish that swallowed Jonah and then set him on dry land.",
        ["Jonah 1:3", "Jonah 1:17", "Jonah 2:10"],
        ["I was a prophet of the LORD, though I did not want my errand.",
         "My errand was to Nineveh, a city of great wickedness.",
         "A gourd gave me shade, and a worm took it away."],
    ),
    (
        "noahs-ark", "Noah's ark", ["the ark", "ark"], ["Noah's ark", "ark", "Noah"],
        ["I was built of gopher wood, with rooms inside, and sealed with pitch within and without.",
         "I was three hundred cubits long, fifty broad and thirty high.",
         "Two of every sort of living thing came in to me, male and female.",
         "The rain fell forty days and nights while I rode upon the waters. What am I?"],
        ["Noah's ark", "The tabernacle", "The ark of the covenant", "Solomon's temple"], 1,
        "Genesis 6:14, 6:15 and 7:12 describe Noah's ark, its size, its pitch and the forty days of rain.",
        ["Genesis 6:14", "Genesis 6:15", "Genesis 7:12"],
        ["I am a vessel, built for a flood.",
         "A righteous man and his family were safe inside me.",
         "A raven and a dove were sent out from my window."],
    ),
    (
        "manna", "Manna", ["the manna"], ["Manna"],
        ["Each morning I lay upon the wilderness, small and round as hoar frost.",
         "My taste was like wafers made with honey.",
         "Keep me past the morning and I bred worms and stank.",
         "A whole people ate me for forty years. What am I?"],
        ["Manna", "Quail", "Honeycomb", "Unleavened bread"], 1,
        "Exodus 16:14, 16:20 and 16:31 describe manna, which lay like frost, bred worms when kept and tasted like wafers with honey.",
        ["Exodus 16:14", "Exodus 16:20", "Exodus 16:31"],
        ["I am food, but I was not planted or harvested.",
         "I came down with the dew and melted when the sun grew hot.",
         "Moses told the people I was the bread the LORD had given them to eat."],
    ),
    (
        "goliath", "Goliath", ["Goliath of Gath"], ["Goliath"],
        ["I stood six cubits and a span.",
         "I wore a helmet of brass and a coat of mail, and my spear was like a weaver's beam.",
         "For forty days, morning and evening, I came out to mock an army.",
         "A shepherd with a sling ended my boast. Who am I?"],
        ["Goliath", "Og", "Sisera", "Abner"], 1,
        "1 Samuel 17:4, 17:7 and 17:16 describe Goliath of Gath, his height, his spear and his forty days of challenge.",
        ["1 Samuel 17:4", "1 Samuel 17:5", "1 Samuel 17:7", "1 Samuel 17:16"],
        ["I was a champion among the Philistines.",
         "I came from the city of Gath.",
         "A smooth stone from a brook sank into my forehead."],
    ),
    (
        "burning-bush", "The burning bush", ["burning bush", "the bush", "bush"], ["The burning bush", "burning bush", "bush"],
        ["I was only a plant in a desert place, yet fire filled me.",
         "I was not consumed, and a keeper of sheep turned aside to look.",
         "A voice spoke from within me and bade the man come no nearer.",
         "The ground around me was holy, and shoes had to come off. What am I?"],
        ["The burning bush", "The pillar of fire", "The fiery furnace", "Mount Sinai"], 2,
        "Exodus 3:2 to 3:5 tell of the bush that burned without being consumed, where the LORD called Moses.",
        ["Exodus 3:2", "Exodus 3:4", "Exodus 3:5"],
        ["I am a kind of plant.",
         "The man who saw me was keeping his father in law's flock.",
         "Through me God called a shepherd by name, twice, and sent him to Egypt."],
    ),
    (
        "jericho", "Jericho", [], ["Jericho"],
        ["Seven priests with seven trumpets of ram's horns went round me.",
         "Six days they went round once, and on the seventh day seven times.",
         "At the great shout my wall fell down flat.",
         "One house with a scarlet thread in its window was spared. What city am I?"],
        ["Jericho", "Ai", "Gibeon", "Hebron"], 2,
        "Joshua 6:4, 6:20 and 6:25 tell how the wall of Jericho fell and Rahab's household was saved.",
        ["Joshua 6:4", "Joshua 6:20", "Joshua 6:25"],
        ["I am a city, shut up tight against Israel.",
         "Joshua led the march around me.",
         "A woman named Rahab and her household were saved alive when I fell."],
    ),
    (
        "mustard-seed", "A mustard seed", ["mustard seed", "a grain of mustard seed", "grain of mustard seed"],
        ["A mustard seed", "mustard", "seed"],
        ["I am the least of all that a man sows.",
         "Yet when I am grown I am greater than the herbs, and I become a tree.",
         "The birds of the air come and lodge in my branches.",
         "A parable of the kingdom of heaven begins with me. What am I?"],
        ["A mustard seed", "A grain of wheat", "A fig tree", "A cedar of Lebanon"], 2,
        "Matthew 13:31 and 13:32 give the parable of the least of all seeds that becomes a tree.",
        ["Matthew 13:31", "Matthew 13:32"],
        ["I am small enough to hold between two fingers.",
         "Jesus told a parable about the kingdom of heaven using me.",
         "Faith the size of me, Jesus said, could move a mountain."],
    ),
    (
        "samson", "Samson", [], ["Samson"],
        ["My strength was bound to my hair, which no razor had touched since birth.",
         "I carried a city's gate doors to a hilltop, bar and all.",
         "Blind and in chains, I ground grain in a prison house.",
         "Between two pillars I bowed, and the dead I slew in dying outnumbered the living I slew. Who am I?"],
        ["Samson", "Gideon", "Jephthah", "Ehud"], 2,
        "Judges 16:3, 16:17 and 16:30 describe Samson's strength, his Nazarite hair and his death between the pillars.",
        ["Judges 16:3", "Judges 16:17", "Judges 16:30"],
        ["I judged Israel for twenty years.",
         "A woman named Delilah drew out my secret.",
         "I pulled down the house of the Philistines upon their lords."],
    ),
    (
        "zacchaeus", "Zacchaeus", [], ["Zacchaeus"],
        ["I was little of stature, and I was rich.",
         "To see a man passing by, I ran ahead and climbed a sycomore tree.",
         "He looked up and called me down, for he would stay at my house that day.",
         "I gave half my goods to the poor. Who am I?"],
        ["Zacchaeus", "Nicodemus", "Bartimaeus", "Joseph of Arimathaea"], 2,
        "Luke 19:2 to 19:8 tell of Zacchaeus, the short chief publican who climbed a sycomore tree and gave half his goods to the poor.",
        ["Luke 19:2", "Luke 19:4", "Luke 19:8"],
        ["I met Jesus in a crowd near Jericho.",
         "I collected taxes as chief among the publicans.",
         "I promised to restore fourfold what I had taken by false accusation."],
    ),
    (
        "ram-in-the-thicket", "A ram caught in a thicket", ["a ram", "the ram", "ram"], ["A ram caught in a thicket", "ram", "thicket"],
        ["A father was told to offer his son, and the knife was raised.",
         "Then I was seen behind him, held fast by my horns in the thick growth.",
         "I was no lamb, though a lamb was spoken of on the road.",
         "I died in the boy's place on the altar. What am I?"],
        ["A ram caught in a thicket", "A lamb from the flock", "A bullock of the herd", "A kid of the goats"], 3,
        "Genesis 22:13 tells of the ram caught in a thicket by its horns and offered in the place of Isaac.",
        ["Genesis 22:13", "Genesis 22:8"],
        ["I am an animal with horns.",
         "I stood near an altar in the land of Moriah.",
         "The place was afterwards named Jehovahjireh."],
    ),
    (
        "jordan", "The Jordan", ["Jordan", "the river Jordan"], ["The Jordan", "Jordan"],
        ["Priests carried a chest into my waters, and the flow from above stood up in a heap.",
         "A prophet struck me with his mantle, and I divided hither and thither.",
         "A captain of Syria dipped in me seven times and came out clean.",
         "A borrowed axe head swam in me. Which river am I?"],
        ["The Jordan", "The Nile", "The Euphrates", "The Kishon"], 3,
        "Joshua 3:16, 2 Kings 2:8, 2 Kings 5:14 and 2 Kings 6:6 each tell of a wonder at the Jordan.",
        ["Joshua 3:16", "2 Kings 2:8", "2 Kings 5:14", "2 Kings 6:6"],
        ["I am a river.",
         "I run toward the salt sea in the land of promise.",
         "John baptized beside me, and the Lord came to be baptized."],
    ),
    (
        "lions-den", "The lions' den", ["den of lions", "lions' den", "the den"],
        ["The lions' den", "den", "lions", "lion"],
        ["A king closed my mouth with a stone and sealed it with his own ring.",
         "A man who prayed three times a day was kept in me all night.",
         "At dawn the king hurried to me and found him unhurt.",
         "What place am I?"],
        ["The lions' den", "The fiery furnace", "The pit in the wilderness", "The prison at Philippi"], 3,
        "Daniel 6:17, 6:19 and 6:22 describe the sealed den where Daniel was kept safe overnight.",
        ["Daniel 6:17", "Daniel 6:19", "Daniel 6:22"],
        ["I am a place of great peril.",
         "The beasts in me had their mouths shut by an angel.",
         "The man inside me was Daniel."],
    ),
]


def _riddle_item(verses: dict, spec: tuple) -> dict:
    slug, answer, aliases, avoid, lines, options, difficulty, note, refs, hints = spec
    item_id = f"riddle-{slug}"
    if not 3 <= len(lines) <= 5:
        raise SystemExit(f"{item_id}: {len(lines)} riddle lines")
    if len(hints) != 3:
        raise SystemExit(f"{item_id}: {len(hints)} hints")
    prompt = " ".join(lines)
    hidden = [answer, *aliases, *avoid]
    forbid(item_id, "riddle", prompt, hidden)
    for number, hint in enumerate(hints, 1):
        forbid(item_id, f"hint {number}", hint, hidden)
    extra: dict = {"hints": list(hints)}
    if aliases:
        extra["aliases"] = list(aliases)
    return choose_item(
        item_id, prompt, list(options), answer, note,
        [cite_ref(verses, ref) for ref in refs], difficulty, **extra,
    )


def _riddles(verses: dict) -> dict:
    items = [_riddle_item(verses, spec) for spec in RIDDLES]
    no_duplicates("reviewed-riddle", items)
    require_spread("reviewed-riddle", items, 6)
    return {"id": "reviewed-riddle", "title": "Bible Riddles", "kind": "choose",
            "roundSize": 5, "mechanic": "riddle", "items": items}


def games(verses: dict) -> list[dict]:
    return [_ask(verses), _witness(verses), _riddles(verses)]
