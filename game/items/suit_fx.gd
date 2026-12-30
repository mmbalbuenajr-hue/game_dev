class_name SuitFx
extends Node2D
## What some suits give off (ItemData.fumes; docs/elements.md): the furnace smokes from its two pipes, the pyre's helm burns on top, and they and
## the lantern on the witch hunter's shoulder and the alchemist's flasks (a thin green fume rises from them) shed a small light at night (group night_light). Looks only (and the light).
## SuitFx.dress(player) puts them on or takes them off.

## fumes -> [light's color, its reach]
const LIGHTS := {&"furnace": [Color("ff8a3c"), 46.0], &"pyre": [Color("ff7a2c"), 52.0], &"lantern": [Color("ffc46a"), 70.0], &"alchemist": [Color("9ad83a"), 48.0]}

var player: Player
var kinds: Array[StringName] = []
var _smoke: Array[CPUParticles2D] = []
var _flame: CPUParticles2D
var _lamp: PointLight2D
var _clock: Node
var _t: float = 0.0


static func of(who: Player) -> SuitFx:
	return who.get_node_or_null(^"SuitFx") as SuitFx


static func dress(who: Player) -> void:
	var now: Array[StringName] = []
	for slot: ItemData.Slot in [ItemData.Slot.HEAD, ItemData.Slot.CHEST]:
		var item := who.equipment.get_item(slot)
		if item and item.fumes != &"":
			now.append(item.fumes)
	var on := of(who)
	if on and on.kinds == now:
		return
	if on:
		on.name = "OldFx"
		on.queue_free()
	if not now.is_empty():
		on = SuitFx.new()
		on.name = "SuitFx"
		on.player = who
		on.kinds = now
		who.add_child(on)


func _ready() -> void:
	process_priority = 2
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_clock = get_node_or_null(^"/root/GameClock")
	add_to_group(&"night_light")
	if kinds.has(&"furnace"):
		for i in 2:
			var p := _specks(5, 1.5, Vector2(0, -7), 5.0, [Color(0.55, 0.52, 0.5, 0.0), Color(0.42, 0.40, 0.39, 0.45), Color(0.3, 0.29, 0.29, 0.0)])
			p.scale_amount_max = 2.0
			_smoke.append(p)
	if kinds.has(&"alchemist"):
		for i in 2:
			_smoke.append(_specks(4, 1.3, Vector2(0, -9), 4.0, [Color(0.62, 0.85, 0.2, 0.0), Color(0.55, 0.78, 0.2, 0.5), Color(0.35, 0.5, 0.2, 0.0)]))
	if kinds.has(&"pyre"):
		_flame = _specks(12, 0.5, Vector2(0, -40), 5.0, [Color("fff0a0"), Color("ff9a2c"), Color(0.75, 0.16, 0.05, 0.0)])
		_flame.local_coords = true
		_flame.emission_rect_extents = Vector2(3.0, 0.5)
		_flame.scale_amount_max = 2.0
	var how: Array = LIGHTS[kinds[-1]]
	_lamp = PointLight2D.new()
	_lamp.texture = LivingArmor._softness()
	_lamp.texture_scale = how[1] * 2.0 / _lamp.texture.get_width()
	_lamp.color = how[0]
	_lamp.range_item_cull_mask = 1 | Roof.LAYER
	_lamp.enabled = false
	add_child(_lamp)


func _specks(amount: int, life: float, pull: Vector2, speed: float, colors: Array) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.amount = amount
	p.lifetime = life
	p.lifetime_randomness = 0.4
	p.local_coords = false
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(0.5, 0.5)
	p.direction = Vector2(0, -1)
	p.spread = 25.0
	p.gravity = pull
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	ramp.colors = PackedColorArray(colors)
	p.color_ramp = ramp
	add_child(p)
	return p


func night_light() -> Vector2:
	return Vector2(float(LIGHTS[kinds[-1]][1]) * 1.5, 0.6)


func _process(delta: float) -> void:
	_t += delta
	var on := player.is_visible_in_tree() and not player.is_swimming() and player.rest.kind != RestPose.Kind.LIE
	var neck := (player.rig.joint(&"shoulder_r") + player.rig.joint(&"shoulder_l")) / 2.0
	var side := String(player.facing).contains("east") or String(player.facing).contains("west")
	var apart := 0.0 if player.facing in [&"east", &"west"] else 8.0
	for i in _smoke.size():
		_smoke[i].emitting = on
		_smoke[i].position = (neck + Vector2((i * 2 - 1) * apart, -13)).round()
	if _flame:
		_flame.emitting = on
		_flame.position = (neck + Vector2(1.0 if side else 0.0, -17)).round()
	var dark := float(_clock.call(&"darkness")) if _clock else 0.0
	_lamp.enabled = on and dark > 0.05
	_lamp.energy = 0.55 * dark * (1.0 + 0.08 * sin(_t * 9.0) + 0.05 * sin(_t * 23.0))
	_lamp.position = neck
