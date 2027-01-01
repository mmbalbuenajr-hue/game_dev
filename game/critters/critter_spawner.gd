class_name CritterSpawner
extends Node2D
## Keeps the forest alive round the player: a few of each ambient critter (CritterData in
## data/critters/) within reach, in their habitat and their hours. Ground critters appear just
## outside the view; butterflies, fireflies and worms fade or crawl in where they live. Critters
## that left (startled, out of their hours, far away) are replaced after a while.
## Habitats come from the world's props (meta "habitat" on each prop scene: "tree" or "plant"),
## free ground (nothing solid there) and wet soil (watered farm plots, or any ground in the rain).

const CRITTER_SCRIPT := preload("res://game/critters/critter.gd")
const BIRD_SCRIPT := preload("res://game/critters/water_bird.gd")
const BUCKET := 128.0 # px: the habitat index's grid
const RIPPLE := preload("res://assets/art/fx/pond/ripple.png") # 6 frames: a ring spreading on the water
const VIEW_HALF := Vector2(330, 190) # just past half the 640x360 view

@export var species: Array[CritterData] = []
## Seconds between top-ups, and how far from the player critters are kept (pixels).
@export var interval: float = 0.8
@export var reach: float = 420.0
@export var rng_seed: int = 0
## Walking through tall grass scares up something hidden in it every so many pixels (random between).
@export var flush_every: Vector2 = Vector2(200.0, 480.0)
## Chance (each top-up) that a crow comes down to a worm, or to mud with worms in it, near him.
@export var crow_visit_chance: float = 0.09

var _entities: Node2D
var _night_layer: Node
var _ground: TileMapLayer
var _water: TileMapLayer
var _pond_life: Node # fish and ripples: over the water, under the lily pads
var _player: Node2D
var _index := {} # habitat -> {Vector2i bucket: Array[Node2D]}
var _wait: float = 0.0
var _flush_left: float = 260.0
var _last_at := Vector2.INF
var _grass: TallGrass
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	add_to_group(&"critter_spawner")
	if rng_seed != 0:
		_rng.seed = rng_seed
	else:
		_rng.randomize()
	_setup.call_deferred()


func _setup() -> void:
	await get_tree().physics_frame # world bodies are in the physics space from now on
	_entities = get_parent().get_node_or_null(^"Entities") as Node2D
	_night_layer = get_parent().get_node_or_null(^"NightFX")
	_ground = get_tree().get_first_node_in_group(&"world_ground") as TileMapLayer
	_water = get_tree().get_first_node_in_group(&"world_water") as TileMapLayer
	_pond_life = get_tree().get_first_node_in_group(&"pond_life")
	_player = get_tree().get_first_node_in_group(&"player") as Node2D
	if _entities:
		_index_props(_entities)
	var wilds := Wilds.of(get_tree())
	if wilds:
		wilds.chunk_loaded.connect(func(_key: Vector2i, chunk: Node2D) -> void: _index_props(chunk))
		wilds.chunk_unloaded.connect(_forget)


## A piece of the wilds goes: so do its places to live.
func _forget(key: Vector2i) -> void:
	var r := Wilds.chunk_rect(key)
	for habitat: StringName in _index:
		var buckets: Dictionary = _index[habitat]
		for by in range(floori(r.position.y / BUCKET), floori(r.end.y / BUCKET)):
			for bx in range(floori(r.position.x / BUCKET), floori(r.end.x / BUCKET)):
				if buckets.has(Vector2i(bx, by)):
					buckets[Vector2i(bx, by)] = (buckets[Vector2i(bx, by)] as Array).filter(func(n: Variant) -> bool:
						return is_instance_valid(n) and not Wilds.is_wild((n as Node2D).global_position))


