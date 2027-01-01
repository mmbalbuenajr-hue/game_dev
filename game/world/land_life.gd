class_name LandLife
extends Node2D
## The small life of the wild, and its signs (docs/factions.md "Life in the lands"): what scurries, crawls and flutters in each giant's land and in the deep woods;
## spores that puff up where he treads, eggs that burst open, ash and water under his feet, bubbles in the bogs, smoke from old coals; something that rustles in a bush
## and is gone, eyes that watch him from the dark and close when he comes, cries far off: the deeper, the more. Deer and foxes (WildBeast) live where it is still quiet.
## Everybody sees his own; nothing here touches the game. All small things are drawn in two goes: on the ground (this node, under everybody) and in the air (`_air`).
## Made by Main; group land_life.

const SHEET := preload("res://assets/art/critters/small_life.png")
const MOST := 46
## land (or "deep") -> kind: how many at most near him
const LIVES := {
	"web": {&"spiderling": 15, &"moth": 4, &"beetle": 1}, "grove": {&"moth": 6, &"beetle": 4, &"fly": 7}, "bear": {&"beetle": 4, &"fly": 8, &"toad": 1}, "moss": {&"toad": 4, &"snake": 1, &"moth": 3, &"beetle": 2},
	"drowned": {&"crab": 6, &"rat": 1, &"fly": 5}, "ash": {&"rat": 2, &"fly": 10, &"circler": 1}, "silent": {&"moth": 6, &"rat": 2, &"circler": 1}, "deep": {&"beetle": 3, &"snake": 1, &"moth": 3, &"toad": 1, &"fly": 4, &"circler": 1}}
const MOTHS := {"web": Color("d9d4c4"), "grove": Color("a983c4"), "silent": Color("a9c4e6"), "moss": Color("c9d68a"), "deep": Color("b9a888")}
const EYES := Color(0.98, 0.86, 0.42)
## What puffs when he treads near it: prop -> [color of Bits, how many]
const PUFFS := {"land_grove_low_4": [&"void", 7], "land_web_low_4": [&"chalk", 6], "land_deep_low_3": [&"fall", 6], "land_grove_edge_4": [&"void", 9], "land_grove_low_6": [&"void", 5], "land_bear_low_5": [&"dust", 5], "land_moss_low_5": [&"pollen", 6], "land_3": [&"void", 8]}
const EGGS: Array[String] = ["land_web_low_5", "land_web_2", "land_web_edge_2"]
## Cries far off: [sound, pitch, from how deep on, only in the dark]
const FAR: Array[Array] = [[&"twig_snap", 0.75, 0.15, false], [&"trunk_knock", 0.55, 0.2, false], [&"leaves_rustle", 0.7, 0.1, false], [&"crow_caw", 0.8, 0.2, false], [&"owl_screech", 0.85, 0.2, true], [&"wolf_howl", 0.9, 0.35, true],
	[&"wolf_growl", 0.7, 0.6, false], [&"tree_fall", 0.6, 0.7, false], [&"bone_snarl", 0.6, 0.75, true]]


class Small:
	var kind: StringName
	var at: Vector2
	var v := Vector2.ZERO
	var home: Vector2 ## what it keeps near
	var high: float = 0.0
	var phase: float
	var left: float = 0.0 ## s until it does something else
	var life: float
	var age: float = 0.0
	var fled: bool = false
	var tone := Color.WHITE
	var trail := PackedVector2Array()


var small: Array[Small] = []
var eyes: Array[Dictionary] = [] # {"at", "left", "age", "shut"}
var _air := Node2D.new()
var _watchers := Node2D.new()
var _rng := RandomNumberGenerator.new()
var _t: float = 0.0
var _look: float = 1.0
var _herd: float = 6.0
var _cry: float = 9.0
var _rustle: float = 7.0
var _puffed: Dictionary = {} # prop -> when
var _was := Vector2.INF
var _trod: float = 0.0
var _wet: Array[Vector2] = []
var _coals: Array[Vector2] = []
var _scan: float = 0.0
var _land: String = "" ## whose land it is where he stands ("deep": the old forest, "": none)
var _deep: float = 0.0 ## how wild, 0..1, his lands counted in
var _shade: float = 0.0


