class_name HeldLight
extends Node2D
## The flame of a carried light (the torch, ItemData.light_radius > 0): a warm flickering
## PointLight2D, strongest at night, and a small particle flame whose sparks trail behind as the
## player moves. SkeletonRig adds one at the held item's light_point while such an item is in hand.

## Light strength by day and at night (GameClock.darkness() blends them).
const DAY_ENERGY := 0.25
const NIGHT_ENERGY := 1.05

var _light: PointLight2D
var _flame: CPUParticles2D
var _t: float = 0.0
## How much of it is left to burn (0..1): the last fifth gutters.
var left: float = 1.0
var _radius: float = 92.0
var _clock: Node # GameClock (looked up at runtime: tests compile this before autoloads exist)


static func make(item: ItemData) -> HeldLight:
	var h := HeldLight.new()
	h.name = "HeldLight"
	h._build(item)
	return h


func _build(item: ItemData) -> void:
	var glow := GradientTexture2D.new()
	glow.width = 128
	glow.height = 128
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5, 0.5)
	glow.fill_to = Vector2(1.0, 0.5)
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.45, Color(1, 1, 1, 0.45))
	glow.gradient = g
	_radius = item.light_radius
	_light = PointLight2D.new()
	_light.range_item_cull_mask = 1 | Roof.LAYER
	_light.name = "Light"
	_light.texture = glow
	_light.texture_scale = item.light_radius / 64.0
	_light.color = item.light_color
	add_child(_light)

	_flame = CPUParticles2D.new()
	_flame.name = "Flame"
	_flame.amount = 14
	_flame.lifetime = 0.45
	_flame.local_coords = false # leaves a little trail as he walks
	_flame.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	_flame.emission_sphere_radius = 1.2
	_flame.direction = Vector2.UP
	_flame.spread = 25.0
	_flame.gravity = Vector2(0, -28)
	_flame.initial_velocity_min = 4.0
	_flame.initial_velocity_max = 12.0
	_flame.scale_amount_min = 1.0
	_flame.scale_amount_max = 2.0
	var ramp := Gradient.new()
	ramp.set_color(0, Color("fde08a"))
	ramp.set_color(1, Color(0.66, 0.27, 0.23, 0.0))
	ramp.add_point(0.35, Color("f6b347"))
	ramp.add_point(0.7, Color("e8792a"))
	_flame.color_ramp = ramp
	add_child(_flame)


func _ready() -> void:
	_clock = get_node_or_null(^"/root/GameClock")
	add_to_group(&"night_light")


func _process(delta: float) -> void:
	_t += delta
	var flicker := 1.0 + 0.1 * sin(_t * 11.0) + 0.06 * sin(_t * 27.0 + 1.3) + 0.05 * sin(_t * 5.3)
	var dark: float = _clock.darkness() if _clock else 0.0
	var low := burn_low()
	if low < 1.0:
		flicker *= 0.86 + 0.14 * signf(sin(_t * 19.0) + sin(_t * 7.3))
	_light.energy = lerpf(DAY_ENERGY, NIGHT_ENERGY, dark) * flicker * low
	_flame.scale_amount_max = 1.0 + low


## 1 while it burns well, falling to 0.55 over its last fifth.
func burn_low() -> float:
	return lerpf(0.55, 1.0, clampf(left / 0.2, 0.0, 1.0))


## What it clears of the night (NightVision).
func night_light() -> Vector2:
	return Vector2(_radius * 2.5 * burn_low(), 1.0)


func light() -> PointLight2D:
	return _light
