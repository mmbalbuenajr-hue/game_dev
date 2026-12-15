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
## name, sheet, fps, loops
const ANIMS := [
	["idle", "peasant_idle.png", 7.0, true],
	["walk", "peasant_walk.png", 10.0, true],
	["fidget_scratch", "peasant_fidget_scratch.png", 8.0, false],
]

const TILESET_IMAGE := "res://assets/art/tilesets/forest/forest_grass_dirt_16.png"
const PROPS_CATALOG := "res://data/world/forest_props.json"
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
const LAYER_INTERACTABLES := 1 << 6
## Wind sway: how much of the sprite (from the bottom) stays rigid, by kind.
## How often each object is picked when scattering (default 1.0).
const PICK_WEIGHT := {
	"oak_large": 1.3, "tree_round": 1.3, "tree_tall": 1.3, "birch": 0.8, "birch_pair": 0.6,
	"tree_young": 0.8, "dead_tree": 0.5, "dead_trunk_broken": 0.25,
	"stump_cut": 0.3, "stump_mossy": 0.6, "mushrooms": 0.6, "stones": 0.7, "rock_small": 0.6,
	"stump_large": 0.5, "boulder_large": 0.6,
}
const SWAY_RIGID := {"tree": 0.35, "prop_large": 0.2, "prop": 0.15, "ground_cover": 0.05}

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
			frames.set_animation_loop(anim_name, bool(a[3]))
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

## One scene per tree/prop in the catalog. Origin = where it meets the ground (for y-sorting and
## grid placement). Solid things get a footprint (Body, "world" layer); everything collectable gets
## a HitArea on the "interactables" layer for future tools; plants get the wind-sway shader.
func _build_prop_scenes() -> Dictionary:
	var catalog: Array = JSON.parse_string(FileAccess.get_file_as_string(PROPS_CATALOG))
	var sway_shader := load("res://game/world/sway.gdshader") as Shader
	var scenes := {}
	for entry: Dictionary in catalog:
		var prop_name: String = entry["name"]
		var kind: String = entry["kind"]
		var base := Vector2(entry["base"][0], entry["base"][1])
		var root := Node2D.new()
		root.name = prop_name.to_pascal_case()
		if String(entry["tool"]) != "":
			root.set_script(load("res://game/world/harvestable.gd"))
			root.set("tool", StringName(entry["tool"]))
			root.set("drop", StringName(entry["drop"]))
			root.set("hits", int(entry["hits"]))

		var sprite := Sprite2D.new()
		sprite.name = "Sprite"
		sprite.texture = load(PROP_ART + prop_name + ".png")
		sprite.centered = false
		sprite.offset = -base
		if float(entry["sway"]) > 0.0:
			var mat := ShaderMaterial.new()
			mat.shader = sway_shader
			mat.set_shader_parameter("strength", float(entry["sway"]))
			mat.set_shader_parameter("rigid", SWAY_RIGID[kind])
			mat.set_shader_parameter("speed", 1.1 if kind == "tree" else 1.6)
			sprite.material = mat
		_add(root, sprite, root)

		if entry["footprint"] != null:
			var body := StaticBody2D.new()
			body.name = "Body"
			body.collision_layer = LAYER_WORLD
			body.collision_mask = 0
			body.add_child(_rect_shape("Footprint", Vector2(entry["footprint"][0], entry["footprint"][1])))
			_add(root, body, root)

		if String(entry["tool"]) != "":
			var area := Area2D.new()
			area.name = "HitArea"
			area.collision_layer = LAYER_INTERACTABLES
			area.collision_mask = 0
			area.monitoring = false
			area.add_child(_rect_shape("Hit", Vector2(entry["hit"][0], entry["hit"][1])))
			_add(root, area, root)

		var path := PROP_SCENES + prop_name + ".tscn"
		_save_scene(root, path)
		var foot: Variant = entry["footprint"]
		scenes[prop_name] = {
			"scene": load(path), "kind": kind,
			"footprint_w": float(foot[0]) if foot != null else 0.0,
			"width": int(entry["size"][0]), "base_x": int(entry["base"][0]),
		}
	return scenes