static func of(tree: SceneTree) -> LandLife:
	return tree.get_first_node_in_group(&"land_life") as LandLife


func _init() -> void:
	name = "LandLife"
	add_to_group(&"land_life")
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _ready() -> void:
	_rng.randomize()
	_air.name = "LandLifeAir"
	_air.z_index = 31
	_air.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_air.draw.connect(_draw_air)
	add_child(_air)
	_watchers.name = "Watchers"
	_watchers.draw.connect(_draw_eyes)
	var map := get_parent()
	var night := map.get_node_or_null(^"NightFX")
	(night if night else self).add_child(_watchers)


## The light grows a little colder and greener under the old trees (DayNight).
static func tint(tree: SceneTree) -> Color:
	var l := of(tree)
	return Color.WHITE if l == null else Color.WHITE.lerp(Color(0.90, 0.955, 0.93), l._shade)


func _process(delta: float) -> void:
	var me := get_tree().get_first_node_in_group(&"player") as Player
	if me == null or Wilds.of(get_tree()) == null:
		return
	_t += delta
	_look -= delta
	if _look <= 0.0:
		_look = 0.45
		_take_stock(me)
	_shade = move_toward(_shade, Lairland.wild(me.global_position / 16.0) if not me.is_flying() else 0.0, delta * 0.12)
	if me.is_flying():
		if not small.is_empty() or not eyes.is_empty():
			small.clear()
			eyes.clear()
			queue_redraw()
			_air.queue_redraw()
			_watchers.queue_redraw()
		return
	_tread(me, delta)
	_ooze(delta)
	_signs(me, delta)
	_beasts(me, delta)
	if small.is_empty() and eyes.is_empty():
		return
	for i in range(small.size() - 1, -1, -1):
		var s := small[i]
		_live(s, me, delta)
		if s.age > s.life or s.at.distance_squared_to(me.global_position) > pow(470.0 * CameraZoom.wide(), 2.0):
			small.remove_at(i)
	queue_redraw()
	_air.queue_redraw()
	_watchers.queue_redraw()


func _phase() -> StringName:
	return Critter.phase_now(self)


func _take_stock(me: Player) -> void:
	var tile := me.global_position / 16.0
	var here := Lairland.at(tile)
	var wild := Lairland.wild(tile)
	_land = Lairland.LANDS[here[0]]["id"] if here[1] > 0.25 else "deep" if wild > 0.22 else ""
	_deep = maxf(wild, float(here[1]))
	if _land == "" or Fort.enclosed(get_tree(), me.global_position):
		_land = ""
		return
	var now := Seasons.now(get_tree())
	var cold := now != null and now.id == &"winter"
	var dark := _phase() != &"day"
	var lives: Dictionary = LIVES[_land]
	for kind: StringName in lives:
		if small.size() >= MOST * Graphics.share(&"life") or cold and kind in [&"moth", &"toad", &"snake", &"beetle", &"fly"]:
			continue
		var most := roundi(float(lives[kind]) * clampf(_deep * 1.5, 0.3, 1.0))
		if kind == &"moth" and not dark:
			most = most / 2
		var there := 0
		for s in small:
			there += 1 if s.kind == kind else 0
		if there < most and _rng.randf() < 0.55:
			_come(kind, me)
	if dark and small.size() < MOST and _deep > 0.3 and small.filter(func(s: Small) -> bool: return s.kind == &"bat").size() < 3 and _rng.randf() < 0.3:
		_come(&"bat", me)


func _spawner() -> CritterSpawner:
	return get_tree().get_first_node_in_group(&"critter_spawner") as CritterSpawner


