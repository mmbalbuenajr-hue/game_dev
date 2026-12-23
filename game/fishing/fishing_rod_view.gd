class_name FishingRodView
extends Node2D
## Draws the fishing rod (a medieval pole) in his hands and the line from its tip, pixel by pixel so it stays crisp at
## any angle and can bow under tension (FishingController.rod_points). Two of them on the Player: one
## in BehindBody (the rod while his right hand is on the far side) and one over the body (the rod
## otherwise, and always the line).

var controller: FishingController
var front: bool = true


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var c := controller
	if c == null or c.player == null or c.rod() == null or c.rod_extend <= 0.02:
		return
	var player := c.player
	var behind := player.rig != null and player.rig.is_behind(&"hand_r") and c.rod_pose.y < 80.0
	if front != behind:
		_draw_rod(c)
	if front:
		_draw_line(c)


func _local(player_local: Vector2) -> Vector2:
	return to_local(controller.player.to_global(player_local))


## A medieval pole: a leather-wrapped butt (grip colour with dark wraps), the shaft in the rod's
## wood with a lit edge and twine (or iron) bindings every few pixels, a pale tip with the line tied
## on, and a wooden line winder (a peg wound with line) across the grip.
func _draw_rod(c: FishingController) -> void:
	var r := c.rod()
	var pts := c.rod_points()
	var butt := _local(pts[0])
	var hand := _local(pts[1])
	var mid := _local(pts[2])
	var tip := _local(pts[3])
	var drawn := {}
	var steps := int(butt.distance_to(hand) * 1.5) + 1
	for i in steps + 1:
		_px(drawn, butt.lerp(hand, float(i) / steps), r.grip_color.darkened(0.35) if i % 2 == 0 else r.grip_color)
	var length := hand.distance_to(mid) + mid.distance_to(tip)
	steps = int(length * 1.6) + 2
	var count := 0
	for i in steps + 1:
		var s := float(i) / steps
		var p := hand.lerp(mid, s).lerp(mid.lerp(tip, s), s)
		var col := r.wood_color
		if s > 0.86:
			col = r.wood_light # the thin, pale tip
		elif count > 2 and count % 6 == 0:
			col = r.binding_color # a binding
		elif count % 3 == 1:
			col = r.wood_light
		if _px(drawn, p, col):
			count += 1
	_px(drawn, tip + (tip - mid).normalized(), Color("b0abb3")) # the line's knot at the tip
	# the line winder: a short wooden peg across the grip, wound with line
	var along := (mid - hand).normalized()
	var across := along.orthogonal()
	var winder := hand + along * 1.5
	for k in [-2.0, -1.0, 1.0, 2.0]:
		_px(drawn, winder + across * k, r.wood_light if absf(k) > 1.5 else Color("b0abb3"))


## Draws one pixel (once). True if it was new.
func _px(drawn: Dictionary, p: Vector2, col: Color) -> bool:
	var k := Vector2i(p.round())
	if drawn.has(k):
		return false
	drawn[k] = true
	draw_rect(Rect2(Vector2(k), Vector2(1, 1)), col)
	return true


func _draw_line(c: FishingController) -> void:
	var end_world := c.line_end_world()
	if end_world == Vector2.INF:
		return
	var ln := c.line()
	var col := ln.color if ln else Color(0.82, 0.8, 0.76, 0.7)
	var tip := _local(c.rod_points()[3])
	var end := to_local(end_world)
	var dist := tip.distance_to(end)
	var sag := c.line_slack * minf(16.0, dist * 0.22)
	var ctrl := (tip + end) * 0.5 + Vector2(0, sag)
	var shake := 0.0
	if c.encounter and c.is_fighting() and c.encounter.tension >= c.rules.high_tension:
		shake = 1.0 if c.encounter.tension >= 1.0 else 0.5
	var t := Time.get_ticks_msec() / 1000.0
	var normal := (end - tip).orthogonal().normalized()
	var steps := int(dist * 1.3) + 2
	var drawn := {}
	for i in steps + 1:
		var s := float(i) / steps
		var p := tip.lerp(ctrl, s).lerp(ctrl.lerp(end, s), s)
		if shake > 0.0 and s > 0.08 and s < 0.95:
			p += normal * sin(t * 70.0 + s * 18.0) * shake
		var k := Vector2i(p.round())
		if drawn.has(k):
			continue
		drawn[k] = true
		draw_rect(Rect2(Vector2(k), Vector2(1, 1)), col)
