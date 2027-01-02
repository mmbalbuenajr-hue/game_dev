extends SceneTree
## Sword and shield for the three sets made of what monsters leave (Rootwarden, Slimeguard, Wolfpelt), and how the weapons of the sets a workbench knows are made
## (docs/weapons.md "Making them"). Files that are there stay as they are; with `again` they are written anew.
##   godot --headless --path . --script res://tools/weapon_recipes_builder.gd -- again

const ITEM := "res://data/items/%s.tres"
const ART := "res://assets/art/items/%s.png"
const BLADES := {
	"rootwarden": [["Rootwarden Sword", "Old heartwood, hard as iron. Sometimes it grows a leaf."], ["Rootwarden Shield", "Bark and roots, bound while they were still alive."]],
	"slimeguard": [["Slimeguard Sword", "Slime, dried until it cuts. The middle is still wet."], ["Slimeguard Shield", "Blows sink into it and stop."]],
	"wolfpelt": [["Wolfpelt Sword", "Every fang on it came from a wolf that came too close."], ["Wolfpelt Shield", "Thick fur over hard wood. It is warm to hold."]],
}
## What each shape takes, apart from what the set is made of (class: iron, logs, leather, share of the set's own stuff).
const SHAPES := {"sword": [3, 0, 1, 1.0], "shield": [2, 3, 1, 1.0], "greatsword": [6, 0, 2, 1.5], "bow": [1, 5, 2, 1.0], "staff": [1, 4, 1, 1.5], "gauntlet": [4, 0, 3, 1.0], "daggers": [3, 0, 2, 1.0], "spear": [2, 4, 1, 1.0],
	"battleaxe": [5, 2, 1, 1.25]}
## Set -> its name on the workbench, what it is made of: [item, how many]; how much of the iron it needs.
const SETS := {"knight": ["Knight", [], 1.0], "storm": ["Storm", [["moonstone", 3]], 1.0], "raven": ["Raven", [["charcoal", 4]], 1.0], "rootwarden": ["Rootwarden", [["living_bark", 5], ["root_fiber", 4]], 0.34],
	"slimeguard": ["Slimeguard", [["slime_gel", 8], ["slime_core", 2]], 0.34], "wolfpelt": ["Wolfpelt", [["wolf_fang", 6], ["wolf_pelt", 2]], 0.67]}

var again: bool = false


func _initialize() -> void:
	again = OS.get_cmdline_user_args().has("again")
	var grips: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/rig/swords.json"))
	for id: String in BLADES:
		var sword := (load(ITEM % "knight_sword") as ItemData).duplicate() as ItemData
		_name(sword, id + "_sword", BLADES[id][0])
		sword.held_texture = load(ART % (id + "_sword_held"))
		sword.stowed_texture = load(ART % (id + "_sword_sheathed_held"))
		sword.grip = Vector2(grips[id][0], grips[id][1])
		_save(sword, ITEM % (id + "_sword"))
		var shield := (load(ITEM % "thorn_shield") as ItemData).duplicate() as ItemData
		_name(shield, id + "_shield", BLADES[id][1])
		shield.held_texture = load(ART % (id + "_shield_held"))
		shield.held_side = load(ART % (id + "_shield_side"))
		shield.held_back = load(ART % (id + "_shield_back"))
		_save(shield, ITEM % (id + "_shield"))
		var of := load("res://data/sets/%s.tres" % id) as ArmorSet
		var rest := of.weapons.filter(func(w: ItemData) -> bool: return not String(w.id) in [id + "_sword", id + "_shield"])
		of.weapons.assign([load(ITEM % (id + "_sword")), load(ITEM % (id + "_shield"))] + rest)
		ResourceSaver.save(of, of.resource_path)
	var n := 0
	for id: String in SETS:
		for shape: String in SHAPES:
			var item_id := "%s_%s" % [id, shape]
			var path := "res://data/recipes/%s.tres" % item_id
			if ResourceLoader.exists(path) and (not again or shape in ["sword", "shield"] and id in ["storm", "raven"]): # (those two have theirs)
				continue
			var r := Recipe.new()
			r.id = StringName(item_id)
			r.result = load(ITEM % item_id)
			r.category = SETS[id][0]
			var need: Array = [["iron_ingot", roundi(SHAPES[shape][0] * float(SETS[id][2]))], ["logs", SHAPES[shape][1]], ["leather", SHAPES[shape][2]]]
			for own: Array in SETS[id][1]:
				need.append([own[0], ceili(int(own[1]) * float(SHAPES[shape][3]))])
			for what: Array in need:
				if int(what[1]) > 0:
					r.ingredients.append(load(ITEM % what[0]))
					r.amounts.append(int(what[1]))
			ResourceSaver.save(r, path)
			n += 1
	print("three swords, three shields, %d recipes" % n)
	quit()


func _name(item: ItemData, id: String, words: Array) -> void:
	item.id = StringName(id)
	item.display_name = words[0]
	item.description = words[1]
	item.icon = load(ART % id)


func _save(r: Resource, path: String) -> void:
	if ResourceLoader.exists(path) and not again:
		return
	r.take_over_path(path)
	ResourceSaver.save(r, path)
