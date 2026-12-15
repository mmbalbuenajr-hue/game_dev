extends SceneTree
## Builds the prototype's resources and scenes from the PixelLab art:
##   game/player/peasant_frames.tres, game/player/player.tscn,
##   game/world/forest_tileset.tres, game/world/props/*.tscn, game/world/test_map.tscn, game/main/main.tscn
## Run after importing art:
##   godot --headless --path . --import
##   godot --headless --path . --script res://tools/build_prototype_scenes.gd
## Scenes are normal Godot scenes afterwards; edit them in the editor freely
## (re-running this script overwrites them).

const ART := "res://assets/art/characters/peasant/"
const FRAME := Vector2i(48, 48)
const FEET_OFFSET := Vector2(0, -12) # feet sit at y=36 in a 48px frame
## Row order of the PixelLab sheets (peasant_idle.png, peasant_walk.png).
const SHEET_ROWS: Array[String] = [
	"south", "south_east", "east", "north_east", "north", "north_west", "west", "south_west",
]
const ANIMS := [["idle", "peasant_idle.png", 6.0], ["walk", "peasant_walk.png", 10.0]]

const TILESET_IMAGE := "res://assets/art/tilesets/forest/forest_grass_dirt_16.png"
const PROPS_CATALOG := "res://game/world/props_catalog.json"
const PROP_ART := "res://assets/art/environment/forest/"
const PROP_SCENES := "res://game/world/props/"
const T := 16
const MAP_W := 64
const MAP_H := 40
const GRASS := 0 # terrain ids in terrain set 0
const DIRT := 1
## Wang tiles by corners NW, NE, SW, SE (G = grass, D = dirt), from PixelLab's metadata.
const WANG := {
	"GGDG": Vector2i(0, 0), "GDGD": Vector2i(1, 0), "DGDD": Vector2i(2, 0), "GGDD": Vector2i(3, 0),
	"DGGD": Vector2i(0, 1), "GDDD": Vector2i(1, 1), "DDDD": Vector2i(2, 1), "DDDG": Vector2i(3, 1),
	"GDGG": Vector2i(0, 2), "DDGG": Vector2i(1, 2), "DDGD": Vector2i(2, 2), "DGDG": Vector2i(3, 2),
	"GGGG": Vector2i(0, 3), "GGGD": Vector2i(1, 3), "GDDG": Vector2i(2, 3), "DGGG": Vector2i(3, 3),
}
## Full grass and full dirt tiles also get flipped/rotated copies so big areas don't repeat visibly.
const VARIANT_FLAGS := [
	[false, false, false], [true, false, false], [false, true, false], [true, true, false],
	[false, false, true], [true, false, true], [false, true, true], [true, true, true],
]

const LAYER_WORLD := 1 << 0
const LAYER_PLAYER := 1 << 1

var rng := RandomNumberGenerator.new()


func _init() -> void:
	rng.seed = 2026
	var frames := _build_frames()
	_save(frames, "res://game/player/peasant_frames.tres")
	_save_scene(_build_player(frames), "res://game/player/player.tscn")
	var tileset := _build_tileset()
	_save(tileset, "res://game/world/forest_tileset.tres")
	var props := _build_prop_scenes()
	_save_scene(_build_test_map(tileset, props), "res://game/world/test_map.tscn")
	_save_scene(_build_main(), "res://game/main/main.tscn")
	quit()


# ---------------------------------------------------------------- player

func _build_frames() -> SpriteFrames:
	var frames := SpriteFrames.new()
	frames.remove_animation(&"default")
	for a: Array in ANIMS:
		var tex := load(ART + String(a[1])) as Texture2D
		var columns := tex.get_width() / FRAME.x
		for row in SHEET_ROWS.size():
			var anim_name := StringName("%s_%s" % [a[0], SHEET_ROWS[row]])
			frames.add_animation(anim_name)
			frames.set_animation_speed(anim_name, float(a[2]))
			frames.set_animation_loop(anim_name, true)
			for col in columns:
				var at := AtlasTexture.new()
				at.atlas = tex
				at.region = Rect2(col * FRAME.x, row * FRAME.y, FRAME.x, FRAME.y)
				frames.add_frame(anim_name, at)
	return frames