func _index_props(node: Node) -> void:
	for child in node.get_children():
		if child.has_meta(&"habitat"):
			var n := child as Node2D
			var habitat := StringName(child.get_meta(&"habitat"))
			var cell := Vector2i((n.global_position / BUCKET).floor())
			var buckets: Dictionary = _index.get_or_add(habitat, {})
			(buckets.get_or_add(cell, []) as Array).append(n)
		elif child.is_in_group(&"map_chunk"):
			_index_props(child)


func _process(delta: float) -> void:
	_wade()
	if not _to_fill.is_empty() and is_instance_valid(_player): # one kind a frame
		_fill(_to_fill.pop_back(), _counts)
		return
	_wait -= delta
	if _wait > 0.0 or _player == null or _entities == null:
		return
	_wait = interval
	if _player is Player and (_player as Player).is_flying():
		return
	_crow_visit()
	_counts = _count()
	_to_fill = species.duplicate()


var _to_fill: Array = []
var _counts: Dictionary = {}


## A world object put there later (a regrown tree): critters live by it too.
func add_prop(node: Node2D) -> void:
	if node.has_meta(&"habitat"):
		var buckets: Dictionary = _index.get_or_add(StringName(node.get_meta(&"habitat")), {})
		(buckets.get_or_add(Vector2i((node.global_position / BUCKET).floor()), []) as Array).append(node)


## How far he has waded through tall grass; now and then something bolts out of it.
func _wade() -> void:
	if _player == null or not is_instance_valid(_player):
		return
	var at := _player.global_position
	if _last_at.distance_to(at) < 40.0:
		if _grass == null or not is_instance_valid(_grass):
			_grass = get_tree().get_first_node_in_group(&"tall_grass") as TallGrass
		if _grass and _grass.is_grass(at):
			_flush_left -= _last_at.distance_to(at)
			_grasshopper(at, _last_at.distance_to(at))
			if _flush_left <= 0.0:
				_flush_left = _rng.randf_range(flush_every.x, flush_every.y)
				flush(at, (at - _last_at).normalized())
	_last_at = at


## Now and then one springs up before his feet.
func _grasshopper(at: Vector2, stepped: float) -> void:
	var now := Seasons.now(get_tree())
	if stepped < 0.2 or _rng.randf() > stepped * 0.007 or Critter.phase_now(self) == &"night" or (now and now.id in [&"winter", &"long_dusk"]):
		return
	var g := FarmCritter.new()
	g.data = load("res://data/critters/grasshopper.tres") as CritterData
	g.position = at + (at - _last_at).normalized() * 11.0 + Vector2(_rng.randf_range(-8, 8), 0)
	g.height = 3.0
	_entities.add_child(g, true)
	g.spring(at)


## Small animals burst out of the grass just ahead of him and scatter: rabbits, a crow, a squirrel, a frog
## near water, or a cloud of butterflies by day. Returns how many.
func flush(at: Vector2, ahead: Vector2) -> int:
	var night := Critter.phase_now(self) == &"night"
	var pool := {&"rabbit": 5.0, &"squirrel": 2.0} if night else {&"rabbit": 5.0, &"crow": 2.0, &"squirrel": 1.5, &"butterfly": 2.0}
	if refuge(&"water", at, 160.0, at) != Vector2.INF:
		pool[&"frog"] = 3.0
	var kind: StringName = pool.keys()[_rng.rand_weighted(PackedFloat32Array(pool.values()))]
	var data: CritterData = null
	for s in species:
		if s and s.kind == kind:
			data = s
			break
	var now := Seasons.now(get_tree())
	if data == null or (now and now.critter_share(kind) <= 0.0):
		return 0
	var n := _rng.randi_range(3, 5) if kind == &"butterfly" else (1 if _rng.randf() < 0.7 else 2)
	for i in n:
		var from := at + ahead.rotated(_rng.randf_range(-0.9, 0.9)) * _rng.randf_range(16.0, 28.0)
		var c := spawn(data, from)
		c.burst_out(at)
	return n


