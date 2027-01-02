class_name Bits
extends Node
## The particles of every spell, elemental blow and elemental sword (docs/combat.md "Bits"): small crisp pixels that are born, drift their own way and vanish.
## Manny's wish (30 Dec 2026, pixelfx as the example): rich, clean, detailed, flowing naturally, never in the way of the fighters. So: many small things,
## no big ones; each element has its own movement (sparks go out, snow sinks, blood bursts into splats, wind draws lines, venom shows a skull, the void
## swallows); every drawn frame moves them, so it is as smooth as the screen.
## One node for all, beside the fighters: Bits.of(node). They are drawn in rows by where they stand on the ground (ROW px deep), so a fighter in front
## of a flame hides it and one behind it is seen through it. What lies on the ground (splats, ripples) is drawn under everybody.
## `burst` = something breaks loose, `puff` = a little of it off a moving blade or rim, `source` = it goes on at a place for a while, `idle` = off a sword at rest.
## Looks only: its own dice, nothing here touches the game. Pictures: tools/make_bits_art.py.

const SHEET := preload("res://assets/art/fx/bits/bits.png")
const ROW := 6.0
const MOST := 1100
const WHITE := Rect2(186, 2, 2, 2)

enum Kind {DOT, SPARK, DISC, PUFF, SNOW, TWINKLE, BUBBLE, LEAF, BONE, STONE, SKULL, SPLAT, SPROUT, RAY, BOLT, GUST, RIPPLE, VOID, DROP}

## Colors from birth to end, by name. (A color's alpha counts.)
const TONES := {
	&"shade": [Color(0.13, 0.09, 0.2, 0.0), Color(0.13, 0.09, 0.2, 0.62), Color(0.2, 0.15, 0.29, 0.4), Color(0.25, 0.2, 0.34, 0.0)],
	&"flame": [Color("ffe68a"), Color("ffa636"), Color("ee5a1a"), Color(0.7, 0.16, 0.07, 0.8), Color(0.28, 0.06, 0.05, 0.0)],
	&"ember": [Color("fffbe2"), Color("ffc860"), Color("ff7a22"), Color(0.75, 0.16, 0.05, 0.9), Color(0.3, 0.05, 0.03, 0.0)],
	&"smoke": [Color(0.16, 0.13, 0.12, 0.0), Color(0.16, 0.13, 0.12, 0.26), Color(0.2, 0.17, 0.16, 0.0)],
	&"snow": [Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.95), Color(0.86, 0.95, 1.0, 0.9), Color(0.7, 0.87, 1.0, 0.0)],
	&"cold": [Color(0.75, 0.9, 1.0, 0.0), Color(0.78, 0.91, 1.0, 0.3), Color(0.7, 0.86, 1.0, 0.0)],
	&"volt": [Color("ffffff"), Color("d9d0ff"), Color("9a86ff"), Color(0.4, 0.3, 0.95, 0.0)],
	&"stone": [Color("c9b594"), Color("b09a78"), Color("8f7b5e"), Color(0.5, 0.42, 0.32, 0.0)],
	&"dust": [Color(0.68, 0.58, 0.44, 0.0), Color(0.68, 0.58, 0.44, 0.42), Color(0.6, 0.52, 0.42, 0.0)],
	&"gold": [Color(1, 1, 0.9, 0.0), Color("fffbe0"), Color("ffe08a"), Color(1.0, 0.72, 0.25, 0.0)],
	&"void": [Color("e7d8ff"), Color("a87cff"), Color("6a35d8"), Color(0.2, 0.06, 0.45, 0.0)],
	&"murk": [Color(0.07, 0.03, 0.13, 0.0), Color(0.07, 0.03, 0.13, 0.55), Color(0.13, 0.05, 0.24, 0.0)],
	&"blood": [Color("e8323c"), Color("c2141f"), Color("9c0d17"), Color("7a0a12")],
	&"splat": [Color("cf1a26"), Color("a8101a"), Color("840c14"), Color(0.4, 0.04, 0.07, 0.0)],
	&"mist": [Color(0.75, 0.08, 0.12, 0.0), Color(0.75, 0.08, 0.12, 0.26), Color(0.5, 0.04, 0.08, 0.0)],
	&"leaf": [Color("b9d765"), Color("92bd4a"), Color("6f9a3a"), Color(0.45, 0.5, 0.2, 0.0)],
	&"fall": [Color("e0b04a"), Color("c98a3a"), Color("9a6a30"), Color(0.5, 0.35, 0.18, 0.0)],
	&"pollen": [Color(0.95, 1.0, 0.6, 0.0), Color("f2ffa0"), Color("a9d84e"), Color(0.4, 0.65, 0.2, 0.0)],
	&"bloom": [Color("ffd9e6"), Color("ffd9e6"), Color("cfe07e"), Color(0.7, 0.8, 0.45, 0.0)],
	&"gust": [Color(0.95, 1.0, 0.98, 0.0), Color(0.95, 1.0, 0.98, 0.9), Color(0.76, 0.95, 0.9, 0.75), Color(0.7, 0.92, 0.88, 0.0)],
	&"bone": [Color("fff6dc"), Color("f0e2bd"), Color("d3c096"), Color(0.75, 0.66, 0.48, 0.0)],
	&"chalk": [Color(0.93, 0.88, 0.75, 0.0), Color(0.93, 0.88, 0.75, 0.34), Color(0.8, 0.75, 0.62, 0.0)],
	&"venom": [Color("d0f070"), Color("b8ec3a"), Color("7fc41e"), Color(0.35, 0.6, 0.1, 0.0)],
	&"gas": [Color(0.55, 0.85, 0.15, 0.0), Color(0.55, 0.85, 0.15, 0.3), Color(0.3, 0.55, 0.12, 0.0)],
	&"death": [Color(0.75, 1.0, 0.35, 0.0), Color(0.86, 1.0, 0.5, 0.95), Color(0.7, 0.95, 0.3, 0.9), Color(0.4, 0.75, 0.15, 0.0)],
	&"water": [Color("c4ecfb"), Color("6dbde8"), Color("3a8ccb"), Color(0.15, 0.42, 0.7, 0.4)],
	&"foam": [Color(1, 1, 1, 0.0), Color(0.95, 1.0, 1.0, 0.95), Color(0.72, 0.9, 0.98, 0.0)],
	&"ring": [Color(0.85, 0.97, 1.0, 0.9), Color(0.6, 0.86, 0.97, 0.7), Color(0.4, 0.7, 0.9, 0.0)],
	&"steel": [Color("ffffff"), Color("fff0c0"), Color("ffb850"), Color(0.8, 0.35, 0.1, 0.0)],
}
## Which light an element's small twinkle has.
const GLINT := {&"fire": &"ember", &"frost": &"snow", &"lightning": &"volt", &"holy": &"gold", &"dark": &"void", &"poison": &"venom", &"water": &"foam", &"wind": &"gust",
	&"nature": &"pollen", &"bone": &"bone", &"earth": &"stone", &"blood": &"blood"}


