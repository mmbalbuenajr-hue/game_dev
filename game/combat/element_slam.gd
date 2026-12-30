class_name ElementSlam
extends Node2D
## What the Shield Slam does with an elemental sword in hand (docs/combat.md "Elements of the Shield Slam"; the storm has its own, StormSlam). Same movement,
## same blow and stun; but the raised shield draws the element in (`charge`), and where it comes down (`strike`) it breaks loose: one great burst behind him,
## a ring of it running outward (small in front, great behind, so nobody is hidden), and a field on the ground that stays a while (the attack's `field`): it
## strikes every zone_tick, puts `field_status` on who is inside, may draw them in (`pull`) or give health (`gives_health`: light to every hunter in it, blood to
## him for each foe). Then calm: it thins out. Realistic, one strong moment, no flicker, the world doesn't darken (Manny).
## One on every PC in co-op; only the one whose knight it is deals the damage, only the host slows and draws. Pictures: tools/make_element_slam_art.py.

const ART := "res://assets/art/fx/element_slam/%s.png"
const RING_ART := "res://assets/art/fx/element_slash/%s.png"
const FINE := 3.0
const GROUND := Rect2(0, 0, 480, 480)
const BURST := Rect2(480, 0, 300, 300)
const BURST_FOOT := Vector2(150, 279) ## (0.93 of its height: where the shader has the ground)
const RIM := 234.0 ## px of the picture from its middle to its rim
const SQUASH := 0.6
const FAST := 0.0042 ## s the ring takes for one px
const RING := 11
const SLOW_EVERY := 0.15
const FADE := 1.1
## element -> how the burst stands (s) and goes; does the ground cover what is under it (1) or shine (0), how strong it stays; how fast it turns; sound of a strike
const KINDS := {
	&"fire": {"stand": 0.5, "go": 0.5, "covers": 1.0, "stays": 0.76, "turns": 0.0, "again": &"spell_fire"},
	&"frost": {"stand": 1.5, "go": 0.7, "covers": 1.0, "stays": 0.64, "turns": 0.0, "again": &"spell_frost"},
	&"earth": {"stand": 1.3, "go": 0.6, "covers": 1.0, "stays": 0.86, "turns": 0.0, "again": &"spell_rumble"},
	&"holy": {"stand": 1.3, "go": 0.9, "covers": 0.0, "stays": 0.55, "turns": 0.0, "again": &"spell_holy"},
	&"dark": {"stand": 1.0, "go": 0.8, "covers": 1.0, "stays": 0.78, "turns": -1.6, "again": &"spell_dark"},
	&"blood": {"stand": 1.4, "go": 0.7, "covers": 1.0, "stays": 0.7, "turns": 0.0, "again": &"spell_roots"},
}

var knight: Player
var attack: AttackData
var element: StringName
var struck_at: float = -1.0 ## s since the blow; < 0: it still charges
var strikes: int = 0 ## how often the field has struck
var hits: int = 0
var _of: Dictionary # ElementSlash.KINDS: colors, stones, specks
var _how: Dictionary
var _deals: bool = false
var _weapon: ItemData
var _t: float = 0.0
var _gone: float = -1.0 # it was broken off while charging
var _ground: Sprite2D
var _burst: Sprite2D
var _things: Array[Dictionary] = [] # {"node", "from", "size", "seed", "stand"}
var _light := PointLight2D.new()
var _halo := Sprite2D.new()
var _motes: CPUParticles2D
var _wave: float = -1.0
var _slow_left: float = 0.0
var _night: float = 0.0
var _rng := RandomNumberGenerator.new() # (its own: looks must not touch the game's dice)


## The shield goes up.
static func charge(p: Player, a: AttackData) -> ElementSlam:
	var s := ElementSlam.new()
	s.knight = p
	s.attack = a
	s.element = a.look
	s.position = p.position
	p.get_parent().add_child(s)
	return s


