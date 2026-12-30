class_name ShieldSweep
extends Node2D
## What is seen of the Shield Sweep (docs/combat.md): the air the shield drags round with it, bound to where his arm really is at every moment, a few pale
## after-images of the shield at its fastest, dust off the turning foot. It deals nothing: the blow itself is the attack's (AttackData.sweep).
## With an elemental sword in hand the shield carries the element round (the attack's `look`): the band moves in the element's own way (SpellArc), specks fly
## off the rim (Bits.puff), and it comes up for a moment where the shield has passed (Bits.source). What it does to a foe are the attack's statuses.
## Manny's word for skills: rich, clean, detailed, flowing, one strong moment, then calm; the world doesn't darken.

const SQUASH := 0.62
const UP := 9.0 ## px over the ground the shield goes round at
const TAIL := 2.1 ## radians the band hangs behind the shield
const FADE := 0.26
const START := 95.0
const THINGS := 8

var knight: Player
var attack: AttackData
var aim := Vector2.RIGHT
var head: float = START ## degrees from the aim, + his right: where the shield is
var things: int = 0
var _of: Dictionary = {}
var _arc: SpellArc
var _t: float = 0.0
var _over: float = -1.0
var _ghost_left: float = 0.0
var _until: float = 0.0 # (_t) the last of it has gone
var _next: int = 0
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
	_arc = SpellArc.make(get_parent(), attack.look, position, Vector2(aim.x, aim.y).angle(), _far(), _wide(), UP)
	knight.play_sound(_swing_sound())
	if not _of.is_empty():
		_shine()
		_sound(_of["sound"], -11.0)
	_follow()


## Out to where the band goes, and how broad it is.
func _far() -> float:
	return attack.reach * 0.96


func _wide() -> float:
	return 9.0 if attack.look != &"" else 7.0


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
	_arc.place(position)


func _process(delta: float) -> void:
	_t += delta
	var alive := is_instance_valid(knight)
	if _over < 0.0:
		var frame := knight.sprite.frame if alive else 99
		if not alive or knight.current_attack() != attack or frame > 10:
			_over = 0.0
		else:
			_follow()
			var arm := CharacterRig.of(knight).reach_angle() if CharacterRig.of(knight) else START - 40.0 * maxf(frame - 5.0, 0.0)
			head = minf(head, arm)
			if frame >= 6 and frame <= 9:
				_ghosts(delta)
	else:
		_over += delta
	var left := 1.0 - smoothstep(0.0, FADE, _over)
	_arc.turn(deg_to_rad(head), -1.0, minf(deg_to_rad(START - head) + 0.3, TAIL) * lerpf(0.6, 1.0, left))
	_arc.fade(left)
	if not _of.is_empty():
		_element(left)
	if not _of.is_empty():
		_trailing(delta, spot(head, attack.reach * 0.86), 30.0 if _over < 0.0 else 0.0)
	if _over > 0.7 and _t > _until: # (his arm still comes back meanwhile)
		queue_free()


## Specks off the rim (or the blade) as it goes by: `many` a second.
func _trailing(delta: float, at: Vector2, many: float) -> void:
	if many > 0.0 and _t > 0.03:
		Bits.of(self).puff(attack.look, global_position + at, UP, aim.rotated(deg_to_rad(_fling())), 0.8, many * delta * 2.4)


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
	if _light:
		_light.position = at
		_light.energy = float(_of["light"][1]) * (0.5 - 0.15 * _night) * left * smoothstep(0.0, 0.08, _t)
	# where the shield has passed, it comes up
	while _next < THINGS and _passed(_next):
		_thing(_next)
		_next += 1


func _angle(i: int) -> float:
	return lerpf(78.0, -96.0, float(i) / (THINGS - 1))


func _passed(i: int) -> bool:
	return head < _angle(i) - 14.0


## Which way the specks fly, degrees from the aim.
func _fling() -> float:
	return head - 65.0


## How long it stands where it comes up.
func _stand() -> float:
	return 0.4


func _thing(i: int) -> void:
	_put(_angle(i) + _rng.randf_range(-5, 5), attack.reach * _rng.randf_range(0.92, 1.08), [0.6, 0.5, 0.65, 0.8, 0.65, 0.8, 0.6, 0.5][i], _stand() * _rng.randf_range(0.8, 1.1))
	if i % 3 == 1 and int(_of["stones"]) > 5:
		Rubble.burst(get_parent(), global_position + spot(_angle(i), attack.reach), 6 if attack.look == &"earth" else 3, 0.5, 0.8, _of["tone"])


## It comes up `degrees` from the aim, `far` px out.
func _put(degrees: float, far: float, power: float, stand: float, late: float = 0.0) -> void:
	things += 1
	_until = maxf(_until, _t + stand + late)
	Bits.of(self).source(attack.look, (global_position + spot(degrees, far)).round(), 3.0, stand, power, late)


func _exit_tree() -> void:
	if is_instance_valid(_arc):
		_arc.queue_free()


func _sound(id: StringName, db: float) -> void:
	var p := AudioStreamPlayer2D.new()
	p.stream = load("res://assets/audio/sfx/%s.tres" % id)
	p.bus = &"SFX"
	p.volume_db = db
	p.max_distance = 420.0
	add_child(p)
	p.play()
