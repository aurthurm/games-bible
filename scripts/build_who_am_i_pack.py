"""Build the local Who Am I? pack from the supplied KJV markdown.

Clue sentences are editorial and must not contain the identity or an alias.
The cited verse is copied exactly and is shown only after the guess is settled.
"""

from __future__ import annotations

import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "scripts"))

from pack_common import BOOK_IDS, finalize  # noqa: E402
from kjv_md import parse_kjv_markdown  # noqa: E402

SOURCE = ROOT / "research" / "content" / "source" / "bible-kjv-full.md"
OUTPUT = ROOT / "apps" / "mobile" / "assets" / "packs" / "who_am_i_v1.json"


def clue(verses: dict, book: str, chapter: int, verse: int, text: str) -> dict:
    return {
        "text": text,
        "reference": f"{book} {chapter}:{verse}",
        "book": book,
        "chapter": chapter,
        "verse": verse,
        "verseId": f"kjv-pce-source-v1:{BOOK_IDS[book]}.{chapter}.{verse}",
        "evidence": verses[(book, chapter, verse)],
    }


def leaks(text: str, name: str) -> bool:
    return re.search(rf"\b{re.escape(name)}\b", text, re.IGNORECASE) is not None


def item(
    verses: dict,
    *,
    item_id: str,
    identity: str,
    aliases: list[str],
    rejected: list[str],
    disambiguation: str,
    clues: list[dict],
    withdrawn: bool = False,
    withdrawn_reason: str | None = None,
    teaching: str | None = None,
    difficulty: int | None = None,
) -> dict:
    blocked = [identity, *aliases]
    for entry in clues:
        for name in blocked:
            if leaks(entry["text"], name):
                raise SystemExit(f"{item_id} clue leaks {name!r}: {entry['text']}")
    if len(clues) != 5:
        raise SystemExit(f"{item_id} needs 5 clues")
    line = (teaching or "").strip()
    if withdrawn:
        line = ""
    elif not line:
        raise SystemExit(f"{item_id} needs a teaching line")
    built = {
        "id": item_id,
        "identity": identity,
        "aliases": aliases,
        "rejected": rejected,
        "disambiguation": disambiguation,
        "clues": clues,
    }
    if line:
        built["teaching"] = line
    if difficulty is not None:
        if difficulty not in (1, 2, 3) or isinstance(difficulty, bool):
            raise SystemExit(f"{item_id} difficulty must be 1, 2 or 3")
        built["difficulty"] = difficulty
    built["withdrawn"] = withdrawn
    built["withdrawnReason"] = withdrawn_reason
    return built


