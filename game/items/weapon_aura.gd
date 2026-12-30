class_name WeaponAura
extends Node2D
## What plays on an elemental weapon while it is in his hand (ItemData.aura). &"lightning": now and then a crooked
## bolt runs up the blade (over a shield: from the stone to the rim), a spark leaps off it, and at night it sheds a
## small cold light (group night_light). A child of the held sprite, so it turns with it; one more hangs on the copy
## that is drawn behind him. The other elements (MOTES) let a few specks go from the blade: embers rise, frost sinks, blood drips. Looks only. WeaponAura.dress(sprite, its copy, item) puts it on or takes it off.

## The trail a swing leaves, by aura.
const TRAIL := {&"lightning": Color("b3a8ff")}
## Element -> [how many specks, how long they live, where they are drawn to (px/s2), how fast they start]
const MOTES := {&"fire": [7, 0.7, Vector2(0, -34), 6.0], &"frost": [5, 1.1, Vector2(0, 9), 2.0], &"earth": [4, 0.7, Vector2(0, 40), 6.0],
	&"holy": [5, 1.2, Vector2(0, -9), 3.0], &"dark": [6, 1.0, Vector2(0, -12), 4.0], &"blood": [3, 0.6, Vector2(0, 90), 0.0],
	&"nature": [4, 1.3, Vector2(-5, 10), 4.0], &"wind": [6, 0.8, Vector2(-26, -5), 6.0], &"bone": [3, 0.8, Vector2(0, 30), 3.0], &"poison": [4, 0.7, Vector2(0, 80), 1.0],
	&"water": [6, 0.6, Vector2(0, 95), 3.0]}
const CORE := Color("f6f3ff")
const EDGE := Color("6a5cf0")
const LIGHT := Color("8f82ff")
const RADIUS := 44.0

var kind: StringName
var _item: ItemData
var _clock: Node
var _light: PointLight2D
var _t: float = 0.0
var _next: float = 0.0 # when the next bolt comes
var _bolt: PackedVector2Array = PackedVector2Array()
var _bolt_left: float = 0.0
var _redraw: float = 0.0
var _rng := RandomNumberGenerator.new() # (its own: looks must not touch the game's dice)


## The color of an aura, and of the trail a swing leaves.
static func tint(item: ItemData) -> Color:
	return item.aura_tint if item.aura_tint.a > 0.0 else Elements.color(item.aura)


static func trail(item: ItemData) -> Color:
	return TRAIL.get(item.aura, tint(item).lerp(Color.WHITE, 0.25))


static func dress(sprite: Sprite2D, copy: Sprite2D, item: ItemData) -> void:
	for s: Sprite2D in [sprite, copy]:
		if s == null:
			continue
		var on := s.get_node_or_null(^"Aura") as WeaponAura
		if on and item and on._item == item:
			continue
		if on:
			on.name = "Gone"
			on.queue_free()
		if item and item.aura != &"":
			var fx := WeaponAura.new()
			fx.name = "Aura"
			fx.kind = item.aura
			fx._item = item
			s.add_child(fx)


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_clock = get_node_or_null(^"/root/GameClock")
	if _item.slot != ItemData.Slot.SECONDARY: # (the blade gives the light; two would dye him blue)
		add_to_group(&"night_light")
	_rng.randomize()
	_next = _rng.randf_range(0.1, 0.8)
	var g := Gradient.new()
	g.set_color(0, Color.WHITE)
	g.set_color(1, Color(1, 1, 1, 0))
	var glow := GradientTexture2D.new()
	glow.width = 64
	glow.height = 64
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5, 0.5)
	glow.fill_to = Vector2(1.0, 0.5)
	glow.gradient = g
	_light = PointLight2D.new()
	_light.texture = glow
	_light.texture_scale = RADIUS / 32.0
	_light.color = LIGHT if kind == &"lightning" else tint(_item)
	_light.range_item_cull_mask = 1 | Roof.LAYER
	_light.enabled = false
	add_child(_light)
	if MOTES.has(kind) and _item.slot != ItemData.Slot.SECONDARY:
		_let_go()


