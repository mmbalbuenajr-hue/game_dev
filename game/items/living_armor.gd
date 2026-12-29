class_name LivingArmor
extends Node2D
## What lives on the Storm Sovereign's armor (ItemData.living; docs/combat.md "Storm Sovereign"), over sprites that stay as they are.
## The plate: a cape that is a thundercloud below (storm_cape.gdshader), storm-stones that hang round his shoulders with
## sparks between them, the stone in his chest beating like a heart. The helm: two broken arcs of lightning turning slowly
## behind it, sparks at the horns. The greaves: sparks at his feet. All of it: light wandering over the metal
## (living_metal.gdshader), and every few seconds a discharge. Nothing keeps time with anything else.
## How much of it there is goes by what he does (CHARGE): quick to wake, slow to settle. It goes by the clip he plays, so it is the same
## for other players' knights. Looks only: its own dice, nothing the game asks about but the light at night.
## LivingArmor.dress(player) puts it on or takes it off; of(player) = it, or null.

const CORE := Color("f6f3ff")
const EDGE := Color("6a5cf0")
const GLOW := Color("8f82ff")
const CAPE := preload("res://assets/art/characters/peasant/paperdoll/sovereign_cape.png")
const STONES := preload("res://assets/art/characters/peasant/paperdoll/sovereign_stones.png")
const FINE := 3.0 ## px of its pictures for one of the world, as the armor's
## What he does (how his clip's name begins) -> how awake the armor is.
const CHARGE := [["sprint", 0.75], ["dash", 1.0], ["combat_dodge", 1.0], ["walk", 0.42], ["sword_", 1.0], ["shield_", 1.0], ["crushing", 1.0],
	["attack_", 0.9], ["tool_", 0.5], ["block_hit", 1.0], ["block", 0.8], ["weapon_draw", 0.8], ["combat_", 0.6], ["hit_react", 0.9]]
const IDLE := 0.25
## Facing -> [which view of the cape, how wide the halo looks, where the chest-stone sits from his neck (no stone: INF)]
const SIDES := {&"south": [0, 1.0, Vector2(0, 2.4)], &"south_east": [1, 0.82, Vector2(2.0, 2.4)], &"east": [2, 0.42, Vector2(2.9, 2.0)],
	&"north_east": [3, 0.82, Vector2.INF], &"north": [4, 1.0, Vector2.INF], &"north_west": [3, 0.82, Vector2.INF],
	&"west": [2, 0.42, Vector2(-2.9, 2.0)], &"south_west": [1, 0.82, Vector2(-2.0, 2.4)]}
const RING := 9.5 ## px: the halo

var player: Player
var charge: float = IDLE
var _parts := {} # &"helm" / &"plate" / &"greaves" -> worn
var _t: float = 0.0
var _beat: float = 0.0
var _flash: float = 0.0
var _next_flash: float = 4.0
var _next_arc: float = 0.5
var _arcs: Array[Array] = [] # [points, seconds left, in front]
var _halo: Array[PackedVector2Array] = [] # broken arcs, as angle and radius
var _halo_new := PackedFloat32Array()
var _halo_light := PackedFloat32Array()
var _stones: Array[Vector2] = [] # where they are now
var _near: Array[bool] = []
var _trail: Array[Vector2] = [] # where his chest was
var _trail_t: float = 0.0
var _pull := Vector2.ZERO
var _low := Vector2.ZERO
var _was := Vector2.INF
var _back: Node2D
var _back_light: Node2D
var _light_: Node2D
var _cape_back: Sprite2D
var _cape_front: Sprite2D
var _motes: CPUParticles2D
var _lamp: PointLight2D
var _clock: Node
var _metal: Array[ShaderMaterial] = []
var _cloth: ShaderMaterial
var _wet: ShaderMaterial
var _rng := RandomNumberGenerator.new()

static var _soft: GradientTexture2D


static func of(who: Player) -> LivingArmor:
	return who.get_node_or_null(^"LivingArmor") as LivingArmor


