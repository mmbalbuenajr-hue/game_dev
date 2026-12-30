extends SceneTree
## Makes the town's people (data/town/), what they make that is new (coin, iron, leather, salve, ale) and its recipes.
## Once: existing files are kept. godot --headless --path . --script res://tools/town_data_builder.gd

const H := preload("res://tools/home_data_builder.gd")
const ITEM := "res://data/items/%s.tres"
const FARM := {&"spring": 1.0, &"summer": 1.4, &"autumn": 1.6, &"winter": 0.35, &"long_dusk": 0.15}
const WILD := {&"spring": 1.0, &"summer": 1.1, &"autumn": 1.1, &"winter": 0.7, &"long_dusk": 0.45}
const G := ["spring", "summer", "autumn", "winter", "long_dusk"]
## id: [name, trade, home, workplace, works at, outdoors, needs there, makes, keeps, share, yield, likes, starts with, gold, look, tool, clip, lines]
## look: [hood?, hood tint, chest, legs, hair dark, hair light]
const FOLK := {
	"osric": ["OSRIC", "Farmer", &"farm", &"fields", [], true, [], [
			{"item": &"barley", "count": 3.0, "needs": {}, "seasons": [&"summer", &"autumn"]}, {"item": &"cabbage", "count": 2.5, "needs": {}, "seasons": [&"spring", &"autumn"]},
			{"item": &"carrot", "count": 3.0, "needs": {}, "seasons": [&"spring", &"summer", &"autumn"]}, {"item": &"turnip", "count": 2.5, "needs": {}, "seasons": [&"spring", &"autumn"]},
			{"item": &"leek", "count": 3.0, "needs": {}, "seasons": [&"autumn", &"winter", &"long_dusk"]}, {"item": &"barley_seeds", "count": 1.0, "needs": {}, "seasons": [&"spring", &"summer", &"autumn"]},
			{"item": &"carrot_seeds", "count": 1.0, "needs": {}, "seasons": [&"spring", &"summer", &"autumn"]}],
		{&"barley_seeds": 6, &"carrot_seeds": 6, &"carrot": 4, &"barley": 4}, 0.45, FARM, [&"clay_jug", &"ale"], {&"carrot": 6, &"barley": 6, &"carrot_seeds": 6}, 20,
		[true, "d9c48f", "b8a06a", "8a7a5a", "4a2f18", "7a5230"], "hoe", "tool_chop",
		["GOOD RAIN, FOUL MUD", "THE GRANARY FILLS NOT ITSELF", "A TURNIP NEVER COMPLAINS", "MIND THE FURROWS, SIR!"]],
	"perrin": ["PERRIN", "Fisherman", &"perrin", &"shore", [], true, [&"fish_rack"], [
			{"item": &"mud_carp", "count": 1.6, "needs": {}}, {"item": &"silver_roach", "count": 1.4, "needs": {}}, {"item": &"reed_perch", "count": 1.0, "needs": {}},
			{"item": &"spotted_tench", "count": 0.6, "needs": {}}, {"item": &"earthworm", "count": 2.0, "needs": {}}],
		{&"earthworm": 6, &"mud_carp": 3}, 0.4, {&"spring": 1.1, &"summer": 1.2, &"autumn": 1.0, &"winter": 0.6, &"long_dusk": 0.5}, [&"ale", &"pewter_cup"], {&"mud_carp": 4, &"earthworm": 6}, 18,
		[false, "", "8fa7b8", "6f7c88", "2a2622", "4a443c"], "willow_rod", "",
		["THE GREAT ONES KEEP TO THE DEEP", "SOFTLY! THOU'LT FRIGHT THEM", "OLD MOSSBACK DWELLS THERE. I SWEAR IT.", "FRIDAY FEEDS ME WELL"]],
	"godric": ["GODRIC", "Blacksmith", &"smithy", &"smithy", [&"anvil", &"forge", &"anvil"], false, [&"forge", &"anvil"], [
			{"item": &"iron_ingot", "count": 1.0, "needs": {&"iron_ore": 2, &"charcoal": 1}}, {"item": &"iron_ingot", "count": 1.0, "needs": {&"iron_ore": 2, &"charcoal": 1}},
			{"item": &"iron_tools", "count": 0.5, "needs": {&"iron_ingot": 1, &"sticks": 1}}],
		{&"iron_ore": 6, &"charcoal": 4, &"iron_ingot": 2, &"sticks": 2}, 0.35, {}, [&"ale", &"book_brown"], {&"iron_ore": 8, &"charcoal": 6, &"sticks": 4, &"iron_tools": 1}, 60,
		[false, "", "6d5a4a", "5a5250", "1c1a1a", "34302e"], "pickaxe", "tool_chop",
		["BRING ME IRON AND I'LL MAKE IT SING", "STAND BACK FROM THE SPARKS", "A DULL BLADE MAKES A LONG NIGHT", "THAT SWORD WANTS CARE, SIR"]],
	"hob": ["HOB", "Miner", &"hob", &"quarry", [&"ore_seam"], true, [&"ore_seam"], [
			{"item": &"iron_ore", "count": 2.0, "needs": {}}, {"item": &"stones", "count": 3.0, "needs": {}}, {"item": &"iron_ore", "count": 2.0, "needs": {}}],
		{&"stones": 4}, 0.4, {&"winter": 0.8, &"long_dusk": 0.6}, [&"ale", &"wooden_bowl"], {&"iron_ore": 4, &"stones": 6}, 15,
		[true, "8a8a90", "7a7068", "5c5650", "5a3a20", "8a5c34"], "pickaxe", "tool_chop",
		["THERE'S IRON IN HER YET", "HARK! GOOD ROCK.", "DUST FOR SUPPER AGAIN", "THE HILLS YONDER ARE RED WITH ORE"]],
	"rowan": ["ROWAN", "Hunter", &"lodge", &"lodge", [], true, [&"hide_rack"], [
			{"item": &"boar_meat", "count": 1.6, "needs": {}}, {"item": &"boar_hide", "count": 0.5, "needs": {}}, {"item": &"wolf_pelt", "count": 0.5, "needs": {}},
			{"item": &"leather", "count": 1.0, "needs": {&"boar_hide": 1}}, {"item": &"mushrooms", "count": 1.0, "needs": {}, "seasons": [&"autumn", &"summer"]}],
		{&"boar_meat": 3}, 0.4, WILD, [&"ale", &"leather"], {&"boar_meat": 4, &"wolf_pelt": 1}, 20,
		[true, "6f7f58", "6a6a48", "5f5440", "6a3418", "a05a2c"], "wooden_club", "",
		["WOLVES HUNT IN THREES. SO COUNT.", "WALK EVER DOWNWIND", "THE BOARS ARE FAT THIS YEAR", "SOME GREAT BEAST PASSED IN THE NIGHT"]],
	"aldous": ["ALDOUS", "Alchemist", &"apothecary", &"apothecary", [&"alchemy_table", &"cauldron", &"alchemy_table"], false, [&"alchemy_table"], [
			{"item": &"marshwort", "count": 2.5, "needs": {}}, {"item": &"salve", "count": 1.0, "needs": {&"marshwort": 2}}, {"item": &"salve", "count": 1.0, "needs": {&"marshwort": 2}}],
		{&"marshwort": 6}, 0.3, WILD, [&"book_green", &"scrolls"], {&"marshwort": 8, &"salve": 2}, 30,
		[true, "7a6a98", "6a5c88", "544c60", "8a8680", "c8c4bc"], "", "",
		["TOUCH NOT THE PURPLE ONE", "NIGHTBELLS OPEN ONLY IN THE DARK", "MARSHWORT MENDS MOST ILLS", "SMELL'ST THOU BURNING?"]],
	"bart": ["BART", "Cook", &"tavern", &"tavern", [&"kitchen", &"counter", &"kitchen"], false, [&"kitchen"], [
			{"item": &"fish_soup", "count": 2.0, "needs": {&"any_fish": 1, &"any_veg": 1}}, {"item": &"ale", "count": 3.0, "needs": {&"barley": 2}},
			{"item": &"barley_bread", "count": 2.0, "needs": {&"barley": 2}}, {"item": &"boar_pottage", "count": 2.0, "needs": {&"boar_meat": 1, &"any_veg": 1}}],
		{&"barley": 6, &"carrot": 3, &"ale": 4}, 0.4, {}, [&"pewter_plate", &"clay_jug"], {&"barley": 10, &"carrot": 6, &"mud_carp": 3, &"ale": 6, &"boar_meat": 2}, 35,
		[false, "", "d8cdb8", "7a6048", "7a3a1c", "b8622e"], "", "",
		["SIT, ERE THOU FALLEST", "POTTAGE. 'TIS EVER POTTAGE.", "THE ALE IS FRESH. NIGH FRESH.", "EAT FIRST, THEN HUNT"]],
	"jocelin": ["JOCELIN", "Merchant", &"trading", &"market", [&"market_stall"], false, [&"shop_counter", &"market_stall"], [], {}, 0.0, {}, [&"pewter_cup", &"book_red"], {&"barley": 4}, 260,
		[true, "8c3a34", "9a4438", "5c4a58", "2c1c14", "4c3424"], "", "",
		["WHAT D'YE LACK, GOOD SIR?", "ALL HATH A PRICE. MOST HATH TWO.", "THE CARAVAN COMES AT DAWN", "A BARGAIN, UPON MY SOUL"]],
	"ansel": ["Ansel", "Figurine Carver", &"tavern", &"tavern", [&"shop_counter"], false, [&"shop_counter"], [
			{"item": &"wooden_bowl", "count": 1.0, "needs": {&"sticks": 2}}],
		{&"sticks": 6}, 0.2, {}, [&"ale", &"book_red"], {&"sticks": 12, &"barley_bread": 3}, 90,
		[false, "", "4f6a72", "5a4634", "5a2c16", "8a4a26"], "", "",
		["Every knight starts as a stick.", "The nose is the hard part.", "Wood does not lie. People do.", "This one looks like my uncle."]],
	"tam": ["TAM", "Lamplighter", &"tam", &"tam", [&"fuel_bin"], false, [&"fuel_bin"], [
			{"item": &"torch", "count": 1.0, "needs": {&"sticks": 2, &"plant_fiber": 1}}],
		{&"sticks": 6, &"plant_fiber": 4}, 0.4, {}, [&"book_blue", &"ale"], {&"sticks": 12, &"plant_fiber": 6, &"torch": 2}, 16,
		[true, "b8863c", "8a6a3c", "5a4c3c", "3c2414", "6a4426"], "torch", "",
		["NO DARK CORNER ON MY ROUND", "FORTY FIRES AND BUT TWO FEET", "THE NIGHTS GROW LONG", "LEAVE A LIGHT BURNING"]],
	"wat": ["WAT", "Lumberjack", &"wat", &"kilnyard", [&"chopping_block"], true, [&"chopping_block"], [
			{"item": &"sticks", "count": 3.0, "needs": {}}, {"item": &"plant_fiber", "count": 1.5, "needs": {}}],
		{&"sticks": 2}, 0.6, {}, [&"ale", &"wooden_bowl"], {&"sticks": 4}, 20,
		[true, "b8db9e", "b8db9e", "ffffff", "4d2b1a", "5c3621"], "axe", "tool_chop",
		["MIND THY HEAD!", "OAK IS SLOW, PINE IS QUICK", "THE KILN IS NEVER FULL"]],
}
const GOODS := {
	"coin": ["Gold Coin", "Everyone in town takes it.", 9999, 0], "iron_ore": ["Iron Ore", "Red-brown and heavy. From rusty rocks and the quarry.", 99, 0],
	"iron_ingot": ["Iron Ingot", "Good for tools, blades and mail.", 99, 0], "iron_tools": ["Iron Tools", "Hammer and tongs. Townsfolk work better with them.", 20, 0],
	"leather": ["Leather", "Tanned boar hide.", 99, 0], "salve": ["Marshwort Salve", "Cool on a wound.", 20, 0], "ale": ["Ale", "Brown, warm, and it puts heart in you.", 20, 1],
}


