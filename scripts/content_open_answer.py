"""Open-answer content: Explain It Simply, Teach the Confused Scholar, Bible Analogy Challenge, Retell the Story.

Every item is multiple choice or ordering, so it scores offline. Each one is also marked `reflect`,
so a typed answer can be compared online against the supplied verses.
Wording of options, claims, scenes and steps is original. Quotations come only from the KJV source.
"""

from __future__ import annotations

from pack_items import (
    choose_item,
    cite_ref,
    forbid,
    no_duplicates,
    order_item,
    require_spread,
)


def _evidence(verses: dict, refs: list[str]) -> list[dict]:
    return [cite_ref(verses, ref) for ref in refs]


# id, passage, summary options (first is faithful), note, evidence refs, difficulty
EXPLAIN = [
    ("explain-creation", "Genesis 1:1",
     ["At the very beginning, God made the sky and the earth.",
      "God finished his work and rested on the seventh day.",
      "God planted a garden in Eden and placed the man in it.",
      "The sky and the earth were already there before God shaped them."],
     "Genesis 1:1 says that in the beginning God created the heaven and the earth. Resting and the garden belong to Genesis 2.",
     ["Genesis 1:1"], 1),
    ("explain-shepherd", "Psalm 23:1-3",
     ["The Lord cares for the writer like a shepherd, so he lacks nothing and is given rest and renewal.",
      "The writer walks through deep darkness and is afraid of nothing.",
      "A shepherd boy trusted the Lord to help him against a giant.",
      "The writer asks the Lord to wash away his sin and make him clean."],
     "Psalm 23:1-3 says the Lord is the shepherd who leads, gives rest and restores the soul. The dark valley comes in verse 4.",
     ["Psalm 23:1", "Psalm 23:2", "Psalm 23:3"], 1),
    ("explain-soft-answer", "Proverbs 15:1",
     ["A gentle reply calms anger, but harsh words make it flare up.",
      "Harsh words are the quickest way to end an argument.",
      "A wise person never speaks when someone else is angry.",
      "A cheerful heart does as much good as a medicine."],
     "Proverbs 15:1 contrasts a soft answer, which turns away wrath, with grievous words, which stir up anger.",
     ["Proverbs 15:1"], 1),
    ("explain-world-loved", "John 3:16-17",
     ["God loved the world so much that he sent his Son to save it, not to condemn it.",
      "God sent his Son mainly to condemn the world for its sins.",
      "Only people who keep every law perfectly will have everlasting life.",
      "A teacher told a ruler that he must be born again."],
     "John 3:16-17 says God gave his Son so that the world might be saved, and that he did not send him to condemn it.",
     ["John 3:16", "John 3:17"], 2),
    ("explain-ruth-loyalty", "Ruth 1:16-17",
     ["Ruth promised to stay with Naomi for life, sharing her people and her God.",
      "Ruth told Naomi to go home while she herself went back to Moab.",
      "Ruth asked leave to gather grain in a field owned by a relative.",
      "Naomi asked everyone to call her bitter because of her sorrow."],
     "Ruth 1:16-17 records Ruth's promise to go where Naomi goes and to be buried where she is buried. The request to be called Mara is in Ruth 1:20.",
     ["Ruth 1:16", "Ruth 1:17"], 2),
    ("explain-micah-require", "Micah 6:8",
     ["God has already shown people what is good: act fairly, love kindness and live humbly with him.",
      "God asks for thousands of animal offerings to make up for wrongs.",
      "Only a prophet can tell people what God wants each time.",
      "God wants people to prove their goodness with great public acts."],
     "Micah 6:8 says what the LORD requires is to do justly, love mercy and walk humbly. The offerings are the questions asked in Micah 6:6-7.",
     ["Micah 6:8"], 2),
    ("explain-two-better", "Ecclesiastes 4:9-10",
     ["Two people do better than one, because a companion can help you up when you fall.",
      "One person alone can get more done than two working together.",
      "A person who falls should wait quietly until help comes from above.",
      "A rope of three strands is hard to break."],
     "Ecclesiastes 4:9-10 says two are better than one and that one will lift up his fellow. The threefold cord is in verse 12.",
     ["Ecclesiastes 4:9", "Ecclesiastes 4:10"], 2),
    ("explain-no-worry", "Philippians 4:6-7",
     ["Do not worry; bring everything to God in prayer, and his peace will guard your heart and mind.",
      "Worry is a sin that stops every prayer from being heard.",
      "Prayer only works once all your doubts are gone.",
      "Be glad in the Lord whatever happens."],
     "Philippians 4:6-7 says to be careful for nothing, to make requests known to God, and that his peace will keep hearts and minds. Rejoicing is in verse 4.",
     ["Philippians 4:6", "Philippians 4:7"], 2),
    ("explain-renewed-strength", "Isaiah 40:30-31",
     ["Even strong young people grow tired, but those who wait on the LORD get new strength.",
      "Those who trust the LORD will never feel tired at all.",
      "Only older people have the patience to wait on the LORD.",
      "The LORD himself never grows tired and has endless understanding."],
     "Isaiah 40:30-31 says youths faint and fall, but those who wait upon the LORD renew their strength. The LORD's own tirelessness is in verse 28.",
     ["Isaiah 40:30", "Isaiah 40:31"], 2),
    ("explain-overcome-evil", "Romans 12:20-21",
     ["Do not let evil beat you; answer it with good, even by feeding a hungry enemy.",
      "Feed an enemy only after he says sorry for what he did.",
      "Pay back each wrong in kind so that people learn respect.",
      "Keep well away from enemies so that evil cannot reach you."],
     "Romans 12:20-21 says to feed a hungry enemy and to overcome evil with good rather than be overcome by it.",
     ["Romans 12:20", "Romans 12:21"], 3),
    ("explain-slow-to-anger", "James 1:19-20",
     ["Listen more than you speak and be slow to anger, because human anger does not produce God's kind of righteousness.",
      "Speak up quickly whenever something is wrong, and use anger to fix it.",
      "Anger is always a sin, even when it is aimed at an injustice.",
      "Do what the word says and do not only listen to it."],
     "James 1:19-20 says to be swift to hear, slow to speak and slow to wrath, for the wrath of man does not work God's righteousness. Doing the word is verse 22.",
     ["James 1:19", "James 1:20"], 3),
    ("explain-treasure", "Matthew 6:19-21",
     ["Do not pile up wealth that can rot or be stolen; store up lasting treasure with God, because your heart follows your treasure.",
      "Owning money or goods at all is wrong for a follower of Jesus.",
      "Wealth is safe on earth if it is locked in a strong house.",
      "No one can serve both God and money."],
     "Matthew 6:19-21 contrasts treasure on earth with treasure in heaven and says the heart goes where the treasure is. Serving two masters is in verse 24.",
     ["Matthew 6:19", "Matthew 6:20", "Matthew 6:21"], 3),
]


