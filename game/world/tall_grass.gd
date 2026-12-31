class_name TallGrass
extends Node2D
## Tall grass meadows across the forest. Group: tall_grass.
##
## Placed at the start (from a noise map, so the same every game) on the mossy grass floor: one
## clump per tile, in patches, never on dirt paths, by the ponds, near the camp and the test ground
## (`keep_clear`), or where anything solid stands. The clumps are Sprite2Ds in y-sorted chunks under
## Entities, so the knight wades through them (clumps in front of him cover his legs; see
## tall_grass.gdshader: they sway, part round him and go faint over his body above the knee).
## Chunks away from the camera are hidden.
##
## Walking in it slows the player (`speed_scale_at`, used by Player; a dash goes through at full
## speed). Slashing cuts it: the sickle (a wide sweep) and slashing weapon attacks (the sword), through
## Player.swept. The little tufts of short grass (group ground_cover) are cut the same way. A cut clump leaves stubble, sometimes drops Plant Fiber, and grows back after
## `regrow_days` days, but not on land closed in by walls (Fort.enclosed).

const SHADER := preload("res://game/world/tall_grass.gdshader")
const ART := "res://assets/art/environment/tall_grass/"
const PICKUP := preload("res://game/items/item_pickup.gd")
const HAY_PATH := "res://data/items/hay.tres"
const FIBER_PATH := "res://data/items/plant_fiber.tres"
const RUSTLE_PATH := "res://assets/audio/sfx/grass_rustle.tres"
const CLUMPS := 9
## The first clumps are plain grass; the rest (oat heads, plumes, flowers) are rare (`accent_chance`).
const PLAIN_CLUMPS := 6
const STUBBLES := 4
## Chunk size in tiles (culling).
const CHUNK := 16
const CHUNK_MARGIN := 48.0
## Dirt corners of each ground tile by atlas coords (the build script's WANG table): grass grows where
## a tile is at most this dirty.
const MAX_DIRT := 1
## Trampled spots the shader bends the grass for (the length of its `trail`), and px between two of them.
const TRAIL := 32
const TRAIL_STEP := 9.0

## Seed for where the meadows are.
@export var rng_seed: int = 9090
## Meadow noise: higher threshold = fewer, smaller patches.
@export var noise_frequency: float = 0.07
@export var patch_threshold: float = 0.2
## Movement speed in tall grass (1 = no slowdown).
@export var slow_factor: float = 0.55
## Share of clumps with seed heads, plumes or flowers (they stand in loose groups).
@export var accent_chance: float = 0.07
## Days until cut grass grows back.
@export var regrow_days: int = 3
## Seconds grass he walked through stays bent the way he went, and takes to straighten.
@export var bent_seconds: float = 2.5
@export var straighten_seconds: float = 2.5
## Chance a cut clump drops Plant Fiber.
@export var fiber_chance: float = 0.2
@export var hay_chance: float = 0.45 ## the sickle's: a bundle for the beasts
## Chance of a seed of the season's crops instead (SeasonData.wild_seeds).
@export var seed_chance: float = 0.05
## No grass within these radii (tiles) of these cells: the camp and the smoke test's open ground.
@export var keep_clear: Dictionary = {Vector2i(152, 101): 30.0, Vector2i(40, 34): 14.0, Vector2i(140, 95): 12.0,
	Vector2i(24, 22): 12.0}