class Bit:
	var kind: int
	var at: Vector2 ## where on the ground, world px
	var z: float ## how high over it
	var v: Vector2
	var vz: float
	var g: float ## how it is drawn down (px/s2), < 0 up
	var drag: float
	var sway: float ## px it swings from side to side
	var t: float = 0.0
	var life: float
	var size: float
	var pic: int
	var tones: Array
	var cover: float ## 1 = matter, 0 = light
	var luck: float ## 0..1, its own
	var lands: int = 0 ## what it does on the ground: 0 passes through, 1 bounces, 2 a splat, 3 a ripple, 4 stops
	var mid: Vector2 ## a gust that circles: round this; a bolt: where it ends
	var angle: float
	var spin: float ## radians a second; 0 = it goes straight
	var far: float ## px from the middle
	var close: float ## how fast it comes nearer, px a second
	var way: PackedVector2Array


class Source:
	var element: StringName
	var at: Vector2
	var wide: float
	var power: float
	var left: float
	var late: float
	var owed: Dictionary = {} # what -> parts of one that are due


class Row extends Node2D:
	var bits: Array[Bit] = []
	var owner_: Bits
	func _draw() -> void:
		for b in bits:
			owner_._paint(self, b)


static var _stuff: ShaderMaterial

var bits: Array[Bit] = []
var sources: Array[Source] = []
var _rows: Dictionary = {}
var _low: Row
var _night: float = 0.0
var _next_look: float = 0.0
var _time: float = 0.0
var _rng := RandomNumberGenerator.new() # (its own: looks must not touch the game's dice)


## The one of the world `node` stands in.
static func of(node: Node) -> Bits:
	var home := node
	while home and not home.is_in_group(&"player") and not (home is Node2D and (home as Node2D).y_sort_enabled):
		home = home.get_parent()
	if home and home.is_in_group(&"player"):
		home = home.get_parent()
	if home == null:
		home = node.get_parent()
	var there := home.get_node_or_null(^"Bits") as Bits
	if there == null:
		there = Bits.new()
		there.name = "Bits"
		home.add_child(there)
	return there


static func stuff() -> ShaderMaterial:
	if _stuff == null:
		_stuff = ShaderMaterial.new()
		_stuff.shader = load("res://game/combat/bits.gdshader")
	return _stuff


func _ready() -> void:
	add_to_group(&"bits")
	_rng.randomize()
	_low = _row_node()
	_low.name = "BitsLow"
	var land := get_tree().get_first_node_in_group(&"farm_land") as Node
	var under := land.get_parent() if land and land.get_parent() else get_parent()
	under.add_child.call_deferred(_low)
	if land and land.get_parent():
		(func() -> void: if is_instance_valid(_low) and is_instance_valid(land): under.move_child(_low, land.get_index() + 1)).call_deferred()


func _exit_tree() -> void:
	for r: Row in _rows.values() + [_low]:
		if is_instance_valid(r):
			r.queue_free()


func _row_node() -> Row:
	var r := Row.new()
	r.owner_ = self
	r.material = stuff()
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	return r


func _process(delta: float) -> void:
	_time += delta
	_next_look -= delta
	if _next_look <= 0.0:
		_next_look = 0.5
		var clock := get_node_or_null(^"/root/GameClock")
		_night = float(clock.call(&"darkness")) if clock else 0.0
	if bits.is_empty() and sources.is_empty():
		if _low.bits.size() > 0 or not _rows.is_empty():
			_low.bits.clear()
			_low.queue_redraw()
			for r: Row in _rows.values():
				r.queue_free()
			_rows.clear()
		return
	for i in range(sources.size() - 1, -1, -1):
		var s := sources[i]
		if s.late > 0.0:
			s.late -= delta
			continue
		s.left -= delta
		_flow(s, delta)
		if s.left <= 0.0:
			sources.remove_at(i)
	for r: Row in _rows.values():
		r.bits.clear()
	_low.bits.clear()
	var kept := 0
	for i in bits.size():
		var b := bits[i]
		b.t += delta
		if b.t >= b.life:
			continue
		if b.t > 0.0:
			_move(b, delta)
			_sorted(b)
		bits[kept] = b
		kept += 1
	bits.resize(kept)
	_low.queue_redraw()
	for y: int in _rows.keys():
		var r: Row = _rows[y]
		if r.bits.is_empty():
			r.queue_free()
			_rows.erase(y)
		else:
			r.queue_redraw()


func _sorted(b: Bit) -> void:
	if b.kind == Kind.SPLAT or b.kind == Kind.RIPPLE:
		_low.bits.append(b)
		return
	var y := floori(b.at.y / ROW)
	var r: Row = _rows.get(y)
	if r == null:
		r = _row_node()
		r.position = Vector2(0, y * ROW + ROW * 0.5)
		get_parent().add_child(r)
		_rows[y] = r
	r.bits.append(b)


func _move(b: Bit, delta: float) -> void:
	if b.spin != 0.0:
		b.angle += b.spin * delta
		b.far = maxf(b.far - b.close * delta, 0.5)
		b.z += b.vz * delta
		b.mid += b.v * delta
		b.at = b.mid + Vector2(cos(b.angle), sin(b.angle) * 0.55) * b.far
		return
	if b.drag > 0.0:
		var slows := exp(-b.drag * delta)
		b.v *= slows
		if b.g <= 0.0 or b.kind == Kind.SPARK:
			b.vz *= slows
	b.vz -= b.g * delta
	b.at += b.v * delta
	b.z += b.vz * delta
	if b.z < 0.0 and b.vz < 0.0 and b.lands > 0:
		b.z = 0.0
		match b.lands:
			1:
				b.vz = -b.vz * 0.38 if b.vz < -24.0 else 0.0
				b.v *= 0.55
				if b.vz == 0.0:
					b.v = Vector2.ZERO
			2:
				if b.luck < 0.5:
					var s := add(Kind.SPLAT, b.at, 0.0, _rng.randf_range(1.6, 2.6), 0.55 + b.luck * 0.8, &"splat", 1.0)
					s.pic = _rng.randi_range(0, 3)
				b.t = b.life
			3:
				if b.luck < 0.45:
					add(Kind.RIPPLE, b.at, 0.0, 0.45, _rng.randf_range(2.5, 5.0), &"ring", 0.2)
				b.t = b.life
			4:
				b.vz = 0.0
				b.v = Vector2.ZERO


# ---------------------------------------------------------------- making them

func add(kind: int, at: Vector2, z: float, life: float, size: float, tones: StringName, cover: float) -> Bit:
	var b := Bit.new()
	b.kind = kind
	b.at = at
	b.z = z
	b.life = life
	b.size = size
	b.tones = TONES[tones]
	b.cover = cover
	b.luck = _rng.randf()
	var all := Graphics.share(&"effects")
	if bits.size() < MOST * all and (all >= 1.0 or kind in [Kind.SPLAT, Kind.BOLT, Kind.SKULL, Kind.RAY, Kind.VOID] or b.luck < 0.3 + all * 0.7):
		bits.append(b)
	return b