## A crow flies in to a worm (or to mud with worms to dig for) near him: watch where they land.
func _crow_visit() -> void:
	var crow: CritterData = null
	for s in species:
		if s and s.kind == &"crow":
			crow = s
	var now := Seasons.now(get_tree())
	if now and now.critter_share(&"worm") <= 0.0:
		return
	if crow == null or not is_out(crow) or _rng.randf() > crow_visit_chance:
		return
	var spot := Vector2.INF
	for node in get_tree().get_nodes_in_group(&"critter"):
		var c := node as Critter
		if c.data.kind == &"worm" and c.state != Critter.State.LEAVE \
				and c.global_position.distance_to(_player.global_position) > crow.flee_radius + 15.0:
			spot = c.global_position
	var puddles := get_tree().get_first_node_in_group(&"puddles")
	if spot == Vector2.INF and puddles:
		var mud: Vector2 = puddles.call(&"mud_near", _player.global_position + Vector2.RIGHT.rotated(_rng.randf() * TAU) * 130.0, 110.0)
		if mud != Vector2.INF and mud.distance_to(_player.global_position) > crow.flee_radius + 15.0:
			spot = mud
	if spot == Vector2.INF or Home.scared(get_tree(), spot):
		return
	for node in get_tree().get_nodes_in_group(&"critter"):
		if (node as Critter).data == crow and (node as Critter).global_position.distance_to(spot) < 40.0:
			return
	spawn(crow, spot).fly_in(spot)


## Brings every species back up to its number round the player (if it is out now).
func top_up() -> void:
	if _player is Player and (_player as Player).is_flying():
		return
	_crow_visit()
	var counts := _count()
	for data in species:
		_fill(data, counts)


## How many of each there are.
func _count() -> Dictionary:
	var counts := {}
	for node: Node in get_tree().get_nodes_in_group(&"critter"):
		var c := node as Critter
		if c and c.state != Critter.State.LEAVE:
			counts[c.data] = int(counts.get(c.data, 0)) + 1
	return counts


## One kind up to its number.
func _fill(data: CritterData, counts: Dictionary) -> void:
	if data == null or not is_out(data):
		return
	var now := Seasons.now(get_tree())
	var most := roundi(data.max_near * (now.critter_share(data.kind) if now else 1.0))
	most = ceili(most * _at_home(data.kind) * Graphics.share(&"life"))
	var missing := most - int(counts.get(data, 0))
	if missing <= 0 or _rng.randf() > data.chance:
		return
	if data.kind in [&"duck", &"heron", &"kingfisher"]:
		_bird(data)
		return
	var at := find_home(data)
	if at == Vector2.INF or (data.kind == &"crow" and Home.scared(get_tree(), at)):
		return
	for k in mini(data.group_size, missing):
		var spot := at if k == 0 else at + Vector2(_rng.randf_range(-14, 14), _rng.randf_range(-10, 10))
		spawn(data, spot)


## The deeper in the old forest or in a giant's land, the fewer of the gentle ones are left; the crows like it there.
func _at_home(kind: StringName) -> float:
	var tile := _player.global_position / 16.0
	var wild := maxf(Lairland.wild(tile) * 0.85, Lairland.strength(tile))
	match kind:
		&"butterfly", &"rabbit", &"squirrel":
			return 1.0 - wild * 0.95
		&"crow":
			return 1.0 + wild * 0.8
	return 1.0


