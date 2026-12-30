class_name ElementSlash
extends Node2D
## What the Crushing Slash does with an elemental sword in hand (docs/combat.md "Elements of the Crushing Slash"). Same movement, same blow; but where
## the blade comes down the element breaks loose: one great cut of it (SpellArc), then it runs on through the ground ahead (SpellGround, a line) and
## comes up out of it one place after the other (Bits.source), out to the attack's `field`, which strikes who stands there. Then calm: it thins out.
## Manny's word for skills: rich, clean, detailed, flowing naturally, strong but never overwhelming, never hiding the fighters; the world doesn't darken.
## One on every PC in co-op; only the one whose knight it is deals the damage (ElementSlash.strike).

const FIRST := 19.0 ## px from him where it first comes up
const FAST := 0.0036 ## s it takes to run on one px
const SWEEP := 0.34 ## s the sweep is seen
const POWER: Array[float] = [0.7, 0.95, 1.15, 0.95, 0.7] ## small to tall and down again
## element -> how long it stands, how long it takes to go; stones thrown up (Rubble) and their color; light: [color, strength]; sound
const KINDS := {
	&"fire": {"stand": 1.1, "go": 0.6, "stones": 5, "tone": Color("3a2c24"), "light": [Color("ff8a3c"), 1.25], "sound": &"spell_fire"},
	&"frost": {"stand": 1.2, "go": 0.7, "stones": 0, "tone": Color("a9cbe0"), "light": [Color("9fd0ff"), 0.5], "sound": &"spell_frost"},
	&"lightning": {"stand": 0.5, "go": 0.35, "stones": 5, "tone": Color(0, 0, 0, 0), "light": [Color("a79cff"), 1.3], "sound": &"storm_bolt"},
	&"earth": {"stand": 0.8, "go": 0.6, "stones": 24, "tone": Color(0, 0, 0, 0), "light": [Color.BLACK, 0.0], "sound": &"spell_stone"},
	&"holy": {"stand": 0.8, "go": 0.8, "stones": 0, "tone": Color(0, 0, 0, 0), "light": [Color("ffd98a"), 1.3], "sound": &"spell_holy"},
	&"dark": {"stand": 0.9, "go": 0.7, "stones": 0, "tone": Color("37323c"), "light": [Color("6a4fd0"), 0.4], "sound": &"spell_dark"},
	&"blood": {"stand": 0.55, "go": 1.2, "stones": 0, "tone": Color(0, 0, 0, 0), "light": [Color("d02030"), 0.3], "sound": &"spell_blood"},
	&"nature": {"stand": 1.1, "go": 0.7, "stones": 0, "tone": Color(0, 0, 0, 0), "light": [Color.BLACK, 0.0], "sound": &"spell_roots"},
	&"wind": {"stand": 0.8, "go": 0.5, "stones": 0, "tone": Color(0, 0, 0, 0), "light": [Color("bfe8e0"), 0.2], "sound": &"spell_wind"},
	&"bone": {"stand": 0.6, "go": 0.7, "stones": 6, "tone": Color("d8c8a4"), "light": [Color.BLACK, 0.0], "sound": &"spell_bone"},
	&"poison": {"stand": 1.2, "go": 0.7, "stones": 0, "tone": Color(0, 0, 0, 0), "light": [Color("9ad02a"), 0.55], "sound": &"spell_poison"},
	&"water": {"stand": 0.6, "go": 0.7, "stones": 0, "tone": Color(0, 0, 0, 0), "light": [Color("6fc0e6"), 0.25], "sound": &"spell_water"},
}
const LASTS := 3.4 ## s till even the mark is gone

var knight: Player
var attack: AttackData
var element: StringName
var aim := Vector2.RIGHT
var struck: Array[Monster] = [] ## whom the line has hit
var _kind: Dictionary
var _deals: bool = false
var _weapon: ItemData
var _t: float = 0.0
var _ticks: int = 0
var _sweep: SpellArc
var _mark: SpellGround
var _light := PointLight2D.new()
var _night: float = 0.0
var _rng := RandomNumberGenerator.new() # (its own: looks must not touch the game's dice)

static func strike(p: Player, a: AttackData, at: Vector2, way: Vector2) -> ElementSlash:
	var s := ElementSlash.new()
	s.knight = p
	s.attack = a
	s.element = a.look
	s.aim = way.normalized()
	s.position = at.round()
	p.get_parent().add_child(s)
	return s


func _ready() -> void:
	name = "ElementSlash"
	add_to_group(&"element_slash")
	add_to_group(&"night_light")
	z_index = 3
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_rng.randomize()
	_kind = KINDS[element]
	_deals = not knight.remote and not knight.on_boards
	_weapon = knight.equipment.get_item(ItemData.Slot.PRIMARY)
	var clock := get_node_or_null(^"/root/GameClock")
	_night = float(clock.call(&"darkness")) if clock else 0.0
	var fx := Bits.of(self)
	var toward := Vector2(aim.x, aim.y / SpellArc.SQUASH).angle()
	_sweep = SpellArc.make(get_parent(), element, position + aim * 6.0, toward, 30.0, 13.0, 4.0)
	_mark = SpellGround.lay(self, element, global_position + aim * 8.0 + Vector2(0, 2), 0.0, aim, reach() - 6.0)
	var step := (reach() - FIRST - 4.0) / (POWER.size() - 1)
	for i in POWER.size():
		var far := FIRST + step * i
		var at := (global_position + aim * far + aim.orthogonal() * _rng.randf_range(-3.0, 3.0) + Vector2(0, 2)).round()
		fx.source(element, at, 4.0, float(_kind["stand"]) * _rng.randf_range(0.85, 1.1), POWER[i], far * FAST + 0.02)
	fx.burst(element, global_position + aim * 14.0, 3.0, aim, 1.25)
	_put_light()
	if int(_kind["stones"]) > 0:
		Rubble.burst(get_parent(), global_position + aim * 20.0, int(_kind["stones"]), 0.7, 1.0, _kind["tone"])
	_sound(_kind["sound"], -7.0)


