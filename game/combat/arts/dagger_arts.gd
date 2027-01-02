class_name DaggerArts
extends WeaponArt
## The two daggers' eight skills (docs/arts.md "Dual Daggers"): his blades leave marks, he is never where he was, and when he snaps his fingers the marks open.

const SHADE := Color(0.34, 0.22, 0.58, 0.74)


class Knife:
	extends RefCounted
	var at: Vector2
	var way: Vector2
	var state: int = 0 ## 0 flies, 1 sticks, 2 is called, 3 comes home
	var left: float = 0.0 ## px it still flies; called: s it still trembles
	var late: float = 0.0
	var stuck: Monster
	var off: Vector2
	var had: Array[Monster] = []
	var speed: float = 0.0
	var was: Vector2


var _knives: Array[Knife] = []
var _home: bool = false
var _until: float = 0.0
var _double: Double
var _path: Array[Array] = [] ## Between Heartbeats: [foe, which way the cut goes]
var _clock: float = 0.0
var _next: int = 0
var _had: Dictionary = {}
var _doomed: Array[Monster] = []
var _shadows: Array[Double] = []
var _place := Vector2.ZERO
var _far: float = 0.0
var _puffs: Array[Dictionary] = [] ## the smoke: {"at", "r", "t", "life", "drift"}
var _echoing: bool = false


func _enough() -> float: return 1.0
func _stays() -> float: return maxf(_until - _t, 0.9)


func _step(delta: float) -> void:
	if not is_instance_valid(knight):
		queue_free()
		return
	if not _knives.is_empty():
		_fly(delta)
	match attack.art:
		&"dagger/heartbeats": _beat(delta)
		&"dagger/wheel": _roll(delta)
		&"dagger/last_breath": _hold_breath(delta)
		&"dagger/jar": _billow(delta)
		&"dagger/three": _three_go_on(delta)


# ---------------------------------------------------------------- 1 Seven Ravens, and Come Home

func ravens() -> void:
	_until = n("stay", 6.0) + 1.0
	add_to_group(&"ravens_%d" % knight.get_instance_id())
	sound(&"dash_whoosh", -2.0)


func _at_frame(f: int) -> void:
	match attack.art:
		&"dagger/ravens":
			if f == 3:
				_throw()
		&"dagger/home":
			if f == 2:
				_call_home()
		&"dagger/jar":
			if f == 2:
				_break_jar()
		&"dagger/three":
			if f == 3:
				_become_three()
		&"dagger/last_breath":
			if f == 4:
				_snap()
		&"dagger/back":
			if f == 1:
				_get_behind()


func _throw() -> void:
	var many := int(n("knives", 7))
	var spread := deg_to_rad(n("spread", 72.0))
	sound(&"blade_cut", -4.0)
	sound(&"wings_flap", -5.0)
	for i in many:
		var k := Knife.new()
		k.way = aim.rotated((i - (many - 1) / 2.0) * spread / maxf(many - 1, 1))
		k.at = global_position + k.way * 10.0
		k.was = k.at
		k.left = n("far", 150.0) * _rng.randf_range(0.86, 1.0)
		k.speed = 520.0
		k.late = absf(i - (many - 1) / 2.0) * 0.012
		_knives.append(k)
	for i in 6:
		fx().gust(global_position + aim * 8.0 + Vector2(0, 2), _rng.randf_range(6, 12), aim.rotated(_rng.randf_range(-0.7, 0.7)) * 160.0, 0.16, 12.0)


## He calls them: whoever threw them on this PC sends them back.
func home() -> void:
	sound(&"wings_flap", -3.0)


func _call_home() -> void:
	for node in get_tree().get_nodes_in_group(&"ravens_%d" % knight.get_instance_id()):
		(node as DaggerArts)._come_home(attack)
	sound(&"dash_whoosh", -1.0)


func _come_home(with: AttackData) -> void:
	attack = with # (from here on it is that skill's harm)
	_home = true
	_until = _t + 2.0
	var i := 0
	for k: Knife in _knives:
		k.state = 2
		k.late = 0.07 + 0.02 * i
		k.had.clear()
		i += 1