static func dress(who: Player) -> void:
	var worn := {}
	for slot: ItemData.Slot in [ItemData.Slot.HEAD, ItemData.Slot.CHEST, ItemData.Slot.LEGS]:
		var item := who.equipment.get_item(slot)
		if item and item.living != &"":
			worn[{ItemData.Slot.HEAD: &"helm", ItemData.Slot.CHEST: &"plate", ItemData.Slot.LEGS: &"greaves"}[slot]] = true
	var on := of(who)
	if worn.is_empty():
		if on:
			on.name = "Gone"
			on._take_off()
		return
	if on == null:
		on = LivingArmor.new()
		on.name = "LivingArmor"
		on.player = who
		who.add_child(on)
	on._parts = worn
	on._shine()


func _ready() -> void:
	_rng.randomize()
	_t = _rng.randf() * 50.0
	process_priority = 2 # after the pieces have moved (CharacterRig)
	_clock = get_node_or_null(^"/root/GameClock")
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	position = (player.get_node(^"Sprite") as Node2D).position
	_cloth = ShaderMaterial.new()
	_cloth.shader = preload("res://game/items/storm_cape.gdshader")
	_cloth.set_shader_parameter(&"shift", _t)
	for i in 3:
		var m := ShaderMaterial.new()
		m.shader = preload("res://game/items/living_metal.gdshader")
		m.set_shader_parameter(&"shift", _t + i * 0.55)
		_metal.append(m)
	var glow := ShaderMaterial.new()
	glow.shader = preload("res://game/combat/light_fx.gdshader")
	var under := player.get_node(^"BehindBody") as Node2D
	_back_light = _canvas("StormLight", under, _draw_back_light, glow)
	under.move_child(_back_light, 0)
	_cape_back = _cape(under, 1)
	_back = _canvas("StormStones", under, _draw_back, null)
	under.move_child(_back, 2)
	_cape_front = _cape(player, player.get_node(^"HeadLayer").get_index())
	_light_ = _canvas("Light", self, _draw_light, glow)
	draw.connect(_draw_front)
	_motes = CPUParticles2D.new()
	_motes.amount = 14
	_motes.lifetime = 0.9
	_motes.local_coords = false
	_motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_motes.emission_rect_extents = Vector2(7, 9)
	_motes.position = Vector2(0, -12)
	_motes.gravity = Vector2(0, -14)
	_motes.initial_velocity_max = 5.0
	_motes.scale_amount_min = 1.0 / FINE
	_motes.scale_amount_max = 2.0 / FINE
	_motes.color_ramp = Gradient.new()
	_motes.color_ramp.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
	_motes.color_ramp.colors = PackedColorArray([Color(GLOW, 0.0), Color(CORE, 0.9), Color(EDGE, 0.0)])
	_motes.material = glow
	add_child(_motes)
	_lamp = PointLight2D.new()
	_lamp.texture = _softness()
	_lamp.texture_scale = 1.5
	_lamp.color = GLOW
	_lamp.position = Vector2(0, -10)
	_lamp.range_item_cull_mask = 1 | Roof.LAYER
	_lamp.enabled = false
	add_child(_lamp)
	for i in 4:
		_halo.append(PackedVector2Array())
		_halo_new.append(0.0)
		_halo_light.append(1.0)
	for i in 4:
		_stones.append(Vector2(0, -14))
		_near.append(true)
	add_to_group(&"night_light")


func _canvas(called: String, parent: Node, draws: Callable, stuff: Material) -> Node2D:
	var n := Node2D.new()
	n.name = called
	n.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	n.material = stuff
	n.draw.connect(draws)
	parent.add_child(n)
	return n


func _cape(parent: Node, at: int) -> Sprite2D:
	var s := Sprite2D.new()
	s.name = "StormCape"
	s.texture = CAPE
	s.hframes = 5
	s.centered = false
	s.scale = Vector2.ONE / FINE
	s.material = _cloth
	s.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	s.set_instance_shader_parameter(&"fine", FINE)
	s.visible = false
	parent.add_child(s)
	parent.move_child(s, at)
	return s


func _take_off() -> void:
	for n: Node in [_back, _back_light, _cape_back, _cape_front]:
		n.queue_free()
	for layer in player.worn_layers():
		if layer.material in _metal:
			layer.material = null
	queue_free()


func night_light() -> Vector2:
	return Vector2(46.0, 0.45) if _parts.has(&"plate") else Vector2(26.0, 0.3)


