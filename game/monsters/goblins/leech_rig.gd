class_name LeechRig
extends GoblinRig
## A Blood Leech: rings of wet dark flesh one behind the other, drawn, not painted. It creeps by drawing itself together and stretching, and swims in waves.

var _rings: Array = [] # [where, how thick, how far along]


func wear(l: GoblinLook) -> void:
	look = l
	self_modulate = l.tone


func pose_now(_delta: float) -> void:
	var c := GoblinMoves.clip(look.stance, clip)
	var k := clampf(time / c.long, 0.0, 1.0) if not c.loop else fposmod(time / c.long, 1.0)
	var now := Time.get_ticks_msec() / 1000.0 + float(look.seed_ % 97)
	var way: Vector2 = M.FACINGS[facing]
	var long := 21.0 + 2.0 * sin(now * 2.0)
	var up := 0.0
	var ahead := 0.0
	var wave := 1.4
	match clip:
		"walk", "run":
			long = 21.0 + 6.0 * sin(k * TAU)
			wave = 2.2
		"bite":
			up = WildRig._hump(k, 0.0, 0.5) * 11.0
			ahead = 10.0 * smoothstep(0.42, 0.55, k) * (1.0 - smoothstep(0.65, 1.0, k))
		"pounce":
			long -= 8.0 * WildRig._hump(k, 0.0, 0.32)
			up = 4.0
		"hurt", "dazed":
			long -= 9.0 * sin(k * PI)
		"death":
			long = lerpf(long, 12.0, k)
	_rings.clear()
	for i in 13:
		var t := i / 12.0 # 0 tail, 1 head
		var along := (t - 0.55) * long + ahead * t * t
		var side := sin(t * 5.0 - now * 7.0 - k * TAU) * wave * (1.2 - t)
		var z := up * t * t + 1.6 * maxf(sin(t * PI * 2.0 - k * TAU), 0.0)
		var p := Vector2(way.x * along - way.y * side, (way.y * along + way.x * side) * 0.6 - z)
		var thick := (1.5 + 3.3 * sin(minf(t * 1.25, 1.0) * PI * 0.62)) * (0.82 if i == 12 else 1.0)
		_rings.append([p * look.size, thick * look.size, t])
	hand = _rings[12][0]
	tip = hand + Vector2(way.x, way.y * 0.6) * 4.0
	if way.y < 0.0:
		_rings.reverse()
	queue_redraw()


func eyes() -> PackedVector2Array:
	var way: Vector2 = M.FACINGS[facing]
	if _rings.is_empty() or way.y < -0.1:
		return PackedVector2Array()
	var side := Vector2(-way.y, way.x * 0.6) * 1.8
	var at := hand + Vector2(0, -4.5)
	return PackedVector2Array([at + side, at - side]) if way.y > 0.1 else PackedVector2Array([at])


func _draw() -> void:
	for q: Array in _rings:
		var p: Vector2 = (q[0] as Vector2) * F + Vector2(0, -float(q[1]) * F)
		var r: float = float(q[1]) * F
		var t: float = q[2]
		draw_circle(p, r, Color("3a1418").lerp(Color("571c20"), t))
		draw_circle(p + Vector2(-0.2, -0.25) * r, r * 0.72, Color("6e2328").lerp(Color("8a2e30"), t))
		draw_circle(p + Vector2(-0.32, -0.45) * r, r * 0.28, Color("c86a62"))
	for q: Array in _rings:
		if float(q[2]) == 1.0:
			draw_circle((q[0] as Vector2) * F + Vector2(0, -float(q[1]) * F * 0.9), float(q[1]) * F * 0.45, Color("1a0708"))
