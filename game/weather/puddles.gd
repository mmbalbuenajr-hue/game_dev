class_name Puddles
extends Node2D
## Rain puddles and rain-soaked mud. Group: puddles.
##
## The ground has a `wetness` (0..1): rain raises it (faster and higher in heavier rain: light rain
## tops out about halfway), and once the rain stops it dries back to 0, quicker in Summer and by day,
## slower in Winter, at night, under cloud or in fog. `dampness` follows it but dries slower.
##
## Every rain that falls on dry ground is a new episode: the puddles and mud patches are scattered
## afresh, in random places (bare dirt, and open grass now and then; never in tall grass, by ponds, on
## or under anything standing). Puddles come in five sizes, the big pools rarer; each has a depth map
## (made here, mirrored at random) and a threshold: low ones are the hollows that fill first and dry
## last, high ones (the big pools lean high) only fill in heavy rain, and a puddle spreads from its
## deepest point as wetness rises past its threshold, so heavy rain brings more and bigger puddles.
## Damp soil rings them and lingers after the water.
##
## Drawing (game/weather/puddle.gdshader): only sites near the camera get sprites (pooled): the damp
## ring underneath, then the water, whose texture is the water at that fill (`FILL_LEVELS` pictures per
## shape), so it clips its reflections to the water: the player, monsters and the props standing just
## behind it, mirrored about their feet and tinted. Rain drops ring the water; walking through it
## (player, and monsters in view) sends two ripple rings out from each step, throws up drops and plays
## puddle_step.
##
## Mud: rain soaks patches of soil (dark glossy mud with worm casts). The shovel digs Earthworms out of
## one (`dig_at`, on the player's tool_used): 1-3, bait for fishing; the patch is then turned earth.
## Mud dries off with the ground. Worms (the critters) come up there too.

const CLOCK := preload("res://game/autoload/game_clock.gd")
const SHADER := preload("res://game/weather/puddle.gdshader")
const PICKUP := preload("res://game/items/item_pickup.gd")
const STEP_SOUND_PATH := "res://assets/audio/sfx/puddle_step.tres"
const DIG_SOUND_PATH := "res://assets/audio/sfx/pluck.tres"
const WORM_PATH := "res://data/items/earthworm.tres"
## Dirt corners (0..4) of each ground tile, by atlas coords (the build script's WANG table).
const DIRT_CORNERS := {
	Vector2i(0, 0): 1, Vector2i(1, 0): 2, Vector2i(2, 0): 3, Vector2i(3, 0): 2,
	Vector2i(0, 1): 2, Vector2i(1, 1): 3, Vector2i(2, 1): 4, Vector2i(3, 1): 3,
	Vector2i(0, 2): 1, Vector2i(1, 2): 2, Vector2i(2, 2): 3, Vector2i(3, 2): 2,
	Vector2i(0, 3): 0, Vector2i(1, 3): 1, Vector2i(2, 3): 2, Vector2i(3, 3): 1,
}
## Puddle shapes (px; even, so they sit on the pixel grid) and how often each size is picked.
const SIZES := [Vector2i(28, 14), Vector2i(42, 20), Vector2i(58, 28), Vector2i(76, 34), Vector2i(96, 42)]
const SIZE_WEIGHTS := [0.27, 0.26, 0.22, 0.15, 0.1]
## Mud patch shapes.
const MUD_SIZES := [Vector2i(30, 16), Vector2i(38, 20), Vector2i(46, 22)]
const SHAPES_PER_SIZE := 4
## Water pictures per shape (the water at 1/n .. n/n of its fill).
const FILL_LEVELS := 20
const BUCKET := 128.0
const RIPPLE_LIFE := 1.2
const MAX_RIPPLES := 6
## A brim-full puddle covers this much of its depth map; the rest is the muddy rim.
const FULL := 0.88
## Reflections: tint (and see-through), drawn over the water.
const REFLECT_TINT := Color(0.6, 0.7, 0.76, 0.5)
const PUDDLE := &"puddle"
const MUD := &"mud"

## Seed for each rain's scatter (0 = a different one every time).
@export var rng_seed: int = 0
## How many puddles and mud patches a rain scatters over the map, and how many tries it takes at most.
@export var puddle_target: int = 650
@export var mud_target: int = 320
@export var max_tries: int = 30000
## Tries per physics frame while a rain's scatter is still going (the first batch is made at once).
@export var tries_per_frame: int = 1200
## Chance that a try on grass (not bare dirt) is kept: puddles mostly lie on the dirt paths.
@export var grass_chance: float = 0.35
## No two sites closer than this many tiles.
@export var site_spacing: int = 3
## Highest threshold a puddle can have (it fills only in heavy rain, and dries first).
@export var max_threshold: float = 0.75
## Game seconds to fill dry ground in the heaviest rain (lighter rain is slower and stops lower).
@export var fill_seconds: float = 60.0
## Game seconds for full puddles to dry out completely (Autumn, by day, clear sky).
@export var dry_seconds: float = 150.0
## Drying speed by season, phase of day and weather (multiplied; missing = 1).
@export var season_drying: Dictionary = {&"summer": 1.8, &"spring": 1.1, &"autumn": 1.0, &"winter": 0.5}
@export var phase_drying: Dictionary = {&"day": 1.0, &"dusk": 0.7, &"night": 0.45}
@export var weather_drying: Dictionary = {&"overcast": 0.7, &"fog": 0.4}
## Seconds between step ripples while walking in a puddle (at walking speed; faster when running).
@export var step_interval: float = 0.32
## Sprites are kept for sites this far outside the view (px).
@export var view_margin: float = 64.0
## Earthworms dug from a mud patch: weights for 1, 2, 3.
@export var worm_weights: PackedFloat32Array = PackedFloat32Array([0.5, 0.35, 0.15])

## Ground wetness, 0 (dry) .. 1 (soaked: every puddle full).
var wetness: float = 0.0
## Like wetness, but slower to dry: the damp soil round the puddles, and the mud.
var dampness: float = 0.0
## Rains so far that began on dry ground (each scatters the puddles afresh).
var episode: int = 0