func _fly(delta: float) -> void:
	for k: Knife in _knives.duplicate():
		k.was = k.at
		if k.stuck and (not is_instance_valid(k.stuck) or k.stuck.state == Monster.State.DEAD):
			k.stuck = null
		match k.state:
			0:
				k.late -= delta
				if k.late > 0.0:
					continue
				var step := minf(k.speed * delta, k.left)
				k.left -= step
				var to := k.at + k.way * step
				var hit := _first_on(k, to)
				if hit:
					k.stuck = hit
					k.at = hit.hurt_box().get_center() - k.way * 3.0 + Vector2(_rng.randf_range(-3, 3), 6)
					k.off = k.at - hit.global_position
					k.state = 1
					deal(hit, 1.0, global_position)
					fx().burst(stuff(), k.at, 8.0, k.way, 0.35)
					sound(&"blade_cut", -12.0)
				elif k.left <= 0.5 or _wall(k.at, to):
					k.state = 1
					fx().burst(&"steel", k.at, 1.0, -k.way, 0.15)
					sound(&"pluck", -14.0)
				else:
					k.at = to
					if _rng.randf() < 20.0 * delta:
						fx().puff(stuff(), k.at, 9.0, -k.way, 0.35, 1.0)
			1:
				if k.stuck:
					k.at = k.stuck.global_position + k.off
				if not _home and _t > _until - 0.8:
					_knives.erase(k)
					fx().burst(&"steel", k.at, 2.0, Vector2.ZERO, 0.12)
			2:
				k.late -= delta
				if k.late <= 0.0:
					k.state = 3
					k.speed = 160.0
					k.stuck = null
			3:
				k.speed = minf(k.speed + 2600.0 * delta, 640.0)
				var to_him := knight.drawn_position() - k.at
				k.way = k.way.lerp(to_him.normalized(), 1.0 - exp(-14.0 * delta)).normalized() if to_him.length() > 30.0 else to_him.normalized()
				var to := k.at + k.way * minf(k.speed * delta, to_him.length())
				for m in foes_near(k.at, n("wide", 9.0)):
					if m not in k.had:
						k.had.append(m)
						deal(m, n("home_share", 1.0), k.at - k.way * 10.0, int(_had.get(m, 0)) > 0)
						_had[m] = int(_had.get(m, 0)) + 1
						slit(m.hurt_box().get_center(), k.way, 9.0, 0.2, 1.0)
						fx().burst(stuff(), m.global_position + Vector2(0, 1), 8.0, k.way, 0.4)
				k.at = to
				if to_him.length() < 12.0:
					_knives.erase(k)
					sound(&"pluck", -9.0)
					fx().burst(&"steel", k.at, 9.0, Vector2.ZERO, 0.12)
	queue_redraw()


func _first_on(k: Knife, to: Vector2) -> Monster:
	for m in foes_near(to, 5.0):
		if m not in k.had:
			k.had.append(m)
			return m
	return null


func _wall(a: Vector2, b: Vector2) -> bool:
	var q := PhysicsRayQueryParameters2D.create(a, b + (b - a).normalized() * 4.0, 1)
	return not get_world_2d().direct_space_state.intersect_ray(q).is_empty()


# ---------------------------------------------------------------- 2 Between Heartbeats

func heartbeats() -> void:
	var at := knight.global_position + aim * minf(knight._attack_at if knight._attack_at > 0.0 else 50.0, n("range", 120.0))
	var found := foes_near(at, n("round", 78.0))
	if found.is_empty():
		found = foes_near(knight.global_position + aim * 40.0, 60.0)
	var cuts := int(n("cuts", 8))
	if found.size() == 1:
		cuts = mini(cuts, int(n("cuts_alone", 5)))
	_until = 1.6
	sound(&"dash_whoosh", 0.0)
	if found.is_empty(): # nobody there: he is simply at the other end
		ghost(knight.global_position, 0.35)
		var from := knight.global_position
		if _deals:
			knight._move_way = aim
			knight._blink(70.0)
		streak(from + Vector2(0, -9), knight.global_position + Vector2(0, -9), 0.3)
		return
	# from one to the next, always the nearest he hasn't had; then once more round
	var left := found.duplicate()
	var here := knight.global_position
	while _path.size() < cuts:
		if left.is_empty():
			left = found.duplicate()
		left.sort_custom(func(a: Monster, b: Monster) -> bool: return a.global_position.distance_squared_to(here) < b.global_position.distance_squared_to(here))
		var m: Monster = left.pop_front()
		if not _path.is_empty() and _path[-1][0] == m and not left.is_empty():
			var other: Monster = left.pop_front()
			left.push_front(m)
			m = other
		_path.append([m, Vector2.from_angle(_path.size() * 2.4 + 0.5)])
		here = m.global_position
		if _deals: # for them the heart stands still
			m._hitstop = maxf(m._hitstop, 0.5)
	untouched(0.75)
	ghost(knight.global_position, 0.5)
	hide_him(true)


