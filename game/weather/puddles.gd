class_name Puddles
extends Node2D
## Rain puddles on the forest's bare dirt. Group: puddles.
##
## The ground has a `wetness` (0..1): rain raises it (faster and higher in heavier rain: light rain
## tops out about halfway), and once the rain stops it dries back to 0, quicker in Summer and by day,
## slower in Winter, at night, under cloud or in fog. Puddle sites are picked once, at the start, on
## all-dirt tiles with room round them (away from solid things, ponds and the bonfire), each with a
## depth map (a few shapes made here, mirrored at random) and a threshold: low ones are the hollows
## that fill first and dry last. A puddle's water spreads from its deepest point as wetness rises
## past its threshold and shrinks back unevenly as it dries, with darker damp soil round it that
## lingers a while after the water is gone. Nothing is solid: puddles never block movement, and a
## site under a tilled farm plot stays dry.
##
## Drawing (game/weather/puddle.gdshader): only sites near the camera get a sprite (pooled). Rain
## drops ring the water; when the player (or a monster) walks through, each step sends two ripple
## rings out from the foot, throws up a few drops and plays a splash (puddle_step). Runs on game time
## like Weather (pauses with the game, speeds up with the debug fast-forward key).

const CLOCK := preload("res://game/autoload/game_clock.gd")
const SHADER := preload("res://game/weather/puddle.gdshader")
const STEP_SOUND_PATH := "res://assets/audio/sfx/puddle_step.tres"
## Dirt corners (0..4) of each ground tile, by atlas coords (the build script's WANG table).
const DIRT_CORNERS := {
	Vector2i(0, 0): 1, Vector2i(1, 0): 2, Vector2i(2, 0): 3, Vector2i(3, 0): 2,
	Vector2i(0, 1): 2, Vector2i(1, 1): 3, Vector2i(2, 1): 4, Vector2i(3, 1): 3,
	Vector2i(0, 2): 1, Vector2i(1, 2): 2, Vector2i(2, 2): 3, Vector2i(3, 2): 2,
	Vector2i(0, 3): 0, Vector2i(1, 3): 1, Vector2i(2, 3): 2, Vector2i(3, 3): 1,
}
## Puddle shapes: small, medium, large (px; even, so they sit on the pixel grid), 4 of each.
const SIZES := [Vector2i(28, 14), Vector2i(42, 20), Vector2i(58, 28)]
const SHAPES_PER_SIZE := 4
const TILE := 16.0
const BUCKET := 128.0
const RIPPLE_LIFE := 1.2
const MAX_RIPPLES := 6
## A brim-full puddle covers this much of its depth map; the rest is the muddy rim.
const FULL := 0.88

## Seed for where the puddles are and their shapes.
@export var rng_seed: int = 4242
## Chance that an all-dirt tile gets a puddle site (before spacing).
@export var site_chance: float = 0.2
## No two sites closer than this many tiles.
@export var site_spacing: int = 4
## Highest threshold a site can have (it fills only in heavy rain, and dries first).
@export var max_threshold: float = 0.7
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

## Ground wetness, 0 (dry) .. 1 (soaked: every puddle full).
var wetness: float = 0.0
## Like wetness, but slower to dry: the damp soil round the puddles.
var dampness: float = 0.0

var _clock: Node
var _weather: Node
var _ground: TileMapLayer
var _water: TileMapLayer
var _farm: Node
var _player: Node2D
var _built := false
var _shapes: Array[Dictionary] = [] # {image: Image, texture: ImageTexture, size: Vector2i}
var _sites: Array[Dictionary] = [] # {pos: Vector2, cell: Vector2i, shape: int, flip: bool, threshold: float}
var _buckets: Dictionary = {} # Vector2i -> Array[int]
var _active: Dictionary = {} # site index -> Sprite2D
var _pool: Array[Sprite2D] = []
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
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	add_to_group(&"puddles")
	_clock = get_node_or_null(^"/root/GameClock")
	if ResourceLoader.exists(STEP_SOUND_PATH):
		_step_sound = load(STEP_SOUND_PATH)
	_rng.seed = rng_seed
	_make_shapes()
	for i in 4:
		var drops := _make_drops()
		add_child(drops)
		_drops.append(drops)
		var sound := AudioStreamPlayer2D.new()
		sound.bus = &"SFX"
		sound.stream = _step_sound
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
	if not _built:
		_build_sites()
	_check_steps(delta)