func _flung(b: Bit, way: Vector2, spread: float, slow: float, fast: float, up_slow: float, up_fast: float, g: float, drag: float = 0.0) -> Bit:
	var w := way.rotated(_rng.randf_range(-spread, spread)) if way != Vector2.ZERO else Vector2.from_angle(_rng.randf() * TAU)
	b.v = Vector2(w.x, w.y * 0.7) * _rng.randf_range(slow, fast)
	b.vz = _rng.randf_range(up_slow, up_fast)
	b.g = g
	b.drag = drag
	return b


func _about(at: Vector2, wide: float) -> Vector2:
	var a := _rng.randf() * TAU
	return at + Vector2(cos(a), sin(a) * 0.6) * wide * sqrt(_rng.randf())


## A line of wind: circling `mid` (spin <> 0), or straight on.
func gust(at: Vector2, z: float, v: Vector2, life: float, long: float, tones: StringName = &"gust", cover: float = 0.35) -> Bit:
	var b := add(Kind.GUST, at, z, life, long, tones, cover)
	b.v = v
	b.mid = at
	return b


func swirl(mid: Vector2, z: float, far: float, spin: float, close: float, life: float, long: float, tones: StringName, cover: float = 0.0) -> Bit:
	var b := add(Kind.GUST, mid, z, life, long, tones, cover)
	b.mid = mid
	b.angle = _rng.randf() * TAU
	b.spin = spin
	b.far = far
	b.close = close
	b.at = mid + Vector2(cos(b.angle), sin(b.angle) * 0.55) * far
	return b


func bolt(from: Vector2, from_z: float, to: Vector2, to_z: float, life: float = 0.14, crooked: float = 0.16) -> Bit:
	var b := add(Kind.BOLT, Vector2(to.x, maxf(from.y, to.y)), 0.0, life, 1.0, &"volt", 0.0)
	var a := from - Vector2(0, from_z)
	var e := to - Vector2(0, to_z)
	var way := PackedVector2Array([a, e])
	while way[0].distance_to(way[1]) > 3.0:
		var finer := PackedVector2Array([way[0]])
		for i in range(1, way.size()):
			var step := way[i] - way[i - 1]
			finer.append(way[i - 1] + step * 0.5 + step.orthogonal() * _rng.randfn(0.0, crooked))
			finer.append(way[i])
		way = finer
	b.way = way
	return b


func ripple(at: Vector2, far: float, life: float = 0.6, tones: StringName = &"ring") -> Bit:
	return add(Kind.RIPPLE, at, 0.0, life, far, tones, 0.2)


func splat(at: Vector2, life: float = 2.4, size: float = 1.0) -> Bit:
	var s := add(Kind.SPLAT, at, 0.0, life, size, &"splat", 1.0)
	s.pic = _rng.randi_range(0, 3)
	return s


func skull(at: Vector2, z: float = 8.0, size: float = 1.0) -> Bit:
	var b := add(Kind.SKULL, at, z, _rng.randf_range(0.8, 1.0), size, &"death", 0.55)
	if bits.filter(func(q: Bit) -> bool: return q.kind == Kind.SKULL).size() > 3: # (three are seen, more would only be a crowd)
		b.life = 0.0
	b.vz = _rng.randf_range(9.0, 14.0)
	b.sway = 1.5
	return b


## The void: a small black hole that opens and closes, threads of light running into it.
func hole(at: Vector2, z: float, size: float, life: float) -> Bit:
	var b := add(Kind.VOID, at, z, life, size, &"void", 1.0)
	for i in 4 + int(size * 0.7):
		swirl(at, z + _rng.randf_range(-2.0, 2.0), size * _rng.randf_range(1.8, 3.0), _rng.randf_range(5.0, 9.0), size * 2.2 / life, life * _rng.randf_range(0.6, 0.95), _rng.randf_range(5.0, 10.0), &"void")
	return b


# ---------------------------------------------------------------- the elements

