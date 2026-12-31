extends SceneTree
## What the peoples of the forest and their giants leave is good for (docs/factions.md "What it is for"): Isolde's rings and amulets, and iron and leather
## out of it at the workbench. Existing files are kept.   godot --headless --path . --script res://tools/trophy_builder.gd

const H := preload("res://tools/home_data_builder.gd")
## id: [name, about, a ring?, stats, charm, warm, made of]
const JEWELS := {
	"ring_captain": ["Captain's Band", "He counted to a hundred. You counted one more.", true, {"offense": 1}, {&"poise": 0.15}, false, {"hobgoblin_badge": 1, "crude_iron": 4, "coin": 20}],
	"ring_bone": ["Knuckle Ring", "It used to be a finger. Now it is around one.", true, {"mobility": -1}, {&"strike_bone": 2.0}, false, {"old_bone": 8, "grave_iron": 2, "coin": 25}],
	"ring_ghost": ["Wraith Ring", "It is only there when you look at it.", true, {"endurance": -1}, {&"strike_dark": 2.0}, false, {"ghost_dust": 5, "moonstone": 1, "coin": 45}],
	"ring_alpha": ["Alpha's Ring", "Dogs step aside. Wolves think about it.", true, {"mobility": 3, "defense": -1}, {}, false, {"alpha_fang": 1, "wolf_pelt": 3, "coin": 40}],
	"ring_ogre": ["Ogre-Tooth Ring", "Too big for any finger. Isolde made it fit.", true, {"mobility": -2}, {&"poise": 0.3}, false, {"ogre_tooth": 2, "orc_iron": 3, "coin": 40}],
	"ring_leech": ["Leech Ring", "It drinks a little with every blow.", true, {"endurance": -1}, {&"strike_blood": 2.0}, false, {"leech_gland": 4, "iron_ingot": 1, "coin": 35}],
	"ring_brood": ["Broodmother's Ring", "Cut from her fang. It never got dry.", true, {"endurance": -1}, {&"strike_poison": 3.0}, false, {"brood_fang": 1, "venom_gland": 3, "coin": 70}],
	"ring_chitin": ["Shell Ring", "Light as wood, hard as iron.", true, {"defense": 3, "mobility": -1}, {}, false, {"chitin_plate": 4, "spider_silk": 3, "coin": 30}],
	"ring_blood": ["Bloodbound Ring", "It is warm. It beats, if you hold it to your ear. Don't.", true, {"offense": 3}, {&"max_health": -15.0}, false, {"blood_shard": 5, "orc_iron": 2, "coin": 80}],
	"amulet_bear": ["Bear-Claw Amulet", "Six claws on a string. Winter keeps away.", false, {}, {&"max_health": 10.0}, true, {"bear_claw": 6, "bear_pelt": 1, "coin": 35}],
	"amulet_sap": ["Weeping Amulet", "The sick forest left you something: it knows you now.", false, {}, {&"strike_nature": 2.0, &"venom": 0.35}, false, {"weeping_sap": 5, "foul_spore": 3, "coin": 40}],
	"amulet_troll": ["Troll-Blood Amulet", "Small cuts close while you look at them.", false, {"precision": -1}, {&"health_regen": 0.6}, false, {"troll_blood": 3, "iron_ingot": 1, "coin": 50}],
	"amulet_scale": ["Mire-Scale Amulet", "It shines like deep water.", false, {}, {&"strike_water": 2.0, &"stamina_regen": 1.0}, false, {"mire_scale": 8, "bog_pearl": 1, "coin": 45}],
	"amulet_shell": ["Shellback Amulet", "As old as the river. It will be here after you, too.", false, {"defense": 5, "mobility": -2}, {&"max_health": 10.0}, false, {"shell_plate": 4, "bog_pearl": 1, "coin": 70}],
	"amulet_oath": ["Oathkeeper's Amulet", "Stand here until I come back. This time somebody did.", false, {"defense": 3}, {&"strike_holy": 2.0, &"dark": 0.2}, false, {"broken_oath": 1, "ghost_dust": 4, "coin": 90}],
	"amulet_treant": ["Heart of the Old Tree", "It beats once an hour. You get used to it.", false, {"mobility": -1}, {&"max_health": 30.0, &"health_regen": 0.4}, false, {"treant_heart": 1, "weeping_sap": 3, "coin": 90}],
	"amulet_overlord": ["Overlord's Amulet", "One spike of his crown. The clans will hear of it.", false, {"offense": 4, "defense": -1}, {&"poise": 0.1}, false, {"overlord_crown": 1, "orc_iron": 6, "coin": 100}],
	"amulet_drowned": ["Drowned King's Amulet", "Hold your breath. It helps, a little.", false, {"defense": -1}, {&"strike_water": 3.0, &"max_stamina": 20.0}, false, {"drowned_crown": 1, "bog_pearl": 2, "coin": 100}],
}
## [name of the recipe, what comes out, how many, what it takes]
const TRADES := [["trade_orc_iron", "iron_ingot", 1, {"orc_iron": 2, "charcoal": 1}], ["trade_grave_iron", "iron_ingot", 1, {"grave_iron": 3, "charcoal": 1}], ["trade_bear_pelt", "leather", 3, {"bear_pelt": 1}]]


func _initialize() -> void:
	for id: String in JEWELS:
		var row: Array = JEWELS[id]
		H._item(id, row[0], row[1], 1, func(i: ItemData) -> void:
			i.kind = ItemData.Kind.ARMOR
			i.slot = ItemData.Slot.RING if row[2] else ItemData.Slot.AMULET
			for s: String in row[3]:
				i.set(s, row[3][s])
			i.charm = row[4]
			i.warm = row[5])
		H._recipe("jewel_" + id, id, 1, &"jeweller", "Rings" if row[2] else "Amulets", row[6])
	var like := load("res://data/recipes/trade_leather.tres") as Recipe
	for q: Array in TRADES:
		H._recipe(q[0], q[1], q[2], like.station, like.category, q[3])
	quit()
