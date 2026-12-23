extends Node2D
## The aiming mark on the ground in front of him (both stances): a big filled chevron with swept-back
## wings, pointing at the mouse, lying flat on the ground (squashed for the low top-down view), with a
## dark under-edge so it reads on grass and dirt alike. Pale cream when relaxed, gold on guard; while
## blocking it turns steel blue and a faint arc shows the shield's cover (the weapon class's block_arc).
## It glides round smoothly and breathes gently in and out.

## How far ahead of his feet the chevron sits, and its size (world pixels, before the squash).
const DISTANCE := 18.0
const SIZE := 1.15
const SQUASH := 0.55
## Turn speed (higher = snappier).
const TURN := 18.0
## The chevron in its own frame (+x = forward): a pointed tip, wings swept back and out.
const SHAPE := [
	Vector2(6.5, 0), Vector2(0.5, 5.5), Vector2(-3.5, 9.5), Vector2(-6.5, 11.0), Vector2(-5.0, 8.0),
	Vector2(-2.0, 4.0), Vector2(0.5, 0),
	Vector2(-2.0, -4.0), Vector2(-5.0, -8.0), Vector2(-6.5, -11.0), Vector2(-3.5, -9.5), Vector2(0.5, -5.5),
]
const RELAXED := Color(0.95, 0.88, 0.7, 0.7)
const GUARD := Color(1.0, 0.82, 0.42, 0.9)
const BLOCK := Color(0.62, 0.8, 1.0, 0.9)
const EDGE := Color(0.08, 0.06, 0.04, 0.45)

var _player: Player
var _angle: float = 0.0
var _time: float = 0.0


func _ready() -> void:
	_player = get_parent() as Player
	position = Vector2(0, -1)


func _process(delta: float) -> void:
	_time += delta
	if _player:
		var to := _player.get_global_mouse_position() - _player.global_position
		var want := Player.facing_vector(_player.facing).angle() if _player.is_blocking() or to.length() < 2.0 \
			else to.angle()
		_angle = lerp_angle(_angle, want, 1.0 - exp(-TURN * delta))
	queue_redraw()


func _draw() -> void:
	if _player == null or _player.is_knocked_out():
		return
	var col := GUARD if _player.combat_stance else RELAXED
	if _player.is_blocking():
		col = BLOCK
		var wc := _player.weapon_class()
		var half := deg_to_rad(wc.block_arc if wc else 70.0)
		for i in 16:
			var t0 := _angle - half + 2.0 * half * i / 16.0
			var t1 := _angle - half + 2.0 * half * (i + 1) / 16.0
			draw_line(_flat(Vector2.RIGHT.rotated(t0) * 12.0), _flat(Vector2.RIGHT.rotated(t1) * 12.0),
				Color(col, 0.45), 1.0)
	var bob := sin(_time * 3.5) * 1.0 # breathes in and out along the aim
	var pts := PackedVector2Array()
	for p: Vector2 in SHAPE:
		pts.append(_flat((p * SIZE + Vector2(DISTANCE + bob, 0)).rotated(_angle)))
	var under := PackedVector2Array()
	for p in pts:
		under.append(p + Vector2(0, 1))
	draw_colored_polygon(under, EDGE)
	draw_colored_polygon(pts, col)
	var rim := pts.duplicate()
	rim.append(pts[0])
	draw_polyline(rim, Color(col.lightened(0.35), col.a * 0.6), 1.0)


## A point on the ground plane to the screen (the low top-down view squashes depth).
func _flat(p: Vector2) -> Vector2:
	return Vector2(p.x, p.y * SQUASH)
