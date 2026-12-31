class_name CoopHud
extends Control
## Co-op's bit of the screen (made by Coop): the other players' names and health under the clock, and short
## notices ("ANNA JOINED"). Hidden behind the menu, empty in a solo game.

const NOTICE_TIME := 4.0

var _notices: Array = [] # [text, seconds left]


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	Coop.me.notice.connect(func(text: String) -> void: _notices.append([text, NOTICE_TIME]))


func _process(delta: float) -> void:
	for n: Array in _notices:
		n[1] -= delta
	_notices = _notices.filter(func(n: Array) -> bool: return n[1] > 0.0)
	queue_redraw()


func _draw() -> void:
	if Coop.busy:
		return
	var y := 74.0
	if Coop.active():
		for who: Array in Coop.me.others():
			var r := Rect2(6, y, 92, 17)
			draw_rect(r, Color(0.04, 0.035, 0.03, 0.72))
			draw_rect(Rect2(r.position, Vector2(2, r.size.y)), who[1])
			UiFrame.text(self, who[0], r.position + Vector2(7, 9), who[1])
			draw_rect(Rect2(r.position + Vector2(7, 11), Vector2(80, 3)), Color("241a16"))
			draw_rect(Rect2(r.position + Vector2(7, 11), Vector2(roundf(80.0 * float(who[2])), 3)), Color("b8332a"))
			y += 20.0
	var ny := 64.0
	var wide := roundf(get_viewport_rect().size.x) # (its own size is nothing: it hangs on a layer)
	for n: Array in _notices:
		var a := clampf(float(n[1]), 0.0, 1.0)
		var w := UiFrame.width(n[0]) + 16.0
		draw_rect(Rect2((wide - w) / 2.0, ny - 10, w, 14), Color(0.04, 0.035, 0.03, 0.75 * a))
		UiFrame.text_centered(self, n[0], Vector2(wide / 2.0, ny), Color(UiFrame.CREAM_LIT, a), false)
		ny += 17.0
