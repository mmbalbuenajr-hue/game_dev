class_name PanelPage
extends Control
## The older panels' way of drawing (the market, Crown & Conquest's screens): slate, gold lines, pixel letters (UiFrame). The menu had it too until it was painted
## (MenuPage, MenuArt): make new screens that way. Given `act` calls for keys:
## &"up", &"down", &"left", &"right", &"accept"; mouse events reach it as any Control. Rows it registers
## with add_row() while drawing can be hovered and clicked. Everything is drawn: UiFrame's font and colours.

const ART := "res://assets/art/ui/settings/"
const CREAM := UiFrame.CREAM
const LIT := UiFrame.CREAM_LIT
const DIM := Color("8a7d6a")
const FAINT := Color("55504a")
const GOLD := Color("d9b566")
const RED := Color("d0584a")
const LINE := Color("4a4338")
const GAP := 11 ## px between lines of text

static var _art: Dictionary = {}

var _rows: Array[Rect2] = []


## The page's name on its tab and banner.
func title() -> String:
	return ""


## The tab's picture (icon_<name>.png).
func icon() -> String:
	return ""


## The line at the bottom of the screen.
func hint() -> String:
	return ""


## What the keys do here, for the bar under the page: [[key, use], ...].
func keys() -> Array:
	return []


## The page comes up.
func opened() -> void:
	pass


## A key for the page. True if it did something.
func act(_what: StringName) -> bool:
	return false


## The mouse is over / clicked row `i` (as registered by add_row).
func hover_row(_i: int) -> void:
	pass


func click_row(_i: int, _at: Vector2) -> void:
	pass


func add_row(r: Rect2) -> int:
	_rows.append(r)
	return _rows.size() - 1


## Small arrows: the list goes on above, below. `low`: how far down the lower one stands (0: beside the other).
func more_marks(at: Vector2, up: bool, down: bool, low: float = 0.0) -> void:
	if up:
		draw_colored_polygon(PackedVector2Array([at + Vector2(-4, 2), at + Vector2(4, 2), at + Vector2(0, -2)]), GOLD)
	if down:
		var to := Vector2(at.x, low) if low > 0.0 else at + Vector2(-12, 0)
		draw_colored_polygon(PackedVector2Array([to + Vector2(-4, -2), to + Vector2(4, -2), to + Vector2(0, 2)]), GOLD)


func row_at(at: Vector2) -> int:
	for i in _rows.size():
		if _rows[i].has_point(at):
			return i
	return -1


func row_rect(i: int) -> Rect2:
	return _rows[i] if i >= 0 and i < _rows.size() else Rect2()


func _gui_input(event: InputEvent) -> void:
	var at := (event as InputEventMouse).position if event is InputEventMouse else Vector2.ZERO
	if event is InputEventMouseMotion:
		var i := row_at(at)
		if i >= 0:
			hover_row(i)
			queue_redraw()
	var mb := event as InputEventMouseButton
	if mb and mb.pressed:
		if mb.button_index == MOUSE_BUTTON_LEFT:
			var i := row_at(at)
			if i >= 0:
				click_row(i, at)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			act(&"up")
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			act(&"down")
		queue_redraw()
		accept_event()


# ---------------------------------------------------------------- drawing

## A picture of the menu's art, kept loaded (a texture let go after drawing shows as a white box).
static func art(file: String) -> Texture2D:
	if not _art.has(file):
		_art[file] = load(ART + file + ".png")
	return _art[file]


func text(t: String, at: Vector2, c: Color = CREAM) -> void:
	UiFrame.text(self, t, at, c)


func text_right(t: String, at: Vector2, c: Color = CREAM) -> void:
	UiFrame.text(self, t, at - Vector2(UiFrame.width(t), 0), c)


func text_mid(t: String, at: Vector2, c: Color = CREAM) -> void:
	UiFrame.text_centered(self, t, at, c)


## Wrapped text from the baseline `at`; returns the baseline under it.
func paragraph(t: String, at: Vector2, width: float, c: Color = CREAM) -> float:
	var line := ""
	var y := at.y
	for word in t.to_upper().split(" ", false):
		var longer := word if line == "" else line + " " + word
		if UiFrame.width(longer) > width and line != "":
			text(line, Vector2(at.x, y), c)
			y += GAP
			line = word
		else:
			line = longer
	if line != "":
		text(line, Vector2(at.x, y), c)
		y += GAP
	return y


## The lit bar behind the chosen row: amber fading out to the right, with gold lines.
func lit_bar(r: Rect2, strength: float = 1.0) -> void:
	var a := Color(0.66, 0.42, 0.2, 0.92 * strength)
	var b := Color(0.36, 0.2, 0.1, 0.35 * strength)
	draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
		PackedColorArray([a, b, b, a]))
	draw_rect(Rect2(r.position, Vector2(r.size.x, 1)), Color(GOLD, 0.75 * strength))
	draw_rect(Rect2(r.position + Vector2(0, r.size.y - 1), Vector2(r.size.x, 1)), Color(GOLD, 0.45 * strength))


## A dashed line under a row.
func dashes(at: Vector2, width: float, c: Color = LINE) -> void:
	var x := at.x
	while x < at.x + width:
		draw_rect(Rect2(x, at.y, minf(3.0, at.x + width - x), 1), c)
		x += 5.0


## A heading with a line running on to the right.
func heading(t: String, at: Vector2, width: float) -> void:
	text(t, at, GOLD)
	var x := at.x + UiFrame.width(t) + 6.0
	draw_rect(Rect2(x, at.y - 3, at.x + width - x, 1), LINE)
	draw_texture(art("bullet"), Vector2(at.x + width - 3, at.y - 5))


func plate(r: Rect2, fill: Color = Color(0.03, 0.035, 0.045, 0.75), edge: Color = LINE) -> void:
	draw_rect(r, fill)
	draw_rect(r, edge, false, 1.0)


## A key cap or a mouse button at `at` (its top left); returns its width.
static func key_cap(ci: CanvasItem, key: String, at: Vector2) -> float:
	if key in ["LMB", "RMB", "WHEEL"]:
		var t := art("icon_" + key.to_lower())
		ci.draw_texture(t, at.floor())
		return t.get_width()
	var w := UiFrame.width(key) + 7.0
	ci.draw_rect(Rect2(at, Vector2(w, 12)), Color("0a0908"))
	ci.draw_rect(Rect2(at + Vector2(1, 1), Vector2(w - 2, 9)), Color("3d3731"))
	ci.draw_rect(Rect2(at + Vector2(1, 1), Vector2(w - 2, 1)), Color("776c5c"))
	UiFrame.text(ci, key, at + Vector2(4, 8), LIT, false)
	return w


## The keys an input action is bound to, as short names, mouse buttons first ("LMB", "W", "SPACE"...).
static func keys_of(action: StringName) -> PackedStringArray:
	var out := PackedStringArray()
	var buttons := PackedStringArray()
	if not InputMap.has_action(action):
		return out
	for event in InputMap.action_get_events(action):
		var key := event as InputEventKey
		var mouse := event as InputEventMouseButton
		if key:
			var code := key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode
			out.append(("ALT+" if key.alt_pressed else "") + ("CTRL+" if key.ctrl_pressed else "") + OS.get_keycode_string(code).to_upper().replace("ESCAPE", "ESC"))
		elif mouse:
			buttons.append(("ALT+" if mouse.alt_pressed else "") + {MOUSE_BUTTON_LEFT: "LMB", MOUSE_BUTTON_RIGHT: "RMB"}.get(mouse.button_index, "WHEEL"))
	buttons.append_array(out)
	return buttons