func _build_player(frames: SpriteFrames) -> Node:
	var player := CharacterBody2D.new()
	player.name = "Player"
	player.set_script(load("res://game/player/player.gd"))
	player.motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	player.collision_layer = LAYER_PLAYER
	player.collision_mask = LAYER_WORLD

	var shadow := Sprite2D.new()
	shadow.name = "Shadow"
	shadow.texture = load(ART + "peasant_shadow.png")
	shadow.offset = FEET_OFFSET
	_add(player, shadow, player)

	var sprite := AnimatedSprite2D.new()
	sprite.name = "Sprite"
	sprite.sprite_frames = frames
	sprite.animation = &"idle_south"
	sprite.autoplay = "idle_south"
	sprite.offset = FEET_OFFSET
	_add(player, sprite, player)

	var shape := RectangleShape2D.new()
	shape.size = Vector2(10, 5)
	var col := CollisionShape2D.new()
	col.name = "CollisionShape2D"
	col.shape = shape
	col.position = Vector2(0, -2)
	_add(player, col, player)

	var cam := Camera2D.new()
	cam.name = "Camera2D"
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed = 8.0
	_add(player, cam, player)
	return player


# ---------------------------------------------------------------- tiles

func _build_tileset() -> TileSet:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(T, T)
	ts.add_terrain_set()
	ts.set_terrain_set_mode(0, TileSet.TERRAIN_MODE_MATCH_CORNERS)
	ts.add_terrain(0)
	ts.set_terrain_name(0, GRASS, "Grass")
	ts.set_terrain_color(0, GRASS, Color(0.55, 0.6, 0.3))
	ts.add_terrain(0)
	ts.set_terrain_name(0, DIRT, "Dirt")
	ts.set_terrain_color(0, DIRT, Color(0.45, 0.35, 0.25))

	var src := TileSetAtlasSource.new()
	src.texture = load(TILESET_IMAGE)
	src.texture_region_size = Vector2i(T, T)
	ts.add_source(src, 0)
	for key: String in WANG:
		var coords: Vector2i = WANG[key]
		src.create_tile(coords)
		_set_corners(src.get_tile_data(coords, 0), key)
		if key == "GGGG" or key == "DDDD":
			for i in range(1, VARIANT_FLAGS.size()):
				var alt := src.create_alternative_tile(coords)
				var data := src.get_tile_data(coords, alt)
				data.flip_h = VARIANT_FLAGS[i][0]
				data.flip_v = VARIANT_FLAGS[i][1]
				data.transpose = VARIANT_FLAGS[i][2]
				_set_corners(data, key)
	return ts


func _set_corners(data: TileData, key: String) -> void:
	var t := func(c: String) -> int: return GRASS if c == "G" else DIRT
	data.terrain_set = 0
	data.terrain = GRASS if key.count("G") >= 2 else DIRT
	data.set_terrain_peering_bit(TileSet.CELL_NEIGHBOR_TOP_LEFT_CORNER, t.call(key[0]))
	data.set_terrain_peering_bit(TileSet.CELL_NEIGHBOR_TOP_RIGHT_CORNER, t.call(key[1]))
	data.set_terrain_peering_bit(TileSet.CELL_NEIGHBOR_BOTTOM_LEFT_CORNER, t.call(key[2]))
	data.set_terrain_peering_bit(TileSet.CELL_NEIGHBOR_BOTTOM_RIGHT_CORNER, t.call(key[3]))


# ---------------------------------------------------------------- props

## One scene per tree/prop in the catalog: origin at the base (where it touches the ground),
## so y-sorting and placement work, plus a small collision footprint for solid things.
func _build_prop_scenes() -> Dictionary:
	var catalog: Array = JSON.parse_string(FileAccess.get_file_as_string(PROPS_CATALOG))
	var scenes := {}
	for entry: Dictionary in catalog:
		var prop_name: String = entry["name"]
		var base := Vector2(entry["base"][0], entry["base"][1])
		var root: Node2D
		if entry["collision"] != null:
			var body := StaticBody2D.new()
			body.collision_layer = LAYER_WORLD
			body.collision_mask = 0
			root = body
		else:
			root = Node2D.new()
		root.name = prop_name.to_pascal_case()
		var sprite := Sprite2D.new()
		sprite.name = "Sprite"
		sprite.texture = load(PROP_ART + prop_name + ".png")
		sprite.centered = false
		sprite.offset = -base
		_add(root, sprite, root)
		if entry["collision"] != null:
			var shape := RectangleShape2D.new()
			shape.size = Vector2(entry["collision"][0], entry["collision"][1])
			var col := CollisionShape2D.new()
			col.name = "CollisionShape2D"
			col.shape = shape
			col.position = Vector2(0, -shape.size.y / 2.0 + 1.0)
			_add(root, col, root)
		var path := PROP_SCENES + prop_name + ".tscn"
		_save_scene(root, path)
		scenes[prop_name] = {"scene": load(path), "kind": entry["kind"], "solid": entry["collision"] != null}
	return scenes


