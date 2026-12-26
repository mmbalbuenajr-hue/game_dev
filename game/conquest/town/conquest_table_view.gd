class_name ConquestTableView
extends Node2D
## The little figures on a table in the town, as the match there really stands: they are put down one by one, walk, strike, shoot,
## fall (ConquestTableGame). The board's field is 40 x 20 px; its rows run from left to right, since the two sit left and right.

const FIELD := Vector2(-20, -31) ## the field's corner, from the table's foot
const STEP := Vector2(5.0, 2.15)
const MINI := Vector2(20, 13)
const ART := "res://assets/art/conquest/%s_mini.png"
const MINE := Color("6fa8d8")
const THEIRS := Color("d4604a")

var g: ConquestTableGame
var _at: Dictionary = {} # unit id -> where it is drawn
var _hit: Dictionary = {} # unit id -> s its blow still shows
var _marks: Array[Dictionary] = [] # {"kind", "at", "to", "t", "for", "color"}
var _art: Dictionary = {}
var _left: float = 0.0
var _sound_left: float = 0.0


func _ready() -> void:
	name = "ConquestTableView"
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	g.ticked.connect(_on_ticked)


static func spot(c: Vector2i) -> Vector2:
	return FIELD + Vector2((7 - c.y) * STEP.x + 2.5, (c.x + 0.5 * (c.y & 1)) * STEP.y + 2.0)


func _on_ticked(what: Array[Array]) -> void:
	for e in what:
		match String(e[0]):
			"strike":
				_hit[e[1]] = 0.22
				_tap(&"tool_clink", -34.0)
			"shot":
				var from: Vector2 = _at.get(e[1], Vector2.ZERO)
				_marks.append({"kind": "shot", "at": from, "to": spot(e[3]), "t": 0.0, "for": maxf(int(e[5]) / 15.0, 0.15), "color": Color("f4e6c0") if not e[6] else Color("ffb050")})
			"use":
				_marks.append({"kind": "glow", "at": _at.get(e[1], Vector2.ZERO), "to": Vector2.ZERO, "t": 0.0, "for": 0.5, "color": Color("ffe08a")})
			"heal":
				_marks.append({"kind": "glow", "at": _at.get(e[1], Vector2.ZERO), "to": Vector2.ZERO, "t": 0.0, "for": 0.4, "color": Color("9be07a")})
			"fall":
				_tap(&"trunk_knock", -30.0)


func _tap(id: StringName, db: float) -> void:
	if _sound_left > 0.0:
		return
	_sound_left = 0.35
	var p := AudioStreamPlayer2D.new()
	p.stream = load("res://assets/audio/sfx/%s.tres" % id)
	p.bus = &"SFX"
	p.volume_db = db + 6.0
	p.max_distance = 180.0
	p.pitch_scale = 1.6
	p.finished.connect(p.queue_free)
	add_child(p)
	p.play()


func _process(delta: float) -> void:
	_sound_left -= delta
	for id: int in _hit.keys():
		_hit[id] -= delta
		if _hit[id] <= 0.0:
			_hit.erase(id)
	for i in range(_marks.size() - 1, -1, -1):
		_marks[i]["t"] += delta
		if _marks[i]["t"] >= _marks[i]["for"]:
			_marks.remove_at(i)
	if g.game and g.game.fight:
		for u in g.game.fight.units:
			var to := spot(u.cell)
			_at[u.id] = (_at.get(u.id, to) as Vector2).move_toward(to, delta * 14.0)
	_left -= delta
	if _left <= 0.0: # (ten pictures a second are enough for something so small)
		_left = 0.1
		queue_redraw()


func _draw() -> void:
	if g.game == null:
		return
	if g.game.fight == null: # they set up: one after the other
		for side in 2:
			var a: ConquestArmy = g.armies[side]
			var n := ceili(a.units.size() * clampf(g.t / (ConquestTableGame.SETUP - 2.0), 0.0, 1.0))
			for i in n:
				_figure(a.units[i]["id"], side, spot(ConquestDeployment.on_board(a.units[i]["cell"], side, g.game.rules)), false, 1.0)
		return
	var units := g.game.fight.units.duplicate()
	units.sort_custom(func(a: ConquestUnit, b: ConquestUnit) -> bool: return (_at.get(a.id, Vector2.ZERO) as Vector2).y < (_at.get(b.id, Vector2.ZERO) as Vector2).y)
	for u: ConquestUnit in units:
		var at: Vector2 = _at.get(u.id, spot(u.cell))
		if u.alive:
			_figure(u.data.id, u.side, at, _hit.has(u.id), 1.0)
		else: # it lies where it fell
			draw_rect(Rect2(at.round() + Vector2(-2, -1), Vector2(5, 2)), Color(MINE if u.side == 0 else THEIRS, 0.35).darkened(0.35))
	for m in _marks:
		var k: float = m["t"] / m["for"]
		if m["kind"] == "shot":
			var at: Vector2 = (m["at"] as Vector2).lerp(m["to"], k) - Vector2(0, 4.0 + sin(k * PI) * 3.0)
			draw_rect(Rect2(at.round(), Vector2(2, 1)), m["color"])
		else:
			for i in 4:
				var w := i * PI / 2.0 + k * 2.0
				draw_rect(Rect2(((m["at"] as Vector2) + Vector2(cos(w) * 4.0, sin(w) * 2.0 - 3.0 - k * 3.0)).round(), Vector2.ONE), Color(m["color"], 1.0 - k))


func _figure(id: StringName, side: int, at: Vector2, striking: bool, a: float) -> void:
	if not _art.has(id):
		_art[id] = load(ART % id)
	at = at.round()
	draw_rect(Rect2(at + Vector2(-2, 0), Vector2(5, 1)), MINE if side == 0 else THEIRS)
	draw_set_transform(at, 0.0, Vector2(1.0 if side == 0 else -1.0, 1.0))
	draw_texture_rect_region(_art[id], Rect2(Vector2(-9, -11), MINI), Rect2(Vector2(MINI.x if striking else 0.0, 0), MINI), Color(1, 1, 1, a))
	draw_set_transform(Vector2.ZERO)