# id, claim, reference, options (first is correct), note, evidence refs, difficulty
SCHOLAR = [
    ("scholar-jonah-days",
     "Jonah spent seven days inside the great fish.", "Jonah 1:17",
     ["Jonah was in the belly of the fish three days and three nights.",
      "Jonah was in the belly of the fish one day and one night.",
      "Jonah was in the belly of the fish forty days and forty nights.",
      "Jonah was in the belly of the fish twelve hours."],
     "Thank you for the careful note. Jonah 1:17 gives three days and three nights, and the forty days belong to the warning given to Nineveh.",
     ["Jonah 1:17"], 1),
    ("scholar-daniel-den",
     "King Darius had Daniel thrown into a fiery furnace.", "Daniel 6:16",
     ["Daniel was cast into the den of lions.",
      "Daniel was lowered into an empty pit.",
      "Daniel was locked in the royal prison.",
      "Daniel was sent away to a distant province."],
     "Thank you for checking. Daniel 6:16 says Daniel was cast into the den of lions. The furnace belongs to the account of the three friends in another chapter.",
     ["Daniel 6:16"], 1),
    ("scholar-flood-rain",
     "The rain in Noah's day fell for a hundred and fifty days.", "Genesis 7:12",
     ["The rain was upon the earth forty days and forty nights.",
      "The rain was upon the earth seven days and seven nights.",
      "The rain was upon the earth three days and three nights.",
      "The rain was upon the earth for a whole year."],
     "Thanks for raising this; the numbers are easy to blend. Genesis 7:12 gives forty days and forty nights of rain, while the hundred and fifty days in Genesis 7:24 are for how long the waters prevailed.",
     ["Genesis 7:12", "Genesis 7:24"], 1),
    ("scholar-loaves",
     "Before the crowd was fed, the disciples said they had only seven loaves and a few small fish.", "Matthew 14:17",
     ["The disciples said they had five loaves and two fishes.",
      "The disciples said they had two loaves and five fishes.",
      "The disciples said they had five loaves and five fishes.",
      "The disciples said they had twelve loaves and two fishes."],
     "Thank you for the note. Matthew 14:17 gives five loaves and two fishes. Seven loaves belong to the other feeding in Matthew 15.",
     ["Matthew 14:17"], 2),
    ("scholar-joseph-silver",
     "Joseph's brothers sold him to traders for thirty pieces of silver.", "Genesis 37:28",
     ["Joseph was sold to the Ishmeelites for twenty pieces of silver.",
      "Joseph was sold to the Ishmeelites for ten pieces of silver.",
      "Joseph was sold to the Ishmeelites for fifty pieces of silver.",
      "Joseph was sold to the Ishmeelites for a hundred pieces of silver."],
     "Thanks for the note, and the figure is a common mix-up. Genesis 37:28 says twenty pieces of silver.",
     ["Genesis 37:28"], 2),
    ("scholar-sinai",
     "The LORD called Moses up to the top of Mount Nebo to give the law.", "Exodus 19:20",
     ["The LORD came down on Mount Sinai and called Moses up to its top.",
      "The LORD came down on Mount Carmel and called Moses up to its top.",
      "The LORD came down on Mount Ararat and called Moses up to its top.",
      "The LORD came down on Mount Zion and called Moses up to its top."],
     "Thank you for checking the place. Exodus 19:20 names Mount Sinai for this moment.",
     ["Exodus 19:20"], 2),
    ("scholar-exodus-finder",
     "Pharaoh himself found the baby Moses in the river.", "Exodus 2:5",
     ["Pharaoh's daughter saw the ark among the flags and sent her maid to fetch it.",
      "An Egyptian taskmaster saw the ark among the flags and sent a servant to fetch it.",
      "The child's sister saw the ark among the flags and drew it out herself.",
      "The midwives who refused Pharaoh's order drew the ark out of the river."],
     "Thanks for the careful note. Exodus 2:5 says the daughter of Pharaoh came down to wash and found the ark.",
     ["Exodus 2:5", "Exodus 2:6"], 2),
    ("scholar-damascus",
     "Saul saw a bright light from heaven as he came near Jerusalem.", "Acts 9:3",
     ["Saul saw a light from heaven as he came near Damascus.",
      "Saul saw a light from heaven as he came near Antioch.",
      "Saul saw a light from heaven as he came near Tarsus.",
      "Saul saw a light from heaven as he came near Joppa."],
     "Thank you for the note. Acts 9:3 puts the light near Damascus.",
     ["Acts 9:3"], 2),
    ("scholar-goliath-home",
     "The Philistine champion Goliath came from the city of Gaza.", "1 Samuel 17:4",
     ["The champion was Goliath of Gath, and he was six cubits and a span tall.",
      "The champion was Goliath of Ashdod, and he was six cubits and a span tall.",
      "The champion was Goliath of Ekron, and he was six cubits and a span tall.",
      "The champion was Goliath of Ashkelon, and he was six cubits and a span tall."],
     "Thanks for raising this; the Philistine cities are easy to mix up. 1 Samuel 17:4 says Goliath was of Gath.",
     ["1 Samuel 17:4"], 3),
    ("scholar-naaman-washing",
     "Naaman washed himself three times in the river Abana and was made clean.", "2 Kings 5:14",
     ["Naaman dipped himself seven times in the Jordan.",
      "Naaman dipped himself seven times in the river Pharpar.",
      "Naaman dipped himself three times in the Jordan.",
      "Naaman dipped himself once in the river Pharpar."],
     "Thank you for the note. 2 Kings 5:14 says he dipped seven times in Jordan. Abana and Pharpar are the rivers he preferred in 2 Kings 5:12.",
     ["2 Kings 5:12", "2 Kings 5:14"], 3),
    ("scholar-jericho-seventh",
     "The people marched around Jericho seven times on the third day.", "Joshua 6:15",
     ["On the seventh day they went around the city seven times.",
      "On the seventh day they went around the city only once.",
      "On the seventh day they went around the city twelve times.",
      "On the sixth day they went around the city seven times."],
     "Thank you for checking. Joshua 6:15 says the seven circuits were made on the seventh day, after one circuit a day for six days in Joshua 6:3.",
     ["Joshua 6:3", "Joshua 6:15"], 3),
    ("scholar-baal-prophets",
     "Elijah called for seven thousand prophets of Baal to meet him on Mount Carmel.", "1 Kings 18:19",
     ["Elijah called for four hundred and fifty prophets of Baal.",
      "Elijah called for four hundred prophets of Baal.",
      "Elijah called for eight hundred and fifty prophets of Baal.",
      "Elijah called for fifty prophets of Baal."],
     "Thanks for the careful note. 1 Kings 18:19 names four hundred and fifty prophets of Baal. The four hundred are the prophets of the groves, listed with them.",
     ["1 Kings 18:19"], 3),
]


