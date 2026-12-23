class_name WorldHint
extends CanvasLayer
## A label layer for things in the world (the workbench, the charcoal kiln, the bonfire, the boat):
## it follows the camera like the world (follow_viewport_enabled) but sits on its own canvas layer,
## so the day/night tint (DayNight, a CanvasModulate on the world's layer) doesn't darken the text at
## night. `pen` is kept on the anchor's position each frame; the owner draws on it (pen.draw).
##
## Use: `_hint = WorldHint.attach(self, _draw_hint)`, then draw with _hint.draw_rect / draw_string and
## call _hint.queue_redraw() as before.

const LAYER := 1 ## over the world, under the fishing overlay (2) and the HUD (10)

var anchor: Node2D
var pen: Node2D


static func attach(owner_node: Node2D, draw_callback: Callable) -> Node2D:
	var hint := WorldHint.new()
	hint.name = "HintLayer"
	hint.layer = LAYER
	hint.follow_viewport_enabled = true
	hint.anchor = owner_node
	hint.pen = Node2D.new()
	hint.pen.name = "Hint"
	hint.pen.draw.connect(draw_callback)
	hint.add_child(hint.pen)
	owner_node.add_child(hint)
	return hint.pen


func _process(_delta: float) -> void:
	if anchor and is_instance_valid(anchor):
		pen.position = anchor.global_position.round()
