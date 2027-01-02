class_name BowString
extends Node2D
## The string of the bow in his hand, and the arrow on it while he draws (SkeletonRig._place_bow says where). One before him, one behind him; only one is seen.

const STRING := Color("e9e2cf")

var _a := Vector2.ZERO
var _b := Vector2.ZERO
var _hand := Vector2.ZERO
var _pull: float = 0.0
var _grip := Vector2.ZERO
var _item: ItemData


func show_it(on: bool, upper: Vector2, lower: Vector2, hand: Vector2, pull: float, grip: Vector2, item: ItemData) -> void:
	visible = on
	if not on:
		return
	_a = upper
	_b = lower
	_hand = hand
	_pull = pull
	_grip = grip
	_item = item
	queue_redraw()


func _draw() -> void:
	var middle := (_a + _b) / 2.0
	var nock := middle.lerp(_hand, _pull)
	_line(_a, nock, STRING)
	_line(nock, _b, STRING)
	if _pull < 0.5:
		return
	var way := (_grip - nock).normalized()
	var long := maxf(_grip.distance_to(nock) + 4.0, 9.0)
	_line(nock, nock + way * long, ShotFx.SHAFT)
	var element := Elements.of_item(_item)
	var head := ShotFx.HEAD if element == &"" else Color.WHITE.lerp(Elements.color(element), 0.55)
	_line(nock + way * long, nock + way * (long + 3.0), head)
	draw_rect(Rect2((nock + way * (long + 1.0) + way.orthogonal()).round(), Vector2.ONE), head.darkened(0.2))
	draw_rect(Rect2((nock + way * (long + 1.0) - way.orthogonal()).round(), Vector2.ONE), head.darkened(0.2))


func _line(a: Vector2, b: Vector2, c: Color) -> void:
	var n := maxi(int(maxf(absf(b.x - a.x), absf(b.y - a.y))), 1)
	for i in n + 1:
		draw_rect(Rect2(a.lerp(b, float(i) / n).round(), Vector2.ONE), c)