## One of an element's small things, let go at `at`, `z` high, flung along `way` (ZERO: all round). `p` = how strong, about 0.4 to 1.5.
func _one(element: StringName, at: Vector2, z: float, way: Vector2, p: float) -> void:
	var r := _rng.randf()
	match element:
		&"steel", &"": # no element: white-hot sparks off iron, a fleck of light
			if r < 0.8:
				var b := _flung(add(Kind.SPARK, at, z, _rng.randf_range(0.25, 0.6), 1.0, &"steel", 0.0), way, 0.8, 25.0, 120.0 * p, 5.0, 75.0, 230.0, 2.0)
				b.lands = 1
			else:
				add(Kind.TWINKLE, _about(at, 4.0), z + _rng.randf_range(-3.0, 5.0), 0.26, 1.0, &"gold", 0.0)
		&"fire":
			if r < 0.62:
				var b := _flung(add(Kind.SPARK, at, z, _rng.randf_range(0.45, 1.0), 1.0, &"ember", 0.0), way, 0.9, 12.0, 70.0 * p, 18.0, 80.0, 70.0, 1.6)
				b.sway = 2.0
			else:
				flame(at, z, p)
		&"frost":
			if r < 0.75:
				var b := _flung(add(Kind.SNOW, at, z, _rng.randf_range(0.7, 1.4), 1.0, &"snow", 0.55), way, 1.0, 6.0, 46.0 * p, -4.0, 26.0, 26.0, 2.4)
				b.pic = 0 if _rng.randf() < 0.86 else _rng.randi_range(1, 3)
				b.sway = 3.0
				b.lands = 4
			elif r < 0.9:
				add(Kind.TWINKLE, _about(at, 5.0), z + _rng.randf_range(-4.0, 6.0), 0.3, 1.0, &"snow", 0.2)
			else:
				_flung(add(Kind.PUFF, at, z, 0.7, 0.7 * p, &"cold", 0.4), way, 0.8, 4.0, 18.0, 0.0, 5.0, 0.0, 1.0)
		&"lightning":
			var b := _flung(add(Kind.SPARK, at, z, _rng.randf_range(0.16, 0.42), 1.4, &"volt", 0.0), way, 1.2, 40.0, 130.0 * p, 5.0, 85.0, 230.0, 2.0)
			b.lands = 1
			b.pic = 1 # (it jerks about)
			if r < 0.18:
				var to := at + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(5.0, 11.0) * p
				bolt(at, z, to, z + _rng.randf_range(-6.0, 6.0), _rng.randf_range(0.07, 0.13), 0.22)
		&"earth":
			if r < 0.5:
				var b := _flung(add(Kind.STONE, at, z, _rng.randf_range(0.6, 1.0), 1.0, &"stone", 1.0), way, 0.9, 12.0, 60.0 * p, 40.0, 110.0, 300.0)
				b.pic = _rng.randi_range(0, 4)
				b.lands = 1
			elif r < 0.75:
				var b := _flung(add(Kind.DOT, at, z, _rng.randf_range(0.4, 0.8), 1.0, &"stone", 1.0), way, 1.0, 15.0, 70.0 * p, 20.0, 90.0, 280.0)
				b.lands = 1
			else:
				_flung(add(Kind.PUFF, at, z * 0.5, 0.8, 0.8 * p, &"dust", 0.9), way, 1.0, 6.0, 26.0, 2.0, 10.0, 0.0, 1.6)
		&"holy":
			if r < 0.75:
				var b := _flung(add(Kind.DOT, at, z, _rng.randf_range(0.6, 1.2), 1.0 if r < 0.55 else 2.0, &"gold", 0.0), way, 1.2, 4.0, 34.0 * p, 8.0, 34.0, -10.0, 1.8)
				b.sway = 1.5
			else:
				add(Kind.TWINKLE, _about(at, 7.0), z + _rng.randf_range(-5.0, 7.0), 0.34, 1.0, &"gold", 0.0)
		&"dark":
			if r < 0.45:
				_flung(add(Kind.PUFF, at, z, _rng.randf_range(0.5, 0.8), 0.7 * p, &"murk", 1.0), way, 1.0, 4.0, 20.0, 3.0, 12.0, 0.0, 1.2)
			elif r < 0.75:
				var b := _flung(add(Kind.DOT, at, z, _rng.randf_range(0.4, 0.8), 1.0, &"void", 0.0), way, 1.0, 6.0, 40.0 * p, 6.0, 26.0, -8.0, 2.0)
				b.sway = 2.0
			else:
				swirl(at, z, _rng.randf_range(4.0, 8.0) * p, _rng.randf_range(7.0, 11.0), 10.0, 0.45, _rng.randf_range(4.0, 7.0), &"void")
		&"blood":
			var b := _flung(add(Kind.DROP, at, z, 1.4, 1.0 if r < 0.7 else 2.0, &"blood", 1.0), way, 0.85, 14.0, 74.0 * p, 14.0, 84.0, 290.0)
			b.lands = 2
			if r > 0.88:
				_flung(add(Kind.PUFF, at, z, 0.4, 0.6 * p, &"mist", 0.7), way, 0.5, 6.0, 22.0, 0.0, 6.0, 0.0, 1.5)
		&"nature":
			if r < 0.55:
				var b := _flung(add(Kind.LEAF, at, z, _rng.randf_range(0.8, 1.5), 1.0, &"leaf" if r < 0.42 else &"fall", 1.0), way, 1.1, 10.0, 52.0 * p, 6.0, 44.0, 34.0, 2.0)
				b.pic = 4 * _rng.randi_range(0, 1)
				b.sway = 4.0
				b.lands = 4
			else:
				var b := _flung(add(Kind.DOT, at, z, _rng.randf_range(0.6, 1.1), 1.0, &"pollen", 0.2), way, 1.2, 4.0, 30.0 * p, 5.0, 20.0, -6.0, 1.8)
				b.sway = 3.0
		&"wind":
			var w := way.rotated(_rng.randf_range(-0.25, 0.25)) if way != Vector2.ZERO else Vector2.from_angle(_rng.randf() * TAU)
			if r < 0.62:
				var b := gust(at - w * 4.0, z + _rng.randf_range(-3.0, 5.0), w * _rng.randf_range(60.0, 130.0) * p, _rng.randf_range(0.3, 0.55), _rng.randf_range(9.0, 20.0) * p)
				b.sway = _rng.randf_range(-5.0, 5.0)
				b.drag = 0.0
			elif r < 0.85:
				var b := _flung(add(Kind.DOT, at, z, _rng.randf_range(0.4, 0.8), 1.0, &"foam", 0.4), w, 0.4, 20.0, 80.0 * p, 2.0, 16.0, 0.0, 1.0)
				b.sway = 2.0
			else:
				var b := _flung(add(Kind.LEAF, at, z, 0.9, 1.0, &"leaf", 1.0), w, 0.3, 30.0, 80.0 * p, 8.0, 26.0, 20.0, 1.0)
				b.sway = 3.0
		&"bone":
			if r < 0.4:
				var b := _flung(add(Kind.BONE, at, z, _rng.randf_range(0.7, 1.1), 1.0, &"bone", 1.0), way, 0.9, 12.0, 58.0 * p, 40.0, 100.0, 290.0)
				b.pic = _rng.randi_range(0, 3) if _rng.randf() < 0.6 else _rng.randi_range(4, 6)
				b.lands = 1
			elif r < 0.75:
				var b := _flung(add(Kind.DOT, at, z, _rng.randf_range(0.4, 0.8), 1.0, &"bone", 1.0), way, 1.0, 12.0, 62.0 * p, 20.0, 80.0, 270.0)
				b.lands = 1
			else:
				_flung(add(Kind.PUFF, at, z, 0.7, 0.7 * p, &"chalk", 0.8), way, 1.0, 4.0, 20.0, 2.0, 9.0, 0.0, 1.4)
		&"poison":
			if r < 0.36:
				var b := add(Kind.BUBBLE, _about(at, 4.0), z, _rng.randf_range(0.45, 0.9), 1.0, &"venom", 0.3)
				b.vz = _rng.randf_range(8.0, 22.0)
				b.v = way * _rng.randf_range(0.0, 14.0)
				b.sway = 1.5
				b.pic = _rng.randi_range(0, 2)
			elif r < 0.7:
				var b := _flung(add(Kind.DROP, at, z, 0.9, 1.0, &"venom", 0.6), way, 0.9, 10.0, 56.0 * p, 10.0, 66.0, 260.0)
				b.lands = 4
			else:
				_flung(add(Kind.PUFF, at, z, _rng.randf_range(0.7, 1.1), 0.8 * p, &"gas", 0.55), way, 1.0, 3.0, 16.0, 4.0, 11.0, 0.0, 1.0)
		&"water":
			if r < 0.75:
				var b := _flung(add(Kind.DROP, at, z, 1.2, 1.0 if r < 0.55 else 2.0, &"water", 0.7), way, 0.85, 12.0, 70.0 * p, 22.0, 92.0, 280.0)
				b.lands = 3
			else:
				_flung(add(Kind.DOT, at, z, _rng.randf_range(0.3, 0.6), 2.0, &"foam", 0.6), way, 1.0, 8.0, 40.0 * p, 4.0, 26.0, 60.0, 1.0)
		_:
			_flung(add(Kind.SPARK, at, z, _rng.randf_range(0.15, 0.32), 1.0, &"steel", 0.0), way, 0.8, 50.0, 130.0 * p, 0.0, 60.0, 260.0, 2.0)


## One small tongue of a flame.
func flame(at: Vector2, z: float, p: float) -> Bit:
	var b := add(Kind.DISC, at, z, _rng.randf_range(0.28, 0.55) * (0.7 + 0.3 * p), _rng.randf_range(2.2, 4.6) * p, &"flame", 0.45)
	b.v = Vector2(_rng.randf_range(-5.0, 5.0), 0.0)
	b.vz = _rng.randf_range(18.0, 40.0) * (0.6 + 0.4 * p)
	b.g = -26.0
	b.sway = 2.0
	return b