## Specks off the blade, in the world's px.
func _let_go() -> void:
	var how: Array = MOTES[kind]
	var s := get_parent() as Sprite2D
	var tip := s.offset + Vector2(_item.held_texture.get_width() - 2, 1)
	var p := CPUParticles2D.new()
	p.name = "Motes"
	p.amount = how[0]
	p.lifetime = how[1]
	p.lifetime_randomness = 0.5
	p.local_coords = false
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_POINTS
	var along := PackedVector2Array()
	for i in 8:
		along.append(tip * lerpf(0.35, 1.0, i / 7.0))
	p.emission_points = along
	p.gravity = how[2]
	p.spread = 180.0
	p.initial_velocity_max = how[3]
	var c := tint(_item)
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
	ramp.colors = PackedColorArray([Color(c.lightened(0.5), 0.0), Color(c.lightened(0.25), 0.9), Color(c.darkened(0.3), 0.0)])
	p.color_ramp = ramp
	add_child(p)


func _dark() -> float:
	return float(_clock.call(&"darkness")) if _clock else 0.0


func night_light() -> Vector2:
	return Vector2(RADIUS * 1.6, 0.55)


## The two ends a bolt runs between, in the sprite's own space: grip to point, or a shield's stone to its rim.
func _ends() -> PackedVector2Array:
	var s := get_parent() as Sprite2D
	var size := s.texture.get_size()
	if _item.slot == ItemData.Slot.SECONDARY:
		var mid := s.offset + (size / 2.0).floor()
		return PackedVector2Array([mid, mid + Vector2.from_angle(_rng.randf() * TAU) * size * 0.5])
	var tip := s.offset + (Vector2(1, 1) if s.flip_h else Vector2(size.x - 2, 1))
	return PackedVector2Array([tip * 0.32, tip])


func _process(delta: float) -> void:
	if not is_visible_in_tree() or (get_parent() as Sprite2D).texture == null:
		return
	_t += delta
	var dark := _dark()
	_light.enabled = dark > 0.05 and _item.slot != ItemData.Slot.SECONDARY
	_light.energy = (0.6 if kind in [&"lightning", &"fire", &"holy"] else 0.35) * dark * (1.0 + 0.12 * sin(_t * 23.0) + (0.5 if _bolt_left > 0.0 else 0.0))
	if kind != &"lightning":
		return
	_next -= delta
	if _next <= 0.0:
		_next = _rng.randf_range(0.35, 1.3)
		_bolt_left = _rng.randf_range(0.12, 0.26)
		_redraw = 0.0
	if _bolt_left > 0.0:
		_bolt_left -= delta
		_redraw -= delta
		if _bolt_left <= 0.0:
			_bolt.clear()
			queue_redraw()
		elif _redraw <= 0.0: # it jumps to another way every few frames
			_redraw = 0.045
			_strike()
			queue_redraw()


func _strike() -> void:
	var ends := _ends()
	var way := ends[1] - ends[0]
	var side := way.orthogonal().normalized()
	var steps := maxi(int(way.length() / 2.5), 2)
	_bolt = PackedVector2Array()
	for i in steps + 1:
		var k := float(i) / steps
		_bolt.append(ends[0] + way * k + side * _rng.randf_range(-2.4, 2.4) * sin(k * PI))
	if _rng.randf() < 0.5: # and leaps off the end
		_bolt.append(_bolt[-1] + way.normalized().rotated(_rng.randf_range(-0.9, 0.9)) * _rng.randf_range(2.0, 4.5))


func _draw() -> void:
	for i in range(1, _bolt.size()):
		_line(_bolt[i - 1], _bolt[i], 1)
	for i in range(1, _bolt.size()):
		_line(_bolt[i - 1], _bolt[i], 0)


func _line(a: Vector2, b: Vector2, wide: int) -> void:
	var n := int(maxf(absf(b.x - a.x), absf(b.y - a.y))) + 1
	for i in n + 1:
		var p := a.lerp(b, float(i) / n).floor()
		if wide > 0:
			draw_rect(Rect2(p + Vector2(0, 1), Vector2.ONE), Color(EDGE, 0.6))
		else:
			draw_rect(Rect2(p, Vector2.ONE), CORE)