var _ground: TileMapLayer
var _water: TileMapLayer
var _player: Node2D
var _fort: Node
var _material: ShaderMaterial
var _clumps: Array[Texture2D] = []
var _stubbles: Array[Texture2D] = []
var _cells: Dictionary = {} # Vector2i -> Sprite2D
var _noise := FastNoiseLite.new()
var _rules: Dictionary = {}
var _wild: Dictionary = {} # wilds chunk -> its cells with grass on them
var _cut: Dictionary = {} # Vector2i -> day it was cut
var _tufts: Dictionary = {} # Vector2i -> the short grass there (Node2D)
var _mown: Dictionary = {} # Vector2i -> day it was cut
var _chunks: Array[Node2D] = []
var _last_view := Rect2()
var _day: int = 0
var _built := false
var _rustle: AudioStreamPlayer2D
var _rustle_left: float = 0.0
var _trail: Array[Dictionary] = [] # {"at", "dir", "age"}, oldest first
var _trail_from: Dictionary = {} # player -> where he last left a spot
var _trail_sent := false
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	add_to_group(&"tall_grass")
	_rng.seed = rng_seed
	for i in CLUMPS:
		_clumps.append(load(ART + "tall_grass_%d.png" % (i + 1)))
	for i in STUBBLES:
		_stubbles.append(load(ART + "stubble_%d.png" % (i + 1)))
	_material = ShaderMaterial.new()
	_material.shader = SHADER
	_rustle = AudioStreamPlayer2D.new()
	_rustle.bus = &"SFX"
	_rustle.max_distance = 360.0
	if ResourceLoader.exists(RUSTLE_PATH):
		_rustle.stream = load(RUSTLE_PATH)
	add_child(_rustle)
	var clock := get_node_or_null(^"/root/GameClock")
	if clock:
		clock.connect(&"day_passed", _on_day_passed)


func _physics_process(delta: float) -> void:
	if not _built:
		_build()
		_bind_player()
	var player := _player_node()
	if player == null:
		return
	_material.set_shader_parameter(&"pusher", player.global_position if not player.is_flying() else Vector2(-1e6, -1e6))
	_tread(delta)
	# a soft rustle now and then while he pushes through
	var body := player as CharacterBody2D
	if body and body.velocity.length() > 10.0 and is_grass(player.global_position):
		_rustle_left -= delta
		if _rustle_left <= 0.0:
			_rustle_left = _rng.randf_range(0.35, 0.55)
			_rustle.global_position = player.global_position
			Sfx.again(_rustle, Sfx.of(&"grass_rustle"), -14.0, _rng.randf_range(0.95, 1.15))
	else:
		_rustle_left = 0.0


## Grass bends the way everyone walks through it, stays so a while and slowly straightens.
func _tread(delta: float) -> void:
	for spot in _trail:
		spot["age"] += delta
	while not _trail.is_empty() and float(_trail[0]["age"]) > bent_seconds + straighten_seconds:
		_trail.pop_front()
	for who in Coop.players(get_tree()):
		var at := who.global_position
		var last: Vector2 = _trail_from.get(who.get_instance_id(), at)
		if not _trail_from.has(who.get_instance_id()) or at.distance_to(last) > 60.0:
			_trail_from[who.get_instance_id()] = at # new here, or he jumped
			continue
		if at.distance_to(last) >= TRAIL_STEP:
			_trail_from[who.get_instance_id()] = at
			if is_grass(at):
				_trail.append({"at": at, "dir": (at - last).normalized(), "age": 0.0})
				if _trail.size() > TRAIL:
					_trail.pop_front()
	if _trail.is_empty() and not _trail_sent:
		return
	_trail_sent = not _trail.is_empty()
	var data := PackedVector4Array()
	for spot in _trail:
		var bend: Vector2 = spot["dir"] * bend_of(float(spot["age"]))
		data.append(Vector4(spot["at"].x, spot["at"].y, bend.x, bend.y))
	data.resize(TRAIL)
	_material.set_shader_parameter(&"trail", data)
	_material.set_shader_parameter(&"trail_count", _trail.size())


## How far grass trodden `age` seconds ago still leans (1 = all the way).
func bend_of(age: float) -> float:
	return 1.0 - smoothstep(bent_seconds, bent_seconds + straighten_seconds, age)


## How bent the grass at a spot is now (tests).
func bent_at(at: Vector2) -> float:
	var most := 0.0
	for spot in _trail:
		if (spot["at"] as Vector2).distance_to(at) < 12.0:
			most = maxf(most, bend_of(float(spot["age"])))
	return most


func _process(_delta: float) -> void:
	var view := get_viewport().get_canvas_transform().affine_inverse() * get_viewport().get_visible_rect()
	if view.position.distance_to(_last_view.position) < 8.0 and view.size.is_equal_approx(_last_view.size):
		return
	_last_view = view
	var reach := view.grow(CHUNK_MARGIN)
	for chunk in _chunks:
		chunk.visible = reach.intersects(chunk.get_meta(&"chunk_rect"))


