extends SceneTree
## Builds the movement-prototype resources and scenes:
##   game/player/adventurer_frames.tres, game/player/player.tscn,
##   game/world/placeholder_tileset.tres, game/world/test_map.tscn, game/main/main.tscn
## Run after importing art:
##   python3 tools/gen_placeholder_tiles.py
##   godot --headless --path . --import
##   godot --headless --path . --script res://tools/build_prototype_scenes.gd
## Scenes are normal Godot scenes afterwards; edit them in the editor freely
## (re-running this script overwrites them).

const FRAME := Vector2i(48, 64)
const FEET_OFFSET := Vector2(0, -11)
const DIRS: Array[String] = ["down", "left_down", "left_up", "up", "right_up", "right_down"]
const ART := "res://assets/art/characters/adventurer/"

const T := 16
const MAP_W := 64
const MAP_H := 40

# Atlas columns (must match tools/gen_placeholder_tiles.py)
const GRASS_A := Vector2i(0, 0)
const GRASS_B := Vector2i(1, 0)
const GRASS_TUFT := Vector2i(2, 0)
const DIRT := Vector2i(3, 0)
const STONE := Vector2i(4, 0)
const STONE_CRACKED := Vector2i(5, 0)
const WATER := Vector2i(6, 0)
const WALL_TOP := Vector2i(7, 0)
const WALL_FACE := Vector2i(8, 0)
const ROCK := Vector2i(9, 0)
const BUSH := Vector2i(10, 0)
const STUMP := Vector2i(11, 0)
const TILE_COUNT := 12

const LAYER_WORLD := 1 << 0
const LAYER_PLAYER := 1 << 1

var rng := RandomNumberGenerator.new()


func _init() -> void:
	rng.seed = 2026
	var frames := _build_frames()
	_save(frames, "res://game/player/adventurer_frames.tres")
	_save_scene(_build_player(frames), "res://game/player/player.tscn")
	var tileset := _build_tileset()
	_save(tileset, "res://game/world/placeholder_tileset.tres")
	_save_scene(_build_test_map(tileset), "res://game/world/test_map.tscn")
	_save_scene(_build_main(), "res://game/main/main.tscn")
	quit()


# ---------------------------------------------------------------- player

func _build_frames() -> SpriteFrames:
	var frames := SpriteFrames.new()
	frames.remove_animation(&"default")
	var anims := [["idle", "adventurer_idle.png", 8.0], ["walk", "adventurer_walk.png", 12.0]]
	for a: Array in anims:
		var tex := load(ART + String(a[1])) as Texture2D
		for row in DIRS.size():
			var anim_name := StringName("%s_%s" % [a[0], DIRS[row]])
			frames.add_animation(anim_name)
			frames.set_animation_speed(anim_name, float(a[2]))
			frames.set_animation_loop(anim_name, true)
			for col in 8:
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
	shadow.texture = load(ART + "adventurer_shadow.png")
	shadow.offset = FEET_OFFSET
	_add(player, shadow, player)

	var sprite := AnimatedSprite2D.new()
	sprite.name = "Sprite"
	sprite.sprite_frames = frames
	sprite.animation = &"idle_down"
	sprite.autoplay = "idle_down"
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
	ts.add_physics_layer()
	ts.set_physics_layer_collision_layer(0, LAYER_WORLD)
	ts.set_physics_layer_collision_mask(0, 0)

	var src := TileSetAtlasSource.new()
	src.texture = load("res://assets/art/tilesets/placeholder/placeholder_tiles.png")
	src.texture_region_size = Vector2i(T, T)
	ts.add_source(src, 0)
	for i in TILE_COUNT:
		src.create_tile(Vector2i(i, 0))

	var full := PackedVector2Array([Vector2(-8, -8), Vector2(8, -8), Vector2(8, 8), Vector2(-8, 8)])
	var base := PackedVector2Array([Vector2(-5, 0), Vector2(5, 0), Vector2(5, 6), Vector2(-5, 6)])
	for c: Vector2i in [WATER, WALL_TOP, WALL_FACE]:
		_collide(src, c, full, 8)
	for c: Vector2i in [ROCK, BUSH, STUMP]:
		_collide(src, c, base, 5)
	return ts


func _collide(src: TileSetAtlasSource, coords: Vector2i, poly: PackedVector2Array, y_origin: int) -> void:
	var data := src.get_tile_data(coords, 0)
	data.add_collision_polygon(0)
	data.set_collision_polygon_points(0, 0, poly)
	data.y_sort_origin = y_origin


# ---------------------------------------------------------------- map

