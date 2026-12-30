class_name ImpactFx
extends Node2D
## What a landed hit looks like on the target, scaled by how hard it was (`strength`, about 0.5 for a
## light shield jab up to 2+ for a heavy cut or a finisher):
##   slash / pierce — a bright one-frame cut line across the target, white-gold sparks thrown along the
##                    swing, a short red-orange glint (health damage);
##   blunt          — a pale shock ring popping outward round the target and dust (stagger / poise);
##   fire           — embers;
##   lightning      — small crooked bolts jumping off the wound;
##   frost, earth, holy, dark, blood, nature, wind, bone, poison, water — a few specks of that element (Elements): ice chips and drops fall, light and shadow drift up;
##   metal          — white-hot sparks bouncing off armor (AttackData.armor_sparks), beside the hit's own;
##   sunder         — its armor gives: steel chips flung out and falling, a cracked plate for a beat.
## Pixel-drawn, frees itself. ImpactFx.spawn(parent, at, dir, kind, strength).

const LIFE := 0.35
const SPARK := Color("fff3c4")
const HOT := Color("ffb347")
const RING := Color("d8ecff")

var kind: StringName = &"slash"
var strength: float = 1.0
var dir: Vector2 = Vector2.RIGHT
var _t: float = 0.0
var _bits: Array = [] # metal, sunder: [from, speed, seconds]


static func spawn(parent: Node, at: Vector2, direction: Vector2, damage_kind: StringName, power: float) -> ImpactFx:
	var fx := ImpactFx.new()
	fx.kind = damage_kind
	fx.strength = clampf(power, 0.3, 3.0)
	fx.dir = direction.normalized() if direction != Vector2.ZERO else Vector2.RIGHT
	fx.z_index = 4
	parent.add_child(fx)
	fx.global_position = at.round()
	return fx


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if kind in [&"metal", &"sunder", &"lightning"]: # drawn here, on whole pixels
		_throw()
		return
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = int(6 + 7 * strength)
	match kind:
		&"blunt":
			p.lifetime = 0.45
			p.direction = Vector2(0, -0.3)
			p.spread = 180.0
			p.initial_velocity_min = 15.0
			p.initial_velocity_max = 30.0 + 15.0 * strength
			p.damping_min = 60.0
			p.damping_max = 90.0
			p.gravity = Vector2(0, 20)
			p.scale_amount_min = 1.0
			p.scale_amount_max = 2.0
			p.color_ramp = _ramp(Color(0.78, 0.7, 0.58, 0.9), Color(0.65, 0.58, 0.48, 0.0))
		&"fire":
			p.lifetime = 0.6
			p.direction = Vector2(0, -1)
			p.spread = 60.0
			p.initial_velocity_min = 20.0
			p.initial_velocity_max = 55.0
			p.gravity = Vector2(0, -30)
			p.color_ramp = _ramp(Color(1.0, 0.85, 0.3), Color(0.9, 0.2, 0.05, 0.0))
		&"frost", &"earth", &"blood", &"bone", &"water", &"nature", &"poison":
			p.lifetime = 0.45
			p.direction = Vector2(dir.x, -0.8)
			p.spread = 50.0
			p.initial_velocity_min = 25.0
			p.initial_velocity_max = 60.0 + 15.0 * strength
			p.gravity = Vector2(0, 210)
			var c := Elements.color(kind)
			p.color_ramp = _ramp(c.lightened(0.45) if kind == &"frost" else c.darkened(0.1), Color(c.darkened(0.45), 0.2))
		&"holy", &"dark", &"wind":
			p.lifetime = 0.6
			p.direction = Vector2(0, -1)
			p.spread = 120.0
			p.initial_velocity_min = 10.0
			p.initial_velocity_max = 38.0
			p.damping_min = 30.0
			p.damping_max = 60.0
			p.gravity = Vector2(0, -22)
			p.color_ramp = _ramp(Elements.color(kind).lightened(0.3), Color(Elements.color(kind).darkened(0.35), 0.0))
		_:
			p.lifetime = 0.3
			p.direction = dir
			p.spread = 35.0
			p.initial_velocity_min = 50.0
			p.initial_velocity_max = 90.0 + 40.0 * strength
			p.damping_min = 150.0
			p.damping_max = 250.0
			p.gravity = Vector2(0, 120)
			p.color_ramp = _ramp(SPARK, Color(HOT, 0.0))
	p.finished.connect(p.queue_free)
	add_child(p)
	p.emitting = true