## Uncut tall grass on this spot's tile?
func is_grass(at: Vector2) -> bool:
	if _ground == null:
		return false
	var cell := _ground.local_to_map(_ground.to_local(at))
	return _cells.has(cell) and not _cut.has(cell)


## How fast something walks here (slow_factor in uncut tall grass, else 1).
func speed_scale_at(at: Vector2) -> float:
	return slow_factor if is_grass(at) else 1.0


## Every clump's sprite (Seasons).
func sprites() -> Array[Sprite2D]:
	var out: Array[Sprite2D] = []
	out.assign(_cells.values())
	return out


## Its picture (the season's, where there are seasons).
func _paint(s: Sprite2D, picture: Texture2D) -> void:
	s.texture = picture
	s.set_meta(&"usual_art", picture)
	var seasons := Seasons.of(get_tree())
	if seasons:
		seasons.dress(s)


func clump_count() -> int:
	return _cells.size()


func cut_count() -> int:
	return _cut.size()


## The middle of a meadow at least `radius` tiles deep all round (uncut grass on every tile), the
## nearest one to `near`; Vector2.INF if there is none. Tests and debugging.
func meadow_spot(radius: int, near: Vector2 = Vector2.ZERO) -> Vector2:
	var best := Vector2.INF
	for cell: Vector2i in _cells:
		var at := _ground.to_global(_ground.map_to_local(cell))
		if at.distance_to(near) >= best.distance_to(near):
			continue
		var full := true
		for y in range(-radius, radius + 1):
			for x in range(-radius, radius + 1):
				var c := cell + Vector2i(x, y)
				if not _cells.has(c) or _cut.has(c):
					full = false
					break
			if not full:
				break
		if full:
			best = at
	return best


## Cuts every uncut clump within reach of origin and inside the arc toward aim. Returns how many.
func cut_arc(origin: Vector2, aim: Vector2, reach: float, arc_degrees: float) -> int:
	if _ground == null:
		return 0
	var half := deg_to_rad(arc_degrees) / 2.0
	var from := _ground.local_to_map(_ground.to_local(origin - Vector2(reach, reach) - Vector2(8, 8)))
	var to := _ground.local_to_map(_ground.to_local(origin + Vector2(reach, reach) + Vector2(8, 16)))
	var cut: Array[Vector2i] = []
	for y in range(from.y, to.y + 1):
		for x in range(from.x, to.x + 1):
			var cell := Vector2i(x, y)
			if not _cells.has(cell) or _cut.has(cell):
				continue
			var s: Sprite2D = _cells[cell]
			var v := (s.global_position + Vector2(0, -5)) - origin # the clump's middle
			if v.length() > reach + 6.0:
				continue
			if v.length() > 9.0 and absf(aim.angle_to(v)) > half:
				continue
			cut.append(cell)
	for cell in cut:
		_cut_cell(cell, origin)
	var mown: Array[Vector2i] = []
	for y in range(from.y, to.y + 1):
		for x in range(from.x, to.x + 1):
			var cell := Vector2i(x, y)
			if not _tufts.has(cell) or _mown.has(cell) or not is_instance_valid(_tufts[cell]):
				continue
			var v := (_tufts[cell] as Node2D).global_position + Vector2(0, -3) - origin
			if v.length() > reach + 6.0 or (v.length() > 9.0 and absf(aim.angle_to(v)) > half):
				continue
			mown.append(cell)
	for cell in mown:
		_mow(cell, origin)
	if not cut.is_empty() or not mown.is_empty():
		Coop.tell(&"cut", [cut, origin, mown])
	if not cut.is_empty() or not mown.is_empty():
		_rustle.global_position = origin
		Sfx.again(_rustle, Sfx.of(&"grass_rustle"), -4.0, _rng.randf_range(1.05, 1.25))
	return cut.size() + mown.size()


