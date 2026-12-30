class_name ElementSlash
extends Node2D
## What the Crushing Slash does with an elemental sword in hand (docs/combat.md "Elements of the Crushing Slash"). Same movement, same blow; but where
## the blade comes down the element breaks loose: one great sweep of it, then it runs on through the ground ahead (flames, ice, bolts, rock, light, claws
## of shadow, thorns: small, tall, small), out to the attack's `field` (a line), which strikes who stands there. Then calm: the mark on the ground fades.
## Manny's word for skills: realistic, natural, with depth, strong but never overwhelming; no flicker, the world doesn't darken.
## One on every PC in co-op; only the one whose knight it is deals the damage (ElementSlash.strike). Pictures: tools/make_element_slash_art.py, FINE px
## of them for one of the world. What stands in the line are Sprite2Ds among everybody else, so he and the monsters go before and behind them.

const ART := "res://assets/art/fx/element_slash/%s.png"
const LOOK := preload("res://game/combat/element_slash.gdshader")
const FINE := 3.0
const SLASH := Rect2(0, 0, 210, 200)
const MARK := Rect2(212, 0, 264, 64)
const THING := Vector2(84, 140)
const FOOT := Vector2(42, 130)
const FIRST := 19.0 ## px from him where the first thing comes up
const FAST := 0.0036 ## s it takes to run on one px
const SWEEP := 0.34 ## s the sweep is seen
const ORDER: Array[int] = [1, 3, 4, 2, 0] ## small to tall and down again
## element -> solid (1) or light (0); px the things sway; how long they stand, how long they take to go; stones thrown up and their color; dust
## (transparent: none); specks: [color, how many, pull]; light: [color, strength]; sounds
const KINDS := {
	&"fire": {"solid": 0.0, "sway": 13.0, "stand": 1.25, "go": 0.6, "stones": 7, "tone": Color("3a2c24"), "dust": Color("4a4038"), "motes": [Color("ffb14a"), 26, -46.0],
		"light": [Color("ff8a3c"), 1.25], "sound": &"spell_fire", "cold": Color(0.05, 0.035, 0.03, 1.0)},
	&"frost": {"solid": 1.0, "sway": 0.0, "stand": 1.3, "go": 0.7, "stones": 9, "tone": Color("a9cbe0"), "dust": Color("c3d3de"), "motes": [Color("dff2ff"), 18, 14.0],
		"light": [Color("9fd0ff"), 0.5], "sound": &"spell_frost", "cold": Color(0, 0, 0, 0)},
	&"lightning": {"solid": 0.0, "sway": 0.0, "stand": 0.42, "go": 0.25, "stones": 12, "tone": Color(0, 0, 0, 0), "dust": Color("75706e"), "motes": [Color("c9bfff"), 18, 40.0],
		"light": [Color("a79cff"), 1.3], "sound": &"storm_bolt", "cold": Color(0.05, 0.04, 0.05, 1.0)},
	&"earth": {"solid": 1.0, "sway": 0.0, "stand": 1.2, "go": 0.55, "stones": 30, "tone": Color(0, 0, 0, 0), "dust": Color("9a8468"), "motes": [Color("8d7552"), 16, 190.0],
		"light": [Color.BLACK, 0.0], "sound": &"spell_stone", "cold": Color(0, 0, 0, 0)},
	&"holy": {"solid": 0.0, "sway": 3.0, "stand": 0.8, "go": 0.8, "stones": 5, "tone": Color(0, 0, 0, 0), "dust": Color(0, 0, 0, 0), "motes": [Color("ffe9a6"), 26, -16.0],
		"light": [Color("ffd98a"), 1.3], "sound": &"spell_holy", "cold": Color(0, 0, 0, 0)},
	&"dark": {"solid": 1.0, "sway": 9.0, "stand": 0.95, "go": 0.8, "stones": 6, "tone": Color("37323c"), "dust": Color("2b2632"), "motes": [Color("7f63d8"), 16, -22.0],
		"light": [Color("6a4fd0"), 0.4], "sound": &"spell_dark", "cold": Color(0, 0, 0, 0)},
	&"blood": {"solid": 1.0, "sway": 0.0, "stand": 1.15, "go": 0.7, "stones": 8, "tone": Color(0, 0, 0, 0), "dust": Color("6a4a42"), "motes": [Color("b3121e"), 22, 210.0],
		"light": [Color("d02030"), 0.3], "sound": &"spell_roots", "cold": Color(0, 0, 0, 0)},
	&"nature": {"solid": 1.0, "sway": 5.0, "stand": 1.2, "go": 0.7, "stones": 9, "tone": Color(0, 0, 0, 0), "dust": Color("6a5a42"), "motes": [Color("8fb653"), 22, 40.0],
		"light": [Color.BLACK, 0.0], "sound": &"spell_roots", "cold": Color(0, 0, 0, 0)},
	&"wind": {"solid": 0.25, "sway": 10.0, "stand": 0.9, "go": 0.5, "stones": 4, "tone": Color(0, 0, 0, 0), "dust": Color("b0aa98"), "motes": [Color("d6efe9"), 26, -18.0],
		"light": [Color("bfe8e0"), 0.2], "sound": &"spell_wind", "cold": Color(0, 0, 0, 0)},
	&"bone": {"solid": 1.0, "sway": 0.0, "stand": 1.2, "go": 0.6, "stones": 16, "tone": Color("d8c8a4"), "dust": Color("a89c84"), "motes": [Color("e4d7b4"), 18, 170.0],
		"light": [Color.BLACK, 0.0], "sound": &"spell_bone", "cold": Color(0, 0, 0, 0)},
	&"poison": {"solid": 1.0, "sway": 4.0, "stand": 1.1, "go": 0.6, "stones": 0, "tone": Color(0, 0, 0, 0), "dust": Color("5f6e2c"), "motes": [Color("b4e034"), 22, 150.0],
		"light": [Color("9ad02a"), 0.55], "sound": &"spell_poison", "cold": Color(0, 0, 0, 0)},
	&"water": {"solid": 0.85, "sway": 5.0, "stand": 0.7, "go": 0.5, "stones": 0, "tone": Color(0, 0, 0, 0), "dust": Color(0, 0, 0, 0), "motes": [Color("bfe4f2"), 34, 190.0],
		"light": [Color("6fc0e6"), 0.25], "sound": &"spell_water", "cold": Color(0, 0, 0, 0)},
}
const LASTS := 3.4 ## s till even the mark is gone

