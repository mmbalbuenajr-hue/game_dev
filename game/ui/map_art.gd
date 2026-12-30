class_name MapArt
extends RefCounted
## The painted signs of both maps (assets/art/ui/hud/map/pins.png, tools/make_map_paintings.py): little shields whose point stands on the place,
## and the arrow, the X and the compass rose. Draw them where the filter is smooth (RoundButton.painted).

const SHEET := preload("res://assets/art/ui/hud/map/pins.png")
const FRAME := preload("res://assets/art/ui/hud/map/frame.png")
const CELL := 80.0
## In the sheet's order; the trades have the names of their houses in TownPlan.BUILDINGS.
const PINS: Array[StringName] = [&"fire", &"well", &"bench", &"kiln", &"boat", &"shrine",
	&"horse", &"griffin", &"den", &"graves", &"tent", &"smithy",
	&"wat", &"perrin", &"hob", &"farm", &"granary", &"lodge",
	&"apothecary", &"tam", &"tavern", &"trading", &"lucan", &"edmund",
	&"garrick", &"edith", &"oswin", &"isolde", &"hodge", &"home",
	&"treasure", &"arrow", &"rose", &"king", &"gate", &"key"]
const POINT := Vector2(0.5, 0.9) ## where in its cell a shield's point is


## A sign standing on `at`, `big` px high (with the room round it).
static func pin(on: CanvasItem, name: StringName, at: Vector2, big: float, tint: Color = Color.WHITE) -> void:
	var i := PINS.find(name)
	if i < 0:
		return
	if i < 30: # its shadow on the map
		on.draw_set_transform(at, 0.0, Vector2(1.0, 0.45))
		on.draw_circle(Vector2.ZERO, big * 0.16, Color(0.03, 0.02, 0.01, 0.55))
		on.draw_set_transform(Vector2.ZERO)
	var from := POINT if i < 30 else Vector2(0.5, 0.5)
	on.draw_texture_rect_region(SHEET, Rect2(at - from * big, Vector2(big, big)), _cell(i), tint)


## A hunter: an arrowhead of bone along `dir`, in his colour.
static func arrow(on: CanvasItem, at: Vector2, dir: Vector2, big: float, tint: Color = Color.WHITE) -> void:
	on.draw_circle(at, big * 0.3, Color(0.03, 0.02, 0.01, 0.4))
	on.draw_set_transform(at, dir.angle() + PI / 2.0)
	on.draw_texture_rect_region(SHEET, Rect2(-Vector2(big, big) / 2.0, Vector2(big, big)), _cell(31), tint)
	on.draw_set_transform(Vector2.ZERO)


static func _cell(i: int) -> Rect2:
	return Rect2(Vector2(i % 6, i / 6) * CELL, Vector2(CELL, CELL))
