class_name PinningThrust
extends SkillFx
## Pinning Thrust (key 6, docs/combat.md): what is seen of it. A narrow needle of light runs out of the sword's point as far as the blow reaches, thin
## lines beside it, a star where it goes in; nothing wide: it is for one foe. With an element the needle is made of it, and what it brings works in the
## one that was hit (`attack.field`, `zone_tick` s later, on him alone).

const THRUST := 4.0
const SEEN := 0.30 ## s the needle is there
const UP := 8.0

var _hit_at := Vector2.INF
var _who: Monster
var _out: float = -1.0 ## s since the thrust
var _far: float = 0.0


static func start(p: Player, a: AttackData) -> SkillFx:
	return PinningThrust.new().begin(p, a)


func _begin() -> void:
	z_index = 2


func _enough() -> float: return THRUST + 1.0


func _at_frame(f: int) -> void:
	match f:
		2:
			dust(global_position - aim * 7.0, 3, 6.0)
		3: # it gathers at the point
			var tip := _tip()
			for i in 6:
				var a := TAU * i / 6.0
				fx().gust(Vector2(tip.x, global_position.y) + Vector2.from_angle(a) * 9.0, global_position.y - tip.y, -Vector2.from_angle(a) * 55.0, 0.14, 5.0)
			knight.rig.main_hand.add_child(GlintFx.new())
		4:
			_out = 0.0
			_far = attack.reach
			sound(&"pin_thrust", -2.0)
			element_sound(-13.0)
			dust(global_position - aim * 9.0, 5, 11.0, -aim)
		5:
			_land()


func _tip() -> Vector2:
	var h := knight.rig.main_hand
	if h == null or h.texture == null:
		return global_position + aim * 12.0 + Vector2(0, -UP)
	return h.global_transform * (h.offset + (Vector2(1, 1) if h.flip_h else Vector2(h.texture.get_width() - 1, 1)))


## Who was it? The first in the line; the needle ends in him.
func _land() -> void:
	var found := AttackResolver.targets(get_tree(), attack, global_position + Vector2(0, -6), aim)
	if not is_instance_valid(knight):
		return
	if not knight.remote and knight.last_swing_hits == 0:
		found.clear()
	if found.is_empty():
		fx().puff(stuff(), global_position + aim * _far, UP, aim, 0.9, 6.0)
		return
	_who = found[0]
	_hit_at = _who.hurt_box().get_center()
	_far = clampf((_hit_at - global_position - Vector2(0, -UP)).dot(aim) + 7.0, 14.0, attack.reach)
	var foot := Vector2(_hit_at.x, _who.global_position.y)
	fx().burst(stuff(), foot, foot.y - _hit_at.y, aim, 1.0)
	for i in 7: # out behind him
		fx().gust(foot + aim.orthogonal() * _rng.randf_range(-5, 5), foot.y - _hit_at.y + _rng.randf_range(-4, 4), aim * _rng.randf_range(60, 120), 0.2, _rng.randf_range(6, 14))
	shine(_hit_at - global_position, 0.9)
	if attack.field:
		later(attack.field.zone_tick, _afterwards)


func _afterwards() -> void:
	if not is_instance_valid(_who) or _who.state == Monster.State.DEAD:
		return
	var at := _who.global_position
	match element:
		&"lightning": # the needle was the way down for it
			fx().bolt(at + Vector2(_rng.randf_range(-6, 6), 0), 130.0, at, 6.0, 0.2, 0.1)
			fx().bolt(at + Vector2(_rng.randf_range(-6, 6), 0), 130.0, at, 6.0, 0.14, 0.14)
			sound(&"storm_bolt", -9.0)
		&"earth":
			for i in 3:
				fx().source(&"earth", at + Vector2.from_angle(TAU * i / 3.0) * 7.0, 2.0, 0.35, 1.0)
			sound(&"spell_stone", -10.0)
		&"nature":
			fx().source(&"nature", at, 7.0, 1.2, 0.8)
			sound(&"spell_roots", -9.0)
		&"wind":
			fx().source(&"wind", at, 5.0, 0.5, 0.9)
		&"holy":
			for i in 3:
				fx().ray(at + Vector2(-5 + 5 * i, 1), 34.0 - 6.0 * absf(i - 1))
			sound(&"spell_holy", -12.0)
		&"dark":
			fx().hole(at, 9.0, 7.0, 0.5)
			sound(&"spell_dark", -11.0)
		&"water":
			wave(at - global_position + position, 4.0, 22.0, 0.4, 6.0)
		&"fire", &"frost", &"poison":
			fx().source(element, at, 4.0, 0.5, 0.8)
	shine(at - global_position + Vector2(0, -8), 0.8)
	# (the shadow draws him to the sword, all the others leave him where he is)
	strike_one(_who, at + aim * 20.0 if element == &"dark" else global_position)