## Somewhere near him but not under his eyes, by something that stands there.
func _place(me: Player, near: float, far: float, by: StringName = &"plant") -> Vector2:
	var c := _spawner()
	if c == null:
		return Vector2.INF
	for i in 6:
		var at := me.global_position + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(near, far) * Vector2(1.0, 0.7)
		var props := c._props_near(by, at, 40.0)
		if not props.is_empty():
			return props[_rng.randi() % props.size()].global_position + Vector2(_rng.randf_range(-7, 7), 3)
	return Vector2.INF


func _come(kind: StringName, me: Player) -> void:
	var at := Vector2.INF
	match kind:
		&"bat", &"circler":
			at = me.global_position + Vector2.from_angle(_rng.randf() * TAU) * 300.0
		&"fly":
			at = _carrion(me)
		_:
			at = _place(me, 90.0, 300.0)
	if at == Vector2.INF:
		return
	var many := _rng.randi_range(4, 7) if kind == &"spiderling" else _rng.randi_range(4, 6) if kind == &"fly" else 1
	for i in many:
		_add(kind, at + (Vector2(_rng.randf_range(-9, 9), _rng.randf_range(-6, 6)) if many > 1 else Vector2.ZERO), at)


func _add(kind: StringName, at: Vector2, home: Vector2) -> Small:
	var s := Small.new()
	s.kind = kind
	s.at = at
	s.home = home
	s.phase = _rng.randf() * TAU
	s.life = _rng.randf_range(25.0, 60.0)
	match kind:
		&"moth":
			s.high = _rng.randf_range(8.0, 24.0)
			s.tone = (MOTHS.get(_land, MOTHS["deep"]) as Color) * _rng.randf_range(0.8, 1.1)
		&"bat":
			s.high = _rng.randf_range(26.0, 44.0)
			s.life = _rng.randf_range(10.0, 20.0)
		&"fly":
			s.high = _rng.randf_range(2.0, 12.0)
		&"circler":
			s.life = 40.0
		&"rat":
			s.tone = [Color(1, 1, 1), Color(0.82, 0.84, 0.9), Color(0.72, 0.64, 0.58)][_rng.randi() % 3]
		&"snake":
			s.tone = [Color("6b6a3a"), Color("5c5148"), Color("7a5a38")][_rng.randi() % 3]
			for i in 15:
				s.trail.append(at)
	small.append(s)
	return s


## Where flies gather: old bones near him.
func _carrion(me: Player) -> Vector2:
	for n in _spawner()._props_near(&"plant", me.global_position, 260.0):
		var id := n.scene_file_path.get_file().get_basename()
		if id in ["land_bear_4", "land_ash_4", "land_web_6", "land_deep_edge_3", "land_ash_low_6", "den_pot"] and _rng.randf() < 0.5:
			return n.global_position + Vector2(0, -3)
	return Vector2.INF