var _clock: Node
var _weather: Node
var _ground: TileMapLayer
var _water: TileMapLayer
var _farm: Node
var _grass: Node
var _player: Node2D
var _ready_world := false
var _shapes: Array[Dictionary] = [] # {image, texture, size, levels: Array[ImageTexture]}
var _mud_shapes: Array[Dictionary] = []
var _sites: Array[Dictionary] = [] # {pos, cell, kind, shape, flip, threshold, dug, seed}
var _buckets: Dictionary = {} # Vector2i -> Array[int]
var _props: Dictionary = {} # Vector2i bucket -> Array[Node2D] (things standing)
var _fires: Array[Vector2] = []
var _active: Dictionary = {} # site index -> {under, water, reflect}
var _pool_under: Array[Sprite2D] = []
var _pool_water: Array[Sprite2D] = []
var _under_layer: Node2D
var _water_layer: Node2D
var _ripples: Array[Vector4] = [] # world x, y, start time, strength
var _anim_time: float = 0.0
var _was_inside := false
var _step_left: float = 0.0
var _monster_steps: Dictionary = {} # instance id -> seconds to the next step ripple
var _drops: Array[CPUParticles2D] = []
var _drop_next: int = 0
var _sounds: Array[AudioStreamPlayer2D] = []
var _sound_next: int = 0
var _step_sound: AudioStream
var _dig_sound: AudioStream
var _rng := RandomNumberGenerator.new()
var _scatter_rng := RandomNumberGenerator.new()
var _scatter_left: int = 0
var _wild_queue: Array[Vector2i] = [] # chunks of the wilds waiting for their puddles
var _wild_sites: Dictionary = {} # chunk -> its sites
var _wild_seed: int = 0
var _scatter_taken: Dictionary = {}
var _scatter_puddles: int = 0
var _scatter_muds: int = 0


func _ready() -> void:
	add_to_group(&"puddles")
	_clock = get_node_or_null(^"/root/GameClock")
	if ResourceLoader.exists(STEP_SOUND_PATH):
		_step_sound = load(STEP_SOUND_PATH)
	if ResourceLoader.exists(DIG_SOUND_PATH):
		_dig_sound = load(DIG_SOUND_PATH)
	_rng.randomize()
	_make_shapes()
	_under_layer = Node2D.new()
	_under_layer.name = "Damp"
	add_child(_under_layer)
	_water_layer = Node2D.new()
	_water_layer.name = "Water"
	add_child(_water_layer)
	for i in 4:
		var drops := _make_drops()
		add_child(drops)
		_drops.append(drops)
		var sound := AudioStreamPlayer2D.new()
		sound.bus = &"SFX"
		sound.max_distance = 420.0
		add_child(sound)
		_sounds.append(sound)


func _process(delta: float) -> void:
	var speed: float = _clock.time_scale if _clock else 1.0
	if _clock and InputMap.has_action(&"time_fast") and Input.is_action_pressed(&"time_fast"):
		speed *= float(_clock.fast_forward)
	advance(delta * speed)
	_anim_time += delta
	_refresh_sprites()


func _physics_process(delta: float) -> void:
	if not _ready_world:
		_find_world()
	if _scatter_left > 0:
		_scatter(tries_per_frame)
	_scatter_wild()
	_check_steps(delta)


## Moves the ground's wetness on by game seconds (rain soaks it, dry weather dries it). Rain on dry
## ground scatters new puddles.
func advance(seconds: float) -> void:
	var rain := _rain()
	if rain > 0.02:
		if dampness <= 0.0 or _sites.is_empty():
			new_episode()
		var cap := 0.25 + 0.75 * rain
		if wetness < cap:
			wetness = minf(cap, wetness + seconds / maxf(fill_seconds, 0.01) * sqrt(rain))
		else:
			wetness = maxf(cap, wetness - seconds / maxf(dry_seconds, 0.01) * 0.5)
	else:
		wetness = maxf(0.0, wetness - seconds / maxf(dry_seconds, 0.01) * drying_factor())
	dampness = maxf(wetness, dampness - seconds / maxf(dry_seconds, 0.01) * 0.5 * drying_factor())


## Sets the ground's wetness (and dampness) at once: tests and debugging. Scatters puddles if there
## are none yet.
func set_wetness(value: float) -> void:
	wetness = clampf(value, 0.0, 1.0)
	dampness = wetness
	if wetness > 0.0 and _sites.is_empty():
		new_episode()


## How fast puddles dry now (1 = Autumn day, clear sky).
func drying_factor() -> float:
	var f := 1.0
	if _clock:
		f *= float(season_drying.get(_clock.season, 1.0))
		f *= float(phase_drying.get(_clock.call(&"phase"), 1.0))
	var w := _weather_node()
	if w and w.get(&"current"):
		f *= float(weather_drying.get((w.get(&"current") as Resource).get(&"id"), 1.0))
	return f


## How full a puddle is (0..FULL), or how far a mud patch has soaked (0..1).
func site_fill(i: int) -> float:
	var site := _sites[i]
	var th: float = site["threshold"]
	if site["kind"] == MUD:
		return clampf((dampness * 2.0 - th) / (1.0 - th), 0.0, 1.0)
	return clampf((wetness - th) / (1.0 - th), 0.0, 1.0) * FULL


func site_damp(i: int) -> float:
	if dampness <= 0.005 or _sites[i]["kind"] == MUD:
		return 0.0
	var th: float = _sites[i]["threshold"]
	return clampf((dampness * 1.2 - th) / (1.0 - th), 0.0, 1.0)


func site_count() -> int:
	return _sites.size()


func puddle_count() -> int:
	return _sites.filter(func(s: Dictionary) -> bool: return s["kind"] == PUDDLE).size()


func mud_count() -> int:
	return _sites.filter(func(s: Dictionary) -> bool: return s["kind"] == MUD).size()


## The widest puddle this rain (px).
func largest_puddle() -> int:
	var w := 0
	for s in _sites:
		if s["kind"] == PUDDLE:
			w = maxi(w, (_shapes[s["shape"]]["size"] as Vector2i).x)
	return w