func _beat(delta: float) -> void:
	if _path.is_empty() or _far < 0.0:
		return
	_clock -= delta
	if _next < _path.size():
		if _clock > 0.0:
			return
		_clock = n("beat", 0.05)
		var m: Variant = _path[_next][0]
		var way: Vector2 = _path[_next][1]
		_next += 1
		if not is_instance_valid(m):
			return
		var was := knight.drawn_position()
		var spot_ := beside(m, way)
		if spot_ != Vector2.INF:
			put_him(spot_)
			face(-way if _next % 2 == 0 else way)
		var middle: Vector2 = (m as Monster).hurt_box().get_center()
		if _next > 1:
			streak((_path[_next - 2][0] as Monster).hurt_box().get_center() if is_instance_valid(_path[_next - 2][0]) else was + Vector2(0, -9), middle, 0.34)
		else:
			streak(global_position + Vector2(0, -9), middle, 0.34)
		if _next % 2 == 1:
			ghost(knight.global_position, 0.22, Color(0.3, 0.2, 0.5, 0.6))
		sound(&"blade_cut", -13.0)
		_had[m] = int(_had.get(m, 0)) + 1
		if _next == _path.size():
			_clock = n("silence", 0.13)
			hide_him(false)
			global_position = knight.global_position
			dust(knight.global_position, 6, 12.0)
		return
	if _clock > 0.0:
		return
	# and now all of it opens
	_far = -1.0
	var i := 0
	for m: Variant in _had:
		if not is_instance_valid(m):
			continue
		var cuts: int = _had[m]
		var middle: Vector2 = (m as Monster).hurt_box().get_center()
		for c in cuts:
			slit(middle + Vector2(_rng.randf_range(-3, 3), _rng.randf_range(-4, 4)), Vector2.from_angle(c * 2.1 + i), 13.0 + 3.0 * (c % 2), 0.3)
		fx().burst(stuff(), (m as Monster).global_position + Vector2(0, 1), 9.0, Vector2.ZERO, 0.7)
		deal(m, cuts * (1.0 if _had.size() > 1 else n("alone", 0.9)))
		i += 1
	shine(Vector2(0, -8), 1.1)
	element_sound(-7.0)
	sound(&"execution", -7.0)
	knight.shake_camera(2.2)
	knight.hitstop(0.05)


# ---------------------------------------------------------------- 3 Razor Wheel

func wheel() -> void:
	_until = 1.3
	sound(&"dash_whoosh", 0.0)


func _roll(delta: float) -> void:
	var from := 2.0
	var to := 9.0
	if is_over() or now() > to:
		if _double:
			_double.queue_free()
			_double = null
			hide_him(false)
			dust(knight.global_position, 8, 13.0, aim)
		return
	if now() < from:
		return
	untouched(0.06)
	if _double == null:
		_double = Double.make(knight, true, Color.WHITE)
		_double.off = Vector2(0, -2)
		hide_him(true)
	var way := 1.0 if aim.x >= 0.0 else -1.0
	_double.turn += way * TAU * 4.2 * delta
	_place = knight.drawn_position()
	_clock -= delta
	_line_dust(delta)
	if _clock <= 0.0: # once round: everybody it touches
		_clock = n("turn", 0.105)
		sound(&"blade_cut", -10.0)
		for m in foes_near(knight.global_position + aim * 5.0, n("wide", 17.0)):
			var again := int(_had.get(m, 0))
			_had[m] = again + 1
			deal(m, 1.0, knight.global_position - aim * 6.0, again > 0)
			if _deals and not m.data.is_boss: # it takes them along
				m.be_marked(null, n("drags", 190.0), m.global_position - aim * 10.0)
			fx().burst(stuff(), m.global_position + Vector2(0, 1), 9.0, aim.rotated(_rng.randf_range(-1.2, 1.2)), 0.5)
			slit(m.hurt_box().get_center(), aim.orthogonal() + aim * 0.4, 10.0, 0.16, 1.2)
	queue_redraw()