func _live(s: Small, me: Player, delta: float) -> void:
	s.age += delta
	s.left -= delta
	var away := s.at - me.global_position
	var near := away.length()
	var loud := 1.7 if me.velocity.length() > 90.0 else 1.0
	match s.kind:
		&"spiderling", &"beetle", &"crab", &"rat":
			var bolts: float = {&"spiderling": 46.0, &"beetle": 26.0, &"crab": 44.0, &"rat": 74.0}[s.kind] * loud
			var fast: float = {&"spiderling": 62.0, &"beetle": 26.0, &"crab": 46.0, &"rat": 96.0}[s.kind]
			if near < bolts:
				if not s.fled and s.kind == &"rat" and _rng.randf() < 0.5:
					Sfx.play(self, &"mouse_squeak", s.at, -12.0, 0.8, 200.0)
				s.fled = true
				s.left = _rng.randf_range(0.5, 1.3)
				var way := away.normalized().rotated(sin(s.phase + s.age * 9.0) * 0.5)
				s.v = (Vector2(way.x * 1.4, way.y * 0.4).normalized() if s.kind == &"crab" else way) * fast # (sideways, always)
			elif s.left <= 0.0:
				var moves := s.v == Vector2.ZERO and not s.fled
				if s.fled and near > 150.0:
					s.life = minf(s.life, s.age + 0.3)
				s.fled = s.fled and near < 190.0
				s.left = _rng.randf_range(0.3, 1.2) if moves else _rng.randf_range(0.4, 2.6)
				var to := (s.home - s.at).limit_length(1.0) * 0.5 + Vector2.from_angle(_rng.randf() * TAU)
				s.v = to.normalized() * fast * _rng.randf_range(0.2, 0.45) * Vector2(1.0, 0.7 if s.kind != &"crab" else 0.2) if moves else Vector2.ZERO
			s.at += s.v * delta
		&"snake":
			if near < 62.0 * loud:
				if not s.fled:
					Sfx.play(self, &"lizard_hiss", s.at, -11.0, 1.35, 220.0)
				s.fled = true
				s.left = 1.6
				s.v = s.v.lerp(away.normalized() * 52.0, 1.0 - exp(-6.0 * delta))
			elif s.left <= 0.0:
				s.left = _rng.randf_range(1.0, 4.0)
				s.v = Vector2.from_angle(_rng.randf() * TAU) * (11.0 if _rng.randf() < 0.55 else 0.5)
			var slow := s.v.length()
			if slow > 1.0:
				s.at += s.v.rotated(cos(s.age * (4.0 + slow * 0.16)) * 0.95) * delta
				if s.trail[0].distance_to(s.at) > 1.35:
					s.trail.insert(0, s.at)
					s.trail.resize(15)
		&"toad":
			if s.high > 0.0 or s.v != Vector2.ZERO: # in a hop
				s.at += s.v * delta
				s.high = maxf(sin(clampf(1.0 - s.left / 0.34, 0.0, 1.0) * PI) * 7.0, 0.0)
				if s.left <= 0.0:
					s.v = Vector2.ZERO
					s.high = 0.0
					s.left = _rng.randf_range(0.12, 0.3) if near < 60.0 else _rng.randf_range(2.0, 7.0)
			elif near < 42.0 * loud or s.left <= 0.0:
				s.v = (away.normalized() if near < 60.0 else Vector2.from_angle(_rng.randf() * TAU)) * (58.0 if near < 60.0 else 34.0) * Vector2(1.0, 0.7)
				s.left = 0.34
				if near > 60.0 and _rng.randf() < 0.25:
					Sfx.play(self, &"frog_croak", s.at, -12.0, 0.7, 260.0)
		&"moth":
			if near < 40.0:
				s.v += away.normalized() * 90.0 * delta
			if s.left <= 0.0:
				s.left = _rng.randf_range(0.25, 0.9)
				s.v = (s.home - s.at).limit_length(60.0) * 0.35 + Vector2.from_angle(_rng.randf() * TAU) * 17.0
			s.at += s.v * delta
			s.high = clampf(s.high + sin(s.age * 3.1 + s.phase) * 9.0 * delta, 5.0, 30.0)
		&"fly":
			var a := s.age * (3.0 + fmod(s.phase, 1.5)) + s.phase
			s.at = s.home + Vector2(cos(a) * 7.0 + sin(a * 2.7) * 3.0, sin(a * 1.3) * 3.5)
			s.high = 6.0 + 4.0 * sin(a * 1.9)
			if near < 16.0:
				s.life = minf(s.life, s.age + 0.5)
		&"bat":
			if s.left <= 0.0:
				s.left = _rng.randf_range(0.5, 1.4)
				s.v = ((me.global_position + Vector2.from_angle(_rng.randf() * TAU) * 120.0) - s.at).normalized() * 105.0
			s.at += s.v.rotated(sin(s.age * 7.0 + s.phase) * 0.7) * delta
			s.high += sin(s.age * 5.0 + s.phase) * 14.0 * delta
		&"circler":
			var a := s.age * 0.42 + s.phase
			s.at = s.home.lerp(me.global_position, 0.0) + Vector2(cos(a) * 150.0, sin(a) * 92.0)
			s.home = s.home.lerp(me.global_position, 1.0 - exp(-0.35 * delta))
			if s.left <= 0.0:
				s.left = _rng.randf_range(9.0, 18.0)
				if s.age > 2.0:
					Sfx.play(self, &"crow_caw", s.at, -9.0, 0.78, 520.0)