## Where the puddles of this rain are (tests).
func puddle_positions() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for s in _sites:
		if s["kind"] == PUDDLE:
			out.append(s["pos"])
	return out


## Water on the ground now: the puddles' fill × their area (tests).
func water_amount() -> float:
	var total := 0.0
	for i in _sites.size():
		if _sites[i]["kind"] == PUDDLE:
			var size: Vector2i = _shapes[_sites[i]["shape"]]["size"]
			total += site_fill(i) * size.x * size.y
	return total


## How far inside a puddle's water that point is (0 = dry ground).
func water_depth(at: Vector2) -> float:
	if wetness <= 0.0:
		return 0.0
	for i in _sites_in(Rect2(at, Vector2.ZERO).grow(64.0)):
		if _sites[i]["kind"] == PUDDLE:
			var d := _depth_in(i, at)
			if d > 0.0:
				return d
	return 0.0


func is_puddle(at: Vector2) -> bool:
	return water_depth(at) > 0.0


## The centre of the nearest puddle with water within radius, at least `min_width` px wide
## (Vector2.INF if none).
func puddle_near(at: Vector2, radius: float, min_width: int = 0) -> Vector2:
	return _nearest(at, radius, func(i: int) -> bool: return _has_water(i) and (_shape_of(i)["size"] as Vector2i).x >= min_width)


func _has_water(i: int) -> bool:
	return _sites[i]["kind"] == PUDDLE and site_fill(i) > 0.0 and is_puddle(_sites[i]["pos"])


## The centre of the nearest soaked mud patch not dug yet within radius (Vector2.INF if none).
func mud_near(at: Vector2, radius: float) -> Vector2:
	return _nearest(at, radius, _diggable)


## A damp spot near there for a worm (the critter) to come up: a soaked mud patch, or the damp soil by
## a puddle. Vector2.INF if there's none.
func damp_spot_near(at: Vector2, radius: float) -> Vector2:
	var found: Array[int] = []
	for i in _sites_in(Rect2(at, Vector2.ZERO).grow(radius)):
		var pos: Vector2 = _sites[i]["pos"]
		if pos.distance_to(at) > radius or _under_plot(i):
			continue
		if (_sites[i]["kind"] == MUD and site_fill(i) > 0.2) or site_damp(i) > 0.2:
			found.append(i)
	if found.is_empty():
		return Vector2.INF
	var i: int = found[_rng.randi() % found.size()]
	var edge := Vector2.from_angle(_rng.randf() * TAU) * Vector2(_shape_of(i)["size"]) * Vector2(0.4, 0.35)
	return (_sites[i]["pos"] as Vector2) + edge


## Digs a soaked mud patch at that spot (the shovel): 1-3 Earthworms pop out and the patch is turned
## earth. False if there's no diggable mud there.
func dig_at(at: Vector2) -> bool:
	for i in _sites_in(Rect2(at, Vector2.ZERO).grow(48.0)):
		if not _diggable(i):
			continue
		var size: Vector2i = _shape_of(i)["size"]
		var d := (at - (_sites[i]["pos"] as Vector2)) / (Vector2(size) / 2.0 + Vector2(4, 4))
		if d.length() > 1.0:
			continue
		_sites[i]["dug"] = true
		_dig_effects(_sites[i]["pos"])
		var worm: ItemData = load(WORM_PATH) if ResourceLoader.exists(WORM_PATH) else null
		if worm:
			for k in 1 + _pick(worm_weights):
				var pickup := Node2D.new()
				pickup.set_script(PICKUP)
				pickup.set(&"item", worm)
				pickup.position = (_sites[i]["pos"] as Vector2) + Vector2(0, -2)
				_entities().add_child(pickup)
				pickup.call(&"pop", Vector2(_rng.randf_range(-12, 12), _rng.randf_range(4, 12)))
		return true
	return false


## Ripples, drops and a splash where something stepped into a puddle. False if there's no water there.
func splash(at: Vector2, strength: float = 1.0, volume_db: float = -6.0) -> bool:
	if water_depth(at) <= 0.0:
		return false
	var spot := at.floor()
	_ripples.append(Vector4(spot.x, spot.y, _anim_time, strength))
	while _ripples.size() > 16:
		_ripples.pop_front()
	var drops := _drops[_drop_next]
	_drop_next = (_drop_next + 1) % _drops.size()
	drops.global_position = spot + Vector2(0, -1)
	drops.amount = clampi(int(6 * strength), 3, 14)
	drops.initial_velocity_max = 50.0 * strength
	drops.restart()
	_play(_step_sound, spot, volume_db + 4.0 * (strength - 1.0))
	return true


## Ripples still spreading (tests).
func ripple_count() -> int:
	var n := 0
	for r in _ripples:
		if _anim_time - r.z <= RIPPLE_LIFE:
			n += 1
	return n


## How many sites have sprites now (tests).
func shown_count() -> int:
	return _active.size()


## How many mirrored pictures the drawn puddles hold now (tests).
func reflection_count() -> int:
	var n := 0
	for i: int in _active:
		var r: Node2D = _active[i].get("reflect")
		if r:
			for holder in r.get_children():
				for copy in holder.get_children():
					n += 1 if (copy as CanvasItem).visible else 0
	return n


# ---------------------------------------------------------------- episodes

## Scatters this rain's puddles and mud patches afresh, in random places (the old ones go).
func new_episode(seed_value: int = 0) -> void:
	if not _ready_world:
		_find_world()
		if not _ready_world:
			return
	episode += 1
	_release_all()
	_sites.clear()
	_buckets.clear()
	_ripples.clear()
	if seed_value != 0:
		_scatter_rng.seed = seed_value
	elif rng_seed != 0:
		_scatter_rng.seed = rng_seed + episode
	elif Coop.active() and _clock: # co-op: the same puddles for everyone that day
		_scatter_rng.seed = 7919 * int(_clock.get(&"day")) + 17
	else:
		_scatter_rng.randomize()
	_scatter_left = max_tries
	_scatter_taken.clear()
	_scatter_puddles = 0
	_scatter_muds = 0
	_scatter(tries_per_frame) # the first batch at once; the rest over the next frames
	_wild_sites.clear()
	_wild_seed = _scatter_rng.seed
	var wilds := Wilds.of(get_tree())
	if wilds:
		for key: Vector2i in wilds.chunks():
			_wild_queue.append(key)