var knight: Player
var attack: AttackData
var element: StringName
var aim := Vector2.RIGHT
var struck: Array[Monster] = [] ## whom the line has hit
var _kind: Dictionary
var _sheet: Texture2D
var _deals: bool = false
var _weapon: ItemData
var _t: float = 0.0
var _ticks: int = 0
var _sweep := Sprite2D.new()
var _mark := Sprite2D.new()
var _scorch: Sprite2D
var _things: Array[Dictionary] = [] # {"node", "from", "far"}
var _light := PointLight2D.new()
var _night: float = 0.0
var _arcs: Array[Dictionary] = [] # the storm's leaps: {"way", "t"}
var _rng := RandomNumberGenerator.new() # (its own: looks must not touch the game's dice)

static var _stuff: ShaderMaterial


static func stuff() -> ShaderMaterial:
	if _stuff == null:
		_stuff = ShaderMaterial.new()
		_stuff.shader = LOOK
	return _stuff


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
	_sheet = load(ART % element)
	_deals = not knight.remote and not knight.on_boards
	_weapon = knight.equipment.get_item(ItemData.Slot.PRIMARY)
	var clock := get_node_or_null(^"/root/GameClock")
	_night = float(clock.call(&"darkness")) if clock else 0.0
	_put_sweep()
	_put_mark()
	_put_things()
	_put_light()
	_specks()
	var parent := get_parent()
	var mid := global_position + aim * 20.0
	var stones := Rubble.burst(parent, mid, int(_kind["stones"]), 0.7, 1.0, _kind["tone"])
	stones.lamp_color = (_kind["light"][0] as Color) if float(_kind["light"][1]) > 0.0 else Color.BLACK
	stones.lamp = 0.6 * float(_kind["light"][1])
	create_tween().tween_property(stones, "lamp", 0.0, 0.7)
	if (_kind["dust"] as Color).a > 0.0:
		SmokePuffs.ring(parent, mid, 7, 26.0, _kind["dust"], 0.42)
	_sound(_kind["sound"], -7.0)


