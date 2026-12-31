class_name EggRig
extends GoblinRig
## A spider's egg: silk round something that moves. Drawn, not painted.

var _k := 1.0
var _flat := 0.0


func wear(l: GoblinLook) -> void:
	look = l
	self_modulate = l.tone


func pose_now(_delta: float) -> void:
	var now := Time.get_ticks_msec() / 1000.0 + float(look.seed_ % 97)
	_k = 1.0 + 0.05 * sin(now * 5.0) + 0.03 * sin(now * 13.0)
	_flat = 0.0
	if clip == "death":
		_flat = smoothstep(0.0, 0.3, time)
	elif clip == "hurt":
		_k -= 0.12
	queue_redraw()


func _draw() -> void:
	var r := 11.0 * look.size * F
	var h := r * 1.15 * (1.0 - 0.75 * _flat) / _k
	var w := r * _k * (1.0 + 0.35 * _flat)
	for q: Array in [[1.06, Color("4c4638"), Vector2.ZERO], [1.0, Color("a89c7c"), Vector2.ZERO], [0.86, Color("cfc5a4"), Vector2(-0.06, -0.08)], [0.62, Color("e6dfc6"), Vector2(-0.16, -0.22)]]:
		draw_set_transform(Vector2(w * (q[2] as Vector2).x, -h + h * (q[2] as Vector2).y), 0.0, Vector2(w * float(q[0]), h * float(q[0])))
		draw_circle(Vector2.ZERO, 1.0, q[1])
	draw_set_transform(Vector2.ZERO)
	var now := Time.get_ticks_msec() / 1000.0
	for i in 4: # what is inside
		var p := Vector2(sin(now * 1.7 + i * 1.9) * w * 0.4, -h + cos(now * 1.3 + i * 2.6) * h * 0.4)
		draw_circle(p, F * 1.6, Color(0.24, 0.2, 0.1, 0.45 * (1.0 - _flat)))
	for i in 7: # threads to the ground
		var a := -0.2 - i * (PI - 0.4) / 6.0
		draw_line(Vector2(cos(a) * w * 0.8, -h + sin(a) * h * 0.7 * -0.4), Vector2(cos(a) * w * 1.6, -F * (0.0 + 1.5 * absf(sin(a)))), Color(0.9, 0.88, 0.8, 0.6 * (1.0 - _flat)), F * 0.5)