## The shield comes down at `at`.
static func strike(p: Player, a: AttackData, at: Vector2) -> ElementSlam:
	var s: ElementSlam
	for n in p.get_tree().get_nodes_in_group(&"element_slam"):
		if (n as ElementSlam).knight == p and (n as ElementSlam).struck_at < 0.0:
			s = n
	if s == null:
		s = charge(p, a)
	s._land(at.round())
	return s


func _ready() -> void:
	name = "ElementSlam"
	add_to_group(&"element_slam")
	add_to_group(&"night_light")
	z_index = 3
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_rng.randomize()
	_of = ElementSlash.KINDS[element]
	_how = KINDS[element]
	var clock := get_node_or_null(^"/root/GameClock")
	_night = float(clock.call(&"darkness")) if clock else 0.0
	_light.texture = LivingArmor._softness()
	_light.texture_scale = 120.0 / _light.texture.get_width()
	_light.color = _of["light"][0]
	_light.range_item_cull_mask = 1 | Roof.LAYER
	_light.energy = 0.0
	_light.enabled = float(_of["light"][1]) > 0.0
	add_child(_light)
	_halo.texture = StormSlam._round_light(64)
	var shine := ShaderMaterial.new()
	shine.shader = StormSlam.LIGHT_LOOK
	_halo.material = shine
	_halo.modulate = Color(_of["motes"][0], 0.0)
	add_child(_halo)
	_draw_in()


func reach() -> float:
	return attack.field.reach if attack.field else attack.reach


func count() -> int:
	return maxi(roundi(attack.field.zone_duration / attack.field.zone_tick), 1) if attack.field else 0


## s after the blow at which strike `i` comes: the first with the ring, the others by the clock.
func when(i: int) -> float:
	return 0.12 + attack.field.zone_tick * i


func lasts() -> float:
	return attack.field.zone_duration + 0.2


## Does the field still hold?
func is_alive() -> bool:
	return struck_at >= 0.0 and struck_at < lasts()


func is_inside(at: Vector2, more: float = 5.0) -> bool:
	var o := (at - position) / Vector2(reach() + more, reach() * SQUASH + more)
	return o.length_squared() <= 1.0


func foes() -> Array[Monster]:
	var out: Array[Monster] = []
	for n in get_tree().get_nodes_in_group(&"monster"):
		var m := n as Monster
		if m and m.state != Monster.State.DEAD and is_inside(m.global_position):
			out.append(m)
	return out


func night_light() -> Vector2:
	return Vector2(150.0, clampf(_light.energy, 0.0, 1.0))


# ---------------------------------------------------------------- while the shield is up

## Specks of it drawn in toward the raised shield.
func _draw_in() -> void:
	var c: Color = _of["motes"][0]
	_motes = CPUParticles2D.new()
	_motes.amount = 20
	_motes.lifetime = 0.45
	_motes.scale_amount_min = 0.5
	_motes.scale_amount_max = 1.0
	_motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE_SURFACE
	_motes.emission_sphere_radius = 34.0
	_motes.position = Vector2(0, -22)
	_motes.gravity = Vector2.ZERO
	_motes.radial_accel_min = -340.0
	_motes.radial_accel_max = -240.0
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.3, 1.0])
	g.colors = PackedColorArray([Color(c, 0.0), Color(c, 0.9), Color(c.lightened(0.5), 0.9)])
	_motes.color_ramp = g
	add_child(_motes)
	_motes.emitting = true


func _charging(delta: float) -> void:
	if _gone < 0.0 and (not is_instance_valid(knight) or knight.current_attack() != attack or _t > 1.6): # he was stopped
		_gone = 0.0
		_motes.emitting = false
	if _gone >= 0.0:
		_gone += delta
		_halo.modulate.a = move_toward(_halo.modulate.a, 0.0, delta * 4.0)
		_light.energy = move_toward(_light.energy, 0.0, delta * 4.0)
		if _gone > 0.5:
			queue_free()
		return
	position = knight.drawn_position().round()
	var k := smoothstep(0.0, 0.35, _t)
	var hand := knight.rig.get_node_or_null(^"HandL") as Node2D if knight.rig else null
	var at := (hand.global_position - global_position + Vector2(0, -3)) if hand else Vector2(0, -26)
	_motes.position = at
	_halo.position = at
	_halo.scale = Vector2.ONE * lerpf(0.35, 0.8, k)
	_halo.modulate.a = 0.6 * k
	_light.position = at
	_light.energy = float(_of["light"][1]) * 0.35 * k