static func _softness() -> GradientTexture2D:
	if _soft == null:
		var g := Gradient.new()
		g.set_color(0, Color.WHITE)
		g.set_color(1, Color(1, 1, 1, 0))
		_soft = GradientTexture2D.new()
		_soft.width = 64
		_soft.height = 64
		_soft.fill = GradientTexture2D.FILL_RADIAL
		_soft.fill_from = Vector2(0.5, 0.5)
		_soft.fill_to = Vector2(1.0, 0.5)
		_soft.gradient = g
	return _soft


## Soaking's water and wet, for the pieces that have a shader of their own.
func soak(from: ShaderMaterial, on: bool) -> void:
	for m: ShaderMaterial in _metal + [_cloth] as Array[ShaderMaterial]:
		for what: StringName in [&"water", &"through", &"half_wide", &"wet", &"line"]:
			m.set_shader_parameter(what, from.get_shader_parameter(what) if on else 0.0)


## The shine on the pieces that live (riding and sitting have a shader of their own: that goes first).
func _shine() -> void:
	var layers := player.worn_layers()
	for i in layers.size():
		var item := player.equipment.get_item([ItemData.Slot.LEGS, ItemData.Slot.CHEST, ItemData.Slot.HEAD][i])
		var lives := item != null and item.living != &""
		if lives and (layers[i].material == null or layers[i].material == _soaked()):
			layers[i].material = _metal[i]
		elif not lives and layers[i].material in _metal:
			layers[i].material = null


func _soaked() -> Material:
	return player.wading.soaking.get("_mat") if player.wading and player.wading.soaking else null


func _wants() -> float:
	var clip := String(player.sprite.animation)
	for c: Array in CHARGE:
		if clip.begins_with(c[0]):
			return c[1]
	return 0.42 if player.is_riding() else IDLE


func _process(delta: float) -> void:
	var seen := player.is_visible_in_tree() and not player.rest.kind == RestPose.Kind.LIE
	visible = seen
	_back.visible = seen
	_back_light.visible = seen
	if not seen:
		_cape_back.visible = false
		_cape_front.visible = false
		return
	_t += delta
	_low = Vector2(0, 2) if player.rest.kind == RestPose.Kind.SIT else Vector2.ZERO # (sitting takes some px out of his hips)
	var want := _wants()
	charge = move_toward(charge, want, delta * (4.0 if want > charge else 0.3))
	_shine()
	_beat = fposmod(_beat + delta * (0.75 + charge * 0.9), 1.0)
	_flash = maxf(_flash - delta * 3.2, 0.0)
	_next_flash -= delta * (0.6 + charge)
	if _next_flash <= 0.0:
		_next_flash = _rng.randf_range(4.0, 9.0)
		_flash = 1.0
		for i in 3:
			_spark()
	_next_arc -= delta
	if _next_arc <= 0.0:
		_next_arc = _rng.randf_range(0.5, 1.5) * lerpf(1.1, 0.16, charge)
		_spark()
	for i in range(_arcs.size() - 1, -1, -1):
		_arcs[i][1] -= delta
		if _arcs[i][1] <= 0.0:
			_arcs.remove_at(i)
	_hang(delta)
	_ring(delta)
	_fly(delta)
	for m in _metal + [_cloth] as Array[ShaderMaterial]:
		m.set_shader_parameter(&"charge", charge)
		m.set_shader_parameter(&"flash", _flash)
	_motes.emitting = charge > 0.35
	_motes.speed_scale = 0.6 + charge
	var dark := float(_clock.call(&"darkness")) if _clock else 0.0
	_lamp.enabled = dark > 0.05
	_lamp.energy = dark * (0.22 + 0.2 * charge + 0.12 * _pulse() + 0.5 * _flash)
	for n: CanvasItem in [self, _back, _back_light, _light_]:
		n.queue_redraw()


func _j(which: StringName) -> Vector2:
	return player.rig.joint(which) + _low


func _neck() -> Vector2:
	return (_j(&"shoulder_r") + _j(&"shoulder_l")) / 2.0


func _side() -> Array:
	return SIDES.get(player.facing, SIDES[&"south"])


## The heart: two beats, then a rest. 0..1
func _pulse() -> float:
	return maxf(exp(-pow((_beat - 0.12) * 14.0, 2.0)), 0.7 * exp(-pow((_beat - 0.34) * 12.0, 2.0)))


