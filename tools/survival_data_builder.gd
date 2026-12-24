extends SceneTree
## Makes the data for hand crafting, buried treasure, nuts and the fireflies over water: once, existing
## files are kept (designer edits). The scene build calls build(); alone:
## godot --headless --path . --script res://tools/survival_data_builder.gd

const ITEMS := "res://data/items/%s.tres"

## Made with bare hands from the inventory (Recipe.station "hand"): [id, result, how many, {item: amount}].
const HAND_RECIPES := [
	["hand_torch", "torch", 1, {"sticks": 2, "plant_fiber": 1}],
	["hand_sticks", "sticks", 3, {"logs": 1}],
	["hand_club", "wooden_club", 1, {"logs": 2, "plant_fiber": 1}],
	["hand_buckler", "wooden_buckler", 1, {"logs": 3, "plant_fiber": 3}],
	["hand_bucket", "wooden_bucket", 1, {"logs": 3, "sticks": 2}],
	["hand_rod", "willow_rod", 1, {"sticks": 4, "plant_fiber": 3}],
]
## Buried chests: [item, weight, from, to].
## The fort's pieces (Fort), made at the workbench: [item, name, structure, description, {material: amount}].
const FORT := [
	["wooden_wall", "Log Wall", "wall", "Stakes with a walkway on top. Joins its neighbours by itself.", {"logs": 4, "plant_fiber": 1}],
	["wooden_stairs", "Log Stairs", "stairs", "The way up onto a wall. Leans on any free side.", {"logs": 4, "sticks": 2}],
	["wooden_gate", "Log Gate", "gate", "A way through a wall. F opens and shuts it.", {"logs": 6, "stones": 2}],
	["wooden_tower", "Log Tower", "tower", "A roofed lookout for corners. Walk in from the wall.", {"logs": 10, "sticks": 4}],
]
const FORT_COUNT := 999 ## of each in the start kit (for testing)
const TREASURE := [["charcoal", 3.0, 2, 4], ["torch", 2.0, 1, 2], ["earthworm", 2.0, 3, 6], ["wolf_fang", 1.5, 1, 3],
	["slime_core", 1.5, 1, 2], ["living_bark", 1.5, 1, 3], ["heartwood", 1.0, 1, 2], ["marshwort", 2.0, 2, 4],
	["carrot_seeds", 1.5, 3, 6]]


func _initialize() -> void:
	build()
	quit()


static func build() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://data/world"))
	if not ResourceLoader.exists("res://assets/audio/sfx/pant.tres"):
		var pant := AudioStreamRandomizer.new()
		pant.random_pitch = 1.1
		for i in 3:
			pant.add_stream(-1, load("res://assets/audio/sfx/pant_%d.wav" % (i + 1)))
		_save(pant, "res://assets/audio/sfx/pant.tres")
	if not ResourceLoader.exists(ITEMS % "nuts"):
		var nuts := ItemData.new()
		nuts.id = &"nuts"
		nuts.display_name = "Forest Nuts"
		nuts.description = "A squirrel's own store, dropped in a hurry."
		nuts.kind = ItemData.Kind.FOOD
		nuts.max_stack = 99
		nuts.icon = load("res://assets/art/items/nuts.png")
		_save(nuts, ITEMS % "nuts")
	_build_fort()
	for row: Array in HAND_RECIPES:
		var path := "res://data/recipes/%s.tres" % row[0]
		if ResourceLoader.exists(path):
			continue
		var r := Recipe.new()
		r.id = StringName(row[0])
		r.result = load(ITEMS % row[1])
		r.result_count = row[2]
		r.station = &"hand"
		r.category = "By hand"
		for id: String in row[3]:
			r.ingredients.append(load(ITEMS % id))
			r.amounts.append(int(row[3][id]))
		_save(r, path)
	if not ResourceLoader.exists("res://data/world/treasure.tres"):
		var t := TreasureData.new()
		for row: Array in TREASURE:
			t.items.append(load(ITEMS % row[0]))
			t.weights.append(row[1])
			t.lows.append(row[2])
			t.highs.append(row[3])
		_save(t, "res://data/world/treasure.tres")
	if not ResourceLoader.exists("res://data/critters/pond_firefly.tres"):
		var fly := (load("res://data/critters/firefly.tres") as CritterData).duplicate() as CritterData
		fly.id = &"pond_firefly"
		fly.display_name = "Water Firefly"
		fly.habitat = &"water"
		fly.active = [&"night"] as Array[StringName]
		fly.max_near = 12
		fly.wander_radius = 40.0
		_save(fly, "res://data/critters/pond_firefly.tres")


static func _save(res: Resource, path: String) -> void:
	var err := ResourceSaver.save(res, path)
	print(path, " ", error_string(err))


static func _build_fort() -> void:
	var kit := load("res://data/player/start_kit.tres") as StartKit
	var changed := false
	var slot := 25
	for row: Array in FORT:
		if not ResourceLoader.exists(ITEMS % row[0]):
			var item := ItemData.new()
			item.id = StringName(row[0])
			item.display_name = row[1]
			item.description = row[3]
			item.kind = ItemData.Kind.MATERIAL
			item.max_stack = 999
			item.structure = StringName(row[2])
			item.icon = load("res://assets/art/items/%s.png" % row[0])
			_save(item, ITEMS % row[0])
		var path := "res://data/recipes/%s.tres" % row[0]
		if not ResourceLoader.exists(path):
			var r := Recipe.new()
			r.id = StringName(row[0])
			r.result = load(ITEMS % row[0])
			r.station = &"workbench"
			r.category = "Fort"
			for id: String in row[4]:
				r.ingredients.append(load(ITEMS % id))
				r.amounts.append(int(row[4][id]))
			_save(r, path)
		var piece := load(ITEMS % row[0]) as ItemData
		if not piece in kit.items:
			while slot in kit.slots:
				slot += 1
			kit.items.append(piece)
			kit.counts.append(FORT_COUNT)
			kit.slots.append(slot)
			changed = true
	if changed:
		_save(kit, "res://data/player/start_kit.tres")
