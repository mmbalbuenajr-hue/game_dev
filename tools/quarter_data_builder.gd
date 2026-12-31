extends SceneTree
## Makes the data of the new quarter (docs/town.md, docs/jewellery.md): gems, rings and amulets with their recipes at Isolde's, the lute, the
## six people who came with it (data/town/), and what Hob, Wat and the buried chests give since. Existing files are kept.
## godot --headless --path . --script res://tools/quarter_data_builder.gd

const H := preload("res://tools/home_data_builder.gd")
const GEMS := {
	"garnet": ["Garnet", "Red like a small fire. Hob finds them in the quarry; now and then a rock has one."],
	"moonstone": ["Moonstone", "Milk white, and colder at night. Isolde has measured it."],
	"toadstone": ["Toadstone", "People say it grows in the head of a toad. It doesn't. But poison fears it."],
}
## id: [name, what it is, slot, {stats}, {charm}, warm, {what it takes}]
const JEWELS := {
	"ring_garnet": ["Garnet Ring", "Every blow leaves a spark.", ItemData.Slot.RING, {"endurance": -1}, {&"strike_fire": 2.0}, false, {"garnet": 1, "iron_ingot": 1, "coin": 40}],
	"ring_moonstone": ["Moonstone Ring", "Every blow leaves a little frost.", ItemData.Slot.RING, {"endurance": -1}, {&"strike_frost": 2.0}, false, {"moonstone": 1, "iron_ingot": 1, "coin": 40}],
	"ring_boar_tusk": ["Boar-Tusk Band", "Thick as a thumb. Your blows land heavier.", ItemData.Slot.RING, {"mobility": -1}, {&"poise": 0.2}, false, {"boar_tusk": 4, "leather": 1, "coin": 15}],
	"ring_wolf_eye": ["Wolf-Eye Ring", "It looks where you look, a little sooner.", ItemData.Slot.RING, {"precision": 3, "defense": -1}, {}, false, {"wolf_fang": 5, "iron_ingot": 1, "coin": 25}],
	"amulet_amber": ["Amber Amulet", "It holds the warmth of an old summer.", ItemData.Slot.AMULET, {}, {&"max_stamina": 10.0}, true, {"amber_bark": 3, "coin": 40}],
	"amulet_toadstone": ["Toadstone Amulet", "Isolde and Aldous put it in poison. The poison lost.", ItemData.Slot.AMULET, {}, {&"venom": 0.75, &"max_health": 5.0}, false, {"toadstone": 1, "spider_silk": 2, "coin": 30}],
	"amulet_heartwood": ["Heartwood Amulet", "Cut from a tree that would not die.", ItemData.Slot.AMULET, {"mobility": -1}, {&"max_health": 20.0, &"health_regen": 0.3}, false, {"heartwood": 3, "root_fiber": 4, "coin": 30}],
	"amulet_dusk": ["Dusk Amulet", "The Warden's heart, set in silver. It is still warm.", ItemData.Slot.AMULET, {"offense": 2}, {&"dark": 0.35, &"max_health": -10.0}, false, {"dusk_heart": 1, "moonstone": 1, "coin": 80}],
}
## id: data of TownsmanData, by the names of its fields
const FOLK := {
	"edmund": {"name": "Edmund", "trade": "Carpenter", "epithet": "The patient builder", "age": 46, "home": &"edmund", "workplace": &"edmund", "works_at": [&"carpenters_bench"], "needs": [&"carpenters_bench"],
		"makes": [{"item": &"home_stool", "count": 1.0, "needs": {&"logs": 1, &"sticks": 1}}, {"item": &"home_chair", "count": 1.0, "needs": {&"logs": 1, &"sticks": 2}},
			{"item": &"home_round_table", "count": 0.5, "needs": {&"logs": 2}}, {"item": &"home_chest", "count": 0.5, "needs": {&"logs": 2, &"stones": 1}}, {"item": &"wooden_bowl", "count": 1.0, "needs": {&"sticks": 2}}],
		"keeps": {&"logs": 6, &"sticks": 4}, "share": 0.0, "likes": [&"ale", &"iron_tools"], "starts": {&"logs": 8, &"sticks": 8, &"stones": 2, &"home_stool": 1}, "gold": 55, "outgoing": 0.45,
		"evenings": {&"autumn": {&"tavern": 1.4}, &"winter": {&"tavern": 1.3}}, "tool": "wooden_club", "clip": "tool_chop",
		"lines": ["Build it well, and it will outlive us both.", "Fast work falls down.", "Knock on it. Good wood answers.", "That door is not straight."]},
	"garrick": {"name": "Garrick", "trade": "Guard", "epithet": "The retired soldier", "age": 44, "home": &"garrick", "workplace": &"yard", "works_at": [&"training_dummy"], "needs": [&"training_dummy"], "outdoors": true,
		"makes": [], "keeps": {}, "share": 0.0, "likes": [&"ale", &"leather"], "starts": {&"barley_bread": 3}, "gold": 40, "outgoing": 0.35,
		"evenings": {&"spring": {&"stroll": 2.5}, &"summer": {&"stroll": 2.5}, &"autumn": {&"stroll": 2.5}, &"winter": {&"stroll": 2.0}}, "tool": "knight_sword", "clip": "attack_strike",
		"lines": ["Sleep peacefully. I will keep watch.", "Four gates. Four times a day.", "Shield up. Always.", "Quiet is good."]},
	"edith": {"name": "Edith", "trade": "Tailor", "epithet": "The thoughtful weaver", "age": 34, "woman": true, "home": &"edith", "workplace": &"edith", "works_at": [&"loom", &"spinning_wheel", &"loom", &"cutting_table"], "needs": [&"loom"],
		"makes": [{"item": &"linen_tunic", "count": 0.5, "needs": {&"plant_fiber": 2}, "seasons": [&"spring", &"summer"]}, {"item": &"padded_gambeson", "count": 0.5, "needs": {&"wool": 3}, "seasons": [&"autumn", &"winter", &"long_dusk"]},
			{"item": &"peasant_hood", "count": 0.5, "needs": {&"wool": 1}}, {"item": &"patched_trousers", "count": 0.5, "needs": {&"plant_fiber": 2}}, {"item": &"home_rug_small", "count": 0.5, "needs": {&"wool": 2}},
			{"item": &"home_banner", "count": 0.34, "needs": {&"wool": 1, &"sticks": 1}}],
		"keeps": {&"wool": 6, &"plant_fiber": 6}, "share": 0.0, "likes": [&"ale", &"book_red", &"spider_silk"], "starts": {&"wool": 8, &"plant_fiber": 8, &"sticks": 2}, "gold": 60, "outgoing": 0.75,
		"evenings": {&"winter": {&"tavern": 1.3}, &"summer": {&"social": 1.4}}, "tool": "", "clip": "",
		"lines": ["Even a warrior deserves something comfortable to wear.", "Stand still. You have a thread, just there.", "Winter comes. Who still needs a coat?", "Blue. You need something blue."]},
	"oswin": {"name": "Oswin", "trade": "Stablemaster", "epithet": "The free spirit", "age": 28, "home": &"oswin", "workplace": &"stable", "works_at": [], "needs": [], "outdoors": true,
		"spots": [Vector2(144, 118), Vector2(147, 119), Vector2(148, 119), Vector2(145, 119)],
		"makes": [{"item": &"hay", "count": 2.0, "needs": {}, "seasons": [&"spring", &"summer", &"autumn"]}, {"item": &"leather", "count": 0.5, "needs": {&"raw_hide": 1}}],
		"keeps": {&"carrot": 4, &"barley": 4, &"hay": 4}, "share": 0.5, "likes": [&"ale", &"scrolls"], "starts": {&"carrot": 6, &"barley": 4, &"hay": 6}, "gold": 26, "outgoing": 0.8,
		"evenings": {&"spring": {&"stroll": 1.8}, &"summer": {&"stroll": 1.8, &"social": 1.4}}, "tool": "", "clip": "",
		"lines": ["The world is much bigger when you have a good horse under you.", "Stop eating my hat!", "What is behind that hill? Has nobody ever looked?", "Horses never lie. They only bite."]},
	"isolde": {"name": "Isolde", "trade": "Jeweler", "epithet": "The gem perfectionist", "age": 38, "woman": true, "home": &"isolde", "workplace": &"isolde", "works_at": [&"jewellers_bench", &"jewellers_bench", &"bookshelf"], "needs": [&"jewellers_bench"],
		"makes": [{"item": &"ring_garnet", "count": 0.34, "needs": {&"garnet": 1}}, {"item": &"ring_moonstone", "count": 0.34, "needs": {&"moonstone": 1}}, {"item": &"amulet_toadstone", "count": 0.34, "needs": {&"toadstone": 1}},
			{"item": &"pewter_cup", "count": 0.5, "needs": {&"iron_ore": 1}}],
		"keeps": {&"garnet": 2, &"moonstone": 2, &"toadstone": 2, &"iron_ore": 2}, "share": 0.0, "likes": [&"book_blue", &"great_tome", &"spider_silk"], "starts": {&"garnet": 2, &"moonstone": 1, &"toadstone": 1, &"iron_ore": 2}, "gold": 140, "outgoing": 0.15,
		"evenings": {}, "tool": "", "clip": "",
		"lines": ["Beauty is common. True rarity is something else entirely.", "Please do not breathe on that one.", "Quartz. Quartz. Quartz. ...Oh!", "There is a line in it. Everything has a line in it."]},
	"lucan": {"name": "Lucan", "trade": "Bard", "epithet": "The charming storyteller", "age": 26, "home": &"lucan", "workplace": &"lucan", "works_at": [&"desk", &"bookshelf"], "needs": [&"desk"],
		"makes": [{"item": &"scrolls", "count": 0.5, "needs": {&"plant_fiber": 1}}],
		"keeps": {&"plant_fiber": 4}, "share": 0.0, "likes": [&"ale", &"feathers"], "starts": {&"plant_fiber": 6, &"scrolls": 1}, "gold": 12, "outgoing": 1.0,
		"evenings": {}, "tool": "", "clip": "",
		"lines": ["Every legend begins with somebody foolish enough to try.", "What rhymes with boar?", "The one about the goat? Again? With pleasure!", "In the song you are taller."]},
	"barnaby": {"name": "Barnaby", "trade": "Watchman", "epithet": "The sleepy gatekeeper", "age": 30, "home": &"garrick", "workplace": &"yard", "works_at": [], "needs": [], "outdoors": true,
		"spots": [Vector2(152, 161), Vector2(155, 160), Vector2(101, 112), Vector2(166, 112)],
		"makes": [{"item": &"nuts", "count": 0.5, "needs": {}, "seasons": [&"autumn", &"summer"]}, {"item": &"feathers", "count": 0.3, "needs": {}}], "keeps": {}, "share": 0.0, "likes": [&"ale", &"wool"], "starts": {&"barley_bread": 3, &"hay": 2}, "gold": 9, "outgoing": 0.55,
		"evenings": {&"winter": {&"home": 1.6, &"stroll": 0.0}, &"spring": {&"stroll": 0.2}, &"summer": {&"stroll": 0.2, &"social": 1.4}, &"autumn": {&"stroll": 0.2}}, "tool": "", "clip": "",
		"lines": ["Zzz... Halt! Who goes there? ...Oh.", "I am not lazy. I am resting before I get tired.", "Later.", "The gate is fine. I looked at it yesterday."]},
	"wilkin": {"name": "Wilkin", "trade": "Cooper", "epithet": "The thirsty barrel maker", "age": 50, "home": &"tavern", "workplace": &"yard", "works_at": [], "needs": [], "outdoors": true,
		"spots": [Vector2(150, 114), Vector2(141, 106)],
		"makes": [{"item": &"sticks", "count": 0.6, "needs": {}}, {"item": &"mushrooms", "count": 0.4, "needs": {}, "seasons": [&"spring", &"autumn"]}], "keeps": {}, "share": 0.0, "likes": [&"ale", &"boar_pottage"], "starts": {&"barley_bread": 2, &"ale": 1}, "gold": 6, "outgoing": 0.95,
		"evenings": {}, "tool": "", "clip": "",
		"lines": ["Who moved the ground?", "One more. Only one. Then one more.", "I made that barrel. And that one. And I emptied that one.", "Has anybody seen my other shoe?"]},
}


