class_name ShieldSweep
extends Node2D
## What is seen of the Shield Sweep (docs/combat.md): the air the shield drags round with it, bound to where his arm really is at every moment, a few pale
## after-images of the shield at its fastest, dust off the turning foot. It deals nothing: the blow itself is the attack's (AttackData.sweep).
## With an elemental sword in hand the shield carries the element round (the attack's `look`): the band takes its color, specks fly off the rim, and small
## things of it come up where the shield has passed, at the edge of its reach, and are gone again at once. What it does to a foe are the attack's statuses.
## Manny's word for skills: realistic, with depth, one strong moment, then calm; no flicker, the world doesn't darken.

const LOOK := preload("res://game/combat/shield_sweep.gdshader")
const ART := "res://assets/art/fx/element_slash/%s.png"
const SQUASH := 0.62
const UP := 9.0 ## px over the ground the shield goes round at
const TAIL := 2.1 ## radians the band hangs behind the shield
const FADE := 0.26
const START := 95.0
const THINGS := 8

static var _stuff: ShaderMaterial
static var _white: ImageTexture

var knight: Player
var attack: AttackData
var aim := Vector2.RIGHT
var head: float = START ## degrees from the aim, + his right: where the shield is
var things: int = 0
var _of: Dictionary = {}
var _halves: Array[Sprite2D] = []
var _t: float = 0.0
var _over: float = -1.0
var _ghost_left: float = 0.0
var _up: Array[Dictionary] = []
var _next: int = 0
var _motes: CPUParticles2D
var _light: PointLight2D
var _night: float = 0.0
var _rng := RandomNumberGenerator.new() # (its own: looks must not touch the game's dice)


static func start(p: Player, a: AttackData) -> ShieldSweep:
	var s := ShieldSweep.new()
	s.knight = p
	s.attack = a
	s.aim = p._attack_aim
	s.position = p.position
	p.get_parent().add_child(s)
	return s


func _ready() -> void:
	name = "ShieldSweep"
	add_to_group(&"shield_sweep")
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_rng.randomize()
	if attack.look != &"":
		_of = ElementSlash.KINDS[attack.look]
	var clock := get_node_or_null(^"/root/GameClock")
	_night = float(clock.call(&"darkness")) if clock else 0.0
	if _stuff == null:
		_stuff = ShaderMaterial.new()
		_stuff.shader = LOOK
	if _white == null:
		var dot := Image.create(128, 128, false, Image.FORMAT_RGBA8)
		dot.fill(Color.WHITE)
		_white = ImageTexture.create_from_image(dot)
	var tint := Color(0.84, 0.9, 0.98)
	if not _of.is_empty():
		tint = tint.lerp(_of["motes"][0], 0.72)
	for side: float in [-1.0, 1.0]:
		var s := Sprite2D.new()
		s.texture = _white
		s.material = _stuff
		s.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		s.scale = Vector2(1.0, SQUASH) * attack.reach * 2.3 / 128.0
		s.set_instance_shader_parameter(&"toward", atan2(aim.y, aim.x))
		s.set_instance_shader_parameter(&"half_", side)
		s.set_instance_shader_parameter(&"tint", tint.lerp(tint.darkened(0.35), _night))
		s.set_instance_shader_parameter(&"seed", _rng.randf() * 40.0)
		s.set_instance_shader_parameter(&"begin", deg_to_rad(START + 5.0))
		get_parent().add_child(s)
		_halves.append(s)
	knight.play_sound(_swing_sound())
	if not _of.is_empty():
		_specks()
		_shine()
		_sound(_of["sound"], -11.0)
	_follow()


func _swing_sound() -> StringName:
	return &"shield_sweep"


func is_over() -> bool:
	return _over >= 0.0


## A spot at the shield's height, `far` px out, `degrees` from the aim.
func spot(degrees: float, far: float) -> Vector2:
	var way := aim.rotated(deg_to_rad(degrees))
	return Vector2(way.x, way.y * SQUASH) * far


func _follow() -> void:
	position = knight.drawn_position()
	for i in 2: # the far half is sorted before him, the near one after him
		var s := _halves[i]
		s.position = position + Vector2(0, -1.0 if i == 0 else 1.0)
		s.offset = Vector2(0, -UP / s.scale.y)
		s.set_instance_shader_parameter(&"nudge", (-1.0 if i == 0 else 1.0) / (64.0 * s.scale.y))