## Out in the wilds each chunk gets its share of this rain's puddles when it comes up.
func _on_chunk_loaded(key: Vector2i, chunk: Node2D) -> void:
	for n in chunk.get_children():
		if n is Node2D and not n.is_in_group(&"ground_cover") and not n is Sprite2D:
			var b := Vector2i(((n as Node2D).global_position / BUCKET).floor())
			if not _props.has(b):
				_props[b] = []
			(_props[b] as Array).append(n)
	if episode > 0:
		_wild_queue.append(key)


func _on_chunk_unloaded(key: Vector2i) -> void:
	_wild_queue.erase(key)
	for i: int in _wild_sites.get(key, []):
		if _active.has(i):
			_release(i)
		var b := Vector2i(((_sites[i]["pos"] as Vector2) / BUCKET).floor())
		if _buckets.has(b):
			(_buckets[b] as Array).erase(i)
	_wild_sites.erase(key)
	var from := Vector2i((Wilds.chunk_rect(key).position / BUCKET).floor())
	for y in range(0, 4):
		for x in range(0, 4):
			var b := from + Vector2i(x, y)
			if _props.has(b):
				_props[b] = (_props[b] as Array).filter(func(n: Variant) -> bool: return is_instance_valid(n) and not (n as Node).is_queued_for_deletion() and Wilds.key_at((n as Node2D).global_position) != key)


func _scatter_wild() -> void:
	if _wild_queue.is_empty() or _scatter_left > 0:
		return
	var key: Vector2i = _wild_queue.pop_front()
	if _wild_sites.has(key):
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([_wild_seed, key])
	var mine: Array[int] = []
	for t in 60:
		if mine.size() >= 9:
			break
		var i := _try_site(key * WildsGen.CHUNK + Vector2i(rng.randi_range(0, WildsGen.CHUNK - 1), rng.randi_range(0, WildsGen.CHUNK - 1)), rng.randf() < 0.33, rng)
		if i >= 0:
			mine.append(i)
	_wild_sites[key] = mine


## Finishes this rain's scatter now (tests).
func finish_scatter() -> void:
	while _scatter_left > 0:
		_scatter(tries_per_frame)


## Tries `tries` random tiles for this rain's puddles and mud patches.
func _scatter(tries: int) -> void:
	var rng := _scatter_rng
	var rect := WildsGen.CORE if Wilds.of(get_tree()) else _ground.get_used_rect()
	for t in mini(tries, _scatter_left):
		_scatter_left -= 1
		if _scatter_puddles >= puddle_target and _scatter_muds >= mud_target:
			_scatter_left = 0
			return
		var cell := rect.position + Vector2i(rng.randi_range(0, rect.size.x - 1), rng.randi_range(0, rect.size.y - 1))
		var mud_turn := _scatter_muds < mud_target and (_scatter_puddles >= puddle_target or rng.randf() < 0.33)
		if _try_site(cell, mud_turn, rng) >= 0:
			if mud_turn:
				_scatter_muds += 1
			else:
				_scatter_puddles += 1


## A puddle (or a patch of mud) at that tile if there is room for one: its number, or -1.
func _try_site(cell: Vector2i, mud: bool, rng: RandomNumberGenerator) -> int:
	if _ground.get_cell_source_id(cell) < 0:
		return -1
	if _dirt(cell) < 3 and rng.randf() > grass_chance:
		return -1
	if _near_taken(_scatter_taken, cell) or _near_water(cell):
		return -1
	var at := _ground.to_global(_ground.map_to_local(cell)).round()
	if _fires.any(func(f: Vector2) -> bool: return f.distance_to(at) < 56.0):
		return -1
	var site := {"pos": at, "cell": cell, "kind": MUD if mud else PUDDLE, "flip": rng.randf() < 0.5, "dug": false,
		"seed": rng.randf() * 100.0}
	if mud:
		var shape_i := rng.randi_range(0, _mud_shapes.size() - 1)
		if not _room_for(at, _mud_shapes[shape_i]["size"]):
			return -1
		site["shape"] = shape_i
		site["threshold"] = rng.randf_range(0.0, 0.35)
	else:
		var size_class := _pick(PackedFloat32Array(SIZE_WEIGHTS), rng)
		while size_class >= 0 and not _room_for(at, SIZES[size_class]):
			size_class -= 1
		if size_class < 0:
			return -1
		site["shape"] = size_class * SHAPES_PER_SIZE + rng.randi_range(0, SHAPES_PER_SIZE - 1)
		# hollows (low thresholds) are commoner than high spots; the big pools lean late
		site["threshold"] = minf(max_threshold, max_threshold * pow(rng.randf(), 1.4) + 0.06 * size_class)
	var i := _sites.size()
	_sites.append(site)
	_scatter_taken[cell] = true
	var b := Vector2i((at / BUCKET).floor())
	if not _buckets.has(b):
		_buckets[b] = []
	(_buckets[b] as Array).append(i)
	return i


func _find_world() -> void:
	_ground = get_tree().get_first_node_in_group(&"world_ground") as TileMapLayer
	if _ground == null:
		return
	_ready_world = true
	_water = get_tree().get_first_node_in_group(&"world_water") as TileMapLayer
	_farm = get_tree().get_first_node_in_group(&"farm_land")
	_grass = get_tree().get_first_node_in_group(&"tall_grass")
	_fires.clear()
	for f: Node in get_tree().get_nodes_in_group(&"rest_point"):
		_fires.append((f as Node2D).global_position)
	_index_props()
	var wilds := Wilds.of(get_tree())
	if wilds and not wilds.chunk_loaded.is_connected(_on_chunk_loaded):
		wilds.chunk_loaded.connect(_on_chunk_loaded)
		wilds.chunk_unloaded.connect(_on_chunk_unloaded)


