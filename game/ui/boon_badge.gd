class_name BoonBadge
extends Control
## What is on him for a while (Player.boons: Iron Bulwark, Rallying Blade), right of the stamina potion: the skill's picture for the element it was made
## with, a shadow that goes round as it runs out, and the seconds left. Hidden when there is nothing. Hover for what it gives.

const HAND := preload("res://assets/fonts/grenze_gotisch.woff2")
const SKILL := {&"bulwark": "bulwark", &"rallied": "rally"}
const EACH := 24

var _player: Player
var _hover: int = -1


func _ready() -> void:
	name = "BoonBadge"
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	size = Vector2(20, 48)
	anchor_left = 0.5
	anchor_right = 0.5
	anchor_top = 1.0
	anchor_bottom = 1.0
	offset_left = 210.0
	offset_right = 230.0
	offset_top = -110.0
	offset_bottom = -62.0
	mouse_exited.connect(func() -> void: _hover = -1)


func shown() -> Array[StatusEffectData]:
	var out: Array[StatusEffectData] = []
	if _player and _player.boons:
		for b in _player.boons.active():
			if SKILL.has(b.id):
				out.append(b)
	return out


func _process(_delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group(&"player") as Player
	var n := shown().size()
	mouse_filter = Control.MOUSE_FILTER_PASS if n > 0 else Control.MOUSE_FILTER_IGNORE
	if n > 0 and get_rect().has_point(get_parent_control().get_local_mouse_position() if get_parent_control() else get_global_mouse_position()):
		_hover = int((size.y - get_local_mouse_position().y) / EACH)
	queue_redraw()


func _draw() -> void:
	var list := shown()
	for i in list.size():
		var b := list[i]
		var left := _player.boons.time_left(b.id)
		var r := Rect2(0, size.y - 20 - EACH * i, 20, 20)
		draw_rect(r, Color("0a0908"))
		draw_texture_rect_region(Hotbar.sheet_of(SKILL[b.id]), r.grow(-1.5), Hotbar.picture_of(SKILL[b.id], b.look))
		var gone := 1.0 - clampf(left / maxf(b.duration, 0.01), 0.0, 1.0)
		if gone > 0.01:
			var was := r.get_center() + Vector2(0, -8.5)
			for j in range(1, 25): # (triangle by triangle: a thin fan can't be cut up as one shape)
				var way := Vector2.from_angle(-PI / 2.0 + TAU * gone * j / 24.0)
				var to := r.get_center() + way * 8.5 / maxf(absf(way.x), absf(way.y))
				draw_primitive(PackedVector2Array([r.get_center(), was, to]), PackedColorArray([Color(0, 0, 0, 0.6), Color(0, 0, 0, 0.6), Color(0, 0, 0, 0.6)]), PackedVector2Array())
				was = to
		draw_rect(r.grow(-0.75), Color("c9a35e") if left > 1.0 or fmod(left, 0.3) > 0.15 else Color("fff0c8"), false, 1.0)
		var words := str(ceili(left))
		var w := HAND.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		draw_string_outline(HAND, r.position + Vector2(10 - w / 2, 14), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, 3, Color(0.03, 0.02, 0.02, 0.95))
		draw_string(HAND, r.position + Vector2(10 - w / 2, 14), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("ecd08f"))
		if i == _hover:
			var wide := HAND.get_string_size(b.display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
			draw_rect(Rect2(r.position.x + 20 - wide - 8, r.position.y - 15, wide + 8, 14), Color(0.04, 0.035, 0.03, 0.92))
			draw_string(HAND, r.position + Vector2(16 - wide, -4), b.display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("ecd08f"))