# ---------------------------------------------------------------- the blow

func _land(at: Vector2) -> void:
	position = at
	struck_at = 0.0
	_deals = not knight.remote and not knight.on_boards
	_weapon = knight.equipment.get_item(ItemData.Slot.PRIMARY)
	_motes.emitting = false
	_light.position = Vector2(0, -8)
	_light.texture_scale = reach() * 3.4 / _light.texture.get_width()
	_put_ground()
	_put_burst()
	_put_ring()
	_fountain()
	var parent := get_parent()
	var stones := Rubble.burst(parent, global_position, int(float(_of["stones"]) * 1.0) + 7, 1.0, 1.0, _of["tone"])
	stones.lamp_color = (_of["light"][0] as Color) if float(_of["light"][1]) > 0.0 else Color.BLACK
	stones.lamp = 0.9 * float(_of["light"][1])
	create_tween().tween_property(stones, "lamp", 0.0, 0.8)
	if (_of["dust"] as Color).a > 0.0:
		SmokePuffs.ring(parent, global_position, 13, 50.0, _of["dust"], 0.5)
	_sound(_of["sound"], -3.0)
	if element == &"earth":
		_sound(&"spell_rumble", -6.0)
	_shake(4.0)


func _sprite(texture: Texture2D, part: Rect2, foot: Vector2, mode: float, solid: float) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = texture
	s.region_enabled = true
	s.region_rect = part
	s.centered = false
	s.offset = -foot
	s.material = ElementSlash.stuff()
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	s.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	s.set_instance_shader_parameter(&"part", Vector4(part.position.x, part.position.y, part.size.x, part.size.y))
	s.set_instance_shader_parameter(&"mode", mode)
	s.set_instance_shader_parameter(&"solid", solid)
	s.set_instance_shader_parameter(&"dim", lerpf(1.0, 0.42, _night) if element != &"fire" else 1.0)
	s.set_instance_shader_parameter(&"grown", 0.0)
	return s


func _put_ground() -> void:
	var low := get_tree().get_first_node_in_group(&"farm_land") as Node
	var under := low.get_parent() if low and low.get_parent() else get_parent()
	_ground = _sprite(load(ART % element), GROUND, Vector2(240, 240), 3.0, _how["covers"])
	under.add_child(_ground)
	if low and low.get_parent():
		under.move_child(_ground, low.get_index() + 1)
	_ground.scale = Vector2(1.0, SQUASH) * reach() / RIM
	_ground.global_position = global_position + Vector2(0, 2)


## Behind him (he is sorted before it), so that he stands in front of it.
func _put_burst() -> void:
	_burst = _sprite(load(ART % element), BURST, BURST_FOOT, 0.0, _of["solid"])
	_burst.scale = Vector2.ONE * 0.92 / FINE
	get_parent().add_child(_burst)
	_burst.global_position = global_position + Vector2(0, -7)
	_burst.set_instance_shader_parameter(&"sway", float(_of["sway"]) * 1.6)


## Things of it come up in a ring, outward from him: great ones behind, small ones in front.
func _put_ring() -> void:
	var sheet := load(RING_ART % element) as Texture2D
	for i in RING:
		var a := TAU * (i + _rng.randf_range(-0.28, 0.28)) / RING - PI / 2.0
		var way := Vector2(cos(a), sin(a) * SQUASH)
		var far := reach() * _rng.randf_range(0.74, 0.92)
		var back := 0.5 - 0.5 * sin(a) # 1 behind him, 0 before him
		var kind := clampi(roundi(back * 3.2 + _rng.randf_range(-0.6, 0.6)), 0, 4)
		_thing(sheet, kind, way * far, far * FAST, -1.0 if way.x < 0.0 else 1.0, _of["stand"])