## Something of it breaks loose here: a blow lands, a wave strikes.
func burst(element: StringName, at: Vector2, z: float, way: Vector2, p: float) -> void:
	for i in int(7.0 + 11.0 * p):
		_one(element, at + Vector2(_rng.randf_range(-2.0, 2.0), 0.0), maxf(z + _rng.randf_range(-3.0, 3.0), 0.0), way, p)
	match element:
		&"poison":
			if p > 0.55 and p < 1.5:
				skull(at, z + 4.0)
		&"blood":
			splat(at + way * 6.0 * p + Vector2(0, 2), 2.4, 1.0 if p > 0.6 else 0.7)
		&"dark":
			hole(at, z + 1.0, 3.0 + 2.6 * p, 0.42)
		&"water":
			ripple(at, 8.0 + 5.0 * p)
		&"holy":
			for i in 1 + int(p * 1.5):
				ray(_about(at, 6.0), 18.0 + 14.0 * p)
		&"lightning":
			for i in 2:
				var to := at + Vector2.from_angle(_rng.randf() * TAU) * 13.0 * p
				bolt(at, z, to, z * 0.4, 0.15, 0.2)
		&"wind":
			for i in 3:
				swirl(at, z + 4.0 * i - 3.0, 6.0 + 3.0 * p, 13.0, -14.0, 0.4, 12.0, &"gust", 0.35)
		&"fire":
			for i in int(3.0 + 4.0 * p):
				flame(_about(at, 4.0), z, p)
		&"nature":
			for i in 2:
				sprout(_about(at, 7.0), 1.1)


## A little of it off a blade or a rim that goes by; `p` as in _one, `many` how many (a fraction is a chance).
func puff(element: StringName, at: Vector2, z: float, way: Vector2, p: float, many: float = 1.0) -> void:
	while many > 0.0:
		if _rng.randf() < many:
			_one(element, at, z, way, p)
		many -= 1.0


func ray(at: Vector2, tall: float) -> Bit:
	return add(Kind.RAY, at, 0.0, _rng.randf_range(0.4, 0.75), tall, &"gold", 0.0)


func sprout(at: Vector2, life: float) -> Bit:
	var b := add(Kind.SPROUT, at, 0.0, life * _rng.randf_range(0.85, 1.15), 1.0, &"leaf", 1.0)
	b.pic = _rng.randi_range(0, 3)
	if b.pic == 1:
		b.tones = TONES[&"bloom"]
	return b


## It goes on at a place: `wide` px round `at`, for `seconds`, from `late` s on.
func source(element: StringName, at: Vector2, wide: float, seconds: float, p: float, late: float = 0.0) -> Source:
	var s := Source.new()
	s.element = element
	s.at = at
	s.wide = wide
	s.power = p
	s.left = seconds
	s.late = late
	sources.append(s)
	match element: # what comes up at once
		&"nature":
			for i in 1 + int(wide * 0.25):
				sprout(_about(at, wide), seconds + 0.4).t = -late
		&"dark":
			if late <= 0.0:
				hole(at, 5.0 * p, 5.0 * p, minf(seconds, 0.9))
		&"water":
			ripple(at, wide + 7.0, 0.7).t = -late
		&"poison":
			if wide > 6.0:
				skull(at, 9.0).t = -late
		&"blood":
			splat(at, seconds + 1.6).t = -late
	return s


## How many of a thing are due: `each` a second.
func _due(s: Source, what: StringName, each: float, delta: float) -> int:
	var owed: float = float(s.owed.get(what, _rng.randf())) + each * delta * smoothstep(0.0, 0.25, s.left)
	s.owed[what] = owed - floorf(owed)
	return int(owed)


