class_name FarmLife
extends Node
## Brings the farm its small life (docs/critters.md): sparrows on the fences, bees from the hives, mice between grain and hay, the owl on the barn,
## ladybirds, snails and worms after rain, grasshoppers before his feet, crickets at night. Knows the places they ask for. Each player sees his own; nothing is
## sent. Child of TownField, busy only while he is near the fields.

const STEP := 1.1 ## s between looks
const SEASON := { ## how many of each at most, by season
	&"sparrow": {&"spring": 7, &"summer": 8, &"autumn": 11, &"winter": 6}, &"bee": {&"spring": 6, &"summer": 8, &"autumn": 2},
	&"field_mouse": {&"spring": 1, &"summer": 2, &"autumn": 2, &"winter": 1}, &"barn_owl": {&"spring": 1, &"summer": 1, &"autumn": 1, &"winter": 1, &"long_dusk": 1},
	&"ladybird": {&"spring": 3, &"summer": 5, &"autumn": 1}, &"snail": {&"spring": 4, &"summer": 3, &"autumn": 4}, &"worm": {&"spring": 4, &"summer": 2, &"autumn": 3}}
const LEAFY: Array[String] = ["cabbage", "carrot", "pea", "bean", "kale", "pumpkin", "turnip", "leek"]
const HAY: Array[StringName] = [&"hayrick", &"field_barn", &"farm_cart_full", &"stook"]
const SEATS := {&"fence": 17.0, &"field_wall": 13.0, &"wattle": 13.0} ## what sparrows and crows sit on, and how high

var field: TownField
var _wait: float = 0.6
var _chirp: float = 3.0
var _steps: float = 0.0
var _last := Vector2.INF
var _seats: Array[Dictionary] = []
var _hay: Array[Vector2] = []
var _hives: Array[Vector2] = []
var _spills: Array[Vector2] = [] ## where grain lies about
var _roofs: Array[Dictionary] = []
var _stale: bool = true
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	field = get_parent() as TownField
	_rng.randomize()
	var home := get_tree().get_first_node_in_group(&"home")
	if home:
		home.connect(&"changed", func() -> void: _stale = true)
	var player := get_tree().get_first_node_in_group(&"player") as Player
	player.swept.connect(func(_item: Variant, origin: Vector2, aim: Vector2, reach: float, _arc: float, _kind: Variant) -> void:
		_scare_up(origin + aim.normalized() * reach * 0.7, origin, 0.7))


func _player() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


# ---------------------------------------------------------------- the places

func _look_round() -> void:
	_stale = false
	for list: Array in [_seats, _hay, _hives, _spills, _roofs]:
		list.clear()
	var home := get_tree().get_first_node_in_group(&"home") as Home
	var yard: Rect2i = TownPlan.YARDS[&"fields"]
	for key: Vector3i in home.pieces:
		if key.z != Furnishing.Layer.THING or not yard.grow(4).has_point(Vector2i(key.x, key.y)):
			continue
		var id: StringName = home.pieces[key]["id"]
		var data: Furnishing = home.pieces[key]["data"]
		var foot := Vector2((key.x + data.size.x / 2.0) * 16.0, (key.y + data.size.y) * 16.0 - 1.0)
		if SEATS.has(id):
			_seats.append({"at": foot, "high": SEATS[id], "tile": Vector2i(key.x, key.y), "id": id})
		if id in HAY:
			_hay.append(foot + Vector2(data.size.x * 5.0, 1.0))
		match id:
			&"beehives":
				_hives.append(foot)
			&"field_barn":
				_roofs.append({"at": foot, "high": 49.0})
				_spills.append(foot + Vector2(-14, 9))
			&"farm_cart_full":
				_spills.append(foot + Vector2(6, 8))
			&"hayrick":
				_spills.append(foot + Vector2(-8, 9))
	var granary := Vector2((TownPlan.BUILDINGS[&"granary"]["rect"] as Rect2i).position + (TownPlan.BUILDINGS[&"granary"]["doors"][0] as Vector2i)) * 16.0
	_spills.append(granary + Vector2(22, 30))
	field.spill(_spills)


