class_name NightVision
extends CanvasLayer
## At night he sees only so far: past `sight` px round him it gets dark, deepest at the screen's edge.
## Lights push the dark back: everything in group night_light answers night_light() -> Vector2(radius,
## strength 0..1) (the bonfire, a torch in anyone's hand, the burning kiln), and fireflies clear a little
## spot each. Lightning lifts it for a moment (Weather.flash()). Dusk is untouched. Made by Main; over the
## world, under the fireflies, the hints and the HUD.

const LAYER := 1
const MAX_LIGHTS := 48
const SHADER := preload("res://game/world/night_vision.gdshader")

@export var sight: float = 150.0 ## px he sees by himself
@export var mate_sight: float = 60.0 ## px kept clear round another player (co-op)
@export var firefly_glow: float = 26.0
@export var deepest: float = 0.82 ## how dark the far dark gets

var _rect: ColorRect
var _small := SubViewport.new() ## the dark is worked out here once an art pixel, then shown larger
var _shown := TextureRect.new()
var _material := ShaderMaterial.new()
var _clock: Node
var _amount: float = 0.0
var _lights := PackedVector4Array()


func _ready() -> void:
	add_to_group(&"night_vision")
	layer = LAYER
	_clock = get_node_or_null(^"/root/GameClock")
	_material.shader = SHADER
	_rect = ColorRect.new()
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.material = _material
	_small.transparent_bg = true
	_small.disable_3d = true
	_small.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_small)
	_small.add_child(_rect)
	_shown.texture = _small.get_texture()
	_shown.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_shown.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_shown.stretch_mode = TextureRect.STRETCH_SCALE
	_shown.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_shown.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shown)


func _process(_delta: float) -> void:
	var dark: float = float(_clock.call(&"darkness")) if _clock else 0.0
	_amount = smoothstep(0.5, 1.0, dark) * deepest
	var weather := get_tree().get_first_node_in_group(&"weather") as Weather
	if weather:
		_amount *= 1.0 - weather.flash() * 0.9
	_shown.visible = _amount > 0.01
	_small.render_target_update_mode = SubViewport.UPDATE_ALWAYS if _shown.visible else SubViewport.UPDATE_DISABLED
	if not _shown.visible:
		return
	var view := get_viewport().get_visible_rect().size / CameraZoom.now
	var pixels := Vector2i(view.ceil())
	if _small.size != pixels:
		_small.size = pixels
	_shown.size = Vector2(pixels) * CameraZoom.now
	_gather()
	_material.set_shader_parameter(&"lights", _lights)
	_material.set_shader_parameter(&"light_count", mini(_lights.size(), MAX_LIGHTS))
	_material.set_shader_parameter(&"amount", _amount)
	_material.set_shader_parameter(&"view", Vector2(pixels))


## Is that spot in the light of a fire, a torch, a lantern or a kindled shrine?
static func lit(tree: SceneTree, at: Vector2) -> bool:
	for node in tree.get_nodes_in_group(&"night_light"):
		var n := node as Node2D
		if n and n.is_visible_in_tree():
			var l: Vector2 = n.call(&"night_light")
			if l.y > 0.4 and n.global_position.distance_to(at) < l.x * 0.62:
				return true
	return false


## How dark the far dark is now (0 by day).
func amount() -> float:
	return _amount


## How dark a spot in the world is now, 0 (clear) .. amount().
func darkness_at(at: Vector2) -> float:
	_gather()
	var p := get_viewport().get_canvas_transform() * at / CameraZoom.now
	var dark := 1.0
	for l in _lights:
		dark *= 1.0 - l.w * (1.0 - smoothstep(0.35, 1.0, p.distance_to(Vector2(l.x, l.y)) / l.z))
	return dark * _amount


func _gather() -> void:
	_lights.clear()
	# in art pixels from the screen's corner, whatever the zoom
	var to_screen := get_viewport().get_canvas_transform().scaled(Vector2.ONE / CameraZoom.now)
	var view := Rect2(Vector2.ZERO, get_viewport().get_visible_rect().size / CameraZoom.now)
	for who in Coop.players(get_tree()):
		if who.visible:
			_add(to_screen * (who.drawn_position() + Vector2(0, -10 - who.flight_height())), sight / (CameraZoom.now if who.is_flying() else 1.0) if not who.remote else mate_sight, 1.0, view)
	for node in get_tree().get_nodes_in_group(&"night_light"):
		var n := node as Node2D
		if n and n.is_visible_in_tree():
			var l: Vector2 = n.call(&"night_light")
			_add(to_screen * n.global_position, l.x, l.y, view)
	for node in get_tree().get_nodes_in_group(&"critter"):
		var c := node as Critter
		if c and c.data.glow and _lights.size() < MAX_LIGHTS:
			_add(to_screen * (c.global_position - Vector2(0, c.height)), firefly_glow, 0.55 * c.glow_now(), view)
	var home := get_tree().get_first_node_in_group(&"home") as Home # (last: a lit window is worth less than a lantern)
	if home and home.window_light > 0.0:
		for at in home.lit_windows:
			_add(to_screen * at, 30.0, 0.8 * home.window_light, view)


func _add(at: Vector2, radius: float, strength: float, view: Rect2) -> void:
	if radius > 1.0 and strength > 0.02 and _lights.size() < MAX_LIGHTS and view.grow(radius).has_point(at):
		_lights.append(Vector4(at.x, at.y, radius, clampf(strength, 0.0, 1.0)))
