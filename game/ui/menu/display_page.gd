class_name DisplayPage
extends MenuPage
## What the screen shows (GameSettings): how many pictures a second (FrameRate), the number that says so, the white edges when he is worn out.

const ROW := Rect2(16, 34, 424, 24)
const STEP := 28.0
const HINTS: Array[String] = ["60 suits most screens. 30 is easier for an old PC. 120 needs a 120 Hz screen.", "A small number at the top shows the FPS you really get.",
	"White closes in round the screen when your stamina runs out."]

var selected: int = 0


func title() -> String:
	return "DISPLAY"


func icon() -> String:
	return "display"


func hint() -> String:
	return HINTS[selected]


func keys() -> Array:
	return [["W", ""], ["S", "CHOOSE"], ["A", ""], ["D", "CHANGE"]]


func opened() -> void:
	selected = 0


func act(what: StringName) -> bool:
	match what:
		&"up", &"down":
			selected = posmod(selected + (1 if what == &"down" else -1), HINTS.size())
		&"left", &"right", &"accept":
			_change(-1 if what == &"left" else 1, what == &"accept")
		_:
			return false
	queue_redraw()
	return true


func _change(way: int, round_: bool) -> void:
	match selected:
		0:
			var i := FrameRate.CHOICES.find(FrameRate.now()) + way
			FrameRate.set_to(FrameRate.CHOICES[posmod(i, FrameRate.CHOICES.size()) if round_ else clampi(i, 0, FrameRate.CHOICES.size() - 1)])
		1:
			GameSettings.set_shows_rate(not GameSettings.shows_rate())
		2:
			GameSettings.set_tired_vignette(not GameSettings.tired_vignette())


func hover_row(i: int) -> void:
	selected = i


func click_row(i: int, at: Vector2) -> void:
	selected = i
	if i == 0:
		for n in FrameRate.CHOICES.size():
			if _choice(n).grow(3.0).has_point(at):
				FrameRate.set_to(FrameRate.CHOICES[n])
		queue_redraw()
		return
	act(&"accept")


func _row(i: int) -> Rect2:
	return Rect2(ROW.position + Vector2(0, i * STEP), ROW.size)


## Where one of the three numbers stands.
func _choice(n: int) -> Rect2:
	return Rect2(_row(0).end.x - 12.0 - (FrameRate.CHOICES.size() - n) * 44.0, _row(0).position.y + 4.0, 40.0, 16.0)


func _draw() -> void:
	_rows.clear()
	heading("PICTURE", Vector2(16, 20), size.x - 32)
	for i in HINTS.size():
		var r := _row(i)
		add_row(r)
		if i == selected:
			lit_bar(r)
		text(["FPS", "SHOW FPS", "TIRED EDGES"][i], r.position + Vector2(10, 15), LIT if i == selected else UiFrame.CREAM)
		if i > 0:
			text_right("ON" if (GameSettings.shows_rate() if i == 1 else GameSettings.tired_vignette()) else "OFF", Vector2(r.end.x - 12, r.position.y + 15), LIT if i == selected else UiFrame.CREAM)
	for n in FrameRate.CHOICES.size():
		var c := _choice(n)
		var on := FrameRate.CHOICES[n] == FrameRate.now()
		draw_rect(c, Color("2a2118") if on else Color("14110d"))
		draw_rect(c, Color("c9a45c") if on else Color("4a4238"), false, 1.0)
		text_right(str(FrameRate.CHOICES[n]), Vector2(c.end.x - (11.0 if n == 2 else 14.0), c.position.y + 11), LIT if on else DIM)