# id, scene, options (first is the intended match), names kept out of the scene, note reference, evidence refs, difficulty
ANALOGY = [
    ("analogy-years-later",
     "Years ago, Marcus's cousins left him stranded in a foreign city, and he had to build a new life there. "
     "Now he runs the office where they come for help, and he tells them to stop blaming themselves because it all led somewhere good.",
     ["Joseph and his brothers", "David and Absalom", "Jonah and the people of Nineveh", "Ruth and Naomi"],
     ["Joseph", "brothers", "Egypt"], "Genesis 45:4-5",
     ["Genesis 45:4", "Genesis 45:5"], 2),
    ("analogy-quiet-prayer",
     "Priya has hoped for a child for years and goes to the clinic prayer room, whispering without a sound. "
     "The night guard thinks she is unwell and scolds her, but when she explains he wishes her well.",
     ["Hannah praying at the house of the LORD", "Sarah laughing at the promise of a son",
      "Elizabeth and the promise of John", "Rachel asking for children"],
     ["Hannah", "Eli", "Samuel"], "1 Samuel 1:13-17",
     ["1 Samuel 1:13", "1 Samuel 1:15", "1 Samuel 1:17"], 3),
    ("analogy-office-door",
     "Lena learns that the head of her whole company has approved a plan that will close her friends' workshop. "
     "Nobody may enter his office unless called, but she asks her friends to stand with her and goes in anyway, saying that if she loses her job, she loses it.",
     ["Esther before the king", "Nathan confronting David", "Moses and the burning bush", "Daniel in the lions' den"],
     ["Esther", "Mordecai", "Haman", "Ahasuerus"], "Esther 4:16 and 5:1-2",
     ["Esther 4:16", "Esther 5:1", "Esther 5:2"], 2),
    ("analogy-bus-home",
     "Dev spent all his savings far from home and now rides the bus back, rehearsing an apology the whole way. "
     "Before he reaches the corner, his dad spots him and runs down the road to hug him.",
     ["The lost son and his father", "Naomi's return to Bethlehem", "Noah's dove coming back to the ark", "Jacob returning to the land of Canaan"],
     ["father", "son", "prodigal"], "Luke 15:18-20",
     ["Luke 15:18", "Luke 15:19", "Luke 15:20"], 1),
    ("analogy-shared-snack",
     "At a huge outdoor fair the food stalls run out, and thousands of people are still waiting. "
     "A small girl offers her packed snack, and somehow everyone eats until full, with twelve bags of leftovers collected afterwards.",
     ["Jesus feeds the five thousand", "The widow of Zarephath and her flour and oil", "Gideon and the three hundred", "Manna in the wilderness"],
     ["Jesus", "Andrew", "disciples", "loaves", "fishes", "lad"], "John 6:9-13",
     ["John 6:9", "John 6:10", "John 6:11", "John 6:12", "John 6:13"], 1),
    ("analogy-wise-mayor",
     "Tomas has just been chosen to lead a town council far bigger than he feels ready for. "
     "Told he may ask for anything at all, he asks for the sense to serve everyone fairly, and not for money or fame.",
     ["Solomon asking for wisdom", "Moses choosing judges on Jethro's advice", "Joseph storing grain for Pharaoh", "Nehemiah asking the king for leave"],
     ["Solomon", "David", "Gibeon"], "1 Kings 3:7-12",
     ["1 Kings 3:7", "1 Kings 3:9", "1 Kings 3:12"], 2),
    ("analogy-helper-cleaner",
     "Aisha is a new cleaner in a wealthy owner's house and has no say in anything. "
     "She quietly mentions a clinic across town that could help her sick employer, who later nearly refuses its plain advice before finally following it.",
     ["The captive girl and the sick commander", "Rahab and the two spies", "Abigail bringing food to David", "Jochebed hiding her baby"],
     ["Naaman", "Elisha", "Syria", "leprosy", "maid"], "2 Kings 5:2-3 and 5:14",
     ["2 Kings 5:2", "2 Kings 5:3", "2 Kings 5:14"], 3),
    ("analogy-lost-bead",
     "Mei has lost one bead from a necklace of ten that her grandmother left her. "
     "She turns on every light and sweeps the whole flat, and when she finds it behind the radiator she invites the neighbours round for tea.",
     ["The woman and her lost coin", "The widow giving two mites", "Joseph's silver cup in Benjamin's sack", "Judas and the thirty pieces of silver"],
     ["coin", "piece", "silver", "candle"], "Luke 15:8-9",
     ["Luke 15:8", "Luke 15:9"], 1),
    ("analogy-wrong-bus",
     "Sam's boss tells him to deliver a hard warning to a town he cannot stand. "
     "Sam buys a ticket to the opposite end of the country and sleeps for most of the journey.",
     ["Jonah running from Nineveh", "Moses making excuses at the burning bush", "Gideon threshing wheat in hiding", "Elijah fleeing from Jezebel"],
     ["Jonah", "Nineveh", "Tarshish", "ship"], "Jonah 1:2-3",
     ["Jonah 1:2", "Jonah 1:3"], 1),
    ("analogy-open-window",
     "A new school rule says that for thirty days students may bring requests only to the principal. "
     "Jun keeps praying by his open window three times a day, as he always has, even though others can see him.",
     ["Daniel praying at his open window", "Peter and John told to stop speaking", "Paul and Silas singing in prison", "Elijah at the brook Cherith"],
     ["Daniel", "Darius", "lions"], "Daniel 6:9-10",
     ["Daniel 6:9", "Daniel 6:10"], 3),
    ("analogy-staying-put",
     "After her husband dies, Mrs. Okoye tells her daughter-in-law to go back to her own family and be happy. "
     "The younger woman answers that wherever Mrs. Okoye goes she will go, and wherever she lives she will live.",
     ["Ruth staying with Naomi", "Jonathan's covenant with David", "Abraham leaving his homeland", "Rebekah leaving home with Abraham's servant"],
     ["Ruth", "Naomi", "Moab", "Orpah"], "Ruth 1:16-17",
     ["Ruth 1:16", "Ruth 1:17"], 2),
    ("analogy-borrowed-gear",
     "Before facing the county tennis champion, ten-year-old Bea is lent a huge racket and a heavy jacket by the coach. "
     "She tries them, says she cannot play in what she has never tried, and walks out with her own small racket.",
     ["David facing Goliath", "Gideon and the three hundred", "Samson and the lion", "Elijah on Mount Carmel"],
     ["David", "Goliath", "Saul", "armour", "stones", "sling"], "1 Samuel 17:38-40",
     ["1 Samuel 17:38", "1 Samuel 17:39", "1 Samuel 17:40"], 2),
]


