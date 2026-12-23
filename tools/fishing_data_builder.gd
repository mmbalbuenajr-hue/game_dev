extends RefCounted
## Makes the fishing data (data/fishing/, plus the fish and rod items in data/items/) from the tables
## below. Like the rest of the build, only files that are missing are made: a designer's edits in the
## .tres files are kept. Called by build_prototype_scenes.gd (_build_items).

const DIR := "res://data/fishing/"
const ITEM_DIR := "res://data/items/"
const ITEM_ART := "res://assets/art/items/"

## Behaviour profiles: [id, {field: value}] (FishBehavior; unlisted fields keep their defaults).
## Pattern: 0 wander, 1 zigzag, 2 circle, 3 dart, 4 dive.
const BEHAVIORS := {
	"mud_carp": {"pattern": 0, "pull_strength": 0.3, "turn_interval": Vector2(2.4, 3.4), "turn_rate": 70.0,
		"course_spread": 60.0, "swim_speed": 10.0, "stamina": 2.1, "exhausted_time": 2.6, "refill_fraction": 0.35,
		"reel_resistance": 2.8, "pull_away": 0.04, "splash_chance": 0.1},
	"reed_perch": {"pattern": 0, "pull_strength": 0.34, "turn_interval": Vector2(1.8, 2.8), "turn_rate": 100.0,
		"swim_speed": 13.0, "stamina": 1.7, "exhausted_time": 2.2, "refill_fraction": 0.35, "reel_resistance": 2.5,
		"pull_away": 0.05},
	"silver_roach": {"pattern": 3, "pull_strength": 0.32, "turn_interval": Vector2(1.6, 2.6), "turn_rate": 120.0,
		"swim_speed": 15.0, "stamina": 1.9, "exhausted_time": 2.2, "refill_fraction": 0.35, "reel_resistance": 2.7,
		"pull_away": 0.05},
	"spotted_tench": {"pattern": 0, "alt_pattern": 1, "alt_pattern_chance": 0.3, "pull_strength": 0.45,
		"turn_interval": Vector2(1.4, 2.4), "turn_rate": 110.0, "swim_speed": 12.0, "stamina": 2.6, "exhausted_time": 2.0,
		"recovers": true, "recover_time": 1.2, "recover_rate": 0.5, "refill_fraction": 0.45, "reel_resistance": 3.5,
		"pull_away": 0.06, "splash_chance": 0.15},
	"bog_pike": {"pattern": 3, "pull_strength": 0.55, "turn_interval": Vector2(1.2, 2.0), "turn_rate": 150.0,
		"swim_speed": 18.0, "stamina": 2.9, "exhausted_time": 1.8, "recovers": true, "recover_time": 1.2,
		"recover_rate": 0.6, "refill_fraction": 0.45, "reel_resistance": 3.5, "pull_away": 0.07, "splash_chance": 0.25},
	"ashen_bream": {"pattern": 2, "pull_strength": 0.5, "turn_interval": Vector2(1.5, 2.5), "turn_rate": 100.0,
		"swim_speed": 12.0, "stamina": 2.7, "exhausted_time": 2.0, "recovers": true, "recover_time": 1.4,
		"recover_rate": 0.5, "refill_fraction": 0.45, "reel_resistance": 3.7, "pull_away": 0.06},
	"gloomfin_eel": {"pattern": 1, "pull_strength": 0.6, "turn_interval": Vector2(1.0, 1.6), "turn_rate": 180.0,
		"course_spread": 110.0, "swim_speed": 16.0, "stamina": 3.4, "exhausted_time": 1.8, "recovers": true,
		"recover_time": 1.3, "recover_rate": 0.7, "refill_fraction": 0.5, "reel_resistance": 3.6, "pull_away": 0.05,
		"dash_chance": 0.25, "dash_power": 1.9, "dash_cooldown": 3.5, "splash_chance": 0.2},
	"barbed_catfish": {"pattern": 4, "alt_pattern": 0, "alt_pattern_chance": 0.3, "pull_strength": 0.7,
		"turn_interval": Vector2(1.6, 2.6), "turn_rate": 120.0, "swim_speed": 13.0, "stamina": 4.2, "exhausted_time": 2.0,
		"recovers": true, "recover_time": 1.4, "recover_rate": 0.7, "refill_fraction": 0.5, "reel_resistance": 4.4,
		"pull_away": 0.08, "dash_chance": 0.2, "dash_power": 2.0, "splash_chance": 0.2},
	"ghostscale_trout": {"pattern": 2, "alt_pattern": 3, "alt_pattern_chance": 0.45, "pull_strength": 0.75,
		"turn_interval": Vector2(0.9, 1.6), "turn_rate": 200.0, "course_spread": 120.0, "swim_speed": 20.0,
		"stamina": 7.1, "exhausted_time": 1.8, "recovers": true, "recover_time": 1.4, "recover_rate": 0.9,
		"refill_fraction": 0.5, "reel_resistance": 7.5, "pull_away": 0.09, "dash_chance": 0.3, "dash_power": 2.2,
		"splash_chance": 0.3, "jump_chance": 0.5},
	"lantern_koi": {"pattern": 2, "alt_pattern": 1, "alt_pattern_chance": 0.4, "pull_strength": 0.7,
		"turn_interval": Vector2(1.0, 1.8), "turn_rate": 170.0, "course_spread": 130.0, "swim_speed": 16.0,
		"stamina": 7.3, "exhausted_time": 2.0, "recovers": true, "recover_time": 1.5, "recover_rate": 0.8,
		"refill_fraction": 0.5, "reel_resistance": 7.7, "pull_away": 0.08, "dash_chance": 0.25, "dash_power": 2.0,
		"splash_chance": 0.25, "jump_chance": 0.4},
	"ironjaw_sturgeon": {"pattern": 4, "alt_pattern": 1, "alt_pattern_chance": 0.35, "pull_strength": 0.9,
		"turn_interval": Vector2(1.4, 2.2), "turn_rate": 110.0, "swim_speed": 14.0, "stamina": 7.8, "exhausted_time": 2.2,
		"recovers": true, "recover_time": 1.6, "recover_rate": 0.9, "refill_fraction": 0.5, "reel_resistance": 7.8,
		"pull_away": 0.09, "dash_chance": 0.25, "dash_power": 1.8, "final_struggle": true, "final_at": 0.85,
		"final_time": 3.0, "final_power": 1.25, "final_stamina": 0.6, "splash_chance": 0.25},
	"old_mossback": {"pattern": 4, "alt_pattern": 2, "alt_pattern_chance": 0.5, "pull_strength": 1.0,
		"turn_interval": Vector2(1.0, 1.8), "turn_rate": 160.0, "course_spread": 130.0, "swim_speed": 18.0,
		"stamina": 9.6, "exhausted_time": 2.0, "recovers": true, "recover_time": 1.6, "recover_rate": 1.0,
		"refill_fraction": 0.55, "reel_resistance": 10.5, "pull_away": 0.1, "dash_chance": 0.4, "dash_power": 2.4,
		"dash_warning": 0.6, "dash_cooldown": 2.6, "final_struggle": true, "final_at": 0.8, "final_time": 5.0,
		"final_power": 1.6, "final_stamina": 0.9, "splash_chance": 0.35, "jump_chance": 0.35},
}

