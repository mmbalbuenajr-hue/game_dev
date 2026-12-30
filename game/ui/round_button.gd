class_name RoundButton
extends RefCounted
## Drawing shared by the HUD's round buttons (skill wheel, potions): the cooldown sweep and key plates.

const SHADE := Color(0.0, 0.0, 0.0, 0.7)
const SWEEP := Color(0.93, 0.8, 0.5, 0.75) # the bright edge of the cooldown sweep
const KEY := Color("c9a35e")
const TEXT := Color("e8dcc0")

## A layer under `under` for painted pictures (finer than the screen's px, drawn smoothly): `paint` draws on it.
static func painted(under: Control, paint: Callable) -> Node2D:
	var layer := Node2D.new()
	layer.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	layer.show_behind_parent = true
	layer.draw.connect(paint.bind(layer))
	under.add_child(layer)
	return layer


## size -> [[Vector2i pixel, clockwise angle 0..1 from the top], ...] inside the socket's recess.
static var _pies: Dictionary = {}


## Darkens the part of a round button (socket picture `size` px at `at`, recess radius `inner`) that is
## still cooling down (`left` = share of the cooldown left), clearing clockwise from the top, with a
## bright line where the sweep is.
static func cooldown_sweep(canvas: CanvasItem, at: Vector2, size: int, inner: float, left: float) -> void:
	if left <= 0.0:
		return
	var edge := 1.0 - clampf(left, 0.0, 1.0)
	for p: Array in _pie(size, inner):
		var off: Vector2i = p[0]
		var a := float(p[1])
		if a >= edge:
			canvas.draw_rect(Rect2(at + Vector2(off), Vector2.ONE), SHADE)
		var d := Vector2(off) + Vector2(0.5, 0.5) - Vector2(size, size) / 2.0
		if absf(a - edge) * TAU * d.length() < 0.6:
			canvas.draw_rect(Rect2(at + Vector2(off), Vector2.ONE), SWEEP)


static func _pie(size: int, inner: float) -> Array:
	if not _pies.has(size):
		var pixels: Array = []
		for y in size:
			for x in size:
				var d := Vector2(x + 0.5, y + 0.5) - Vector2(size, size) / 2.0
				if d.length() < inner - 0.5:
					pixels.append([Vector2i(x, y), fposmod(atan2(d.x, -d.y), TAU) / TAU])
		_pies[size] = pixels
	return _pies[size]


## A small dark key plate (8 px tall) whose top-left is `at`; returns its width.
static func badge(canvas: CanvasItem, font: Font, at: Vector2, text: String) -> float:
	if text.is_empty():
		return 0.0
	var w := ceilf(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x)
	var plate := Rect2(at.round(), Vector2(w + 4, 8))
	canvas.draw_rect(plate, Color("0a0908"))
	canvas.draw_rect(plate.grow(-1), Color("1d1915"))
	canvas.draw_string(font, plate.position + Vector2(2, 7), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, KEY)
	return w + 4


## Outlined 8 px text with its left end at `at` (baseline).
static func text(canvas: CanvasItem, font: Font, at: Vector2, value: String, color: Color = TEXT) -> void:
	canvas.draw_string_outline(font, at.round(), value, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, 2, Color(0, 0, 0, 0.9))
	canvas.draw_string(font, at.round(), value, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, color)


## The name a key or mouse button of `action` shows on a button ("Q", "SPC", "RMB").
static func key_label(action: StringName) -> String:
	if not InputMap.has_action(action):
		return ""
	for ev: InputEvent in InputMap.action_get_events(action):
		if ev is InputEventKey:
			var code := (ev as InputEventKey).physical_keycode
			return "SPC" if code == KEY_SPACE else OS.get_keycode_string(code).to_upper()
		if ev is InputEventMouseButton:
			match (ev as InputEventMouseButton).button_index:
				MOUSE_BUTTON_LEFT:
					return "LMB"
				MOUSE_BUTTON_RIGHT:
					return "RMB"
				MOUSE_BUTTON_MIDDLE:
					return "MMB"
	return ""