## Moves the ground's wetness on by game seconds (rain soaks it, dry weather dries it).
func advance(seconds: float) -> void:
	var rain := _rain()
	if rain > 0.02:
		var cap := 0.25 + 0.75 * rain
		if wetness < cap:
			wetness = minf(cap, wetness + seconds / maxf(fill_seconds, 0.01) * sqrt(rain))
		else:
			wetness = maxf(cap, wetness - seconds / maxf(dry_seconds, 0.01) * 0.5)
	else:
		wetness = maxf(0.0, wetness - seconds / maxf(dry_seconds, 0.01) * drying_factor())
	dampness = maxf(wetness, dampness - seconds / maxf(dry_seconds, 0.01) * 0.5 * drying_factor())


## Sets the ground's wetness (and dampness) at once: tests and debugging.
func set_wetness(value: float) -> void:
	wetness = clampf(value, 0.0, 1.0)
	dampness = wetness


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


## How full a site's puddle is (0..FULL: even brim-full, its outermost rim stays wet mud).
func site_fill(i: int) -> float:
	var th: float = _sites[i]["threshold"]
	return clampf((wetness - th) / (1.0 - th), 0.0, 1.0) * FULL


func site_damp(i: int) -> float:
	if dampness <= 0.005:
		return 0.0
	var th: float = _sites[i]["threshold"]
	return clampf((dampness * 1.2 - th) / (1.0 - th), 0.0, 1.0)


func site_count() -> int:
	if not _built:
		_build_sites()
	return _sites.size()


## How far inside a puddle's water that point is (0 = dry ground).
func water_depth(at: Vector2) -> float:
	if not _built:
		_build_sites()
	if wetness <= 0.0:
		return 0.0
	var b := Vector2i((at / BUCKET).floor())
	for y in range(b.y - 1, b.y + 2):
		for x in range(b.x - 1, b.x + 2):
			for i: int in _buckets.get(Vector2i(x, y), []):
				var d := _depth_in(i, at)
				if d > 0.0:
					return d
	return 0.0


func is_puddle(at: Vector2) -> bool:
	return water_depth(at) > 0.0


## The centre of the nearest site with water within radius (Vector2.INF if none).
func puddle_near(at: Vector2, radius: float) -> Vector2:
	if not _built:
		_build_sites()
	var best := Vector2.INF
	for i in _sites_in(Rect2(at - Vector2(radius, radius), Vector2(radius, radius) * 2.0)):
		var pos: Vector2 = _sites[i]["pos"]
		if site_fill(i) > 0.0 and is_puddle(pos) and pos.distance_to(at) <= radius \
				and pos.distance_to(at) < best.distance_to(at):
			best = pos
	return best


## A damp spot by a puddle near there (worms come up there), or Vector2.INF.
func damp_spot_near(at: Vector2, radius: float) -> Vector2:
	if not _built:
		_build_sites()
	var found: Array[int] = []
	for i in _sites_in(Rect2(at - Vector2(radius, radius), Vector2(radius, radius) * 2.0)):
		if site_damp(i) > 0.2 and (_sites[i]["pos"] as Vector2).distance_to(at) <= radius and not _under_plot(i):
			found.append(i)
	if found.is_empty():
		return Vector2.INF
	var i: int = found[_rng.randi() % found.size()]
	var size: Vector2i = _shapes[_sites[i]["shape"]]["size"]
	var edge := Vector2.from_angle(_rng.randf() * TAU) * Vector2(size) * Vector2(0.5, 0.45)
	return (_sites[i]["pos"] as Vector2) + edge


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
	if _step_sound:
		var sound := _sounds[_sound_next]
		_sound_next = (_sound_next + 1) % _sounds.size()
		sound.global_position = spot
		sound.volume_db = volume_db + 4.0 * (strength - 1.0)
		sound.pitch_scale = _rng.randf_range(0.9, 1.1)
		sound.play()
	return true


## Ripples still spreading (tests).
func ripple_count() -> int:
	var n := 0
	for r in _ripples:
		if _anim_time - r.z <= RIPPLE_LIFE:
			n += 1
	return n


## How many sites have a sprite now (tests).
func shown_count() -> int:
	return _active.size()