func _initialize() -> void:
	H.build()
	for id: String in GEMS:
		H._item(id, GEMS[id][0], GEMS[id][1], 99, func(_i: ItemData) -> void: pass)
	for id: String in JEWELS:
		var row: Array = JEWELS[id]
		H._item(id, row[0], row[1], 1, func(i: ItemData) -> void:
			i.kind = ItemData.Kind.ARMOR
			i.slot = row[2]
			for s: String in row[3]:
				i.set(s, row[3][s])
			i.charm = row[4]
			i.warm = row[5])
		H._recipe("jewel_" + id, id, 1, &"jeweller", "Rings" if row[2] == ItemData.Slot.RING else "Amulets", row[6])
	H._item("lute", "Old Lute", "Lucan's first one. His name is inside, and now yours is too.", 1, func(i: ItemData) -> void:
		i.held_texture = load("res://assets/art/items/lute.png")
		i.grip = Vector2(8, 7))
	var order := 12
	for id: String in FOLK:
		_person(id, order)
		order += 1
	_add_line("hob", {"item": &"garnet", "count": 0.3, "needs": {}})
	_add_line("hob", {"item": &"moonstone", "count": 0.2, "needs": {}})
	_add_line("hob", {"item": &"toadstone", "count": 0.2, "needs": {}})
	_add_line("wat", {"item": &"logs", "count": 2.0, "needs": {}})
	var t := load("res://data/world/treasure.tres") as TreasureData
	for id: String in GEMS:
		var gem := load("res://data/items/%s.tres" % id) as ItemData
		if not gem in t.items:
			t.items.append(gem)
			t.weights.append(0.6)
			t.lows.append(1)
			t.highs.append(1)
	H._save(t, "res://data/world/treasure.tres")
	print("the new quarter's data made")
	quit()