func _line_dust(delta: float) -> void:
	if _rng.randf() < 40.0 * delta:
		fx().burst(&"steel", knight.drawn_position() + Vector2(_rng.randf_range(-3, 3), 2), 1.0, -aim, 0.1)
		dust(knight.drawn_position() - aim * 5.0, 1, 8.0, -aim)
	if element != &"":
		fx().puff(element, knight.drawn_position() - aim * 6.0, 9.0, -aim, 0.6, 26.0 * delta)


# ---------------------------------------------------------------- 4 Last Breath

func last_breath() -> void:
	_until = 2.0
	var marks := Marks.of(knight)
	_doomed = marks.all(knight.global_position, n("range", 230.0))
	if _doomed.is_empty(): # nobody carries one yet: those about him get one, here and now
		for m in foes_near(knight.global_position, n("round", 70.0)):
			if _deals:
				marks.add(m, 1)
			_doomed.append(m)
	sound(&"guard_ready", -12.0)
	for m in _doomed:
		if _deals and not m.data.is_boss:
			m._hitstop = maxf(m._hitstop, n("hush", 0.55))


func _hold_breath(_delta: float) -> void:
	if now() < 4.0 and not is_over():
		queue_redraw() # the threads


func _snap() -> void:
	sound(&"twig_snap", 2.0)
	sound(&"execution", -5.0)
	var marks := Marks.of(knight)
	var killed := 0
	var i := 0
	for m in _doomed:
		if not is_instance_valid(m) or m.state == Monster.State.DEAD:
			continue
		var many := maxi(marks.take(m), 1)
		var full := many >= marks.most() and marks.most() > 0
		var middle := m.hurt_box().get_center()
		for c in many:
			slit(middle + Vector2(0, (c - many / 2.0) * 2.5), Vector2.from_angle(c * 1.9 + i * 0.7), 10.0 + 2.0 * many, 0.34)
		fx().burst(stuff(), m.global_position + Vector2(0, 1), 9.0, Vector2.ZERO, 0.5 + 0.2 * many)
		if full:
			wave(m.global_position, 5.0, 30.0, 0.34, 7.0)
			for o in foes_near(m.global_position, n("spill", 30.0)):
				if o != m:
					deal(o, n("spill_share", 0.9), m.global_position, true)
		deal(m, many)
		if m.state == Monster.State.DEAD:
			killed += 1
		i += 1
	_doomed.clear()
	if i > 0:
		shine(Vector2(0, -8), 1.3)
		knight.shake_camera(2.8)
		element_sound(-6.0)
	if _deals and killed > 0: # each one that falls: he breathes sooner
		var own := knight.weapon_class().skills.find(String(attack.id)) if knight.weapon_class() else -1
		if own >= 0:
			knight._skill_rest[String(attack.id)] = maxf(float(knight._skill_rest.get(String(attack.id), 0.0)) - killed * n("breath", 1.5), 1.0)


# ---------------------------------------------------------------- 5 Shadow Left Behind, and Trade Places

func left_behind() -> void:
	_until = n("stay", 5.0)
	_place = knight.global_position
	_double = Double.make(knight, false, SHADE)
	_double.global_position = _place
	add_to_group(&"shadow_%d" % knight.get_instance_id())
	smoke(_place, 9, 12.0)
	untouched(0.3)
	sound(&"dash_whoosh", 0.0)
	tree_exiting.connect(func() -> void:
		if is_instance_valid(_double):
			smoke(_double.global_position, 6, 10.0)
			_double.queue_free())


