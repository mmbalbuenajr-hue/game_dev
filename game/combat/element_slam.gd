class_name ElementSlam
extends Node2D
## What the Shield Slam does with an elemental sword in hand (docs/combat.md "Elements of the Shield Slam"; the storm has its own, StormSlam). Same movement,
## same blow and stun; but the raised shield draws the element in (`charge`), and where it comes down (`strike`) it breaks loose: a great burst, a ring of
## it running outward (SpellArc.wave), the element coming up all round (Bits.source: less in front, more behind, so nobody is hidden), and a field on
## the ground that stays a while (SpellGround; the attack's `field`): it strikes every zone_tick, puts `field_status` on who is inside, may draw them in
## (`pull`) or give health (`gives_health`: light to every hunter in it, blood to him for each foe). Then calm: it thins out.
## Rich, clean, flowing; one strong moment; the world doesn't darken (Manny).
## One on every PC in co-op; only the one whose knight it is deals the damage, only the host slows and draws.

const SQUASH := 0.6
const FAST := 0.0042 ## s the ring takes for one px
const RING := 10
const SLOW_EVERY := 0.15
const FADE := 1.1
## The sound of each later strike.
const AGAIN := {&"fire": &"spell_fire", &"frost": &"spell_frost", &"earth": &"spell_rumble", &"holy": &"spell_holy", &"dark": &"spell_dark", &"blood": &"spell_blood",
	&"nature": &"spell_roots", &"wind": &"spell_wind", &"bone": &"spell_bone", &"poison": &"spell_poison", &"water": &"spell_water"}

var knight: Player
var attack: AttackData
var element: StringName
var struck_at: float = -1.0 ## s since the blow; < 0: it still charges
var strikes: int = 0 ## how often the field has struck
var hits: int = 0
var _of: Dictionary # ElementSlash.KINDS
var _deals: bool = false
var _weapon: ItemData
var _t: float = 0.0
var _gone: float = -1.0 # it was broken off while charging
var _ground: SpellGround
var _light := PointLight2D.new()
var _halo := Sprite2D.new()
var _owed: float = 0.0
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
	_halo.modulate = Color(Elements.color(element), 0.0)
	add_child(_halo)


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

func _charging(delta: float) -> void:
	if _gone < 0.0 and (not is_instance_valid(knight) or knight.current_attack() != attack or _t > 1.6): # he was stopped
		_gone = 0.0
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
	_halo.position = at
	_halo.scale = Vector2.ONE * lerpf(0.35, 0.8, k)
	_halo.modulate.a = 0.4 * k
	_light.position = at
	_light.energy = float(_of["light"][1]) * 0.35 * k
	# threads and specks of it run in toward the raised shield
	var fx := Bits.of(self)
	var high := -at.y
	_owed += delta * 34.0
	while _owed >= 1.0:
		_owed -= 1.0
		if _rng.randf() < 0.45:
			fx.swirl(global_position + Vector2(at.x, 0), high + _rng.randf_range(-9.0, 5.0), _rng.randf_range(15.0, 26.0), _rng.randf_range(5.0, 8.0), 46.0, 0.42, _rng.randf_range(5.0, 10.0), Bits.GLINT[element])
		else:
			var b := fx.add(Bits.Kind.DOT, global_position, 0.0, 0.4, 1.0, Bits.GLINT[element], 0.1)
			var out := Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(16.0, 28.0)
			b.at = global_position + Vector2(at.x + out.x, 0.0)
			b.z = high + out.y
			b.v = Vector2(-out.x / 0.4, 0.0)
			b.vz = -out.y / 0.4


# ---------------------------------------------------------------- the blow

func _land(at: Vector2) -> void:
	position = at
	struck_at = 0.0
	_deals = not knight.remote and not knight.on_boards
	_weapon = knight.equipment.get_item(ItemData.Slot.PRIMARY)
	_light.position = Vector2(0, -8)
	_light.texture_scale = reach() * 3.4 / _light.texture.get_width()
	var fx := Bits.of(self)
	_ground = SpellGround.lay(self, element, global_position + Vector2(0, 2), reach())
	SpellArc.wave(get_parent(), element, position, 12.0, reach() + 5.0, 0.42, 8.0)
	fx.burst(element, global_position + Vector2(0, 2), 4.0, Vector2.ZERO, 1.6)
	fx.source(element, global_position + Vector2(0, -9), 9.0, 0.7, 1.35) # (behind him: he stands before it)
	for i in RING:
		var a := TAU * (i + _rng.randf_range(-0.28, 0.28)) / RING - PI / 2.0
		var back := 0.5 - 0.5 * sin(a) # 1 behind him, 0 before him
		var way := Vector2(cos(a), sin(a) * SQUASH)
		var far := reach() * _rng.randf_range(0.7, 0.9)
		fx.source(element, (global_position + way * far).round(), 5.0, minf(lasts(), 1.7) * _rng.randf_range(0.8, 1.0), 0.6 + 0.4 * back, far * FAST)
	if int(_of["stones"]) > 0:
		Rubble.burst(get_parent(), global_position, int(_of["stones"]) + 7, 1.0, 1.0, _of["tone"])
	_sound(_of["sound"], -3.0)
	if element == &"earth":
		_sound(&"spell_rumble", -6.0)
	_shake(4.0)


func _exit_tree() -> void:
	if is_instance_valid(_ground):
		_ground.queue_free()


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
	_ground.tell(&"grown", 1.0 - pow(1.0 - clampf(struck_at / (reach() * FAST), 0.0, 1.0), 2.0))
	_ground.tell(&"left", left)
	_ground.tell(&"wave", _wave)
	var swell := exp(-pow((_wave - 0.3) / 0.3, 2.0)) if _wave >= 0.0 else 0.0
	_light.energy = float(_of["light"][1]) * (1.1 * exp(-struck_at * 4.5) + (0.34 + 0.16 * swell) * left) * (0.6 - 0.2 * _night) * (0.5 if element == &"holy" else 1.0)
	if attack.field:
		_field(delta)
	if struck_at > lasts() + FADE + 0.1:
		queue_free()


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
	if strikes > 1:
		SpellArc.wave(get_parent(), element, position, 10.0, reach(), 0.4, 5.0)
	for i in found.size():
		var m := found[i]
		if strikes > 1 and i < 6: # it comes up under them once more
			Bits.of(self).burst(element, m.global_position + Vector2(0, 1), 4.0, Vector2.ZERO, 0.6)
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
		_sound(AGAIN[element], -11.0)
		if element == &"earth":
			_shake(2.0)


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
