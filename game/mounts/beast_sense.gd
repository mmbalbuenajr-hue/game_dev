class_name BeastSense
extends Node2D
## What a beast's nose tells its rider, drawn over the world for a while: the wolf's `hunt` (every monster in reach, and the tracks that lead to the nearest
## of them) and the pig's `scent` (wisps that drift toward what is buried). For this player only.

const HUNT := 1150.0 ## px it smells monsters
const SECONDS := 14.0
const PAW := [".#.#.", "#...#", ".###.", ".###."]

var _him: Player
var _nose: Mount ## the beast that smells it: without him in its saddle it is over
var _left: float = 0.0
var _t: float = 0.0
var _to := Vector2.INF
var _foes: Array[Monster] = []
var _look: float = 0.0
var _pen: Node2D


static func of(node: Node) -> BeastSense:
	var tree := node.get_tree()
	var s := tree.get_first_node_in_group(&"beast_sense") as BeastSense
	if s == null:
		s = BeastSense.new()
		s.name = "BeastSense"
		s.add_to_group(&"beast_sense")
		(tree.get_first_node_in_group(&"player") as Node).get_parent().add_child(s)
	return s


func _ready() -> void:
	_pen = WorldHint.attach(self, _draw_it)


func hunt(him: Player) -> void:
	_him = him
	_nose = him.mount
	_to = Vector2.INF
	_left = SECONDS
	_look = 0.0


func scent(him: Player, to: Vector2) -> void:
	_him = him
	_nose = him.mount
	_to = to
	_foes.clear()
	_left = SECONDS * 2.0


func rest() -> void:
	_left = minf(_left, 0.4)


func foes() -> Array[Monster]:
	return _foes


func _process(delta: float) -> void:
	if _left <= 0.0:
		return
	_left -= delta
	_t += delta
	if not is_instance_valid(_him) or _nose == null or _him.mount != _nose:
		rest()
	if _to == Vector2.INF:
		_look -= delta
		if _look <= 0.0:
			_look = 0.4
			_foes.clear()
			for n in get_tree().get_nodes_in_group(&"monster"):
				var m := n as Monster
				if m and m.state != Monster.State.DEAD and m.global_position.distance_to(_him.global_position) < HUNT:
					_foes.append(m)
			_foes.sort_custom(func(a: Monster, b: Monster) -> bool: return a.global_position.distance_squared_to(_him.global_position) < b.global_position.distance_squared_to(_him.global_position))
	_pen.queue_redraw()


func _draw_it() -> void:
	if _left <= 0.0 or not is_instance_valid(_him):
		return
	var fade := clampf(_left, 0.0, 1.0)
	if _to != Vector2.INF:
		_wisps(_him.global_position, _to, fade)
		return
	var view := (get_viewport().get_canvas_transform().affine_inverse() * get_viewport_rect()).grow(-14.0 / CameraZoom.now)
	var ways: Array[Vector2] = []
	for m in _foes:
		if not is_instance_valid(m) or m.state == Monster.State.DEAD:
			continue
		var at := m.global_position
		var glow := 0.55 + 0.25 * sin(_t * 4.0 + at.x * 0.1)
		if view.has_point(at): # a ring of breath round its feet, two embers for eyes
			var wide := m.data.body_radius * 1.7 + 5.0
			for i in 40: # three strokes that run round it, bright in front and fading behind
				var a := TAU * i / 40.0 + _t * 0.9
				var tail := fposmod(i * 3.0 / 40.0, 1.0)
				var p := (at + Vector2(cos(a), sin(a) * 0.5) * wide).round()
				_pen.draw_rect(Rect2(p + Vector2.DOWN, Vector2(2, 1)), Color(0.12, 0.03, 0.02, 0.45 * tail * fade))
				_pen.draw_rect(Rect2(p, Vector2(2, 1)), Color(1.0, 0.36 + 0.35 * tail, 0.16 + 0.2 * tail, (0.25 + glow) * fade * tail))
		else:
			var way := (at - _him.global_position).normalized()
			if ways.all(func(w: Vector2) -> bool: return absf(w.angle_to(way)) > 0.2): # one mark for a horde
				ways.append(way)
				_mark(_edge(view, _him.global_position, way), way, fade * clampf(1.4 - at.distance_to(_him.global_position) / HUNT, 0.35, 1.0))
	for i in mini(ways.size(), 3):
		_tracks(_him.global_position, ways[i], fade)


