class_name MenuPage
extends Control
## One page of the menu (SettingsMenu), drawn inside its iron frame. The menu gives it `act` calls for keys:
## &"up", &"down", &"left", &"right", &"accept"; mouse events reach it as any Control. Rows it registers
## with add_row() while drawing can be hovered and clicked.
## Looks as the map and the action bar do: words in the medieval hand (HudArt.HAND, never all capitals: what comes in capitals is put right), painted iron, brass and
## embers (MenuArt). What is painted goes on a smooth layer under the page (`paint`); items and other pixel pictures are drawn on the page itself and stay crisp.

const ART := "res://assets/art/ui/settings/"
const CREAM := Color("dccaa2")
const LIT := Color("fff2d2")
const DIM := Color("a3906c")
const FAINT := Color("6f624e")
const GOLD := Color("e6bb68")
const RED := Color("dd6a55")
const LINE := Color("4a4032")
const BIG := 12 ## the size of common words
const GAP := 11 ## px between lines of text
const KEEP: Array[String] = ["FPS", "W", "A", "S", "D", "F", "Q", "E", "R", "II", "III", "PC"] ## stays in capitals

static var _art: Dictionary = {}

var menu: SettingsMenu
var _rows: Array[Rect2] = []
var _painted: Array[Callable] = [] ## what the smooth layer draws, in order
var _iron: Node2D


func _init() -> void:
	_iron = RoundButton.painted(self, func(on: CanvasItem) -> void:
		for p in _painted:
			p.call(on))
	draw.connect(func() -> void: # (comes just before _draw)
		_painted.clear()
		_iron.queue_redraw())


## The page's name on its tab and banner.
func title() -> String:
	return ""


## The tab's picture (MenuArt.ICONS).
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
		paint(func(on: CanvasItem) -> void: MenuArt.small(on, "up", at, 9.0, Color(1.7, 1.55, 1.3)))
	if down:
		paint(func(on: CanvasItem) -> void: MenuArt.small(on, "down", Vector2(at.x, low) if low > 0.0 else at + Vector2(-11, 0), 9.0, Color(1.7, 1.55, 1.3)))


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

## Something smooth and painted, under all that the page draws itself (given the layer to draw on). Only while drawing.
func paint(what: Callable) -> void:
	_painted.append(what)


## A small pixel picture of the panels' older art, kept loaded (a texture let go after drawing shows as a white box).
static func art(file: String) -> Texture2D:
	if not _art.has(file):
		_art[file] = load(ART + file + ".png")
	return _art[file]


## AT THE MARKET -> At the Market: the medieval hand can't be read in capitals.
static func said(t: String) -> String:
	if t.length() < 2 or t != t.to_upper() or t == t.to_lower() or t in KEEP:
		return t
	return HudArt.plain(t)


static func wide(t: String, big: int = BIG) -> float:
	return HudArt.width(said(t), big)


static func write(on: CanvasItem, t: String, at: Vector2, c: Color = CREAM, big: int = BIG) -> void:
	HudArt.words(on, at, said(t), big, c, 2)


func text(t: String, at: Vector2, c: Color = CREAM, big: int = BIG) -> void:
	write(self, t, at, c, big)


func text_right(t: String, at: Vector2, c: Color = CREAM, big: int = BIG) -> void:
	write(self, t, at - Vector2(wide(t, big), 0), c, big)


func text_mid(t: String, at: Vector2, c: Color = CREAM, big: int = BIG) -> void:
	write(self, t, at - Vector2(wide(t, big) / 2.0, 0), c, big)


## The words cut to fit.
static func cut(t: String, width: float, big: int = BIG) -> String:
	t = said(t)
	if wide(t, big) <= width:
		return t
	while t.length() > 1 and wide(t + "...", big) > width:
		t = t.left(-1)
	return t.strip_edges() + "..."


## Wrapped text from the baseline `at`; returns the baseline under it.
func paragraph(t: String, at: Vector2, width: float, c: Color = CREAM) -> float:
	var line := ""
	var y := at.y
	for word in said(t).split(" ", false):
		var longer := word if line == "" else line + " " + word
		if wide(longer) > width and line != "":
			text(line, Vector2(at.x, y), c)
			y += GAP
			line = word
		else:
			line = longer
	if line != "":
		text(line, Vector2(at.x, y), c)
		y += GAP
	return y


## Behind the chosen row: iron glowing from within, going dark to the right, between thin brass lines.
func lit_bar(r: Rect2, strength: float = 1.0) -> void:
	paint(func(on: CanvasItem) -> void:
		on.draw_texture_rect(MenuArt.tex("ember"), r, false, Color(0.72, 0.62, 0.56, 0.9 * strength))
		for y: float in [r.position.y, r.end.y - 0.7]:
			on.draw_polygon(PackedVector2Array([Vector2(r.position.x, y), Vector2(r.end.x, y), Vector2(r.end.x, y + 0.7), Vector2(r.position.x, y + 0.7)]),
				PackedColorArray([Color(GOLD, 0.95 * strength), Color(GOLD, 0.12 * strength), Color(GOLD, 0.12 * strength), Color(GOLD, 0.95 * strength)])))