# ---------------------------------------------------------------- map

func _build_test_map(ts: TileSet, props: Dictionary) -> Node:
	var root := Node2D.new()
	root.name = "TestMap"
	root.set_script(load("res://game/world/test_map.gd"))

	var ground := TileMapLayer.new()
	ground.name = "Ground"
	ground.tile_set = ts
	_add(root, ground, root)

	var entities := Node2D.new()
	entities.name = "Entities"
	entities.y_sort_enabled = true
	_add(root, entities, root)

	# Corner grid: true = grass. Mossy grass with worn dirt patches and trails.
	var noise := FastNoiseLite.new()
	noise.seed = 2026
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.08
	noise.fractal_octaves = 3
	var spawn := Vector2i(24, 22)
	var grass: Array[PackedByteArray] = []
	for y in MAP_H + 1:
		var row := PackedByteArray()
		row.resize(MAP_W + 1)
		for x in MAP_W + 1:
			var dirt := noise.get_noise_2d(x, y) > 0.22
			if Vector2(x, y).distance_to(Vector2(spawn)) < 3.0:
				dirt = true # the player starts on a small bare patch
			row[x] = 0 if dirt else 1
		grass.append(row)

	for y in MAP_H:
		for x in MAP_W:
			var key := ""
			for c: Vector2i in [Vector2i(x, y), Vector2i(x + 1, y), Vector2i(x, y + 1), Vector2i(x + 1, y + 1)]:
				key += "G" if grass[c.y][c.x] == 1 else "D"
			var alt := 0
			if key == "GGGG" or key == "DDDD":
				alt = rng.randi_range(0, VARIANT_FLAGS.size() - 1)
			ground.set_cell(Vector2i(x, y), 0, WANG[key], alt)

	_add(root, _build_bounds(), root)
	_scatter_forest(entities, root, props, Vector2(spawn * T))

	var player := (load("res://game/player/player.tscn") as PackedScene).instantiate() as Node2D
	player.position = Vector2(spawn * T)
	_add(entities, player, root)

	_add(root, _build_vignette(), root)
	return root


## Trees thicken toward the map edges and in noisy clusters; clearings stay open.
## Small props are scattered everywhere, more of them near trees.
func _scatter_forest(entities: Node2D, root: Node, props: Dictionary, spawn_px: Vector2) -> void:
	var density := FastNoiseLite.new()
	density.seed = 77
	density.frequency = 0.012
	var size := Vector2(MAP_W * T, MAP_H * T)
	var tree_names: Array[String] = []
	var big_props: Array[String] = []
	var small_props: Array[String] = []
	for prop_name: String in props:
		var kind: String = props[prop_name]["kind"]
		if kind == "tree":
			tree_names.append(prop_name)
		elif kind == "prop_large":
			big_props.append(prop_name)
		else:
			small_props.append(prop_name)
	tree_names.sort()
	big_props.sort()
	small_props.sort()

	var placed: Array[Vector2] = []
	var step := 18.0
	var y := 8.0
	while y < size.y + 8.0:
		var x := 8.0
		while x < size.x:
			var p := Vector2(x, y) + Vector2(rng.randf_range(-7, 7), rng.randf_range(-7, 7))
			var edge := minf(minf(p.x, size.x - p.x), minf(p.y, size.y - p.y))
			var edge_bias := clampf(1.0 - edge / 160.0, 0.0, 1.0)
			var d := (density.get_noise_2dv(p) + 1.0) * 0.5 # 0..1
			var chance := clampf((d - 0.55) * 1.5 + edge_bias * edge_bias * 0.8, 0.0, 0.7)
			if p.distance_to(spawn_px) > 130.0 and rng.randf() < chance and _far_from(placed, p, 26.0):
				_place(entities, root, props, tree_names[rng.randi() % tree_names.size()], p)
				placed.append(p)
			x += step
		y += step

	for i in 360:
		var p := Vector2(rng.randf_range(8, size.x - 8), rng.randf_range(16, size.y - 4))
		if p.distance_to(spawn_px) < 36.0 or not _far_from(placed, p, 14.0):
			continue
		var pool := small_props
		if not big_props.is_empty() and rng.randf() < 0.12:
			pool = big_props
		var prop_name: String = pool[rng.randi() % pool.size()]
		if props[prop_name]["solid"] and p.distance_to(spawn_px) < 70.0:
			continue
		_place(entities, root, props, prop_name, p)
		placed.append(p)