# id, chapter label, steps, note, evidence refs (one per step, same order), difficulty
RETELL = [
    ("retell-ruth-1", "Ruth 1",
     ["A famine sent a family from Bethlehem to live in the country of Moab.",
      "Naomi's husband died and left her with two sons.",
      "Both sons died as well, and Naomi was left alone.",
      "Orpah kissed her mother-in-law goodbye, but Ruth held on to her.",
      "The two women reached Bethlehem and the whole city was stirred."],
     "The chapter tells these in the order of Ruth 1:1, 1:3, 1:5, 1:14 and 1:19.",
     ["Ruth 1:1", "Ruth 1:3", "Ruth 1:5", "Ruth 1:14", "Ruth 1:19"], 1),
    ("retell-jonah", "Jonah 1 to 3",
     ["The LORD told Jonah to go to Nineveh and cry against it.",
      "Jonah paid his fare and boarded a ship bound for Tarshish.",
      "The sailors threw Jonah into the sea and the storm stopped.",
      "A great fish swallowed Jonah, and he stayed in it three days and three nights.",
      "The people of Nineveh believed God and put on sackcloth."],
     "The story runs through Jonah 1:2, 1:3, 1:15, 1:17 and 3:5.",
     ["Jonah 1:2", "Jonah 1:3", "Jonah 1:15", "Jonah 1:17", "Jonah 3:5"], 2),
    ("retell-moriah", "Genesis 22",
     ["God told Abraham to take Isaac to a mountain in the land of Moriah.",
      "Abraham rose early, saddled his donkey and split the wood.",
      "Isaac asked where the lamb for the offering was.",
      "An angel called out to Abraham from heaven.",
      "Abraham saw a ram caught in a thicket by its horns."],
     "Genesis 22 tells these at verses 2, 3, 7, 11 and 13.",
     ["Genesis 22:2", "Genesis 22:3", "Genesis 22:7", "Genesis 22:11", "Genesis 22:13"], 2),
    ("retell-baby-moses", "Exodus 2",
     ["A mother hid her baby son for three months.",
      "She put the child in an ark of bulrushes among the reeds by the river.",
      "Pharaoh's daughter came to wash and saw the ark.",
      "The child grew, and the princess named him Moses.",
      "Moses ran from Pharaoh and settled in the land of Midian."],
     "Exodus 2 tells these at verses 2, 3, 5, 10 and 15.",
     ["Exodus 2:2", "Exodus 2:3", "Exodus 2:5", "Exodus 2:10", "Exodus 2:15"], 2),
    ("retell-goliath", "1 Samuel 17",
     ["The Philistine champion defied the armies of Israel and asked for a man to fight him.",
      "Jesse sent David to the camp with parched corn and ten loaves.",
      "David took off Saul's armour because he had not tested it.",
      "David chose five smooth stones from the brook.",
      "A stone from David's sling sank into the champion's forehead."],
     "1 Samuel 17 tells these at verses 10, 17, 39, 40 and 49.",
     ["1 Samuel 17:10", "1 Samuel 17:17", "1 Samuel 17:39", "1 Samuel 17:40", "1 Samuel 17:49"], 2),
    ("retell-lions-den", "Daniel 6",
     ["The officials looked for a fault in Daniel and found none.",
      "King Darius signed the decree.",
      "Daniel went home and prayed at his open window as before.",
      "The king commanded that Daniel be cast into the den of lions.",
      "Daniel was taken up out of the den without a wound."],
     "Daniel 6 tells these at verses 4, 9, 10, 16 and 23.",
     ["Daniel 6:4", "Daniel 6:9", "Daniel 6:10", "Daniel 6:16", "Daniel 6:23"], 3),
    ("retell-lost-son", "Luke 15",
     ["The younger son asked his father for his share of the property.",
      "He travelled to a far country and wasted everything.",
      "He took work feeding swine during a famine.",
      "He came to himself and decided to go back to his father.",
      "His father saw him far off and ran to meet him."],
     "The younger son's story in Luke 15 runs through verses 12, 13, 15, 17 and 20.",
     ["Luke 15:12", "Luke 15:13", "Luke 15:15", "Luke 15:17", "Luke 15:20"], 1),
    ("retell-peter-prison", "Acts 12",
     ["Herod killed James the brother of John with the sword.",
      "Herod put Peter in prison under a heavy guard.",
      "An angel woke Peter, and the chains fell off his hands.",
      "The iron gate to the city opened for them on its own.",
      "A girl named Rhoda came to the gate when Peter knocked."],
     "Acts 12 tells these at verses 2, 4, 7, 10 and 13.",
     ["Acts 12:2", "Acts 12:4", "Acts 12:7", "Acts 12:10", "Acts 12:13"], 3),
    ("retell-samaria-well", "John 4",
     ["Jesus, tired from his journey, sat down by Jacob's well.",
      "A woman of Samaria came to draw water.",
      "Jesus told her that she had had five husbands.",
      "She left her waterpot and went into the city.",
      "Many Samaritans from that city believed because of her words."],
     "John 4 tells these at verses 6, 7, 18, 28 and 39.",
     ["John 4:6", "John 4:7", "John 4:18", "John 4:28", "John 4:39"], 2),
    ("retell-esther-court", "Esther 4 and 5",
     ["Mordecai tore his clothes and put on sackcloth and ashes.",
      "Mordecai warned that she might have come to the kingdom for such a time.",
      "Esther asked the Jews of Shushan to fast for her for three days.",
      "The king held out the golden sceptre to Esther.",
      "Esther invited the king and Haman to a banquet."],
     "Esther 4 and 5 tell these at 4:1, 4:14, 4:16, 5:2 and 5:4.",
     ["Esther 4:1", "Esther 4:14", "Esther 4:16", "Esther 5:2", "Esther 5:4"], 3),
    ("retell-road-to-jericho", "Luke 10",
     ["Robbers stripped a traveller and left him half dead.",
      "A priest saw him and passed by on the other side.",
      "A Levite looked at him and also passed by.",
      "A Samaritan bandaged his wounds with oil and wine.",
      "The Samaritan paid the innkeeper two pence to care for him."],
     "Luke 10 tells these at verses 30, 31, 32, 34 and 35.",
     ["Luke 10:30", "Luke 10:31", "Luke 10:32", "Luke 10:34", "Luke 10:35"], 1),
    ("retell-naaman", "2 Kings 5",
     ["Naaman, a great captain of Syria, was a leper.",
      "A captive girl told her mistress about the prophet in Samaria.",
      "Elisha sent a messenger telling Naaman to wash in the Jordan seven times.",
      "Naaman was angry and went away in a rage.",
      "Naaman dipped himself seven times, and his flesh was made clean."],
     "2 Kings 5 tells these at verses 1, 3, 10, 11 and 14.",
     ["2 Kings 5:1", "2 Kings 5:3", "2 Kings 5:10", "2 Kings 5:11", "2 Kings 5:14"], 3),
]