## Where a line from him leaves the picture.
func _edge(view: Rect2, from: Vector2, way: Vector2) -> Vector2:
	var far := 1e6
	if absf(way.x) > 0.001:
		far = minf(far, ((view.end.x if way.x > 0.0 else view.position.x) - from.x) / way.x)
	if absf(way.y) > 0.001:
		far = minf(far, ((view.end.y - 58.0 / CameraZoom.now if way.y > 0.0 else view.position.y) - from.y) / way.y)
	return from + way * maxf(far, 20.0)


func _mark(at: Vector2, way: Vector2, a: float) -> void:
	var s := 1.0 + 0.1 * sin(_t * 5.0)
	var side := way.orthogonal()
	_pen.draw_colored_polygon(PackedVector2Array([at + way * 6.0 * s, at - way * 4.0 + side * 5.0 * s, at - way * 1.5, at - way * 4.0 - side * 5.0 * s]), Color(0.08, 0.05, 0.05, 0.8 * a))
	_pen.draw_colored_polygon(PackedVector2Array([at + way * 4.6 * s, at - way * 2.8 + side * 3.6 * s, at - way * 0.8, at - way * 2.8 - side * 3.6 * s]), Color(0.95, 0.45, 0.22, a))


## Paw prints that light up one after the other, away from him.
func _tracks(from: Vector2, way: Vector2, a: float) -> void:
	for i in 11:
		var far := 30.0 + i * 15.0
		var lit := fposmod(_t * 1.1 - i * 0.09, 1.0)
		var at := (from + way * far + way.orthogonal() * (3.5 if i % 2 == 0 else -3.5)).round()
		var c := Color(1.0, 0.58, 0.26, a * (0.55 + 0.45 * exp(-lit * 4.0)) * (1.0 - i / 14.0))
		for dark: bool in [true, false]:
			for y in PAW.size():
				for x in PAW[y].length():
					if PAW[y][x] == "#":
						_pen.draw_rect(Rect2(at + Vector2(x - 2, y - 2 + (1 if dark else 0)), Vector2.ONE), Color(0.08, 0.03, 0.02, c.a * 0.6) if dark else c)


## The smell: small curls that drift from the pig's nose toward what is in the ground, and gather over it.
func _wisps(from: Vector2, to: Vector2, a: float) -> void:
	var way := to - from
	var long := minf(way.length(), 190.0)
	var n := int(long / 5.0)
	for i in n:
		var u := fposmod(float(i) / n + _t * 0.16, 1.0)
		var at := from + way.normalized() * (16.0 + u * long) + way.normalized().orthogonal() * sin(u * 14.0 + _t * 2.0 + i) * 4.0 + Vector2(0, -6.0 + sin(_t * 3.0 + i * 2.0) * 2.0)
		var c := Color(1.0, 0.86, 0.52, a * minf(sin(u * PI) * 1.6, 1.0))
		at = at.round()
		_pen.draw_rect(Rect2(at + Vector2(0, 1), Vector2(3, 1)), Color(0.10, 0.06, 0.02, c.a * 0.45))
		_pen.draw_rect(Rect2(at, Vector2(3, 1)), c)
		_pen.draw_rect(Rect2(at + Vector2(1, -1), Vector2(2, 1)), Color(c, c.a * 0.7))
	for i in 14:
		var p := fposmod(_t * 0.6 + i / 14.0, 1.0)
		var b := i * 2.4
		_pen.draw_rect(Rect2((to + Vector2(cos(b) * 9.0 * (1.0 - p * 0.4), sin(b) * 4.0 - p * 16.0)).round(), Vector2(2, 2)), Color(0.98, 0.84, 0.5, a * 0.9 * (1.0 - p)))