func _throw() -> void:
	if kind == &"lightning": # short bolts jumping off the wound, each a few crooked steps
		for i in 3 + int(strength * 2.0):
			var way := Vector2.from_angle(randf() * TAU)
			var bolt: Array[Vector2] = [Vector2.ZERO]
			for q in randi_range(3, 5):
				way = way.rotated(randf_range(-0.9, 0.9))
				bolt.append(bolt[-1] + way * randf_range(2.5, 5.0))
			_bits.append([bolt, randf_range(0.0, 0.1), randf_range(0.07, 0.13)])
		return
	var metal := kind == &"metal"
	for i in (int(9 + 5 * strength) if metal else 9):
		var way := (-dir * 0.8 + Vector2(0, -0.9)).normalized() if metal else Vector2.UP
		way = way.rotated(randf_range(-0.95, 0.95) if metal else randf_range(-1.4, 1.4))
		_bits.append([way * randf_range(1.0, 4.0), way * (randf_range(60.0, 150.0) if metal else randf_range(30.0, 75.0)), randf_range(0.16, LIFE)])


func _process(delta: float) -> void:
	_t += delta
	if _t >= LIFE:
		queue_free()
	queue_redraw()


func _draw() -> void:
	match kind:
		&"blunt": # a ring popping outward, a beat of white at its centre
			var k := clampf(_t / 0.22, 0.0, 1.0)
			var r := (4.0 + 9.0 * strength) * (1.0 - pow(1.0 - k, 2.0))
			var a := 1.0 - k
			if a > 0.0:
				_ring(r, Color(RING, a))
				_ring(r - 1.0, Color(Color.WHITE, a * 0.5))
			if _t < 0.06:
				draw_rect(Rect2(-1, -1, 3, 3), Color.WHITE)
		&"metal": # white-hot streaks that cool as they fall
			for b: Array in _bits:
				var k := _t / float(b[2])
				if k < 1.0:
					var v := (b[1] as Vector2) + Vector2(0, 330.0 * _t)
					var at := (b[0] as Vector2) + (b[1] as Vector2) * _t + Vector2(0, 165.0 * _t * _t)
					_line(at - v * 0.022, at, Color(HOT.lerp(Color("c2441c"), k), 1.0 - k * 0.6))
					draw_rect(Rect2(at.round(), Vector2.ONE), Color.WHITE.lerp(HOT, k))
		&"lightning":
			for b: Array in _bits:
				var t := _t - float(b[1])
				if t >= 0.0 and t < float(b[2]):
					var bolt: Array[Vector2] = b[0]
					var a := 1.0 - t / float(b[2]) * 0.5
					for q in range(1, bolt.size()):
						_line(bolt[q - 1] + Vector2.DOWN, bolt[q] + Vector2.DOWN, Color(0.38, 0.33, 0.95, a * 0.55))
						_line(bolt[q - 1], bolt[q], Color(0.96, 0.94, 1.0, a))
		&"sunder": # a small plate that splits, its chips flung out and falling
			if _t < 0.18:
				var gap := int(_t / 0.045)
				for i in 6:
					var h: int = [2, 3, 3, 3, 2, 1][i]
					draw_rect(Rect2(-1 - gap - h, i - 4, h, 1), Color("dbe4ec") if i < 2 else Color("a9b7c4"))
					draw_rect(Rect2(1 + gap + i % 2, i - 4 + gap / 2, h, 1), Color("8696a6") if i < 4 else Color("5f6e80"))
			for b: Array in _bits:
				var k := _t / float(b[2])
				if k < 1.0:
					var at := (b[0] as Vector2) + (b[1] as Vector2) * _t + Vector2(0, 130.0 * _t * _t)
					draw_rect(Rect2(at.round(), Vector2(2, 1) if int(_t * 30.0) % 2 == 0 else Vector2(1, 2)), Color(Color("c3ccd6").lerp(Color("5d6874"), k), 1.0 - k * k))
		_: # a bright cut across the target, perpendicular-ish to the swing, gone in a few frames
			if _t < 0.1:
				var a := 1.0 - _t / 0.1
				var across := dir.rotated(PI * 0.5 + 0.35)
				var half := 4.0 + 4.0 * strength
				_line(-across * half, across * half, Color(Color.WHITE, a))
				_line(-across * half + dir, across * half + dir, Color(HOT, a * 0.6))
			if _t < 0.05:
				draw_rect(Rect2(-2, -2, 5, 5), Color(SPARK, 0.9))


func _ring(r: float, c: Color) -> void:
	if r < 0.5:
		return
	var steps := int(maxf(12.0, r * 6.0))
	var last := Vector2(INF, INF)
	for i in steps:
		var a := TAU * i / steps
		var p := Vector2(cos(a) * r, sin(a) * r * 0.75).round()
		if p != last:
			draw_rect(Rect2(p, Vector2.ONE), c)
			last = p


func _line(a: Vector2, b: Vector2, c: Color) -> void:
	var n := int(maxf(absf(b.x - a.x), absf(b.y - a.y)))
	for i in n + 1:
		draw_rect(Rect2(a.lerp(b, float(i) / maxf(n, 1)).round(), Vector2.ONE), c)


static func _ramp(from: Color, to: Color) -> Gradient:
	var g := Gradient.new()
	g.set_color(0, from)
	g.set_color(1, to)
	return g