def old_testament_items(verses: dict) -> list[dict]:
    """Old Testament characters. Clues run from subtle to obvious."""

    def person(
        item_id: str,
        identity: str,
        aliases: list[str],
        rejected: list[str],
        disambiguation: str,
        clues: list[tuple[str, int, int, str]],
        teaching: str,
        difficulty: int,
    ) -> dict:
        return item(
            verses,
            item_id=item_id,
            identity=identity,
            aliases=aliases,
            rejected=rejected,
            disambiguation=disambiguation,
            clues=[clue(verses, book, chapter, verse, text) for book, chapter, verse, text in clues],
            teaching=teaching,
            difficulty=difficulty,
        )

    return [
        person(
            "who-abraham", "Abraham", ["Abram"], ["Lot", "Isaac"],
            "Abraham, first called Abram, the father of Isaac. Not Lot, and not Isaac.",
            [
                ("Genesis", 13, 8, "He asked a kinsman for peace between their herdmen, because they were brethren."),
                ("Genesis", 12, 1, "He was told to leave his country, his kindred and his father's house for a land God would show him."),
                ("Genesis", 15, 5, "God told him to look toward heaven and number the stars, for so would his seed be."),
                ("Genesis", 17, 5, "God changed his name because he was to be a father of many nations."),
                ("Genesis", 22, 13, "He lifted up his eyes, saw a ram caught in a thicket, and offered it up instead of his son."),
            ],
            "These verses follow Abraham from the call to leave his country, to the stars he could not number, to the ram offered in the place of his son.",
            2,
        ),
        person(
            "who-sarah", "Sarah", ["Sarai"], ["Hagar", "Rebekah"],
            "Sarah, wife of Abraham and mother of Isaac. Not Hagar, her handmaid.",
            [
                ("Genesis", 16, 1, "She bore her husband no children, and she had an Egyptian handmaid."),
                ("Genesis", 20, 2, "Her husband said she was his sister, and a king of Gerar sent and took her."),
                ("Genesis", 18, 12, "She laughed within herself, wondering whether she could have pleasure when old, her lord being old also."),
                ("Genesis", 21, 2, "She conceived and bore her husband a son in his old age, at the set time God had spoken."),
                ("Genesis", 23, 1, "The years of her life were an hundred and seven and twenty."),
            ],
            "These verses show Sarah, once without children, laughing at the promise of a son, bearing Isaac to Abraham in his old age, and living to an hundred and seven and twenty years.",
            2,
        ),
        person(
            "who-isaac", "Isaac", [], ["Abraham", "Esau", "Jacob"],
            "Isaac, son of Abraham and Sarah and father of Jacob and Esau.",
            [
                ("Genesis", 26, 18, "He dug again the wells his father had digged, which the Philistines had stopped."),
                ("Genesis", 24, 67, "He brought his bride into his mother's tent, and was comforted after his mother's death."),
                ("Genesis", 27, 21, "He asked a son to come near so he could feel him, to know whether he was the elder son or not."),
                ("Genesis", 21, 5, "His father was an hundred years old when he was born."),
                ("Genesis", 22, 7, "He saw the fire and the wood and asked his father where the lamb for the burnt offering was."),
            ],
            "These verses follow Isaac from the wells he dug again, to his bride Rebekah, to the blessing he gave, and to his question about the lamb on Moriah.",
            2,
        ),
        person(
            "who-jacob", "Jacob", ["Israel"], ["Esau", "Isaac", "Joseph"],
            "Jacob, later called Israel, son of Isaac and father of Joseph. Not Esau.",
            [
                ("Genesis", 28, 11, "At a certain place he took stones for his pillows, because the sun was set, and lay down to sleep."),
                ("Genesis", 29, 25, "In the morning he found his bride was the wrong sister and asked why he had been beguiled."),
                ("Genesis", 27, 36, "His brother complained that he had taken away his birthright and now his blessing."),
                ("Genesis", 32, 24, "He was left alone, and a man wrestled with him until the breaking of the day."),
                ("Genesis", 32, 28, "His name was changed because as a prince he had power with God and with men, and had prevailed."),
            ],
            "These verses follow Jacob from the stone pillow, to the bride he did not expect, to the birthright and blessing his brother lost, and the wrestling that gave him the name Israel.",
            2,
        ),
        person(
            "who-esther", "Esther", ["Hadassah"], ["Vashti", "Mordecai"],
            "Esther, also named Hadassah, the Jewish queen of Persia. Not Vashti, and not Mordecai.",
            [
                ("Esther", 2, 10, "She did not show her people or her kindred, because her guardian had charged her not to."),
                ("Esther", 2, 17, "The king loved her above all the women and made her queen in the place of Vashti."),
                ("Esther", 5, 2, "The king held out the golden sceptre to her, and she drew near and touched its top."),
                ("Esther", 4, 16, "She asked all the Jews in Shushan to fast three days for her, and said, if I perish, I perish."),
                ("Esther", 7, 6, "She told the king the adversary and enemy was the wicked Haman."),
            ],
            "These verses follow Esther, who hid her people, became queen, risked going in to the king unbidden, and named Haman as the enemy.",
            2,
        ),
        person(
            "who-daniel", "Daniel", ["Belteshazzar"], ["Shadrach", "Nebuchadnezzar"],
            "Daniel, also named Belteshazzar, a Jewish captive who served in Babylon. Not Shadrach, Meshach or Abednego.",
            [
                ("Daniel", 1, 8, "He purposed in his heart not to defile himself with the king's meat or the wine the king drank."),
                ("Daniel", 2, 48, "The king made him a great man and ruler over the whole province of Babylon."),
                ("Daniel", 5, 17, "He told a king to keep his gifts, yet said he would read the writing and make known its interpretation."),
                ("Daniel", 6, 10, "He kneeled three times a day and prayed toward Jerusalem with his windows open."),
                ("Daniel", 6, 16, "The king commanded that he be cast into the den of lions."),
            ],
            "These verses follow Daniel from refusing the king's meat to ruling in Babylon, reading the writing on the wall, praying three times a day, and being cast into the den of lions.",
            2,
        ),
        person(
            "who-elijah", "Elijah", ["Elias"], ["Elisha", "Ahab"],
            "Elijah the Tishbite, the prophet who confronted Ahab. Not Elisha, his successor.",
            [
                ("1 Kings", 19, 4, "He sat down under a juniper tree in the wilderness and asked that he might die."),
                ("1 Kings", 17, 6, "Ravens brought him bread and flesh in the morning and in the evening, and he drank from the brook."),
                ("1 Kings", 17, 14, "He told a widow that the barrel of meal would not waste and the cruse of oil would not fail."),
                ("1 Kings", 18, 38, "The fire of the LORD fell and consumed the burnt sacrifice, the wood, the stones and the water in the trench."),
                ("2 Kings", 2, 11, "A chariot of fire and horses of fire parted him from his companion, and he went up by a whirlwind into heaven."),
            ],
            "These verses follow Elijah from the juniper tree and the ravens at the brook, to the widow's meal and oil, the fire from the LORD, and the whirlwind into heaven.",
            2,
        ),
        person(
            "who-samuel", "Samuel", [], ["Eli", "Saul", "David"],
            "Samuel, the prophet raised in the house of the LORD under Eli. Not Eli, and not Saul.",
            [
                ("1 Samuel", 2, 18, "As a child he ministered before the LORD, girded with a linen ephod."),
                ("1 Samuel", 2, 19, "His mother made him a little coat and brought it to him year by year."),
                ("1 Samuel", 7, 12, "He set up a stone between Mizpeh and Shen and said that hitherto the LORD had helped them."),
                ("1 Samuel", 15, 22, "He said that to obey is better than sacrifice, and to hearken than the fat of rams."),
                ("1 Samuel", 3, 10, "The LORD stood and called him twice, and he answered, Speak; for thy servant heareth."),
            ],
            "These verses follow Samuel from his service as a child in a linen ephod to the stone of help, the call that obedience is better than sacrifice, and the night the LORD called his name twice.",
            2,
        ),
        person(
            "who-hannah", "Hannah", [], ["Peninnah", "Eli"],
            "Hannah, the mother of Samuel. Not Peninnah, and not Eli.",
            [
                ("1 Samuel", 1, 10, "She was in bitterness of soul, and prayed to the LORD and wept sore."),
                ("1 Samuel", 1, 13, "Her lips moved but her voice was not heard, so the priest thought she was drunken."),
                ("1 Samuel", 1, 15, "She said she was a woman of a sorrowful spirit who had poured out her soul before the LORD."),
                ("1 Samuel", 1, 20, "She bore a son and said she had asked him of the LORD."),
                ("1 Samuel", 1, 28, "She said she had lent her son to the LORD for as long as he lived."),
            ],
            "These verses follow Hannah from her silent prayer in bitterness of soul to the son she asked of the LORD and then lent back to him.",
            2,
        ),
        person(
            "who-solomon", "Solomon", [], ["David", "Rehoboam"],
            "Solomon, the son of David who built the house of the LORD. Not David, and not Rehoboam.",
            [
                ("1 Kings", 6, 38, "He spent seven years building a house for the LORD."),
                ("1 Kings", 11, 3, "He had seven hundred wives, princesses, and three hundred concubines."),
                ("1 Kings", 10, 1, "A queen from the south came to prove him with hard questions."),
                ("1 Kings", 3, 5, "The LORD appeared to him in a dream by night and said, Ask what I shall give thee."),
                ("1 Kings", 3, 25, "He ordered the living child divided in two to find which of two women was the true mother."),
            ],
            "These verses show Solomon building the house of the LORD, the wives who turned his heart, the visit of the queen of Sheba, his dream at Gibeon, and the wise judgment about the child.",
            1,
        ),
        person(
            "who-gideon", "Gideon", ["Jerubbaal"], ["Barak", "Samson"],
            "Gideon, the judge who defeated the Midianites with three hundred men. Not Barak and not Samson.",
            [
                ("Judges", 6, 11, "He threshed wheat by the winepress to hide it from the Midianites."),
                ("Judges", 6, 15, "He said his family was poor in Manasseh and that he was the least in his father's house."),
                ("Judges", 6, 37, "He asked for a sign with a fleece of wool, wet with dew while all the ground around it stayed dry."),
                ("Judges", 7, 7, "The LORD said that by the three hundred men that lapped he would save them."),
                ("Judges", 7, 16, "He gave each of three hundred men a trumpet and an empty pitcher with a lamp inside."),
            ],
            "These verses follow Gideon from threshing wheat in hiding, to the fleece, to the three hundred men with trumpets, pitchers and lamps.",
            2,
        ),
        person(
            "who-deborah", "Deborah", [], ["Barak", "Jael"],
            "Deborah, the prophetess and judge who went with Barak to battle. Not Jael.",
            [
                ("Judges", 4, 5, "She dwelt under a palm tree between Ramah and Bethel, and people came up to her for judgment."),
                ("Judges", 4, 6, "She called Barak and told him the LORD commanded him to draw toward mount Tabor with ten thousand men."),
                ("Judges", 4, 9, "She said she would go with him, but the honour would not be his, for the LORD would sell Sisera into the hand of a woman."),
                ("Judges", 4, 4, "She was a prophetess, the wife of Lapidoth, and she judged Israel at that time."),
                ("Judges", 5, 7, "She sang that she arose a mother in Israel."),
            ],
            "These verses show Deborah judging under her palm tree, calling Barak to Tabor, going with him to Kedesh, and singing that she arose a mother in Israel.",
            3,
        ),
        person(
            "who-samson", "Samson", [], ["Delilah", "Manoah"],
            "Samson, the Nazarite judge of great strength. Not Delilah, and not Manoah.",
            [
                ("Judges", 14, 6, "The Spirit of the LORD came mightily on him and he tore something apart as he would a kid, with nothing in his hand."),
                ("Judges", 15, 4, "He caught three hundred foxes, turned them tail to tail and put a firebrand between each pair of tails."),
                ("Judges", 15, 15, "He found a new jawbone of an ass and slew a thousand men with it."),
                ("Judges", 16, 19, "A woman made him sleep upon her knees and had the seven locks of his head shaved, and his strength went from him."),
                ("Judges", 16, 30, "He said, Let me die with the Philistines, and bowed with all his might so that the house fell."),
            ],
            "These verses follow Samson from the Spirit coming on him, to the foxes and the jawbone, the shaving of his seven locks, and the house that fell on the Philistines.",
            1,
        ),
        person(
            "who-job", "Job", [], ["Eliphaz", "Bildad"],
            "Job, the man of Uz who lost everything yet trusted God. Not Eliphaz, Bildad or Zophar.",
            [
                ("Job", 1, 3, "He had seven thousand sheep, three thousand camels, and was the greatest of all the men of the east."),
                ("Job", 1, 12, "The LORD told Satan that all he had was in his power, only upon himself he must not put forth his hand."),
                ("Job", 2, 9, "His wife asked whether he still retained his integrity and told him to curse God and die."),
                ("Job", 2, 11, "Three friends came from their own places to mourn with him and to comfort him."),
                ("Job", 1, 21, "He said that naked he came out of his mother's womb and naked he would return, for the LORD gave and the LORD hath taken away."),
            ],
            "These verses show Job's great wealth, the limit set on Satan, his wife's advice, his three friends, and his answer that the LORD gave and the LORD hath taken away.",
            2,
        ),
        person(
            "who-noah", "Noah", [], ["Abraham", "Enoch"],
            "Noah, who built the ark before the flood. Not Abraham.",
            [
                ("Genesis", 6, 9, "He was a just man, perfect in his generations, who walked with God."),
                ("Genesis", 5, 32, "At five hundred years old he fathered Shem, Ham and Japheth."),
                ("Genesis", 6, 14, "He was told to make an ark of gopher wood and pitch it within and without."),
                ("Genesis", 7, 12, "The rain was upon the earth forty days and forty nights."),
                ("Genesis", 8, 11, "A dove came back to him with an olive leaf in her mouth, so he knew the waters were abated."),
            ],
            "These verses show Noah, a just man who walked with God, his three sons, the ark of gopher wood, the forty days of rain, and the dove with the olive leaf.",
            1,
        ),
        person(
            "who-joshua", "Joshua", [], ["Moses", "Caleb"],
            "Joshua the son of Nun, who led Israel into the promised land after Moses. Not Moses, and not Caleb.",
            [
                ("Joshua", 1, 9, "He was told to be strong and of a good courage, and not to be afraid, for the LORD would be with him wherever he went."),
                ("Joshua", 24, 15, "He told the people to choose whom they would serve, but as for him and his house, they would serve the LORD."),
                ("Joshua", 3, 17, "The priests bearing the ark stood firm on dry ground in the midst of Jordan while all the Israelites passed over."),
                ("Joshua", 6, 20, "When the people shouted at the sound of the trumpets, the wall of the city fell down flat."),
                ("Joshua", 10, 12, "In the sight of Israel he said, Sun, stand thou still upon Gibeon."),
            ],
            "These verses follow Joshua from the charge to be strong and of a good courage to the crossing of Jordan, the falling wall, the sun standing still, and his choice to serve the LORD.",
            2,
        ),
        person(
            "who-rahab", "Rahab", ["Rahab the harlot"], ["Jael", "Ruth"],
            "Rahab, the woman of Jericho who hid the spies. Not Jael and not Ruth.",
            [
                ("Joshua", 2, 4, "She took two men and hid them, and said that men had come to her but she did not know where they were from."),
                ("Joshua", 2, 6, "She brought them up to the roof and hid them with the stalks of flax."),
                ("Joshua", 2, 12, "She asked them to swear by the LORD to show kindness to her father's house, since she had shown them kindness."),
                ("Joshua", 2, 18, "She was to bind a line of scarlet thread in the window she had let them down by."),
                ("Joshua", 6, 25, "She and her father's household were saved alive because she hid the messengers sent to spy out Jericho."),
            ],
            "These verses show Rahab hiding the spies on her roof, asking for kindness for her father's house, binding the scarlet thread in her window, and being saved alive when Jericho fell.",
            3,
        ),
        person(
            "who-nehemiah", "Nehemiah", [], ["Ezra", "Artaxerxes"],
            "Nehemiah, the king's cupbearer who rebuilt the wall of Jerusalem. Not Ezra.",
            [
                ("Nehemiah", 1, 11, "He said that he was the king's cupbearer."),
                ("Nehemiah", 2, 5, "He asked the king to send him to the city of his fathers' sepulchres, that he might build it."),
                ("Nehemiah", 2, 12, "He arose in the night with a few men and told no one what his God had put in his heart."),
                ("Nehemiah", 4, 17, "Those who built worked with one hand and held a weapon in the other."),
                ("Nehemiah", 6, 15, "The wall was finished in fifty and two days."),
            ],
            "These verses follow Nehemiah, the king's cupbearer, from his request to build the city of his fathers to the wall finished in fifty and two days.",
            3,
        ),
        person(
            "who-jonathan", "Jonathan", [], ["David", "Saul"],
            "Jonathan, the son of King Saul and friend of David. Not Saul, and not David.",
            [
                ("1 Samuel", 14, 6, "He told his armourbearer that the LORD could save by many or by few, and said they should go over to the garrison of the uncircumcised."),
                ("1 Samuel", 14, 45, "The people rescued him from death, saying he had wrought this great salvation in Israel."),
                ("1 Samuel", 18, 4, "He stripped himself of his robe and gave it, with his sword, bow and girdle, to a friend."),
                ("1 Samuel", 19, 2, "He was the king's son, and he warned David that his father was seeking to kill him."),
                ("2 Samuel", 1, 26, "David lamented him as his brother, whose love was wonderful, passing the love of women."),
            ],
            "These verses follow Jonathan from his daring attack on the garrison to his gift of a robe to David, his warning that Saul sought David's life, and David's lament for him.",
            3,
        ),
    ]


