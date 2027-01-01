class_name StaminaRing
extends Control
## His stamina: a small iron ring beside his head, green as far as it is full. Running is all that takes stamina, so it is there only while he runs and until
## he has his breath back; in the saddle it is the animal's. Amber when little is left, red and beating when he is winded. On the HUD, so the night doesn't dim it.

const RADIUS := 6.0
const BESIDE := Vector2(15, -25) ## from his feet
const FROM_SEAT := Vector2(18, -18) ## in the saddle: from where he sits
const IN_THE_AIR := Vector2(21, -27) ## clear of a flying animal's neck
const FULL := Color("8fc04a")
const LOW := Color("e0a23a")
const SPENT := Color("d8432e")
const IRON := Color("17130f")
const BRASS := Color("8a6d3c")
const STAYS := 0.35 ## s it stays once it is full again

var _shown: float = 0.0 ## 0..1
var _share: float = 1.0
var _spent: bool = false
var _full_for: float = 9.0
var _t: float = 0.0
var _beat: float = 0.0


func _init() -> void:
	name = "StaminaRing"
	mouse_filter = MOUSE_FILTER_IGNORE
	show_behind_parent = true
	modulate.a = 0.0


## Stamina and the most of it: his own, or in the saddle the animal's.
static func breath(who: Player) -> Vector2:
	return Vector2(who.mount.stamina, who.mount.data.max_stamina) if who.mount else Vector2(who.stamina, who.max_stamina)


func _process(delta: float) -> void:
	var him := get_tree().get_first_node_in_group(&"player") as Player
	if him == null:
		return
	_t += delta
	var has := breath(him)
	var share := clampf(has.x / maxf(has.y, 1.0), 0.0, 1.0)
	var runs := share < _share - 0.00001
	_share = share
	_spent = him.mount.spent if him.mount else him.is_winded()
	_full_for = 0.0 if share < 0.999 else _full_for + delta
	var there := _full_for < STAYS and not him.talking and not him.is_knocked_out() and not him.in_boat()
	# faint while it only fills up again: it mustn't be in the way of a fight
	_shown = move_toward(_shown, (1.0 if runs or _spent or him.is_sprinting() else 0.6) if there else 0.0, delta * 5.0)
	modulate.a = _shown
	visible = _shown > 0.0
	if not visible:
		return
	var view := him.get_viewport().get_canvas_transform()
	var by := BESIDE if him.mount == null else IN_THE_AIR if him.is_flying() else FROM_SEAT
	var at := him.drawn_position() + (him.mount.seat() - Vector2(0, him.mount.height()) if him.mount else Vector2.ZERO)
	position = view * at + by * maxf(view.get_scale().x, 1.0) # (never nearer than that: the ring itself doesn't shrink with the view)
	_beat -= delta
	if _beat <= 0.0:
		_beat = maxf(_beat + 1.0 / 30.0, 0.0)
		queue_redraw()


func _draw() -> void:
	var color := SPENT if _spent else FULL if _share > 0.35 else LOW.lerp(FULL, clampf((_share - 0.2) / 0.15, 0.0, 1.0))
	if _spent:
		color = color.lightened(0.18 + 0.18 * sin(_t * 9.0))
	draw_circle(Vector2.ZERO, RADIUS + 2.4, Color(IRON, 0.55), true, -1.0, true)
	draw_arc(Vector2.ZERO, RADIUS, 0.0, TAU, 40, Color(IRON, 0.95), 4.6, true)
	draw_arc(Vector2.ZERO, RADIUS + 2.1, 0.0, TAU, 40, BRASS, 0.7, true)
	draw_arc(Vector2.ZERO, RADIUS - 2.0, 0.0, TAU, 32, Color(BRASS, 0.6), 0.5, true)
	if _share > 0.01:
		var to := -PI / 2.0 + TAU * _share
		draw_arc(Vector2.ZERO, RADIUS, -PI / 2.0, to, maxi(ceili(40.0 * _share), 3), color.darkened(0.3), 2.8, true)
		draw_arc(Vector2.ZERO, RADIUS + 0.5, -PI / 2.0, to, maxi(ceili(40.0 * _share), 3), color, 1.3, true)