## Everything standing (by 128 px bucket): Entities' children with the prop chunks opened, less the
## ground-cover grass (tufts poking out of a puddle are fine), the tall grass, pickups and the player.
func _index_props() -> void:
	_props.clear()
	var nodes: Array[Node] = []
	for c in _entities().get_children():
		if c.is_in_group(&"map_chunk"):
			nodes.append_array(c.get_children())
		elif not String(c.name).begins_with("Grass_"):
			nodes.append(c)
	for n in nodes:
		if not n is Node2D or n.is_in_group(&"ground_cover") or n.is_in_group(&"player") or n.is_in_group(&"pickup") \
				or n.is_in_group(&"monster"):
			continue
		var at := (n as Node2D).global_position
		var b := Vector2i((at / BUCKET).floor())
		if not _props.has(b):
			_props[b] = []
		(_props[b] as Array).append(n)


func _dirt(cell: Vector2i) -> int:
	var wilds := Wilds.of(get_tree())
	return int(DIRT_CORNERS.get(wilds.atlas(cell) if wilds else _ground.get_cell_atlas_coords(cell), 0))


func _near_taken(taken: Dictionary, cell: Vector2i) -> bool:
	for y in range(-site_spacing, site_spacing + 1):
		for x in range(-site_spacing, site_spacing + 1):
			if taken.has(cell + Vector2i(x, y)):
				return true
	return false


func _near_water(cell: Vector2i) -> bool:
	if _water == null:
		return false
	for y in range(-3, 4):
		for x in range(-3, 4):
			if _water.get_cell_source_id(cell + Vector2i(x, y)) >= 0:
				return true
	return false


## True if a site of that size fits there: nothing solid on it (a grid of points over the oval), no
## tall grass on it, and no prop whose picture would cover it.
func _room_for(at: Vector2, size: Vector2i) -> bool:
	var b := Vector2i((at / BUCKET).floor())
	for y in range(b.y - 1, b.y + 2):
		for x in range(b.x - 1, b.x + 2):
			for item: Variant in _props.get(Vector2i(x, y), []):
				if not is_instance_valid(item):
					continue
				var p := (item as Node2D).global_position
				if absf(p.x - at.x) < size.x / 2.0 + 10.0 and p.y > at.y - size.y / 2.0 - 6.0 and p.y < at.y + 56.0:
					return false
	var half := Vector2(size) / 2.0 - Vector2(2, 1)
	var space := get_world_2d().direct_space_state
	var steps := Vector2i(maxi(2, int(size.x / 14.0)), maxi(1, int(size.y / 10.0)))
	for gy in range(-steps.y, steps.y + 1):
		for gx in range(-steps.x, steps.x + 1):
			var o := Vector2(half.x * gx / steps.x, half.y * gy / steps.y)
			if (o / half).length() > 1.0:
				continue
			var p := at + o
			if _grass and bool(_grass.call(&"is_grass", p)):
				return false
			if _is_built_on(p):
				return false
			var query := PhysicsPointQueryParameters2D.new()
			query.position = p
			query.collision_mask = WaterRules.SOLID
			if not space.intersect_point(query, 1).is_empty():
				return false
	return true


func _is_built_on(p: Vector2) -> bool:
	var tile := Vector2i((p / 16.0).floor())
	for g: StringName in [&"fort", &"home"]:
		var builder := get_tree().get_first_node_in_group(g)
		if builder and bool(builder.call(&"is_taken", tile)):
			return true
	return false


func _sites_in(rect: Rect2) -> Array[int]:
	var out: Array[int] = []
	var from := Vector2i((rect.position / BUCKET).floor()) - Vector2i.ONE
	var to := Vector2i((rect.end / BUCKET).floor()) + Vector2i.ONE
	for y in range(from.y, to.y + 1):
		for x in range(from.x, to.x + 1):
			for i: int in _buckets.get(Vector2i(x, y), []):
				out.append(i)
	return out


func _nearest(at: Vector2, radius: float, ok: Callable) -> Vector2:
	var best := Vector2.INF
	for i in _sites_in(Rect2(at, Vector2.ZERO).grow(radius)):
		var pos: Vector2 = _sites[i]["pos"]
		if pos.distance_to(at) <= radius and pos.distance_to(at) < best.distance_to(at) and ok.call(i):
			best = pos
	return best


func _shape_of(i: int) -> Dictionary:
	return _mud_shapes[_sites[i]["shape"]] if _sites[i]["kind"] == MUD else _shapes[_sites[i]["shape"]]


func _diggable(i: int) -> bool:
	return _sites[i]["kind"] == MUD and not _sites[i]["dug"] and site_fill(i) > 0.3 and not _under_plot(i)


## How deep inside puddle i's water that point is (0 = not in it).
func _depth_in(i: int, at: Vector2) -> float:
	var site := _sites[i]
	var shape := _shape_of(i)
	var size: Vector2i = shape["size"]
	var local := (at - (site["pos"] as Vector2) + Vector2(size) / 2.0).floor()
	var x := int(local.x)
	var y := int(local.y)
	if x < 0 or y < 0 or x >= size.x or y >= size.y:
		return 0.0
	if site["flip"]:
		x = size.x - 1 - x
	var px := (shape["image"] as Image).get_pixel(x, y)
	if px.a < 0.5:
		return 0.0
	var fill := site_fill(i)
	if fill <= 0.0 or _under_plot(i):
		return 0.0
	return maxf(0.0, px.r - (1.0 - fill))


## A tilled farm plot on (or next to) the site's tile keeps it dry.
func _under_plot(i: int) -> bool:
	if _farm == null or not is_instance_valid(_farm):
		return false
	var plots: Variant = _farm.get(&"plots")
	if not plots is Dictionary or (plots as Dictionary).is_empty():
		return false
	var cell: Vector2i = _sites[i]["cell"]
	for y in range(-1, 2):
		for x in range(-2, 3):
			if (plots as Dictionary).has(cell + Vector2i(x, y)):
				return true
	return false