# ---------------------------------------------------------------- under his feet

func _tread(me: Player, delta: float) -> void:
	var at := me.global_position
	if _was.distance_to(at) > 60.0:
		_was = at
	var step := _was.distance_to(at)
	_was = at
	if step < 0.05 or _land == "":
		return
	_trod += step
	if _trod < 11.0:
		return
	_trod = 0.0
	var bits := Bits.of(me)
	var here := Lairland.at(at / 16.0)
	var turned: bool = float(here[1]) * 1.25 > Lairland.clump(at / 16.0) * 0.85 + 0.1
	var fast := me.velocity.length() > 90.0
	if turned and _land == "ash" or fast and _land in ["web", "silent", "bear"]: # ash and dust fly up
		for i in 3 if _land == "ash" else 2:
			var b := bits.add(Bits.Kind.PUFF if i == 0 else Bits.Kind.DOT, at + Vector2(_rng.randf_range(-4, 4), _rng.randf_range(-1, 2)), 1.0, _rng.randf_range(0.5, 0.9), 2.0 if i == 0 else 1.0, &"dust" if _land != "ash" else &"chalk", 0.0)
			bits._flung(b, Vector2.ZERO, 0.0, 4.0, 13.0, 8.0, 20.0, 26.0, 2.0)
	elif turned and _land in ["drowned", "moss"] and not me.is_swimming(): # the ground is soaked
		for i in 2 if not fast else 4:
			var b := bits.add(Bits.Kind.DROP, at + Vector2(_rng.randf_range(-3, 3), 0), 1.0, 0.45, 1.0, &"foam", 0.0)
			bits._flung(b, Vector2.ZERO, 0.0, 8.0, 22.0, 20.0, 40.0, 190.0)
		if fast and _rng.randf() < 0.35:
			Sfx.play(self, &"puddle_step", at, -13.0, 1.1, 200.0)
	elif fast: # old leaves
		var b := bits.add(Bits.Kind.LEAF, at, 2.0, _rng.randf_range(0.7, 1.1), 1.0, &"fall", 0.0)
		bits._flung(b, Vector2.ZERO, 0.0, 6.0, 18.0, 16.0, 30.0, 42.0, 1.5)
	var c := _spawner()
	if c == null:
		return
	for n in c._props_near(&"plant", at, 26.0):
		if n.global_position.distance_to(at) > 22.0:
			continue
		var id := n.scene_file_path.get_file().get_basename()
		if id == "land_grove_3":
			id = "land_3"
		if not (PUFFS.has(id) or id in EGGS) or _t - float(_puffed.get(n, -99.0)) < 5.0:
			continue
		_puffed[n] = _t
		if id in EGGS: # they come out all at once
			if n.has_meta(&"hatched"):
				continue
			n.set_meta(&"hatched", true)
			for i in _rng.randi_range(6, 11):
				if small.size() >= MOST + 14:
					break
				var s := _add(&"spiderling", n.global_position + Vector2(_rng.randf_range(-4, 4), _rng.randf_range(-2, 2)), n.global_position)
				s.fled = true
				s.left = _rng.randf_range(0.6, 1.5)
				s.v = Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(38.0, 74.0) * Vector2(1, 0.7)
				s.life = _rng.randf_range(3.0, 8.0)
			Sfx.play(self, &"spider_steps", n.global_position, -9.0, 1.5, 260.0)
		else:
			for i in int(PUFFS[id][1]):
				var b := bits.add(Bits.Kind.DOT if i > 1 else Bits.Kind.PUFF, n.global_position + Vector2(_rng.randf_range(-5, 5), _rng.randf_range(-1, 1)), _rng.randf_range(4, 9), _rng.randf_range(0.9, 1.7), 1.0 if i > 1 else 3.0, PUFFS[id][0], 0.0)
				bits._flung(b, Vector2.ZERO, 0.0, 4.0, 15.0, 6.0, 17.0, 5.0, 1.6)
	if _puffed.size() > 60:
		_puffed.clear()


