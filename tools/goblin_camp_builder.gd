extends SceneTree
## Makes the scenes of the goblin camps (game/world/props/goblin_*.tscn) from data/world/goblin_camp_props.json, which
## tools/make_goblin_camp_art.py writes: godot --headless --path . --script res://tools/goblin_camp_builder.gd

func _initialize() -> void:
	var all: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world/goblin_camp_props.json"))
	for prop: String in all:
		var size := Vector2(all[prop]["size"][0], all[prop]["size"][1])
		var half := float(all[prop]["half"])
		var deep := float(all[prop]["deep"])
		var root := Node2D.new()
		root.name = prop.to_pascal_case()
		var s := Sprite2D.new()
		s.name = "Sprite"
		s.texture = load("res://assets/art/environment/goblin_camp/%s.png" % prop)
		s.centered = false
		s.offset = Vector2(-roundf(size.x / 2.0), -size.y + 2.0)
		_own(root, root, s)
		if half > 0.0:
			var body := StaticBody2D.new()
			body.name = "Body"
			body.collision_mask = 0
			_own(root, root, body)
			var shape := CollisionShape2D.new()
			shape.name = "Footprint"
			var poly := ConvexPolygonShape2D.new()
			var cut := minf(2.0, deep / 3.0) if not prop.ends_with("_tent") else deep * 0.6
			poly.points = PackedVector2Array([Vector2(-half, 0), Vector2(half, 0), Vector2(half, -deep + cut), Vector2(half - cut, -deep), Vector2(-half + cut, -deep), Vector2(-half, -deep + cut)])
			shape.shape = poly
			_own(root, body, shape)
		else: # it lies on the ground and he walks over it: sorted by its far edge
			s.offset.y = -2.0
		if size.y > 44: # he can be lost behind it
			var cover := Area2D.new()
			cover.name = "Canopy"
			cover.collision_layer = 0
			cover.collision_mask = 2
			cover.monitorable = false
			cover.set_script(load("res://game/world/canopy_fader.gd"))
			_own(root, root, cover)
			var c := CollisionShape2D.new()
			c.name = "Cover"
			var r := RectangleShape2D.new()
			r.size = Vector2(size.x - 6, size.y - deep - 6)
			c.shape = r
			c.position = Vector2(0, -deep - r.size.y / 2.0)
			_own(root, cover, c)
		var scene := PackedScene.new()
		scene.pack(root)
		ResourceSaver.save(scene, "res://game/world/props/%s.tscn" % prop)
		root.free()
	print("%d scenes" % all.size())
	quit()


func _own(root: Node, parent: Node, child: Node) -> void:
	parent.add_child(child)
	child.owner = root