# ---------------------------------------------------------------- sites

func _build_sites() -> void:
	_ground = get_tree().get_first_node_in_group(&"world_ground") as TileMapLayer
	if _ground == null:
		return
	_built = true
	_water = get_tree().get_first_node_in_group(&"world_water") as TileMapLayer
	_farm = get_tree().get_first_node_in_group(&"farm_land")
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed + 1
	var fires: Array[Vector2] = []
	for f: Node in get_tree().get_nodes_in_group(&"rest_point"):
		fires.append((f as Node2D).global_position)
	var props := _prop_positions()
	var taken: Dictionary = {}
	for cell: Vector2i in _ground.get_used_cells():
		if _dirt(cell) < 4 or rng.randf() >= site_chance:
			continue
		if _near_taken(taken, cell) or _near_water(cell):
			continue
		var at := _ground.to_global(_ground.map_to_local(cell)).round()
		if fires.any(func(f: Vector2) -> bool: return f.distance_to(at) < 56.0):
			continue
		# the biggest shape the dirt round it and the free ground allow
		var dirt_round := 0
		for c: Vector2i in [cell + Vector2i.LEFT, cell + Vector2i.RIGHT, cell + Vector2i.UP, cell + Vector2i.DOWN]:
			dirt_round += 1 if _dirt(c) >= 3 else 0
		var size_class := rng.randi_range(0, 2 if dirt_round == 4 else (1 if dirt_round >= 2 else 0))
		while size_class >= 0 and not (_room_for(at, SIZES[size_class]) and _clear_of_props(props, at, SIZES[size_class])):
			size_class -= 1
		if size_class < 0:
			continue
		var site := {
			"pos": at, "cell": cell, "flip": rng.randf() < 0.5,
			"shape": size_class * SHAPES_PER_SIZE + rng.randi_range(0, SHAPES_PER_SIZE - 1),
			# hollows (low thresholds) are commoner than high spots
			"threshold": max_threshold * pow(rng.randf(), 1.4),
		}
		var i := _sites.size()
		_sites.append(site)
		taken[cell] = true
		var b := Vector2i((at / BUCKET).floor())
		if not _buckets.has(b):
			_buckets[b] = []
		(_buckets[b] as Array).append(i)


func _dirt(cell: Vector2i) -> int:
	if _ground.get_cell_source_id(cell) < 0:
		return 0
	return int(DIRT_CORNERS.get(_ground.get_cell_atlas_coords(cell), 0))


func _near_taken(taken: Dictionary, cell: Vector2i) -> bool:
	for y in range(-site_spacing, site_spacing + 1):
		for x in range(-site_spacing, site_spacing + 1):
			if Vector2(x, y).length() < site_spacing and taken.has(cell + Vector2i(x, y)):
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


## Where everything standing is (by 128 px bucket): Entities' children with the prop chunks opened,
## less the ground-cover grass (tufts poking out of a puddle are fine) and the player.
func _prop_positions() -> Dictionary:
	var out: Dictionary = {}
	var entities := _ground.get_parent().get_node_or_null(^"Entities")
	if entities == null:
		return out
	var nodes: Array[Node] = []
	for c in entities.get_children():
		if c.is_in_group(&"map_chunk"):
			nodes.append_array(c.get_children())
		else:
			nodes.append(c)
	for n in nodes:
		if not n is Node2D or n.is_in_group(&"ground_cover") or n.is_in_group(&"player"):
			continue
		var at := (n as Node2D).global_position
		var b := Vector2i((at / BUCKET).floor())
		if not out.has(b):
			out[b] = []
		(out[b] as Array).append(at)
	return out


## True if no prop's picture would cover the puddle: nothing standing just behind it (its base on
## the puddle) or in front of it (its picture rising over the water).
func _clear_of_props(props: Dictionary, at: Vector2, size: Vector2i) -> bool:
	var b := Vector2i((at / BUCKET).floor())
	for y in range(b.y - 1, b.y + 2):
		for x in range(b.x - 1, b.x + 2):
			for p: Vector2 in props.get(Vector2i(x, y), []):
				if absf(p.x - at.x) < size.x / 2.0 + 10.0 and p.y > at.y - size.y / 2.0 - 6.0 and p.y < at.y + 56.0:
					return false
	return true