## What the ground itself does: bubbles in the bogs, smoke from old coals.
func _ooze(delta: float) -> void:
	_scan -= delta
	if _scan <= 0.0:
		_scan = 1.6
		_wet.clear()
		_coals.clear()
		if _land != "":
			var me := get_tree().get_first_node_in_group(&"player") as Player
			var wilds := Wilds.of(get_tree())
			for key: Vector2i in wilds._lilies:
				if Wilds.chunk_rect(key).grow(60.0).has_point(me.global_position):
					for n: Node2D in (wilds._lilies[key] as Node).get_children():
						var id := n.scene_file_path.get_file().get_basename()
						if id in Lairland.WET:
							_wet.append(n.global_position)
						elif id == "land_ash_flat_2":
							_coals.append(n.global_position)
	if not _wet.is_empty() and _rng.randf() < delta * 0.9 * _wet.size():
		var at := _wet[_rng.randi() % _wet.size()] + Vector2(_rng.randf_range(-11, 11), _rng.randf_range(-5, 5))
		var bits := Bits.of(get_tree().get_first_node_in_group(&"player"))
		bits.add(Bits.Kind.BUBBLE, at, 0.5, 0.7, _rng.randf_range(1.0, 2.0), &"foam" if _land != "grove" else &"void", 0.0)
		bits.ripple(at, _rng.randf_range(4.0, 7.0), 0.8, &"ring" if _land != "grove" else &"murk")
		if _rng.randf() < 0.2:
			Sfx.play(self, &"water_plop", at, -17.0, 0.7, 180.0)
	if not _coals.is_empty() and _rng.randf() < delta * 2.4 * _coals.size():
		var at := _coals[_rng.randi() % _coals.size()] + Vector2(_rng.randf_range(-6, 6), _rng.randf_range(-2, 2))
		var bits := Bits.of(get_tree().get_first_node_in_group(&"player"))
		var b := bits.add(Bits.Kind.PUFF, at, 2.0, _rng.randf_range(1.8, 2.8), _rng.randf_range(2.0, 4.0), &"smoke", 0.0)
		b.v = Vector2(_rng.randf_range(2.0, 7.0), 0)
		b.vz = _rng.randf_range(9.0, 14.0)
		if _rng.randf() < 0.25:
			bits.add(Bits.Kind.DOT, at, 1.0, 0.9, 1.0, &"ember", 0.0).vz = 12.0


# ---------------------------------------------------------------- he isn't alone