func _initialize() -> void:
	for id: String in GOODS:
		var row: Array = GOODS[id]
		H._item(id, row[0], row[1], row[2], func(item: ItemData) -> void:
			if id == "salve":
				item.kind = ItemData.Kind.FOOD
				item.eat_health = 55.0
			elif id == "ale":
				item.kind = ItemData.Kind.FOOD
				item.eat_health = 5.0
				item.eat_stamina = 30.0)
	H._recipe("trade_iron_ingot", "iron_ingot", 1, &"workbench", "Trades", {"iron_ore": 3, "charcoal": 2})
	H._recipe("trade_leather", "leather", 1, &"workbench", "Trades", {"boar_hide": 1, "marshwort": 1})
	H.build()
	for id: String in FOLK:
		_folk(id, FOLK.keys().find(id))
	var coin := load(ITEM % "coin") as ItemData
	for row: Array in [["goblin", 0.8, 2, 5], ["dusk_goblin", 0.9, 3, 8], ["frostbound_goblin", 0.9, 3, 8]]:
		var path := "res://data/monsters/%s.tres" % row[0]
		var m := load(path) as MonsterData
		if not coin in m.drop_items:
			m.drop_items.append(coin)
			m.drop_chances.append(row[1])
			m.drop_min.append(row[2])
			m.drop_max.append(row[3])
			H._save(m, path)
	var t := load("res://data/world/treasure.tres") as TreasureData
	if not coin in t.items:
		t.items.append(coin)
		t.weights.append(3.0)
		t.lows.append(12)
		t.highs.append(30)
		H._save(t, "res://data/world/treasure.tres")
	print("town data made")
	quit()