func _thing(sheet: Texture2D, kind: int, at: Vector2, late: float, side: float, stand: float) -> void:
	var s := _sprite(sheet, Rect2(Vector2(ElementSlash.THING.x * kind, 200), ElementSlash.THING), ElementSlash.FOOT, 0.0, _of["solid"])
	var size := _rng.randf_range(0.9, 1.1) / FINE
	s.scale = Vector2(side, 1.0) * size
	get_parent().add_child(s)
	s.global_position = (global_position + at).round()
	s.set_instance_shader_parameter(&"sway", _of["sway"])
	_things.append({"node": s, "from": struck_at + late, "size": size, "seed": _rng.randf() * 20.0, "stand": stand})


func _fountain() -> void:
	var how: Array = _of["motes"]
	var c: Color = how[0]
	for i in 2:
		var p := CPUParticles2D.new()
		p.one_shot = i == 0
		p.explosiveness = 0.92 if i == 0 else 0.0
		p.amount = 34 if i == 0 else 18
		p.lifetime = 0.8 if i == 0 else 1.2
		p.lifetime_randomness = 0.5
		p.local_coords = false
		p.scale_amount_min = 0.5
		p.scale_amount_max = 1.2
		p.direction = Vector2(0, -1)
		p.spread = 75.0 if i == 0 else 30.0
		p.initial_velocity_min = 40.0 if i == 0 else 3.0
		p.initial_velocity_max = 135.0 if i == 0 else 16.0
		p.damping_min = 60.0 if i == 0 else 0.0
		p.damping_max = 110.0 if i == 0 else 3.0
		p.gravity = Vector2(0, float(how[2]) * (1.0 if i == 0 else 0.4))
		if i == 1:
			p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
			p.emission_rect_extents = Vector2(reach() * 0.7, reach() * SQUASH * 0.65)
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
		g.colors = PackedColorArray([Color(c.lightened(0.5), 0.0 if i == 1 else 1.0), Color(c, 0.9), Color(c.darkened(0.4), 0.0)])
		p.color_ramp = g
		add_child(p)
		p.emitting = true
		if i == 1:
			get_tree().create_timer(lasts()).timeout.connect(p.set_emitting.bind(false))


func _exit_tree() -> void:
	for s: Node in [_ground, _burst] + _things.map(func(q: Dictionary) -> Node: return q["node"]):
		if is_instance_valid(s):
			s.queue_free()


func _process(delta: float) -> void:
	_t += delta
	if struck_at < 0.0:
		_charging(delta)
		return
	struck_at += delta
	_halo.modulate.a = move_toward(_halo.modulate.a, 0.0, delta * 5.0)
	var left := 1.0 - smoothstep(lasts(), lasts() + FADE, struck_at)
	# the ground: out to its rim at once, then calmer; a wave runs through it with every strike
	if _wave >= 0.0:
		_wave += delta * 2.3
		if _wave > 1.3:
			_wave = -1.0
	_ground.set_instance_shader_parameter(&"grown", 1.0 - pow(1.0 - clampf(struck_at / (reach() * FAST), 0.0, 1.0), 2.0))
	_ground.set_instance_shader_parameter(&"left", left)
	_ground.set_instance_shader_parameter(&"wave", _wave)
	_ground.set_instance_shader_parameter(&"turn", float(_how["turns"]) * struck_at)
	_ground.set_instance_shader_parameter(&"strength", lerpf(1.0 if float(_how["covers"]) > 0.5 else 0.7, float(_how["stays"]), smoothstep(0.1, 0.7, struck_at)))
	_grow(_burst, struck_at, 0.92 / FINE, float(_how["stand"]), float(_how["go"]), 3.0, 0.16)
	for q in _things:
		_grow(q["node"], struck_at - float(q["from"]), q["size"], q["stand"], _of["go"], q["seed"], 0.13)
	var swell := exp(-pow((_wave - 0.3) / 0.3, 2.0)) if _wave >= 0.0 else 0.0
	_light.energy = float(_of["light"][1]) * (1.1 * exp(-struck_at * 4.5) + (0.34 + 0.16 * swell) * left) * (0.6 - 0.2 * _night) * (0.5 if element == &"holy" else 1.0)
	if attack.field:
		_field(delta)
	if struck_at > lasts() + FADE + 0.1:
		queue_free()


