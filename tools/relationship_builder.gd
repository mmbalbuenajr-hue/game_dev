extends SceneTree
## Makes data/town/relations/ (the rules, and a RelationshipProfile for each of the townsfolk) and the recipes friends teach.
## Files that exist are kept (designer edits), unless called with -- force:
## godot --headless --path . --script res://tools/relationship_builder.gd

const DIR := "res://data/town/relations/"
const TRAITS := {
	&"gruff": {"name": "Grumpy", "scale": {&"talk": 0.5, &"company": 0.7, &"protect": 1.3, &"request": 1.2}},
	&"cheerful": {"name": "Cheerful", "scale": {&"talk": 1.5, &"company": 1.5, &"feast": 1.3, &"struck": 0.8}},
	&"proud": {"name": "Proud", "scale": {&"struck": 1.4, &"broken_promise": 1.5, &"gift_loved": 1.2, &"gift_hated": 1.3}},
	&"shy": {"name": "Shy", "scale": {&"company": 0.5, &"feast": 0.5, &"talk": 1.25, &"gift_loved": 1.2}},
	&"greedy": {"name": "Loves money", "scale": {&"trade": 3.0, &"theft": 1.5, &"request": 0.9}},
	&"generous": {"name": "Generous", "scale": {&"supply": 1.5, &"relief": 1.4, &"theft": 0.8}},
	&"curious": {"name": "Curious", "scale": {&"great_hunt": 1.5, &"hunt": 1.5, &"talk": 1.25}},
	&"superstitious": {"name": "Afraid of ghosts", "scale": {&"broken_promise": 1.3, &"gift_hated": 1.4}},
	&"stubborn": {"name": "Stubborn", "scale": {&"struck": 1.2, &"gift_neutral": 0.5, &"quest": 1.2}},
	&"patient": {"name": "Patient", "scale": {&"struck": 0.7, &"broken_promise": 0.6, &"company": 1.3}},
	&"brave": {"name": "Brave", "scale": {&"great_hunt": 1.6, &"hunt": 2.0, &"protect": 0.8}},
	&"gentle": {"name": "Kind", "scale": {&"protect": 1.4, &"relief": 1.3, &"struck": 1.3, &"housing": 1.2}},
	&"hardworking": {"name": "Works hard", "scale": {&"supply": 1.6, &"request": 1.2, &"talk": 0.8}},
	&"gossip": {"name": "Loves to talk", "scale": {&"talk": 1.5, &"drink": 1.5}},
}
const FOLK := {
	&"osric": {"about": "He grows the food for the whole town. A calm man who counts every sack, because he remembers a hungry winter.",
		"wants": "Seeds make him happy, most of all for leeks. So does a warm summer herb, or a young animal for the farm.", "avoids": "Nothing sticky, and no fish.",
		"pace": 1.0, "traits": [&"hardworking", &"patient", &"generous"], "interests": [&"hardworking", &"patient", &"cheerful"],
		"hobby": "talking to my turnips", "fear": "a long winter and an empty store", "food": &"mushroom_pie",
		"loved": [&"leek_seeds", &"sunwort", &"live_calf"], "liked": [&"turnip_seeds", &"barley_seeds", &"clay_jug", &"ale", &"hoe"], "disliked": [&"slime_gel", &"fish_soup", &"mud_carp"], "hated": [&"toxic_silk", &"gloomcap"],
		"stories": ["My father had this work before me, and his father before him. They all had bad backs. I have a very good hoe.", "We came here eleven years ago. Seven carts left our old home. Three arrived. I promised myself: nobody here goes hungry again.", "I had a wife. Her name was Maud. She planted the tree by the wall. I give it water every evening. I tell it about my day.", "The first winter here, we ate the last bread in February. I was the farmer. They all looked at me, and nobody was angry. That was the worst part. So now I count the sacks."],
		"close": ["The first cabbage of the year is yours. Every year!", "A good harvest is worth more than a chest full of silver. You are a good harvest, my friend.", "If I am late one morning, give the tree some water. The one by the wall."],
		"quests": [{"at": 40, "item": &"earthworm", "n": 6, "words": "The soil is tired. I know how it feels. Six fat worms would help it. Can you find me some?", "thanks": "Look at them go! Good. They have more work than I do.", "reward": &"carrot_soup", "reward_n": 2},
			{"at": 60, "item": &"sunwort", "n": 3, "words": "Maud put sunwort over our door every year. I stopped when she died. I think it is time again. Can you bring me three?", "thanks": "...It smells like that summer. Give me a moment, please. Thank you.", "reward": &"mushroom_pie", "reward_n": 2, "points": 4}],
		"benefits": [{"at": 40, "kind": "present"}, {"at": 60, "kind": "discount", "share": 0.15}, {"at": 80, "kind": "rare", "item": &"live_lamb", "n": 1}]},
	&"perrin": {"about": "He fishes alone and speaks little. The lake took his brother, and he still goes out every morning.",
		"wants": "He dreams of the rare fish of the deep water. Strong thread for his fishing line is welcome, too.", "avoids": "No fire, no clubs, nothing from a wolf.",
		"pace": 0.8, "traits": [&"shy", &"patient", &"superstitious"], "interests": [&"patient", &"shy", &"gentle"],
		"hobby": "making little boats from wood", "fear": "the thing that took my brother", "food": &"fish_pie",
		"loved": [&"lantern_koi", &"ghostscale_trout", &"spider_silk"], "liked": [&"earthworm", &"pewter_cup", &"ale", &"wool"], "disliked": [&"boar_meat", &"torch", &"wooden_club"], "hated": [&"old_mossback", &"wolf_pelt"],
		"stories": ["I like the water. It never asks me anything. ...You may ask. A little.", "My grandmother told me about the lady under the lake. She combs her hair when somebody will drown. I have never seen her. I have heard the comb.", "My brother Colin fished with me. One morning, only his boat came back.", "I go out early every morning. That was when he laughed the most. Now you know. Nobody else knows."],
		"close": ["Sit with me by the water one morning. We do not need to talk."],
		"quests": [{"at": 40, "item": &"spider_silk", "n": 3, "words": "My fishing line is old and full of knots. Three rolls of spider silk would make a new one.", "thanks": "Feel that! It is so strong! Thank you.", "reward": &"spit_fish", "reward_n": 3},
			{"at": 60, "item": &"heartwood", "n": 2, "words": "I want to make a small boat, like my brother's, and let it go on the lake. I need two pieces of heartwood.", "thanks": "It went straight out. Like somebody was in it. Thank you.", "reward": &"lantern_koi", "reward_n": 1, "points": 5}],
		"benefits": [{"at": 40, "kind": "present"}, {"at": 60, "kind": "recipe", "recipe": &"friend_ironwood_rod"}, {"at": 80, "kind": "rare", "item": &"ghostscale_trout", "n": 1}]},
	&"godric": {"about": "The blacksmith. He shouts a lot and means it kindly. His fire never goes out.",
		"wants": "Bring him what goes into a fire or onto an anvil. Strange, cold teeth and dark shards interest him most.", "avoids": "No flowers, no feathers, no slime!",
		"pace": 0.9, "traits": [&"gruff", &"proud", &"hardworking"], "interests": [&"hardworking", &"brave", &"gruff"],
		"hobby": "fighting for fun, on feast days", "fear": "the day my fire goes out", "food": &"hearty_stew",
		"loved": [&"iron_ore", &"frost_fang", &"dusk_shard"], "liked": [&"iron_ingot", &"charcoal", &"ale", &"boar_tusk", &"book_brown"], "disliked": [&"primrose", &"feathers", &"milk"], "hated": [&"slime_core", &"slime_gel"],
		"stories": ["My old master hit me with every hammer he had. I remember all of them.", "I once made shoes for the king's horse. He never paid me. The horse said thank you.", "I made a sword. It killed a good man. His wife brought the sword back to me.", "So now I ask people why they want a sword. I never had to ask you."],
		"close": ["I make your blades last, at the end of the day. That is when I do my best work."],
		"quests": [{"at": 40, "item": &"iron_ore", "n": 8, "words": "I need eight pieces of iron ore. Hob is slow, and my fire is hungry!", "thanks": "Good and heavy! You know how to use a pickaxe.", "reward": &"iron_ingot", "reward_n": 3},
			{"at": 60, "item": &"frost_fang", "n": 2, "words": "There is a wolf in the snow. Its teeth are like ice. Bring me two. I want to make a cold blade!", "thanks": "Did you hear that sound? No other iron sounds like that!", "reward": &"iron_tools", "reward_n": 1, "points": 5}],
		"benefits": [{"at": 40, "kind": "discount", "share": 0.1}, {"at": 60, "kind": "recipe", "recipe": &"friend_iron_tools"}, {"at": 60, "kind": "discount", "share": 0.2}, {"at": 80, "kind": "rare", "item": &"iron_ingot", "n": 10}]},
	&"hob": {"about": "The miner. Small, loud and always singing. He knows every stone by name.",
		"wants": "He loves ore, and good light for his dark mine. A dark stone that glows would let him sleep at last.", "avoids": "No books, no salad. Ghost lights scare him.",
		"pace": 1.2, "traits": [&"cheerful", &"curious", &"superstitious"], "interests": [&"cheerful", &"gruff", &"gossip"],
		"hobby": "singing into my mine. It sings back", "fear": "the day it sings first", "food": &"roast_boar",
		"loved": [&"iron_ore", &"horn_lantern", &"dusk_shard"], "liked": [&"ale", &"wooden_bowl", &"torch", &"tallow_candle", &"pickaxe"], "disliked": [&"herb_salad", &"scrolls", &"book_green"], "hated": [&"wisp_essence", &"nightbell"],
		"stories": ["I was born under a house. My mother says I dug my way out.", "A mine fell on me two times. The second time, I had my lunch with me.", "There were six of us in the old mine when the roof fell. I had gone up to drink. Only I lived.", "So I sing as loud as six men. Somebody has to."],
		"close": ["If a roof ever falls on you, listen for my song. I will dig you out!"],
		"quests": [{"at": 40, "item": &"tallow_candle", "n": 4, "words": "It is so dark in my mine! Can you bring me four candles, my friend?", "thanks": "Now I can see! ...Oh. It is very dirty down here.", "reward": &"iron_ore", "reward_n": 6},
			{"at": 60, "item": &"dusk_shard", "n": 2, "words": "I found a stone that glowed in the dark. I threw it away. Now I dream about it. Bring me two. I must know that they are only stones!", "thanks": "Only stones. ...Warm stones. Good. Now I can sleep.", "reward": &"iron_ore", "reward_n": 15, "points": 4}],
		"benefits": [{"at": 40, "kind": "present"}, {"at": 60, "kind": "aid"}, {"at": 60, "kind": "secret"}, {"at": 80, "kind": "rare", "item": &"iron_ore", "n": 25}]},
	&"rowan": {"about": "The hunter. She sees every track and says very little. She likes people who can be quiet.",
		"wants": "Things from a good hunt please her: teeth, thick hides, and the golden bark of autumn monsters.", "avoids": "She will not take young farm animals. No fine plates.",
		"pace": 0.8, "traits": [&"brave", &"patient", &"curious"], "interests": [&"brave", &"patient", &"shy"],
		"hobby": "following animal tracks", "fear": "a forest with no birds", "food": &"boar_pottage",
		"loved": [&"wolf_fang", &"amber_bark", &"mossback_hide"], "liked": [&"leather", &"boar_tusk", &"arrows", &"ale", &"wolf_pelt"], "disliked": [&"book_red", &"pewter_plate", &"cheese_tart"], "hated": [&"live_lamb", &"live_hen"],
		"stories": ["I listened to your steps on your first day here. You walk like a hunter. You were the only one that week.", "My mother taught me to hunt. She stood so still that a bird sat on her head.", "I followed a big animal for nine days. I did not sleep much. On day ten I understood: it was following me.", "It looked at me, and it let me go. I never told anybody. They would think I am mad."],
		"close": ["In the forest, you may walk in front of me. I trust only two people like that."],
		"quests": [{"at": 40, "item": &"wolf_fang", "n": 4, "words": "There are too many wolves by the north road. Bring me four wolf fangs, and I will know the road is safe.", "thanks": "Good work! The road is quiet now.", "reward": &"leather", "reward_n": 4},
			{"at": 60, "item": &"living_bark", "n": 5, "words": "The rootlings are coming closer to the town. Bring me five pieces of living bark. I want to know why.", "thanks": "...It is still warm. Something woke them up. Keep your sword close, my friend.", "reward": &"padded_gambeson", "reward_n": 1, "points": 4}],
		"benefits": [{"at": 40, "kind": "secret"}, {"at": 60, "kind": "present"}, {"at": 80, "kind": "aid"}, {"at": 80, "kind": "rare", "item": &"heartwood", "n": 4}]},
	&"aldous": {"about": "The alchemist. A clever old man who writes everything down and burns his eyebrows now and then.",
		"wants": "Rare plants of the cold and the night, a light that floats in the dark, and very thick books.", "avoids": "Gold bores him. No tools, no weapons.",
		"pace": 1.0, "traits": [&"curious", &"gentle", &"proud"], "interests": [&"curious", &"patient", &"superstitious"],
		"hobby": "tasting things to see what they are", "fear": "a medicine that comes too late", "food": &"marsh_tea",
		"loved": [&"frostbloom", &"nightbell", &"wisp_essence", &"great_tome"], "liked": [&"marshwort", &"slime_core", &"book_green", &"scrolls", &"gloomcap"], "disliked": [&"wooden_club", &"boar_meat", &"ale"], "hated": [&"coin", &"iron_tools"],
		"stories": ["I was at a big school far away, for eleven years. Then there was a fire. There is always a fire. They asked me, very politely, to be clever somewhere else.", "The purple drink? I made it for a bad tooth. The tooth is still in the roof.", "Many years ago, a sickness came. I made a medicine. It took nine days. My daughter had only eight.", "I still make it every spring. Nobody has needed it. I hope nobody ever will."],
		"close": ["If you are ever sick, come to me first. First! Do you hear me?"],
		"quests": [{"at": 40, "item": &"marshwort", "n": 6, "words": "I need six marshwort plants, with the roots. The roots are the best part!", "thanks": "Wonderful! Smell that! ...No? Well, I like it.", "reward": &"salve", "reward_n": 2},
			{"at": 60, "item": &"nightbell", "n": 2, "words": "It is time to make my daughter's medicine again. I need two nightbells. They only open in the dark.", "thanks": "There. It is ready for another year. I hope we never need it.", "reward": &"salve", "reward_n": 5, "points": 5}],
		"benefits": [{"at": 40, "kind": "discount", "share": 0.1}, {"at": 60, "kind": "recipe", "recipe": &"friend_salve"}, {"at": 60, "kind": "aid"}, {"at": 80, "kind": "rare", "item": &"wisp_essence", "n": 1}]},
	&"bart": {"about": "The cook and the heart of the tavern. He feeds everybody and hears everything.",
		"wants": "He loves what the forest hides: fine mushrooms, strong wild leaves. And once in his life, a truly great fish!", "avoids": "Nothing sticky or poisonous near his pots.",
		"pace": 1.2, "traits": [&"cheerful", &"gossip", &"generous"], "interests": [&"cheerful", &"gossip", &"hardworking"],
		"hobby": "giving names to my breads", "fear": "an empty tavern", "food": &"roast_fowl",
		"loved": [&"penny_bun", &"wild_garlic", &"ironjaw_sturgeon"], "liked": [&"mushrooms", &"bilberries", &"nuts", &"pewter_plate", &"butter"], "disliked": [&"stones", &"wolf_fang", &"arrows"], "hated": [&"slime_gel", &"toxic_silk"],
		"stories": ["I learned to cook on a ship! Twenty men, one onion! In the end we ate the ship. A small part. The soft part.", "This tavern was a house for cows. One cow still comes back. She likes the music.", "I had a brother. He could not stop drinking. So I put a little water in the beer. Tell nobody.", "Every night I put out one extra chair. Somebody always comes in from the dark. One night, it was you."],
		"close": ["The chair by the fire is yours. Nobody else may sit there!"],
		"quests": [{"at": 40, "item": &"mushrooms", "n": 6, "words": "Bring me six mushrooms, and I will make a pie. People will cry! Happy crying!", "thanks": "Oh, look at them! Stay here! You get the first piece.", "reward": &"mushroom_pie", "reward_n": 2},
			{"at": 60, "item": &"wild_garlic", "n": 5, "words": "I want to make my mother's stew. I have everything but wild garlic. Can you bring me five?", "thanks": "...That is it. That is my mother's kitchen. I am not crying. It is the onions.", "reward": &"hearty_stew", "reward_n": 3, "points": 4}],
		"benefits": [{"at": 40, "kind": "present"}, {"at": 40, "kind": "discount", "share": 0.1}, {"at": 60, "kind": "discount", "share": 0.2}, {"at": 80, "kind": "rare", "item": &"cheese_tart", "n": 4}]},
	&"jocelin": {"about": "The merchant. She knows the price of everything and has a softer heart than she shows.",
		"wants": "She likes what nobody else has: a shining fish, a light in a bottle, the heart of a great monster. A red book, too.", "avoids": "Nothing cheap. No worms, no mud, no torn leather.",
		"pace": 0.9, "traits": [&"greedy", &"gossip", &"curious"], "interests": [&"curious", &"proud", &"greedy"],
		"hobby": "counting my coins, twice", "fear": "a town where nobody buys anything", "food": &"cheese_tart",
		"loved": [&"lantern_koi", &"dusk_heart", &"book_red", &"wisp_essence"], "liked": [&"pewter_cup", &"wolf_pelt", &"spider_silk", &"book_blue", &"scrolls"], "disliked": [&"hay", &"turnip", &"earthworm"], "hated": [&"mud_carp", &"tattered_leather"],
		"stories": ["I sold my first thing when I was six. It was my sister's doll. She is still angry.", "Some people say that money is not everything. They always want to borrow some.", "I was rich once! Then I helped a friend with money. I never saw him again. Or my money.", "Everybody here owes me money. I write it in my book, very small. I do not want them to feel bad."],
		"close": ["For you, I open my other book. The one with the real prices!"],
		"quests": [{"at": 40, "item": &"wolf_pelt", "n": 3, "words": "A rich lady wants a warm coat. Bring me three wolf pelts, and we will both eat well!", "thanks": "She will love it! Here, this is your part.", "reward": &"coin", "reward_n": 60},
			{"at": 60, "item": &"spider_silk", "n": 5, "words": "I want to sell real silk from our own forest! Bring me five rolls of spider silk. I will not ask about the spiders.", "thanks": "They will think it comes from the other side of the world! Do not tell them.", "reward": &"coin", "reward_n": 110, "points": 3}],
		"benefits": [{"at": 40, "kind": "discount", "share": 0.08}, {"at": 60, "kind": "secret"}, {"at": 60, "kind": "discount", "share": 0.15}, {"at": 80, "kind": "discount", "share": 0.25}, {"at": 80, "kind": "rare", "item": &"great_tome", "n": 1}]},
	&"ansel": {"about": "The young carver. Shy, kind, and never without a knife and a piece of wood.",
		"wants": "Wood, of course! The rarer the better: from walking trees, or from the dark season.", "avoids": "No fire near his wood. No slime.",
		"pace": 1.1, "traits": [&"shy", &"patient", &"curious"], "interests": [&"curious", &"patient", &"cheerful"],
		"hobby": "giving every figurine a name", "fear": "a dull knife", "food": &"cheese_tart",
		"loved": [&"heartwood", &"living_bark", &"duskwood"], "liked": [&"boar_tusk", &"wolf_fang", &"book_red", &"ale", &"wooden_bowl"], "disliked": [&"charcoal", &"torch"], "hated": [&"slime_gel"],
		"stories": ["My first figurine was a duck. It was a king, really. Everybody said: nice duck.", "I came here with one bag. There were nine figurines in it, and no bread. Bart gave me soup. He gave the figurines soup, too.", "My father wanted me to make doors. I made one door. It had a small knight on it. He kept that door.", "I once cut a whole army for a lord. It took two winters. He burned it when he was cold. Now I only sell to people who play."],
		"close": ["I made one that looks like you. It never loses. I do not sell it."],
		"quests": [{"at": 40, "item": &"heartwood", "n": 2, "words": "I want to cut something really fine. For that I need heartwood, two pieces. Can you find some?", "thanks": "Feel how smooth it is! There is a hero in there. I only have to let him out.", "reward": &"coin", "reward_n": 70}],
		"benefits": [{"at": 40, "kind": "discount", "share": 0.08}, {"at": 60, "kind": "discount", "share": 0.15}, {"at": 80, "kind": "discount", "share": 0.22}]},
	&"tam": {"about": "The lamplighter. He is afraid of the dark, so he makes sure that nobody else has to be.",
		"wants": "Anything that gives light. The best is a lamp that never goes out, or the light of a wisp.", "avoids": "Nothing from the dark, nothing cold.",
		"pace": 1.1, "traits": [&"gentle", &"hardworking", &"superstitious"], "interests": [&"gentle", &"curious", &"hardworking"],
		"hobby": "learning the names of the stars", "fear": "the dark. Do not tell the others", "food": &"barley_porridge",
		"loved": [&"horn_lantern", &"wisp_essence", &"book_blue"], "liked": [&"tallow_candle", &"torch", &"charcoal", &"animal_fat", &"ale"], "disliked": [&"wooden_bucket", &"frozen_gel", &"mud_carp"], "hated": [&"dusk_shard", &"nightbell"],
		"stories": ["There are forty lamps in this town. I light them all, and then I go round and look at them all again. My wife said I loved them more than her. She was joking. I think.", "Do you see those stars? They look like a hunter. He never catches anything either.", "When I was small, some boys locked me in a dark room. It was a joke. They forgot me for two days.", "So now I light the lamps. If a child is awake and afraid, he can see that somebody is here."],
		"close": ["I leave one extra light on at night. It is for you, so you find your way home."],
		"quests": [{"at": 40, "item": &"plant_fiber", "n": 8, "words": "I need eight bundles of plant fiber for my lamps. Then nobody will fall in the dark tonight!", "thanks": "That is enough for a hundred good nights!", "reward": &"torch", "reward_n": 5},
			{"at": 60, "item": &"wisp_essence", "n": 1, "words": "There is a light in the forest that never goes out. A wisp! Bring me its essence, and I can make a lamp like that.", "thanks": "Look at it. Just look at it! This one will never go out.", "reward": &"horn_lantern", "reward_n": 1, "points": 6}],
		"benefits": [{"at": 40, "kind": "present"}, {"at": 60, "kind": "aid"}, {"at": 80, "kind": "rare", "item": &"horn_lantern", "n": 1}]},
	&"wat": {"about": "The woodcutter. Strong, cheerful, and a little slow with jokes. He thanks every tree.",
		"wants": "Special wood from special trees, or something new and sharp. A simple bowl or a mug of beer is fine, too.", "avoids": "No fire! And stones only make a blade dull.",
		"pace": 1.0, "traits": [&"cheerful", &"brave", &"stubborn"], "interests": [&"cheerful", &"hardworking", &"stubborn"],
		"hobby": "making spoons that nobody wants", "fear": "a tree that falls the wrong way", "food": &"mushroom_broth",
		"loved": [&"heartwood", &"duskwood", &"axe"], "liked": [&"wooden_bowl", &"ale", &"nuts", &"leather", &"living_bark"], "disliked": [&"stones", &"iron_ore", &"fish_soup"], "hated": [&"torch"],
		"stories": ["I know every tree here! The oak is the grandfather. The birch talks too much. The willow cries at everything. HA!", "When I cut a tree down, I plant a new one. In winter I only promise it.", "When I was eleven, I played with fire. I burned down my father's forest. It burned for three days.", "I have planted four thousand trees since then. When I am seventy, I will have paid it all back."],
		"close": ["There is a young tree by the south gate. I gave it your name."],
		"quests": [{"at": 40, "item": &"nuts", "n": 5, "words": "I want to plant new trees. Bring me five handfuls of nuts! Do not tell the squirrels.", "thanks": "There is a whole forest in this bag! Come back in a hundred years.", "reward": &"logs", "reward_n": 15},
			{"at": 60, "item": &"heartwood", "n": 2, "words": "I want to make one really good chair in my life. I need two pieces of heartwood.", "thanks": "Sit down! Go on! ...Did it make a sound? No! It is perfect!", "reward": &"heartwood", "reward_n": 3, "points": 3}],
		"benefits": [{"at": 40, "kind": "present"}, {"at": 60, "kind": "discount", "share": 0.2}, {"at": 80, "kind": "rare", "item": &"duskwood", "n": 3}]},
	&"hodge": {"about": "The herdsman. The kindest man in town. All his animals have names.",
		"wants": "He loves young animals, any kind. Hay and wool are always welcome.", "avoids": "Nothing from a wolf, and no beef. He knew that cow.",
		"pace": 1.0, "traits": [&"gentle", &"patient", &"generous"], "interests": [&"patient", &"gentle", &"generous"],
		"hobby": "playing music for the cows", "fear": "winter, when the pigs must go", "food": &"mutton_stew",
		"loved": [&"live_calf", &"live_kid", &"live_lamb"], "liked": [&"hay", &"wooden_bowl", &"ale", &"wool", &"turnip"], "disliked": [&"beef", &"leather", &"boar_tusk"], "hated": [&"wolf_pelt", &"wolf_fang"],
		"stories": ["Cows know when you lie. Stand by Bess, the red one, and tell her that you are brave. She will look at you. That is all she does.", "I was a soldier once. They gave me the cows to look after. They were my best friends there.", "One day they told me: leave the cows and run! I stayed with the cows. That is why I am alive.", "I cannot eat an animal that has a name. So I gave them all names. Now I am always hungry."],
		"close": ["Bess came to you before she came to me. I am not sad. ...I am a little sad."],
		"quests": [{"at": 40, "item": &"hay", "n": 20, "words": "I need twenty bundles of hay. Then all my animals can eat until spring!", "thanks": "Listen to them eat! That is how a cow says thank you.", "reward": &"cheese", "reward_n": 3},
			{"at": 60, "item": &"wild_garlic", "n": 4, "words": "My old sheep is sick. Bring me four wild garlic, and she will be well again.", "thanks": "She is standing! She bit me! Oh, thank you!", "reward": &"wool", "reward_n": 8, "points": 4}],
		"benefits": [{"at": 40, "kind": "present"}, {"at": 60, "kind": "discount", "share": 0.2}, {"at": 80, "kind": "rare", "item": &"live_calf", "n": 1}]},
	&"edmund": {"about": "The carpenter. Patient and careful. What he builds will still stand in a hundred years.",
		"wants": "He loves strong, rare wood and bark that is still alive. The golden bark of autumn would make him smile.", "avoids": "Keep torches and poison away from his wood.",
		"pace": 0.9, "traits": [&"patient", &"hardworking", &"generous"], "interests": [&"patient", &"hardworking", &"curious"],
		"hobby": "drawing bridges", "fear": "a roof that falls on somebody", "food": &"boar_pottage",
		"loved": [&"heartwood", &"living_bark", &"amber_bark"], "liked": [&"logs", &"iron_tools", &"ale", &"leather", &"wooden_bowl"], "disliked": [&"slime_gel", &"gloomcap"], "hated": [&"torch", &"toxic_silk"],
		"stories": ["My father built boats. I like houses better. A house stays where you put it.", "Wat brings the wood, I ask the wood what it wants to be. Most of it wants to be a table.", "When I was young I built a roof in one week. Everybody said: how fast! In the winter it came down. Nobody was hurt. I was lucky, and I have never been fast again.", "When I came here there were six tents and a fire. I drew a town on a board. With a hall, and a bridge, and a tower with a bell. I still have the board. We have done a third of it."],
		"close": ["If you ever want a house of your own, I will build it with you. I hold, you hammer."],
		"quests": [{"at": 40, "item": &"living_bark", "n": 3, "words": "I want to try something. Bark that still grows, on a door. It would close itself! Can you bring me three pieces?", "thanks": "It moves! Look, it moves! Slowly. I like that.", "reward": &"home_chest", "reward_n": 1},
			{"at": 60, "item": &"heartwood", "n": 3, "words": "One day the town will have a bell. It needs a frame that lasts two hundred years. Three pieces of heartwood would do it.", "thanks": "Two hundred years. We will not be here. The bell will. Thank you.", "reward": &"home_double_bed", "reward_n": 1, "points": 5}],
		"benefits": [{"at": 40, "kind": "discount", "share": 0.15}, {"at": 40, "kind": "present"}, {"at": 80, "kind": "rare", "item": &"home_kitchen", "n": 1}]},
	&"garrick": {"about": "The guard. An old soldier who sleeps badly and watches well. He is kinder than he looks.",
		"wants": "Useful things for a cold night on the wall: a thick coat, a good lamp, iron.", "avoids": "Nothing from the dark season. No feathers.",
		"pace": 0.7, "traits": [&"brave", &"patient", &"gruff"], "interests": [&"brave", &"gruff", &"patient"],
		"hobby": "growing roses", "fear": "a bridge with nobody left on it", "food": &"hearty_stew",
		"loved": [&"padded_gambeson", &"iron_ingot", &"horn_lantern"], "liked": [&"leather", &"ale", &"salve", &"torch", &"barley_bread"], "disliked": [&"slime_gel", &"feathers"], "hated": [&"dusk_shard", &"gloomcap"],
		"stories": ["I was a soldier for nine years. I learned to walk, to wait, and to sleep while I stand. The rest is not for the table.", "This scar? A door. ...It was not a door.", "There was a bridge. I had eleven men. The order was: hold it until morning. I went to get help. That is all I will say today.", "I came back in the morning, with help. The bridge was still there. Nobody was on it. So now I do not go away. I stay on the wall. Now you know why I count."],
		"close": ["You asked, and you did not laugh, and you did not say that it was not my fault. Thank you for that."],
		"quests": [{"at": 40, "item": &"leather", "n": 4, "words": "The straps on the shields are old. If a strap breaks, a man dies. I need four pieces of leather.", "thanks": "Good leather. These will hold.", "reward": &"iron_ingot", "reward_n": 4},
			{"at": 60, "item": &"wolf_fang", "n": 11, "words": "This is strange to ask. Bring me eleven wolf fangs. One for each of them. I want to put them somewhere. With names.", "thanks": "...Eleven. Yes. I remember every name. Thank you, hunter.", "reward": &"ring_wolf_eye", "reward_n": 1, "points": 6}],
		"benefits": [{"at": 40, "kind": "aid"}, {"at": 60, "kind": "present"}, {"at": 80, "kind": "rare", "item": &"ring_boar_tusk", "n": 1}]},
	&"edith": {"about": "The tailor. She sees every loose thread and every sad face, and she helps with both.",
		"wants": "The finest thread comes from the smallest weavers. She also loves flowers, of spring and of snow.", "avoids": "Nothing sticky, nothing dirty. Think of the cloth!",
		"pace": 1.2, "traits": [&"gentle", &"curious", &"gossip"], "interests": [&"gentle", &"gossip", &"generous"],
		"hobby": "watching the faces in the tavern", "fear": "somebody who is cold, and I do not see it", "food": &"berry_tart",
		"loved": [&"spider_silk", &"primrose", &"frostbloom"], "liked": [&"wool", &"feathers", &"plant_fiber", &"book_red", &"ale"], "disliked": [&"mud_carp", &"charcoal"], "hated": [&"slime_gel", &"slime_core"],
		"stories": ["My mother was a weaver, and her mother too. I could knot before I could walk. I fell over a lot, but always over very good cloth.", "I once made a dress for a lady. She cried when she saw it. She said: now I must be as good as this dress. I think of that often.", "I had a little sister. One winter we had one blanket. She said she was not cold. I believed her.", "So I look at people now. I look very carefully. When somebody says they are not cold, I bring a blanket anyway."],
		"close": ["I looked at you when you came in the first time. I thought: that one says he is not cold. So I made you a cloak that same night."],
		"quests": [{"at": 40, "item": &"wool", "n": 6, "words": "Winter does not wait, dear! Six bags of wool, and nobody in this town will be cold!", "thanks": "Oh, how soft! You have just made six people warm. Do you feel it?", "reward": &"padded_gambeson", "reward_n": 1},
			{"at": 60, "item": &"spider_silk", "n": 6, "words": "Rowan showed me a web in the morning, with water on it. I must make that! Six rolls of spider silk, please, and no spider!", "thanks": "It is like holding a morning! Thank you, dear. Thank you.", "reward": &"home_rug_big", "reward_n": 1, "points": 5}],
		"benefits": [{"at": 40, "kind": "present"}, {"at": 60, "kind": "discount", "share": 0.2}, {"at": 80, "kind": "rare", "item": &"home_banner", "n": 2}]},
	&"oswin": {"about": "The stablemaster. Always happy, never still. He wants to see what is behind the last hill.",
		"wants": "Paper for his maps! Young goats, and red berries that grow after summer. Food for horses is fine, too.", "avoids": "Nothing that smells of wolf.",
		"pace": 1.4, "traits": [&"cheerful", &"curious", &"brave"], "interests": [&"brave", &"cheerful", &"gentle"],
		"hobby": "riding before the sun is up", "fear": "that somebody asks me to stay, and I want to", "food": &"spit_fish",
		"loved": [&"scrolls", &"live_kid", &"rosehips"], "liked": [&"carrot", &"hay", &"leather", &"ale", &"nuts"], "disliked": [&"book_brown", &"stones"], "hated": [&"wolf_pelt", &"wolf_fang"],
		"stories": ["I was born in a stable! Truly! My mother says the horse was very calm about it. My father was not.", "I have seen four countries, two kings and one very big fish! I want to see the rest!", "I ran away when I was fifteen. I wanted to see the sea. I walked for a month, and when I heard it, I turned round. I do not know why. I have never told anybody that I did not look.", "Juniper, my grey one? She was thrown out because she was slow. She is not slow. She was waiting for somebody who is nice. I know how that is."],
		"close": ["I have thought about it. When I go and look at the sea, I will come back here afterwards. I never planned to come back anywhere before."],
		"quests": [{"at": 40, "item": &"carrot", "n": 10, "words": "Juniper is having her birthday! I think! I need ten carrots! It must be ten, she counts!", "thanks": "She ate them all! And my glove! Best birthday ever!", "reward": &"leather", "reward_n": 3},
			{"at": 60, "item": &"scrolls", "n": 3, "words": "I want to draw a map! Of everything! You tell me what is out there, and I draw it! I only need three bundles of scrolls!", "thanks": "Look! That is us! That tiny dot! And all THAT is still empty! Is it not wonderful?", "reward": &"amulet_amber", "reward_n": 1, "points": 5}],
		"benefits": [{"at": 40, "kind": "present"}, {"at": 60, "kind": "aid"}, {"at": 80, "kind": "rare", "item": &"ring_moonstone", "n": 1}]},
	&"isolde": {"about": "The jeweler. Exact, proud and a little cold, until she sees something rare.",
		"wants": "The heart or the shard of a dark monster, or a light she can look at all night. Any gem is welcome.", "avoids": "Common things bore her. No worms, no slime.",
		"pace": 0.6, "traits": [&"proud", &"curious", &"shy"], "interests": [&"curious", &"patient", &"shy"],
		"hobby": "looking at one stone for a whole hour", "fear": "the day my hands begin to shake", "food": &"fish_platter",
		"loved": [&"dusk_heart", &"wisp_essence", &"dusk_shard"], "liked": [&"garnet", &"moonstone", &"toadstone", &"frost_fang", &"slime_core", &"book_blue"], "disliked": [&"stones", &"sticks", &"mud_carp"], "hated": [&"slime_gel", &"earthworm"],
		"stories": ["I learned my trade in a city with nine hundred jewelers. I left when I was better than eight hundred and ninety-nine of them.", "Do you know why gold is yellow? No? Nobody knows. I find that very exciting.", "My teacher was the last of the nine hundred. His hands began to shake when he was forty. He went on working. I finished everything for him, at night, and he never knew. I think he knew.", "I am thirty-eight. I look at my hands every morning before I look at anything else. Today they are quiet. You may hold one, if you like. Briefly."],
		"close": ["There is a ring in the third drawer. I have been working on it since the day we met. It is not good enough yet."],
		"quests": [{"at": 40, "item": &"slime_core", "n": 3, "words": "Everybody throws away the core of a slime. Idiots. Hold one against the light. Bring me three, and I will show you.", "thanks": "Look through it. No, properly. ...You see it too. I knew you would.", "reward": &"moonstone", "reward_n": 2},
			{"at": 60, "item": &"wisp_essence", "n": 1, "words": "I want to put a light inside a stone. It cannot be done. For that I need the essence of a wisp.", "thanks": "It cannot be done, and there it is. Do not tell Aldous yet. Let me have one evening alone with it.", "reward": &"garnet", "reward_n": 4, "points": 6}],
		"benefits": [{"at": 40, "kind": "discount", "share": 0.1}, {"at": 60, "kind": "discount", "share": 0.2}, {"at": 80, "kind": "rare", "item": &"amulet_heartwood", "n": 1}]},
	&"lucan": {"about": "The bard. He makes a legend out of everything, and he fears an empty room.",
		"wants": "Paper to write on, a thick old book, or something dark with a good story behind it.", "avoids": "No garlic before he sings! No stones, no turnips.",
		"pace": 1.4, "traits": [&"cheerful", &"gossip", &"proud"], "interests": [&"cheerful", &"brave", &"curious"],
		"hobby": "talking to people I do not know", "fear": "a room where nobody listens", "food": &"roast_fowl",
		"loved": [&"dusk_shard", &"scrolls", &"great_tome"], "liked": [&"ale", &"feathers", &"pewter_cup", &"book_red", &"nuts"], "disliked": [&"stones", &"turnip"], "hated": [&"gloomcap", &"wild_garlic"],
		"stories": ["I was born in a palace! ...Near a palace. ...One could see it, on clear days, from the roof.", "I once sang for a duke. He slept. I sang on for three hours, because nobody told me to stop. He said it was the best sleep of his life.", "I have a brother. He is a clerk. He writes numbers. He sends me a letter every winter, and every winter I write back that I am famous.", "One evening I will play, and nobody will come. I think about that on every road. Then I came here, and Bart said: you are late, sit down, your soup is getting cold. As if I had always lived here."],
		"close": ["I wrote to my brother this winter. I did not say that I am famous. I said that I have friends. He wrote back at once."],
		"quests": [{"at": 40, "item": &"feathers", "n": 6, "words": "My quill is dead! It died in the middle of a verse! Six feathers, I beg you, the hero was hanging from a cliff!", "thanks": "Saved! He is saved! In verse fifty-two! Because of you!", "reward": &"scrolls", "reward_n": 2},
			{"at": 60, "item": &"dusk_shard", "n": 3, "words": "The oldest song says that the shards of the dark hum at night, and that the hum is a tune. Three of them, and I will know if it is true!", "thanks": "Shh. Listen. ...Low, low, high, low. Oh. Oh, I know this one. My mother sang it.", "reward": &"ale", "reward_n": 6, "points": 6}],
		"benefits": [{"at": 40, "kind": "secret"}, {"at": 60, "kind": "present"}, {"at": 80, "kind": "rare", "item": &"lute", "n": 1}]},
	&"barnaby": {"about": "The gate watchman. He can sleep standing up. Once he stayed awake for nine nights.",
		"wants": "Soft things to lie on, and food that comes to him.", "avoids": "No tools! Somebody might ask him to help.",
		"pace": 0.9, "traits": [&"patient", &"gentle"], "interests": [&"patient", &"gentle", &"generous"],
		"hobby": "looking at clouds until they look like bread", "fear": "that somebody calls at the gate, and I do not wake up", "food": &"cheese_tart",
		"loved": [&"feathers", &"wool", &"cheese_tart"], "liked": [&"hay", &"ale", &"milk", &"mushroom_pie", &"peasant_hood"], "disliked": [&"sticks", &"iron_tools", &"torch"], "hated": [&"pickaxe", &"hoe"],
		"stories": ["I am from a mill. A mill never stops. Clack, clack, clack, all night. I did not sleep until I was sixteen. I am still catching up.", "There are four gates. Garrick walks to all of them. I sit at one and think about the others.", "You have heard that seven carts left the old home, and three arrived. I was on the third. There was nobody else left to keep watch. So I stayed awake. Nine nights.", "On the tenth morning I saw the smoke of this town. I said: we are here. And I fell over. I slept for four days. When I woke up, Garrick was sitting there. He said: your watch is over. ...Nobody ever told me when to begin again."],
		"close": ["I am awake, you know. When you come home at night. I wait for the gate, and then I sleep."],
		"quests": [{"at": 40, "item": &"feathers", "n": 5, "words": "I want to make a pillow. That is work, I know. I do not know what came over me. Five feathers would be enough.", "thanks": "Oh. Oh, that is soft. If anybody looks for me, I am in here.", "reward": &"cheese_tart", "reward_n": 2},
			{"at": 60, "item": &"spider_silk", "n": 3, "words": "My string is old. The one from the gate to my toe. If it breaks, nobody wakes me. I need something that does not break. Spider silk, three rolls.", "thanks": "Pull on it. Ow. Good. Now you can all sleep.", "reward": &"moonstone", "reward_n": 1, "points": 6}],
		"benefits": [{"at": 40, "kind": "present"}, {"at": 60, "kind": "secret"}, {"at": 80, "kind": "rare", "item": &"dusk_shard", "n": 2}]},
	&"wilkin": {"about": "He made the best barrels. Now he empties them. He sleeps where he falls.",
		"wants": "Something to drink, and something hot to eat.", "avoids": "Anything that smells of a bath.",
		"pace": 1.15, "traits": [&"generous", &"gentle"], "interests": [&"gentle", &"generous", &"patient"],
		"hobby": "knocking on barrels to hear what they say", "fear": "wheels", "food": &"boar_pottage",
		"loved": [&"ale", &"boar_pottage", &"clay_jug"], "liked": [&"barley_bread", &"fish_soup", &"pewter_cup", &"logs", &"peasant_hood"], "disliked": [&"carrot", &"salve", &"scrolls"], "hated": [&"milk", &"wooden_bucket"],
		"stories": ["I was a cooper. Barrels! Round ones! It is not easy, making round things out of straight wood. My barrels never lost a drop. I lost it all myself, later. Hic.", "When we left the old home they needed wheels. A wheel is only a barrel with nothing in it, I said. So I made them. Wheels for seven carts. Four each. That is... many.", "You know how many carts arrived. Three. In the snow, on the fourth night, I heard a wheel break. You never forget that sound. Crack. And then another cart, and another.", "Everybody says it was the snow, and the stones, and the wolves. Garrick says it. Barnaby says it. But they were MY wheels. ...So. When it is quiet, I hear it. In the tavern it is never quiet."],
		"close": ["Edmund came with a wheel yesterday. He said: Wilkin, is this one good? I knocked on it. My hand did not shake. It was a good wheel."],
		"quests": [{"at": 40, "item": &"logs", "n": 6, "words": "Do not laugh. I want to make a barrel. A small one. I want to know if my hands still can. Six logs. And do not tell Bart, he will cry.", "thanks": "Look at that. They still smell the same. ...I will start tomorrow. In the morning. A real morning, I mean, with a sun in it.", "reward": &"ale", "reward_n": 3},
			{"at": 60, "item": &"iron_ingot", "n": 2, "words": "The barrel is done. It stands up! It needs two rings of iron now, or it is only a bunch of sticks that like each other. Two ingots. Godric will bend them for me.", "thanks": "Knock on it. Go on. ...Did you hear? Not one crack. Not ONE. I am going to sit here and look at it for a while. Without a cup.", "reward": &"moonstone", "reward_n": 1, "points": 6}],
		"benefits": [{"at": 40, "kind": "secret"}, {"at": 60, "kind": "present"}, {"at": 80, "kind": "rare", "item": &"heartwood", "n": 1}]},
}
## Recipes only a friend teaches: id -> [result, how many, {item: count}, by whom, tab].
const RECIPES := {
	&"friend_ironwood_rod": [&"ironwood_rod", 1, {&"heartwood": 2, &"spider_silk": 2, &"iron_ingot": 1}, &"perrin", "Learnt from friends"],
	&"friend_iron_tools": [&"iron_tools", 1, {&"iron_ingot": 2, &"sticks": 3, &"leather": 1}, &"godric", "Learnt from friends"],
	&"friend_salve": [&"salve", 2, {&"marshwort": 3, &"animal_fat": 1}, &"aldous", "Learnt from friends"],
}


