class_name WeaponTrail
extends Node2D
## A short-lived smear behind a swung weapon: the player feeds it the weapon's two ends each frame
## while an attack's trail window is open (AttackData.trail_frames), and it draws the swept band
## between recent samples, fading with age, brightest at the edge that leads (the blade's tip / the
## shield's rim). Positions are world pixels, rounded, so the band's corners stay on the pixel grid.
## One per player, living in the world (not under him, so it stays where it was swept).

const LIFE := 0.13 # seconds a sample stays visible
const MAX_SAMPLES := 40
const ARC_STEP := 0.2 # radians between the samples of a rounded swing

var color: Color = Color(0.92, 0.96, 1.0)
var _hand := Vector2.ZERO # where the hand was at the last sample
var _samples: Array = [] # {"a": Vector2 (inner end), "b": Vector2 (outer end), "t": float}
var _time: float = 0.0
var life: float = LIFE


func _ready() -> void:
	top_level = true
	global_position = Vector2.ZERO
	z_index = 3
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


## Adds the weapon's current inner and outer ends (world), lingering `seconds`. With `around` (the hand),
## the way from the last sample is filled in as an arc about it: the clip jumps far between two frames.
func feed(inner: Vector2, outer: Vector2, tint: Color, seconds: float = LIFE, around: Vector2 = Vector2.INF) -> void:
	color = tint
	life = seconds
	if around != Vector2.INF and not _samples.is_empty() and _time - float(_samples[-1]["t"]) < 0.2:
		var from := (_samples[-1]["b"] as Vector2) - _hand
		var to := outer - around
		var turn := from.angle_to(to)
		var steps := int(absf(turn) / ARC_STEP)
		var share := inner.distance_to(around) / maxf(outer.distance_to(around), 1.0)
		for i in range(1, steps + 1):
			var k := float(i) / (steps + 1)
			var arm := Vector2.from_angle(from.angle() + turn * k) * lerpf(from.length(), to.length(), k)
			var hand := _hand.lerp(around, k)
			_samples.append({"a": (hand + arm * share).round(), "b": (hand + arm).round(), "t": _time - 0.02 * (1.0 - k)})
	if around != Vector2.INF:
		_hand = around
	var s := {"a": inner.round(), "b": outer.round(), "t": _time}
	if not _samples.is_empty():
		var last: Dictionary = _samples[_samples.size() - 1]
		if (last["b"] as Vector2).distance_squared_to(s["b"]) < 1.0:
			return # hasn't moved: no smear
	_samples.append(s)
	while _samples.size() > MAX_SAMPLES:
		_samples.pop_front()


func clear() -> void:
	_samples.clear()
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	while not _samples.is_empty() and _time - float(_samples[0]["t"]) > life:
		_samples.pop_front()
	queue_redraw()


func _draw() -> void:
	if _samples.size() < 2:
		return
	for i in range(1, _samples.size()):
		var s0: Dictionary = _samples[i - 1]
		var s1: Dictionary = _samples[i]
		var k := 1.0 - clampf((_time - float(s1["t"])) / life, 0.0, 1.0) # 1 = newest
		if k <= 0.0:
			continue
		# The band: from the inner ends to the outer ends, see-through, its outer edge bright.
		var quad := PackedVector2Array([s0["a"], s0["b"], s1["b"], s1["a"]])
		var body := Color(color, 0.42 * k)
		# A primitive, not a polygon: a band that crosses itself can't be triangulated.
		draw_primitive(quad, PackedColorArray([body, body, body, body]), PackedVector2Array())
		var edge := Color(color.lerp(Color.WHITE, 0.5), 0.85 * k)
		_pixel_line(s0["b"], s1["b"], edge)
		if k > 0.6: # a second bright row just inside the edge on the newest part
			_pixel_line((s0["b"] as Vector2).lerp(s0["a"], 0.15), (s1["b"] as Vector2).lerp(s1["a"], 0.15),
				Color(color, 0.5 * k))


func _pixel_line(a: Vector2, b: Vector2, c: Color) -> void:
	var n := int(maxf(absf(b.x - a.x), absf(b.y - a.y)))
	for i in n + 1:
		draw_rect(Rect2(a.lerp(b, float(i) / maxf(n, 1)).round(), Vector2.ONE), c)