# Difficulty for the John people, and clue orders fixed here so clue 1 is subtle.
JOHN_DIFFICULTY = {
    "who-jhn-nicodemus": 2,
    "who-jhn-woman-of-samaria": 2,
    "who-jhn-man-born-blind": 2,
    "who-jhn-lazarus": 2,
    "who-jhn-martha": 2,
    "who-jhn-mary-bethany": 3,
    "who-jhn-thomas": 1,
    "who-jhn-nathanael": 3,
    "who-jhn-judas": 1,
    "who-jhn-pilate": 1,
    "who-jhn-baptist": 2,
    "who-jhn-mary-magdalene": 2,
}
# New order as indexes into the existing clue list. Judas first clue named the
# betrayal and Mary of Bethany's first clue named the anointing, so both move.
JOHN_CLUE_ORDER = {
    "who-jhn-judas": [4, 1, 2, 3, 0],
    "who-jhn-mary-bethany": [4, 1, 0, 3, 2],
}


def adjust_john_items(items: list[dict]) -> None:
    for entry in items:
        if entry["id"] in JOHN_CLUE_ORDER:
            order = JOHN_CLUE_ORDER[entry["id"]]
            entry["clues"] = [entry["clues"][index] for index in order]
        if entry["id"] in JOHN_DIFFICULTY:
            entry["difficulty"] = JOHN_DIFFICULTY[entry["id"]]


