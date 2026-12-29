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
const INKS: Array[Color] = [MINE, THEIRS, Color("6fb35c"), Color("d9b04a")] ## by seat, when more than two play

var g: ConquestTableGame
var field := Rect2(FIELD, Vector2(40, 20)) ## where the board lies on this table (DuelStage has a larger one)
var mine: int = -1 ## the seat of whoever looks on, if he plays: his army is blue, as on his board's screen
var _at: Dictionary = {} # unit id -> where it is drawn
var _hit: Dictionary = {} # unit id -> s its blow still shows
var _marks: Array[Dictionary] = [] # {"kind", "at", "to", "t", "for", "color"}
var _ground: Dictionary = {} # changed ground: its number -> [colour, [spots], s left]
var _dark: float = 0.0
var _art: Dictionary = {}
var _cloth: Dictionary = {}
var _left: float = 0.0
var _sound_left: float = 0.0


const GROUND := {"web": Color("d8d4ca"), "roots": Color("845c3a"), "thorns": Color("845c3a"), "trap": Color("a8b4c0"), "fire": Color("f08838"), "frost": Color("a8dcf0"), "winter": Color("d0f0fc"), "mire": Color("54402e"), "hush": Color("8c8480"), "stones": Color("7ed4b0"), "shelter": Color("80a646"), "wall": Color("b8c8d4"),
	"fortress": Color("f8ce68"), "grove": Color("5c9040"), "flag": Color("d04438"), "banner": Color("d04438"), "ash": Color("3a3440"),
	"mud": Color("644a30"), "bones": Color("e8e2d2"), "pikes": Color("b8c8d4"), "hedge": Color("3c6a34"), "pillar": Color("a09a90"), "acid": Color("86a030"), "cloud": Color("e0a840"), "spores": Color("c04838"), "rune": Color("7ed4b0"), "seal": Color("7ed4b0"),
	"sanctuary": Color("f0e0a0"), "defiance": Color("5080c0"), "charge": Color("54402e"), "briar": Color("5c7a34"), "formation": Color("f8ce68"), "tremor": Color("4a3020"), "wyrmroots": Color("845c3a")}
const LOOKS := {&"fire": Color("f89834"), &"frost": Color("c8ecf8"), &"bolt": Color("fff4a0"), &"roots": Color("9a6c42"), &"soul": Color("8ce0b8"), &"night": Color("7a4a96"), &"ash": Color("9a948e"), &"venom": Color("96b636"), &"holy": Color("fff0b0"), &"heal": Color("9be07a"), &"blood": Color("d04438"), &"crack": Color("bea078"),
	&"dragon": Color("8ce0b8"), &"rupture": Color("6a3f82"), &"spores": Color("c0dc70"), &"acid": Color("96b636"), &"palm": Color("f89834"), &"rune": Color("7ed4b0"), &"relic": Color("7ed4b0"), &"seal": Color("7ed4b0"), &"hedge": Color("5c9040"), &"mirror": Color("b0e0f4"),
	&"wail": Color("b0a0d8"), &"briar": Color("80a646"), &"stones": Color("a8a298"), &"wyrm": Color("8a5a36"), &"gather": Color("f0ead8"), &"burden": Color("d04438"), &"standard": Color("5080c0")}


func _ready() -> void:
	name = "ConquestTableView"
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	g.ticked.connect(_on_ticked)


## Where a tile of the board lies on the table.
func spot(c: Vector2i) -> Vector2:
	if field.size.x > 40.0 and not g.game.rules.is_big(): # large enough that each stands on his own hexagon
		return field.position + Vector2((7.5 - c.y) / 8.0, (c.x + 0.75 + 0.5 * (c.y & 1)) / 8.5) * field.size
	return field.position + (_spot(c) - FIELD) * field.size / Vector2(40, 20)


