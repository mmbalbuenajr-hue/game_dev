class_name WeaponFx
extends SkillFx
## What is seen of the later weapon classes' attacks and skills (docs/weapons.md "Looks"): one kit for all, put together by AttackData.show. Everything hangs on where the
## weapon really is (CharacterRig.weapon_way), so the light and the steel are one: an arc follows the blade whatever clip it is in, a quake starts where it lands.
##   arc, spin: a bow of it along the blade's way.         slam, heavy: the ground gives where it comes down (heavy: the weapon draws light in first).
##   line: the ground breaks open in a line.               rise: it flies up with the blade.
##   thrust: a long thin streak to the point.              flurry: a small ring at the fist for every blow.
##   rush: dust, after-images, lines of air.               boon: rings and motes, a call.
##   loose: the bow lets go.                               cast: light gathers on the staff.
## Manny's word: rich, clean, detailed, flowing naturally, never hiding the fighters; one strong moment, then calm.

const FAST := 0.0042 ## s a quake takes for one px

var _arc: SpellArc
var _arcs: bool = false
var _head: float = 0.0
var _was: float = INF
var _gone_round: float = 0.0
var _went: float = 1.0
var _arc_left: float = 0.0
var _ghost: float = 0.0
var _line: float = 0.0
var _streak: float = -1.0
var _mark: SpellGround
var _mark_t: float = -1.0
var _reach: float = 40.0


static func start(p: Player, a: AttackData) -> SkillFx:
	return WeaponFx.new().begin(p, a)


func _begin() -> void:
	name = "WeaponFx"
	z_index = 2
	_reach = attack.reach * (1.0 + knight.boons.modifier(&"reach") if attack.shape == AttackData.Shape.LINE else 1.0)
	_arcs = attack.show in [&"arc", &"spin"]
	if attack.show in [&"rush"]:
		sound(&"dash_whoosh", -3.0)
		dust(global_position - _way() * 4.0, 8, 13.0, -_way())
		wave(position, 6.0, 19.0, 0.26, 5.0, 1.1, 0.0, &"steel")
		if element != &"":
			element_sound(-14.0)
			fx().burst(element, global_position, 5.0, -_way(), 0.7)


func _enough() -> float: return float(_first())
func _stays() -> float: return 1.5 if _mark_t >= 0.0 else 0.8


func _way() -> Vector2:
	return knight._move_way


func _first() -> int:
	return attack.hit_frames[0] if not attack.hit_frames.is_empty() else 3


func _last_hit() -> int:
	return attack.hit_frames[-1] if not attack.hit_frames.is_empty() else 3


## Where the weapon's point is: on the ground below it, and how high over that.
func tip(share: float = 1.0) -> Array:
	var h := knight.rig.main_hand
	if h == null or h.texture == null:
		return [global_position + aim * 12.0, 10.0]
	var t := h.global_transform * ((h.offset + (Vector2(1, 1) if h.flip_h else Vector2(h.texture.get_width() - 1, 1))) * share)
	var rig := CharacterRig.of(knight)
	var high := 10.0
	if rig and rig.has_way():
		high = clampf(rig._pose[CharacterMoves.HAND_R].z * 26.5 + rig.weapon_way().z * 26.0 * share, 0.0, 60.0)
	return [Vector2(t.x, t.y + high), high]


func _at_frame(f: int) -> void:
	if attack.hit_frames.has(f):
		match attack.show:
			&"flurry":
				_knuckle(f == _last_hit())
			&"thrust":
				_thrust()
			&"rise":
				_rise()
	if f == _last_hit() and attack.damage_scale > 0.0:
		match attack.show:
			&"slam":
				_land(attack.show_size)
			&"heavy":
				_land(attack.show_size * 1.3)
				knight.shake_camera(attack.camera_shake)
			&"line":
				_quake()
			&"arc", &"spin":
				element_sound(-9.0)
				shine(aim * 16.0 + Vector2(0, -6), 0.9)
	if f == 3 and attack.show == &"boon":
		pass
	for e: StringName in attack.events.get(f, []):
		match e:
			&"glint":
				knight.rig.main_hand.add_child(GlintFx.new())
			&"give":
				if attack.show == &"boon":
					_call()
			&"land":
				_come_down()
			&"step":
				dust(global_position + _way() * 3.0, 5, 9.0)


