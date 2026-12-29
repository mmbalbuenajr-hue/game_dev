class_name ShockwaveEffect
extends Node2D
## A ground-slam shockwave, drawn pixel by pixel on the ground (top-down: circles squashed to ellipses)
## so it stays crisp: a white-gold flash, a bright gold ring racing out to `radius`, a pale echo ring
## behind it, jagged cracks splitting from the impact, a ring of dust rolling outward, rock and dirt
## chunks thrown up (with height and a bounce) and a fountain of sparks. Frees itself when done.
## ShockwaveEffect.spawn(parent, at, radius).

const SQUASH := 0.6 # ground ellipses: height / width
const LIFE := 1.5
const RING_TIME := 0.42
const DUST := preload("res://assets/art/environment/forest/fx_dust.png")

const FLASH := Color("fff6d8")
const GOLD := Color("ffd65c")
const AMBER := Color("e88a2a")
const ECHO := Color("cfe6ff")
const CRACK := Color("2a1a10")
const CRACK_EDGE := Color("8c6a44")
const CHUNKS: Array[Color] = [Color("5b4a3a"), Color("7a6550"), Color("6b6f73"), Color("4a3b2e")]

var radius: float = 42.0
var storm: bool = false ## the Storm Slam's: cold light instead of gold, and more earth thrown higher
var _flash_c := FLASH
var _gold := GOLD
var _amber := AMBER
var _t: float = 0.0
var _cracks: Array = [] # each: Array of Vector2 points
var _chunks: Array = [] # each: {p, v, z, vz, c, s, bounced}
var _rng := RandomNumberGenerator.new()


## The ring, cracks, dust and debris go on the ground layer, under every character (just after the
## FarmLand node, which sits between the ground tiles and Entities); the sparks go in `parent` (the
## characters' layer), drawn over them.
static func spawn(parent: Node, at: Vector2, ring_radius: float = 42.0, storm_: bool = false) -> ShockwaveEffect:
	var e := ShockwaveEffect.new()
	e.storm = storm_
	if storm_:
		e._flash_c = Color.WHITE
		e._gold = Color("bfe6ff")
		e._amber = Color("2166e8")
	e.radius = ring_radius
	e.add_to_group(&"shockwave")
	var ground := parent.get_tree().get_first_node_in_group(&"farm_land") as Node
	if ground and ground.get_parent():
		ground.get_parent().add_child(e)
		ground.get_parent().move_child(e, ground.get_index() + 1)
	else:
		parent.add_child(e)
	e.global_position = at.round()
	var top := Node2D.new()
	top.z_index = 2
	parent.add_child(top)
	top.global_position = at.round()
	e._sparks(top)
	e.tree_exiting.connect(top.queue_free)
	return e


func _ready() -> void:
	_rng.randomize()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# Cracks: 7-9 jagged lines out from the centre.
	var n := _rng.randi_range(7, 9)
	for i in n:
		var ang := TAU * (i + _rng.randf_range(-0.3, 0.3)) / n
		var length := _rng.randf_range(10.0, 20.0)
		var pts: Array = [Vector2.ZERO]
		var p := Vector2.ZERO
		var steps := 4
		for s in steps:
			var a := ang + _rng.randf_range(-0.45, 0.45)
			p += Vector2(cos(a), sin(a) * SQUASH) * (length / steps)
			pts.append(p)
		_cracks.append(pts)
	# Chunks of earth and stone thrown up and out.
	for i in 26 if not storm else 58:
		var a := _rng.randf() * TAU
		var speed := _rng.randf_range(30.0, 95.0 if not storm else 130.0)
		_chunks.append({"p": Vector2(cos(a), sin(a) * SQUASH) * _rng.randf_range(2.0, 6.0),
			"v": Vector2(cos(a), sin(a) * SQUASH) * speed, "z": 0.0, "vz": _rng.randf_range(60.0, 130.0 if not storm else 210.0),
			"c": CHUNKS[_rng.randi() % CHUNKS.size()], "s": 1 + int(_rng.randf() < 0.55) + int(storm and _rng.randf() < 0.3), "bounced": false})
	_dust_ring()