## A rectangle whose bottom edge sits on the origin (the ground line).
func _rect_shape(shape_name: String, size: Vector2) -> CollisionShape2D:
	var shape := RectangleShape2D.new()
	shape.size = size
	var col := CollisionShape2D.new()
	col.name = shape_name
	col.shape = shape
	col.position = Vector2(0, -size.y / 2.0)
	return col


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

	_add(root, _build_ambience(), root)
	_add(root, _build_vignette(), root)
	return root


## Grid-based placement, so every object owns its tile(s) and can later be collected cleanly:
## - solid objects stand at a tile's centre, their footprint covers whole tiles, and a one-tile ring
##   around them stays free of other solids (the player can always walk around and reach them);
## - collectable non-solid props take one free tile each (with a little jitter so it looks natural);
## - ground-cover grass fills gaps anywhere that isn't solid.
## Trees thicken toward the map edges and in clusters; clearings stay open.
func _scatter_forest(entities: Node2D, root: Node, props: Dictionary, spawn_px: Vector2) -> void:
	var density := FastNoiseLite.new()
	density.seed = 77
	density.frequency = 0.012
	var by_kind := {"tree": [], "prop_large": [], "prop": [], "ground_cover": []}
	for prop_name: String in props:
		(by_kind[props[prop_name]["kind"]] as Array).append(prop_name)
	for k: String in by_kind:
		(by_kind[k] as Array).sort()

	var solid := {} # Vector2i -> true: footprint tiles
	var no_solid := {} # Vector2i -> true: ring around solids
	var taken := {} # Vector2i -> true: any collectable object
	var spawn_cell := Vector2i(spawn_px / T)
	var cells: Array[Vector2i] = []
	for y in range(1, MAP_H - 1):
		for x in range(1, MAP_W - 1):
			cells.append(Vector2i(x, y))

	# Trees first, then large props.
	_shuffle(cells)
	for c in cells:
		var p := _cell_base(c)
		var edge := minf(minf(p.x, MAP_W * T - p.x), minf(p.y, MAP_H * T - p.y))
		var edge_bias := clampf(1.0 - edge / 160.0, 0.0, 1.0)
		var d := (density.get_noise_2dv(p) + 1.0) * 0.5
		var chance := clampf((d - 0.55) * 1.2 + edge_bias * edge_bias * 0.55, 0.0, 0.5)
		if c.distance_to(spawn_cell) < 8.0 or rng.randf() >= chance:
			continue
		_try_place_solid(entities, root, props, _pick(by_kind["tree"]), c, solid, no_solid, taken)
	_shuffle(cells)
	for i in 45:
		var c := cells[i]
		if c.distance_to(spawn_cell) < 5.0:
			continue
		var pool: Array = by_kind["prop_large"]
		_try_place_any(entities, root, props, _pick(pool), c, solid, no_solid, taken)

	# Small collectables: one per free tile.
	_shuffle(cells)
	var small: Array = by_kind["prop"]
	var count := 0
	for c in cells:
		if count >= 170:
			break
		if c.distance_to(spawn_cell) < 2.5 or taken.has(c) or solid.has(c):
			continue
		var prop_name := _pick(small)
		if props[prop_name]["footprint_w"] > 0.0 and c.distance_to(spawn_cell) < 5.0:
			continue # keep the start area free of anything solid
		if _try_place_any(entities, root, props, prop_name, c, solid, no_solid, taken):
			count += 1

	# Ground-cover grass: decoration, swaying, anywhere not solid (several per tile allowed).
	var cover: Array = by_kind["ground_cover"]
	for i in 450:
		var c := cells[rng.randi() % cells.size()]
		if solid.has(c):
			continue
		var p := Vector2(c * T) + Vector2(rng.randi_range(2, 14), rng.randi_range(6, 15))
		_place(entities, root, props, _pick(cover), p)


func _cell_base(c: Vector2i) -> Vector2:
	return Vector2(c.x * T + T / 2.0, c.y * T + T - 3.0)


## Tiles a solid object covers, for a base at the centre of cell c.
func _footprint_cells(props: Dictionary, prop_name: String, c: Vector2i) -> Array[Vector2i]:
	var w: float = props[prop_name]["footprint_w"]
	var tiles := maxi(1, ceili(w / T))
	var first := c.x - (tiles - 1) / 2
	var out: Array[Vector2i] = []
	for x in range(first, first + tiles):
		out.append(Vector2i(x, c.y))
	return out


