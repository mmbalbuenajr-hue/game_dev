class_name WorldHint
extends CanvasLayer
## A label layer for things in the world (the workbench, the charcoal kiln, the bonfire, the boat):
## it follows the camera like the world (follow_viewport_enabled) but sits on its own canvas layer,
## so the day/night tint (DayNight, a CanvasModulate on the world's layer) doesn't darken the text at
## night. `pen` is kept on the anchor's position each frame; the owner draws on it (pen.draw).
##
## Use: `_hint = WorldHint.attach(self, _draw_hint)`, then draw with _hint.draw_rect / draw_string and
## call _hint.queue_redraw() as before.

const LAYER := 2 ## over the world and the night (NightVision, 1), under the fishing overlay (3) and the HUD (10)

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
		var him := get_tree().get_first_node_in_group(&"player") as Player
		if him and him != anchor: # (from up there nothing is in reach; and each one in sight is a canvas of its own to paint)
			visible = not him.is_flying() and (anchor.global_position == Vector2.ZERO or him.global_position.distance_to(anchor.global_position) < 560.0 * CameraZoom.wide())
			if not visible:
				return
		pen.position = (anchor.global_position - Vector2(0, (anchor as Player).lift if anchor is Player else 0.0)).round()


## The same for a longer key.
static func draw_word(ci: CanvasItem, at: Vector2, key: String) -> void:
	var font := load("res://assets/fonts/silkscreen.woff2") as Font
	var w := ceilf(font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x) + 5.0
	var r := Rect2((at - Vector2(w / 2.0, 11)).round(), Vector2(w, 11))
	ci.draw_rect(r, Color("0a0908"))
	ci.draw_rect(Rect2(r.position + Vector2(1, 1), Vector2(w - 2, 8)), Color("3d3731"))
	ci.draw_rect(Rect2(r.position + Vector2(1, 1), Vector2(w - 2, 1)), Color("776c5c"))
	ci.draw_string(font, r.position + Vector2(3, 8), key, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("ecd08f"))


## A small "F" key drawn at `at` (its bottom centre): this can be used. No words, no status.
static func draw_key(ci: CanvasItem, at: Vector2, key: String = "F") -> void:
	var font := load("res://assets/fonts/silkscreen.woff2") as Font
	var r := Rect2((at - Vector2(5, 11)).round(), Vector2(11, 11))
	ci.draw_rect(r, Color("0a0908"))
	ci.draw_rect(Rect2(r.position + Vector2(1, 1), Vector2(9, 8)), Color("3d3731"))
	ci.draw_rect(Rect2(r.position + Vector2(1, 1), Vector2(9, 1)), Color("776c5c"))
	ci.draw_string(font, r.position + Vector2(3, 8), key, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("ecd08f"))