func reach() -> float:
	return attack.field.reach if attack.field else 60.0


func night_light() -> Vector2:
	return Vector2(110.0, clampf(_light.energy, 0.0, 1.0))


## A picture of the sheet as a sprite: `at` = the px of the picture that lies on its place.
func _sprite(s: Sprite2D, part: Rect2, at: Vector2, mode: float) -> Sprite2D:
	s.texture = _sheet
	s.region_enabled = true
	s.region_rect = part
	s.centered = false
	s.offset = -at
	s.material = stuff()
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	s.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	s.set_instance_shader_parameter(&"part", Vector4(part.position.x, part.position.y, part.size.x, part.size.y))
	s.set_instance_shader_parameter(&"mode", mode)
	s.set_instance_shader_parameter(&"solid", _kind["solid"])
	s.set_instance_shader_parameter(&"dim", lerpf(1.0, 0.42, _night)) # (it isn't lit by the lamps: a middle way)
	s.set_instance_shader_parameter(&"grown", 0.0)
	return s


func _put_sweep() -> void:
	_sprite(_sweep, SLASH, Vector2(178, 100), 2.0) # (its edge just before its place)
	add_child(_sweep)


## Lying on the ground: turned along his aim, then pressed flat, as everything seen from above at a slant.
func _flat(turn: float, size: float) -> Transform2D:
	return Transform2D(0.0, Vector2(1.0, 0.8), 0.0, Vector2.ZERO) * Transform2D(turn, Vector2.ONE * size, 0.0, Vector2.ZERO)


func _put_mark() -> void:
	var low := get_tree().get_first_node_in_group(&"farm_land") as Node
	var ground := low.get_parent() if low and low.get_parent() else get_parent()
	var long := (reach() - 6.0) / (MARK.size.x / FINE)
	for s: Sprite2D in ([_mark] if (_kind["cold"] as Color).a <= 0.0 else [Sprite2D.new(), _mark]):
		_sprite(s, MARK, Vector2(0, 32), 1.0)
		ground.add_child(s)
		if low and low.get_parent():
			ground.move_child(s, low.get_index() + 1)
		s.global_transform = _flat(aim.angle(), 1.0 / FINE) * Transform2D(0.0, Vector2(long, 1.15), 0.0, Vector2.ZERO)
		s.global_position = global_position + aim * 8.0 + Vector2(0, 2)
		if s != _mark:
			_scorch = s
			var c: Color = _kind["cold"]
			s.set_instance_shader_parameter(&"burn", Vector4(c.r, c.g, c.b, 1.0))
	if _scorch:
		ground.move_child(_scorch, _mark.get_index())


func _put_things() -> void:
	var step := (reach() - FIRST - 4.0) / (ORDER.size() - 1)
	for i in ORDER.size():
		var far := FIRST + step * i
		var s := Sprite2D.new()
		_sprite(s, Rect2(Vector2(THING.x * ORDER[i], 200), THING), FOOT, 0.0)
		s.flip_h = false
		var turned := -1.0 if aim.x < -0.15 or (absf(aim.x) <= 0.15 and i % 2 == 0) else 1.0 # (they lean the way he struck)
		s.scale = Vector2(turned, 1.0) * _rng.randf_range(0.92, 1.08) / FINE
		get_parent().add_child(s)
		s.global_position = (global_position + aim * far + aim.orthogonal() * _rng.randf_range(-3.0, 3.0) + Vector2(0, 3)).round()
		s.set_instance_shader_parameter(&"sway", _kind["sway"])
		_things.append({"node": s, "from": far * FAST + 0.02, "far": far, "seed": _rng.randf() * 20.0})