func _process(delta: float) -> void:
	_t += delta
	for c: Dictionary in _chunks:
		if c["z"] <= 0.0 and c["bounced"] and c["vz"] <= 0.0:
			c["v"] = c["v"].move_toward(Vector2.ZERO, 200.0 * delta)
		else:
			c["vz"] -= 420.0 * delta
			c["z"] += c["vz"] * delta
			if c["z"] <= 0.0:
				c["z"] = 0.0
				if not c["bounced"]:
					c["bounced"] = true
					c["vz"] = absf(c["vz"]) * 0.3
					c["v"] *= 0.45
				else:
					c["vz"] = 0.0
		c["p"] += c["v"] * delta
	if _t >= LIFE:
		queue_free()
	queue_redraw()


func _draw() -> void:
	# 1. The flash at the impact.
	if _t < 0.14:
		var k := 1.0 - _t / 0.14
		_ellipse_fill(Vector2.ZERO, 6.0 + 6.0 * (1.0 - k), Color(_flash_c, k))
		_ellipse_fill(Vector2.ZERO, 3.0 + 3.0 * (1.0 - k), Color(1, 1, 1, k))
	# 2. Cracks: grow in fast, stay, fade.
	var crack_k := clampf(_t / 0.09, 0.0, 1.0)
	var crack_a := 1.0 if _t < 0.9 else clampf(1.0 - (_t - 0.9) / 0.6, 0.0, 1.0)
	for pts: Array in _cracks:
		var segs := int(ceil((pts.size() - 1) * crack_k))
		for s in segs:
			_line(pts[s] + Vector2(0, 1), pts[s + 1] + Vector2(0, 1), Color(CRACK_EDGE, crack_a * 0.7))
			_line(pts[s], pts[s + 1], Color(CRACK, crack_a))
		if _t < 0.25: # glowing seams just after the hit
			for s in segs:
				_line(pts[s], pts[s + 1], Color(_amber, (1.0 - _t / 0.25) * 0.8))
	# 3. The main ring: races out, thick and bright, thinning and fading.
	if _t < RING_TIME + 0.12:
		var k := clampf(_t / RING_TIME, 0.0, 1.0)
		var e := 1.0 - pow(1.0 - k, 3.0)
		var r := 4.0 + (radius - 4.0) * e
		var a := 1.0 - clampf((_t - RING_TIME * 0.5) / (RING_TIME * 0.5 + 0.12), 0.0, 1.0)
		var thick := int(round(lerpf(4.0, 1.0, k)))
		for i in thick:
			_ellipse(Vector2.ZERO, r - i, (_gold if i == 0 else _amber).lerp(_flash_c, 0.3 if i == 0 else 0.0) * Color(1, 1, 1, a))
		_ellipse(Vector2.ZERO, r + 1, Color(_flash_c, a * 0.6))
	# 4. The echo ring, a beat behind, pale and wider.
	var et := _t - 0.09
	if et > 0.0 and et < RING_TIME + 0.2:
		var k := clampf(et / (RING_TIME + 0.1), 0.0, 1.0)
		var r := 3.0 + (radius * 1.25 - 3.0) * (1.0 - pow(1.0 - k, 2.0))
		_ellipse(Vector2.ZERO, r, Color(ECHO, (1.0 - k) * 0.55))
	# 5. Thrown chunks with their shadows.
	var chunk_a := 1.0 if _t < 1.0 else clampf(1.0 - (_t - 1.0) / 0.5, 0.0, 1.0)
	for c: Dictionary in _chunks:
		var p: Vector2 = (c["p"] as Vector2).round()
		var s: int = c["s"]
		if c["z"] > 0.5:
			draw_rect(Rect2(p, Vector2(s, 1)), Color(0, 0, 0, 0.3 * chunk_a))
		draw_rect(Rect2(p - Vector2(0, round(c["z"])), Vector2(s, s)), Color(c["c"], chunk_a))


## A one-pixel ellipse outline (radius r across, r * SQUASH deep), plotted on whole pixels.
func _ellipse(center: Vector2, r: float, c: Color) -> void:
	if r < 0.5 or c.a <= 0.01:
		return
	var steps := int(max(16.0, r * 5.0))
	var last := Vector2(INF, INF)
	for i in steps:
		var a := TAU * i / steps
		var p := (center + Vector2(cos(a) * r, sin(a) * r * SQUASH)).round()
		if p != last:
			draw_rect(Rect2(p, Vector2.ONE), c)
			last = p