# ---------------------------------------------------------------- one thing each

func _knuckle(last: bool) -> void:
	var left := (attack.hit_frames.find(int(now())) % 2) == 1
	var hand := knight.rig.off_hand if left and knight.rig.off_hand.texture else knight.rig.main_hand
	var at := hand.global_position + aim * 4.0
	var foot := global_position.y + 2.0 + aim.y * 6.0
	var p := 1.15 if last else 0.5
	fx().burst(stuff(), Vector2(at.x, foot), foot - at.y, aim, p)
	var a := wave(position + aim * 9.0, 3.0, (22.0 if last else 13.0) * attack.show_size, 0.3 if last else 0.16, 6.0 if last else 4.0, 1.0 if not last else 1.5)
	a.most *= 1.0 if last else 0.7
	for i in 2 if not last else 5:
		fx().gust(Vector2(at.x, foot) + aim.orthogonal() * _rng.randf_range(-5, 5), foot - at.y + _rng.randf_range(-3, 3), aim * _rng.randf_range(70.0, 130.0), 0.13, 10.0)
	if last:
		shine(aim * 14.0 + Vector2(0, -8), 0.9)
		element_sound(-9.0)


func _thrust() -> void:
	_streak = 0.0
	var at := global_position + aim * (_reach - 4.0)
	fx().burst(stuff(), at + Vector2(0, 2), 9.0, aim, 0.9 * attack.show_size)
	for i in int(5 * attack.show_size):
		fx().gust(global_position + aim * _rng.randf_range(10.0, 24.0) + aim.orthogonal() * _rng.randf_range(-4.0, 4.0) + Vector2(0, 2), 9.0 + _rng.randf_range(-3, 3), aim * _rng.randf_range(150.0, 240.0), 0.2, 16.0)
	shine(aim * _reach * 0.7 + Vector2(0, -8), 0.8)
	element_sound(-10.0)
	dust(global_position - aim * 5.0, 4, 8.0, -aim)
	if attack.show_size > 1.2: # a whole line of them
		for i in 5:
			var far := _reach * (i + 1) / 5.0
			later(far * 0.0016, func() -> void: fx().burst(stuff(), global_position + aim * far + Vector2(0, 2), 8.0, aim.rotated(1.4 if i % 2 else -1.4), 0.55))


func _rise() -> void:
	var at := global_position + aim * 17.0 + Vector2(0, 2)
	for i in 6:
		later(0.022 * i, func() -> void: fx().burst(stuff(), at - aim * 1.5 * i, 4.0 + 8.0 * i, Vector2.ZERO, 0.75 - 0.07 * i))
	for i in 7:
		var g := fx().gust(at + aim.orthogonal() * (i - 3) * 2.5, 4.0 + 3.0 * i, aim * 8.0, 0.3, 12.0)
		g.vz = 130.0 - 10.0 * absf(i - 3)
	wave(position + aim * 15.0, 4.0, 24.0 * attack.show_size, 0.34, 6.0)
	dust(at, 7, 12.0)
	if element in [&"", &"earth", &"bone"]:
		stones(at, 7, 0.9)
	shine(aim * 14.0 + Vector2(0, -16), 1.0)
	element_sound(-8.0)


func _where() -> Vector2:
	return aim * (attack.ahead if attack.ahead > 0.0 else minf(attack.reach * 0.62, 25.0))


func _land(big: float) -> void:
	var off := _where()
	var at := global_position + off
	ShockwaveEffect.spawn(get_parent(), at, 24.0 * big, 0.35)
	wave(position + off, 6.0, 31.0 * big, 0.38, 9.0)
	if big > 1.15:
		wave(position + off, 5.0, 40.0 * big, 0.5, 4.0, 9.0, 0.09, &"steel").most = 0.35
	fx().burst(stuff(), at, 4.0, aim, 1.25 * big)
	fx().burst(&"steel", at, 4.0, Vector2.ZERO, 1.0 * big)
	dust(at, int(7 * big), 18.0 * big)
	stones(at, int(8 * big), 0.75 * big)
	shine(off + Vector2(0, -6), 1.2 * big)
	element_sound(-7.0)
	if element != &"":
		for i in 5:
			fx().source(element, (at + Vector2.from_angle(TAU * i / 5.0) * Vector2(1, SQUASH) * 15.0 * big).round(), 4.0, 0.7, 0.75, 0.04 * i)
		_lay(at, 24.0 * big)