func _try_place_solid(entities: Node2D, root: Node, props: Dictionary, prop_name: String, c: Vector2i,
		solid: Dictionary, no_solid: Dictionary, taken: Dictionary) -> bool:
	var tiles := _footprint_cells(props, prop_name, c)
	for t in tiles:
		if t.x < 1 or t.x >= MAP_W - 1 or solid.has(t) or no_solid.has(t) or taken.has(t):
			return false
	for t in tiles:
		solid[t] = true
		taken[t] = true
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				no_solid[t + Vector2i(dx, dy)] = true
	_place(entities, root, props, prop_name, _cell_base(c))
	return true


func _try_place_any(entities: Node2D, root: Node, props: Dictionary, prop_name: String, c: Vector2i,
		solid: Dictionary, no_solid: Dictionary, taken: Dictionary) -> bool:
	if props[prop_name]["footprint_w"] > 0.0:
		return _try_place_solid(entities, root, props, prop_name, c, solid, no_solid, taken)
	if taken.has(c) or solid.has(c):
		return false
	taken[c] = true
	var jitter := Vector2(rng.randi_range(-3, 3), rng.randi_range(-2, 1))
	_place(entities, root, props, prop_name, _cell_base(c) + jitter)
	return true


func _pick(pool: Array) -> String:
	var total := 0.0
	for n: String in pool:
		total += PICK_WEIGHT.get(n, 1.0)
	var r := rng.randf() * total
	for n: String in pool:
		r -= PICK_WEIGHT.get(n, 1.0)
		if r <= 0.0:
			return n
	return pool[-1]


func _shuffle(arr: Array) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp: Variant = arr[i]
		arr[i] = arr[j]
		arr[j] = tmp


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


## Falling leaves and drifting dust around the camera.
func _build_ambience() -> Node2D:
	var amb := Node2D.new()
	amb.name = "Ambience"
	amb.set_script(load("res://game/world/ambience.gd"))
	amb.z_index = 20

	var leaves := CPUParticles2D.new()
	leaves.name = "Leaves"
	leaves.texture = load(PROP_ART + "fx_leaf.png")
	leaves.amount = 22
	leaves.lifetime = 10.0
	leaves.preprocess = 10.0
	leaves.local_coords = false
	leaves.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	leaves.emission_rect_extents = Vector2(380, 230)
	leaves.direction = Vector2(0.5, 1.0)
	leaves.spread = 25.0
	leaves.gravity = Vector2(4.0, 6.0)
	leaves.initial_velocity_min = 4.0
	leaves.initial_velocity_max = 11.0
	leaves.angular_velocity_min = -120.0
	leaves.angular_velocity_max = 120.0
	leaves.angle_min = 0.0
	leaves.angle_max = 360.0
	leaves.tangential_accel_min = -6.0
	leaves.tangential_accel_max = 6.0
	var tint := Gradient.new()
	tint.set_color(0, Color("92784b"))
	tint.set_color(1, Color("824b39"))
	tint.add_point(0.5, Color("756138"))
	leaves.color_initial_ramp = tint
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0))
	fade.set_color(1, Color(1, 1, 1, 0))
	fade.add_point(0.1, Color(1, 1, 1, 1))
	fade.add_point(0.85, Color(1, 1, 1, 1))
	leaves.color_ramp = fade
	amb.add_child(leaves)

	var dust := CPUParticles2D.new()
	dust.name = "Dust"
	dust.texture = load(PROP_ART + "fx_dust.png")
	dust.amount = 30
	dust.lifetime = 7.0
	dust.preprocess = 7.0
	dust.local_coords = false
	dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	dust.emission_rect_extents = Vector2(340, 200)
	dust.direction = Vector2(1.0, -0.3)
	dust.spread = 60.0
	dust.gravity = Vector2.ZERO
	dust.initial_velocity_min = 1.5
	dust.initial_velocity_max = 5.0
	dust.color = Color(0.85, 0.8, 0.65, 0.35)
	var dfade := Gradient.new()
	dfade.set_color(0, Color(1, 1, 1, 0))
	dfade.set_color(1, Color(1, 1, 1, 0))
	dfade.add_point(0.5, Color(1, 1, 1, 1))
	dust.color_ramp = dfade
	amb.add_child(dust)
	return amb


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
