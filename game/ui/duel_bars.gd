class_name DuelBars
extends Control
## The duel on the screen (KnightDuels): both hunters' names and health at the top, the count before it, a word when he is out of the ring, and how it ended.

const FONT := preload("res://assets/fonts/grenze_gotisch.woff2")
const WIDE := 118.0

var _shown: Array[float] = [1.0, 1.0]
var _was: bool = false


func _ready() -> void:
	name = "DuelBars"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR


func _process(delta: float) -> void:
	var d := KnightDuels.now
	var on := d != null and d.phase != KnightDuels.Phase.NONE
	if on or _was:
		queue_redraw()
	_was = on
	if not on:
		_shown = [1.0, 1.0]
		return
	var has := _health(d)
	for i in 2:
		_shown[i] = move_toward(_shown[i], has[i], delta * 0.45) if has[i] < _shown[i] else has[i]


func _health(d: KnightDuels) -> Array[float]:
	var p := d._me()
	var b := d.rival()
	return [p.health / p.max_health if p else 0.0, b.health_share if b else 0.0]


func _mid(text: String, y: float, big: int, c: Color, out: int = 4) -> void:
	var w := FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x
	var at := Vector2(roundf((get_viewport_rect().size.x - w) / 2.0), y)
	draw_string_outline(FONT, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, big, out, Color(0.04, 0.03, 0.03, c.a))
	draw_string(FONT, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, big, c)


func _draw() -> void:
	var d := KnightDuels.now
	if d == null or d.phase == KnightDuels.Phase.NONE:
		return
	var wide := get_viewport_rect().size.x
	if d.phase == KnightDuels.Phase.OVER:
		var a := clampf(minf(d.time * 4.0, (4.0 - d.time) * 1.5), 0.0, 1.0)
		_mid(d.said, 92.0, 30, Color(Color("f0cf7a") if d.won else Color("d8c8ac"), a), 6)
		if d.score.has(d.peer):
			var s: Array = d.score[d.peer]
			_mid("You %d   %s %d" % [s[0], d.name_of(d.peer), s[1]], 110.0, 14, Color(0.85, 0.77, 0.62, a))
		return
	var has := _health(d)
	for i in 2:
		var x := roundf(wide / 2.0) + (-WIDE - 14.0 if i == 0 else 14.0)
		var y := 24.0
		var text := d.name_of(multiplayer.get_unique_id() if i == 0 else d.peer)
		var c := d._color(multiplayer.get_unique_id() if i == 0 else d.peer).lightened(0.15)
		var w := FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		var tx := x if i == 0 else x + WIDE - w
		draw_string_outline(FONT, Vector2(tx, y - 5), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 4, Color("0a0908"))
		draw_string(FONT, Vector2(tx, y - 5), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, c)
		draw_rect(Rect2(x - 2, y - 2, WIDE + 4, 11), Color("0a0908"))
		draw_rect(Rect2(x - 1.5, y - 1.5, WIDE + 3, 10), Color("6e5a34"), false, 1.0)
		draw_rect(Rect2(x, y, WIDE, 7), Color("1a0e0c"))
		for part: Array in [[_shown[i], Color("e8b088"), 0.0, 7.0], [has[i], Color("8e1f1a"), 0.0, 7.0], [has[i], Color("c8483a"), 0.0, 2.0]]:
			var long := roundf(WIDE * clampf(part[0], 0.0, 1.0))
			draw_rect(Rect2(x if i == 0 else x + WIDE - long, y + part[2], long, part[3]), part[1])
	_swords(Vector2(roundf(wide / 2.0), 27.0))
	if d.phase == KnightDuels.Phase.COUNT:
		var n := ceili(KnightDuels.COUNT - d.time)
		var k := fmod(d.time, 1.0)
		_mid(str(n), 120.0, int(lerpf(64.0, 44.0, minf(k * 4.0, 1.0))), Color(0.95, 0.85, 0.6, 1.0 - k * k * 0.7), 8)
	elif d.time < 0.9:
		_mid("Fight!", 120.0, 52, Color(0.96, 0.72, 0.42, 1.0 - smoothstep(0.5, 0.9, d.time)), 8)
	elif d.out_left < KnightDuels.OUTSIDE - 0.2 and d._me().global_position.distance_to(d.mid) > KnightDuels.RING:
		_mid("Back into the ring!  %d" % ceili(d.out_left), 72.0, 22, Color("e8906a"), 5)


## Two crossed blades between the bars.
func _swords(at: Vector2) -> void:
	for way: float in [-1.0, 1.0]:
		var tip := at + Vector2(6.0 * way, -7.0)
		var end := at + Vector2(-5.0 * way, 5.0)
		draw_line(end, tip, Color("0a0908"), 4.0)
		draw_line(end, tip, Color("cfd3d8"), 1.6)
		draw_line(end + Vector2(-1.8, -2.6 * 1.0) * Vector2(way, 1), end + Vector2(2.6, 1.6) * Vector2(way, 1), Color("c89a4a"), 1.6)