## Ducks with their family, a heron, a kingfisher: from outside the view.
func _bird(data: CritterData) -> WaterBird:
	var rivers := Rivers.of(get_tree())
	var centre := _player.global_position
	var view := Rect2(_view_centre() - VIEW_HALF * CameraZoom.wide(), VIEW_HALF * 2.0 * CameraZoom.wide())
	var far := reach * CameraZoom.wide()
	if data.kind == &"duck":
		for i in 10:
			var at := _over_water(centre)
			var seasons := Seasons.of(get_tree())
			if at == Vector2.INF or view.has_point(at) or (seasons and seasons.ice > 0.4 and seasons.frozen_at(at)) or (rivers and rivers.things.blocked(at, 12.0)):
				continue
			return family(data, at)
	elif rivers and data.kind == &"heron":
		for i in 24:
			var at := centre + Vector2.RIGHT.rotated(_rng.randf() * TAU) * _rng.randf_range(data.flee_radius + 25.0, far * 0.75)
			if WaterBird.stands(rivers, at):
				var bird := spawn(data, at) as WaterBird
				bird.fly_in(at)
				return bird
	elif rivers:
		for i in 6:
			var seat := rivers.things.perch(centre, far * 0.7, _rng)
			if not seat.is_empty() and (seat["at"] as Vector2).distance_to(centre) > data.flee_radius + 20.0:
				var bird := spawn(data, seat["at"]) as WaterBird
				bird.sit_on(seat)
				return bird
	return null


## A drake, his duck, and in spring and summer often a row of ducklings.
func family(data: CritterData, at: Vector2) -> WaterBird:
	var first := spawn(data, at) as WaterBird
	var now := Seasons.now(get_tree())
	var young := _rng.randi_range(3, 5) if (now == null or now.id in [&"spring", &"summer"]) and _rng.randf() < 0.55 else 0
	var kinds: Array[String] = ["duck_hen"]
	for i in young:
		kinds.append("duckling")
	if young == 0 and _rng.randf() < 0.4:
		kinds.append("duck")
	for i in kinds.size():
		var next := spawn(load("res://data/critters/%s.tres" % kinds[i]) as CritterData, at + Vector2(-6.0 * (i + 1), 2.0)) as WaterBird
		next.leader = first
		next.place = 5 + i * (2 if young > 0 else 4)
	return first


## Out in this part of the day; worms only while there is wet soil near.
func is_out(data: CritterData) -> bool:
	if data.kind == &"butterfly":
		var weather := get_tree().get_first_node_in_group(&"weather")
		if weather and float(weather.get(&"rain")) > 0.3:
			return false
	return Critter.phase_now(self) in data.active


## A place for a new one: its habitat, within reach of the player; ground critters just outside the
## view so they don't pop up in front of him. INF if there is none now.
func find_home(data: CritterData) -> Vector2:
	var centre := _player.global_position
	var view := Rect2(_view_centre() - VIEW_HALF * CameraZoom.wide(), VIEW_HALF * 2.0 * CameraZoom.wide())
	var reach_now := reach * CameraZoom.wide()
	var outside := data.kind in [&"squirrel", &"crow", &"rabbit"]
	for attempt in 24:
		var at := Vector2.INF
		match data.habitat:
			&"tree", &"plant":
				var prop := _random_prop(data.habitat, centre, reach_now)
				if prop:
					var side := -1.0 if _rng.randf() < 0.5 else 1.0
					at = prop.global_position + (Vector2(side * 12.0, 6.0) if data.habitat == &"tree" \
						else Vector2(_rng.randf_range(-8, 8), _rng.randf_range(-4, 6)))
			&"wet":
				at = _wet_spot(centre)
			&"water":
				at = _over_water(centre)
			&"pond":
				var rivers := Rivers.of(get_tree())
				if rivers and _rng.randf() < 0.45: # on a stone in the river
					var seat := rivers.things.perch(centre, reach_now * 0.8, _rng, Vector2.INF, true)
					if not seat.is_empty() and not view.grow(-60.0).has_point(seat["at"]):
						return seat["at"]
				var reed := _random_prop(&"pond", centre, reach_now)
				if reed:
					at = reed.global_position + Vector2(_rng.randf_range(-6, 6), _rng.randf_range(2, 6))
			_:
				at = centre + Vector2.RIGHT.rotated(_rng.randf() * TAU) * _rng.randf_range(160.0, reach_now)
		if at == Vector2.INF:
			continue
		if outside and view.has_point(at):
			continue
		var seasons := Seasons.of(get_tree())
		if data.habitat in [&"water", &"pond"] and seasons and seasons.ice > 0.4 and (seasons.frozen_at(at) or data.habitat == &"pond"):
			continue # under the ice
		if data.kind == &"fish" and not (is_water(at) and is_water(at + Vector2(6, 0)) and is_water(at - Vector2(6, 0))):
			continue
		if data.habitat in [&"plant", &"open", &"wet"] and data.kind != &"firefly" and data.kind != &"butterfly" and not is_free(at):
			continue
		return at
	return Vector2.INF