## The stones: each on its own small round by a shoulder, at its own pace, in front of him and behind.
func _hang(delta: float) -> void:
	var wide: float = _side()[1]
	for i in _stones.size():
		var s := -1.0 if i % 2 == 0 else 1.0
		var a := _t * (0.55 + 0.17 * i) * (1.0 + charge) * -s + i * 2.1
		var home := _neck() + Vector2(s * (10.5 if i < 2 else 8.0) * lerpf(wide, 1.0, 0.25), -4.0 if i < 2 else -8.5)
		var to := home + Vector2(cos(a) * 2.6, sin(a) * 1.3 + sin(_t * (1.3 + i * 0.31)) * 0.9)
		_stones[i] = _stones[i].lerp(to, 1.0 - exp(-delta * 9.0)) # (it lags behind him a little)
		var depth := sin(a) + (s * -1.2 if player.facing in [&"east", &"north_east", &"south_east"] else s * 1.2 if String(player.facing).ends_with("west") else 0.0)
		_near[i] = depth > 0.0


## The halo's four pieces, each struck anew in its own time.
func _ring(delta: float) -> void:
	for i in 4:
		_halo_new[i] -= delta * (0.7 + charge)
		if _halo_new[i] <= 0.0:
			_halo_new[i] = _rng.randf_range(0.16, 0.5)
			var a := i * PI / 2.0 + 0.32
			var points := PackedVector2Array()
			var off := 0.0
			for k in 9:
				off = clampf(off + _rng.randf_range(-1.0, 1.0), -1.1, 1.1)
				points.append(Vector2(a + k / 8.0 * 0.95, off))
				if k in [2, 5] and _rng.randf() < 0.75: # a fork, and back
					points.append(Vector2(a + (k + 0.8) / 8.0 * 0.95, off + _rng.randf_range(1.6, 3.4)))
					points.append(points[-2])
			_halo[i] = points
		_halo_light[i] = lerpf(_halo_light[i], 0.72 + 0.28 * sin(_t * (1.1 + i * 0.37) + i * 1.7), 1.0 - exp(-delta * 8.0))


## The cape follows him late, and the wind.
func _fly(delta: float) -> void:
	var at := player.global_position
	var speed := (at - _was) / maxf(delta, 0.001) if _was != Vector2.INF else Vector2.ZERO
	_was = at
	if speed.length() > 900.0:
		speed = Vector2.ZERO
		_trail.clear()
	var wind := 0.0
	var weather := get_tree().get_first_node_in_group(&"weather") as Weather
	if weather and not Home.sheltered(get_tree(), at):
		wind = weather.wind
	var to := Vector2(-speed.x * 0.085 + wind * 5.0, minf(-absf(speed.x) * 0.045 - speed.y * 0.05, 3.0))
	_pull = _pull.lerp(to.clampf(-14.0, 14.0), 1.0 - exp(-delta * 6.0))
	_cloth.set_shader_parameter(&"stir", clampf(speed.length() / 130.0 + wind * 0.35, 0.12, 1.0))
	var facing := player.facing
	var away := String(facing).begins_with("north")
	var flip := String(facing).ends_with("west")
	var on := _parts.has(&"plate") and not player.is_swimming()
	_cape_back.visible = on and not away
	_cape_front.visible = on and away
	var cape := _cape_front if away else _cape_back
	cape.frame = _side()[0]
	cape.flip_h = flip
	cape.offset = Vector2(-54, -10)
	cape.position = _neck() + Vector2(0, -0.6) + (position if cape == _cape_front else Vector2.ZERO)
	_cloth.set_shader_parameter(&"pull", _pull * Vector2(-1.0 if flip else 1.0, 1.0))
	_trail_t -= delta
	if _trail_t <= 0.0:
		_trail_t = 0.03
		_trail.push_front(at)
		if _trail.size() > 9:
			_trail.pop_back()