## True if nothing solid stands where a puddle of that size would lie.
func _room_for(at: Vector2, size: Vector2i) -> bool:
	var space := get_world_2d().direct_space_state
	var half := Vector2(size) / 2.0 - Vector2(2, 1)
	for offset: Vector2 in [Vector2.ZERO, Vector2(-half.x, 0), Vector2(half.x, 0), Vector2(0, -half.y),
			Vector2(0, half.y), Vector2(-half.x, -half.y) * 0.6, Vector2(half.x, half.y) * 0.6,
			Vector2(half.x, -half.y) * 0.6, Vector2(-half.x, half.y) * 0.6]:
		var query := PhysicsPointQueryParameters2D.new()
		query.position = at + offset
		query.collision_mask = 1 # world
		if not space.intersect_point(query, 1).is_empty():
			return false
	return true


func _sites_in(rect: Rect2) -> Array[int]:
	var out: Array[int] = []
	var from := Vector2i((rect.position / BUCKET).floor()) - Vector2i.ONE
	var to := Vector2i((rect.end / BUCKET).floor()) + Vector2i.ONE
	for y in range(from.y, to.y + 1):
		for x in range(from.x, to.x + 1):
			for i: int in _buckets.get(Vector2i(x, y), []):
				out.append(i)
	return out


## How deep inside site i's water that point is (0 = not in it).
func _depth_in(i: int, at: Vector2) -> float:
	var site := _sites[i]
	var shape := _shapes[site["shape"]]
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


# ---------------------------------------------------------------- shapes

## Depth maps: an uneven oval (wobbly rim from noise), sometimes with a second hollow beside it,
## and an uneven bottom, so puddles shrink into one or two lopsided pools as they dry.
func _make_shapes() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed + 7
	for size: Vector2i in SIZES:
		for k in SHAPES_PER_SIZE:
			var noise := FastNoiseLite.new()
			noise.seed = rng.randi()
			noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
			noise.frequency = 0.9
			var centre := Vector2(size) / 2.0 - Vector2(0.5, 0.5)
			var radius := Vector2(size) / 2.0 - Vector2(1.5, 1.5)
			var lobe := rng.randf() < 0.6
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
					d += 0.08 * noise.get_noise_2d(x * 0.4, y * 0.7 + 40.0)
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
			_shapes.append({"image": img, "texture": ImageTexture.create_from_image(img), "size": size})


# ---------------------------------------------------------------- drawing

func _refresh_sprites() -> void:
	if not _built:
		return
	var want: Dictionary = {}
	if wetness > 0.0 or dampness > 0.005:
		for i in _sites_in(_view_rect()):
			if (site_fill(i) > 0.0 or site_damp(i) > 0.0) and not _under_plot(i) \
					and _view_rect().has_point(_sites[i]["pos"]):
				want[i] = true
	for i: int in _active.keys():
		if not want.has(i):
			var s: Sprite2D = _active[i]
			s.visible = false
			_pool.append(s)
			_active.erase(i)
	var rain := _rain()
	for i: int in want:
		var s: Sprite2D = _active.get(i)
		if s == null:
			s = _pool.pop_back() if not _pool.is_empty() else _new_sprite()
			var site := _sites[i]
			s.texture = _shapes[site["shape"]]["texture"]
			s.flip_h = site["flip"]
			s.position = site["pos"]
			s.visible = true
			_active[i] = s
		var mat := s.material as ShaderMaterial
		mat.set_shader_parameter(&"fill", site_fill(i))
		mat.set_shader_parameter(&"damp", site_damp(i))
		mat.set_shader_parameter(&"rain", rain)
		mat.set_shader_parameter(&"now", _anim_time)
		mat.set_shader_parameter(&"ripples", _ripples_for(s))


func _new_sprite() -> Sprite2D:
	var s := Sprite2D.new()
	s.centered = true
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	s.material = mat
	add_child(s)
	move_child(s, 0) # under the splash drops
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


# ---------------------------------------------------------------- steps

## Step ripples for the player, and for monsters near the view.
func _check_steps(delta: float) -> void:
	if not _built or wetness <= 0.0:
		_was_inside = false
		return
	var player := _player_node()
	if player and player is CharacterBody2D:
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


func _interval(speed: float) -> float:
	return clampf(step_interval * 90.0 / maxf(speed, 1.0), 0.14, 0.45)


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