## Another player cut these (co-op); the fibre is his.
func remote_cut(cells: Array, origin: Vector2, tufts: Array = []) -> void:
	for cell: Vector2i in tufts:
		if _tufts.has(cell) and not _mown.has(cell) and is_instance_valid(_tufts[cell]):
			_mow(cell, origin, false)
		elif not _tufts.has(cell):
			_mown[cell] = _day # he is far from there
	for cell: Vector2i in cells:
		if _cells.has(cell) and not _cut.has(cell):
			_cut_cell(cell, origin, false)
		elif not _cells.has(cell):
			_cut[cell] = _day


# ---------------------------------------------------------------- cutting

func _bind_player() -> void:
	var player := _player_node()
	if player and player.has_signal(&"swept") and not player.is_connected(&"swept", _on_swept):
		player.connect(&"swept", _on_swept)


var _hay: bool = false ## this swing is the sickle's


## A swing went through here: the sickle and slashing weapon attacks cut grass.
func _on_swept(item: ItemData, origin: Vector2, aim: Vector2, reach: float, arc_degrees: float, kind: StringName) -> void:
	if item == null:
		return
	_hay = item.tool == &"sickle"
	if item.tool == &"sickle" or (item.kind == ItemData.Kind.WEAPON and kind == &"slash"):
		cut_arc(origin, aim, reach, arc_degrees)


func _cut_cell(cell: Vector2i, from: Vector2, loot: bool = true) -> void:
	var s: Sprite2D = _cells[cell]
	_paint(s, _stubbles[_rng.randi() % _stubbles.size()])
	_cut[cell] = _day
	_burst(s, (s.global_position - from).normalized())
	var now := Seasons.now(get_tree())
	var found: ItemData = null
	if loot and now and not now.wild_seeds.is_empty() and _rng.randf() < seed_chance:
		found = now.wild_seeds[_rng.randi() % now.wild_seeds.size()]
	elif loot and _hay and _rng.randf() < hay_chance:
		found = load(HAY_PATH)
	elif loot and _rng.randf() < fiber_chance and ResourceLoader.exists(FIBER_PATH):
		found = load(FIBER_PATH)
	if found:
		_leave(found, s.global_position)


func _leave(item: ItemData, at: Vector2) -> void:
	if item:
		var pickup := Node2D.new()
		pickup.set_script(PICKUP)
		pickup.set(&"item", item)
		pickup.position = at + Vector2(0, -2)
		var parent := _ground.get_parent().get_node_or_null(^"Entities")
		(parent if parent else get_parent()).add_child(pickup)
		pickup.call(&"pop", Vector2(_rng.randf_range(-10, 10), _rng.randf_range(2, 8)))


## A tuft of short grass: gone, but for a few blades in the air.
func _mow(cell: Vector2i, from: Vector2, loot: bool = true) -> void:
	var tuft := _tufts[cell] as Node2D
	_burst(tuft, (tuft.global_position - from).normalized())
	_mown[cell] = _day
	_show_tuft(tuft, false)
	if loot and _rng.randf() < fiber_chance * 0.5:
		_leave(load(FIBER_PATH) as ItemData, tuft.global_position)


func _show_tuft(tuft: Node2D, on: bool) -> void:
	tuft.visible = on
	tuft.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED


func mown_count() -> int:
	return _mown.size()


## A spot with short grass on it near `near`, INF if there is none (tests).
func tuft_spot(near: Vector2) -> Vector2:
	var best := Vector2.INF
	for cell: Vector2i in _tufts:
		if is_instance_valid(_tufts[cell]) and not _mown.has(cell):
			var at := (_tufts[cell] as Node2D).global_position
			if at.distance_to(near) < best.distance_to(near):
				best = at
	return best


## Cut blades flung off the clump, away from the swing.
func _burst(s: Node2D, away: Vector2) -> void:
	var p := CPUParticles2D.new()
	p.texture = load(ART + "grass_bit.png")
	p.position = s.position + Vector2(0, -8)
	p.z_index = 1
	p.one_shot = true
	p.explosiveness = 0.85
	p.amount = 7
	p.lifetime = 0.7
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(6, 4)
	p.direction = Vector2(away.x, -1.2).normalized()
	p.spread = 50.0
	p.initial_velocity_min = 25.0
	p.initial_velocity_max = 60.0
	p.gravity = Vector2(0, 200)
	p.damping_min = 20.0
	p.damping_max = 40.0
	p.angular_velocity_min = -300.0
	p.angular_velocity_max = 300.0
	p.angle_min = -180.0
	p.angle_max = 180.0
	s.get_parent().add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)