## Something coming up out of the ground, standing, going again.
func _grow(s: Sprite2D, t: float, size: float, stand: float, go: float, seed_: float, up_time: float) -> void:
	s.visible = t > 0.0 and t < stand + go + 0.05
	if not s.visible:
		return
	var up := clampf(t / (up_time if float(_of["solid"]) > 0.5 else up_time * 1.5), 0.0, 1.0)
	var gone := smoothstep(stand, stand + go, t)
	var over := sin(clampf(t / 0.32, 0.0, 1.0) * PI) * 0.06
	var sinks := 0.8 if element in [&"earth", &"blood"] else (0.25 if element == &"frost" else 0.0)
	s.set_instance_shader_parameter(&"age", struck_at + seed_)
	s.set_instance_shader_parameter(&"grown", clampf(1.0 - pow(1.0 - up, 3.0) - sinks * gone * gone, 0.0, 1.0))
	s.scale.y = size * (1.0 + over + (0.25 * gone if element in [&"dark", &"holy"] else 0.0))
	s.set_instance_shader_parameter(&"left", 1.0 - gone * (0.75 if element == &"earth" else 1.0))


# ---------------------------------------------------------------- what the field does

func _field(delta: float) -> void:
	if strikes < count() and struck_at >= when(strikes):
		_pulse()
	if not is_alive() or Coop.guest():
		return
	if attack.field.pull > 0.0:
		for m in foes():
			var to := position - m.position
			if not m.data.is_boss and to.length() > 20.0:
				m.move_and_collide(to.normalized() * attack.field.pull * delta)
	_slow_left -= delta
	if _slow_left <= 0.0 and attack.field_status:
		_slow_left = SLOW_EVERY
		for m in foes():
			m.statuses.apply(attack.field_status, 1.0, knight if is_instance_valid(knight) else null)


## One of its strikes: a wave through the ground, and it takes everybody in it.
func _pulse() -> void:
	strikes += 1
	_wave = 0.0
	var found := foes()
	var sheet := load(RING_ART % element) as Texture2D
	for i in found.size():
		var m := found[i]
		if strikes > 1 and i < 5: # it comes up under them once more
			_thing(sheet, _rng.randi_range(0, 1), m.global_position - global_position + Vector2(_rng.randf_range(-4, 4), 3), 0.05 * i, 1.0 if i % 2 == 0 else -1.0, 0.45)
		if _deals and is_instance_valid(knight):
			var h := AttackResolver.hit(m, attack.field, _weapon, knight, global_position, knight.equipment.total(&"offense"), knight.equipment.total(&"precision"))
			ImpactFx.spawn(get_parent(), m.hurt_box().get_center(), Vector2.UP, element, h.health_damage / 5.0)
			hits += 1
			if element == &"blood":
				knight.heal(attack.field.gives_health)
	if element != &"blood" and attack.field.gives_health > 0.0: # it does good to every hunter in it: each PC sees to its own
		var own := get_tree().get_first_node_in_group(&"player") as Player
		if own and not own.is_knocked_out() and is_inside(own.global_position):
			own.heal(attack.field.gives_health)
	if strikes > 1:
		_sound(_how["again"], -11.0)
		if element == &"earth":
			_shake(2.0)
			SmokePuffs.ring(get_parent(), global_position, 9, 52.0, _of["dust"], 0.34)


func _shake(strength: float) -> void:
	var own := get_tree().get_first_node_in_group(&"player") as Player
	if own and own.global_position.distance_to(global_position) < 260.0:
		own.shake_camera(strength if own == knight else strength * 0.6)


func _sound(id: StringName, db: float) -> void:
	var p := AudioStreamPlayer2D.new()
	p.stream = load("res://assets/audio/sfx/%s.tres" % id)
	p.bus = &"SFX"
	p.volume_db = db
	p.max_distance = 520.0
	p.finished.connect(p.queue_free)
	add_child(p)
	p.play()