func _process(delta: float) -> void:
	_t += delta
	var alive := is_instance_valid(knight)
	if _over < 0.0:
		var frame := knight.sprite.frame if alive else 99
		if not alive or knight.current_attack() != attack or frame > 10:
			_over = 0.0
			if _motes:
				_motes.emitting = false
		else:
			_follow()
			var arm := CharacterRig.of(knight).reach_angle() if CharacterRig.of(knight) else START - 40.0 * maxf(frame - 5.0, 0.0)
			head = minf(head, arm)
			if frame >= 6 and frame <= 9:
				_ghosts(delta)
	else:
		_over += delta
	var left := 1.0 - smoothstep(0.0, FADE, _over)
	for s in _halves:
		s.set_instance_shader_parameter(&"head", deg_to_rad(head))
		s.set_instance_shader_parameter(&"tail", minf(deg_to_rad(START - head) + 0.3, TAIL) * lerpf(0.55, 1.0, left))
		s.set_instance_shader_parameter(&"left", left)
		s.set_instance_shader_parameter(&"grown", 1.0 - left)
		s.visible = left > 0.01
	if not _of.is_empty():
		_element(left)
	if _over > FADE and _up.all(func(q: Dictionary) -> bool: return _t - float(q["from"]) > float(q["stand"]) + 0.5):
		if _motes == null or _over > _motes.lifetime:
			queue_free()


## The shield where it was a moment ago, pale, gone in a breath.
func _ghosts(delta: float) -> void:
	_ghost_left -= delta
	var held := knight.rig.off_hand
	if _ghost_left > 0.0 or held == null or held.texture == null:
		return
	_ghost_left = 0.034
	var g := Sprite2D.new()
	g.texture = held.texture
	g.centered = held.centered
	g.offset = held.offset
	g.flip_h = held.flip_h
	g.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	g.modulate = Color(0.9, 0.95, 1.05, 0.34)
	var parent := get_parent() as Node2D
	var way := CharacterRig.of(knight).reaching() if CharacterRig.of(knight) else aim
	var foot := position + Vector2(0, -0.5 if way.y < -0.2 else 0.5)
	var where := parent.global_transform.affine_inverse() * held.global_transform
	g.offset += where.basis_xform_inv(where.origin - foot)
	where.origin = foot
	parent.add_child(g)
	g.transform = where
	var tw := g.create_tween()
	tw.tween_property(g, "modulate:a", 0.0, 0.15)
	tw.tween_callback(g.queue_free)


# ---------------------------------------------------------------- the element

func _specks() -> void:
	var how: Array = _of["motes"]
	var c: Color = how[0]
	_motes = CPUParticles2D.new()
	_motes.amount = 34
	_motes.lifetime = 0.6
	_motes.lifetime_randomness = 0.5
	_motes.local_coords = false
	_motes.scale_amount_min = 0.5
	_motes.scale_amount_max = 1.1
	_motes.spread = 24.0
	_motes.initial_velocity_min = 30.0
	_motes.initial_velocity_max = 95.0
	_motes.damping_min = 60.0
	_motes.damping_max = 120.0
	_motes.gravity = Vector2(0, float(how[2]))
	_motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	_motes.emission_sphere_radius = 4.0
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
	g.colors = PackedColorArray([Color(c.lightened(0.5), 1.0), Color(c, 0.9), Color(c.darkened(0.4), 0.0)])
	_motes.color_ramp = g
	_motes.z_index = 1
	add_child(_motes)


func _shine() -> void:
	if float(_of["light"][1]) <= 0.0:
		return
	add_to_group(&"night_light")
	_light = PointLight2D.new()
	_light.texture = LivingArmor._softness()
	_light.texture_scale = 110.0 / _light.texture.get_width()
	_light.color = _of["light"][0]
	_light.range_item_cull_mask = 1 | Roof.LAYER
	_light.energy = 0.0
	add_child(_light)


func night_light() -> Vector2:
	return Vector2(90.0, clampf(_light.energy, 0.0, 1.0))


func _element(left: float) -> void:
	var at := spot(head, attack.reach * 0.72) + Vector2(0, -UP)
	_motes.position = at
	_motes.direction = aim.rotated(deg_to_rad(_fling()))
	if _light:
		_light.position = at
		_light.energy = float(_of["light"][1]) * (0.5 - 0.15 * _night) * left * smoothstep(0.0, 0.08, _t)
	# where the shield has passed, it comes up
	while _next < THINGS and _passed(_next):
		_thing(_next)
		_next += 1
	for q in _up:
		_grow(q)