func _on_day_passed(_day_number: int = 0) -> void:
	_day += 1
	for cell: Vector2i in _cut.keys():
		if _day - int(_cut[cell]) >= regrow_days and not (_fort_node() and _fort_node().is_enclosed(cell)):
			_regrow(cell)
	for cell: Vector2i in _mown.keys():
		if _tufts.has(cell) and not is_instance_valid(_tufts[cell]):
			_mown.erase(cell) # built on or dug up
		elif _day - int(_mown[cell]) >= regrow_days and not (_fort_node() and _fort_node().is_enclosed(cell)):
			_mown.erase(cell)
			if _tufts.has(cell):
				_show_tuft(_tufts[cell], true)


func _fort_node() -> Fort:
	return get_tree().get_first_node_in_group(&"fort") as Fort


## Grows a cut clump back at once (tests and debugging use it too).
func _regrow(cell: Vector2i) -> void:
	if _cells.has(cell): # (out in the wilds it grows unseen)
		_paint(_cells[cell] as Sprite2D, _clump_for(cell))
	_cut.erase(cell)


## Grows every cut clump back now.
func regrow_all() -> void:
	for cell: Vector2i in _cut.keys():
		_regrow(cell)
	for cell: Vector2i in _mown.keys():
		if is_instance_valid(_tufts.get(cell)):
			_show_tuft(_tufts[cell], true)
	_mown.clear()


# ---------------------------------------------------------------- placing

func _build() -> void:
	_ground = get_tree().get_first_node_in_group(&"world_ground") as TileMapLayer
	if _ground == null:
		return
	_built = true
	for n in get_tree().get_nodes_in_group(&"ground_cover"):
		_tufts[_ground.local_to_map(_ground.to_local((n as Node2D).global_position))] = n
	_water = get_tree().get_first_node_in_group(&"world_water") as TileMapLayer
	var entities := _ground.get_parent().get_node_or_null(^"Entities") as Node2D
	if entities == null:
		return
	_rules = meadow_rules()
	_noise.seed = rng_seed
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise.frequency = noise_frequency
	_noise.fractal_octaves = 2
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed + 3
	var space := get_world_2d().direct_space_state
	var chunks: Dictionary = {}
	for cell: Vector2i in _ground.get_used_cells():
		if not WildsGen.CORE.has_point(cell) or _noise.get_noise_2d(cell.x, cell.y) < patch_threshold - 0.13 or _dirt(cell) > MAX_DIRT or _ragged(cell, _noise.get_noise_2d(cell.x, cell.y) - patch_threshold, _dirt(cell)):
			continue
		if _kept_clear(cell) or _near_water(cell):
			continue
		var at := _ground.to_global(_ground.map_to_local(cell))
		# well off the tile grid, so the meadow doesn't show rows
		var base := (at + Vector2(rng.randf_range(-6, 6), rng.randf_range(-1, 9))).round()
		if not _free(space, at) or not _free(space, base + Vector2(0, -1)):
			continue
		var key := Vector2i(floori(float(cell.x) / CHUNK), floori(float(cell.y) / CHUNK))
		var chunk: Node2D = chunks.get(key)
		if chunk == null:
			chunk = Node2D.new()
			chunk.name = "Grass_%d_%d" % [key.x, key.y]
			chunk.y_sort_enabled = true
			var tile := Vector2(_ground.tile_set.tile_size)
			chunk.set_meta(&"chunk_rect", Rect2(Vector2(key * CHUNK) * tile - Vector2(16, 32),
				Vector2(CHUNK, CHUNK) * tile + Vector2(32, 48)))
			entities.add_child(chunk)
			chunks[key] = chunk
			_chunks.append(chunk)
		_plant(chunk, cell, base, rng.randf() < 0.5)
	_last_view = Rect2() # cull on the next frame
	var wilds := Wilds.of(get_tree())
	if wilds:
		wilds.chunk_loaded.connect(_on_chunk_loaded)
		wilds.chunk_unloaded.connect(_on_chunk_unloaded)
		for key: Vector2i in wilds.chunks():
			_on_chunk_loaded(key, wilds.chunks()[key])