func reach() -> float:
	return attack.field.reach if attack.field else 60.0


func night_light() -> Vector2:
	return Vector2(110.0, clampf(_light.energy, 0.0, 1.0))


func _put_light() -> void:
	_light.texture = LivingArmor._softness()
	_light.texture_scale = 210.0 / _light.texture.get_width()
	_light.color = _kind["light"][0]
	_light.range_item_cull_mask = 1 | Roof.LAYER
	_light.position = aim * 30.0
	_light.energy = 0.0
	_light.enabled = float(_kind["light"][1]) > 0.0
	add_child(_light)


func _exit_tree() -> void:
	for s: Node in [_mark, _sweep]:
		if is_instance_valid(s):
			s.queue_free()


func _process(delta: float) -> void:
	_t += delta
	# the cut: there at once from one end to the other, on a little, gone
	var k := _t / SWEEP
	if is_instance_valid(_sweep):
		_sweep.place(position + aim * lerpf(4.0, 14.0, 1.0 - pow(1.0 - minf(k, 1.0), 2.0)))
		_sweep.turn(lerpf(-1.35, 1.35, smoothstep(0.0, 0.3, k)), 1.0, 2.7)
		_sweep.fade(1.0 - smoothstep(0.35, 1.0, k))
	var end := reach() * FAST
	var stand: float = _kind["stand"]
	var go: float = _kind["go"]
	_mark.tell(&"grown", clampf(_t / end, 0.0, 1.0))
	_mark.tell(&"left", 1.0 - smoothstep(stand + 0.2, stand + go + 0.6, _t))
	var burst := exp(-_t * 5.0)
	var calm := 1.0 - smoothstep(stand, stand + go, _t)
	_light.energy = float(_kind["light"][1]) * (0.9 * burst + 0.4 * calm) * smoothstep(0.0, 0.04, _t) * (0.55 - 0.2 * _night)
	if attack.field:
		_strikes()
	if _t > LASTS:
		queue_free()


# ---------------------------------------------------------------- what it does

## Whoever stands in the line is hit as it reaches him (`struck`), and again every zone_tick while it burns (zone_duration).
func _strikes() -> void:
	var count := maxi(roundi(attack.field.zone_duration / attack.field.zone_tick), 1)
	if _t < reach() * FAST + 0.12:
		for m in foes(minf(_t / FAST, reach())):
			if not struck.has(m):
				struck.append(m)
				_hit(m)
				if element == &"lightning":
					_leap(m)
	elif _ticks < count - 1 and _t >= attack.field.zone_tick * (_ticks + 1):
		_ticks += 1
		for m in foes(reach()):
			Bits.of(self).burst(element, m.global_position, 4.0, Vector2.ZERO, 0.5)
			_hit(m)


func foes(far: float) -> Array[Monster]:
	return AttackResolver.targets(get_tree(), attack.field, global_position, aim, far) if far > 1.0 else ([] as Array[Monster])


func _hit(m: Monster) -> void:
	if not _deals or not is_instance_valid(knight):
		return
	var h := AttackResolver.hit(m, attack.field, _weapon, knight, global_position, knight.equipment.total(&"offense"), knight.equipment.total(&"precision"))
	ImpactFx.spawn(get_parent(), m.hurt_box().get_center(), aim, element, h.health_damage / 5.0)
	if attack.field.gives_health > 0.0:
		knight.heal(attack.field.gives_health)


## The storm jumps on, from the one it struck to the nearest others that weren't in its way.
func _leap(from: Monster) -> void:
	var near: Array[Monster] = []
	for n in get_tree().get_nodes_in_group(&"monster"):
		var m := n as Monster
		if m and m.state != Monster.State.DEAD and not struck.has(m) and m.global_position.distance_to(from.global_position) < 62.0:
			near.append(m)
	near.sort_custom(func(a: Monster, b: Monster) -> bool: return a.global_position.distance_squared_to(from.global_position) < b.global_position.distance_squared_to(from.global_position))
	for m in near.slice(0, 2):
		struck.append(m)
		leap(self, from, m)
		_hit(m)


## Lightning from one foe to another.
static func leap(by: Node, from: Monster, to: Monster) -> void:
	var fx := Bits.of(by)
	var a := from.hurt_box().get_center()
	var b := to.hurt_box().get_center()
	for i in 2:
		fx.bolt(Vector2(a.x, from.global_position.y), from.global_position.y - a.y, Vector2(b.x, to.global_position.y), to.global_position.y - b.y, 0.26 - 0.1 * i, 0.13 + 0.05 * i)
	fx.burst(&"lightning", Vector2(b.x, to.global_position.y), to.global_position.y - b.y, Vector2.ZERO, 0.5)


func _sound(id: StringName, db: float) -> void:
	var p := AudioStreamPlayer2D.new()
	p.stream = load("res://assets/audio/sfx/%s.tres" % id)
	p.bus = &"SFX"
	p.volume_db = db
	p.max_distance = 520.0
	add_child(p)
	p.play()
