class_name RootBurst
extends Node2D
## Roots driven out of the ground (Duskwarden): a violet ring closes for WARN seconds, then they come up and hurt
## whoever still stands in it, stay a moment and sink back. In co-op each PC looks after its own player.

const WARN := 0.85
const STAND := 0.5
const RADIUS := 17.0
const HARM := 15.0

var _t: float = 0.0
var _struck: bool = false


static func erupt(parent: Node, places: PackedVector2Array) -> void:
	for at in places:
		var b := RootBurst.new()
		b.position = at
		parent.add_child(b)


func _process(delta: float) -> void:
	_t += delta
	if _t >= WARN and not _struck:
		_struck = true
		var him := get_tree().get_first_node_in_group(&"player") as Player
		if him:
			var d := him.global_position - global_position
			if Vector2(d.x, d.y * 1.5).length() < RADIUS + 3.0 and not him.in_boat():
				him.take_hit(HARM, global_position)
			if d.length() < 200.0:
				him.play_sound(&"wood_break")
				him.shake_camera(1.5)
	if _t > WARN + STAND + 0.3:
		queue_free()
	queue_redraw()


func _draw() -> void:
	if _t < WARN:
		var k := _t / WARN
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.66))
		draw_circle(Vector2.ZERO, RADIUS * k, Color(0.45, 0.15, 0.6, 0.35))
		draw_arc(Vector2.ZERO, RADIUS, 0.0, TAU, 32, Color(0.85, 0.45, 1.0, 0.45 + 0.5 * k), 1.0)
		draw_set_transform(Vector2.ZERO)
		return
	var up := clampf((_t - WARN) / 0.08, 0.0, 1.0) * (1.0 - clampf((_t - WARN - STAND) / 0.3, 0.0, 1.0))
	for i in 9:
		var a := TAU * i / 9.0
		var foot := (Vector2(cos(a), sin(a) * 0.62) * RADIUS * (0.35 + 0.6 * float(i % 3) / 2.0)).round()
		var tall := roundf((13.0 + 9.0 * float((i * 5) % 4) / 3.0) * up)
		var lean := roundf(cos(a) * 4.0)
		for y in int(tall):
			var s := y / maxf(tall, 1.0)
			var wide := maxf(roundf(4.0 * (1.0 - s)), 1.0)
			var p := foot + Vector2(roundf(lean * s * s), -y)
			draw_rect(Rect2(p + Vector2(-wide / 2.0 - 1.0, 0), Vector2(wide + 2.0, 1)), Color("0b0810"))
			draw_rect(Rect2(p + Vector2(-wide / 2.0, 0), Vector2(wide, 1)), Color("57465a") if (y + i) % 5 else Color("b04cc4"))
