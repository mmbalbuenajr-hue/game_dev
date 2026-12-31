class_name OldGraveyard
extends Node
## The old graveyard in the forest north of the west road (docs/wilds.md "The old graveyard"): a ruined wall round
## forgotten graves and a crypt chained shut. PLAN is the place itself, a sign to a tile; WildsGen puts it in the land,
## the same for everyone. This node (made by Main; group: old_graveyard, item_use_handler) is what goes on there: the words
## on the stones when he stands by one, the crypt's gate (F), and by night mist and pale lights over the graves.

const NAME := "THE OLD GRAVEYARD"
const AT := Rect2i(-60, 82, 36, 26)
const PLAN: Array[String] = [
	"",
	"        S                           ",
	"  r                             b   ",
	"                                    ",
	"  PW-W-W-E-            e-W-rsW-W-P  ",
	"  |                              |  ",
	"  |  D                       d   |  ",
	"  |              C               |  ",
	"  :                              |  ",
	"  |  1  2   7           3  8  5  |  ",
	"  s                              |  ",
	"     L  T     4      M   l  9    |  ",
	"  b                              :  ",
	"  |  6  3  1  O        5  2   0  |  ",
	"  |                                 ",
	"  |  2   8  5         t    4  6  r  ",
	"  :                                 ",
	"  |  7  1  4  0       3  9  1  2 |  ",
	"  |                         D    |  ",
	"  |  B   l  5         6   L    b |  ",
	"  |                              |  ",
	"  pW-W-E-  e-W-P    PW-E-  W-W-W-P  ",
	"       r             s         r    ",
	" x                          S       ",
]
## What a sign stands for: [prop, turned round]; W and | are one of three.
const SIGNS := {"P": ["ruin_pillar", false], "p": ["ruin_pillar_broken", false], "E": ["ruin_end", false], "e": ["ruin_end", true],
	":": ["ruin_side_3", false], "C": ["ruin_crypt", false], "T": ["ruin_tomb", false], "t": ["ruin_tomb_open", false], "M": ["ruin_mourner", false],
	"L": ["ruin_ledger_1", false], "l": ["ruin_ledger_2", true], "O": ["ruin_pit", false], "D": ["dead_tree", false], "d": ["dead_trunk_broken", true],
	"B": ["bramble_large", false], "b": ["bramble", false], "r": ["rock_small", false], "s": ["stones", false], "S": ["dead_sapling", false], "x": ["dead_bush", false]}
const PROPS: Array[String] = ["ruin_wall_1", "ruin_wall_2", "ruin_wall_3", "ruin_end", "ruin_side_1", "ruin_side_2", "ruin_side_3", "ruin_pillar",
	"ruin_pillar_broken", "ruin_tomb", "ruin_tomb_open", "ruin_ledger_1", "ruin_ledger_2", "ruin_pit", "ruin_mourner", "ruin_crypt",
	"ruin_grave_1", "ruin_grave_2", "ruin_grave_3", "ruin_grave_4", "ruin_grave_5", "ruin_grave_6", "ruin_grave_7", "ruin_grave_8", "ruin_grave_9", "ruin_grave_10"]
## Before the crypt no stones stand any more: the Forgotten Knight has room to swing his sword (tiles).
const COURT := Rect2i(-52, 92, 20, 11)
## Trodden ways: from the road through the gap in the wall to the crypt, and one off to each side.
const PATHS: Array = [
	[Vector2(-41, 111), Vector2(-42.5, 106), Vector2(-41.5, 102), Vector2(-42.6, 97), Vector2(-42, 91)],
	[Vector2(-42, 98.5), Vector2(-46, 97.6), Vector2(-51, 98.4), Vector2(-56, 96.6)],
	[Vector2(-42, 94.5), Vector2(-37, 95.2), Vector2(-31, 94.4), Vector2(-28, 96.6)],
]
const EPITAPHS: Array = [
	["Peter the baker", "He ate too much"], ["Here lies Joan", "She told you so"], ["Ralf", "He dug this hole too"],
	["Old Mabel", "Now she can sleep"], ["Tom", "It was the mushrooms"], ["A knight", "His horse was faster"],
	["Agnes and Piers", "Still fighting"], ["Brother Anselm", "He knew the day"], ["Hugh, woodcutter", "The tree fell the wrong way"],
	["Cecily", "Sleep well, little one"], ["Giles the Brave", "He was brave once"], ["No name", "He came out of the fog"],
	["Walter", "Please leave a beer here"], ["Maud", "She heard them knock"], ["The smith's son", "The boar won"], ["...", "The rain took the words"],
]
const NEAR := 24.0
const FONT := preload("res://assets/fonts/grenze_gotisch.woff2")

