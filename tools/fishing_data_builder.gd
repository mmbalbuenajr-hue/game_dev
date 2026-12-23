extends RefCounted
## Makes the fishing data (data/fishing/, plus the fish and rod items in data/items/) from the tables
## below. Like the rest of the build, only files that are missing are made: a designer's edits in the
## .tres files are kept. Called by build_prototype_scenes.gd (_build_items).

const DIR := "res://data/fishing/"
const ITEM_DIR := "res://data/items/"
const ITEM_ART := "res://assets/art/items/"

## Behaviour profiles (FishBehavior): progress_scale, strain, miss_power, struggle_speed, splash /
## leap chances, and the timing phases (FishTimingPhase fields; unlisted ones keep their defaults).
## Each species has its own rhythm, not just bigger numbers: see docs/fishing.md.
const BEHAVIORS := {
	# Common: wide zones, slow steady needles, no surprises.
	"mud_carp": {"progress_scale": 1.0, "strain": 0.0, "splash_chance": 0.05, "phases": [
		{"speed": 120.0, "zone_width": 90.0, "perfect_width": 26.0}]},
	"reed_perch": {"progress_scale": 1.0, "strain": 0.0, "phases": [
		{"speed": 140.0, "acceleration": 6.0, "max_speed": 190.0, "zone_width": 80.0, "perfect_width": 24.0}]},
	"silver_roach": {"progress_scale": 1.05, "strain": 0.0, "phases": [
		{"speed": 175.0, "zone_width": 78.0, "perfect_width": 22.0}]},
	# Uncommon: narrower, a little quicker, the odd change of pace.
	"spotted_tench": {"progress_scale": 0.85, "strain": 0.02, "phases": [
		{"speed": 165.0, "zone_width": 66.0, "perfect_width": 20.0, "slow_down_weight": 1.0, "speed_up_weight": 0.5,
		"event_interval": Vector2(3.5, 5.0)}]},
	"bog_pike": {"progress_scale": 0.85, "strain": 0.03, "splash_chance": 0.25, "phases": [
		{"speed": 195.0, "zone_width": 60.0, "perfect_width": 18.0, "speed_up_weight": 1.0,
		"speed_change": Vector2(1.3, 1.5), "event_interval": Vector2(3.0, 4.5)}]},
	"ashen_bream": {"progress_scale": 0.85, "strain": 0.02, "phases": [
		{"speed": 185.0, "acceleration": -10.0, "min_speed": 110.0, "zone_width": 64.0, "perfect_width": 19.0,
		"slow_down_weight": 0.6, "event_interval": Vector2(3.5, 5.0)}]},
	# Rare: small zones, changing speed, reversals.
	"gloomfin_eel": {"progress_scale": 0.68, "strain": 0.04, "struggle_speed": 1.4, "phases": [
		{"speed": 205.0, "zone_width": 52.0, "perfect_width": 15.0, "reverse_weight": 1.0, "speed_up_weight": 0.5,
		"event_interval": Vector2(2.5, 4.0)}]},
	"barbed_catfish": {"progress_scale": 0.68, "strain": 0.05, "miss_power": 1.2, "phases": [
		{"speed": 175.0, "zone_width": 50.0, "perfect_width": 15.0, "reverse_weight": 0.5, "slow_down_weight": 0.5,
		"pause_weight": 0.6, "event_interval": Vector2(2.5, 4.0)},
		{"from_progress": 0.6, "callout": "IT HUGS THE BOTTOM!", "speed": 160.0, "zone_width": 46.0,
		"perfect_width": 14.0, "pause_weight": 1.0, "reverse_weight": 0.6, "event_interval": Vector2(2.0, 3.0)}]},
	# Epic: tight windows, lively needles, moving zones.
	"ghostscale_trout": {"progress_scale": 0.55, "strain": 0.07, "leap_chance": 0.5, "splash_chance": 0.3, "phases": [
		{"speed": 232.2, "zone_width": 35.8, "perfect_width": 10.8, "zone_move_range": 35.0, "zone_move_speed": 45.0,
		"speed_up_weight": 1.0, "reverse_weight": 1.0, "event_interval": Vector2(2.5, 3.5)},
		{"from_progress": 0.5, "callout": "IT FLICKERS!", "speed": 216.0, "zone_width": 32.9, "perfect_width": 10.0,
		"zone_count": 2, "zone_move_range": 30.0, "zone_move_speed": 40.0, "reverse_weight": 1.0,
		"event_interval": Vector2(2.5, 3.5)}]},
	"lantern_koi": {"progress_scale": 0.55, "strain": 0.08, "leap_chance": 0.4, "phases": [
		{"speed": 194.4, "zone_width": 32.6, "perfect_width": 10.8, "zone_count": 2, "zone_move_range": 25.0,
		"zone_move_speed": 30.0, "slow_down_weight": 0.8, "pause_weight": 0.6, "speed_up_weight": 0.8, "reverse_weight": 0.5, "event_interval": Vector2(2.5, 4.0)}]},
	"ironjaw_sturgeon": {"progress_scale": 0.55, "strain": 0.09, "miss_power": 1.4, "struggle_speed": 1.2, "phases": [
		{"speed": 162.8, "acceleration": 12.0, "max_speed": 280.0, "zone_width": 44.2, "perfect_width": 11.9,
		"zone_shrink": 0.25, "zone_min_scale": 0.55, "speed_up_weight": 1.0, "reverse_weight": 0.4,
		"event_interval": Vector2(3.0, 4.0)},
		{"from_progress": 0.6, "callout": "IT RAMS THE BANK!", "speed": 241.5, "zone_width": 40.8,
		"perfect_width": 11.0, "zone_shrink": 0.3, "zone_min_scale": 0.5, "speed_up_weight": 1.0,
		"reverse_weight": 0.8, "event_interval": Vector2(2.5, 3.5)}]},
	# Legendary: four phases, then a final challenge.
	"old_mossback": {"progress_scale": 0.42, "strain": 0.1, "miss_power": 1.5, "struggle_speed": 1.35,
		"leap_chance": 0.4, "splash_chance": 0.35, "phases": [
		{"callout": "THE OLD ONE STIRS...", "speed": 178.2, "zone_width": 37.4, "perfect_width": 10.1,
		"reverse_weight": 0.6, "pause_weight": 0.4, "event_interval": Vector2(2.5, 3.5)},
		{"from_progress": 0.35, "callout": "IT DIVES DEEP!", "speed": 237.6, "acceleration": 10.0, "max_speed": 300.0,
		"zone_width": 34.3, "perfect_width": 9.4, "zone_move_range": 30.0, "zone_move_speed": 40.0,
		"speed_up_weight": 0.8, "reverse_weight": 0.8, "event_interval": Vector2(2.0, 3.0)},
		{"from_progress": 0.68, "callout": "IT THRASHES!", "speed": 264.6, "zone_width": 32.8, "perfect_width": 8.6,
		"zone_count": 2, "zone_shrink": 0.3, "zone_min_scale": 0.55, "reverse_weight": 1.0, "pause_weight": 0.5,
		"speed_up_weight": 0.6, "event_interval": Vector2(1.8, 2.8)},
		{"from_progress": 0.9, "callout": "FINAL PULL! HIT EVERY MARK!", "speed": 205.2, "zone_width": 26.5,
		"perfect_width": 7.8, "zone_count": 3, "clear_all_zones": true, "reverse_weight": 0.5,
		"warning_time": 0.8, "event_interval": Vector2(3.0, 4.0)}]},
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
	["linen_line", "Linen Line", {"strength": 1.0, "tension_recovery": 0.03, "miss_resistance": 0.0, "break_warning": 1.2}],
	["braided_silk_line", "Braided Silk Line", {"strength": 1.4, "tension_recovery": 0.04, "miss_resistance": 0.25,
		"break_warning": 1.8}],
]
const HOOKS := [
	["bent_hook", "Bent Hook", {"reaction_window": 0.65, "escape_resistance": 0.0}],
	["barbed_hook", "Barbed Hook", {"reaction_window": 0.85, "escape_resistance": 0.35}],
]
## [rod id = item id, item name, line, hook, fields, description]
const RODS := [
	["willow_rod", "Willow Rod", "linen_line", "bent_hook",
		{"min_cast": 24.0, "max_cast": 92.0, "charge_time": 1.1, "progress_multiplier": 1.0, "zone_size_multiplier": 1.0,
		"flexibility": 1.0, "length": 21.0, "wood_color": Color("92784b"), "wood_light": Color("b8a070"),
		"grip_color": Color("614030"), "binding_color": Color("573928")},
		"A springy willow pole with linen line on a wooden winder and a bent hook. Reaches the shallows and the middle waters (deep water from the boat)."],
	["ironwood_rod", "Ironwood Rod", "braided_silk_line", "barbed_hook",
		{"min_cast": 24.0, "max_cast": 150.0, "charge_time": 1.25, "progress_multiplier": 1.2,
		"zone_size_multiplier": 1.15, "flexibility": 1.35, "length": 25.0, "wood_color": Color("4d311f"),
		"wood_light": Color("824b39"), "grip_color": Color("2c2416"), "binding_color": Color("8b878e")},
		"Dark ironwood bound with iron, silk line and a barbed hook. Casts far, reels harder and widens the marks."],
]
const BAITS := [
	["earthworm", "Earthworm", {"wait_multiplier": 0.6},
		{&"mud_carp": 1.4, &"spotted_tench": 1.5, &"barbed_catfish": 1.4, &"old_mossback": 1.2},
		[1.0, 1.0, 1.15, 1.15, 1.0]],
]

