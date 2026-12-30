class_name Execution
extends SkillFx
## Execution (key 8, docs/combat.md): what is seen of it. Light is drawn into the raised blade; then one tall cut straight down, many fine lines in it;
## the ground gives: rings, cracks, dust, stones. Against a foe whose poise is broken (looked at just before the blow lands: `open`) all of it is larger
## and a second cut of light goes through him. With an element the cut is made of it, and it comes up once more round where the blade struck
## (`attack.field`, every zone_tick; on an open foe it stands taller).

const FALL := 6.0
const LAND := 7
const SEEN := 0.42
const LINES := 12
const R := 32.0

var open: bool = false ## somebody with broken poise is before the blade
var _cut: float = -1.0
var _next: float = 0.0
var _seed: Array[float] = []


static func start(p: Player, a: AttackData) -> SkillFx:
	return Execution.new().begin(p, a)


func _begin() -> void:
	z_index = 2
	for i in LINES:
		_seed.append(_rng.randf())


func _enough() -> float: return LAND


func _stays() -> float: return 1.0


func _at_frame(f: int) -> void:
	match f:
		2:
			knight.rig.main_hand.add_child(GlintFx.new())
		4:
			dust(global_position - aim * 4.0, 5, 9.0, -aim)
			knight.play_sound(&"dash_whoosh")
		5:
			_look()
		6:
			_look()
			_cut = 0.0
			sound(&"execution", 0.0)
		LAND:
			_land()


func _look() -> void:
	for m in AttackResolver.targets(get_tree(), attack, global_position + Vector2(0, -6), aim):
		open = open or m.is_broken()


func _land() -> void:
	var at := global_position + aim * 20.0
	var big := 1.35 if open else 1.0
	var on_ground := position + Vector2(aim.x, aim.y) * 20.0
	ShockwaveEffect.spawn(get_parent(), at, 24.0 * big, 0.32)
	wave(on_ground, 6.0, 30.0 * big, 0.36, 9.0)
	fx().burst(stuff(), at, 4.0, aim, 1.3 * big)
	fx().burst(&"steel", at, 4.0, Vector2.ZERO, 1.2 * big)
	dust(at, 6, 18.0 * big)
	if element in [&"earth", &"bone"]: # (the shockwave throws up some of its own)
		stones(at, 8, 0.7 * big)
	shine(aim * 20.0 + Vector2(0, -6), 1.25 * big)
	element_sound(-7.0)
	if open:
		wave(on_ground, 4.0, 48.0, 0.5, 6.0, 9.0, 0.08, &"steel")
		knight.shake_camera(attack.camera_shake * 1.5)
		knight.hitstop(attack.hitstop * 1.5)
		sound(&"shield_break", -9.0)
		for i in 8:
			var way := Vector2.from_angle(TAU * i / 8.0 + 0.2)
			fx().gust(at + way * 8.0, 9.0, way * 110.0, 0.22, 16.0)
	if attack.field:
		var ticks := maxi(roundi(attack.field.zone_duration / attack.field.zone_tick), 1)
		for i in ticks:
			later(attack.field.zone_tick * (i + 1), _again.bind(at, i))
		fx().source(element, at.round(), 9.0, maxf(attack.field.zone_duration, 0.35), 1.0 * big)


## The element comes up round the place.
func _again(at: Vector2, i: int) -> void:
	var here := at - global_position + position
	match element:
		&"frost", &"earth", &"bone":
			for j in 6:
				fx().source(element, (at + Vector2.from_angle(TAU * j / 6.0) * Vector2(1, SQUASH) * attack.field.reach * 0.7).round(), 2.0, 0.3, 0.9)
		&"lightning":
			for j in 2:
				fx().bolt(at + Vector2(_rng.randf_range(-10, 10), 0), 140.0, at + Vector2(_rng.randf_range(-6, 6), 0), 0.0, 0.2, 0.1)
			sound(&"storm_bolt", -8.0)
		&"holy":
			for j in 5:
				fx().ray(at + Vector2(-12 + 6 * j, 2), 44.0 - 7.0 * absf(j - 2))
		&"dark":
			fx().hole(at, 8.0, 11.0, 0.55)
		&"wind":
			for j in 6:
				fx().swirl(at, 3.0 + 5.0 * j, 9.0 + 2.0 * j, 11.0, 8.0, 0.5, 15.0, &"gust", 0.35)
		&"water":
			wave(here, 8.0, attack.field.reach + 6.0, 0.5, 11.0)
	if element in [&"fire", &"poison", &"blood", &"nature"]:
		wave(here, 6.0, attack.field.reach, 0.4, 7.0)
	if i == 0:
		shine(at - global_position, 0.9)
	strike(at, aim)


func _step(delta: float) -> void:
	if not is_over() and now() > 1.6 and now() < 5.6: # light runs into the raised blade
		_next -= delta
		if _next <= 0.0:
			_next = 0.035
			var h := knight.rig.main_hand
			if h and h.texture:
				var tip := h.global_transform * (h.offset + (Vector2(1, 1) if h.flip_h else Vector2(h.texture.get_width() - 1, 1)))
				var a := Vector2.from_angle(_rng.randf() * TAU)
				fx().gust(Vector2(tip.x, global_position.y) + Vector2(a.x, 0) * 15.0, global_position.y - tip.y - a.y * 15.0, -a * Vector2(70, 0), 0.18, 5.0)
				fx().puff(stuff(), Vector2(tip.x, global_position.y + 1), global_position.y - tip.y, Vector2.ZERO, 0.3, 0.8)
	if _cut >= 0.0:
		_cut += delta
		queue_redraw()


## The cut: a tall bow from behind his head over him and down before him, of fine lines that follow each other.
func _draw() -> void:
	if _cut < 0.0 or _cut > SEEN:
		return
	var k := _cut / SEEN
	var c: Color = Elements.color(element) if element != &"" else Color("9db4d2")
	var big := 1.16 if open else 1.0
	var bow_ := aim.orthogonal() * lerpf(7.0, 15.0, absf(aim.y)) # it bends out to his right, so it is a bow from every side
	var middle := Vector2(0, -11)
	var head := lerpf(124.0, -30.0, 1.0 - pow(1.0 - minf(k * 3.4, 1.0), 2.0)) # the blade: there almost at once
	var shut := smoothstep(0.22, 1.0, k) # and it runs out from behind
	for i in LINES:
		var out := float(i) / (LINES - 1) # 0 the edge, 1 within
		var r := (R - i) * big
		var tail := lerpf(154.0, 40.0 + 60.0 * _seed[i], sqrt(out))
		var end := minf(head + tail * (1.0 - shut), 124.0)
		var strong := (1.0 - smoothstep(0.45, 1.0, k)) * (1.0 - 0.72 * out)
		var tone := Color.WHITE if i < 2 else c.lightened(0.5 - 0.5 * out)
		var a := head + 3.0 * out
		var step := 46.0 / r
		while a < end:
			var b := (a - head) / maxf(end - head, 1.0)
			var way := deg_to_rad(a)
			var p := middle + aim * cos(way) * r + Vector2(0, -sin(way) * r) + bow_ * sin(way + 0.6)
			var grain := 1.0 if i < 3 else 0.55 + 0.45 * sin(a * 0.11 + _seed[i] * 20.0)
			draw_rect(Rect2(p.round(), Vector2(1, 1)), Color(tone, strong * grain * (1.0 - b * b)))
			a += step