func _folk(id: String, order: int) -> void:
	var path := "res://data/town/%s.tres" % id
	if ResourceLoader.exists(path):
		return
	var row: Array = FOLK[id]
	var d := TownsmanData.new()
	d.id = StringName(id)
	d.order = order
	d.display_name = row[0]
	d.trade = row[1]
	d.outgoing = {"osric": 0.6, "perrin": 0.1, "godric": 0.95, "hob": 0.8, "rowan": 0.3, "aldous": 0.2, "bart": 0.7, "jocelin": 0.65, "tam": 0.4, "wat": 0.55, "ansel": 0.8}.get(id, 0.5)
	d.home = row[2]
	d.workplace = row[3]
	d.works_at.assign(row[4])
	d.outdoors = row[5]
	d.needs_pieces.assign(row[6])
	d.makes.assign(row[7])
	d.keeps = row[8]
	d.commons_share = row[9]
	d.season_yield = row[10]
	d.likes.assign(row[11])
	d.starts_with = row[12]
	d.gold = row[13]
	var look: Array = row[14]
	for c: String in (["peasant_hood"] if look[0] else []) + ["linen_tunic", "patched_trousers"]:
		d.clothes.append(load(ITEM % c))
	if look[0]:
		d.hood_tint = Color(String(look[1]))
	d.still = load("res://assets/art/characters/townsfolk/%s_still.png" % d.id)
	d.abed = load("res://assets/art/characters/townsfolk/%s_abed.png" % d.id)
	d.chest_tint = Color(String(look[2]))
	d.legs_tint = Color(String(look[3]))
	d.hair_dark = Color(String(look[4]))
	d.hair_light = Color(String(look[5]))
	d.tool = load(ITEM % row[15]) if row[15] != "" else null
	d.work_clip = row[16]
	d.lines = PackedStringArray(row[17])
	match id:
		"osric":
			d.spots = PackedVector2Array([Vector2(107, 130), Vector2(113, 132), Vector2(119, 129), Vector2(120, 131), Vector2(109, 137), Vector2(118, 136)])
		"perrin":
			d.spots = PackedVector2Array([Vector2(178, 104), Vector2(177, 102)])
		"rowan":
			d.spots = PackedVector2Array([Vector2(94, 112), Vector2(93, 121), Vector2(90, 118), Vector2(95, 101)])
	H._save(d, path)