func _add_line(who: String, line: Dictionary) -> void:
	var path := "res://data/town/%s.tres" % who
	var d := load(path) as TownsmanData
	if d.makes.any(func(l: Dictionary) -> bool: return l["item"] == line["item"]):
		return
	d.makes.append(line)
	H._save(d, path)


func _person(id: String, order: int) -> void:
	var path := "res://data/town/%s.tres" % id
	if ResourceLoader.exists(path):
		return
	var row: Dictionary = FOLK[id]
	var d := TownsmanData.new()
	d.id = StringName(id)
	d.order = order
	d.display_name = row["name"]
	d.trade = row["trade"]
	d.epithet = row["epithet"]
	d.age = row["age"]
	d.woman = row.get("woman", false)
	d.home = row["home"]
	d.workplace = row["workplace"]
	d.works_at.assign(row["works_at"])
	d.needs_pieces.assign(row["needs"])
	d.spots = PackedVector2Array(row.get("spots", []))
	d.outdoors = row.get("outdoors", false)
	d.makes.assign(row["makes"])
	d.keeps = row["keeps"]
	d.commons_share = row["share"]
	d.likes.assign(row["likes"])
	d.starts_with = row["starts"]
	d.gold = row["gold"]
	d.outgoing = row["outgoing"]
	d.evenings = row["evenings"]
	d.portrait = load("res://assets/art/characters/townsfolk/%s_portrait.png" % id)
	d.still = load("res://assets/art/characters/townsfolk/%s_still.png" % id)
	d.abed = load("res://assets/art/characters/townsfolk/%s_abed.png" % id)
	d.tool = load("res://data/items/%s.tres" % row["tool"]) if row["tool"] != "" else null
	d.work_clip = row["clip"]
	d.lines = PackedStringArray(row["lines"])
	H._save(d, path)
