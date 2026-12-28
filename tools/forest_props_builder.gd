extends "res://tools/build_prototype_scenes.gd"
## Makes only the scenes of the wild things (game/world/props/<name>.tscn) again, from data/world/forest_props.json; the maps and
## everything else stay: godot --headless --path . --script res://tools/forest_props_builder.gd


func _initialize() -> void:
	print("%d scenes" % _build_prop_scenes().size())
	quit()
