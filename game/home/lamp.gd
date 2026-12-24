class_name Lamp
extends Node2D
## A fire or candle of the house or a tower's lantern: a warm glow, strongest at night (group night_light),
## sparks for real fires. Rain beats an outdoor fire down (`shelter`), a roof keeps it whole.

const NEAR := 330.0 ## px from the player: those further off keep their light out (nobody sees it)

static var _glow: GradientTexture2D

var radius: float = 62.0
var day: float = 0.0 ## how strong it glows by day
var fire: bool = false
var rest_radius: float = 0.0 ## > 0: a place to rest (group rest_point)
var stands_at := Vector2.INF ## the spot on the ground that says whether it is under a roof
var _light: PointLight2D
var _sparks: CPUParticles2D
var _t: float = randf() * 10.0
var _dark: float = 0.0
var _burning: float = 1.0
var _look: float = 0.0


func _ready() -> void:
	add_to_group(&"night_light")
	if rest_radius > 0.0:
		add_to_group(&"rest_point")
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
	_light.texture_scale = radius / 64.0
	_light.color = Color(1.0, 0.68, 0.36)
	_light.enabled = false
	add_child(_light)
	if fire:
		_sparks = CPUParticles2D.new()
		_sparks.amount = 5
		_sparks.lifetime = 0.9
		_sparks.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
		_sparks.emission_sphere_radius = 3.0
		_sparks.direction = Vector2.UP
		_sparks.spread = 25.0
		_sparks.gravity = Vector2(0, -18)
		_sparks.initial_velocity_min = 5.0
		_sparks.initial_velocity_max = 14.0
		var ramp := Gradient.new()
		ramp.set_color(0, Color("fde08a"))
		ramp.set_color(1, Color(0.9, 0.35, 0.15, 0.0))
		_sparks.color_ramp = ramp
		add_child(_sparks)


## A fire someone can rest at (Player asks every rest point).
func is_lit() -> bool:
	return true


## 1 in the dry, down to a low flicker in the rain.
func burning() -> float:
	return _burning


func _process(delta: float) -> void:
	_t += delta
	_look -= delta
	if _look <= 0.0:
		_look = 0.4
		var player := get_tree().get_first_node_in_group(&"player") as Node2D
		var near := player != null and player.global_position.distance_to(global_position) < NEAR * CameraZoom.wide()
		_light.enabled = near and (_dark > 0.05 or day > 0.0)
		if _sparks:
			_sparks.emitting = near
		var weather := get_tree().get_first_node_in_group(&"weather") as Weather
		var rain := weather.rain if weather and fire else 0.0
		_burning = 1.0 if rain <= 0.0 or Home.sheltered(get_tree(), stands_at if stands_at != Vector2.INF else global_position) else lerpf(1.0, 0.45, rain)
	_dark = float(get_node(^"/root/GameClock").call(&"darkness"))
	var flicker := 1.0 + 0.07 * sin(_t * 9.0) + 0.05 * sin(_t * 23.0)
	if _burning < 0.95:
		flicker *= 0.85 + 0.15 * signf(sin(_t * 17.0) + sin(_t * 6.1))
	_light.energy = lerpf(day, 1.0, _dark) * flicker * _burning


func night_light() -> Vector2:
	return Vector2(radius * 1.5 * _burning, minf(_dark * 1.6, 1.0))
