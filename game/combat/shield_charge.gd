class_name ShieldCharge
extends SkillFx
## Shield Charge (key 5, docs/combat.md): what is seen of it. The air is pushed up into a bow before the shield, lines of speed run back past him, pale
## after-images of him and the shield, dust off his boots; he brakes in a spray of dirt. He harms nobody (Player._ram pushes them aside), so nothing of it
## looks like a blow: an attack with a `field` would still strike with it, as the first version did.
## With an element the bow is made of it, and it stays behind him or goes on ahead:
##   on his way (`WAY`): flames, frozen ground, venom, moss with roots, and his shadow that runs after him;
##   ahead when he stops (`AHEAD`): rock, a gust, bones, the wave he rode on;  sparks of the storm jump about him.

const WAY: Array[StringName] = [&"fire", &"frost", &"poison", &"nature", &"dark"]
const AHEAD: Array[StringName] = [&"earth", &"wind", &"bone", &"water", &"holy", &"blood"]
const RUN := 4.0
const RAM := 9.0

var _bow: SpellArc
var _bow2: SpellArc
var _from := Vector2.ZERO
var _ground: SpellGround
var _long: float = 0.0
var _next_line: float = 0.0
var _next_ghost: float = 0.0
var _next_dust: float = 0.0
var _next_thing: float = 8.0
var _had: int = 0
var _ran: bool = false


static func start(p: Player, a: AttackData) -> SkillFx:
	return ShieldCharge.new().begin(p, a)


func _begin() -> void:
	_from = global_position
	_bow = bow(19.0, 9.0, 1.05, 8.0)
	_bow2 = bow(24.0, 5.0, 0.8, 8.0, &"steel")


func _enough() -> float: return RAM


func _stays() -> float:
	return 0.9 if element in WAY else 0.6


func _at_frame(f: int) -> void:
	match f:
		2:
			dust(global_position - aim * 7.0, 4, 6.0)
			knight.rig.off_hand.add_child(GlintFx.new())
		4: # off he goes
			_ran = true
			_from = global_position
			sound(&"charge_rush", -3.0)
			element_sound(-12.0)
			dust(global_position - aim * 5.0, 7, 14.0, -aim)
			if element in WAY and element != &"dark":
				_ground = SpellGround.lay(self, element, global_position, 0.0, aim, attack.move_distance + 6.0)
		9:
			_stop()


func _step(delta: float) -> void:
	var run := smoothstep(RUN - 0.4, RUN + 0.8, now()) * (1.0 - smoothstep(RAM, RAM + 1.6, now())) if not is_over() else 0.0
	var beat := sin(_t * 34.0)
	for b: SpellArc in [_bow, _bow2]:
		if is_instance_valid(b):
			b.place(position + Vector2(aim.x, aim.y * SQUASH) * (2.0 if b == _bow else 4.0))
			b.fade(run * (0.95 if b == _bow else 0.5))
	_bow.tell(&"outer", 18.0 + 1.0 * beat)
	_bow2.tell(&"outer", 23.0 - 1.5 * beat)
	if run > 0.3:
		_rush(delta)
	if _ran and not is_over():
		_long = maxf(_long, (global_position - _from).dot(aim))
	if is_instance_valid(_ground):
		_ground.tell(&"grown", clampf(_long / (attack.move_distance + 6.0), 0.0, 1.0))
		_ground.tell(&"left", 1.0 - smoothstep(_burns(), _burns() + 0.5, _t_since_stop()))
	if element == &"lightning" and attack.field and _deals:
		var rammed := knight._swept if not is_over() else ([] as Array[Monster])
		while _had < rammed.size():
			if not rammed[_had] in struck:
				struck.append(rammed[_had])
			leap(rammed[_had], 1)
			_had += 1


func _t_since_stop() -> float:
	return maxf(_t - _stopped_at, 0.0) if _stopped_at >= 0.0 else 0.0

var _stopped_at: float = -1.0


func _burns() -> float:
	return attack.field.zone_duration if attack.field else 0.4


## While he runs: lines, after-images, dust, and what the element drops on the way.
func _rush(delta: float) -> void:
	_next_line -= delta
	_next_ghost -= delta
	_next_dust -= delta
	var side := aim.orthogonal()
	if _next_line <= 0.0:
		_next_line = 0.022
		var off := _rng.randf_range(-11.0, 11.0)
		fx().gust(global_position + side * off + aim * _rng.randf_range(-6.0, 12.0) * (1.0 - absf(off) / 16.0), _rng.randf_range(3.0, 20.0), -aim * 26.0, 0.2, _rng.randf_range(9.0, 20.0))
	if _next_ghost <= 0.0:
		_next_ghost = 0.05
		knight._leave_ghost()
		ghost_of(knight.rig.off_hand, 0.16)
	if _next_dust <= 0.0:
		_next_dust = 0.07
		dust(global_position - aim * 4.0 + side * _rng.randf_range(-4.0, 4.0), 2, 7.0, -aim)
	if element != &"":
		fx().puff(element, global_position + aim * 12.0 + side * _rng.randf_range(-9.0, 9.0), 9.0, -aim, 0.7, 26.0 * delta)
		if element == &"lightning" and _rng.randf() < delta * 16.0:
			var a := Vector2.from_angle(_rng.randf() * TAU) * 15.0
			fx().bolt(global_position + aim * 10.0, 9.0, global_position + a * Vector2(1, SQUASH), 1.0, 0.1)
		if element in WAY and _long > _next_thing:
			_next_thing += 11.0
			if element != &"dark":
				fx().source(element, (global_position - aim * 6.0 + side * _rng.randf_range(-3.0, 3.0)).round(), 4.0, maxf(_burns(), 0.5), 0.6)


