class_name MapLand
extends Control
## The land as it is painted on both maps (map_land.gdshader): ink and wash on old parchment, leather where he hasn't been. The squares of the
## Minimap (page_texture: what is where, not colours) are laid out in a small picture of its own first, so that the paint knows no edges between them.

const ART := "res://assets/art/ui/hud/map/"
const GROW := 12.0 ## px round what is shown, for the paint to look at
const DENSE := 2.0
## By season: the woods, the open ground, bare earth, water; what the paintings are multiplied by.
const TINTS := {
	&"": [Vector3(1.0, 1.0, 0.95), Vector3(0.52, 0.45, 0.33), Vector3(0.96, 0.92, 0.84), Vector3(0.9, 0.95, 1.0)],
	&"spring": [Vector3(0.95, 1.1, 0.92), Vector3(0.50, 0.48, 0.34), Vector3(0.96, 0.92, 0.84), Vector3(0.9, 0.97, 1.0)],
	&"summer": [Vector3(1.02, 1.1, 0.78), Vector3(0.56, 0.50, 0.32), Vector3(1.0, 0.94, 0.82), Vector3(0.9, 0.97, 1.0)],
	&"autumn": [Vector3(1.4, 0.98, 0.72), Vector3(0.62, 0.44, 0.27), Vector3(0.98, 0.9, 0.78), Vector3(0.88, 0.92, 0.95)],
	&"winter": [Vector3(1.55, 1.8, 2.3), Vector3(0.86, 0.94, 1.12), Vector3(0.74, 0.76, 0.84), Vector3(1.35, 1.35, 1.35)],
	&"long_dusk": [Vector3(0.88, 0.82, 1.4), Vector3(0.42, 0.36, 0.44), Vector3(0.76, 0.68, 0.72), Vector3(0.75, 0.7, 0.9)],
}

var tile_px: float = 3.0
var middle := Vector2.ZERO ## in tiles

var _minimap: Minimap
var _plan := SubViewport.new()
var _sheet := Node2D.new()
var _paint := ShaderMaterial.new()


func _init(minimap: Minimap, circle: bool) -> void:
	_minimap = minimap
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paint.shader = load("res://game/ui/map_land.gdshader")
	_paint.set_shader_parameter(&"circle", 1.0 if circle else 0.0)
	_paint.set_shader_parameter(&"grow", GROW)
	for t: String in ["parchment", "forest", "water", "leather"]:
		_paint.set_shader_parameter(t, load(ART + t + ".png"))
	material = _paint
	_plan.transparent_bg = true
	_plan.disable_3d = true
	_plan.gui_disable_input = true
	_plan.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var plain := ShaderMaterial.new() # laid down as it is, alpha and all
	plain.shader = Shader.new()
	plain.shader.code = "shader_type canvas_item;\nrender_mode blend_disabled, unshaded;"
	_sheet.material = plain
	_sheet.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_sheet.draw.connect(_lay_out)
	_plan.add_child(_sheet)
	add_child(_plan)
	resized.connect(_fit)


func _ready() -> void:
	_paint.set_shader_parameter(&"data", _plan.get_texture())
	_fit()


func _fit() -> void:
	_plan.size = Vector2i(((size + Vector2.ONE * GROW * 2.0) * DENSE).ceil())
	_paint.set_shader_parameter(&"rect_size", size)


## Shows the land round `at` (in tiles), so many px a tile.
func look(at: Vector2, px: float) -> void:
	middle = at
	tile_px = px
	_paint.set_shader_parameter(&"origin", at - size / px / 2.0)
	_paint.set_shader_parameter(&"tile_px", px)
	_paint.set_shader_parameter(&"crowns", smoothstep(0.7, 1.5, px))
	_paint.set_shader_parameter(&"engraved", lerpf(1.0, 0.8, smoothstep(1.5, 3.0, px)))
	var tint: Array = TINTS.get(_minimap.season(), TINTS[&""])
	for i in 4:
		_paint.set_shader_parameter([&"wood_tint", &"floor_tint", &"path_tint", &"water_tint"][i], tint[i])
	_sheet.queue_redraw()
	_plan.render_target_update_mode = SubViewport.UPDATE_ONCE
	queue_redraw()


## Where a spot of the world lies on it.
func to_view(world: Vector2) -> Vector2:
	return size / 2.0 + (world / Minimap.TILE - middle) * tile_px


## The squares of the land it shows (at least in part).
func pages() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var half := (size / 2.0 + Vector2.ONE * GROW) / tile_px
	var from := Vector2i(((middle - half) / Minimap.PAGE).floor())
	var to := Vector2i(((middle + half) / Minimap.PAGE).floor())
	for y in range(from.y, to.y + 1):
		for x in range(from.x, to.x + 1):
			out.append(Vector2i(x, y))
	return out


func _lay_out() -> void:
	var side := Minimap.PAGE * tile_px * DENSE
	for page in pages():
		var picture := _minimap.page_texture(page, false)
		if picture:
			var at := (to_view(Vector2(page * Minimap.PAGE * Minimap.TILE)) + Vector2.ONE * GROW) * DENSE
			_sheet.draw_texture_rect(picture, Rect2(at, Vector2(side, side)), false)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color.WHITE)