## Fish: [id, name, rarity 0-4, silhouette, shadow tint, weight kg min/max, phases, description].
const FISH := [
	["mud_carp", "Mud Carp", 0, "fish_m", Color(0.16, 0.15, 0.1, 0.55), Vector2(0.6, 2.8), [],
		"A slow, bronze-sided carp that grubs in the silt. Hearty in a stew."],
	["reed_perch", "Reed Perch", 0, "fish_s", Color(0.13, 0.16, 0.11, 0.5), Vector2(0.2, 0.9), [],
		"Barred green perch that hide among the reeds. Bony, but sweet."],
	["silver_roach", "Silver Roach", 0, "fish_s", Color(0.17, 0.18, 0.18, 0.5), Vector2(0.1, 0.6), [],
		"A quick little silver fish with red eyes. Good bait for bigger things."],
	["spotted_tench", "Spotted Tench", 1, "fish_m", Color(0.12, 0.16, 0.1, 0.58), Vector2(0.8, 3.0), [],
		"Slime-green and freckled with gold. Folk say its slime heals cuts."],
	["bog_pike", "Bog Pike", 1, "fish_l", Color(0.12, 0.14, 0.1, 0.6), Vector2(1.5, 6.0), [],
		"A long ambush hunter with a mouth full of needles. Mind your fingers."],
	["ashen_bream", "Ashen Bream", 1, "fish_m", Color(0.17, 0.17, 0.17, 0.55), Vector2(0.8, 3.5), [],
		"A deep-bodied grey bream that circles the middle waters in shoals."],
	["gloomfin_eel", "Gloomfin Eel", 2, "eel", Color(0.08, 0.09, 0.1, 0.62), Vector2(0.8, 3.2), [],
		"A black eel that twists like smoke. Its oil burns with a blue flame."],
	["barbed_catfish", "Barbed Catfish", 2, "fish_l", Color(0.1, 0.09, 0.07, 0.65), Vector2(2.0, 9.0), [],
		"Whiskered bottom-dweller with venomous spines on its fins."],
	["ghostscale_trout", "Ghostscale Trout", 3, "fish_l", Color(0.3, 0.33, 0.36, 0.45), Vector2(1.5, 5.5), [],
		"Its scales are nearly clear; you can see the bones through them. Leaps when hooked."],
	["lantern_koi", "Lantern Koi", 3, "fish_m", Color(0.42, 0.3, 0.12, 0.5), Vector2(1.0, 4.0), [&"dusk", &"night"],
		"A koi that glows faintly gold after dark. Alchemists pay well for its scales."],
	["ironjaw_sturgeon", "Ironjaw Sturgeon", 3, "fish_xl", Color(0.1, 0.11, 0.11, 0.65), Vector2(8.0, 30.0), [],
		"Armoured with bony plates, older than the forest's oldest oaks. Pulls like an ox."],
	["old_mossback", "Old Mossback", 4, "fish_xl", Color(0.08, 0.12, 0.07, 0.72), Vector2(40.0, 90.0), [],
		"The giant catfish of Duskmere, green with moss and older than the camp. Few have seen it; none have kept it."],
]