func _initialize() -> void:
	var force := "force" in OS.get_cmdline_user_args()
	var bad := 0
	if force or not ResourceLoader.exists(DIR + "rules.tres"):
		var r := RelationshipRules.new()
		r.traits = TRAITS
		ResourceSaver.save(r, DIR + "rules.tres")
	for id: StringName in FOLK:
		var d: Dictionary = FOLK[id]
		for key: String in ["loved", "liked", "disliked", "hated"]:
			for it: StringName in d[key]:
				bad += _known(it, id)
		bad += _known(d["food"], id)
		for q: Dictionary in d["quests"]:
			bad += _known(q["item"], id) + _known(q["reward"], id)
		for b: Dictionary in d["benefits"]:
			bad += _known(b["item"], id) if b.has("item") else 0
		if not force and ResourceLoader.exists(DIR + "%s.tres" % id):
			continue
		var p := RelationshipProfile.new()
		p.npc_id = id
		p.pace = d["pace"]
		p.about = d["about"]
		p.wants = d["wants"]
		p.avoids = d["avoids"]
		p.hobby = d["hobby"]
		p.fear = d["fear"]
		p.food = d["food"]
		for key: String in ["traits", "interests", "loved", "liked", "disliked", "hated"]:
			(p.get(key) as Array).assign(d[key])
		p.stories = PackedStringArray(d["stories"])
		p.lines = {"close": PackedStringArray(d["close"])}
		p.quests.assign(d["quests"])
		p.benefits.assign(d["benefits"])
		ResourceSaver.save(p, DIR + "%s.tres" % id)
	for id: StringName in RECIPES:
		var path := "res://data/recipes/%s.tres" % id
		if not force and ResourceLoader.exists(path):
			continue
		var row: Array = RECIPES[id]
		var r := Recipe.new()
		r.id = id
		r.result = load("res://data/items/%s.tres" % row[0]) as ItemData
		r.result_count = row[1]
		for it: StringName in row[2]:
			r.ingredients.append(load("res://data/items/%s.tres" % it) as ItemData)
			r.amounts.append(row[2][it])
		r.taught_by = row[3]
		r.category = row[4]
		ResourceSaver.save(r, path)
	print("%d profiles, %d unknown items" % [FOLK.size(), bad])
	quit(1 if bad > 0 else 0)


func _known(id: StringName, who: StringName) -> int:
	if ResourceLoader.exists("res://data/items/%s.tres" % id):
		return 0
	print("unknown item ", id, " of ", who)
	return 1