func trade() -> void:
	_until = 1.0
	untouched(0.35)
	for node in get_tree().get_nodes_in_group(&"shadow_%d" % knight.get_instance_id()):
		var it := node as DaggerArts
		if not is_instance_valid(it._double):
			continue
		var here := knight.global_position
		var there := it._double.global_position
		streak(here + Vector2(0, -9), there + Vector2(0, -9), 0.3)
		put_him(there)
		it._double.global_position = here
		it._place = here
		it._until = it._t + 0.35
		for at: Vector2 in [here, there]:
			smoke(at, 11, 15.0)
			wave(at, 4.0, 22.0, 0.3, 5.0, 9.0, 0.0, &"dark")
		for m in foes_near(here, n("round", 34.0)): # they stand there with their mouths open
			if _deals:
				m.be_marked(load("res://data/status/pinned.tres") as StatusEffectData, 0.0, here)
		sound(&"wings_flap", -2.0)
		return


# ---------------------------------------------------------------- 6 At Your Back

func back() -> void:
	_until = 1.0
	untouched(0.35)


func _get_behind() -> void:
	var was := knight.global_position
	var at := was + aim * minf(maxf(knight._attack_at, 20.0), n("range", 170.0))
	var m: Monster = null
	for f in foes_near(at, 60.0):
		if f.global_position.distance_to(was) <= n("range", 170.0) + 20.0:
			m = f
			break
	ghost(was, 0.35)
	smoke(was, 9, 13.0)
	if m == null:
		knight._move_way = aim
		if _deals:
			knight._blink(minf(at.distance_to(was), 100.0))
	else:
		var spot_ := beside(m, -m.looks(), 7.0)
		if spot_ != Vector2.INF:
			put_him(spot_)
			face(m.global_position - spot_)
		if _deals:
			Marks.of(knight).add(m, int(n("marks", 2)))
			m._hitstop = maxf(m._hitstop, 0.25)
		slit(m.hurt_box().get_center() + Vector2(0, -4), Vector2.RIGHT, 8.0, 0.25, 0.8)
	if _deals and attack.gives:
		knight.receive_boon(attack.gives, knight)
	streak(was + Vector2(0, -9), knight.global_position + Vector2(0, -9), 0.28)
	smoke(knight.global_position, 8, 11.0)
	sound(&"wings_flap", -4.0)


# ---------------------------------------------------------------- 7 Night in a Jar

func jar() -> void:
	_until = n("stay", 5.0) + 1.2
	_place = knight.global_position + aim * minf(knight._attack_at if knight._attack_at > 12.0 else 0.0, n("range", 120.0))
	_far = -1.0


func _break_jar() -> void:
	_clock = 0.16
	_far = 0.0 # it is in the air
	sound(&"dash_whoosh", -6.0)


func _billow(delta: float) -> void:
	if _far < 0.0:
		return
	if _clock > 0.0:
		_clock -= delta
		if _clock <= 0.0:
			sound(&"rock_break", -7.0)
			sound(&"guard_ready", -14.0)
			fx().burst(&"earth", _place, 2.0, Vector2.ZERO, 0.3)
			wave(_place, 5.0, n("round", 50.0), 0.45, 9.0, 9.0, 0.0, &"dark")
			for i in 26:
				var a := Vector2.from_angle(i * 2.39996) * sqrt((i + 0.5) / 26.0)
				_puffs.append({"at": a, "r": _rng.randf_range(6.0, 11.0), "t": -0.01 * i, "drift": _rng.randf() * TAU})
			_next = 0
		queue_redraw()
		return
	_far += delta
	var stay := n("stay", 5.0)
	queue_redraw()
	if _far > stay:
		return
	_next += 1
	if _next % 6 != 0:
		return
	var inside := ((knight.global_position - _place) * Vector2(1, 1.3)).length() < n("round", 50.0)
	if inside:
		knight.unseen = maxf(knight.unseen, 0.5)
		if _deals and attack.gives:
			knight.receive_boon(attack.gives, knight)
	if _deals:
		for m in foes_near(_place, n("round", 50.0)):
			m.be_marked(attack.status_effects[0] if not attack.status_effects.is_empty() else null, 0.0, _place)


# ---------------------------------------------------------------- 8 Three of Me

func three() -> void:
	_until = n("stay", 8.0) + 1.0