## What decides where a meadow is out in the wilds, for `meadow` (LandWorker has its own).
func meadow_rules() -> Dictionary:
	return {"seed": rng_seed, "frequency": noise_frequency, "threshold": patch_threshold, "accents": accent_chance}


## A meadow frays at its edges and thins where the ground is bare, so it never ends in a straight line. True: no grass on this tile.
static func _ragged(cell: Vector2i, inside: float, dirt: int) -> bool:
	return _luck(cell, 0.0) < 0.5 - inside * 4.0 or dirt > 0 and _luck(cell, 9.7) < 0.4


static func _luck(cell: Vector2i, other: float) -> float:
	var x := sin(cell.x * 12.9898 + cell.y * 78.233 + other) * 43758.5453
	return x - floorf(x)


static func _meadow_noise(rules: Dictionary) -> FastNoiseLite:
	var noise := FastNoiseLite.new()
	noise.seed = rules["seed"]
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = rules["frequency"]
	noise.fractal_octaves = 2
	return noise


## The clumps of a wild chunk: [cell, foot, flipped, which]. `data`: what WildsGen says of it, `wet`: cells with water.
static func meadow(key: Vector2i, data: Dictionary, rules: Dictionary, wet: Dictionary) -> Array:
	var out: Array = []
	if not rules.has("noise"):
		rules["noise"] = _meadow_noise(rules)
	var noise: FastNoiseLite = rules["noise"]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([rules["seed"], key])
	var solid: Dictionary = data["solid"]
	for t: Array in data["tiles"]:
		var cell: Vector2i = t[0]
		if noise.get_noise_2d(cell.x, cell.y) < float(rules["threshold"]) - 0.13 or int(Puddles.DIRT_CORNERS.get(t[1], 4)) > MAX_DIRT or solid.has(cell - key * WildsGen.CHUNK):
			continue
		if _ragged(cell, noise.get_noise_2d(cell.x, cell.y) - float(rules["threshold"]), int(Puddles.DIRT_CORNERS.get(t[1], 4))):
			continue
		if Lairland.bare(Vector2(cell)):
			continue
		var base := (Vector2(cell * 16) + Vector2(8, 8) + Vector2(rng.randf_range(-6, 6), rng.randf_range(-1, 9))).round()
		var flip := rng.randf() < 0.5
		var dry := true
		for i in 25:
			dry = dry and not wet.has(cell + Vector2i(i % 5 - 2, i / 5 - 2))
		if dry:
			out.append([cell, base, flip, clump_index(cell, rules["accents"])])
	return out


## A piece of the wilds is there: its meadows grow in it (always the same ones), cut where he cut them.
func _on_chunk_loaded(key: Vector2i, chunk: Node2D) -> void:
	var mine: Array[Vector2i] = []
	for n in chunk.get_children():
		if n.is_in_group(&"ground_cover"):
			var cell := Vector2i(((n as Node2D).position / 16.0).floor())
			_tufts[cell] = n
			mine.append(cell)
			if _mown.has(cell):
				_show_tuft(n as Node2D, false)
	var wilds := Wilds.of(get_tree())
	var data := wilds.data(key)
	if not data.has("grass"):
		data["grass"] = meadow(key, data, _rules, wilds.wet)
	for g: Array in data["grass"]:
		var cell: Vector2i = g[0]
		if _kept_clear(cell):
			continue
		_plant(chunk, cell, g[1], g[2])
		mine.append(cell)
		if _cut.has(cell):
			_paint(_cells[cell] as Sprite2D, _stubbles[absi(cell.x + cell.y) % _stubbles.size()])
	_wild[key] = mine


func _on_chunk_unloaded(key: Vector2i) -> void:
	for cell: Vector2i in _wild.get(key, []):
		_cells.erase(cell)
		_tufts.erase(cell)
	_wild.erase(key)