## One arc of electricity, somewhere on what he wears; along the arm that strikes, round the arm that guards.
func _spark() -> void:
	var clip := String(player.sprite.animation)
	var ways: Array[Array] = []
	if _parts.has(&"plate"):
		if clip.begins_with("sword_") or clip.begins_with("crushing") or clip.begins_with("attack_"):
			ways.append([_j(&"shoulder_r"), _j(&"hand_r")])
			ways.append([_j(&"elbow_r"), _j(&"hand_r") + _any(3.0)])
		elif clip.begins_with("block") or clip.begins_with("shield_"):
			ways.append([_j(&"shoulder_l"), _j(&"hand_l")])
			ways.append([_j(&"hand_l") + _any(4.0), _j(&"hand_l") + _any(5.0)])
		else:
			for i in _stones.size():
				ways.append([_stones[i], _j(&"shoulder_r" if (_stones[i].x < _neck().x) == (_j(&"shoulder_r").x < _neck().x) else &"shoulder_l") + Vector2(0, -2)])
			for s: StringName in [&"r", &"l"]:
				ways.append([_j(StringName("hand_" + s)), _j(StringName("hand_" + s)) + _any(4.5)])
			if _side()[2] != Vector2.INF:
				ways.append([_neck() + (_side()[2] as Vector2), _neck() + (_side()[2] as Vector2) + _any(4.0)])
	if _parts.has(&"helm"):
		var top := _head() + Vector2(0, -9)
		var wide: float = _side()[1]
		ways.append([top + Vector2(-5 * wide, 0), top + Vector2(-5 * wide, 0) + _any(4.0)])
		ways.append([top + Vector2(5 * wide, 0), top + Vector2(5 * wide, 0) + _any(4.0)])
	if _parts.has(&"greaves"):
		for s: StringName in [&"r", &"l"]:
			ways.append([_j(StringName("knee_" + s)), _j(StringName("foot_" + s)) + Vector2(_rng.randf_range(-3, 3), 0.5)])
	if ways.is_empty():
		return
	var way: Array = ways[_rng.randi() % ways.size()]
	_arcs.append([_crooked(way[0], way[1]), _rng.randf_range(0.07, 0.16)])


func _any(far: float) -> Vector2:
	return Vector2.from_angle(_rng.randf() * TAU) * far


func _head() -> Vector2:
	return (_j(&"ear_r") + _j(&"ear_l")) / 2.0


func _crooked(a: Vector2, b: Vector2, rough: float = 0.28) -> PackedVector2Array:
	var out := PackedVector2Array([a])
	var side := (b - a).orthogonal()
	var n := maxi(int(a.distance_to(b) / 1.3), 2)
	for i in range(1, n):
		out.append(a.lerp(b, float(i) / n) + side * _rng.randf_range(-rough, rough) * sin(PI * i / n))
	out.append(b)
	return out


static func _bolt(on: CanvasItem, points: PackedVector2Array, strength: float, thick: float = 1.0) -> void:
	if points.size() < 2:
		return
	on.draw_polyline(points, Color(EDGE, 0.8 * strength), thick * 1.1)
	on.draw_polyline(points, Color(CORE, strength), thick / FINE)


static func _glow(on: CanvasItem, at: Vector2, size: Vector2, color: Color) -> void:
	on.draw_texture_rect(_softness(), Rect2(at - size, size * 2.0), false, color)