## Areas: [id, name, kind, shallow_max, medium_max, bite_wait, {depth: [[fish, weight]...], population, regrow}]
const AREAS := [
	# Ponds have no deep water (deep water is fished from a boat, and the boat is on the lake): the middle
	# band runs to the pond's centre and holds the pond's pike, eels and catfish.
	["pond", "Forest Pond", 0, 2.0, 99.0, Vector2(4.0, 9.0), {
		"shallow": [[["mud_carp", 50], ["reed_perch", 35], ["silver_roach", 15]], 14, 7],
		"medium": [[["silver_roach", 30], ["reed_perch", 20], ["spotted_tench", 25], ["bog_pike", 18],
			["gloomfin_eel", 5], ["barbed_catfish", 4]], 12, 6],
		"deep": [[["bog_pike", 40], ["gloomfin_eel", 30], ["barbed_catfish", 30]], 4, 2],
	}],
	["lake", "Duskmere Lake", 1, 2.0, 4.5, Vector2(5.0, 11.0), {
		"shallow": [[["mud_carp", 30], ["reed_perch", 30], ["silver_roach", 25], ["spotted_tench", 15]], 20, 10],
		"medium": [[["silver_roach", 15], ["spotted_tench", 20], ["ashen_bream", 25], ["bog_pike", 20],
			["gloomfin_eel", 5], ["barbed_catfish", 3]], 16, 8],
		"deep": [[["barbed_catfish", 28], ["gloomfin_eel", 18], ["bog_pike", 6], ["ghostscale_trout", 22],
			["lantern_koi", 14], ["ironjaw_sturgeon", 16], ["old_mossback", 5]], 10, 4],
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
			if key == "phases":
				continue
			b.set(key, fields[key])
		for spec: Dictionary in fields["phases"]:
			var ph := FishTimingPhase.new()
			for key: String in spec:
				ph.set(key, spec[key])
			b.phases.append(ph)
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
