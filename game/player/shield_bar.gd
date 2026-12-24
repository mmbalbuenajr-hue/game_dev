class_name ShieldBar
extends CanvasLayer
## The shield's strength over his head (made by the Player): a small iron-framed bar with a shield at its
## end. Shown on guard, and in normal stance until the shield is whole. A blow leaves a pale chunk that
## drains away; low, it pulses amber; broken, the shield is split, the bar red, filling back up over the
## seconds until he can use it again. On its own layer (as WorldHint), so night doesn't darken it and his
## red flash or blinking doesn't touch it.

const WIDTH := 26
const HEIGHT := 5
const LIFT := 37.0 ## px above his feet
const INK := Color("14110e")
const FRAME := Color("6b5a3c")
const BACK := Color("2a2725")
const STEEL := Color("7fa9d6")
const AMBER := Color("e8a03c")
const BROKEN := Color("a8382c")
const CHUNK := Color("f2ead8")
## The shield at the end of the bar: # outline, o face, + boss.
const SHIELD: Array[String] = ["#######", "#ooooo#", "#oo+oo#", "#o+++o#", "#oo+oo#", "#ooooo#", ".#ooo#.", "..###.."]
const CRACK: Array[Vector2i] = [Vector2i(4, 0), Vector2i(3, 1), Vector2i(4, 2), Vector2i(3, 3), Vector2i(2, 4), Vector2i(3, 5), Vector2i(3, 6)]

var _player: Player
var _pen: Node2D
var _trail: float = 1.0 # the pale chunk, draining after the bar
var _seen: float = 1.0 # the share drawn last frame
var _jolt: float = 0.0
var _time: float = 0.0


## The bar's colour at `share` of its strength.
static func fill_color(share: float) -> Color:
	return AMBER if share < 0.35 else STEEL


func _ready() -> void:
	name = "ShieldBar"
	layer = WorldHint.LAYER
	follow_viewport_enabled = true
	_player = get_parent() as Player
	_pen = Node2D.new()
	_pen.modulate.a = 0.0
	_pen.draw.connect(_draw_bar)
	add_child(_pen)


func share() -> float:
	return clampf(_player.shield / maxf(_player.shield_max(), 1.0), 0.0, 1.0)


## Whether it should show: a shield on his arm, and on guard or not whole.
func wanted() -> bool:
	return not _player.is_knocked_out() and _player.equipment.get_item(ItemData.Slot.SECONDARY) != null \
		and (_player.combat_stance or _player.is_shield_broken() or share() < 1.0)


func _process(delta: float) -> void:
	_time += delta
	var now := share()
	if now < _seen - 0.001:
		_jolt = 0.22
	_seen = now
	_jolt = maxf(_jolt - delta, 0.0)
	_trail = maxf(now, _trail - delta * 0.7) if _jolt <= 0.0 else maxf(_trail, now)
	_pen.modulate.a = move_toward(_pen.modulate.a, 1.0 if wanted() else 0.0, delta * 5.0)
	_pen.visible = _pen.modulate.a > 0.0
	if _pen.visible:
		_pen.position = _player.drawn_position() + Vector2(roundf(sin(_jolt * 70.0) * _jolt * 9.0), -LIFT)
		_pen.queue_redraw()


func _draw_bar() -> void:
	var x := -WIDTH / 2.0 + 3.0
	var broken := _player.is_shield_broken()
	var inner := WIDTH - 2
	_pen.draw_rect(Rect2(x - 1, -1, WIDTH + 2, HEIGHT + 2), INK)
	_pen.draw_rect(Rect2(x, 0, WIDTH, HEIGHT), FRAME)
	_pen.draw_rect(Rect2(x + 1, 1, inner, HEIGHT - 2), BACK)
	var fill := share()
	var color := fill_color(fill)
	if broken:
		var wc := _player.weapon_class()
		fill = 1.0 - _player.shield_broken_left() / maxf(wc.shield_break_seconds if wc else 5.0, 0.1)
		color = BROKEN
	elif fill < 0.35:
		color = color.lerp(Color.WHITE, 0.25 + 0.25 * sin(_time * 12.0))
	if not broken and _trail > fill:
		_pen.draw_rect(Rect2(x + 1, 1, roundf(inner * _trail), HEIGHT - 2), CHUNK)
	var w := roundf(inner * fill)
	if w > 0.0:
		_pen.draw_rect(Rect2(x + 1, 1, w, HEIGHT - 2), color)
		_pen.draw_rect(Rect2(x + 1, 1, w, 1), color.lightened(0.35))
		_pen.draw_rect(Rect2(x + 1, HEIGHT - 2, w, 1), color.darkened(0.3))
	# the shield, over the bar's left end
	var face := Color("5d4d45") if broken else (color if _jolt <= 0.12 else Color.WHITE)
	var at := Vector2(x - 6, -2)
	for row in SHIELD.size():
		for col in SHIELD[row].length():
			var c := SHIELD[row][col]
			if c != ".":
				_pen.draw_rect(Rect2(at + Vector2(col, row), Vector2.ONE),
					INK if c == "#" else (face if c == "o" else Color("d9b566") if not broken else Color("8a7448")))
	if broken:
		for p in CRACK:
			_pen.draw_rect(Rect2(at + Vector2(p), Vector2.ONE), INK)