func _put_light() -> void:
	_light.texture = LivingArmor._softness()
	_light.texture_scale = 210.0 / _light.texture.get_width()
	_light.color = _kind["light"][0]
	_light.range_item_cull_mask = 1 | Roof.LAYER
	_light.position = aim * 30.0
	_light.energy = 0.0
	_light.enabled = float(_kind["light"][1]) > 0.0
	add_child(_light)


## Sparks, flakes, drops: a few off the blade as it lands, some more along the line.
func _specks() -> void:
	var how: Array = _kind["motes"]
	var c: Color = how[0]
	for i in 2:
		var p := CPUParticles2D.new()
		p.one_shot = i == 0
		p.explosiveness = 0.9 if i == 0 else 0.0
		p.amount = int(how[1]) if i == 0 else maxi(int(how[1]) / 2, 6)
		p.lifetime = 0.55 if i == 0 else 0.9
		p.lifetime_randomness = 0.5
		p.local_coords = false
		p.scale_amount_min = 0.5
		p.scale_amount_max = 1.1
		p.direction = Vector2(aim.x, aim.y - 0.5) if i == 0 else Vector2(0, -1)
		p.spread = 48.0
		p.initial_velocity_min = 30.0 if i == 0 else 4.0
		p.initial_velocity_max = 110.0 if i == 0 else 22.0
		p.damping_min = 60.0 if i == 0 else 0.0
		p.damping_max = 120.0 if i == 0 else 4.0
		p.gravity = Vector2(0, how[2])
		p.position = aim * 14.0
		if i == 1:
			p.emission_shape = CPUParticles2D.EMISSION_SHAPE_POINTS
			var along := PackedVector2Array()
			for q in 24:
				along.append(aim * (reach() - 14.0) * q / 23.0 + Vector2(_rng.randf_range(-6, 6), _rng.randf_range(-6, 4)))
			p.emission_points = along
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
		g.colors = PackedColorArray([Color(c.lightened(0.5), 0.0 if i == 1 else 1.0), Color(c, 0.9), Color(c.darkened(0.4), 0.0)])
		p.color_ramp = g
		add_child(p)
		p.emitting = true
		if i == 1:
			get_tree().create_timer(float(_kind["stand"])).timeout.connect(p.set_emitting.bind(false))


func _exit_tree() -> void:
	for s: Node in [_mark, _scorch] + _things.map(func(q: Dictionary) -> Node: return q["node"]):
		if is_instance_valid(s):
			s.queue_free()


func _process(delta: float) -> void:
	_t += delta
	# the sweep: there at once from one end to the other, on a little, gone
	var k := _t / SWEEP
	_sweep.visible = k < 1.0
	if _sweep.visible:
		_sweep.transform = _flat(aim.angle(), lerpf(0.72, 0.9, 1.0 - pow(1.0 - k, 3.0)) / FINE)
		_sweep.position = aim * lerpf(22.0, 34.0, 1.0 - pow(1.0 - k, 2.0)) + Vector2(0, -4)
		_sweep.set_instance_shader_parameter(&"grown", smoothstep(0.0, 0.24, k))
		_sweep.set_instance_shader_parameter(&"left", (1.0 - smoothstep(0.42, 1.0, k)) * (0.9 if float(_kind["solid"]) > 0.5 else 1.0))
	var end := reach() * FAST
	var stand: float = _kind["stand"]
	var go: float = _kind["go"]
	_mark.set_instance_shader_parameter(&"grown", clampf(_t / end, 0.0, 1.0))
	_mark.set_instance_shader_parameter(&"left", 1.0 - smoothstep(stand, stand + (0.9 if _scorch else 1.8), _t))
	if _scorch:
		_scorch.set_instance_shader_parameter(&"grown", clampf(_t / end, 0.0, 1.0))
		_scorch.set_instance_shader_parameter(&"left", 0.62 * (1.0 - smoothstep(2.2, LASTS, _t)))
	for q in _things:
		_rise(q, stand, go)
	var burst := exp(-_t * 5.0)
	var calm := 1.0 - smoothstep(stand, stand + go, _t)
	_light.energy = float(_kind["light"][1]) * (0.9 * burst + 0.4 * calm) * smoothstep(0.0, 0.04, _t) * (0.55 - 0.2 * _night)
	if attack.field:
		_strikes()
	for i in range(_arcs.size() - 1, -1, -1):
		_arcs[i]["t"] += delta
		if float(_arcs[i]["t"]) > 0.3:
			_arcs.remove_at(i)
	queue_redraw()
	if _t > LASTS:
		queue_free()