def _explain(verses: dict) -> list[dict]:
    items = []
    for item_id, passage, options, note, refs, difficulty in EXPLAIN:
        items.append(choose_item(
            item_id,
            f"Read {passage}. Which sentence says the main point in plain words?",
            options, options[0], note, _evidence(verses, refs), difficulty,
            reflect=True, showPassage=True,
        ))
    return items


def _scholar(verses: dict) -> list[dict]:
    items = []
    for item_id, claim, reference, options, note, refs, difficulty in SCHOLAR:
        items.append(choose_item(
            item_id,
            f"A study note says: '{claim}' Which correction does {reference} support?",
            options, options[0], note, _evidence(verses, refs), difficulty,
            reflect=True,
        ))
    return items


def _analogy(verses: dict) -> list[dict]:
    items = []
    for item_id, scene, options, names, reference, refs, difficulty in ANALOGY:
        prompt = f"This scene is made up: {scene} Which reviewed story was it written to match?"
        forbid(item_id, "prompt", prompt, names)
        items.append(choose_item(
            item_id, prompt, options, options[0],
            f"The scene is not scripture. Other comparisons are possible and this is not a doctrine test. "
            f"The match this scene was written for is {reference}.",
            _evidence(verses, refs), difficulty, reflect=True,
        ))
    return items


