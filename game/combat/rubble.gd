class_name Rubble
extends Node2D
## Stones and clods thrown up by a blow, as real solids: each has its own broken shape, turns in the air, is lit side by side
## (by the day from the upper left, and by `lamp`, a light where the blow fell), casts a shadow, falls, bounces and comes to
## rest. Rubble.burst(parent, at, how many, how strong). The ground is seen from above at a slant (SQUASH).

const SQUASH := 0.6
const FALL := 330.0
const EARTH: Array[Color] = [Color("6e5a45"), Color("82705a"), Color("77787a"), Color("5a4837"), Color("8b8478")]
const DAY := Vector3(-0.45, -0.35, 0.82)

var lamp: float = 0.0 ## how strong the light at the middle is just now
var lamp_color := Color("b0a6ff")
var rest: float = 1.6 ## s they lie there
var _stones: Array[Dictionary] = []
var _t: float = 0.0
var _under := Node2D.new() # shadows, and whatever lies still
var _rng := RandomNumberGenerator.new()

static var _faces: Array[PackedInt32Array] = []
static var _corners: PackedVector3Array = PackedVector3Array()


static func burst(parent: Node, at: Vector2, count: int, force: float = 1.0, spread: float = 1.0, tone: Color = Color(0, 0, 0, 0)) -> Rubble: # `tone`: stones of that color (ice, cinders)
	var r := Rubble.new()
	r._throw(count, force, spread)
	if tone.a > 0.0:
		for s in r._stones:
			s["color"] = tone * r._rng.randf_range(0.75, 1.1)
	parent.add_child(r)
	r.global_position = at
	return r


## The solid all of them come from: twenty faces.
static func _solid() -> void:
	if not _faces.is_empty():
		return
	var g := (1.0 + sqrt(5.0)) / 2.0
	for p: Vector3 in [Vector3(-1, g, 0), Vector3(1, g, 0), Vector3(-1, -g, 0), Vector3(1, -g, 0), Vector3(0, -1, g), Vector3(0, 1, g), Vector3(0, -1, -g), Vector3(0, 1, -g), Vector3(g, 0, -1), Vector3(g, 0, 1), Vector3(-g, 0, -1), Vector3(-g, 0, 1)]:
		_corners.append(p.normalized())
	for f: Array in [[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11], [1, 5, 9], [5, 11, 4], [11, 10, 2], [10, 7, 6], [7, 1, 8], [3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9], [4, 9, 5], [2, 4, 11], [6, 2, 10], [8, 6, 7], [9, 8, 1]]:
		_faces.append(PackedInt32Array(f))


func _throw(count: int, force: float, spread: float) -> void:
	_solid()
	_rng.randomize()
	for i in count:
		var w := _rng.randf() * TAU
		var size := lerpf(0.8, 5.0, pow(_rng.randf(), 2.1)) * lerpf(0.85, 1.1, force)
		var shape := PackedVector3Array()
		var long := Vector3(_rng.randf_range(0.7, 1.25), _rng.randf_range(0.65, 1.0), _rng.randf_range(0.6, 1.0))
		for c in _corners:
			shape.append(c * long * _rng.randf_range(0.78, 1.12) * size)
		var fast := _rng.randf_range(18.0, 74.0) * force * spread * lerpf(1.2, 0.75, size / 5.5)
		_stones.append({"shape": shape, "size": size, "p": Vector2.from_angle(w) * _rng.randf_range(1.0, 8.0), "v": Vector2.from_angle(w) * fast, "z": 0.0,
			"vz": _rng.randf_range(48.0, 142.0) * force * lerpf(1.1, 0.85, size / 5.5), "turn": Basis.from_euler(Vector3(_rng.randf() * TAU, _rng.randf() * TAU, 0)),
			"axis": Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), _rng.randf_range(-1, 1)).normalized(), "spin": _rng.randf_range(5.0, 17.0),
			"color": EARTH[_rng.randi() % EARTH.size()], "still": false})


func _ready() -> void:
	z_index = 3 # (before the dust)
	var low := get_tree().get_first_node_in_group(&"farm_land") as Node
	var ground := low.get_parent() if low and low.get_parent() else get_parent()
	ground.add_child(_under)
	if low and low.get_parent():
		ground.move_child(_under, low.get_index() + 1)
	_under.draw.connect(_draw_under)


func _exit_tree() -> void:
	_under.queue_free()


