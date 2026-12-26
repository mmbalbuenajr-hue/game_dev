extends SceneTree
## Makes data/town/relations/ (the rules, and a RelationshipProfile for each of the townsfolk) and the recipes friends teach.
## Files that exist are kept (designer edits), unless called with -- force:
## godot --headless --path . --script res://tools/relationship_builder.gd

const DIR := "res://data/town/relations/"
const TRAITS := {
	&"gruff": {"name": "Gruff", "scale": {&"talk": 0.5, &"company": 0.7, &"protect": 1.3, &"request": 1.2}},
	&"cheerful": {"name": "Cheerful", "scale": {&"talk": 1.5, &"company": 1.5, &"feast": 1.3, &"struck": 0.8}},
	&"proud": {"name": "Proud", "scale": {&"struck": 1.4, &"broken_promise": 1.5, &"gift_loved": 1.2, &"gift_hated": 1.3}},
	&"shy": {"name": "Shy", "scale": {&"company": 0.5, &"feast": 0.5, &"talk": 1.25, &"gift_loved": 1.2}},
	&"greedy": {"name": "Tight with coin", "scale": {&"trade": 3.0, &"theft": 1.5, &"request": 0.9}},
	&"generous": {"name": "Open-handed", "scale": {&"supply": 1.5, &"relief": 1.4, &"theft": 0.8}},
	&"curious": {"name": "Curious", "scale": {&"great_hunt": 1.5, &"hunt": 1.5, &"talk": 1.25}},
	&"superstitious": {"name": "Superstitious", "scale": {&"broken_promise": 1.3, &"gift_hated": 1.4}},
	&"stubborn": {"name": "Stubborn", "scale": {&"struck": 1.2, &"gift_neutral": 0.5, &"quest": 1.2}},
	&"patient": {"name": "Patient", "scale": {&"struck": 0.7, &"broken_promise": 0.6, &"company": 1.3}},
	&"brave": {"name": "Brave", "scale": {&"great_hunt": 1.6, &"hunt": 2.0, &"protect": 0.8}},
	&"gentle": {"name": "Soft-hearted", "scale": {&"protect": 1.4, &"relief": 1.3, &"struck": 1.3, &"housing": 1.2}},
	&"hardworking": {"name": "Hard-working", "scale": {&"supply": 1.6, &"request": 1.2, &"talk": 0.8}},
	&"gossip": {"name": "Loves gossip", "scale": {&"talk": 1.5, &"drink": 1.5}},
}
const FOLK := {
	&"osric": {"pace": 1.0, "traits": [&"hardworking", &"stubborn", &"generous"], "interests": [&"hardworking", &"patient", &"cheerful"],
		"hobby": "talking to his turnips", "fear": "a hailstorm in June", "food": &"mushroom_pie",
		"loved": [&"leek_seeds", &"sunwort", &"live_calf"], "liked": [&"turnip_seeds", &"barley_seeds", &"clay_jug", &"ale", &"hoe"], "disliked": [&"slime_gel", &"fish_soup", &"mud_carp"], "hated": [&"toxic_silk", &"gloomcap"],
		"stories": ["My father ploughed this ground with a cow. The cow had opinions.", "We came here eleven winters ago, seven carts of us. Three carts arrived.",
			"There was a wife, once. Maud. She planted the birch by the wall. I water it still.", "If the field fails, they starve, and they thank me every day as if I were the rain. That is a heavy thing, friend."],
		"close": ["The first cabbage of the year is thine. It always will be."],
		"quests": [{"at": 40, "item": &"earthworm", "n": 6, "words": "My soil is tired. Bring me six worms, fat ones, and I'll owe thee a harvest.", "thanks": "Look at them go! They like it here.", "reward": &"carrot_soup", "reward_n": 2},
			{"at": 60, "item": &"sunwort", "n": 3, "words": "Maud used to hang sunwort over the door. I'd like to do it again. Three sprigs?", "thanks": "...It smells like that summer. I thank thee.", "reward": &"mushroom_pie", "reward_n": 2, "points": 4}],
		"benefits": [{"at": 40, "kind": "present"}, {"at": 60, "kind": "discount", "share": 0.15}, {"at": 80, "kind": "rare", "item": &"live_lamb", "n": 1}]},
	&"perrin": {"pace": 0.8, "traits": [&"shy", &"patient", &"superstitious"], "interests": [&"patient", &"shy", &"gentle"],
		"hobby": "carving little boats", "fear": "whatever pulled his brother under", "food": &"fish_pie",
		"loved": [&"lantern_koi", &"ghostscale_trout", &"spider_silk"], "liked": [&"earthworm", &"pewter_cup", &"ale", &"wool"], "disliked": [&"boar_meat", &"torch", &"wooden_club"], "hated": [&"old_mossback", &"wolf_pelt"],
		"stories": ["I like the water. It asks nothing.", "I can tell thee what weather comes by how the perch sulk.",
			"My brother Colin fished with me. One morning there was only the boat.", "I go out at dawn because that is when he laughed most. Now thou know'st. Nobody else does."],
		"close": ["Sit with me by the water some morning. We need not speak."],
		"quests": [{"at": 40, "item": &"spider_silk", "n": 3, "words": "My line is more knot than line. Three skeins of spider silk would make one that holds.", "thanks": "Feel that. It sings. Thank thee.", "reward": &"spit_fish", "reward_n": 3},
			{"at": 60, "item": &"heartwood", "n": 2, "words": "I want to carve Colin's boat, small, and let it go on the lake. It must be heartwood. Two pieces.", "thanks": "It floated straight out. As if somebody was rowing.", "reward": &"lantern_koi", "reward_n": 1, "points": 5}],
		"benefits": [{"at": 40, "kind": "present"}, {"at": 60, "kind": "recipe", "recipe": &"friend_ironwood_rod"}, {"at": 80, "kind": "rare", "item": &"ghostscale_trout", "n": 1}]},
	&"godric": {"pace": 0.9, "traits": [&"gruff", &"proud", &"hardworking"], "interests": [&"hardworking", &"brave", &"gruff"],
		"hobby": "wrestling, on feast days", "fear": "the forge going cold", "food": &"hearty_stew",
		"loved": [&"iron_ore", &"frost_fang", &"dusk_shard"], "liked": [&"iron_ingot", &"charcoal", &"ale", &"boar_tusk", &"book_brown"], "disliked": [&"primrose", &"feathers", &"milk"], "hated": [&"slime_core", &"slime_gel"],
		"stories": ["I had a master who hit me with every hammer in the shop. I remember which.", "I once shod a horse for the old king. He never paid. I've the nails still.",
			"I made the sword that killed a good man. I did not know it till the widow brought it back.", "That is why I ask what a blade is for. Thine I never had to ask about."],
		"close": ["Thy edge gets the last heat of the day, when the iron is kindest."],
		"quests": [{"at": 40, "item": &"iron_ore", "n": 8, "words": "Eight lumps of ore. Hob is slow and the forge is hungry.", "thanks": "Good weight. Thou'rt no fool with a pick.", "reward": &"iron_ingot", "reward_n": 3},
			{"at": 60, "item": &"frost_fang", "n": 2, "words": "There's a wolf in the snow with teeth like ice. Two of them. I mean to temper a blade with the cold in them.", "thanks": "Hear that? It hissed. No steel hisses back like that.", "reward": &"iron_tools", "reward_n": 1, "points": 5}],
		"benefits": [{"at": 40, "kind": "discount", "share": 0.1}, {"at": 60, "kind": "recipe", "recipe": &"friend_iron_tools"}, {"at": 60, "kind": "discount", "share": 0.2}, {"at": 80, "kind": "rare", "item": &"iron_ingot", "n": 10}]},
	&"hob": {"pace": 1.2, "traits": [&"cheerful", &"brave", &"generous"], "interests": [&"cheerful", &"gruff", &"gossip"],
		"hobby": "singing down the shaft to hear it answer", "fear": "the day it answers first", "food": &"roast_boar",
		"loved": [&"iron_ore", &"horn_lantern", &"dusk_shard"], "liked": [&"ale", &"wooden_bowl", &"torch", &"tallow_candle", &"pickaxe"], "disliked": [&"herb_salad", &"scrolls", &"book_green"], "hated": [&"wisp_essence", &"nightbell"],
		"stories": ["I was born in a cellar. Mother said I dug my way out.", "I've been buried twice. The second time I took lunch.",
			"There were six of us at Blackmoor pit when the roof came down. I'm the one who'd gone up for a drink.", "So I sing loud enough for six. Somebody has to."],
		"close": ["If ever a roof falls on thee, listen for me. I'll be the one digging."],
		"quests": [{"at": 40, "item": &"tallow_candle", "n": 4, "words": "It is dark as sin down there. Four candles, friend?", "thanks": "Let there be light! ...That one's taken, is it?", "reward": &"iron_ore", "reward_n": 6},
			{"at": 60, "item": &"dusk_shard", "n": 2, "words": "I dug up a splinter of something that glowed. I threw it back. Now I dream of it. Bring me two, so I know they're only stones.", "thanks": "Only stones. ...Warm stones. I'll sleep now.", "reward": &"iron_ore", "reward_n": 15, "points": 4}],
		"benefits": [{"at": 40, "kind": "present"}, {"at": 60, "kind": "aid"}, {"at": 60, "kind": "secret"}, {"at": 80, "kind": "rare", "item": &"iron_ore", "n": 25}]},
	&"rowan": {"pace": 0.8, "traits": [&"brave", &"gruff", &"curious"], "interests": [&"brave", &"patient", &"shy"],
		"hobby": "following tracks that lead nowhere", "fear": "a wood with no birds in it", "food": &"boar_pottage",
		"loved": [&"wolf_fang", &"amber_bark", &"mossback_hide"], "liked": [&"leather", &"boar_tusk", &"arrows", &"ale", &"wolf_pelt"], "disliked": [&"book_red", &"pewter_plate", &"cheese_tart"], "hated": [&"live_lamb", &"live_hen"],
		"stories": ["I counted thy steps the day thou cam'st. Thou favour'st the left.", "My mother taught me. She could stand so still that a wren nested by her.",
			"I tracked a beast nine days once. On the tenth I understood that it was tracking me.", "It let me go. I've never told that. They'd think me mad, or lucky, and I'm neither."],
		"close": ["Walk ahead of me in the wood. There are not three people I let do that."],
		"quests": [{"at": 40, "item": &"wolf_fang", "n": 4, "words": "The pack by the north road grows bold. Bring me four fangs and I'll know thou hast thinned it.", "thanks": "Clean pulled. The road is quieter already.", "reward": &"leather", "reward_n": 4},
			{"at": 60, "item": &"living_bark", "n": 5, "words": "The rootlings walk where they never walked. Five strips of living bark. I want to see what drives them.", "thanks": "...It is still warm. Something wakes them. Keep thy sword near.", "reward": &"padded_gambeson", "reward_n": 1, "points": 4}],
		"benefits": [{"at": 40, "kind": "secret"}, {"at": 60, "kind": "present"}, {"at": 80, "kind": "aid"}, {"at": 80, "kind": "rare", "item": &"heartwood", "n": 4}]},
	&"aldous": {"pace": 1.0, "traits": [&"curious", &"gentle", &"proud"], "interests": [&"curious", &"patient", &"superstitious"],
		"hobby": "tasting things to see what they are", "fear": "a cure that comes a day late", "food": &"marsh_tea",
		"loved": [&"frostbloom", &"nightbell", &"wisp_essence", &"great_tome"], "liked": [&"marshwort", &"slime_core", &"book_green", &"scrolls", &"gloomcap"], "disliked": [&"wooden_club", &"boar_meat", &"ale"], "hated": [&"coin", &"iron_tools"],
		"stories": ["I studied at Montpellier. Briefly. There was a fire. There is always a fire.", "The purple one? I made it for the toothache. The tooth is still in the ceiling.",
			"In the year of the great sickness I had a cure. It took me nine days to make. My daughter had eight.", "I still make it, every spring. Nobody has needed it since. I pray I waste it every year of my life."],
		"close": ["Should'st thou ever fall sick, send for me first. First, dost hear?"],
		"quests": [{"at": 40, "item": &"marshwort", "n": 6, "words": "Six sprigs of marshwort, with the roots. The roots are the clever part.", "thanks": "Splendid! Smell that. ...No? Well, I like it.", "reward": &"salve", "reward_n": 2},
			{"at": 60, "item": &"nightbell", "n": 2, "words": "It is time to make her cure again. It wants two nightbells, picked in the dark.", "thanks": "There. Another year's worth. Let it gather dust, please God.", "reward": &"salve", "reward_n": 5, "points": 5}],
		"benefits": [{"at": 40, "kind": "discount", "share": 0.1}, {"at": 60, "kind": "recipe", "recipe": &"friend_salve"}, {"at": 60, "kind": "aid"}, {"at": 80, "kind": "rare", "item": &"wisp_essence", "n": 1}]},
	&"bart": {"pace": 1.2, "traits": [&"cheerful", &"gossip", &"generous"], "interests": [&"cheerful", &"gossip", &"hardworking"],
		"hobby": "naming his loaves", "fear": "an empty tavern", "food": &"roast_fowl",
		"loved": [&"penny_bun", &"wild_garlic", &"ironjaw_sturgeon"], "liked": [&"mushrooms", &"bilberries", &"nuts", &"pewter_plate", &"butter"], "disliked": [&"stones", &"wolf_fang", &"arrows"], "hated": [&"slime_gel", &"toxic_silk"],
		"stories": ["I learnt to cook on a ship. We ate the ship, near the end.", "The Tipsy Stag was a barn. The stag was real, and he was not well.",
			"I had a brother who could not stop drinking. That is why I water it, a little. Tell nobody.", "Every night I set one stool more than we need. Somebody always comes in out of the dark. Once it was thee."],
		"close": ["Thy stool is the one by the hearth. I've chased men off it."],
		"quests": [{"at": 40, "item": &"mushrooms", "n": 6, "words": "Six mushrooms and I'll make a pie they'll weep over. In a good way.", "thanks": "Ah, look at those caps! Stay, thou shalt have the first slice.", "reward": &"mushroom_pie", "reward_n": 2},
			{"at": 60, "item": &"wild_garlic", "n": 5, "words": "My mother's stew. I've every part of it but the wild garlic. Five bunches, would'st thou?", "thanks": "...That's it. That's her kitchen. Excuse me. The onions.", "reward": &"hearty_stew", "reward_n": 3, "points": 4}],
		"benefits": [{"at": 40, "kind": "present"}, {"at": 40, "kind": "discount", "share": 0.1}, {"at": 60, "kind": "discount", "share": 0.2}, {"at": 80, "kind": "rare", "item": &"cheese_tart", "n": 4}]},
	&"jocelin": {"pace": 0.9, "traits": [&"greedy", &"gossip", &"curious"], "interests": [&"curious", &"proud", &"greedy"],
		"hobby": "guessing what a thing cost its owner", "fear": "a town where nobody needs anything", "food": &"cheese_tart",
		"loved": [&"lantern_koi", &"dusk_heart", &"book_red", &"wisp_essence"], "liked": [&"pewter_cup", &"wolf_pelt", &"spider_silk", &"book_blue", &"scrolls"], "disliked": [&"hay", &"turnip", &"earthworm"], "hated": [&"mud_carp", &"tattered_leather"],
		"stories": ["I sold my first thing at six. It was my sister's doll. I bought it back at seven, at a loss.", "Every town has a man who says money is not everything. He always owes me some.",
			"I was rich in Bruges. Truly! Then I vouched for a friend. I've not seen him since. Or Bruges.", "I give credit here to all of them. Look in the book: none has paid in full. I write it small so it won't shame them."],
		"close": ["For thee I open the other book. The one with the real prices."],
		"quests": [{"at": 40, "item": &"wolf_pelt", "n": 3, "words": "A lady beyond the forest wants a cloak. Three good wolf pelts and we shall both eat well.", "thanks": "Oh, she'll be the envy of her cousins. Here, thy share.", "reward": &"coin", "reward_n": 60},
			{"at": 60, "item": &"spider_silk", "n": 5, "words": "If I could show them silk, real silk, out of our own wood! Five skeins. No questions about the spiders.", "thanks": "They'll think it came from Cathay. Let them.", "reward": &"coin", "reward_n": 110, "points": 3}],
		"benefits": [{"at": 40, "kind": "discount", "share": 0.08}, {"at": 60, "kind": "secret"}, {"at": 60, "kind": "discount", "share": 0.15}, {"at": 80, "kind": "discount", "share": 0.25}, {"at": 80, "kind": "rare", "item": &"great_tome", "n": 1}]},
	&"tam": {"pace": 1.1, "traits": [&"gentle", &"hardworking", &"superstitious"], "interests": [&"gentle", &"curious", &"hardworking"],
		"hobby": "learning the names of the stars", "fear": "the dark. He never says so", "food": &"barley_porridge",
		"loved": [&"horn_lantern", &"wisp_essence", &"book_blue"], "liked": [&"tallow_candle", &"torch", &"charcoal", &"animal_fat", &"ale"], "disliked": [&"wooden_bucket", &"frozen_gel", &"mud_carp"], "hated": [&"dusk_shard", &"nightbell"],
		"stories": ["Forty fires. I say good night to each. It is only manners.", "That one there is Orion. He is a hunter too. He never catches anything either.",
			"When I was small I was locked in a cellar, for a joke. They forgot. It was two days.", "So I light the lamps. If there's a child awake somewhere, he can see that somebody is up."],
		"close": ["I leave one burning on thy side of the square. It is on nobody's list."],
		"quests": [{"at": 40, "item": &"plant_fiber", "n": 8, "words": "Wicks! I'm out of wicks. Eight bundles of fibre and nobody trips tonight.", "thanks": "That's a hundred good nights in one basket.", "reward": &"torch", "reward_n": 5},
			{"at": 60, "item": &"wisp_essence", "n": 1, "words": "There's a light in the wood that needs no oil. A wisp. If I had but one breath of it, I could make a lamp that never goes out.", "thanks": "Look. Look at it. I shan't be needing the ladder for this one.", "reward": &"horn_lantern", "reward_n": 1, "points": 6}],
		"benefits": [{"at": 40, "kind": "present"}, {"at": 60, "kind": "aid"}, {"at": 80, "kind": "rare", "item": &"horn_lantern", "n": 1}]},
	&"wat": {"pace": 1.0, "traits": [&"patient", &"stubborn", &"cheerful"], "interests": [&"cheerful", &"hardworking", &"stubborn"],
		"hobby": "whittling spoons nobody asked for", "fear": "a tree that falls uphill", "food": &"mushroom_broth",
		"loved": [&"heartwood", &"duskwood", &"axe"], "liked": [&"wooden_bowl", &"ale", &"nuts", &"leather", &"living_bark"], "disliked": [&"stones", &"iron_ore", &"fish_soup"], "hated": [&"torch"],
		"stories": ["Oak, ash, beech. Oak's a grandfather, ash a cousin. Beech never writes.", "I plant one for every one I fell. In spring, mind. In winter I only promise.",
			"I burnt down my father's wood. Eleven years old, with a torch, showing off. It took three days.", "I've planted four thousand and some since. I reckon I'll be even at about seventy."],
		"close": ["There's a young oak by the south gate. I've been calling it by thy name."],
		"quests": [{"at": 40, "item": &"nuts", "n": 5, "words": "Seed! Five handfuls of nuts from the squirrels' own stock. They plant as badly as I do.", "thanks": "There's a grove in this bag. In a hundred years.", "reward": &"logs", "reward_n": 15},
			{"at": 60, "item": &"heartwood", "n": 2, "words": "I want to make one good chair before I die. Two pieces of heartwood.", "thanks": "Sit. Go on. ...Does it creak? It does not creak!", "reward": &"heartwood", "reward_n": 3, "points": 3}],
		"benefits": [{"at": 40, "kind": "present"}, {"at": 60, "kind": "discount", "share": 0.2}, {"at": 80, "kind": "rare", "item": &"duskwood", "n": 3}]},
	&"hodge": {"pace": 1.0, "traits": [&"gentle", &"patient", &"gruff"], "interests": [&"patient", &"gentle", &"generous"],
		"hobby": "playing a pipe to the cows", "fear": "Martinmas, when the pigs go", "food": &"mutton_stew",
		"loved": [&"live_calf", &"live_kid", &"live_lamb"], "liked": [&"hay", &"wooden_bowl", &"ale", &"wool", &"turnip"], "disliked": [&"beef", &"leather", &"boar_tusk"], "hated": [&"wolf_pelt", &"wolf_fang"],
		"stories": ["Cows know a liar. Stand by the red one and tell me thou'rt honest.", "I was a soldier. I was put to mind the baggage oxen. Best company in the army.",
			"At the ford they told me to leave the beasts and run. I could not. Because of that I'm alive, and they are not.", "I don't like to eat meat of a beast I've named. So I named them all. It is a long hungry winter."],
		"close": ["The red cow came to thee before me yesterday. I'm not jealous. ...I'm a little jealous."],
		"quests": [{"at": 40, "item": &"hay", "n": 20, "words": "Twenty armfuls of hay and none of them goes thin before spring.", "thanks": "Hear them chew. That's thanks, that is.", "reward": &"cheese", "reward_n": 3},
			{"at": 60, "item": &"wild_garlic", "n": 4, "words": "The old ewe is poorly. Wild garlic, four bunches, and she'll see the summer.", "thanks": "She's up! She bit me! Oh, bless thee.", "reward": &"wool", "reward_n": 8, "points": 4}],
		"benefits": [{"at": 40, "kind": "present"}, {"at": 60, "kind": "discount", "share": 0.2}, {"at": 80, "kind": "rare", "item": &"live_calf", "n": 1}]},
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