func _angle(i: int) -> float:
	return lerpf(78.0, -96.0, float(i) / (THINGS - 1))


func _passed(i: int) -> bool:
	return head < _angle(i) - 14.0


## Which way the specks fly, degrees from the aim.
func _fling() -> float:
	return head - 65.0


## How long a thing stands.
func _stand() -> float:
	return minf(float(_of["stand"]), 0.5)


func _thing(i: int) -> void:
	var s := _put_thing(_angle(i) + _rng.randf_range(-5, 5), attack.reach * _rng.randf_range(0.92, 1.08), [1, 0, 1, 2, 1, 2, 1, 0][i], _rng.randf_range(0.6, 0.78) * (1.25 if attack.look == &"water" else 1.0))
	if i % 2 == 1 and (_of["dust"] as Color).a > 0.0:
		SmokePuffs.ring(get_parent(), get_parent().to_global(s.position), 3, 11.0, _of["dust"], 0.36)
	if i % 3 == 1 and int(_of["stones"]) > 8:
		Rubble.burst(get_parent(), get_parent().to_global(s.position), 5 if attack.look != &"earth" else 9, 0.5, 0.8, _of["tone"])


func _put_thing(degrees: float, far: float, kind: int, big: float) -> Sprite2D:
	return _put_thing_at(global_position + spot(degrees, far), kind, big, _stand() * _rng.randf_range(0.8, 1.1))


func _put_thing_at(where: Vector2, kind: int, big: float, stand: float) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(ART % attack.look)
	var part := Rect2(Vector2(ElementSlash.THING.x * kind, 200), ElementSlash.THING)
	s.region_enabled = true
	s.region_rect = part
	s.centered = false
	s.offset = -ElementSlash.FOOT
	s.material = ElementSlash.stuff()
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	s.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	s.set_instance_shader_parameter(&"part", Vector4(part.position.x, part.position.y, part.size.x, part.size.y))
	s.set_instance_shader_parameter(&"mode", 0.0)
	s.set_instance_shader_parameter(&"solid", _of["solid"])
	s.set_instance_shader_parameter(&"sway", _of["sway"])
	s.set_instance_shader_parameter(&"dim", lerpf(1.0, 0.42, _night) if attack.look != &"fire" else 1.0)
	s.set_instance_shader_parameter(&"grown", 0.0)
	var size := big / ElementSlash.FINE
	var out := where - global_position
	s.scale = Vector2(-1.0 if out.x < 0.0 else 1.0, 1.0) * size
	s.skew = clampf(out.x / attack.reach, -1.0, 1.0) * 0.32 # flung outward
	get_parent().add_child(s)
	s.global_position = where.round()
	things += 1
	_up.append({"node": s, "from": _t, "size": size, "seed": _rng.randf() * 20.0, "stand": stand})
	return s


func _grow(q: Dictionary) -> void:
	var s := q["node"] as Sprite2D
	var t := _t - float(q["from"])
	var stand: float = q["stand"]
	var gone := smoothstep(stand, stand + 0.42, t)
	s.visible = gone < 1.0
	var sinks := 0.8 if attack.look in [&"earth", &"blood", &"bone", &"nature"] else (0.6 if attack.look in [&"water", &"poison"] else (0.25 if attack.look == &"frost" else 0.0))
	s.set_instance_shader_parameter(&"age", _t + float(q["seed"]))
	s.set_instance_shader_parameter(&"grown", clampf(1.0 - pow(1.0 - clampf(t / 0.12, 0.0, 1.0), 3.0) - sinks * gone * gone, 0.0, 1.0))
	s.set_instance_shader_parameter(&"left", 1.0 - gone * (0.75 if attack.look == &"earth" else 1.0))
	if attack.look == &"earth":
		s.modulate.a = 1.0 - smoothstep(0.7, 1.0, gone)


func _exit_tree() -> void:
	for s: Node in _halves + _up.map(func(q: Dictionary) -> Node: return q["node"]):
		if is_instance_valid(s):
			s.queue_free()


func _sound(id: StringName, db: float) -> void:
	var p := AudioStreamPlayer2D.new()
	p.stream = load("res://assets/audio/sfx/%s.tres" % id)
	p.bus = &"SFX"
	p.volume_db = db
	p.max_distance = 420.0
	add_child(p)
	p.play()