func _plant(chunk: Node2D, cell: Vector2i, base: Vector2, flip: bool) -> void:
	var s := Sprite2D.new()
	_paint(s, _clump_for(cell))
	s.centered = false
	s.offset = Vector2(-19, -31) # the clump's base on the node
	s.flip_h = flip
	s.material = _material
	s.position = base
	s.self_modulate = Lairland.tinted(Vector2(cell))
	chunk.add_child(s)
	_cells[cell] = s


## This tile's clump (always the same one, so it grows back as it was): plain grass, or here and there
## a flowering one; which flower goes by area, so they gather.
func _clump_for(cell: Vector2i) -> Texture2D:
	return _clumps[clump_index(cell, accent_chance)]


static func clump_index(cell: Vector2i, accents: float) -> int:
	var h := absi(hash(cell))
	if float(h % 1000) / 1000.0 < accents:
		var area := absi(hash(Vector2i(floori(cell.x / 9.0), floori(cell.y / 9.0))))
		return PLAIN_CLUMPS + area % (CLUMPS - PLAIN_CLUMPS)
	return (h / 1000) % PLAIN_CLUMPS


func _dirt(cell: Vector2i) -> int:
	return int(Puddles.DIRT_CORNERS.get(_atlas(cell), 4))


func _atlas(cell: Vector2i) -> Vector2i:
	var wilds := Wilds.of(get_tree())
	return wilds.atlas(cell) if wilds else _ground.get_cell_atlas_coords(cell)


## Nothing grows under what is built there (Fort).
func clear_under(rect: Rect2) -> void:
	for y in range(floori(rect.position.y / 16.0), ceili(rect.end.y / 16.0)):
		for x in range(floori(rect.position.x / 16.0), ceili(rect.end.x / 16.0)):
			var cell := Vector2i(x, y)
			if _cells.has(cell):
				(_cells[cell] as Sprite2D).queue_free()
				_cells.erase(cell)
				_cut.erase(cell)


func _kept_clear(cell: Vector2i) -> bool:
	if TownPlan.TOWN.grow(3).has_point(cell):
		return true
	if _fort == null:
		_fort = get_tree().get_first_node_in_group(&"fort")
	if _fort and bool(_fort.call(&"is_taken", cell)):
		return true
	var home := get_tree().get_first_node_in_group(&"home")
	if home and bool(home.call(&"is_taken", cell)):
		return true
	for spot: Vector2i in keep_clear:
		if Vector2(cell).distance_to(Vector2(spot)) < float(keep_clear[spot]):
			return true
	return false


func _near_water(cell: Vector2i) -> bool:
	if _water == null:
		return false
	for y in range(-2, 3):
		for x in range(-2, 3):
			if _water.get_cell_source_id(cell + Vector2i(x, y)) >= 0:
				return true
	return false


func _free(space: PhysicsDirectSpaceState2D, at: Vector2) -> bool:
	var query := PhysicsPointQueryParameters2D.new()
	query.position = at
	query.collision_mask = WaterRules.SOLID
	return space.intersect_point(query, 1).is_empty()


func _player_node() -> Node2D:
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(&"player") as Node2D
	return _player


# ---------------------------------------------------------------- saving (SaveGame)


func save_state() -> Dictionary:
	var ages := {}
	for cell: Vector2i in _cut:
		ages[cell] = _day - int(_cut[cell]) # days since it was cut
	var mown := {}
	for cell: Vector2i in _mown:
		mown[cell] = _day - int(_mown[cell])
	return {"cut": ages, "mown": mown}


func load_state(state: Dictionary) -> void:
	regrow_all()
	var ages: Dictionary = state.get("cut", {})
	for cell: Vector2i in ages:
		if _cells.has(cell):
			_paint(_cells[cell] as Sprite2D, _stubbles[absi(cell.x + cell.y) % _stubbles.size()])
		if _cells.has(cell) or not WildsGen.CORE.has_point(cell):
			_cut[cell] = _day - int(ages[cell])
	var mown: Dictionary = state.get("mown", {})
	for cell: Vector2i in mown:
		if _tufts.has(cell) and is_instance_valid(_tufts[cell]):
			_show_tuft(_tufts[cell], false)
			_mown[cell] = _day - int(mown[cell])
		elif not WildsGen.CORE.has_point(cell):
			_mown[cell] = _day - int(mown[cell])
