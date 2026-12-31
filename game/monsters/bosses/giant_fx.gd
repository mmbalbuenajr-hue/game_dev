class_name GiantFx
extends RefCounted
## What falls on the ground when a giant shakes his crown or beats the earth: a branch, a rock, an anchor's splash. Everybody sees it for himself.

const COLORS := {&"branch": [Color("6a4a32"), Color("4a3424"), Color("8a6a48")], &"rock": [Color("8a867c"), Color("64625c"), Color("aaa698")], &"egg": [Color("e4dcc4"), Color("c4b890"), Color("f4f0dc")]}


## `what` comes down out of the sky at `at` and breaks (the sign on the ground was there before).
static func fall(world: Node, at: Vector2, what: StringName) -> void:
	var d := Falling.new()
	d.what = what
	d.position = at
	world.add_child(d)


class Falling extends Node2D:
	var what: StringName = &"branch"
	var _t: float = 0.0
	var _turn: float = randf() * TAU
	var _broke: bool = false

	func _process(delta: float) -> void:
		_t += delta
		if _t >= 0.16 and not _broke:
			_broke = true
			Bits.of(self).burst(&"earth", global_position, 3.0, Vector2.ZERO, 0.9)
			if what == &"branch":
				Bits.of(self).burst(&"nature", global_position, 8.0, Vector2.ZERO, 0.9)
			GoblinFx.sound(self, &"wood_break" if what == &"branch" else &"rock_break", global_position, 0.8)
		if _t > 2.4:
			modulate.a -= delta * 2.0
			if modulate.a <= 0.0:
				queue_free()
		queue_redraw()

	func _draw() -> void:
		var c: Array = COLORS[what]
		var high := maxf(1.0 - _t / 0.16, 0.0) * 130.0
		draw_set_transform(Vector2(0, -high), 0.0, Vector2.ONE)
		if what == &"branch":
			var a := Vector2.from_angle(0.3 + fmod(_turn, 0.6)) * 17.0 if _broke else Vector2.from_angle(_turn + _t * 9.0) * 17.0
			for i in 34:
				var p := (a * (i / 17.0 - 1.0)).round()
				draw_rect(Rect2(p - Vector2(1, 2), Vector2(3, 4 if i % 5 else 5)), Color("1c1410"))
			for i in 34:
				var p := (a * (i / 17.0 - 1.0)).round()
				draw_rect(Rect2(p + Vector2(0, -1), Vector2(1, 2)), c[i % 3])
			for side: float in [-1.0, 1.0]:
				var from := a * 0.3 * side
				for i in 9:
					draw_rect(Rect2((from + a.orthogonal() * 0.055 * i * side + a * 0.02 * i).round(), Vector2(2, 2)), c[0])
		else:
			var r := 7.0 if not _broke else 5.0
			for n in 1 if not _broke else 3:
				var o := Vector2.ZERO if not _broke else Vector2.from_angle(_turn + n * 2.1) * Vector2(9, 5)
				for y in range(-int(r) - 1, int(r) + 2):
					var w := roundf(sqrt(maxf((r + 1) * (r + 1) - y * y, 0.0)))
					draw_rect(Rect2(o.x - w, o.y + y - r + 2, w * 2, 1), Color("1a1816"))
				for y in range(-int(r), int(r) + 1):
					var w := roundf(sqrt(maxf(r * r - y * y, 0.0)))
					draw_rect(Rect2(o.x - w, o.y + y - r + 2, w * 2, 1), c[2] if y < -2 else c[0] if y < 3 else c[1])