func _step(delta: float) -> void:
	if _out < 0.0:
		return
	_out += delta
	if element != &"" and _out < 0.12:
		for i in 3:
			fx().puff(element, global_position + aim * _rng.randf_range(10.0, _far) + aim.orthogonal() * _rng.randf_range(-2, 2), UP, aim, 0.55, 55.0 * delta)
	queue_redraw()


func _draw() -> void:
	if _out < 0.0 or _out > SEEN:
		return
	var k := _out / SEEN
	var tone: Array = Bits.TONES[&"steel"] if element == &"" else []
	var mid := Color("dfe9f5") if tone else Elements.color(element).lightened(0.25)
	var deep := Color("8fa4bf") if tone else Elements.color(element)
	var side := aim.orthogonal()
	var from := Vector2(0, -UP) + aim * 9.0
	var front := lerpf(9.0, _far, 1.0 - pow(1.0 - minf(k * 4.0, 1.0), 3.0)) # there at once
	var back := lerpf(6.0, _far, smoothstep(0.25, 1.0, k)) # and it thins out from behind
	# the outer lines, shorter, a little later
	for i in 4:
		var off: float = [3.0, -3.0, 5.0, -5.0][i]
		var late := 0.05 + 0.05 * (i / 2)
		var a := lerpf(10.0, _far * 0.9, smoothstep(0.1 + late, 0.95, k))
		var b := lerpf(9.0, _far * (0.86 - 0.12 * (i / 2)), minf(maxf(k - late, 0.0) * 4.0, 1.0))
		_line(from + side * off * (1.0 - 0.25 * b / _far), a - 9.0, b - 9.0, Color(deep, 0.55 * (1.0 - k)), 1.0, i + 2)
	# the needle: broad in the middle, sharp at both ends
	var wide := 2.6 * (1.0 - smoothstep(0.3, 1.0, k))
	for o in range(-3, 4):
		if absf(o) > wide:
			continue
		var in_ := 1.0 - absf(o) / 4.0
		var a := lerpf(front, back, in_) if back < front else front
		_line(from + side * o, a - 9.0, lerpf(back, front, 0.4 + 0.6 * in_) - 9.0, Color(Color.WHITE if o == 0 else mid if absf(o) == 1 else deep, (1.0 - k * 0.6) * (1.0 if o == 0 else 0.75)), 1.0, 0)
	if k < 0.4:
		var tip := (from + aim * (front - 9.0)).round()
		var s := roundf(lerpf(6.0, 2.0, k * 2.5))
		draw_rect(Rect2(tip - Vector2(s, 0), Vector2(s * 2 + 1, 1)), Color(1, 1, 1, 0.9))
		draw_rect(Rect2(tip - Vector2(0, s), Vector2(1, s * 2 + 1)), Color(1, 1, 1, 0.9))


## Whole pixels along the aim, from `a` to `b`; `gaps` > 0: broken.
func _line(from: Vector2, a: float, b: float, c: Color, wide: float, gaps: int) -> void:
	var step := 1.0 / maxf(absf(aim.x), absf(aim.y))
	var at := a
	var n := 0
	while at < b:
		n += 1
		if gaps == 0 or (n + gaps * 5) % 9 > 1:
			draw_rect(Rect2((from + aim * at).round(), Vector2(wide, wide)), c)
		at += step
