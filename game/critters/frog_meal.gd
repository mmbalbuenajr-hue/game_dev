class_name FrogMeal
extends Node2D
## A fly buzzes up to a resting frog, and the frog's tongue gets it. Child of the frog (Critter).

const FLY := Color("141210")
const WING := Color(0.75, 0.78, 0.8, 0.7)
const TONGUE := Color("c4606a")

var side: float = 1.0 ## the way the frog looks: 1 right, -1 left
var caught: bool = false

var _t: float = 0.0
var _wait: float = 1.6
var _fly := Vector2.ZERO


func _process(delta: float) -> void:
	_t += delta
	var k := clampf(_t / _wait, 0.0, 1.0)
	if _t < _wait: # circling closer
		_fly = Vector2(side * lerpf(28.0, 11.0, k) + sin(_t * 13.0) * 3.0, lerpf(-18.0, -6.0, k) + cos(_t * 17.0) * 2.5)
	elif not caught and _t > _wait + 0.07:
		caught = true
	if _t > _wait + 0.24:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var mouth := Vector2(side * 3.0, -3.0)
	var lick := _t - _wait
	if lick > 0.0: # out in 0.07 s, back in 0.12
		var reach := clampf(lick / 0.07, 0.0, 1.0) if lick < 0.09 else clampf(1.0 - (lick - 0.09) / 0.12, 0.0, 1.0)
		var tip := mouth.lerp(_fly, reach)
		for i in 9:
			draw_rect(Rect2(mouth.lerp(tip, i / 8.0).round(), Vector2(1, 1)), TONGUE)
		draw_rect(Rect2(tip.round(), Vector2(2, 2)), TONGUE.lightened(0.2))
		if caught:
			draw_rect(Rect2(tip.round(), Vector2(1, 1)), FLY)
			return
	if not caught:
		draw_rect(Rect2(_fly.round(), Vector2(2, 1)), FLY)
		draw_rect(Rect2(_fly.round() + Vector2(0, -1 if int(_t * 30.0) % 2 == 0 else 1), Vector2(2, 1)), WING)