## One of the things in the line, by its own clock.
func _rise(q: Dictionary, stand: float, go: float) -> void:
	var s: Sprite2D = q["node"]
	var t := _t - float(q["from"])
	s.visible = t > 0.0 and t < stand + go + 0.1
	if not s.visible:
		return
	s.set_instance_shader_parameter(&"age", _t + float(q["seed"]))
	var gone := smoothstep(stand, stand + go, t)
	if element == &"lightning": # there at once; a weaker second stroke the same way
		var a := exp(-t * 7.0) + 0.7 * exp(-pow((t - 0.3) / 0.07, 2.0))
		s.set_instance_shader_parameter(&"grown", 1.0)
		s.set_instance_shader_parameter(&"left", clampf(a, 0.0, 1.0) * (1.0 - gone))
		return
	# up fast, a little too far, back; solid things sink again, light and smoke thin out
	var up := clampf(t / (0.13 if float(_kind["solid"]) > 0.5 else 0.2), 0.0, 1.0)
	var over := sin(clampf(t / 0.3, 0.0, 1.0) * PI) * 0.05
	var sinks := 0.8 if element in [&"earth", &"blood"] else (0.25 if element == &"frost" else 0.0)
	s.set_instance_shader_parameter(&"grown", clampf(1.0 - pow(1.0 - up, 3.0) - sinks * gone * gone, 0.0, 1.0))
	s.scale.y = absf(s.scale.x) * (1.0 + over + (0.25 * gone if element in [&"dark", &"holy"] else 0.0))
	s.set_instance_shader_parameter(&"left", 1.0 - gone * (0.75 if element == &"earth" else 1.0))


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
		_arcs.append({"way": _broken(from.hurt_box().get_center() - global_position, m.hurt_box().get_center() - global_position), "t": 0.0})
		_hit(m)


func _broken(a: Vector2, b: Vector2) -> PackedVector2Array:
	var way := PackedVector2Array([a, b])
	while way[0].distance_to(way[1]) > 2.6:
		var finer := PackedVector2Array([way[0]])
		for i in range(1, way.size()):
			var step := way[i] - way[i - 1]
			finer.append(way[i - 1] + step * 0.5 + step.orthogonal() * _rng.randfn(0.0, 0.14))
			finer.append(way[i])
		way = finer
	return way


func _draw() -> void:
	for arc in _arcs:
		var a := pow(1.0 - float(arc["t"]) / 0.3, 1.5)
		var way: PackedVector2Array = arc["way"]
		if way.size() > 1:
			draw_polyline(way, Color(0.35, 0.3, 0.93, 0.25 * a), 4.0, true)
			draw_polyline(way, Color(0.63, 0.59, 1.0, 0.6 * a), 1.3, true)
			draw_polyline(way, Color(0.97, 0.95, 1.0, a), 0.6, true)


func _sound(id: StringName, db: float) -> void:
	var p := AudioStreamPlayer2D.new()
	p.stream = load("res://assets/audio/sfx/%s.tres" % id)
	p.bus = &"SFX"
	p.volume_db = db
	p.max_distance = 520.0
	add_child(p)
	p.play()