## He rams the last of it into whoever is there, and brakes.
func _stop() -> void:
	_stopped_at = _t
	var front := global_position + aim * 15.0
	wave(position + Vector2(aim.x, aim.y * SQUASH) * 6.0, 12.0, 34.0, 0.32, 9.0, 1.1)
	wave(position + Vector2(aim.x, aim.y * SQUASH) * 6.0, 10.0, 42.0, 0.42, 5.0, 0.8, 0.05, &"steel")
	fx().burst(stuff(), front, 9.0, aim, 1.1)
	dust(global_position + aim * 6.0, 8, 13.0, aim)
	stones(global_position + aim * 9.0, 4, 0.35)
	shine(aim * 16.0 + Vector2(0, -8), 1.0)
	if attack.field == null:
		if element == &"dark":
			_shadow_runs(0.35)
		elif element in AHEAD:
			later(0.05, _strike_ahead)
		return
	if element in WAY:
		var ticks := maxi(roundi(attack.field.zone_duration / attack.field.zone_tick), 1)
		for i in ticks:
			later(attack.field.zone_tick * (i + 1), _strike_way)
		if element == &"dark":
			_shadow_runs(attack.field.zone_tick)
	elif element in AHEAD:
		later(attack.field.zone_tick, _strike_ahead)


func _strike_way() -> void:
	if element == &"dark":
		sound(&"charge_hit", -9.0)
	strike(_from, aim, false, _long + 14.0)


## Seven ghosts of him, violet, one after the other along the way he ran.
func _shadow_runs(ends: float) -> void:
	for i in 7:
		var at := _from + aim * _long * i / 6.0
		later(ends * i / 6.0, func() -> void:
			if not is_instance_valid(knight):
				return
			var rig := CharacterRig.of(knight)
			var g := rig.ghost() if rig else Node2D.new()
			g.position = at + knight.sprite.position # (it stands with its feet on `at`, as he does)
			g.modulate = Color(0.34, 0.14, 0.75, 0.75)
			get_parent().add_child(g)
			var tw := g.create_tween()
			tw.tween_property(g, "modulate:a", 0.0, 0.3)
			tw.tween_callback(g.queue_free)
			fx().puff(&"dark", at, 8.0, aim, 0.8, 3.0))


func _strike_ahead() -> void:
	var at := global_position
	var far := attack.field.reach if attack.field else 34.0
	element_sound(-8.0)
	match element:
		&"earth":
			for i in 5:
				var p := at + spot(lerpf(-46.0, 46.0, i / 4.0), far * 0.85)
				fx().source(&"earth", p.round(), 3.0, 0.22, 0.6)
				stones(p, 2, 0.5)
			knight.shake_camera(1.2)
		&"wind":
			for i in 3:
				fx().source(&"wind", (at + spot(-26.0 + 26.0 * i, far * 0.6)).round(), 5.0, 0.35, 0.9)
			for i in 9:
				fx().gust(at + spot(_rng.randf_range(-34, 34), 12.0), _rng.randf_range(2.0, 18.0), aim.rotated(_rng.randf_range(-0.4, 0.4)) * 130.0, 0.4, 22.0)
		&"bone":
			for i in 7:
				var way := aim.rotated(deg_to_rad(-42.0 + 14.0 * i))
				fx().puff(&"bone", at + way * 14.0, 8.0, way, 1.5, 3.0)
		&"water": # the wave runs on without him
			for i in 2:
				wave(position, 16.0, far + 4.0, 0.55, 13.0 - 5.0 * i, 0.95, 0.1 * i)
			for i in 6:
				fx().burst(&"water", at + spot(lerpf(-44.0, 44.0, i / 5.0), far * 0.6), 2.0, aim, 0.4)
		&"holy", &"blood":
			fx().burst(element, at + aim * 10.0, 8.0, -aim, 0.8)
	if attack.field:
		strike(at, aim)


func _exit_tree() -> void:
	for n: Node in [_bow, _bow2, _ground]:
		if is_instance_valid(n):
			n.queue_free()