## Lines, hooks, rods, baits.
const LINES := [
	["linen_line", "Linen Line", {"strength": 1.0, "tension_recovery": 0.9, "durability": 0.9}],
	["braided_silk_line", "Braided Silk Line", {"strength": 1.35, "tension_recovery": 1.15, "durability": 1.4}],
]
const HOOKS := [
	["bent_hook", "Bent Hook", {"reaction_window": 0.65, "hold": 0.0}],
	["barbed_hook", "Barbed Hook", {"reaction_window": 0.85, "hold": 0.35}],
]
## [rod id = item id, item name, line, hook, fields, description]
const RODS := [
	["willow_rod", "Willow Rod", "linen_line", "bent_hook",
		{"min_cast": 24.0, "max_cast": 92.0, "charge_time": 1.1, "reel_speed": 1.0, "counter_effectiveness": 1.0,
		"flexibility": 1.0, "length": 21.0, "wood_color": Color("92784b"), "wood_light": Color("b8a070"),
		"grip_color": Color("614030")},
		"A springy willow rod with linen line and a bent hook. Reaches the shallows and the middle of a pond."],
	["ironwood_rod", "Ironwood Rod", "braided_silk_line", "barbed_hook",
		{"min_cast": 24.0, "max_cast": 150.0, "charge_time": 1.25, "reel_speed": 1.25, "counter_effectiveness": 1.2,
		"flexibility": 1.35, "tolerance_bonus": 5.0, "length": 25.0, "wood_color": Color("4d311f"),
		"wood_light": Color("824b39"), "grip_color": Color("2c2416")},
		"Dark ironwood, silk line and a barbed hook. Casts far enough to reach deep water."],
]
const BAITS := [
	["earthworm", "Earthworm", {"wait_multiplier": 0.6},
		{&"mud_carp": 1.4, &"spotted_tench": 1.5, &"barbed_catfish": 1.4, &"old_mossback": 1.2},
		[1.0, 1.0, 1.15, 1.15, 1.0]],
]

## Areas: [id, name, kind, shallow_max, medium_max, bite_wait, {depth: [[fish, weight]...], population, regrow}]
const AREAS := [
	["pond", "Forest Pond", 0, 2.0, 4.0, Vector2(4.0, 9.0), {
		"shallow": [[["mud_carp", 50], ["reed_perch", 35], ["silver_roach", 15]], 14, 7],
		"medium": [[["silver_roach", 30], ["reed_perch", 20], ["spotted_tench", 25], ["bog_pike", 15],
			["gloomfin_eel", 6]], 10, 5],
		"deep": [[["bog_pike", 40], ["gloomfin_eel", 30], ["barbed_catfish", 30]], 4, 2],
	}],
	["lake", "Duskmere Lake", 1, 2.0, 4.5, Vector2(5.0, 11.0), {
		"shallow": [[["mud_carp", 30], ["reed_perch", 30], ["silver_roach", 25], ["spotted_tench", 15]], 20, 10],
		"medium": [[["silver_roach", 15], ["spotted_tench", 20], ["ashen_bream", 25], ["bog_pike", 20],
			["gloomfin_eel", 12], ["barbed_catfish", 8], ["lantern_koi", 4]], 16, 8],
		"deep": [[["barbed_catfish", 28], ["gloomfin_eel", 14], ["bog_pike", 10], ["ghostscale_trout", 22],
			["lantern_koi", 10], ["ironjaw_sturgeon", 16], ["old_mossback", 5]], 10, 4],
	}],
]