## An index picked by weight.
func _pick(weights: PackedFloat32Array, rng: RandomNumberGenerator = null) -> int:
	var total := 0.0
	for w in weights:
		total += w
	var r := (rng if rng else _rng).randf() * total
	for k in weights.size():
		r -= weights[k]
		if r <= 0.0:
			return k
	return weights.size() - 1


# ---------------------------------------------------------------- shapes

## Depth maps: an uneven oval (wobbly rim from noise), sometimes with a second hollow beside it, and an
## uneven bottom, so puddles shrink into one or two lopsided pools as they dry. Each puddle shape also
## gets its water at FILL_LEVELS fills (alpha = water, `_level`), which its sprite shows and clips to.
func _make_shapes() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4249
	for size: Vector2i in SIZES:
		for k in SHAPES_PER_SIZE:
			var shape := _shape(size, rng, true)
			shape["levels"] = {} # made when first needed (_level)
			_shapes.append(shape)
	for size: Vector2i in MUD_SIZES:
		for k in 3:
			_mud_shapes.append(_shape(size, rng, false))


## Puddle shape `shape_i`'s water at fill level `level` (0 .. FILL_LEVELS - 1): its depth map, only
## the pixels under water kept. Made the first time it's needed.
func _level(shape_i: int, level: int) -> ImageTexture:
	var shape := _shapes[shape_i]
	var levels: Dictionary = shape["levels"]
	if levels.has(level):
		return levels[level]
	var img: Image = shape["image"]
	var data := img.get_data()
	var cut := int((1.0 - float(level + 1) / FILL_LEVELS * FULL) * 255.0)
	for k in range(0, data.size(), 4):
		if data[k + 3] < 128 or data[k] <= cut:
			data[k + 3] = 0
	var size: Vector2i = shape["size"]
	var tex := ImageTexture.create_from_image(Image.create_from_data(size.x, size.y, false, Image.FORMAT_RGBA8, data))
	levels[level] = tex
	return tex


func _shape(size: Vector2i, rng: RandomNumberGenerator, lobes: bool) -> Dictionary:
	var noise := FastNoiseLite.new()
	noise.seed = rng.randi()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.9
	var centre := Vector2(size) / 2.0 - Vector2(0.5, 0.5)
	var radius := Vector2(size) / 2.0 - Vector2(1.5, 1.5)
	var lobe := lobes and rng.randf() < 0.65
	var lobe_at := Vector2(rng.randf_range(-0.45, 0.45), rng.randf_range(-0.3, 0.3))
	var lobe_r := rng.randf_range(0.4, 0.62)
	var depth := PackedFloat32Array()
	depth.resize(size.x * size.y)
	var top := 0.0
	for y in size.y:
		for x in size.x:
			var n := Vector2((x - centre.x) / radius.x, (y - centre.y) / radius.y)
			var dir := Vector2.from_angle(n.angle())
			var rim := 0.8 + 0.2 * noise.get_noise_2d(dir.x * 1.6, dir.y * 1.6)
			var d := 1.0 - n.length() / rim
			if lobe:
				d = maxf(d, (1.0 - ((n - lobe_at) / lobe_r).length()) * 0.8)
			# an uneven bottom, its lumps the same size whatever the puddle's size
			d += 0.08 * noise.get_noise_2d(x * 0.4 * 42.0 / size.x, y * 0.7 * 20.0 / size.y + 40.0)
			if x == 0 or y == 0 or x == size.x - 1 or y == size.y - 1:
				d = 0.0
			depth[y * size.x + x] = d
			top = maxf(top, d)
	var img := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	for y in size.y:
		for x in size.x:
			var d := depth[y * size.x + x] / maxf(top, 0.001)
			if d > 0.0:
				var v := clampf(d, 0.004, 1.0)
				img.set_pixel(x, y, Color(v, v, v, 1.0))
	return {"image": img, "texture": ImageTexture.create_from_image(img), "size": size}


# ---------------------------------------------------------------- drawing

func _refresh_sprites() -> void:
	if not _ready_world:
		return
	var view := _view_rect()
	var want: Dictionary = {}
	if dampness > 0.005:
		for i in _sites_in(view):
			if (site_fill(i) > 0.0 or site_damp(i) > 0.0) and not _under_plot(i) and view.has_point(_sites[i]["pos"]):
				want[i] = true
	for i: int in _active.keys():
		if not want.has(i):
			_release(i)
	var rain := _rain()
	var movers := _movers(view)
	for i: int in want:
		var entry: Dictionary = _active.get(i, {})
		if entry.is_empty():
			entry = _activate(i)
		var site := _sites[i]
		var fill := site_fill(i)
		var under: Sprite2D = entry["under"]
		var um := under.material as ShaderMaterial
		um.set_shader_parameter(&"fill", fill)
		um.set_shader_parameter(&"damp", site_damp(i))
		um.set_shader_parameter(&"dug", site["dug"])
		um.set_shader_parameter(&"now", _anim_time)
		var water: Sprite2D = entry.get("water")
		if water == null:
			continue
		var level := clampi(int(ceil(fill / FULL * FILL_LEVELS)) - 1, -1, FILL_LEVELS - 1)
		water.visible = level >= 0
		if level < 0:
			continue
		water.texture = _level(site["shape"], level)
		var wm := water.material as ShaderMaterial
		wm.set_shader_parameter(&"fill", fill)
		wm.set_shader_parameter(&"rain", rain)
		wm.set_shader_parameter(&"now", _anim_time)
		wm.set_shader_parameter(&"ripples", _ripples_for(water))
		_update_reflections(entry, water, movers)