func _flow(s: Source, delta: float) -> void:
	var p := s.power
	var full := 1.0 + s.wide * 0.09
	match s.element:
		&"fire":
			for i in _due(s, &"flame", 48.0 * full, delta):
				flame(_about(s.at, s.wide), 0.0, p)
			for i in _due(s, &"spark", 9.0 * full, delta):
				var b := _flung(add(Kind.SPARK, _about(s.at, s.wide), 6.0 * p, _rng.randf_range(0.6, 1.3), 1.0, &"ember", 0.0), Vector2.ZERO, 0.0, 2.0, 16.0, 24.0, 58.0, -4.0, 0.6)
				b.sway = 4.0
			for i in _due(s, &"smoke", 3.0, delta):
				add(Kind.PUFF, _about(s.at, s.wide), 14.0 * p, 1.0, 0.8, &"smoke", 0.9).vz = 14.0
		&"frost":
			for i in _due(s, &"snow", 20.0 * full, delta):
				var b := add(Kind.SNOW, _about(s.at, s.wide + 3.0), _rng.randf_range(8.0, 26.0) * p, _rng.randf_range(0.8, 1.6), 1.0, &"snow", 0.55)
				b.pic = 0 if _rng.randf() < 0.86 else _rng.randi_range(1, 3)
				b.vz = -_rng.randf_range(9.0, 20.0)
				b.v = Vector2(_rng.randf_range(-7.0, 7.0), 0.0)
				b.sway = 3.0
				b.lands = 4
			for i in _due(s, &"mist", 4.0 * full, delta):
				var b := add(Kind.PUFF, _about(s.at, s.wide), 2.0, 1.1, 1.0, &"cold", 0.4)
				b.v = Vector2(_rng.randf_range(-6.0, 6.0), 0.0)
			for i in _due(s, &"glint", 5.0 * full, delta):
				add(Kind.TWINKLE, _about(s.at, s.wide), _rng.randf_range(0.0, 14.0), 0.32, 1.0, &"snow", 0.2)
		&"lightning":
			for i in _due(s, &"arc", 11.0 * full, delta):
				var a := _about(s.at, s.wide)
				bolt(a, _rng.randf_range(8.0, 22.0) * p, _about(s.at, s.wide), 0.0, _rng.randf_range(0.08, 0.15), 0.2)
			for i in _due(s, &"spark", 22.0 * full, delta):
				_one(&"lightning", _about(s.at, s.wide), _rng.randf_range(0.0, 10.0), Vector2.ZERO, 0.6 * p)
		&"earth":
			for i in _due(s, &"stone", 12.0 * full, delta):
				var b := _flung(add(Kind.STONE, _about(s.at, s.wide), 0.0, _rng.randf_range(0.5, 0.9), 1.0, &"stone", 1.0), Vector2.ZERO, 0.0, 2.0, 18.0, 50.0, 105.0 * p, 300.0)
				b.pic = _rng.randi_range(0, 4)
				b.lands = 1
			for i in _due(s, &"dust", 7.0 * full, delta):
				_flung(add(Kind.PUFF, _about(s.at, s.wide), 1.0, 0.9, p, &"dust", 0.9), Vector2.ZERO, 0.0, 3.0, 12.0, 3.0, 12.0, 0.0, 1.0)
		&"holy":
			for i in _due(s, &"ray", 2.6 * full, delta):
				ray(_about(s.at, s.wide), _rng.randf_range(20.0, 36.0) * p)
			for i in _due(s, &"mote", 15.0 * full, delta):
				var b := add(Kind.DOT, _about(s.at, s.wide), _rng.randf_range(0.0, 8.0), _rng.randf_range(0.8, 1.5), 1.0 if _rng.randf() < 0.7 else 2.0, &"gold", 0.0)
				b.vz = _rng.randf_range(10.0, 26.0)
				b.sway = 2.5
			for i in _due(s, &"glint", 3.0 * full, delta):
				add(Kind.TWINKLE, _about(s.at, s.wide), _rng.randf_range(4.0, 22.0), 0.36, 1.0, &"gold", 0.0)
		&"dark":
			for i in _due(s, &"murk", 9.0 * full, delta):
				var b := add(Kind.PUFF, _about(s.at, s.wide), 1.0, _rng.randf_range(0.6, 1.0), p, &"murk", 1.0)
				b.vz = _rng.randf_range(4.0, 14.0)
				b.sway = 2.0
			for i in _due(s, &"thread", 8.0 * full, delta):
				swirl(s.at, _rng.randf_range(1.0, 10.0) * p, s.wide + _rng.randf_range(5.0, 12.0), _rng.randf_range(4.0, 7.0), 14.0, 0.7, _rng.randf_range(6.0, 11.0), &"void")
			for i in _due(s, &"mote", 9.0 * full, delta):
				var b := add(Kind.DOT, _about(s.at, s.wide), 0.0, _rng.randf_range(0.5, 1.0), 1.0, &"void", 0.0)
				b.vz = _rng.randf_range(12.0, 30.0)
				b.sway = 3.0
		&"blood":
			for i in _due(s, &"drop", 24.0 * full, delta):
				var b := _flung(add(Kind.DROP, _about(s.at, s.wide), 0.0, 1.3, 1.0 if _rng.randf() < 0.65 else 2.0, &"blood", 1.0), Vector2.ZERO, 0.0, 4.0, 26.0, 45.0, 105.0 * p, 290.0)
				b.lands = 2
			for i in _due(s, &"mist", 3.0 * full, delta):
				add(Kind.PUFF, _about(s.at, s.wide), 4.0, 0.6, 0.9, &"mist", 0.6).vz = 5.0
		&"nature":
			for i in _due(s, &"leaf", 7.0 * full, delta):
				var b := swirl(s.at, _rng.randf_range(1.0, 6.0), s.wide + _rng.randf_range(2.0, 7.0), _rng.randf_range(3.0, 5.5), 0.0, _rng.randf_range(0.8, 1.3), 1.0, &"leaf" if _rng.randf() < 0.75 else &"fall", 1.0)
				b.kind = Kind.LEAF
				b.vz = _rng.randf_range(8.0, 20.0)
				b.pic = 4 * _rng.randi_range(0, 1)
			for i in _due(s, &"pollen", 12.0 * full, delta):
				var b := add(Kind.DOT, _about(s.at, s.wide + 2.0), _rng.randf_range(0.0, 8.0), _rng.randf_range(0.7, 1.3), 1.0, &"pollen", 0.2)
				b.vz = _rng.randf_range(6.0, 18.0)
				b.sway = 3.5
		&"wind": # a small whirlwind: narrow at its foot, wide above
			for i in _due(s, &"line", 26.0 * full, delta):
				var up := _rng.randf()
				var b := swirl(s.at, 1.0 + 24.0 * up * p, (2.0 + s.wide * 0.6) + 8.0 * up * p, _rng.randf_range(9.0, 14.0), 0.0, _rng.randf_range(0.3, 0.55), _rng.randf_range(9.0, 17.0), &"gust", 0.35)
				b.vz = 9.0
			for i in _due(s, &"dust", 8.0 * full, delta):
				var b := swirl(s.at, _rng.randf_range(0.0, 5.0), s.wide + 4.0, 8.0, -9.0, 0.7, 2.0, &"foam", 0.5)
				b.vz = 14.0
		&"bone":
			for i in _due(s, &"bone", 11.0 * full, delta):
				var b := _flung(add(Kind.BONE, _about(s.at, s.wide), 0.0, _rng.randf_range(0.6, 1.0), 1.0, &"bone", 1.0), Vector2.ZERO, 0.0, 2.0, 18.0, 55.0, 105.0 * p, 290.0)
				b.pic = _rng.randi_range(0, 6)
				b.lands = 1
			for i in _due(s, &"dot", 10.0 * full, delta):
				var b := _flung(add(Kind.DOT, _about(s.at, s.wide), 0.0, 0.7, 1.0, &"bone", 1.0), Vector2.ZERO, 0.0, 2.0, 22.0, 30.0, 85.0, 270.0)
				b.lands = 1
			for i in _due(s, &"dust", 5.0 * full, delta):
				add(Kind.PUFF, _about(s.at, s.wide), 1.0, 0.8, p, &"chalk", 0.8).vz = 6.0
		&"poison":
			for i in _due(s, &"bubble", 8.0 * full, delta):
				var b := add(Kind.BUBBLE, _about(s.at, s.wide), 0.0, _rng.randf_range(0.5, 1.0), 1.0, &"venom", 0.3)
				b.vz = _rng.randf_range(9.0, 24.0)
				b.sway = 2.0
				b.pic = _rng.randi_range(0, 2)
			for i in _due(s, &"gas", 7.0 * full, delta):
				var b := add(Kind.PUFF, _about(s.at, s.wide), 2.0, _rng.randf_range(0.8, 1.3), p, &"gas", 0.55)
				b.vz = _rng.randf_range(5.0, 13.0)
				b.sway = 2.0
			for i in _due(s, &"dot", 6.0 * full, delta):
				var b := add(Kind.DOT, _about(s.at, s.wide), 0.0, 0.8, 1.0, &"venom", 0.1)
				b.vz = _rng.randf_range(10.0, 30.0)
		&"water":
			for i in _due(s, &"drop", 30.0 * full, delta):
				var b := _flung(add(Kind.DROP, _about(s.at, s.wide), 0.0, 1.2, 1.0 if _rng.randf() < 0.6 else 2.0, &"water", 0.7), Vector2.ZERO, 0.0, 4.0, 26.0, 45.0, 108.0 * p, 280.0)
				b.lands = 3
			for i in _due(s, &"foam", 5.0 * full, delta):
				var b := add(Kind.DOT, _about(s.at, s.wide), _rng.randf_range(0.0, 3.0), 0.5, 2.0, &"foam", 0.6)
				b.v = Vector2(_rng.randf_range(-14.0, 14.0), 0.0)
			for i in _due(s, &"ring", 1.6, delta):
				ripple(_about(s.at, s.wide), _rng.randf_range(6.0, 12.0))


