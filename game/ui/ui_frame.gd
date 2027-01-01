class_name UiFrame
extends RefCounted
## Shared drawing for the dark medieval panels (world map, workbench): a slate panel with a bevel
## and cream corner brackets, the green cloth banner with a title, and pixel-font text.

const RIBBON := preload("res://assets/art/ui/settings/ribbon.png")
const FONT := preload("res://assets/fonts/silkscreen.woff2")
const FONT_SIZE := 8
const PANEL := Color("182029")
const PANEL_LIT := Color("242e3a")
const PANEL_DARK := Color("10151b")
const INK := Color("0c1014")
const CREAM := Color("caa982")
const CREAM_LIT := Color("efdcb6")
const DIM := Color("6f6455")
## How the market and the board game's screens stand (the menu's old measures)
const TAB := preload("res://assets/art/ui/settings/tab.png")
const TAB_ON := preload("res://assets/art/ui/settings/tab_on.png")
const WIDE_RIBBON := preload("res://assets/art/ui/settings/ribbon_wide.png")
const TAB_AT := Vector2(14, 48)
const TAB_STEP := 17.5
const FRAME := Rect2(162, 26, 464, 272)
const HINT := Rect2(14, 322, 612, 20)


static func panel(ci: CanvasItem, r: Rect2) -> void:
	ci.draw_rect(r, PANEL)
	ci.draw_rect(r, INK, false, 1.0)
	ci.draw_rect(Rect2(r.position + Vector2(1, 1), Vector2(r.size.x - 2, 1)), PANEL_LIT)
	ci.draw_rect(Rect2(r.position + Vector2(1, 1), Vector2(1, r.size.y - 2)), PANEL_LIT)
	ci.draw_rect(Rect2(r.position + Vector2(1, r.size.y - 2), Vector2(r.size.x - 2, 1)), PANEL_DARK)
	ci.draw_rect(Rect2(r.position + Vector2(r.size.x - 2, 1), Vector2(1, r.size.y - 2)), PANEL_DARK)
	for corner: Vector2 in [r.position, Vector2(r.end.x, r.position.y), Vector2(r.position.x, r.end.y), r.end]:
		var dx := 1.0 if corner.x == r.position.x else -1.0
		var dy := 1.0 if corner.y == r.position.y else -1.0
		var o := corner + Vector2(3 * dx, 3 * dy) - Vector2(1 if dx < 0 else 0, 1 if dy < 0 else 0)
		ci.draw_rect(Rect2(o, Vector2(10 * dx, 1)).abs(), CREAM)
		ci.draw_rect(Rect2(o, Vector2(1, 10 * dy)).abs(), CREAM)
		ci.draw_rect(Rect2(o + Vector2(3 * dx, 3 * dy), Vector2(1, 1)), CREAM)


## The green banner centred on the panel's top edge, with a title.
static func banner(ci: CanvasItem, r: Rect2, title: String) -> void:
	var at := Vector2(r.position.x + (r.size.x - RIBBON.get_width()) / 2.0, r.position.y - 7).floor()
	ci.draw_texture(RIBBON, at)
	text_centered(ci, title, Vector2(at.x + RIBBON.get_width() / 2.0, at.y + 11), INK, false)


## The gilded frame: near-black, a double gold line, a square knot on each corner.
static func gilded(ci: CanvasItem, r: Rect2) -> void:
	ci.draw_rect(r, Color(0.035, 0.04, 0.05, 0.95))
	ci.draw_rect(r, INK, false, 1.0)
	ci.draw_rect(r.grow(-1), Color("b08d4e"), false, 1.0)
	ci.draw_rect(r.grow(-2), Color("5c4526"), false, 1.0)
	ci.draw_rect(r.grow(-5), Color("5c4526"), false, 1.0)
	for corner: Vector2 in [r.position, Vector2(r.end.x, r.position.y), Vector2(r.position.x, r.end.y), r.end]:
		var c := corner + Vector2(3 if corner.x == r.position.x else -4, 3 if corner.y == r.position.y else -4)
		ci.draw_rect(Rect2(c - Vector2(5, 5), Vector2(11, 11)), INK)
		ci.draw_rect(Rect2(c - Vector2(4, 4), Vector2(9, 9)), Color("d9b566"), false, 1.0)
		ci.draw_rect(Rect2(c - Vector2(2, 2), Vector2(5, 5)), Color("8a6a38"))
		ci.draw_rect(Rect2(c - Vector2(1, 1), Vector2(3, 3)), Color("f3dfae"))
	for side: float in [r.position.x + 1.0, r.end.x - 2.0]: # a diamond half way down each side
		var m := Vector2(side, r.get_center().y).floor()
		for d in 4:
			ci.draw_rect(Rect2(m + Vector2(-d, -3 + d), Vector2(2 * d + 1, 1)), Color("d9b566"))
			ci.draw_rect(Rect2(m + Vector2(-d, 3 - d), Vector2(2 * d + 1, 1)), Color("b08d4e"))


static func text(ci: CanvasItem, t: String, at: Vector2, colour: Color, shadow: bool = true) -> void:
	if shadow:
		ci.draw_string(FONT, at.floor() + Vector2(1, 1), t, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, Color(0, 0, 0, 0.6))
	ci.draw_string(FONT, at.floor(), t, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, colour)


static func text_centered(ci: CanvasItem, t: String, center: Vector2, colour: Color, shadow: bool = true) -> void:
	text(ci, t, Vector2(center.x - width(t) / 2.0, center.y), colour, shadow)


static func width(t: String) -> float:
	return FONT.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
