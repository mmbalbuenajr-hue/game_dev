class_name Shrine
extends Node2D
## One old shrine (Shrines makes it): cold stones, or kindled: candles and runes burning, a light in the dusk.

const COLD := preload("res://assets/art/environment/shrine/shrine.png")
const LIT := preload("res://assets/art/environment/shrine/shrine_lit.png")
const RADIUS := 150.0

var index: int = 0
var burning: bool = false
var _sprite: Sprite2D
var _light: PointLight2D
var _motes: CPUParticles2D
var _hint: Node2D
var _near: bool = false
var _t: float = 0.0


func _ready() -> void:
	name = "Shrine%d" % index
	add_to_group(&"night_light")
	add_to_group(&"map_icon")
	set_meta(&"map_icon", "shrine")
	_sprite = Sprite2D.new()
	_sprite.name = "Picture"
	_sprite.texture = COLD
	_sprite.centered = false
	_sprite.offset = Vector2(-24, -56)
	add_child(_sprite)
	var body := StaticBody2D.new()
	body.name = "Body"
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(32, 11)
	shape.shape = box
	shape.position = Vector2(3, -8)
	body.add_child(shape)
	add_child(body)
	_light = PointLight2D.new()
	_light.range_item_cull_mask = 1 | Roof.LAYER
	var glow := GradientTexture2D.new()
	glow.width = 128
	glow.height = 128
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5, 0.5)
	glow.fill_to = Vector2(1.0, 0.5)
	var g := Gradient.new()
	g.set_color(0, Color.WHITE)
	g.set_color(1, Color(1, 1, 1, 0))
	glow.gradient = g
	_light.texture = glow
	_light.texture_scale = 2.2
	_light.color = Color(0.72, 0.56, 1.0)
	_light.position = Vector2(0, -18)
	_light.enabled = false
	add_child(_light)
	_motes = CPUParticles2D.new()
	_motes.amount = 10
	_motes.lifetime = 2.2
	_motes.position = Vector2(2, -14)
	_motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_motes.emission_rect_extents = Vector2(16, 8)
	_motes.direction = Vector2.UP
	_motes.spread = 15.0
	_motes.gravity = Vector2.ZERO
	_motes.initial_velocity_min = 5.0
	_motes.initial_velocity_max = 13.0
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.85, 0.7, 1.0, 0.9))
	ramp.set_color(1, Color(0.5, 0.25, 0.8, 0.0))
	_motes.color_ramp = ramp
	_motes.emitting = false
	add_child(_motes)
	_hint = WorldHint.attach(self, _draw_hint)


func kindle(quietly: bool = false) -> void:
	burning = true
	_sprite.texture = LIT
	_light.enabled = true
	_motes.emitting = true
	_hint.queue_redraw()
	if not quietly:
		var player := get_tree().get_first_node_in_group(&"player") as Player
		if player and player.global_position.distance_to(global_position) < 260.0:
			player.play_sound(&"shield_ready")
			player.shake_camera(1.5)


func night_light() -> Vector2:
	return Vector2(RADIUS, 1.0) if burning else Vector2(34.0, 0.35)


func _process(delta: float) -> void:
	_t += delta
	if burning:
		_light.energy = 0.8 + 0.12 * sin(_t * 2.1)
	var player := get_tree().get_first_node_in_group(&"player") as Node2D
	var is_near := not burning and player != null and player.global_position.distance_to(global_position) < Shrines.REACH
	if is_near != _near:
		_near = is_near
		_hint.queue_redraw()


func _draw_hint() -> void:
	if _near:
		WorldHint.draw_key(_hint, Vector2(0, -60))