func _build_test_map(ts: TileSet) -> Node:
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

	var obstacles := TileMapLayer.new()
	obstacles.name = "Obstacles"
	obstacles.tile_set = ts
	obstacles.y_sort_enabled = true
	_add(entities, obstacles, root)

	var reserved := {} # cells kept clear of scattered props
	var spawn := Vector2i(8, 20)

	# Grass everywhere
	for y in MAP_H:
		for x in MAP_W:
			var r := rng.randf()
			var g := GRASS_A if r < 0.6 else (GRASS_B if r < 0.9 else GRASS_TUFT)
			ground.set_cell(Vector2i(x, y), 0, g)

	# Winding dirt path west -> east, with a branch north into the ruins
	for x in range(1, MAP_W - 1):
		var cy := 20 + int(round(sin(x * 0.18) * 3.0))
		for dy in range(-1, 1):
			_paint(ground, Vector2i(x, cy + dy), DIRT, reserved)
	for y in range(15, 22):
		for dx in range(-1, 1):
			_paint(ground, Vector2i(44 + dx, y), DIRT, reserved)

	# Pond south of the path
	var pond_c := Vector2(24, 30)
	for y in range(24, 37):
		for x in range(16, 33):
			var d := Vector2((x - pond_c.x) / 7.5, (y - pond_c.y) / 4.5)
			if d.length() < 1.0 + rng.randf_range(-0.08, 0.08):
				_paint(ground, Vector2i(x, y), WATER, reserved)
	_reserve_ring(reserved, Rect2i(15, 23, 19, 15))

	# Ruined courtyard in the north-east
	var ruin := Rect2i(36, 4, 17, 12) # x 36..52, y 4..15
	for y in range(ruin.position.y, ruin.end.y):
		for x in range(ruin.position.x, ruin.end.x):
			_paint(ground, Vector2i(x, y), STONE_CRACKED if rng.randf() < 0.25 else STONE, reserved)
	var gaps := [Vector2i(43, 15), Vector2i(44, 15), Vector2i(36, 9), Vector2i(52, 7), Vector2i(48, 4)]
	for x in range(ruin.position.x, ruin.end.x):
		_wall(obstacles, Vector2i(x, ruin.position.y), WALL_TOP, gaps)
		_wall(obstacles, Vector2i(x, ruin.position.y + 1), WALL_FACE, gaps + [Vector2i(48, 5)])
		_wall(obstacles, Vector2i(x, ruin.end.y - 1), WALL_FACE, gaps)
	for y in range(ruin.position.y, ruin.end.y - 1):
		_wall(obstacles, Vector2i(ruin.position.x, y), WALL_TOP, gaps)
		_wall(obstacles, Vector2i(ruin.end.x - 1, y), WALL_TOP, gaps)
	# A broken pillar row inside the courtyard
	for x in [40, 44, 48]:
		obstacles.set_cell(Vector2i(x, 9), 0, WALL_TOP)
		obstacles.set_cell(Vector2i(x, 10), 0, WALL_FACE)
	for y in range(ruin.position.y - 1, ruin.end.y + 1):
		for x in range(ruin.position.x - 1, ruin.end.x + 1):
			reserved[Vector2i(x, y)] = true

	# Map border: wall face on top, wall tops elsewhere
	for x in MAP_W:
		obstacles.set_cell(Vector2i(x, 0), 0, WALL_TOP)
		obstacles.set_cell(Vector2i(x, 1), 0, WALL_FACE)
		obstacles.set_cell(Vector2i(x, MAP_H - 1), 0, WALL_FACE)
	for y in MAP_H - 1:
		obstacles.set_cell(Vector2i(0, y), 0, WALL_TOP)
		obstacles.set_cell(Vector2i(MAP_W - 1, y), 0, WALL_TOP)

	# Keep the spawn area clear
	for y in range(spawn.y - 3, spawn.y + 4):
		for x in range(spawn.x - 3, spawn.x + 4):
			reserved[Vector2i(x, y)] = true

	# Scatter props on open grass
	for y in range(3, MAP_H - 2):
		for x in range(2, MAP_W - 2):
			var c := Vector2i(x, y)
			if reserved.has(c) or rng.randf() > 0.06:
				continue
			var r := rng.randf()
			obstacles.set_cell(c, 0, ROCK if r < 0.4 else (BUSH if r < 0.8 else STUMP))

	var player := (load("res://game/player/player.tscn") as PackedScene).instantiate() as Node2D
	player.position = Vector2(spawn * T) + Vector2(T / 2.0, T / 2.0)
	_add(entities, player, root)
	return root


func _paint(layer: TileMapLayer, c: Vector2i, tile: Vector2i, reserved: Dictionary) -> void:
	layer.set_cell(c, 0, tile)
	reserved[c] = true


func _wall(layer: TileMapLayer, c: Vector2i, tile: Vector2i, gaps: Array) -> void:
	if not gaps.has(c):
		layer.set_cell(c, 0, tile)


func _reserve_ring(reserved: Dictionary, r: Rect2i) -> void:
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			reserved[Vector2i(x, y)] = true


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