func _become_three() -> void:
	_clock = n("stay", 8.0)
	for side: float in [-1.0, 1.0]:
		_shadows.append(Double.make(knight, true, SHADE))
	smoke(knight.global_position, 14, 20.0)
	wave(knight.drawn_position(), 5.0, 30.0, 0.4, 7.0, 9.0, 0.0, &"dark")
	sound(&"wings_flap", 0.0)
	sound(&"storm_field", -14.0)
	_far = 0.0
	if _deals:
		knight.struck_foe.connect(_echo)


func _three_go_on(delta: float) -> void:
	if _shadows.is_empty():
		return
	_clock -= delta
	_far = minf(_far + delta * 5.0, 1.0)
	var side := knight._attack_aim if knight.is_attacking() else Player.facing_vector(knight.facing)
	side = side.orthogonal()
	for i in 2:
		var to := (Vector2(side.x, side.y * 0.8) * (25.0 if i == 0 else -25.0) - side.orthogonal() * -7.0) * _far
		_shadows[i].off = _shadows[i].off.lerp(to, 1.0 - exp(-11.0 * delta))
		_shadows[i].modulate.a = SHADE.a * clampf(_clock * 2.0, 0.0, 1.0) * (1.0 - knight.modulate.a * 0.0)
		_shadows[i].visible = not _hidden and knight.modulate.a > 0.5
		if _rng.randf() < 7.0 * delta:
			smoke(_shadows[i].global_position, 1, 6.0)
	if _clock <= 0.0 or not is_instance_valid(knight) or not knight.combat_stance:
		for s in _shadows:
			smoke(s.global_position, 8, 10.0)
			s.queue_free()
		_shadows.clear()
		_until = _t + 0.5


func _echo(m: Monster, a: AttackData, harm: float) -> void:
	if _echoing or _shadows.is_empty() or a == attack or harm <= 0.0:
		return
	for i in 2:
		later(0.09 + 0.07 * i, func() -> void:
			if not is_instance_valid(m) or m.state == Monster.State.DEAD or _shadows.size() < 2:
				return
			_echoing = true
			var h := AttackResolver.hit(m, a, _weapon, knight, _shadows[i].global_position, knight.equipment.total(&"offense"), 0, null, {"told": [n("share", 0.3), true]})
			_echoing = false
			var middle := m.hurt_box().get_center()
			slit(middle, (middle - _shadows[i].global_position).rotated(0.8 if i == 0 else -0.8), 10.0, 0.2, 1.0)
			if h.health_damage > 0.0:
				fx().puff(&"dark", m.global_position, 9.0, Vector2.ZERO, 0.6, 2.0))


func _exit_tree() -> void:
	super()
	for s in _shadows:
		if is_instance_valid(s):
			s.queue_free()
	if _double and is_instance_valid(_double):
		_double.queue_free()


# ---------------------------------------------------------------- drawing

func _draw() -> void:
	super()
	var c := tone()
	for k: Knife in _knives:
		_draw_knife(k, c)
	match attack.art:
		&"dagger/wheel":
			if _double and is_instance_valid(_double):
				_draw_wheel(c)
		&"dagger/last_breath":
			if now() < 4.0 and not is_over():
				_draw_threads(c)
		&"dagger/jar":
			_draw_night()


## The knives are his own: the picture he has in his hand, small, its point ahead (or in the ground).
func _draw_knife(k: Knife, c: Color) -> void:
	if k.late > 0.0 and k.state == 0:
		return
	var at := k.at - global_position
	var up := Vector2(0, -9) if k.state in [0, 3] else Vector2(0, -2)
	var turn_ := k.way.angle()
	if k.state == 1 and k.stuck == null:
		turn_ = PI * 0.5 + 0.35 * signf(k.way.x + 0.01)
		draw_rect(Rect2((at + Vector2(-2, 0)).round(), Vector2(5, 1)), Color(0, 0, 0, 0.3))
	elif k.state == 2:
		turn_ += sin(_t * 90.0 + k.at.x) * 0.25
	if k.state in [0, 3]:
		var back := k.way * -1.0
		for i in 15:
			draw_rect(Rect2((at + up + back * (i + 4)).round(), Vector2.ONE), Color(Color.WHITE if i < 4 else c, 0.75 * (1.0 - i / 15.0)))
	var picture := knight.rig.main_hand.texture
	if picture == null:
		picture = _weapon.held_texture if _weapon else null
	if picture:
		draw_set_transform((at + up).round(), turn_ + PI / 4.0, Vector2.ONE * 0.8)
		draw_texture(picture, -picture.get_size() / 2.0)
		draw_set_transform(Vector2.ZERO)
	if k.state == 1 and not _home and _t > 0.5: # a glint: it can be called
		if fmod(_t * 1.6 + k.at.x * 0.13, 1.0) < 0.12:
			draw_rect(Rect2((at + up + Vector2(0, -4)).round(), Vector2.ONE), Color.WHITE)