func _signs(me: Player, delta: float) -> void:
	for i in range(eyes.size() - 1, -1, -1):
		var e := eyes[i]
		e["age"] += delta
		if (e["at"] as Vector2).distance_to(me.global_position) < 62.0 or float(e["age"]) > float(e["left"]):
			e["shut"] += delta * 7.0
			if float(e["shut"]) >= 1.0:
				eyes.remove_at(i)
	if _land == "":
		return
	_cry -= delta * (0.5 + _deep)
	if _cry <= 0.0:
		_cry = _rng.randf_range(8.0, 19.0)
		var dark := _phase() != &"day"
		var fits := FAR.filter(func(f: Array) -> bool: return _deep >= float(f[2]) and (dark or not f[3]))
		if not fits.is_empty():
			var f: Array = fits[_rng.randi() % fits.size()]
			Sfx.play(self, f[0], me.global_position + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(210.0, 330.0), -9.0, float(f[1]) * _rng.randf_range(0.92, 1.08), 430.0)
	_rustle -= delta * (0.4 + _deep)
	if _rustle <= 0.0: # something moves in there, and isn't seen
		_rustle = _rng.randf_range(6.0, 14.0)
		var c := _spawner()
		var at := me.global_position + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(80.0, 180.0) * Vector2(1, 0.7)
		var near := c._props_near(&"plant", at, 50.0) if c else []
		if not near.is_empty():
			var n := near[_rng.randi() % near.size()] as Node2D
			var reactor := n.get_node_or_null(^"Reactor")
			if reactor:
				for k in 3:
					get_tree().create_timer(k * 0.17, false).timeout.connect(func() -> void:
						if is_instance_valid(reactor):
							reactor.call(&"nudge", 1.0 if k % 2 else -1.0, 1.1))
			Sfx.play(self, &"leaves_rustle", n.global_position, -7.0, 0.85, 300.0)
			if eyes.size() < 3 and _rng.randf() < (0.35 + 0.5 * _deep) * (1.0 if _phase() != &"day" else 0.35):
				eyes.append({"at": n.global_position + Vector2(0, -7), "left": _rng.randf_range(2.5, 7.0), "age": 0.0, "shut": 0.0})


func _beasts(me: Player, delta: float) -> void:
	_herd -= delta
	if _herd > 0.0:
		return
	_herd = _rng.randf_range(14.0, 34.0)
	var tile := me.global_position / 16.0
	if get_tree().get_nodes_in_group(&"wild_beast").size() > 0 or Fort.enclosed(get_tree(), me.global_position) or WildsGen.CORE.grow(-30).has_point(Vector2i(tile)) and _rng.randf() < 0.5:
		return
	var fox := _rng.randf() < 0.35
	for i in 14:
		var at := me.global_position + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(380.0, 470.0) * CameraZoom.wide()
		var wild := Lairland.wild(at / 16.0)
		if Lairland.strength(at / 16.0) > 0.25 or wild > 0.85 or Fort.enclosed(get_tree(), at) or not _spawner().is_free(at) or _phase() == &"night" and not fox:
			continue
		herd(at, fox)
		return


## A fox, or a stag with his hinds.
func herd(at: Vector2, fox: bool) -> Array[WildBeast]:
	var out: Array[WildBeast] = []
	var entities := (get_tree().get_first_node_in_group(&"player") as Node).get_parent()
	var first := WildBeast.make("fox" if fox else ("stag" if _rng.randf() < 0.75 else "hind"), at)
	entities.add_child(first)
	out.append(first)
	if not fox:
		for i in _rng.randi_range(1, 3):
			var spot := at + Vector2(_rng.randf_range(-50, 50), _rng.randf_range(-36, 36))
			if _spawner().is_free(spot):
				var b := WildBeast.make("hind", spot)
				b.leader = first
				entities.add_child(b)
				out.append(b)
	return out


# ---------------------------------------------------------------- how they look

func _dot(on: CanvasItem, at: Vector2, size: Vector2, c: Color) -> void:
	on.draw_rect(Rect2(at.round(), size), c)


## A picture of tools/make_small_life.py, its feet at `at`.
func _pic(on: CanvasItem, row: int, frame: int, at: Vector2, side: float, a: float, tone: Color) -> void:
	on.draw_texture_rect_region(SHEET, Rect2(at - Vector2(8, 11), Vector2(16.0 * side, 12)), Rect2(frame * 16, row * 12, 16, 12), Color(tone, a))


func _fade(s: Small) -> float:
	return clampf(s.age * 2.5, 0.0, 1.0) * clampf((s.life - s.age) * 2.0, 0.0, 1.0)