## A thin line under a row, lost at both ends.
func dashes(at: Vector2, width: float, c: Color = LINE) -> void:
	paint(func(on: CanvasItem) -> void:
		for side: Array in [[0.0, 0.0, 0.5, 0.9], [0.5, 0.9, 1.0, 0.0]]:
			var a := at + Vector2(width * float(side[0]), 0)
			var b := at + Vector2(width * float(side[2]), 0)
			on.draw_polygon(PackedVector2Array([a, b, b + Vector2(0, 0.7), a + Vector2(0, 0.7)]), PackedColorArray([Color(c, side[1]), Color(c, side[3]), Color(c, side[3]), Color(c, side[1])])))


## A heading with a brass line running on to the right.
func heading(t: String, at: Vector2, width: float) -> void:
	text(t, at, GOLD, 14)
	var x := at.x + wide(t, 14) + 7.0
	paint(func(on: CanvasItem) -> void:
		var y := at.y - 4.0
		var end := at.x + width
		on.draw_polygon(PackedVector2Array([Vector2(x, y), Vector2(end, y), Vector2(end, y + 0.8), Vector2(x, y + 0.8)]), PackedColorArray([Color("a87f42"), Color("5c4526"), Color("3a2c19"), Color("6e5230")]))
		MenuArt.small(on, "star", Vector2(end - 2, y + 0.4), 9.0))


## A panel or a place for a thing: dark, with a thin edge of iron and brass; with an edge of GOLD it is the chosen one, and a warm `fill` glows.
func plate(r: Rect2, fill: Color = Color(0.03, 0.027, 0.024, 0.72), edge: Color = LINE) -> void:
	var on_ := edge == GOLD
	paint(func(on: CanvasItem) -> void:
		if fill.r > 0.4:
			MenuArt.embers(on, r.grow(-1.0), Color(0.62, 0.52, 0.48))
		else:
			on.draw_rect(r.grow(-1.0), fill)
		MenuArt.edge(on, r, 5.0 if minf(r.size.x, r.size.y) > 40.0 else 3.2, Color(1.55, 1.4, 1.15) if on_ else Color(0.82, 0.8, 0.78)))


func button(r: Rect2, label: String, on_: bool, usable: bool = true) -> void:
	paint(func(on: CanvasItem) -> void: MenuArt.long(on, "button_lit" if on_ else "button", r, 22, 22, Color(0.86, 0.8, 0.78) if on_ else Color(1, 1, 1, 1.0 if usable else 0.55)))
	text_mid(label, Vector2(r.get_center().x, r.get_center().y + 4.0), (LIT if on_ else CREAM) if usable else FAINT)


## A painted icon of MenuArt.
func sign_of(name: String, r: Rect2, tint: Color = Color.WHITE) -> void:
	paint(func(on: CanvasItem) -> void: MenuArt.icon(on, name, r, tint))


## How far down a long list one is.
func scroll_bar(track: Rect2, from: float, share: float) -> void:
	paint(func(on: CanvasItem) -> void:
		on.draw_rect(track, Color(0.02, 0.017, 0.014, 0.85))
		on.draw_rect(Rect2(track.position + Vector2(0, track.size.y * from), Vector2(track.size.x, track.size.y * minf(share, 1.0))), Color("a87f42")))


## A bar that is filled so far.
func meter(r: Rect2, share: float, c: Color) -> void:
	paint(func(on: CanvasItem) -> void:
		on.draw_rect(r.grow(0.7), Color("5c4526"))
		on.draw_rect(r, Color("0c0a08"))
		on.draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(share, 0.0, 1.0), r.size.y)), c))


## A key's little iron plate, or a mouse, at `at` (its top left); returns its width. Painted on the layer `on`, or on this page's own.
func cap(key: String, at: Vector2) -> float:
	paint(func(on: CanvasItem) -> void: cap_on(on, key, at))
	return cap_width(key)


static func cap_width(key: String) -> float:
	return 11.0 if key in ["LMB", "RMB", "WHEEL", "Wheel"] else maxf(wide(key, 11) + 8.0, 13.0)


static func cap_on(on: CanvasItem, key: String, at: Vector2) -> void:
	if key in ["LMB", "RMB", "WHEEL", "Wheel"]:
		MenuArt.icon(on, key.to_lower(), Rect2(at + Vector2(-1.5, -1), Vector2(14, 14)))
		return
	var w := cap_width(key)
	HudArt.plaque(on, Rect2(at, Vector2(w, 12)))
	write(on, key, at + Vector2((w - wide(key, 11)) / 2.0, 9.3), LIT, 11)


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