def build() -> dict:
    verses = parse_kjv_markdown(SOURCE)
    items = [
        item(
            verses,
            item_id="who-joseph-son-of-jacob",
            identity="Joseph son of Jacob",
            aliases=["Joseph"],
            rejected=["Joseph of Arimathea", "Joseph the husband of Mary"],
            disambiguation="Joseph son of Jacob, later set over Egypt. Not Joseph of Arimathea, and not Joseph the husband of Mary.",
            clues=[
                clue(verses, "Genesis", 37, 3, "His father loved him more than all his other children because he was the son of his old age."),
                clue(verses, "Genesis", 37, 28, "Merchants lifted him out of a pit and sold him for twenty pieces of silver, and he was taken to Egypt."),
                clue(verses, "Genesis", 40, 8, "He told dreamers that interpretations belong to God, and he asked them to tell him their dreams."),
                clue(verses, "Genesis", 41, 41, "Pharaoh set him over all the land of Egypt."),
                clue(verses, "Genesis", 45, 4, "He told his brothers that he was the one they had sold into Egypt."),
            ],
            difficulty=2,
            teaching="These verses follow Joseph from the coat of many colours his father gave him to Pharaoh setting him over Egypt, and to Joseph telling his brothers they sold him there.",
        ),
        item(
            verses,
            item_id="who-moses",
            identity="Moses",
            aliases=[],
            rejected=["Pharaoh"],
            disambiguation="Moses, drawn out of the water and sent to Pharaoh.",
            clues=[
                clue(verses, "Exodus", 4, 10, "He told the LORD he was not eloquent, but slow of speech and of a slow tongue."),
                clue(verses, "Exodus", 2, 3, "As a child he was laid in an ark of bulrushes among the flags by a river."),
                clue(verses, "Exodus", 2, 10, "Pharaoh's daughter raised him as her son because she had drawn him out of the water."),
                clue(verses, "Exodus", 3, 10, "God sent him to Pharaoh to bring the children of Israel out of Egypt."),
                clue(verses, "Exodus", 14, 21, "He stretched out his hand over the sea, and the waters were divided."),
            ],
            difficulty=1,
            teaching="These verses name Moses as the child drawn out of the water and the one God sent to Pharaoh, who stretched out his hand over the sea.",
        ),
        item(
            verses,
            item_id="who-david",
            identity="David",
            aliases=[],
            rejected=["Jesse", "Samuel"],
            disambiguation="David, Jesse's youngest son, later anointed king over Israel.",
            clues=[
                clue(verses, "1 Samuel", 16, 11, "He was Jesse's youngest son, and he was keeping the sheep."),
                clue(verses, "1 Samuel", 16, 13, "Samuel anointed him with oil from a horn while his brothers watched."),
                clue(verses, "1 Samuel", 17, 49, "A stone from his sling struck a Philistine in the forehead."),
                clue(verses, "1 Samuel", 17, 50, "He defeated that Philistine with a sling and a stone, and there was no sword in his hand."),
                clue(verses, "2 Samuel", 5, 3, "At Hebron the elders anointed him king over Israel."),
            ],
            difficulty=1,
            teaching="These verses follow David, Jesse's youngest son, from keeping the sheep to the stone that struck the Philistine and the day he was anointed king over Israel.",
        ),
        item(
            verses,
            item_id="who-ruth",
            identity="Ruth",
            aliases=["Ruth the Moabitess"],
            rejected=["Naomi", "Orpah", "Boaz"],
            disambiguation="Ruth the Moabitess, who stayed with Naomi and married Boaz.",
            clues=[
                clue(verses, "Ruth", 2, 2, "She asked Naomi if she could glean ears of corn in the field."),
                clue(verses, "Ruth", 1, 22, "She was a woman of Moab, and she returned with her mother-in-law to Bethlehem at barley harvest."),
                clue(verses, "Ruth", 3, 9, "She asked a near kinsman to spread his skirt over her."),
                clue(verses, "Ruth", 1, 16, "She told Naomi that Naomi's people would be her people, and Naomi's God her God."),
                clue(verses, "Ruth", 4, 13, "Boaz took her as his wife, and she bore a son."),
            ],
            difficulty=2,
            teaching="These verses follow Ruth the Moabitess as she stays with Naomi, asks a near kinsman to spread his skirt over her, and bears Boaz a son.",
        ),
        item(
            verses,
            item_id="who-mary-mother-of-jesus",
            identity="Mary the mother of Jesus",
            aliases=["Mary mother of Jesus"],
            rejected=["Mary", "Mary Magdalene"],
            disambiguation="Mary the mother of Jesus. The name Mary alone is not enough, and Mary Magdalene is a different person.",
            clues=[
                clue(verses, "Luke", 1, 27, "She was a virgin espoused to a man named Joseph, of the house of David."),
                clue(verses, "Luke", 1, 30, "An angel told her not to be afraid, because she had found favour with God."),
                clue(verses, "Luke", 2, 7, "She wrapped her firstborn son in swaddling clothes and laid him in a manger, because there was no room in the inn."),
                clue(verses, "Matthew", 1, 16, "A genealogy says Jesus, who is called Christ, was born of her."),
                clue(verses, "Luke", 1, 31, "She was told she would conceive and bring forth a son, and call him Jesus."),
            ],
            difficulty=1,
            teaching="These verses say Mary, a virgin espoused to Joseph, was told she would bring forth a son named Jesus, and that her firstborn was laid in a manger.",
        ),
        item(
            verses,
            item_id="who-paul",
            identity="Paul",
            aliases=["Saul", "Saul of Tarsus"],
            rejected=["Gamaliel", "Ananias"],
            disambiguation="Paul, also called Saul, from Tarsus. Gamaliel was his teacher, not this person.",
            clues=[
                clue(verses, "Acts", 8, 3, "He made havock of the church, entering into every house and committing men and women to prison."),
                clue(verses, "Acts", 9, 3, "As he neared Damascus, a light from heaven suddenly shone around him."),
                clue(verses, "Acts", 9, 15, "The Lord called him a chosen vessel to bear his name before the Gentiles and kings."),
                clue(verses, "Acts", 22, 3, "He said he was a Jew, born in Tarsus, and brought up at the feet of Gamaliel."),
                clue(verses, "Acts", 13, 9, "One sentence in the account gives him two names."),
            ],
            difficulty=1,
            teaching="These verses follow Saul, also called Paul, from making havock of the church to the light near Damascus, the Lord's call to bear his name before the Gentiles, and the sentence that gives him both names.",
        ),
        item(
            verses,
            item_id="who-jonah-withdrawn",
            identity="Jonah",
            aliases=[],
            rejected=["Nineveh"],
            disambiguation="Jonah. This item is withdrawn and is not dealt.",
            withdrawn=True,
            withdrawn_reason="Withdrawn before publication so an unpublished identity is never dealt in this practice set.",
            clues=[
                clue(verses, "Jonah", 1, 3, "He paid the fare at Joppa and boarded a ship to flee to Tarshish from the presence of the LORD."),
                clue(verses, "Jonah", 1, 17, "A great fish swallowed him, and he was in its belly three days and three nights."),
                clue(verses, "Jonah", 2, 1, "He prayed to the LORD from the fish's belly."),
                clue(verses, "Jonah", 3, 4, "He cried that in forty days Nineveh would be overthrown."),
                clue(verses, "Jonah", 4, 1, "When the city was spared, it displeased him and he was very angry."),
            ],
            difficulty=2,
        ),
    ]
    from john_gospel import who_am_i_items  # noqa: E402

    john_items = who_am_i_items(verses)
    adjust_john_items(john_items)
    items.extend(old_testament_items(verses))
    items.extend(john_items)
    return {
        "packId": "who-am-i-starter",
        "revision": 1,
        "gameId": "g03-who-am-i",
        "engine": "clues",
        "ruleVersion": 1,
        "translationId": "kjv-pce-source-v1",
        "editionLabel": "King James Bible, Pure Cambridge Edition (supplied source)",
        "rightsStatus": "public-domain",
        "language": "en",
        "offline": True,
        "practiceOnly": True,
        "independentReview": False,
        "portraits": False,
        "reviewedBy": "local-engineering-pack",
        "reviewedAt": "2026-11-22",
        "scoring": {"byCluesRevealed": [100, 80, 60, 40, 20], "incorrect": 0, "maxGuesses": 3},
        "items": items,
    }


def main() -> None:
    pack = finalize(build())
    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    OUTPUT.write_text(json.dumps(pack, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    print(f"wrote {OUTPUT} ({len(pack['items'])} items)")


if __name__ == "__main__":
    main()