static func build() -> void:
	for sub in ["behaviors", "fish", "lines", "hooks", "rods", "baits", "areas"]:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR + sub))
	if not ResourceLoader.exists(DIR + "rules.tres"):
		_save(FishingRules.new(), DIR + "rules.tres")
	for id: String in BEHAVIORS:
		var path := DIR + "behaviors/%s.tres" % id
		if ResourceLoader.exists(path):
			continue
		var b := FishBehavior.new()
		var fields: Dictionary = BEHAVIORS[id]
		for key: String in fields:
			b.set(key, fields[key])
		_save(b, path)
	for row: Array in FISH:
		var id: String = row[0]
		var item_path := ITEM_DIR + id + ".tres"
		if not ResourceLoader.exists(item_path):
			var item := ItemData.new()
			item.id = StringName(id)
			item.display_name = row[1]
			item.kind = ItemData.Kind.FOOD
			item.max_stack = 20
			item.description = row[7]
			item.icon = load(ITEM_ART + id + ".png")
			_save(item, item_path)
		var path := DIR + "fish/%s.tres" % id
		if ResourceLoader.exists(path):
			continue
		var f := FishData.new()
		f.id = StringName(id)
		f.display_name = row[1]
		f.rarity = row[2]
		f.silhouette = StringName(row[3])
		f.shadow_tint = row[4]
		f.weight_range = row[5]
		f.active_phases.assign(row[6])
		f.description = row[7]
		f.behavior = load(DIR + "behaviors/%s.tres" % id)
		f.item = load(item_path)
		_save(f, path)
	for row: Array in LINES:
		_make(FishingLineData.new(), DIR + "lines/%s.tres" % row[0], row[0], row[1], row[2])
	for row: Array in HOOKS:
		_make(FishingHookData.new(), DIR + "hooks/%s.tres" % row[0], row[0], row[1], row[2])
	for row: Array in RODS:
		var path := DIR + "rods/%s.tres" % row[0]
		if not ResourceLoader.exists(path):
			var rod := FishingRodData.new()
			rod.id = StringName(row[0])
			rod.line = load(DIR + "lines/%s.tres" % row[2])
			rod.hook = load(DIR + "hooks/%s.tres" % row[3])
			var fields: Dictionary = row[4]
			for key: String in fields:
				rod.set(key, fields[key])
			_save(rod, path)
		var item_path := ITEM_DIR + String(row[0]) + ".tres"
		if not ResourceLoader.exists(item_path):
			var item := ItemData.new()
			item.id = StringName(row[0])
			item.display_name = row[1]
			item.kind = ItemData.Kind.TOOL
			item.max_stack = 1
			item.tool = &"rod"
			item.description = row[5]
			item.icon = load(ITEM_ART + String(row[0]) + ".png")
			item.fishing_rod = load(path)
			_save(item, item_path)
	for row: Array in BAITS:
		var path := DIR + "baits/%s.tres" % row[0]
		if not ResourceLoader.exists(path):
			var bait := BaitData.new()
			bait.id = StringName(row[0])
			bait.display_name = row[1]
			var fields: Dictionary = row[2]
			for key: String in fields:
				bait.set(key, fields[key])
			bait.species = row[3]
			bait.rarity_multipliers = PackedFloat32Array(row[4])
			_save(bait, path)
		var item := load(ITEM_DIR + String(row[0]) + ".tres") as ItemData
		if item and item.bait == null:
			item.bait = load(path)
			_save(item, ITEM_DIR + String(row[0]) + ".tres")
	for row: Array in AREAS:
		var path := DIR + "areas/%s.tres" % row[0]
		if ResourceLoader.exists(path):
			continue
		var area := WaterAreaData.new()
		area.id = StringName(row[0])
		area.display_name = row[1]
		area.kind = row[2]
		area.shallow_max = row[3]
		area.medium_max = row[4]
		area.bite_wait = row[5]
		var tables: Dictionary = row[6]
		for depth: String in tables:
			var spec: Array = tables[depth]
			var table := FishTable.new()
			var weights := PackedFloat32Array()
			for pair: Array in spec[0]:
				table.fish.append(load(DIR + "fish/%s.tres" % pair[0]))
				weights.append(float(pair[1]))
			table.weights = weights
			table.population = spec[1]
			table.regrow_per_day = spec[2]
			area.set(depth, table)
		_save(area, path)


static func _make(res: Resource, path: String, id: String, display_name: String, fields: Dictionary) -> void:
	if ResourceLoader.exists(path):
		return
	res.set(&"id", StringName(id))
	res.set(&"display_name", display_name)
	for key: String in fields:
		res.set(key, fields[key])
	_save(res, path)


static func _save(res: Resource, path: String) -> void:
	var err := ResourceSaver.save(res, path)
	print("%s -> %s" % [path, error_string(err)])
	res.take_over_path(path)
