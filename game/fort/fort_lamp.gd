class_name FortLamp
extends Node2D
## The lantern in a tower: a warm glow at dusk and night (group night_light). Made by Fort.

const RADIUS := 62.0
const NEAR := 420.0 ## px from the player: towers further off keep their light out (nobody sees it)

static var _glow: GradientTexture2D

var _light: PointLight2D
var _t: float = randf() * 10.0
var _dark: float = 0.0


func _ready() -> void:
	add_to_group(&"night_light")
	if _glow == null:
		_glow = GradientTexture2D.new()
		_glow.width = 128
		_glow.height = 128
		_glow.fill = GradientTexture2D.FILL_RADIAL
		_glow.fill_from = Vector2(0.5, 0.5)
		_glow.fill_to = Vector2(1.0, 0.5)
		var g := Gradient.new()
		g.set_color(0, Color.WHITE)
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.45, Color(1, 1, 1, 0.45))
		_glow.gradient = g
	_light = PointLight2D.new()
	_light.texture = _glow
	_light.texture_scale = RADIUS / 64.0
	_light.color = Color(1.0, 0.68, 0.36)
	_light.enabled = false
	add_child(_light)


func _process(delta: float) -> void:
	_t += delta
	_dark = float(get_node(^"/root/GameClock").call(&"darkness"))
	var player := get_tree().get_first_node_in_group(&"player") as Node2D
	_light.enabled = _dark > 0.05 and player != null and player.global_position.distance_to(global_position) < NEAR
	_light.energy = _dark * (1.0 + 0.07 * sin(_t * 9.0) + 0.05 * sin(_t * 23.0))


func night_light() -> Vector2:
	return Vector2(RADIUS * 1.5, minf(_dark * 1.6, 1.0))