static var _all: Array = []

var _player: Player
var _stones: Array = [] # [where, name, words]
var _spot: Node2D # at the stone (or gate) he stands by
var _pen: Node2D
var _by: int = -1 # which stone; -2 the gate
var _words: String = ""
var _words_left: float = 0.0
var _mist: Node2D
var _lights: Node2D


# ---------------------------------------------------------------- the place (WildsGen asks, from any thread)

static func holds(cell: Vector2i) -> bool:
	return AT.has_point(cell)


## Trodden bare at a tile corner?
static func trodden(corner: Vector2) -> bool:
	if not Rect2(AT).grow(6).has_point(corner):
		return false
	if corner.distance_to(Vector2(-42, 91)) < 3.2: # before the crypt
		return true
	for n in PATHS.size():
		for i in PATHS[n].size() - 1:
			var wide := (1.25 if n == 0 else 0.75) + 0.35 * sin(corner.x * 2.1 + corner.y * 1.3)
			if corner.distance_to(Geometry2D.get_closest_point_to_segment(corner, PATHS[n][i], PATHS[n][i + 1])) < wide:
				return true
	return false


## Everything that stands there: [prop, foot, turned round, tile].
static func things() -> Array:
	if not _all.is_empty():
		return _all
	var out: Array = []
	for y in PLAN.size():
		for x in PLAN[y].length():
			var c := PLAN[y][x]
			var cell := AT.position + Vector2i(x, y)
			var h := absi(hash(cell))
			var at := Vector2(cell * 16) + Vector2(8, 13)
			var what: Array = []
			match c:
				" ", "-":
					continue
				_ when COURT.has_point(cell):
					continue
				"W":
					what = ["ruin_wall_%d" % (h % 3 + 1), h % 2 == 0]
				"|":
					what = ["ruin_side_%d" % (h % 2 + 1), false]
				_:
					what = SIGNS[c] if SIGNS.has(c) else ["ruin_grave_%d" % (10 if c == "0" else int(c)), false]
			if c in "WEe": # two tiles long
				at.x += 8
			elif c == "C":
				at.x += 8
			elif c in "LlO": # flat ones are placed by their far edge
				at.y -= 14
			elif not c in "Pp|:":
				at += Vector2(h % 7 - 3, h / 7 % 5 - 3)
			out.append([what[0], at, what[1], cell])
	_all = out
	return out


# ---------------------------------------------------------------- what goes on there

func _ready() -> void:
	name = "OldGraveyard"
	add_to_group(&"old_graveyard")
	add_to_group(&"item_use_handler")
	var n := 0
	for t: Array in things():
		if String(t[0]).begins_with("ruin_grave") or String(t[0]).begins_with("ruin_ledger"):
			_stones.append([t[1] + (Vector2(0, 14) if "ledger" in String(t[0]) else Vector2.ZERO), EPITAPHS[n * 7 % EPITAPHS.size()]])
			n += 1
	_bind.call_deferred()


func _bind() -> void:
	_player = get_tree().get_first_node_in_group(&"player") as Player
	if _player == null or Wilds.of(get_tree()) == null:
		set_process(false)
		return
	_spot = Node2D.new()
	_spot.name = "GraveWords"
	_player.get_parent().add_child(_spot)
	_pen = WorldHint.attach(_spot, _draw_words)


## In front of the crypt's gate.
static func gate() -> Vector2:
	return Vector2((AT.position + Vector2i(18, 8)) * 16)


func _process(delta: float) -> void:
	var here := _player.global_position
	var close := Rect2(Vector2(AT.position * 16), Vector2(AT.size * 16)).grow(420).has_point(here)
	_tend(close)
	if _words_left > 0.0:
		_words_left -= delta
		if _words_left <= 0.0:
			_pen.queue_redraw()
	if not close:
		return
	var by := -1
	var best := NEAR
	for i in _stones.size():
		var d := here.distance_to(_stones[i][0] + Vector2(0, 4))
		if d < best:
			best = d
			by = i
	if here.distance_to(gate()) < 26.0:
		by = -2
	if _player.is_knocked_out() or _player.is_flying():
		by = -1
	if by != _by:
		_by = by
		_words_left = 0.0
		if by != -1:
			_spot.global_position = gate() if by == -2 else _stones[by][0]
		_pen.queue_redraw()


