class_name SkillFx
extends Node2D
## What the skills 5 to 10 have in common (docs/combat.md "Skills 5 to 10"): a node beside the fighters that is there while the skill lasts and a little
## longer. It knows whose skill it is, where the clip is by now (`now`), what element is in it, and helps to draw (Bits, SpellArc, a light) and, for the
## elements, to strike once more with the attack's `field`. One on every PC in co-op; only the one whose knight it is deals the harm.
## The rules (harm, guard, boons, moving) are the Player's and the attack's: these classes only show them, except for what an element does afterwards.
## Manny's word for skills: rich, clean, detailed, flowing naturally, one strong moment, then calm; never hiding the fighters; the world doesn't darken.

const SQUASH := SpellArc.SQUASH

var knight: Player
var attack: AttackData
var element: StringName
var aim := Vector2.RIGHT
var struck: Array[Monster] = [] ## whom the element has had
var _kind: Dictionary = {} ## ElementSlash.KINDS of it
var _t: float = 0.0
var _over: float = -1.0 ## s since the clip was left (-1: he is still in it)
var _last: float = 0.0
var _ended_well: bool = false
var _deals: bool = false
var _weapon: ItemData
var _later: Array[Dictionary] = []
var _light: PointLight2D
var _bright: float = 0.0
var _night: float = 0.0
var _seen: int = -1
var _rng := RandomNumberGenerator.new() # (its own: looks must not touch the game's dice)


func begin(p: Player, a: AttackData) -> SkillFx:
	knight = p
	attack = a
	element = a.look
	aim = p._attack_aim
	position = p.drawn_position()
	_kind = ElementSlash.KINDS.get(element, {})
	p.get_parent().add_child(self)
	return self


func _ready() -> void:
	name = "SkillFx"
	add_to_group(&"skill_fx")
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_rng.randomize()
	_deals = not knight.remote and not knight.on_boards
	_weapon = knight.equipment.get_item(ItemData.Slot.PRIMARY)
	var clock := get_node_or_null(^"/root/GameClock")
	_night = float(clock.call(&"darkness")) if clock else 0.0
	_begin()


func _process(delta: float) -> void:
	_t += delta
	if _over < 0.0:
		if is_instance_valid(knight) and knight.current_attack() == attack and knight.sprite.frame + 0.01 >= floorf(_last):
			_last = knight.sprite.frame + knight.sprite.frame_progress
			position = knight.drawn_position()
			for f in range(_seen + 1, int(_last) + 1):
				_at_frame(f)
			_seen = int(_last)
		else:
			_over = 0.0
			_ended_well = _last >= _enough()
			_left()
	else:
		_over += delta
	for l in _later.duplicate():
		l["in"] = float(l["in"]) - delta
		if l["in"] <= 0.0:
			_later.erase(l)
			(l["do"] as Callable).call()
	_step(delta)
	if _light:
		_bright = move_toward(_bright, 0.0, delta * 2.6)
		_light.energy = _bright * (0.55 - 0.2 * _night)
	if _over > _stays() and _later.is_empty():
		queue_free()


# what each of them does
func _begin() -> void: pass
func _at_frame(_f: int) -> void: pass
func _step(_delta: float) -> void: pass
func _left() -> void: pass
func _stays() -> float: return 0.7
## The frame from which on the skill has done what it is for (left before that, it was broken off).
func _enough() -> float: return 3.0


func now() -> float:
	return _last


func is_over() -> bool:
	return _over >= 0.0


## In `seconds` (nothing happens any more once the node is gone).
func later(seconds: float, what: Callable) -> void:
	_later.append({"in": seconds, "do": what})


func fx() -> Bits:
	return Bits.of(self)


## The element's things, or sparks off the iron.
func stuff() -> StringName:
	return element if element != &"" else &"steel"


func toward() -> float:
	return Vector2(aim.x, aim.y / SQUASH).angle()


## A spot on the ground `far` px from him, `degrees` from the aim (+ his right).
func spot(degrees: float, far: float) -> Vector2:
	var way := aim.rotated(deg_to_rad(degrees))
	return Vector2(way.x, way.y) * far


func wave(at: Vector2, from: float, to: float, life: float, wide: float, half: float = 9.0, late: float = 0.0, of: StringName = &"-") -> SpellArc:
	var a := SpellArc.wave(get_parent(), element if of == &"-" else of, at, from, to, life, wide, toward(), Vector2(-half, half), late)
	if of == &"steel" or (of == &"-" and element == &""):
		a.most = 0.5 # (plain air: seen, but never brighter than the fighters)
	return a


## A bow of it that stays before him: half as wide as `half` radians each side. (Whoever makes it moves and fades it.)
func bow(far: float, wide: float, half: float, up: float, of: StringName = &"-") -> SpellArc:
	var a := SpellArc.make(get_parent(), element if of == &"-" else of, position, toward(), far, wide, up, far + 6.0)
	a.tell(&"ring", 1.0)
	a.tell(&"ends", Vector2(-half, half))
	a.fade(0.0)
	return a