func _far_from(points: Array[Vector2], p: Vector2, min_dist: float) -> bool:
	for q in points:
		if q.distance_to(p) < min_dist:
			return false
	return true


func _place(entities: Node2D, root: Node, props: Dictionary, prop_name: String, p: Vector2) -> void:
	var node := (props[prop_name]["scene"] as PackedScene).instantiate() as Node2D
	node.position = p.round()
	node.name = "%s_%d" % [prop_name.to_pascal_case(), entities.get_child_count()]
	if rng.randf() < 0.5:
		# Mirror for variety, keeping the base (trunk) on the node's origin.
		var sprite := node.get_node("Sprite") as Sprite2D
		sprite.flip_h = true
		sprite.offset.x = -(sprite.texture.get_width() + sprite.offset.x)
	_add(entities, node, root)


func _build_vignette() -> CanvasLayer:
	var layer := CanvasLayer.new()
	layer.name = "Atmosphere"
	layer.layer = 5
	var rect := ColorRect.new()
	rect.name = "Vignette"
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = load("res://game/world/vignette.gdshader")
	rect.material = mat
	layer.add_child(rect)
	return layer


## Invisible walls just outside the map edge.
func _build_bounds() -> StaticBody2D:
	var body := StaticBody2D.new()
	body.name = "Bounds"
	body.collision_layer = LAYER_WORLD
	body.collision_mask = 0
	var w := float(MAP_W * T)
	var h := float(MAP_H * T)
	var thick := 32.0
	var rects := [
		Rect2(-thick, -thick, w + thick * 2, thick), # top
		Rect2(-thick, h, w + thick * 2, thick), # bottom
		Rect2(-thick, 0, thick, h), # left
		Rect2(w, 0, thick, h), # right
	]
	for i in rects.size():
		var r: Rect2 = rects[i]
		var shape := RectangleShape2D.new()
		shape.size = r.size
		var col := CollisionShape2D.new()
		col.name = "Edge%d" % i
		col.shape = shape
		col.position = r.get_center()
		body.add_child(col)
	return body


# ---------------------------------------------------------------- main

func _build_main() -> Node:
	var root := Node2D.new()
	root.name = "Main"
	root.set_script(load("res://game/main/main.gd"))
	var map := (load("res://game/world/test_map.tscn") as PackedScene).instantiate()
	_add(root, map, root)
	return root


# ---------------------------------------------------------------- helpers

func _add(parent: Node, child: Node, owner_node: Node) -> void:
	parent.add_child(child)
	child.owner = owner_node
	# Children created in code (not from a scene file) belong to the saved scene too.
	if child.scene_file_path.is_empty():
		for c in child.get_children():
			_own(c, owner_node)


func _own(node: Node, owner_node: Node) -> void:
	node.owner = owner_node
	for c in node.get_children():
		_own(c, owner_node)


func _save(res: Resource, path: String) -> void:
	var err := ResourceSaver.save(res, path)
	print("%s -> %s" % [path, error_string(err)])
	res.take_over_path(path)


func _save_scene(root: Node, path: String) -> void:
	var packed := PackedScene.new()
	var err := packed.pack(root)
	if err == OK:
		err = ResourceSaver.save(packed, path)
	print("%s -> %s" % [path, error_string(err)])
	packed.take_over_path(path)
	root.free()