## Off a sword at rest, in his hand: `at` a spot of its blade (world), `foot` the ground under him. Small, but one can tell at once what it is.
func idle(element: StringName, at: Vector2, foot: float) -> void:
	var ground := Vector2(at.x, foot)
	var z := ground.y - at.y
	var b: Bit
	match element:
		&"fire":
			b = flame(ground, z, 0.55)
			b.life = 0.36
			if _rng.randf() < 0.4:
				b = add(Kind.SPARK, ground, z, _rng.randf_range(0.5, 0.9), 0.6, &"ember", 0.0)
				b.vz = _rng.randf_range(14.0, 30.0)
				b.sway = 3.0
		&"frost":
			b = add(Kind.SNOW, ground, z, _rng.randf_range(0.8, 1.3), 1.0, &"snow", 0.55)
			b.pic = 0 if _rng.randf() < 0.8 else 1
			b.vz = -_rng.randf_range(6.0, 13.0)
			b.sway = 3.0
		&"lightning":
			b = _flung(add(Kind.SPARK, ground, z, _rng.randf_range(0.12, 0.3), 0.8, &"volt", 0.0), Vector2.ZERO, 0.0, 10.0, 46.0, -10.0, 40.0, 130.0, 1.0)
			b.pic = 1
		&"earth":
			b = add(Kind.DOT, ground, z, 0.6, 1.0, &"stone", 1.0)
			b.g = 90.0
			b.v.x = _rng.randf_range(-6.0, 6.0)
			b.lands = 4
		&"holy":
			b = add(Kind.TWINKLE if _rng.randf() < 0.35 else Kind.DOT, ground, z, 0.7, 1.0, &"gold", 0.0)
			b.vz = 0.0 if b.kind == Kind.TWINKLE else _rng.randf_range(5.0, 14.0)
			b.life = 0.36 if b.kind == Kind.TWINKLE else 0.9
			b.sway = 0.0 if b.kind == Kind.TWINKLE else 2.0
		&"dark":
			if _rng.randf() < 0.55:
				b = add(Kind.PUFF, ground, z, 0.7, 0.42, &"murk", 1.0)
				b.vz = _rng.randf_range(4.0, 10.0)
			else:
				b = add(Kind.DOT, ground, z, 0.7, 1.0, &"void", 0.0)
				b.vz = _rng.randf_range(6.0, 16.0)
				b.sway = 3.0
		&"blood":
			b = add(Kind.DROP, ground, z, 1.0, 1.0, &"blood", 1.0)
			b.g = 200.0
			b.lands = 2
			b.luck = maxf(b.luck, 0.38) # (few of them leave a mark)
		&"nature":
			if _rng.randf() < 0.3:
				b = add(Kind.LEAF, ground, z, 1.2, 1.0, &"leaf", 1.0)
				b.pic = 4
				b.vz = -_rng.randf_range(6.0, 12.0)
				b.sway = 4.0
			else:
				b = add(Kind.DOT, ground, z, 0.9, 1.0, &"pollen", 0.2)
				b.vz = _rng.randf_range(4.0, 11.0)
				b.sway = 3.0
		&"wind":
			b = swirl(ground, z, _rng.randf_range(3.0, 5.0), _rng.randf_range(8.0, 12.0) * (1.0 if _rng.randf() < 0.5 else -1.0), -3.0, 0.5, _rng.randf_range(5.0, 9.0), &"gust", 0.35)
		&"bone":
			b = add(Kind.DOT, ground, z, 0.8, 1.0, &"bone", 1.0)
			b.g = 50.0
			b.v.x = _rng.randf_range(-5.0, 5.0)
			b.lands = 4
		&"poison":
			if _rng.randf() < 0.45:
				b = add(Kind.BUBBLE, ground, z, 0.6, 1.0, &"venom", 0.3)
				b.vz = _rng.randf_range(4.0, 11.0)
				b.pic = 0
			else:
				b = add(Kind.DROP, ground, z, 0.9, 1.0, &"venom", 0.6)
				b.g = 170.0
				b.lands = 4
		&"water":
			b = add(Kind.DROP, ground, z, 1.0, 1.0, &"water", 0.7)
			b.g = 190.0
			b.v.x = _rng.randf_range(-6.0, 6.0)
			b.lands = 3
			b.luck = maxf(b.luck, 0.3)


# ---------------------------------------------------------------- drawing

func _tone(b: Bit, k: float) -> Color:
	var f := k * (b.tones.size() - 1)
	var i := mini(int(f), b.tones.size() - 2)
	return (b.tones[i] as Color).lerp(b.tones[i + 1], f - i)


## As the shader wants it: colors already weighed by how much is there, alpha = how much of what is behind they cover.
func _ink(b: Bit, c: Color, a: float = 1.0) -> Color:
	var much := c.a * a
	var lit := much * lerpf(1.0, 0.5, _night * b.cover)
	return Color(c.r * lit, c.g * lit, c.b * lit, much * b.cover)


func _px(on: Row, at: Vector2, wide: float, tall: float, c: Color) -> void:
	on.draw_texture_rect_region(SHEET, Rect2(at, Vector2(wide, tall)), WHITE, c)


func _pic(on: Row, at: Vector2, from: Rect2, c: Color, size: float = 1.0) -> void:
	on.draw_texture_rect_region(SHEET, Rect2(at - from.size * size / 2.0, from.size * size), from, c)