func _activate(i: int) -> Dictionary:
	var site := _sites[i]
	var shape := _shape_of(i)
	var under: Sprite2D = _pool_under.pop_back() if not _pool_under.is_empty() else _new_sprite(_under_layer, false)
	under.texture = shape["texture"]
	under.flip_h = site["flip"]
	under.position = site["pos"]
	under.visible = true
	var um := under.material as ShaderMaterial
	um.set_shader_parameter(&"mode", 2 if site["kind"] == MUD else 1)
	um.set_shader_parameter(&"seed", site["seed"])
	var entry := {"under": under}
	if site["kind"] == PUDDLE:
		var water: Sprite2D = _pool_water.pop_back() if not _pool_water.is_empty() else _new_sprite(_water_layer, true)
		water.flip_h = site["flip"]
		water.position = site["pos"]
		water.texture = _level(site["shape"], FILL_LEVELS - 1)
		water.visible = true
		entry["water"] = water
		var reflect := Node2D.new()
		reflect.name = "Reflections"
		reflect.modulate = REFLECT_TINT
		water.add_child(reflect)
		entry["reflect"] = reflect
		_add_static_reflections(entry, i)
	_active[i] = entry
	return entry


func _release(i: int) -> void:
	var entry: Dictionary = _active[i]
	var under: Sprite2D = entry["under"]
	under.visible = false
	_pool_under.append(under)
	var water: Sprite2D = entry.get("water")
	if water:
		var reflect: Node2D = entry.get("reflect")
		if reflect:
			water.remove_child(reflect)
			reflect.queue_free()
		water.visible = false
		_pool_water.append(water)
	_active.erase(i)


func _release_all() -> void:
	for i: int in _active.keys():
		_release(i)


func _new_sprite(layer: Node2D, clips: bool) -> Sprite2D:
	var s := Sprite2D.new()
	s.centered = true
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter(&"mode", 0)
	s.material = mat
	if clips:
		s.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW # its reflections stay on the water
	layer.add_child(s)
	return s


## The newest ripples that reach this sprite (as many as the shader takes).
func _ripples_for(s: Sprite2D) -> Array[Vector4]:
	var out: Array[Vector4] = []
	var rect := Rect2(s.position - s.texture.get_size() / 2.0, s.texture.get_size()).grow(36.0)
	for k in range(_ripples.size() - 1, -1, -1):
		var r := _ripples[k]
		if _anim_time - r.z <= RIPPLE_LIFE and rect.has_point(Vector2(r.x, r.y)):
			out.append(r)
			if out.size() == MAX_RIPPLES:
				break
	while out.size() < MAX_RIPPLES:
		out.append(Vector4.ZERO)
	return out


func _view_rect() -> Rect2:
	var cam := get_viewport().get_camera_2d()
	var size := get_viewport().get_visible_rect().size
	var centre := Vector2.ZERO
	if cam:
		size /= cam.zoom
		centre = cam.get_screen_center_position()
	elif _player_node():
		centre = _player_node().global_position
	return Rect2(centre - size / 2.0, size).grow(view_margin)


# ---------------------------------------------------------------- reflections

## Props standing just behind a puddle (their base above its middle, within reach): mirrored once.
func _add_static_reflections(entry: Dictionary, i: int) -> void:
	var at: Vector2 = _sites[i]["pos"]
	var size: Vector2i = _shape_of(i)["size"]
	var b := Vector2i((at / BUCKET).floor())
	for y in range(b.y - 1, b.y + 2):
		for x in range(b.x - 1, b.x + 2):
			for item: Variant in _props.get(Vector2i(x, y), []):
				if not is_instance_valid(item) or not (item as Node2D).is_visible_in_tree():
					continue
				var n := item as Node2D
				var p := n.global_position
				if absf(p.x - at.x) < size.x / 2.0 + 40.0 and p.y < at.y + 2.0 and p.y > at.y - size.y / 2.0 - 70.0:
					_mirror(_holder(entry, n), n, false)


## The player and the monsters in view (they move: mirrored again every frame).
func _movers(view: Rect2) -> Array[Node2D]:
	var out: Array[Node2D] = []
	var player := _player_node()
	if player and not (player is Player and (player as Player).is_riding()):
		out.append(player)
	for m: Node in get_tree().get_nodes_in_group(&"monster"):
		if m is Node2D and view.has_point((m as Node2D).global_position):
			out.append(m)
	return out


func _update_reflections(entry: Dictionary, water: Sprite2D, movers: Array[Node2D]) -> void:
	var reflect: Node2D = entry["reflect"]
	var rect := Rect2(water.position - water.texture.get_size() / 2.0, water.texture.get_size())
	var near: Dictionary = {}
	for m in movers:
		var feet := m.global_position
		# its reflection reaches the water: standing above the water's bottom edge, close by
		if feet.x > rect.position.x - 24.0 and feet.x < rect.end.x + 24.0 and feet.y < rect.end.y + 4.0 \
				and feet.y > rect.position.y - 40.0:
			near[m.get_instance_id()] = true
			_mirror(_holder(entry, m), m, true)
	for holder in reflect.get_children():
		if holder.has_meta(&"moves") and not near.has(int(holder.get_meta(&"source"))):
			reflect.remove_child(holder)
			holder.queue_free()


func _holder(entry: Dictionary, source: Node2D) -> Node2D:
	var reflect: Node2D = entry["reflect"]
	var key := "R%d" % source.get_instance_id()
	var holder := reflect.get_node_or_null(key) as Node2D
	if holder == null:
		holder = Node2D.new()
		holder.name = key
		holder.set_meta(&"source", source.get_instance_id())
		reflect.add_child(holder)
	return holder