func spawn(data: CritterData, at: Vector2) -> Critter:
	var c := Node2D.new()
	c.set_script(BIRD_SCRIPT if data.kind in [&"duck", &"heron", &"kingfisher"] else CRITTER_SCRIPT)
	c.name = String(data.id).capitalize().replace(" ", "")
	c.set(&"data", data)
	c.position = at
	var seasons := Seasons.of(get_tree())
	if seasons and data.kind == &"rabbit" and seasons.season == &"winter":
		c.set(&"coat", Color(1.75, 1.85, 2.05)) # its white winter coat
	# fireflies glow on the unshaded night layer so the night tint doesn't dim them
	var parent: Node = _night_layer if data.glow and _night_layer else _entities
	if data.kind == &"fish" and _pond_life:
		parent = _pond_life # under the surface: below the lily pads
	parent.add_child(c, true)
	return c as Critter


## Somewhere to run to: the nearest prop of `habitat` within `radius` of `from_pos`, preferring
## ones away from `threat` (&"water": the middle of the nearest pond). INF if none.
func refuge(habitat: StringName, from_pos: Vector2, radius: float, threat: Vector2) -> Vector2:
	if habitat == &"water":
		var nearest := Vector2.INF
		for pond: Node in get_tree().get_nodes_in_group(&"pond"):
			var c := (pond as Node2D).global_position
			if c.distance_to(from_pos) < nearest.distance_to(from_pos):
				nearest = c
		var rivers := Rivers.of(get_tree())
		var by := rivers.nearest(from_pos, minf(radius, 90.0)) if rivers else Vector2.INF
		if by != Vector2.INF and by.distance_to(from_pos) < nearest.distance_to(from_pos) - 60.0:
			return by + (by - from_pos).limit_length(8.0)
		return nearest if nearest.distance_to(from_pos) <= radius + 120.0 else Vector2.INF
	var best := Vector2.INF
	var best_score := INF
	var away := (from_pos - threat).normalized()
	for prop in _props_near(habitat, from_pos, radius):
		var to := prop.global_position - from_pos
		var score := to.length() - to.normalized().dot(away) * 60.0
		if to.length() <= radius and score < best_score:
			best_score = score
			best = prop.global_position + Vector2(0, 2)
	return best


## A ring spreading on the water at `at` (a fish rising, a frog leaping in).
func ripple(at: Vector2) -> void:
	if _pond_life == null or not is_water(at):
		return
	var ring := Sprite2D.new()
	ring.texture = RIPPLE
	ring.hframes = 6
	ring.position = at.round()
	_pond_life.add_child(ring)
	var t := ring.create_tween()
	t.tween_property(ring, ^"frame", 5, 0.9).from(0)
	t.tween_callback(ring.queue_free)


## True if that spot is pond water (the Water layer's tile there is mostly water).
func is_water(at: Vector2) -> bool:
	if _water == null:
		return false
	var data := _water.get_cell_tile_data(_water.local_to_map(_water.to_local(at)))
	return data != null and float(data.get_custom_data("water")) >= 0.75