func _free_seat(s: Dictionary, me: Node) -> bool:
	return not get_tree().get_nodes_in_group(&"farm_critter").any(func(n: Node) -> bool:
		return n != me and (n as FarmCritter).seat.get("tile", Vector2i.MAX) == s["tile"] and absf((n as FarmCritter).seat["at"].x - s["at"].x) < 4.0)


func perch_near(at: Vector2, reach: float, from: Vector2, me: Node) -> Dictionary:
	var open := _seats.filter(func(s: Dictionary) -> bool: return (s["at"] as Vector2).distance_to(at) < reach and (s["at"] as Vector2).distance_to(from) > 60.0 and _free_seat(s, me))
	if open.is_empty():
		return {}
	var s: Dictionary = (open[_rng.randi() % open.size()] as Dictionary).duplicate()
	s["at"] += Vector2(roundf(_rng.randf_range(-6, 6)), 0)
	return s


func perch_beside(seat: Dictionary, me: Node) -> Dictionary:
	var near := _seats.filter(func(s: Dictionary) -> bool: return s["at"].distance_to(seat["at"]) < 24.0 and s["at"].distance_to(seat["at"]) > 5.0 and _free_seat(s, me))
	if near.is_empty():
		return {}
	var s: Dictionary = (near[_rng.randi() % near.size()] as Dictionary).duplicate()
	s["at"] += Vector2(roundf(_rng.randf_range(-5, 5)), 0)
	return s


## A stretch of stone wall no scarecrow looks at, for a crow ({}: none).
func wall_for_crow(from: Vector2) -> Dictionary:
	var open := _seats.filter(func(s: Dictionary) -> bool: return s["id"] == &"field_wall" and s["at"].distance_to(from) > 90.0 and s["at"].distance_to(from) < 330.0 and not Home.scared(get_tree(), s["at"]))
	return open[_rng.randi() % open.size()] if not open.is_empty() else {}


## Spilled grain: by the barn, the cart, the granary, and on the stubble.
func grain_near(at: Vector2, reach: float) -> Vector2:
	var open := _spills.filter(func(s: Vector2) -> bool: return s.distance_to(at) < reach and s.distance_to(_player().global_position) > 60.0)
	var stubble := field.stubble_near(at, reach)
	if stubble != Vector2.INF and stubble.distance_to(_player().global_position) > 60.0:
		open.append(stubble)
	return open[_rng.randi() % open.size()] if not open.is_empty() else Vector2.INF


func hive() -> Dictionary:
	return {"at": _hives[0], "high": 9.0} if not _hives.is_empty() else {}


## Something in flower near: {at, high} ({}: none).
func blossom(near: Vector2, reach: float) -> Dictionary:
	return field.blossom_near(near, reach, _rng)


func leaf(near: Vector2, reach: float) -> Vector2:
	return field.plant_near(near, reach, LEAFY, _rng)


## Where a mouse is safe: the hay, or standing grain.
func mouse_hole(from: Vector2, reach: float, other: bool) -> Vector2:
	var holes: Array[Vector2] = []
	holes.assign(_hay.filter(func(h: Vector2) -> bool: return h.distance_to(from) < reach and (not other or h.distance_to(from) > 30.0)))
	for i in 3:
		var grain := field.plant_near(from, reach, TownField.GRAIN, _rng)
		if grain != Vector2.INF and (not other or grain.distance_to(from) > 30.0):
			holes.append(grain)
	return holes[_rng.randi() % holes.size()] if not holes.is_empty() else from + Vector2(_rng.randf_range(-60, 60), _rng.randf_range(-40, 40))


func hides(at: Vector2) -> bool:
	return field.crop_at(at) in TownField.GRAIN or _hay.any(func(h: Vector2) -> bool: return h.distance_to(at) < 6.0)