def _retell(verses: dict) -> list[dict]:
    items = []
    for item_id, chapter, steps, note, refs, difficulty in RETELL:
        if len(refs) != len(steps):
            raise SystemExit(f"{item_id}: one reference per step")
        items.append(order_item(
            item_id,
            f"Put these events from {chapter} in the order the chapter tells them. You may also retell it in your own words.",
            steps, note, _evidence(verses, refs), difficulty, reflect=True,
        ))
    return items


def games(verses: dict) -> list[dict]:
    built = [
        ("explain-it-simply", "Explain It Simply", "choose", 5, "explain", _explain(verses)),
        ("teach-the-scholar", "Teach the Confused Scholar", "choose", 5, "scholar", _scholar(verses)),
        ("bible-analogy", "Bible Analogy Challenge", "choose", 5, "analogy", _analogy(verses)),
        ("retell-the-story", "Retell the Story", "order", 3, "retell", _retell(verses)),
    ]
    result = []
    for game_id, title, kind, round_size, mechanic, items in built:
        no_duplicates(game_id, items)
        require_spread(game_id, items, minimum_books=7)
        result.append({
            "id": game_id,
            "title": title,
            "kind": kind,
            "roundSize": round_size,
            "mechanic": mechanic,
            "items": items,
        })
    return result