func _ellipse_fill(center: Vector2, r: float, c: Color) -> void:
	var ry := r * SQUASH
	for y in range(int(-ceil(ry)), int(ceil(ry)) + 1):
		var half := r * sqrt(maxf(1.0 - pow(y / maxf(ry, 0.01), 2.0), 0.0))
		if half >= 0.5:
			draw_rect(Rect2(Vector2(round(center.x - half), center.y + y), Vector2(round(half * 2.0), 1)), c)


func _line(a: Vector2, b: Vector2, c: Color) -> void:
	var n := int(maxf(absf(b.x - a.x), absf(b.y - a.y)))
	for i in n + 1:
		draw_rect(Rect2(a.lerp(b, float(i) / maxf(n, 1)).round(), Vector2.ONE), c)


## Dust clouds pushed out along the ground in a ring.
func _dust_ring() -> void:
	var p := CPUParticles2D.new()
	var points := PackedVector2Array()
	var normals := PackedVector2Array()
	for i in 20:
		var a := TAU * i / 20.0
		var d := Vector2(cos(a), sin(a) * SQUASH)
		points.append(d * 5.0)
		normals.append(d.normalized())
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_DIRECTED_POINTS
	p.emission_points = points
	p.emission_normals = normals
	p.texture = DUST
	p.amount = 40
	p.one_shot = true
	p.explosiveness = 0.95
	p.lifetime = 0.9
	p.spread = 8.0
	p.initial_velocity_min = 55.0
	p.initial_velocity_max = 85.0
	p.damping_min = 90.0
	p.damping_max = 120.0
	p.gravity = Vector2(0, -6)
	p.scale_amount_min = 1.4
	p.scale_amount_max = 2.4
	var fade := Gradient.new()
	fade.set_color(0, Color(0.78, 0.68, 0.52, 0.95))
	fade.add_point(0.4, Color(0.7, 0.6, 0.46, 0.7))
	fade.set_color(fade.get_point_count() - 1, Color(0.6, 0.52, 0.4, 0.0))
	p.color_ramp = fade
	add_child(p)
	p.emitting = true


## Sparks fountaining up from the shield's strike, and golden motes rising slowly after (on `host`,
## the characters' layer).
func _sparks(host: Node2D) -> void:
	var motes := CPUParticles2D.new()
	motes.amount = 18
	motes.one_shot = true
	motes.explosiveness = 0.7
	motes.lifetime = 1.1
	motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	motes.emission_rect_extents = Vector2(radius * 0.6, radius * 0.3)
	motes.direction = Vector2(0, -1)
	motes.spread = 15.0
	motes.initial_velocity_min = 8.0
	motes.initial_velocity_max = 22.0
	motes.gravity = Vector2(0, -6)
	var glow := Gradient.new()
	glow.set_color(0, Color(_gold, 0.0))
	glow.add_point(0.2, Color(_gold, 0.9))
	glow.set_color(glow.get_point_count() - 1, Color(_amber, 0.0))
	motes.color_ramp = glow
	host.add_child(motes)
	motes.emitting = true
	var p := CPUParticles2D.new()
	p.amount = 30
	p.one_shot = true
	p.explosiveness = 1.0
	p.lifetime = 0.55
	p.direction = Vector2(0, -1)
	p.spread = 70.0
	p.initial_velocity_min = 60.0
	p.initial_velocity_max = 140.0
	p.gravity = Vector2(0, 300)
	p.damping_min = 30.0
	p.damping_max = 60.0
	p.scale_amount_min = 1.0
	p.scale_amount_max = 1.0
	var ramp := Gradient.new()
	ramp.set_color(0, _flash_c)
	ramp.add_point(0.35, _gold)
	ramp.set_color(ramp.get_point_count() - 1, Color(_amber, 0.0))
	p.color_ramp = ramp
	p.position = Vector2(0, -2)
	host.add_child(p)
	p.emitting = true
