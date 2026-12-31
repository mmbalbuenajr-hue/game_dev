class_name DuelRing
extends Node2D
## The ring of a duel (KnightDuels): a line of lime strewn on the ground, uneven as a hand strews it, and short stakes with the two hunters' cloths. Flat on the ground.

var _a: Color
var _b: Color
var _grown: float = 0.0
var _going: bool = false
var _specks: Array[Array] = [] ## [angle, place, size, how bright]


static func lay(p: Player, at: Vector2, a: Color, b: Color) -> DuelRing:
	var r := DuelRing.new()
	r.name = "DuelRing"
	r.position = at
	r._a = a
	r._b = b
	var entities := p.get_parent()
	entities.get_parent().add_child(r)
	entities.get_parent().move_child(r, entities.get_index())
	return r


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(position)
	var many := 900
	for i in many:
		var a := TAU * i / many
		var wave := sin(a * 5.0 + 1.0) * 2.0 + sin(a * 11.0) * 1.2
		if rng.randf() < 0.24 + 0.2 * sin(a * 17.0):
			continue
		_specks.append([a, (Vector2.from_angle(a) * (KnightDuels.RING + wave + rng.randf_range(-1.6, 1.6))).round(), 2.0 if rng.randf() < 0.35 else 1.0, rng.randf_range(0.35, 0.8)])


func go() -> void:
	_going = true


func _process(delta: float) -> void:
	_grown += delta
	if _going:
		modulate.a -= delta * 0.8
		if modulate.a <= 0.0:
			queue_free()
	if _grown < 1.6 or fmod(_grown, 0.12) < delta:
		queue_redraw()


func _draw() -> void:
	var far := clampf(_grown / 1.3, 0.0, 1.0) * TAU
	for s: Array in _specks:
		if s[0] <= far:
			draw_rect(Rect2(s[1], Vector2(s[2], 1.0)), Color(0.93, 0.9, 0.82, s[3]))
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		if a > far:
			continue
		var at := (Vector2.from_angle(a) * (KnightDuels.RING + 5.0)).round()
		var c := _a if i % 2 == 0 else _b
		draw_rect(Rect2(at + Vector2(-2, 0), Vector2(7, 2)), Color(0, 0, 0, 0.25))
		draw_rect(Rect2(at + Vector2(-1, -15), Vector2(3, 16)), Color("1c130d"))
		draw_rect(Rect2(at + Vector2(0, -14), Vector2(1, 14)), Color("7a5a3a"))
		for x in 7:
			var y := roundf(sin(_grown * 4.0 + x * 0.8 + i) * 0.35 * x * 0.5)
			var high := 6.0 - x * 0.7
			draw_rect(Rect2(at + Vector2(2 + x, -14 + y), Vector2(1, high)), c.darkened(0.25 + 0.05 * (x % 3)))
			draw_rect(Rect2(at + Vector2(2 + x, -14 + y), Vector2(1, 1)), c.darkened(0.05))