func _draw() -> void:
	for s in small:
		var a := _fade(s)
		var p := s.at.round()
		var side := 1.0 if s.v.x >= 0.0 else -1.0
		var runs := s.v.length() > 4.0
		match s.kind:
			&"spiderling":
				_pic(self, 0, int(s.age * 20.0) % 2 if runs else 0, p, side, a, Color.WHITE)
			&"beetle":
				_pic(self, 1, int(s.age * 14.0) % 2 if runs else 0, p, side, a, Color.WHITE)
			&"crab":
				_pic(self, 2, int(s.age * 14.0) % 2 if runs else 0, p, side, a, Color.WHITE)
			&"rat":
				_pic(self, 3, [0, 1, 0, 2][int(s.age * 18.0) % 4] if runs else 0, p, side, a, s.tone)
			&"snake":
				for k in range(s.trail.size() - 1, -1, -1):
					var wide := 2.0 if k < 10 else 1.0
					var t := s.trail[k].round()
					_dot(self, t + Vector2(0, 1), Vector2(wide, 1), Color(0, 0, 0, 0.25 * a))
					_dot(self, t + Vector2(0, -1), Vector2(wide, 2 if k < 12 else 1), Color(s.tone.darkened(0.45) if k % 3 == 1 else s.tone, a))
			&"toad":
				_dot(self, p + Vector2(-2, 0), Vector2(5, 1), Color(0, 0, 0, 0.28 * a))
				_pic(self, 4, 1 if s.high > 1.0 else 0, p - Vector2(0, roundf(s.high)), side, a, Color.WHITE)
			&"moth", &"bat":
				_dot(self, p + Vector2(-2 if s.kind == &"bat" else -1, 0), Vector2(5 if s.kind == &"bat" else 2, 1), Color(0, 0, 0, 0.18 * a))
			&"circler": # only its shadow: it is high over the trees
				var turn := s.age * 0.42 + s.phase + PI * 0.5
				var ahead := Vector2(cos(turn), sin(turn) * 0.6)
				var wing := Vector2(-ahead.y, ahead.x * 0.6)
				var flap := 1.0 if fmod(s.age, 5.0) > 1.2 else 0.75 + 0.25 * sin(s.age * 14.0)
				draw_colored_polygon(PackedVector2Array([s.at + ahead * 7.0, s.at + wing * 15.0 * flap - ahead * 3.0, s.at - ahead * 2.0, s.at - wing * 15.0 * flap - ahead * 3.0]), Color(0, 0, 0, 0.20 * a))
				draw_colored_polygon(PackedVector2Array([s.at - ahead * 1.0, s.at - ahead * 8.0 + wing * 3.0, s.at - ahead * 8.0 - wing * 3.0]), Color(0, 0, 0, 0.20 * a))


func _draw_air() -> void:
	for s in small:
		var a := _fade(s)
		var p := (s.at - Vector2(0, s.high)).round()
		match s.kind:
			&"moth":
				_pic(_air, 5, [0, 1, 2, 1][int(s.age * 15.0 + s.phase) % 4], p, 1.0, a, s.tone)
			&"fly":
				_dot(_air, p, Vector2.ONE, Color(0.07, 0.07, 0.08, 0.9 * a))
			&"bat":
				_pic(_air, 6, [0, 1, 2, 1][int(s.age * 13.0 + s.phase) % 4], p, 1.0, a, Color.WHITE)


func _draw_eyes() -> void:
	for e in eyes:
		var a := clampf(float(e["age"]) * 1.6, 0.0, 1.0)
		var blink := fmod(float(e["age"]), 2.7) > 2.58
		if blink:
			continue
		var tall := 1.0 if float(e["shut"]) <= 0.4 else 0.0
		if tall <= 0.0:
			continue
		for side in [-2, 2]:
			_watchers.draw_rect(Rect2(((e["at"] as Vector2) + Vector2(side, 0)).round(), Vector2.ONE), Color(EYES, 0.95 * a))
			_watchers.draw_rect(Rect2(((e["at"] as Vector2) + Vector2(side, 0)).round() - Vector2(1, 1), Vector2(3, 3)), Color(EYES, 0.13 * a))