func _spot(c: Vector2i) -> Vector2:
	var by := g.game.rules
	if by.is_big():
		var far := FIELD + Vector2(2, 2)
		if by.sides() == 2: # they sit left and right
			return far + Vector2((by.board.y - 1 - c.y) * 3.2, (c.x + 0.5 * (c.y & 1)) * 1.33)
		return far + Vector2((c.x + 0.5 * (c.y & 1)) * 2.9, c.y * 1.55)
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
				var u := g.game.fight.units[e[1]]
				var great := u.data.rarity >= FigurineData.Rarity.EPIC
				var c: Color = LOOKS.get(u.ability.look, Color("ffe08a"))
				_marks.append({"kind": "burst" if great else "glow", "at": _at.get(e[1], Vector2.ZERO), "to": Vector2.ZERO, "t": 0.0, "for": 0.9 if great else 0.5, "color": c})
				if e[3] != Vector2i(-1, -1) and great:
					_marks.append({"kind": "burst", "at": spot(e[3]), "to": Vector2.ZERO, "t": -0.15, "for": 0.8, "color": c})
				if u.ability.look == &"night":
					_dark = 4.0
				if great:
					_tap(&"shield_slam", -36.0)
			"zone":
				var spots: Array[Vector2] = []
				for y in g.game.rules.board.y:
					for x in g.game.rules.board.x:
						if ConquestHex.gap(Vector2i(x, y), e[4]) <= int(e[5]):
							spots.append(spot(Vector2i(x, y)))
				_ground[e[1]] = [GROUND.get(e[2], Color.WHITE), spots, int(e[6]) / 15.0, e[2]]
			"gone":
				_ground.erase(e[1])
			"spark":
				_marks.append({"kind": "bolt", "at": _at.get(e[1], Vector2.ZERO), "to": _at.get(e[2], Vector2.ZERO), "t": 0.0, "for": 0.25, "color": Color("fff4a0")})
			"soul":
				_marks.append({"kind": "shot", "at": _at.get(e[1], Vector2.ZERO), "to": _at.get(e[2], Vector2.ZERO), "t": 0.0, "for": 0.6, "color": Color("8ce0b8")})
			"line":
				_marks.append({"kind": "bolt", "at": _at.get(e[1], Vector2.ZERO), "to": spot(e[2]), "t": 0.0, "for": 0.4, "color": LOOKS.get(g.game.fight.units[e[1]].ability.look, Color("f0f0e8"))})
			"guarded":
				_marks.append({"kind": "glow", "at": _at.get(e[2], Vector2.ZERO), "to": Vector2.ZERO, "t": 0.0, "for": 0.4, "color": Color("cfe4f4")})
			"push", "leap":
				_marks.append({"kind": "glow", "at": _at.get(e[1], Vector2.ZERO), "to": Vector2.ZERO, "t": 0.0, "for": 0.35, "color": Color("bea078")})
			"rise", "undying":
				_marks.append({"kind": "burst", "at": _at.get(e[1], Vector2.ZERO), "to": Vector2.ZERO, "t": 0.0, "for": 0.7, "color": Color("8ce0b8")})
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
	_dark = maxf(_dark - delta, 0.0)
	for id: int in _ground.keys():
		_ground[id][2] -= delta
		if float(_ground[id][2]) <= 0.0:
			_ground.erase(id)
	if g.game and g.game.fight:
		for u in g.game.fight.units:
			var to := spot(u.cell)
			_at[u.id] = (_at.get(u.id, to) as Vector2).move_toward(to, delta * 14.0 * field.size.x / 40.0)
	_left -= delta
	if _left <= 0.0: # (ten pictures a second are enough for something so small)
		_left = 0.1
		queue_redraw()


