class_name GlintFx
extends Node2D
## A four-point pixel star that flares and shrinks over `life` seconds (light catching a raised
## shield or blade). Frees itself.

const CORE := Color("fffbe8")
const RAY := Color("ffd65c")

var life: float = 0.5
var _t: float = 0.0


func _ready() -> void:
	z_index = 6
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _process(delta: float) -> void:
	_t += delta
	if _t >= life:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var k := _t / life
	var size := int(round(5.0 * sin(clampf(k, 0.0, 1.0) * PI))) # grows then shrinks
	if size <= 0:
		return
	var a := 1.0 - k * 0.5
	draw_rect(Rect2(-1, -1, 3, 3), Color(CORE, a))
	for i in range(2, size + 2):
		var c := Color(RAY, a * (1.0 - float(i) / (size + 2)))
		draw_rect(Rect2(i, 0, 1, 1), c)
		draw_rect(Rect2(-i, 0, 1, 1), c)
		draw_rect(Rect2(0, i, 1, 1), c)
		draw_rect(Rect2(0, -i, 1, 1), c)
	if size >= 3:
		var d := Color(RAY, a * 0.5)
		for p: Vector2 in [Vector2(2, 2), Vector2(-2, 2), Vector2(2, -2), Vector2(-2, -2)]:
			draw_rect(Rect2(p, Vector2.ONE), d)