func _lay(at: Vector2, far: float, long: float = 0.0) -> void:
	_mark = SpellGround.lay(self, element if element != &"" else &"earth", at, far, aim if long > 0.0 else Vector2.ZERO, long)
	_mark_t = 0.0
	tree_exiting.connect(func() -> void:
		if is_instance_valid(_mark):
			_mark.queue_free())


func _quake() -> void:
	var off := aim * 14.0
	_land(0.72)
	if is_instance_valid(_mark):
		_mark.queue_free()
	var far := attack.reach - 12.0
	_lay(global_position + off + Vector2(0, 2), 0.0, far)
	var n := int(far / 13.0)
	for i in n:
		var d := 10.0 + 13.0 * i
		var big := 1.0 - 0.35 * absf(float(i) / n - 0.45)
		later(d * FAST, func() -> void:
			var p := (global_position + off + aim * d + aim.orthogonal() * _rng.randf_range(-3.5, 3.5) + Vector2(0, 2)).round()
			if element == &"":
				stones(p, 4, 0.75 * big)
				fx().burst(&"earth", p, 2.0, Vector2.ZERO, 0.45 * big)
			else:
				fx().source(element, p, 4.0, 0.5, big)
				fx().burst(element, p, 3.0, aim, 0.5 * big)
				if i % 2 == 0:
					stones(p, 3, 0.6 * big)
			dust(p, 2, 9.0)
			if i % 3 == 0:
				sound(&"spell_stone", -13.0))


func _come_down() -> void:
	sound(&"trunk_knock", -6.0)
	knight.shake_camera(1.2)
	dust(global_position, 10, 13.0)
	wave(position, 5.0, 22.0, 0.3, 5.0, 9.0, 0.0, &"steel")
	if element != &"":
		fx().burst(element, global_position, 3.0, _way(), 0.55)


func _call() -> void:
	var far := maxf(attack.gives_radius, 34.0)
	element_sound(-11.0)
	wave(position, 7.0, far, 0.55, 6.0, 9.0, 0.0, &"steel")
	wave(position, 7.0, far * 0.9, 0.62, 7.0, 9.0, 0.08, &"holy" if element == &"" else element)
	dust(global_position, 9, 17.0)
	var b := fx()
	for i in 16:
		var a := Vector2.from_angle(TAU * i / 16.0)
		var m := b.add(Bits.Kind.DOT, global_position + a * Vector2(1, SQUASH) * _rng.randf_range(7.0, far * 0.6), _rng.randf_range(1.0, 12.0), _rng.randf_range(0.5, 1.0), 1.0, Bits.GLINT.get(element, &"gold"), 0.0)
		m.vz = _rng.randf_range(12.0, 30.0)
		m.sway = 2.0
	if element != &"":
		for i in 6:
			b.puff(element, global_position + spot(60.0 * i, 12.0), 9.0, aim.rotated(TAU * i / 6.0), 0.8, 2.0)
	if knight.rig.main_hand.texture:
		knight.rig.main_hand.add_child(GlintFx.new())
	shine(Vector2(0, -16), 1.0)


# ---------------------------------------------------------------- as it goes on

func _step(delta: float) -> void:
	if not is_over():
		match attack.show:
			&"heavy":
				if now() < _first() - 1.0:
					_draws_in(delta, 1.0 + now() / maxf(_first(), 1.0))
			&"cast", &"loose":
				if now() < _first():
					_draws_in(delta, 0.8)
			&"rush":
				_flies(delta)
	if _arcs:
		_follow(delta)
	if _streak >= 0.0:
		_streak += delta
		queue_redraw()
	if _mark_t >= 0.0 and is_instance_valid(_mark):
		_mark_t += delta
		_mark.tell(&"grown", clampf(_mark_t / (attack.reach * FAST if attack.show == &"line" else 0.12), 0.0, 1.0))
		_mark.tell(&"left", 1.0 - smoothstep(0.75, 1.45, _mark_t))


## Light runs into the weapon while he gathers himself.
func _draws_in(delta: float, much: float) -> void:
	_line -= delta
	if _line > 0.0:
		return
	_line = 0.04 / much
	var at := tip()
	var a := Vector2.from_angle(_rng.randf() * TAU)
	fx().gust(Vector2(at[0].x, at[0].y) + Vector2(a.x, 0) * 15.0, float(at[1]) - a.y * 15.0, -a * Vector2(70, 0), 0.18, 5.0)
	fx().puff(stuff(), at[0], at[1], Vector2.ZERO, 0.3, 0.8 * much)