## F at the gate: the chain holds. (What is below comes another day.)
func interact(_at: Vector2) -> bool:
	if _by != -2 or _player == null or _player.is_riding():
		return false
	_words = ["Chained fast.", "The chain is new.", "Cold air comes up from below.", "Something stirred."][randi() % 4]
	_words_left = 3.0
	_pen.queue_redraw()
	Sfx.play(_spot, &"tool_clink", (_spot as Node2D).global_position, 0.0, 0.6)
	return true


func _draw_words() -> void:
	if _by == -1:
		return
	if _by == -2:
		if _words_left > 0.0:
			_line(_words, -52.0, Color("efdcb6"))
		else:
			WorldHint.draw_key(_pen, Vector2(0, -50))
		return
	var e: Array = _stones[_by][1]
	_line(e[0], -42.0, Color("efdcb6"))
	_line(e[1], -31.0, Color("caa982"))


func _line(text: String, y: float, color: Color) -> void:
	var at := Vector2(-FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x / 2.0, y).round()
	_pen.draw_string_outline(FONT, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 3, Color(0, 0, 0, 0.8))
	_pen.draw_string(FONT, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, color)


# ---------------------------------------------------------------- the night there

## Mist and lights are there only while somebody could see them.
func _tend(close: bool) -> void:
	var dark := float(get_node(^"/root/GameClock").call(&"darkness"))
	var on := close and dark > 0.05 and not _player.is_flying()
	if on and _mist == null:
		_mist = GraveMist.new()
		_mist.setup(false)
		_player.get_parent().add_child(_mist)
		_lights = GraveMist.new()
		_lights.setup(true)
		var layer := _player.get_parent().get_parent().get_node_or_null(^"NightFX")
		(layer if layer else _player.get_parent()).add_child(_lights)
	elif not on and _mist:
		_mist.queue_free()
		_lights.queue_free()
		_mist = null
		_lights = null
	if _mist:
		_mist.modulate.a = dark
		_lights.modulate.a = clampf(dark * 2.0 - 1.0, 0.0, 1.0)


class GraveMist extends Node2D:
	## Banks of low mist drifting over the graves; or the pale lights that wander among them.
	var _lights := false
	var _bits: Array = [] # [sprite, home, own time]
	var _t := 0.0

	func setup(lights: bool) -> void:
		_lights = lights
		z_index = 1
		var rng := RandomNumberGenerator.new()
		rng.seed = 13
		var ramp := Gradient.new()
		ramp.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.3 if lights else 0.45), Color(1, 1, 1, 0)])
		ramp.offsets = PackedFloat32Array([0.12, 0.3, 1.0]) if lights else PackedFloat32Array([0.0, 0.35, 1.0])
		var t := GradientTexture2D.new()
		t.gradient = ramp
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.width = 19 if lights else 96
		t.height = 19 if lights else 32
		for i in 7 if lights else 16:
			var s := Wisp.new() if lights else Sprite2D.new()
			s.texture = t
			s.modulate = Color(0.62, 0.95, 0.82) if lights else Color(0.72, 0.78, 0.86, 0.17)
			s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if lights else CanvasItem.TEXTURE_FILTER_LINEAR
			if not lights:
				s.scale = Vector2.ONE * rng.randf_range(1.0, 1.9)
			add_child(s)
			var home := Vector2(OldGraveyard.AT.position * 16) + Vector2(rng.randf_range(60, 500), rng.randf_range(130, 320))
			_bits.append([s, home, rng.randf() * TAU])
			s.position = home

	func _process(delta: float) -> void:
		_t += delta
		for b: Array in _bits:
			var s := b[0] as Sprite2D
			var own: float = b[2]
			if _lights:
				s.position = (b[1] + Vector2(sin(_t * 0.23 + own) * 34, sin(_t * 0.31 + own * 2.0) * 20 + sin(_t * 1.7 + own) * 3)).round()
				s.self_modulate.a = clampf(0.35 + 0.65 * sin(_t * 0.6 + own * 3.0), 0.0, 1.0)
			else:
				s.position = b[1] + Vector2(sin(_t * 0.09 + own) * 46, sin(_t * 0.13 + own) * 8)
				s.self_modulate.a = 0.7 + 0.3 * sin(_t * 0.25 + own)


class Wisp extends Sprite2D:
	## One of the pale lights: it shows a little of the ground round it (NightVision).
	func _ready() -> void:
		add_to_group(&"night_light")

	func night_light() -> Vector2:
		return Vector2(46.0, 0.8 * self_modulate.a * (get_parent() as CanvasItem).modulate.a)