func sound(id: StringName, db: float = -6.0) -> void:
	var p := AudioStreamPlayer2D.new()
	p.stream = load("res://assets/audio/sfx/%s.tres" % id)
	p.bus = &"SFX"
	p.volume_db = db
	p.max_distance = 520.0
	add_child(p)
	p.play()


func element_sound(db: float = -9.0) -> void:
	if not _kind.is_empty():
		sound(_kind["sound"], db)


## A short light at `at` (from here), as bright as the element is (steel: a pale flash).
func shine(at: Vector2, strength: float = 1.0) -> void:
	var c: Array = _kind.get("light", [Color("ffe9c4"), 0.55])
	if float(c[1]) <= 0.0:
		return
	if _light == null:
		_light = PointLight2D.new()
		_light.texture = LivingArmor._softness()
		_light.texture_scale = 130.0 / _light.texture.get_width()
		_light.color = c[0]
		_light.range_item_cull_mask = 1 | Roof.LAYER
		add_child(_light)
		add_to_group(&"night_light")
	_light.position = at
	_bright = maxf(_bright, float(c[1]) * strength)


func night_light() -> Vector2:
	return Vector2(100.0, clampf(_light.energy, 0.0, 1.0) if _light else 0.0)


func stones(at: Vector2, many: int, force: float) -> void:
	Rubble.burst(get_parent(), at, many, force, 1.0, _kind.get("tone", Color(0, 0, 0, 0)))


func dust(at: Vector2, many: int, wide: float, way: Vector2 = Vector2.ZERO) -> void:
	var b := fx()
	for i in many:
		var w := way if way != Vector2.ZERO else Vector2.from_angle(TAU * (i + _rng.randf()) / many)
		var p := b._flung(b.add(Bits.Kind.PUFF, at + Vector2(w.x, w.y * 0.6) * wide * 0.3, 1.0, _rng.randf_range(0.5, 0.9), _rng.randf_range(0.8, 1.3), &"dust", 0.9), w, 0.35, wide, wide * 2.2, 3.0, 12.0, 0.0, 3.0)
		p.lands = 0


# ---------------------------------------------------------------- what the element does afterwards

## Everybody in the attack's `field` (from `at`, toward `way`) is struck by it. `once`: nobody a second time.
func strike(at: Vector2, way: Vector2, once: bool = false, reach: float = -1.0) -> Array[Monster]:
	var hit_now: Array[Monster] = []
	if attack.field == null:
		return hit_now
	for m in AttackResolver.targets(get_tree(), attack.field, at + Vector2(0, -6), way, reach):
		if once and m in struck:
			continue
		struck.append(m)
		hit_now.append(m)
		strike_one(m, at)
	return hit_now


func strike_one(m: Monster, from: Vector2) -> void:
	fx().burst(stuff(), m.global_position + Vector2(0, 1), 6.0, Vector2.ZERO, 0.6)
	if not _deals or not is_instance_valid(knight) or attack.field == null:
		return
	var h := AttackResolver.hit(m, attack.field, _weapon, knight, from, knight.equipment.total(&"offense"), knight.equipment.total(&"precision"))
	ImpactFx.spawn(get_parent(), m.hurt_box().get_center(), (m.global_position - from).normalized(), stuff(), h.health_damage / 5.0)
	if attack.field.gives_health > 0.0:
		knight.heal(attack.field.gives_health)


## The storm goes on from `from` to the nearest others it hasn't had.
func leap(from: Monster, many: int, far: float = 66.0) -> void:
	var near: Array[Monster] = []
	for n in get_tree().get_nodes_in_group(&"monster"):
		var m := n as Monster
		if m and m != from and m.state != Monster.State.DEAD and not m in struck and m.global_position.distance_to(from.global_position) < far:
			near.append(m)
	near.sort_custom(func(a: Monster, b: Monster) -> bool: return a.global_position.distance_squared_to(from.global_position) < b.global_position.distance_squared_to(from.global_position))
	for m in near.slice(0, many):
		struck.append(m)
		ElementSlash.leap(self, from, m)
		strike_one(m, from.global_position)


## A pale picture of what he holds (his shield, his sword) where it was a moment ago.
func ghost_of(held: Sprite2D, seconds: float = 0.13, tint: Color = Color(0.92, 0.96, 1.05, 0.32), grown: float = 1.0) -> void:
	if held == null or held.texture == null:
		return
	var g := Sprite2D.new()
	g.texture = held.texture
	g.centered = held.centered
	g.offset = held.offset
	g.flip_h = held.flip_h
	g.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	g.modulate = tint
	g.top_level = true
	add_child(g)
	g.global_transform = held.global_transform
	var tw := g.create_tween()
	tw.set_parallel()
	tw.tween_property(g, "modulate:a", 0.0, seconds)
	if grown != 1.0:
		tw.tween_property(g, "scale", g.scale * grown, seconds).set_ease(Tween.EASE_OUT)
	tw.chain().tween_callback(g.queue_free)
