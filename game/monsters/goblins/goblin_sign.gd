class_name GoblinSign
extends Node2D
## A warning on the ground: here it will land. A round field or a strip; it fills up from its middle until the blow comes, then it is gone. Drawn in whole
## px, faint enough to see the ground and everybody through it. The blow itself is worked out by who strikes it (Goblin).

const SQUASH := 0.6
const EMBER := Color("ff5a24")
const WITCH := Color("7ee04a")

var seconds: float = 1.0
var color := EMBER
var _t: float = 0.0
var _edge := PackedVector2Array()
var _middle := Vector2.ZERO


## A circle `r` px wide each way at `at`; with `toward`, a strip from there to `toward`, `r` px either side.
static func lay(by: Node, at: Vector2, r: float, long_: float, tone: Color, toward: Vector2 = Vector2.INF) -> GoblinSign:
	var s := GoblinSign.new()
	s.seconds = long_
	s.color = tone
	if toward == Vector2.INF:
		for i in 32:
			s._edge.append(Vector2.from_angle(TAU * i / 32.0) * Vector2(r, r * SQUASH))
	else:
		var way := toward - at
		var side := way.normalized().orthogonal() * Vector2(1.0, 0.75) * r
		s._edge = PackedVector2Array([side, way + side, way + way.normalized() * r * 0.7, way - side, -side])
		s._middle = way * 0.5
	var low := by.get_tree().get_first_node_in_group(&"farm_land") as Node
	var under := low.get_parent() if low and low.get_parent() else by
	under.add_child(s)
	if low and low.get_parent():
		under.move_child(s, low.get_index() + 1)
	s.global_position = at.round()
	return s


func _process(delta: float) -> void:
	_t += delta
	if _t > seconds + 0.12:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var k := clampf(_t / seconds, 0.0, 1.0)
	var gone := 1.0 - clampf((_t - seconds) / 0.12, 0.0, 1.0)
	_rows(_edge, Color(color, 0.13 * smoothstep(0.0, 0.15, k) * gone), false)
	var inner := PackedVector2Array()
	for p in _edge:
		inner.append(_middle + (p - _middle) * k)
	_rows(inner, Color(color, 0.17 * gone), false)
	_rows(_edge, Color(color.lerp(Color.WHITE, 0.25), (0.35 + 0.45 * k * (0.75 + 0.25 * sin(_t * 26.0))) * gone), true)


## A convex shape in rows of whole px, or only its edge.
func _rows(shape: PackedVector2Array, c: Color, only_edge: bool) -> void:
	var top := INF
	var low := -INF
	for p in shape:
		top = minf(top, p.y)
		low = maxf(low, p.y)
	var last := Vector2.INF
	for y in range(floori(top), ceili(low)):
		var l := INF
		var r := -INF
		for i in shape.size():
			var a := shape[i]
			var b := shape[(i + 1) % shape.size()]
			if (a.y <= y + 0.5) != (b.y <= y + 0.5):
				var x := a.x + (b.x - a.x) * (y + 0.5 - a.y) / (b.y - a.y)
				l = minf(l, x)
				r = maxf(r, x)
		if r < l:
			continue
		l = roundf(l)
		r = roundf(r)
		if not only_edge:
			draw_rect(Rect2(l, y, r - l, 1), c)
			continue
		if last == Vector2.INF:
			draw_rect(Rect2(l, y, maxf(r - l, 1.0), 1), c)
		else:
			draw_rect(Rect2(minf(l, last.x), y, maxf(absf(last.x - l), 1.0), 1), c)
			draw_rect(Rect2(minf(r, last.y) - 1.0, y, maxf(absf(last.y - r), 1.0), 1), c)
		last = Vector2(l, r)
	if only_edge and last != Vector2.INF:
		draw_rect(Rect2(last.x, ceili(low) - 1, last.y - last.x, 1), c)