## A mouse in the open an owl can see.
func mouse_for(from: Vector2) -> FarmCritter:
	for n in get_tree().get_nodes_in_group(&"farm_critter"):
		var m := n as FarmCritter
		if m.data.kind == &"field_mouse" and m.state != Critter.State.LEAVE and m.global_position.distance_to(from) < 320.0 and field.crop_at(m.global_position) == "":
			return m
	return null


func over_fields() -> Vector2:
	var bed: Dictionary = field.beds[_rng.randi() % field.beds.size()]
	return (bed["ground"] as Rect2).get_center()


# ---------------------------------------------------------------- the sky

func _weather() -> Weather:
	return get_tree().get_first_node_in_group(&"weather") as Weather


func raining() -> bool:
	var w := _weather()
	return w != null and w.rain > 0.15


func stormy() -> bool:
	var w := _weather()
	return w != null and w.rain > 0.6


func dry() -> bool:
	var p := get_tree().get_first_node_in_group(&"puddles")
	return p == null or float(p.get(&"dampness")) < 0.18 and not raining()


# ---------------------------------------------------------------- who comes

func bring(id: String, at: Vector2) -> FarmCritter:
	var data := load("res://data/critters/%s.tres" % id) as CritterData
	var c := FarmCritter.new()
	c.name = id.to_pascal_case()
	c.data = data
	c.life = self
	c.position = at
	c.add_to_group(&"farm_critter")
	field._entities.add_child(c, true)
	return c


func _process(delta: float) -> void:
	var player := _player()
	if player == null or field._distance(player.global_position) > TownField.NEAR * CameraZoom.wide() or player.is_flying():
		_last = Vector2.INF
		return
	_wade(player)
	_crickets(delta, player)
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = STEP
	if _stale:
		_look_round()
	top_up(player)


func top_up(player: Player) -> void:
	var there := {}
	for n in get_tree().get_nodes_in_group(&"farm_critter"):
		var kind: StringName = (n as FarmCritter).data.kind
		there[kind] = int(there.get(kind, 0)) + 1
	var season: StringName = field._season
	var phase := Critter.phase_now(self)
	var missing := func(kind: StringName) -> int: return int((SEASON[kind] as Dictionary).get(season, 0)) - int(there.get(kind, 0))
	var at := player.global_position
	if phase == &"day" and not stormy() and missing.call(&"sparrow") > 0 and _rng.randf() < 0.3: # they come as a flock
		var first := perch_near(at, 330.0, at, null)
		if not first.is_empty() and (first["at"] as Vector2).distance_to(at) > 100.0:
			for i in mini(_rng.randi_range(2, 5), missing.call(&"sparrow")):
				var s := first if i == 0 else perch_near(first["at"], 46.0, at, null)
				if s.is_empty():
					continue
				var bird := bring("sparrow", s["at"] + Vector2(_rng.randf_range(-190, -130) if _rng.randf() < 0.5 else _rng.randf_range(130, 190), -10))
				bird.height = 70.0
				bird.seat = s
				bird.fly_to(s["at"], s["high"], 95.0, 0.0, &"flee", bird._settle)
	var bees: int = missing.call(&"bee")
	if phase == &"day" and bees > (3 if raining() else 0) and not stormy() and not _hives.is_empty() and _rng.randf() < (0.15 if raining() else 0.6): # few fly in the rain
		var b := bring("bee", _hives[0] + Vector2(_rng.randf_range(-9, 9), 0))
		b.height = 9.0
		b.state = Critter.State.IDLE
		b._next = 0.0
	if missing.call(&"field_mouse") > 0 and _rng.randf() < (0.03 if phase == &"day" else 0.13) and not _hay.is_empty():
		var hay := _hay[_rng.randi() % _hay.size()]
		var grain := field.plant_near(hay, 260.0, TownField.GRAIN, _rng)
		var out := hay if grain == Vector2.INF or _rng.randf() < 0.35 else grain
		if out.distance_to(at) > 80.0:
			bring("field_mouse", out).scurry(hay if out == grain else mouse_hole(out, 200.0, true))
	if missing.call(&"barn_owl") > 0 and not _roofs.is_empty() and not raining():
		var r: Dictionary = _roofs[0]
		var owl := bring("barn_owl", r["at"] + Vector2(26, 0.6))
		owl.height = r["high"]
	if phase == &"day" and missing.call(&"ladybird") > 0 and not raining() and _rng.randf() < 0.4:
		var spot := leaf(at, 260.0)
		if spot != Vector2.INF and spot.distance_to(at) > 30.0:
			bring("ladybird", spot + Vector2(0, 0.6)).height = _rng.randf_range(3.0, 7.0)
	if not dry() and missing.call(&"snail") > 0 and _rng.randf() < 0.4:
		var spot := leaf(at, 260.0)
		if spot != Vector2.INF and spot.distance_to(at) > 36.0:
			bring("snail", spot + Vector2(_rng.randf_range(-6, 6), 3.0))
	if not dry() and _rng.randf() < 0.3: # worms come up out of the dug earth
		var worms := get_tree().get_nodes_in_group(&"critter").filter(func(n: Node) -> bool: return (n as Critter).data.kind == &"worm" and field._distance((n as Critter).global_position) < 1.0).size()
		var spot := field.soil_near(at, 240.0, _rng)
		var spawner := get_tree().get_first_node_in_group(&"critter_spawner") as CritterSpawner
		if spawner and spot != Vector2.INF and worms < int((SEASON[&"worm"] as Dictionary).get(season, 0)) and spot.distance_to(at) > 30.0:
			spawner.spawn(load("res://data/critters/earthworm.tres") as CritterData, spot)