func _draw() -> void:
	if g.game == null:
		return
	if g.game.fight == null: # they set up: one after the other
		for side in g.game.names.size():
			var a: ConquestArmy = g.armies[side]
			var n := ceili(a.units.size() * clampf(g.t / (ConquestTableGame.SETUP - 2.0), 0.0, 1.0))
			for i in n:
				_figure(a.units[i]["id"], side, spot(ConquestDeployment.on_board(a.units[i]["cell"], side, g.game.rules)), false, 1.0)
		return
	for id: int in _ground: # webs, fires, groves: a few points on each tile
		var c: Color = _ground[id][0]
		var spots: Array = _ground[id][1]
		for i in spots.size():
			var at: Vector2 = (spots[i] as Vector2).round()
			var up := (Time.get_ticks_msec() / 160 + i * 3) % 3
			draw_rect(Rect2(at + Vector2(-2, -1), Vector2(4, 2)), Color(c, 0.55))
			draw_rect(Rect2(at + Vector2(-1 + up, -1 - (up if _ground[id][3] == "fire" else 0)), Vector2(1, 1)), c.lightened(0.35))
	if _dark > 0.0:
		draw_rect(field, Color(0.05, 0.02, 0.12, minf(_dark, 1.0) * 0.55))
	var units := g.game.fight.units.duplicate()
	units.sort_custom(func(a: ConquestUnit, b: ConquestUnit) -> bool: return (_at.get(a.id, Vector2.ZERO) as Vector2).y < (_at.get(b.id, Vector2.ZERO) as Vector2).y)
	for u: ConquestUnit in units:
		var at: Vector2 = _at.get(u.id, spot(u.cell))
		if u.alive:
			_figure(u.data.id, u.seat, at, _hit.has(u.id), 1.0)
		else: # it lies where it fell
			draw_rect(Rect2(at.round() + Vector2(-2, -1), Vector2(5, 2)), Color(_ink(u.seat), 0.35).darkened(0.35))
	for m in _marks:
		var k: float = m["t"] / m["for"]
		if m["kind"] == "shot":
			var at: Vector2 = (m["at"] as Vector2).lerp(m["to"], k) - Vector2(0, 4.0 + sin(k * PI) * 3.0)
			draw_rect(Rect2(at.round(), Vector2(2, 1)), m["color"])
		elif k < 0.0:
			continue
		elif m["kind"] == "bolt":
			draw_line((m["at"] as Vector2) + Vector2(0, -4), (m["to"] as Vector2) + Vector2(0, -4), Color(m["color"], 1.0 - k), 1.0)
		elif m["kind"] == "burst": # an ability of one of the great ones
			for i in 10:
				var w := i * TAU / 10.0
				draw_rect(Rect2(((m["at"] as Vector2) + Vector2(cos(w) * 9.0, sin(w) * 5.0) * sqrt(k) + Vector2(0, -3)).round(), Vector2(2, 2) if k < 0.5 else Vector2.ONE), Color(m["color"], 1.0 - k * k))
		else:
			for i in 4:
				var w := i * PI / 2.0 + k * 2.0
				draw_rect(Rect2(((m["at"] as Vector2) + Vector2(cos(w) * 4.0, sin(w) * 2.0 - 3.0 - k * 3.0)).round(), Vector2.ONE), Color(m["color"], 1.0 - k))


func _figure(id: StringName, side: int, at: Vector2, striking: bool, a: float) -> void:
	if not _art.has(id):
		_art[id] = load(ART % id)
		_cloth[id] = load(ART.replace("_mini", "_team") % id)
	at = at.round()
	draw_rect(Rect2(at + Vector2(-2, 0), Vector2(5, 1)), _ink(side))
	draw_set_transform(at, 0.0, Vector2(1.0 if (side == 0 if not g.game.rules.is_big() else at.x < 0.0) else -1.0, 1.0))
	draw_texture_rect_region(_art[id], Rect2(Vector2(-9, -11), MINI), Rect2(Vector2(MINI.x if striking else 0.0, 0), MINI), Color(1, 1, 1, a))
	draw_texture_rect_region(_cloth[id], Rect2(Vector2(-9, -11), MINI), # his cloth, in his side's colour
		Rect2(Vector2((ConquestBoardView.CARVED + 1) * ConquestBoardView.FRAME.x + (MINI.x if striking else 0.0), 0), MINI), Color(ConquestBoardView.dyed(_ink(side)), a))
	draw_set_transform(Vector2.ZERO)


func _ink(seat: int) -> Color:
	if mine >= 0:
		return ConquestBoardView.palette(g.game.rules, mine)[seat]
	return MINE if seat == 0 else THEIRS if not g.game.rules.is_big() else INKS[seat] if g.game.rules.sides() > 2 else [MINE, Color("62c4b4"), THEIRS, Color("d9b04a")][seat]
