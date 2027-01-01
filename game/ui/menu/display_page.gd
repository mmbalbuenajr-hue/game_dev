class_name DisplayPage
extends MenuPage
## What the screen shows (GameSettings): how many pictures a second (FrameRate), the number that says so, the white edges when he is worn out.

const ROW := Rect2(16, 32, 424, 30)
const STEP := 34.0
const HINTS: Array[String] = ["60 suits most screens. 30 is easier for an old PC. 120 needs a 120 Hz screen.", "A small number at the top shows the FPS you really get.",
	"White closes in round the screen when your stamina runs out."]

var selected: int = 0


func title() -> String:
	return "Display"


func icon() -> String:
	return "display"


func hint() -> String:
	return HINTS[selected]


func keys() -> Array:
	return [["W", ""], ["S", "Choose"], ["A", ""], ["D", "Change"]]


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
	return Rect2(_row(0).end.x - 12.0 - (FrameRate.CHOICES.size() - n) * 50.0, _row(0).position.y + 6.0, 46.0, 18.0)


func _draw() -> void:
	_rows.clear()
	heading("Picture", Vector2(16, 20), size.x - 32)
	for i in HINTS.size():
		var r := _row(i)
		add_row(r)
		var on := i == selected
		if on:
			lit_bar(r)
		dashes(Vector2(r.position.x, r.end.y + 2), r.size.x)
		text(["Pictures a second (FPS)", "Show the FPS", "Tired edges"][i], r.position + Vector2(12, 20), LIT if on else CREAM, 15)
		if i > 0: # a lamp, lit or dark
			var lit := GameSettings.shows_rate() if i == 1 else GameSettings.tired_vignette()
			paint(func(layer: CanvasItem) -> void: MenuArt.small(layer, "lamp_lit" if lit else "lamp", Vector2(r.end.x - 20, r.get_center().y), 17.0))
			text_right("On" if lit else "Off", Vector2(r.end.x - 36, r.position.y + 20), (LIT if on else CREAM) if lit else DIM, 15)
	for n in FrameRate.CHOICES.size():
		button(_choice(n), str(FrameRate.CHOICES[n]), FrameRate.CHOICES[n] == FrameRate.now())
