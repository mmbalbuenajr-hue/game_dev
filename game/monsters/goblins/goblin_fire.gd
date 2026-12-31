class_name GoblinFire
extends Node2D
## The fire under a camp's pot: flames, sparks and light (it clears the night round it: group night_light).

var cold: bool = false ## the blue fire of the dead
var _light: PointLight2D
var _t: float = 0.0
var _left: float = 0.0


func _ready() -> void:
	add_to_group(&"night_light")
	_light = PointLight2D.new()
	var g := GradientTexture2D.new()
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(0.5, 0.0)
	g.width = 128
	g.height = 128
	var c := Gradient.new()
	c.set_color(0, Color.WHITE)
	c.set_color(1, Color(1, 1, 1, 0))
	g.gradient = c
	_light.texture = g
	_light.texture_scale = 2.8
	_light.color = Color(1.0, 0.70, 0.42) if not cold else Color(0.45, 0.75, 1.0)
	_light.position = Vector2(0, -6)
	add_child(_light)


func night_light() -> Vector2:
	return Vector2(170.0, 1.0)


func _process(delta: float) -> void:
	_t += delta
	var clock := get_node_or_null(^"/root/GameClock")
	var dark := float(clock.call(&"darkness")) if clock else 0.0
	_light.enabled = dark > 0.05
	_light.energy = dark * (0.85 + 0.09 * sin(_t * 9.0) + 0.06 * sin(_t * 23.0))
	_left -= delta
	if _left <= 0.0 and Rect2(Vector2.ZERO, get_viewport_rect().size).grow(60.0).has_point(get_global_transform_with_canvas().origin):
		_left = 0.075
		if cold:
			_left = 0.3
			Bits.of(self).puff(&"frost", global_position + Vector2(randf_range(-6, 6), 0), 26.0, Vector2.UP, 0.4)
			return
		Bits.of(self).flame(global_position + Vector2(randf_range(-7, 7), 1.0), 1.0, 0.55)
		if randf() < 0.1:
			Bits.of(self).puff(&"fire", global_position, 6.0, Vector2.UP, 0.4)