func _process(delta: float) -> void:
	_t += delta
	_under.global_position = global_position
	var moving := false
	for s in _stones:
		if s["still"]:
			continue
		moving = true
		s["vz"] -= FALL * delta
		s["z"] += s["vz"] * delta
		s["p"] += s["v"] * delta
		s["turn"] = ((s["turn"] as Basis) * Basis(s["axis"], float(s["spin"]) * delta)).orthonormalized()
		if s["z"] <= 0.0:
			s["z"] = 0.0
			if absf(s["vz"]) > 34.0: # it leaps again, lower
				s["vz"] = -float(s["vz"]) * 0.32
				s["v"] *= 0.5
				s["spin"] = float(s["spin"]) * 0.55
			else: # it rolls to a stop
				s["vz"] = 0.0
				s["v"] = (s["v"] as Vector2).move_toward(Vector2.ZERO, 150.0 * delta)
				s["spin"] = move_toward(float(s["spin"]), 0.0, 26.0 * delta)
				s["still"] = (s["v"] as Vector2).length() < 1.0
	if _t > rest + 2.2:
		queue_free()
	if moving or lamp > 0.0 or _t > rest:
		queue_redraw()
		_under.queue_redraw()


func _left() -> float:
	return clampf((rest + 2.0 - _t) / 0.9, 0.0, 1.0)


func _draw_under() -> void:
	var a := _left()
	for s in _stones:
		var at := _ground(s["p"])
		var size: float = s["size"]
		var high: float = s["z"]
		var wide := size * (1.25 + high * 0.012)
		_under.draw_set_transform(at + Vector2(high * 0.16, high * 0.05 + size * 0.35), 0.0, Vector2(1.0, 0.55))
		_under.draw_circle(Vector2.ZERO, wide, Color(0.02, 0.015, 0.02, 0.42 * a / (1.0 + high * 0.03)))
	_under.draw_set_transform(Vector2.ZERO)
	for s in _stones:
		if float(s["z"]) < 1.5:
			_stone(_under, s, a)


func _draw() -> void:
	var a := _left()
	for s in _stones:
		if float(s["z"]) >= 1.5:
			_stone(self, s, a)


func _ground(p: Vector2) -> Vector2:
	return Vector2(p.x, p.y * SQUASH)


func _stone(on: Node2D, s: Dictionary, a: float) -> void:
	var turn: Basis = s["turn"]
	var p: Vector2 = s["p"]
	var z: float = s["z"]
	var size: float = s["size"]
	var at := _ground(p) - Vector2(0, z + size * 0.5)
	var color: Color = s["color"]
	var shape: PackedVector3Array = s["shape"]
	var now := PackedVector3Array()
	for c in shape:
		now.append(turn * c)
	var home := Vector3(-p.x, -p.y, 9.0 - z).normalized() # toward the light at the middle
	var near := lamp / (1.0 + (p.length() + z) * 0.025)
	var points := PackedVector2Array() # (all its faces in one go: each drawn by itself took half a millisecond for a burst)
	var colors := PackedColorArray()
	for f in _faces:
		var v0 := now[f[0]]
		var v1 := now[f[1]]
		var v2 := now[f[2]]
		# x right, y toward us, z up; seen at a slant from the front and above
		var n := (v1 - v0).cross(v2 - v0).normalized()
		if n.dot(v0 + v1 + v2) < 0.0:
			n = -n
		if n.dot(Vector3(0, 0.8, 0.6)) <= 0.02: # turned away
			continue
		var q0 := at + Vector2(v0.x, v0.y * SQUASH - v0.z * 0.8)
		var q1 := at + Vector2(v1.x, v1.y * SQUASH - v1.z * 0.8)
		var q2 := at + Vector2(v2.x, v2.y * SQUASH - v2.z * 0.8)
		if absf((q1 - q0).cross(q2 - q0)) < 0.02:
			continue
		var c := color * (0.58 + 0.72 * maxf(n.dot(DAY), 0.0)) + lamp_color * maxf(n.dot(home), 0.0) * near
		c.a = a
		points.append(q0)
		points.append(q1)
		points.append(q2)
		for i in 3:
			colors.append(c)
	if points.size() > 0:
		var order := PackedInt32Array(range(points.size()))
		RenderingServer.canvas_item_add_triangle_array(on.get_canvas_item(), order, points, colors)