func _halo_points(i: int, middle: Vector2, wide: float, time: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in _halo[i]:
		var a := p.x + time * 0.16
		out.append(middle + Vector2(cos(a) * wide, sin(a)) * (RING + p.y))
	return out


func _draw_back_light() -> void:
	var on := _back_light
	if _parts.has(&"plate"):
		if player.mount == null and player.boat == null:
			_glow(on, Vector2(0, 0), Vector2(13, 4.5), Color(EDGE, 0.10 + 0.10 * charge + 0.05 * _pulse() + 0.2 * _flash))
		if charge > 0.7 and _trail.size() > 2: # long trails behind him when he runs
			for s: float in [-1.0, 1.0]:
				var points := PackedVector2Array()
				for k in _trail.size():
					points.append(_trail[k] - _trail[0] + Vector2(s * 4.5, -11.0) + Vector2(0, sin(k * 2.4 + s + _t * 9.0) * 1.1))
				if points[0].distance_to(points[-1]) > 14.0:
					for k in range(1, points.size()):
						var left := 1.0 - float(k) / points.size()
						on.draw_line(points[k - 1], points[k], Color(EDGE, 0.55 * left), 1.0)
						on.draw_line(points[k - 1], points[k], Color(CORE, 0.8 * left * left), 1.0 / FINE)
	if _parts.has(&"helm"):
		var at := _head() + Vector2(0, -6.5)
		_glow(on, at, Vector2(15.0 * float(_side()[1]), 15), Color(EDGE, 0.07 + 0.06 * charge + 0.12 * _flash))
		for i in 4:
			_bolt(on, _halo_points(i, at, _side()[1], _t), _halo_light[i] * (0.72 + 0.28 * charge))


func _stone(on: CanvasItem, i: int) -> void:
	var at := (_stones[i] * FINE).round() / FINE
	on.draw_texture_rect_region(STONES, Rect2(at - Vector2(2, 2), Vector2(4, 4)), Rect2([0, 12, 24, 12][i], 0, 12, 12))


func _draw_back() -> void:
	if _parts.has(&"plate"):
		for i in _stones.size():
			if not _near[i]:
				_stone(_back, i)


func _draw_front() -> void:
	if _parts.has(&"plate"):
		for i in _stones.size():
			if _near[i]:
				_stone(self, i)


func _draw_light() -> void:
	var on := _light_
	if _parts.has(&"plate"):
		var heart: Vector2 = _side()[2]
		if heart != Vector2.INF:
			_glow(on, _neck() + heart, Vector2(5, 5) * (0.8 + 0.4 * _pulse()), Color(GLOW, 0.10 + 0.30 * _pulse() * (0.6 + 0.4 * charge) + 0.25 * _flash))
			_glow(on, _neck() + heart, Vector2(1.5, 1.5), Color(CORE.lerp(GLOW, 0.45), 0.05 + 0.6 * _pulse()))
		for i in _stones.size(): # the spark inside each stone
			if _near[i]:
				_glow(on, _stones[i], Vector2(2.6, 2.6), Color(GLOW, 0.16 + 0.16 * sin(_t * (2.0 + i * 0.7) + i)))
	for a in _arcs:
		_bolt(on, a[0], 0.9, 0.9)


## The lightning that stays a moment where he dashed from (Player._leave_ghost).
static func haunt(who: Player, ghost: Node2D) -> void:
	var on := of(who)
	if on == null:
		return
	ghost.modulate = Color(0.75, 0.68, 1.25, 0.5)
	if on._parts.has(&"plate"):
		var stuff := on._light_.material
		var bolt := Line2D.new()
		bolt.material = stuff
		bolt.width = 0.7
		bolt.default_color = CORE
		bolt.points = on._crooked(on._head() + on._any(5.0), on._j(&"foot_r" if on._rng.randf() < 0.5 else &"foot_l"), 0.2)
		ghost.add_child(bolt)


## Him in the bag's picture (InventoryScreen): what is behind him, then what is before him. `feet` and `size` in the screen's px.
func portrait(on: CanvasItem, feet: Vector2, size: float, time: float, front: bool) -> void:
	on.draw_set_transform(feet, 0.0, Vector2(size, size))
	var neck := Vector2(-1.1, -12.8)
	if not front:
		if _parts.has(&"plate"):
			on.draw_texture_rect_region(CAPE, Rect2(neck + Vector2(-54, -10) / FINE + Vector2(0, -0.6), Vector2(108, 72) / FINE), Rect2(0, 0, 108, 72))
		if _parts.has(&"helm"):
			for i in 4:
				_bolt(on, _halo_points(i, neck + Vector2(0, -12.5), 1.0, time), _halo_light[i])
	if _parts.has(&"plate"):
		for i in 4:
			var s := -1.0 if i % 2 == 0 else 1.0
			var a := time * (0.55 + 0.17 * i) * -s + i * 2.1
			if (sin(a) > 0.0) == front:
				var at := neck + Vector2(s * (10.5 if i < 2 else 8.0) + cos(a) * 2.6, (-4.0 if i < 2 else -8.5) + sin(a) * 1.3)
				on.draw_texture_rect_region(STONES, Rect2(at - Vector2(2, 2), Vector2(4, 4)), Rect2([0, 12, 24, 12][i], 0, 12, 12))
		if front:
			_glow(on, neck + Vector2(0, 2.4), Vector2(4, 4), Color(GLOW, 0.2 + 0.35 * _pulse()))
	on.draw_set_transform(Vector2.ZERO)