# ---------------------------------------------------------------- before his feet, and at night

func _wade(player: Player) -> void:
	var at := player.global_position
	if _last.distance_to(at) < 40.0 and field.crop_at(at) != "":
		_steps += _last.distance_to(at)
		if _steps > 26.0:
			_steps = 0.0
			_scare_up(at + (at - _last).normalized() * 12.0, at, 0.42)
	_last = at


## Grasshoppers, where there is something green to sit in: `chance` that one was there.
func _scare_up(where: Vector2, from: Vector2, chance: float) -> void:
	var there := field != null and field.crop_at(where) != ""
	if not there or field._season in [&"winter", &"long_dusk"] or raining() or float(field._clock.call(&"darkness")) > 0.6 or _rng.randf() > chance:
		return
	for i in _rng.randi_range(1, 2):
		var g := bring("grasshopper", where + Vector2(_rng.randf_range(-9, 9), _rng.randf_range(-6, 6)))
		g.height = 3.0
		g.spring(from)


## The harvester drives them before him (Townsman).
func reaped(at: Vector2) -> void:
	_scare_up(at + Vector2(0, 10), at, 0.3)


## Crickets in the grass round the fields; the nearest falls silent when he comes close.
func _crickets(delta: float, player: Player) -> void:
	_chirp -= delta
	if _chirp > 0.0:
		return
	_chirp = _rng.randf_range(0.5, 1.7)
	if field._season in [&"winter", &"long_dusk"] or raining() or float(field._clock.call(&"darkness")) < 0.45:
		return
	var bed: Dictionary = field.beds[_rng.randi() % field.beds.size()]
	var g: Rect2 = bed["ground"]
	var at := g.position + Vector2(_rng.randf() * g.size.x, _rng.randf() * g.size.y)
	if at.distance_to(player.global_position) < 44.0 or at.distance_to(player.global_position) > 300.0:
		return
	var s := AudioStreamPlayer2D.new()
	s.stream = load("res://assets/audio/sfx/cricket.tres")
	s.bus = &"SFX"
	s.max_distance = 330.0
	s.volume_db = -9.0
	s.position = at
	s.finished.connect(s.queue_free)
	field.add_child(s)
	s.play()
