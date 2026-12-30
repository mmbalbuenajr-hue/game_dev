extends SceneTree
## Puts the swords' pictures (tools/make_swords.py) on the items: in hand, in the scabbard, in the bag, and where the hand holds them.
##   godot --headless --path . --script res://tools/swords_builder.gd      (after an import)


func _initialize() -> void:
	var grips: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/rig/swords.json"))
	for set_: String in grips:
		var path := "res://data/items/%s_sword.tres" % set_
		var item := load(path) as ItemData
		item.held_texture = load("res://assets/art/items/%s_sword_held.png" % set_)
		item.stowed_texture = load("res://assets/art/items/%s_sword_sheathed_held.png" % set_)
		item.icon = load("res://assets/art/items/%s_sword.png" % set_)
		item.grip = Vector2(grips[set_][0], grips[set_][1])
		assert(ResourceSaver.save(item, path) == OK)
	print("swords on ", grips.size(), " items")
	quit()