## The saw: two bows of light that run round him.
func _draw_wheel(c: Color) -> void:
	var mid := _double.global_position + Double.MIDDLE - global_position
	var r := n("wide", 17.0) + 1.0
	for arm in 2:
		var head := _double.turn * 1.0 + PI * arm
		for i in 34:
			var a := head - i * 0.055 * signf(aim.x + 0.01)
			var k := 1.0 - i / 34.0
			for w in 3 if k > 0.5 else 2 if k > 0.25 else 1:
				draw_rect(Rect2((mid + Vector2.from_angle(a) * (r - w)).round(), Vector2.ONE), Color(Color.WHITE if w == 0 else c, k * (0.95 - 0.25 * w)))


## From his hand a thread to everybody who carries a mark; it grows taut.
func _draw_threads(c: Color) -> void:
	var hand := knight.rig.main_hand.global_position - global_position
	var taut := clampf(now() / 4.0, 0.0, 1.0)
	for m in _doomed:
		if not is_instance_valid(m):
			continue
		var to := m.hurt_box().get_center() - global_position
		var long := hand.distance_to(to)
		var d := 0.0
		while d < long * minf(taut * 3.0, 1.0):
			var k := d / long
			var p := hand.lerp(to, k) + Vector2(0, sin(k * PI) * 9.0 * (1.0 - taut) + sin(k * 26.0 + _t * 40.0) * 0.8 * taut)
			if int(d) % 3 != 0:
				draw_rect(Rect2(p.round(), Vector2.ONE), Color(c.lerp(Color.WHITE, taut), 0.35 + 0.45 * taut))
			d += 1.0


func _draw_night() -> void:
	if _far == 0.0 and _clock > 0.0: # the jar in the air
		var k := 1.0 - _clock / 0.16
		var p := Vector2(0, -12).lerp(_place - global_position, k) + Vector2(0, -sin(k * PI) * 16.0)
		draw_rect(Rect2(p.round() - Vector2(2, 2), Vector2(4, 4)), Color("3a2b4e"))
		draw_rect(Rect2(p.round() - Vector2(1, 3), Vector2(2, 1)), Color("c9a86a"))
		return
	var r := n("round", 50.0)
	var stay := n("stay", 5.0)
	for b in _puffs:
		var t := _far + float(b["t"])
		if t < 0.0:
			continue
		var a := smoothstep(0.0, 0.18, t) * (1.0 - smoothstep(stay - 0.8, stay + 0.1, t))
		if a <= 0.01:
			continue
		var at: Vector2 = b["at"]
		var grow := 1.0 - exp(-7.0 * t)
		var p := _place - global_position + Vector2(at.x, at.y * 0.72) * r * grow + Vector2(sin(t * 0.8 + float(b["drift"])) * 3.0, cos(t * 0.6 + float(b["drift"])) * 1.6 - 3.0)
		var size := float(b["r"]) * (0.5 + 0.5 * grow)
		_cloud(p, size, Color(0.10, 0.07, 0.17, 0.34 * a))
		_cloud(p + Vector2(-1, -2), size * 0.62, Color(0.27, 0.21, 0.38, 0.24 * a))


func _cloud(at: Vector2, r: float, c: Color) -> void:
	var p := at.round()
	var tall := int(r * 0.8)
	for y in range(-tall, tall + 1):
		var half := roundf(sqrt(maxf(1.0 - float(y * y) / maxf(tall * tall, 1.0), 0.0)) * r)
		if half > 0.0:
			draw_rect(Rect2(p + Vector2(-half, y), Vector2(half * 2.0, 1)), c)
