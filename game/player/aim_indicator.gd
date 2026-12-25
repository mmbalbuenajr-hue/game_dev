extends Node2D
## The aiming mark at his feet (both stances): a small chevron on a faint ring segment pointing at the
## mouse, drawn flat on the ground (squashed for the low top-down view). Faint when relaxed, gold on
## guard; while blocking it widens to the shield's cover (the weapon class's block_arc) in the colour of what the shield has left (ShieldImpact).

const RADIUS := 11.0
const SQUASH := 0.5

var _player: Player


func _ready() -> void:
	_player = get_parent() as Player
	position = Vector2(0, -1)


func _process(_delta: float) -> void:
	visible = not (get_parent() is Player and (get_parent() as Player).is_riding())
	queue_redraw()


func _draw() -> void:
	if _player == null or _player.is_knocked_out():
		return
	var to := _player.get_global_mouse_position() - _player.body_position()
	if to.length() < 2.0:
		return
	var a := to.angle()
	var combat := _player.combat_stance
	var col := Color(1.0, 0.84, 0.45, 0.75) if combat else Color(0.95, 0.92, 0.85, 0.32)
	var half := deg_to_rad(28.0)
	if _player.is_blocking():
		col = Color(ShieldImpact.color_for(_player.shield_share()), 0.8)
		var wc := _player.weapon_class()
		half = deg_to_rad(wc.block_arc if wc else 70.0)
		a = Player.facing_vector(_player.facing).angle()
	var steps := 14
	for i in steps:
		var t0 := a - half + 2.0 * half * i / steps
		var t1 := a - half + 2.0 * half * (i + 1) / steps
		var fade := 1.0 - absf((i + 0.5) / steps - 0.5) * 1.4
		draw_line(_ground(t0, RADIUS), _ground(t1, RADIUS), Color(col, col.a * fade), 1.0)
	# chevron
	var tip := _ground(a, RADIUS + 5.0)
	var l := _ground(a - 0.32, RADIUS + 1.5)
	var r := _ground(a + 0.32, RADIUS + 1.5)
	draw_line(l, tip, col, 1.0)
	draw_line(r, tip, col, 1.0)


func _ground(angle: float, radius: float) -> Vector2:
	return Vector2(cos(angle) * radius, sin(angle) * radius * SQUASH).round()