## Copies every visible sprite of `source` into `holder`, mirrored about the source's feet line.
func _mirror(holder: Node2D, source: Node2D, moves: bool) -> void:
	if moves:
		holder.set_meta(&"moves", true)
	# where it is drawn (the player is drawn between physics steps), mirrored about its feet line
	var shift := Vector2.ZERO
	if source.has_method(&"drawn_ground"):
		shift = (source.call(&"drawn_ground") as Vector2) - source.global_position
	var mirror := Transform2D(0.0, Vector2(1, -1), 0.0, Vector2(0, 2.0 * (source.global_position.y + shift.y))) \
		* Transform2D(0.0, shift)
	var sprites: Array[CanvasItem] = []
	_collect(source, sprites)
	while holder.get_child_count() < sprites.size():
		holder.add_child(Sprite2D.new())
	for k in holder.get_child_count():
		var copy := holder.get_child(k) as Sprite2D
		if k >= sprites.size():
			copy.visible = false
			continue
		copy.visible = true
		var s := sprites[k]
		copy.global_transform = mirror * s.get_global_transform()
		if s is AnimatedSprite2D:
			var a := s as AnimatedSprite2D
			copy.texture = a.sprite_frames.get_frame_texture(a.animation, a.frame) if a.sprite_frames else null
			copy.centered = a.centered
			copy.offset = a.offset
			copy.flip_h = a.flip_h
			copy.flip_v = a.flip_v
			copy.hframes = 1
			copy.vframes = 1
			copy.frame = 0
			copy.region_enabled = false
		else:
			var sp := s as Sprite2D
			copy.texture = sp.texture
			copy.centered = sp.centered
			copy.offset = sp.offset
			copy.flip_h = sp.flip_h
			copy.flip_v = sp.flip_v
			copy.hframes = sp.hframes
			copy.vframes = sp.vframes
			copy.frame = sp.frame
			copy.region_enabled = sp.region_enabled
			copy.region_rect = sp.region_rect
		copy.self_modulate = Color(1, 1, 1, s.self_modulate.a * s.modulate.a)


## The sprites that make up a thing's picture, in drawing order (bars, aim marks, labels and particles
## are not sprites).
func _collect(node: Node, out: Array[CanvasItem]) -> void:
	for c in node.get_children():
		if not c is CanvasItem or not (c as CanvasItem).visible or c is CPUParticles2D:
			continue
		if c is Sprite2D or c is AnimatedSprite2D:
			out.append(c)
		_collect(c, out)


# ---------------------------------------------------------------- effects

func _make_drops() -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.emitting = false
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = 6
	p.lifetime = 0.4
	p.direction = Vector2.UP
	p.spread = 55.0
	p.initial_velocity_min = 22.0
	p.initial_velocity_max = 50.0
	p.gravity = Vector2(0, 280)
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(3, 1)
	var ramp := Gradient.new()
	ramp.set_color(0, Color("b0abb3"))
	ramp.set_color(1, Color(0.4, 0.486, 0.463, 0.0))
	p.color_ramp = ramp
	p.z_index = 1 # thrown up in front of the feet
	p.local_coords = false
	return p


## Clods of mud flung up by the shovel.
func _dig_effects(at: Vector2) -> void:
	var p := CPUParticles2D.new()
	p.position = at + Vector2(0, -2)
	p.z_index = 1
	p.one_shot = true
	p.explosiveness = 0.9
	p.amount = 12
	p.lifetime = 0.6
	p.direction = Vector2.UP
	p.spread = 60.0
	p.initial_velocity_min = 30.0
	p.initial_velocity_max = 70.0
	p.gravity = Vector2(0, 300)
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.0
	var ramp := Gradient.new()
	ramp.set_color(0, Color("614030"))
	ramp.set_color(1, Color(0.17, 0.14, 0.09, 0.0))
	p.color_ramp = ramp
	_entities().add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)
	_play(_dig_sound, at, -6.0)


func _play(stream: AudioStream, at: Vector2, volume_db: float) -> void:
	if stream == null:
		return
	var sound := _sounds[_sound_next]
	_sound_next = (_sound_next + 1) % _sounds.size()
	sound.stream = stream
	sound.global_position = at
	sound.volume_db = volume_db
	sound.pitch_scale = _rng.randf_range(0.9, 1.1)
	sound.play()


# ---------------------------------------------------------------- steps and digging

## Step ripples for the player, and for monsters near the view; the shovel digs mud.
func _check_steps(delta: float) -> void:
	var player := _player_node()
	if player and player.has_signal(&"tool_used") and not player.is_connected(&"tool_used", _on_tool_used):
		player.connect(&"tool_used", _on_tool_used)
	if not _ready_world or wetness <= 0.0:
		_was_inside = false
		return
	if player is Player and not (player as Player).is_flying():
		var feet := player.global_position
		var speed := (player as CharacterBody2D).velocity.length()
		var dashing := player.has_method(&"is_dashing") and bool(player.call(&"is_dashing"))
		var inside := is_puddle(feet)
		if inside and not _was_inside:
			splash(feet, 1.5 if dashing else 1.2, -4.0)
			_step_left = _interval(speed)
		elif inside and speed > 8.0:
			_step_left -= delta
			if _step_left <= 0.0:
				splash(feet, 1.4 if dashing else 1.0)
				_step_left = _interval(speed)
		_was_inside = inside
	var view := _view_rect()
	for m: Node in get_tree().get_nodes_in_group(&"monster"):
		var body := m as CharacterBody2D
		if body == null or not view.has_point(body.global_position) or body.velocity.length() < 8.0:
			continue
		var id := body.get_instance_id()
		var left: float = _monster_steps.get(id, 0.0) - delta
		if left <= 0.0 and splash(body.global_position, 0.8, -12.0):
			left = _interval(body.velocity.length())
		_monster_steps[id] = maxf(left, 0.0)


func _on_tool_used(item: ItemData, at: Vector2) -> void:
	if item and item.tool == &"shovel":
		dig_at(at)


func _interval(speed: float) -> float:
	return clampf(step_interval * 90.0 / maxf(speed, 1.0), 0.14, 0.45)


func _entities() -> Node:
	if _ground:
		var e := _ground.get_parent().get_node_or_null(^"Entities")
		if e:
			return e
	return get_parent()


func _player_node() -> Node2D:
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(&"player") as Node2D
	return _player


func _weather_node() -> Node:
	if _weather == null or not is_instance_valid(_weather):
		_weather = get_tree().get_first_node_in_group(&"weather")
	return _weather


func _rain() -> float:
	var w := _weather_node()
	return float(w.get(&"rain")) if w else 0.0


# ---------------------------------------------------------------- saving (SaveGame)


func save_state() -> Dictionary:
	return {"wetness": wetness, "dampness": dampness}


## The ground is as wet as it was (the puddles themselves are scattered afresh).
func load_state(state: Dictionary) -> void:
	set_wetness(float(state.get("wetness", 0.0)))
	dampness = float(state.get("dampness", wetness))