func _paint(on: Row, b: Bit) -> void:
	var k := b.t / b.life
	var at := b.at - on.position - Vector2(0, b.z)
	if b.sway != 0.0 and b.kind != Kind.GUST:
		at.x += sin(b.t * (3.0 + 2.5 * b.luck) + b.luck * 6.28) * b.sway * minf(b.t * 3.0, 1.0)
	var c := _tone(b, k)
	match b.kind:
		Kind.DOT:
			_px(on, at, b.size if k < 0.6 else 1.0, b.size if k < 0.6 else 1.0, _ink(b, c))
		Kind.SPARK: # a bright head, a short tail where it came from
			var v := Vector2(b.v.x, b.v.y - b.vz)
			if b.pic == 1 and v != Vector2.ZERO: # (the storm's jerk from side to side)
				at += v.orthogonal().normalized() * (absf(fposmod(b.t * 21.0 + b.luck * 2.0, 2.0) - 1.0) * 4.0 - 2.0)
			var n := clampi(int(v.length() * 0.05 * b.size), 1, 5)
			var step := v.normalized()
			var dies := 1.0 if k < 0.6 else 0.55 + 0.45 * sin(b.t * 40.0 + b.luck * 9.0) # (an ember glows up once more before it is gone)
			for i in range(n, 0, -1):
				_px(on, at - step * i, 1.0, 1.0, _ink(b, _tone(b, minf(k + 0.14 * i, 1.0)), 0.75 * dies * (1.0 - float(i) / (n + 1))))
			if k < 0.45: # a little light round it
				_px(on, at + Vector2(-1, 0), 3.0, 1.0, _ink(b, c, 0.28))
				_px(on, at + Vector2(0, -1), 1.0, 3.0, _ink(b, c, 0.28))
			_px(on, at, 1.0, 1.0, _ink(b, c, dies))
		Kind.DISC:
			var s := clampi(roundi(b.size * (1.0 - 0.8 * k)), 1, 8)
			_pic(on, at, Rect2(8 * (s - 1), 0, s, s), _ink(b, c, 0.92))
		Kind.PUFF:
			_pic(on, at, Rect2(16 * (int(b.luck * 12.0) % 12), 8, 16, 16), _ink(b, c), b.size * (0.7 + 0.55 * k))
		Kind.SNOW:
			if b.pic == 0:
				_px(on, at, 1.0, 1.0, _ink(b, c))
			else:
				var w := 5.0 if b.pic == 1 else 7.0
				_pic(on, at, Rect2(8 * (b.pic - 1), 24, w, w), _ink(b, c, 0.95))
		Kind.TWINKLE: # a star that opens and shuts
			var f := 2 - mini(int(absf(k - 0.45) * 6.0), 2)
			var w := 3.0 + 2.0 * f
			_pic(on, at, Rect2(24 + 8 * f, 24, w, w), _ink(b, (b.tones[1] as Color), 1.0 - 0.3 * absf(k - 0.45)))
		Kind.BUBBLE:
			var end := k > 0.86
			var p := mini(b.pic, 1) if end else (mini(b.pic, int(k * 5.0)))
			var from: Rect2 = [Rect2(48, 24, 3, 3), Rect2(56, 24, 4, 4), Rect2(64, 24, 6, 6)][p] if not end else [Rect2(72, 24, 6, 6), Rect2(80, 24, 7, 7)][p]
			_pic(on, at, from, _ink(b, _tone(b, k * 0.6)))
		Kind.LEAF:
			var f := (b.pic + int(b.t * (6.0 + 5.0 * b.luck) + b.luck * 4.0) % 4) if (b.z > 0.3 or b.spin != 0.0) else b.pic + 1
			_pic(on, at, Rect2(8 * f, 32, 8, 8), _ink(b, c))
		Kind.BONE:
			var f := b.pic
			if f < 4:
				f = (b.pic + int(b.t * 13.0)) % 4 if b.vz != 0.0 else 1
			_pic(on, at, Rect2(8 * f, 40, 8, 8), _ink(b, c))
		Kind.STONE:
			_pic(on, at, Rect2(8 * (7 + b.pic), 40, 8, 8), _ink(b, c))
		Kind.SKULL: # out of the gas, it opens its mouth, and is gas again
			var f := 3 if k < 0.14 or k > 0.8 else (0 if k < 0.34 else (1 if k < 0.42 or k > 0.7 else 2))
			_pic(on, at + Vector2(0, -2), Rect2(16 * f, 48, 16, 16), _ink(b, c), b.size)
		Kind.SPLAT:
			var f := mini(int(b.t / 0.045), 3) if k < 0.6 else 4
			_pic(on, at, Rect2(24 * f, 64 + 16 * b.pic, 24, 16), _ink(b, c, 0.9), b.size)
		Kind.SPROUT:
			var f := mini(int(b.t / 0.05), 5) if k < 0.8 else maxi(5 - int((k - 0.8) * 25.0), 0)
			on.draw_texture_rect_region(SHEET, Rect2(at - Vector2(6, 15), Vector2(12, 16)), Rect2(120 + 12 * f, 64 + 16 * b.pic, 12, 16), _ink(b, c.darkened(0.12 * b.luck)))
		Kind.RAY: # a shaft of light: wide and faint, thin and bright within it
			var a := sin(minf(k * 1.5, 1.0) * PI * 0.5) * (1.0 - smoothstep(0.35, 1.0, k))
			var wide := 1.0 + 2.0 * (1.0 if b.luck > 0.5 else 0.0)
			for i in 8:
				var h := b.size / 8.0
				var up := 1.0 - i / 8.0
				_px(on, at + Vector2(-wide - 1.0, -h * (i + 1)), wide * 2.0 + 3.0, h, _ink(b, TONES[&"gold"][2], 0.16 * a * up))
				_px(on, at + Vector2(-wide * 0.5 + 0.5, -h * (i + 1)), wide, h, _ink(b, TONES[&"gold"][1], 0.45 * a * up))
		Kind.BOLT:
			var a := (1.0 - k) * 0.4 + 0.6
			for ring in 2:
				for i in range(1, b.way.size()):
					var p := b.way[i - 1] - on.position
					var q := b.way[i] - on.position
					var n := maxi(int(maxf(absf(q.x - p.x), absf(q.y - p.y))), 1)
					for j in n:
						var o := p.lerp(q, float(j) / n)
						if ring == 0:
							_px(on, o - Vector2.ONE, 3.0, 3.0, _ink(b, TONES[&"volt"][2], 0.16 * a))
						else:
							_px(on, o, 1.0, 1.0, _ink(b, TONES[&"volt"][0 if i % 3 else 1], a))
		Kind.GUST:
			var n := int(b.size)
			for i in n:
				var o: Vector2
				if b.spin != 0.0:
					var w := b.angle - signf(b.spin) * i / maxf(b.far, 2.0)
					var f := b.far + b.close * absf(b.angle - w) / absf(b.spin)
					o = b.mid + Vector2(cos(w), sin(w) * 0.55) * f
				else:
					var t := b.t - i / maxf(b.v.length(), 1.0)
					o = b.mid + b.v * t + b.v.orthogonal().normalized() * sin(t * 7.0 + b.luck * 6.0) * b.sway
				var a := minf(float(i) / 2.0 + 0.35, 1.0) * (1.0 - float(i) / n)
				_px(on, o - on.position - Vector2(0, b.z), 1.0, 1.0, _ink(b, c, a))
		Kind.RIPPLE:
			var r := b.size * (1.0 - pow(1.0 - k, 2.0))
			_ring(on, at, r, _ink(b, c))
			if b.size > 7.0 and k > 0.18:
				_ring(on, at, r * 0.62, _ink(b, c, 0.55))
		Kind.VOID:
			var s := b.size * sin(PI * pow(k, 0.6))
			for j in range(-int(s), int(s) + 1):
				var half := sqrt(maxf(s * s - j * j, 0.0))
				_px(on, at + Vector2(-half - 1.0, j), half * 2.0 + 2.0, 1.0, _ink(b, Color(0.5, 0.28, 0.95), 0.9))
			for j in range(-int(s), int(s) + 1):
				var half := sqrt(maxf(s * s - j * j, 0.0)) - 0.6
				if half > 0.0:
					_px(on, at + Vector2(-half, j), half * 2.0, 1.0, _ink(b, Color(0.03, 0.01, 0.06), 1.0))
			if s > 1.5: # the light bent round it
				_px(on, at + Vector2(-s * 0.55, -s - 1.0), s * 1.1, 1.0, _ink(b, Color("efe2ff"), 0.9))
		Kind.DROP:
			var v := Vector2(b.v.x, b.v.y - b.vz)
			if v.length() > 45.0:
				_px(on, at - v.normalized() * 1.2, 1.0, 1.0, _ink(b, _tone(b, minf(k + 0.45, 1.0)), 0.8))
			if v.length() > 80.0:
				_px(on, at - v.normalized() * 2.4, 1.0, 1.0, _ink(b, _tone(b, minf(k + 0.6, 1.0)), 0.5))
			_px(on, at, b.size, b.size, _ink(b, c))
			if b.size > 1.0:
				_px(on, at, 1.0, 1.0, _ink(b, (b.tones[0] as Color).lightened(0.4)))


func _ring(on: Row, at: Vector2, r: float, c: Color) -> void:
	var n := maxi(int(r * 5.0), 6)
	var last := Vector2.INF
	for i in n:
		var w := TAU * i / n
		var p := (Vector2(cos(w) * r, sin(w) * r * 0.55)).round()
		if p != last:
			last = p
			_px(on, at + p, 1.0, 1.0, c)