## A point over a pond near the player (dragonflies), INF if no pond is near.
func _over_water(centre: Vector2) -> Vector2:
	var ponds: Array[Node2D] = []
	for pond: Node in get_tree().get_nodes_in_group(&"pond"):
		if (pond as Node2D).global_position.distance_to(centre) <= reach * CameraZoom.wide():
			ponds.append(pond as Node2D)
	var rivers := Rivers.of(get_tree())
	if rivers and (ponds.is_empty() or _rng.randf() < 0.5):
		for n in 12:
			var at := centre + Vector2.RIGHT.rotated(_rng.randf() * TAU) * _rng.randf_range(20.0, reach * 0.8)
			if rivers.is_river(at) and is_water(at):
				return at
	if ponds.is_empty():
		return Vector2.INF
	var p := ponds[_rng.randi() % ponds.size()]
	var r := Vector2(float(p.get_meta(&"rx", 48.0)), float(p.get_meta(&"ry", 32.0))) * 0.6
	return p.global_position + Vector2.RIGHT.rotated(_rng.randf() * TAU) * r * sqrt(_rng.randf())


## True if nothing solid (trees, rocks, the camp) is on that spot.
func is_free(at: Vector2) -> bool:
	var home := get_tree().get_first_node_in_group(&"home") as Home
	if home and home.is_taken(Home.tile_at(at)):
		return false
	var query := PhysicsPointQueryParameters2D.new()
	query.position = at
	query.collision_mask = WaterRules.SOLID
	query.collide_with_areas = false
	return get_world_2d().direct_space_state.intersect_point(query, 1).is_empty()


func _view_centre() -> Vector2:
	var cam := get_viewport().get_camera_2d()
	return cam.get_screen_center_position() if cam else _player.global_position


func _props_near(habitat: StringName, at: Vector2, radius: float) -> Array[Node2D]:
	var out: Array[Node2D] = []
	var buckets: Dictionary = _index.get(habitat, {})
	var lo := Vector2i(((at - Vector2(radius, radius)) / BUCKET).floor())
	var hi := Vector2i(((at + Vector2(radius, radius)) / BUCKET).floor())
	for by in range(lo.y, hi.y + 1):
		for bx in range(lo.x, hi.x + 1):
			var bucket: Array = buckets.get(Vector2i(bx, by), [])
			for i in range(bucket.size() - 1, -1, -1):
				var n: Variant = bucket[i]
				if not is_instance_valid(n):
					bucket.remove_at(i) # cut down / broken since
					continue
				var prop := n as Node2D
				if prop.is_inside_tree() and not prop.is_queued_for_deletion():
					out.append(prop)
	return out


func _random_prop(habitat: StringName, at: Vector2, radius: float) -> Node2D:
	var props := _props_near(habitat, at, radius)
	props.shuffle()
	for p in props:
		if p.global_position.distance_to(at) <= radius:
			return p
	return null


## Wet soil near the player: a watered farm plot, damp ground by a rain puddle, or (in the rain)
## any free ground.
func _wet_spot(centre: Vector2) -> Vector2:
	var weather := get_tree().get_first_node_in_group(&"weather")
	var raining := weather != null and weather.has_method(&"is_raining") and bool(weather.call(&"is_raining"))
	var farm := get_tree().get_first_node_in_group(&"farm_land")
	if farm and _ground:
		var wet: Array[Vector2i] = []
		var plots: Dictionary = farm.get(&"plots")
		for cell: Vector2i in plots:
			if raining or plots[cell]["watered"]:
				wet.append(cell)
		if not wet.is_empty():
			var at := _ground.map_to_local(wet[_rng.randi() % wet.size()]) + Vector2(_rng.randf_range(-4, 4), _rng.randf_range(-3, 3))
			if at.distance_to(centre) <= reach * CameraZoom.wide():
				return at
	# damp soil round the rain puddles (it stays a while after the rain)
	var puddles := get_tree().get_first_node_in_group(&"puddles")
	if puddles and (not raining or _rng.randf() < 0.5):
		var damp: Vector2 = puddles.call(&"damp_spot_near", centre, reach * CameraZoom.wide())
		if damp != Vector2.INF:
			return damp
	if raining:
		return centre + Vector2.RIGHT.rotated(_rng.randf() * TAU) * _rng.randf_range(40.0, 260.0)
	return Vector2.INF