func _flies(delta: float) -> void:
	if now() < attack.move_frames.x or now() > attack.move_frames.y + 0.6:
		return
	_ghost -= delta
	_line -= delta
	if _ghost <= 0.0:
		_ghost = 0.04
		knight._leave_ghost()
		ghost_of(knight.rig.main_hand, 0.16)
	if _line <= 0.0:
		_line = 0.02
		var w := _way()
		fx().gust(global_position - w * 8.0 + w.orthogonal() * _rng.randf_range(-9.0, 9.0), _rng.randf_range(2.0, 18.0), -w * 22.0, 0.2, _rng.randf_range(8.0, 17.0))
	if element != &"":
		fx().puff(element, global_position - _way() * 6.0, 8.0, -_way(), 0.6, 24.0 * delta)


## The bow goes exactly where the blade goes.
func _follow(delta: float) -> void:
	var rig := CharacterRig.of(knight) if is_instance_valid(knight) else null
	var frames := attack.trail_frames
	if not is_over() and rig and rig.has_way() and now() >= frames.x and now() <= frames.y + 0.99:
		var w := rig.weapon_way()
		var face := Player.facing_vector(StringName(SkeletonRig.facing_of(String(rig.shown))))
		var on_screen := face.angle() + atan2(w.x, w.y)
		var rel := wrapf(on_screen - aim.angle(), -PI, PI)
		if _was == INF:
			_head = rel
			_arc = SpellArc.make(get_parent(), element if element != &"" else &"steel", position, toward(), _reach * 1.02, 15.0 * attack.show_size if element != &"" else 11.0 * attack.show_size, 9.0)
			if element == &"":
				_arc.most = 0.8
		else:
			var d := wrapf(rel - _was, -PI, PI)
			_head += d
			if absf(d) > 0.002:
				_went = signf(d)
			_gone_round += absf(d)
		_was = rel
		_arc.place(position)
		_arc.turn(_head, _went, minf(_gone_round, 2.7))
		_arc.fade(1.0)
		_arc_left = 1.0
		_ghost -= delta
		if _ghost <= 0.0:
			_ghost = 0.03
			ghost_of(knight.rig.main_hand, 0.12)
		var at := tip()
		var out := aim.rotated(_head + 1.2 * _went)
		if element != &"":
			fx().puff(element, at[0], at[1], out, 0.7, 60.0 * delta)
		else:
			fx().puff(&"steel", at[0], at[1], out, 0.35, 10.0 * delta)
	elif _arc:
		_arc_left = maxf(_arc_left - delta * 3.4, 0.0)
		_arc.turn(_head, _went, minf(_gone_round, 2.7))
		_arc.fade(_arc_left)
		if _arc_left <= 0.0:
			_arc.queue_free()
			_arc = null


func _exit_tree() -> void:
	if is_instance_valid(_arc):
		_arc.queue_free()


## The thrust's streak: fine lines that run to the point and thin out from behind.
func _draw() -> void:
	if _streak < 0.0 or _streak > 0.26:
		return
	var k := _streak / 0.26
	var c: Color = Elements.color(element) if element != &"" else Color("a9bfdc")
	var side := aim.orthogonal()
	var head := lerpf(14.0, _reach + 3.0, minf(k * 5.0, 1.0))
	var back := lerpf(8.0, _reach, smoothstep(0.25, 1.0, k))
	var lines := 3 + int(2 * attack.show_size)
	for i in range(-lines, lines + 1):
		var out := absf(i) / (lines + 1.0)
		var d := back + out * 9.0
		var end := head - out * out * 26.0
		var tone := Color.WHITE if absi(i) < 2 else c.lightened(0.35)
		var wide := i * 1.15 * attack.show_size
		while d < end:
			var on := (d - back) / maxf(head - back, 1.0)
			var p := aim * d + side * wide * (1.0 - 0.75 * on) + Vector2(0, -9)
			draw_rect(Rect2(p.round(), Vector2.ONE), Color(tone, (1.0 - k) * (0.25 + 0.75 * on) * (1.0 - 0.6 * out)))
			d += 1.0
