class_name GroundPicture
extends Node
## The forest floor costs as much to paint as everything else together: its shader works out every pixel (game/seasons/ground.gdshader), and on a big screen one
## pixel of the world is nine or more of the screen, all the same. So it is painted once per art pixel into a small picture (a SubViewport that sees nothing
## but the Ground layer, in the same world: the same lights, the same daylight), and that is laid under the world. It looks the same to the pixel.
## Seen from far away (an art pixel smaller than 1.5 of the screen) the layer paints itself as before.
## Child of TestMap, made there. The Ground layer has the visibility layer LAYER to itself: everything over it in the tree has it, too, or it wouldn't be reached.

const LAYER := 1 << 19
const EDGE := 16 ## px more on every side
const WORTH := 1.5

var ground: TileMapLayer
var on: bool = false
var _port: SubViewport
var _shown: Sprite2D


func _init(of: TileMapLayer) -> void:
	name = "GroundPicture"
	ground = of


func _ready() -> void:
	_port = SubViewport.new()
	_port.name = "Port"
	_port.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	_port.gui_disable_input = true
	_port.handle_input_locally = false
	_port.canvas_cull_mask = LAYER
	_port.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_port.size = Vector2i(64, 64)
	add_child(_port)
	_port.world_2d = ground.get_viewport().find_world_2d()
	_shown = Sprite2D.new()
	_shown.name = "GroundShown"
	_shown.centered = false
	_shown.texture = _port.get_texture()
	_shown.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_shown.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var plain := CanvasItemMaterial.new() # (light and daylight are in the picture already)
	plain.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_shown.material = plain
	_shown.visible = false
	ground.get_parent().add_child.call_deferred(_shown)
	_lay_under.call_deferred()
	RenderingServer.frame_pre_draw.connect(_before)


func _exit_tree() -> void:
	RenderingServer.frame_pre_draw.disconnect(_before)
	var root := get_viewport()
	if root:
		root.canvas_cull_mask |= LAYER


func _lay_under() -> void:
	ground.get_parent().move_child(_shown, ground.get_index() + 1)
	var up := ground.get_parent()
	while up is CanvasItem or up and not up is Viewport:
		if up is CanvasItem:
			(up as CanvasItem).visibility_layer |= LAYER
		up = up.get_parent()


## Right before a frame is painted, when everybody (the camera, too) stands where he will be seen.
func _before() -> void:
	if not is_inside_tree() or not _shown.is_inside_tree():
		return
	var root := get_viewport()
	var look := root.get_canvas_transform()
	var worth := ground.is_visible_in_tree() and look.get_scale().x * root.get_final_transform().get_scale().x >= WORTH
	if worth != on:
		on = worth
		ground.visibility_layer = LAYER if on else 1
		root.canvas_cull_mask = root.canvas_cull_mask & ~LAYER if on else root.canvas_cull_mask | LAYER
		_port.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
		_shown.visible = on
	if not on:
		return
	var view := look.affine_inverse() * root.get_visible_rect()
	var from := (view.position - Vector2(EDGE, EDGE)).floor()
	var size := ((view.size + Vector2(EDGE, EDGE) * 2.0) / 32.0).ceil() * 32.0 # (in steps, or it would be made anew all the time while the view glides closer)
	if _port.size != Vector2i(size):
		_port.size = Vector2i(size)
	_port.canvas_transform = Transform2D(0.0, -from)
	_shown.position = from
