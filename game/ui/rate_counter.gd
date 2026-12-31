class_name RateCounter
extends Control
## The small number at the top that says how many pictures a second there are (the menu's Display page: GameSettings.shows_rate). Off at first.

var _t: float = 0.0
var _frames: int = 0
var _said: String = ""
var _slow: bool = false


func _init() -> void:
	name = "RateCounter"
	mouse_filter = MOUSE_FILTER_IGNORE
	process_mode = PROCESS_MODE_ALWAYS
	set_anchors_preset(PRESET_CENTER_TOP)
	size = Vector2(60, 12)
	position = Vector2(-30, 2)


func _process(delta: float) -> void:
	visible = GameSettings.shows_rate()
	if not visible:
		return
	_t += delta
	_frames += 1
	if _t >= 0.5:
		var rate := roundi(_frames / _t)
		_said = str(rate)
		_slow = rate < mini(FrameRate.now(), 60) - 6
		_t = 0.0
		_frames = 0
		queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(18, 0, 24, 11), Color(0.04, 0.035, 0.03, 0.6))
	UiFrame.text(self, _said, Vector2(30.0 - _said.length() * 3.0, 8), Color("d08a5a") if _slow else Color("b9a78a"), false)
