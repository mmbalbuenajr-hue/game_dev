class_name DisplayPage
extends MenuPage
## What the screen shows: how much work the picture is (Graphics: Low, Medium, High, or each part by itself), how many pictures a second (FrameRate), the
## number that says so, the white edges when he is worn out; at the bottom the graphics chip the game is drawn with.

const ROW := Rect2(16, 26, 424, 19)
const STEP := 20.5
const WIDE := 52.0 ## a choice's button

var selected: int = 0


func title() -> String:
	return "Display"


func icon() -> String:
	return "display"


func hint() -> String:
	var row := _all()[selected]
	if row == &"level":
		return ["For an old or small PC. Much faster, a little less to see.", "For most PCs.", "For a PC made for games. Everything is shown.", "Your own mix. Choose Low, Medium or High to go back."][Graphics.level()]
	if row == &"rate":
		return "FPS: pictures a second. 60 suits most screens. 30 is easier for an old PC. 120 needs a 120 Hz screen."
	if row == &"number":
		return "A small number at the top shows the FPS you really get."
	if row == &"tired":
		return "White closes in round the screen when your stamina runs out."
	return Graphics.PARTS[row]["hint"]


func keys() -> Array:
	return [["W", ""], ["S", "Choose"], ["A", ""], ["D", "Change"]]


func opened() -> void:
	selected = 0


## The rows, top to bottom.
static func _all() -> Array[StringName]:
	var out: Array[StringName] = [&"level", &"rate"]
	out.append_array(Graphics.PARTS.keys())
	out.append_array([&"number", &"tired"] as Array[StringName])
	return out


static func _name_of(row: StringName) -> String:
	return {&"level": "Graphics", &"rate": "FPS", &"number": "Show the FPS", &"tired": "Tired edges"}.get(row, Graphics.PARTS.get(row, {}).get("name", ""))


static func _choices(row: StringName) -> Array:
	match row:
		&"level":
			return ["Low", "Medium", "High"]
		&"rate":
			return FrameRate.CHOICES.map(func(n: int) -> String: return str(n))
		&"number", &"tired":
			return ["Off", "On"]
	return Graphics.PARTS[row]["choices"]


## Which choice is taken (one past the last: his own mix).
static func _taken(row: StringName) -> int:
	match row:
		&"level":
			return Graphics.level()
		&"rate":
			return FrameRate.CHOICES.find(FrameRate.now())
		&"number":
			return int(GameSettings.shows_rate())
		&"tired":
			return int(GameSettings.tired_vignette())
	return Graphics.of(row)


static func _take(row: StringName, n: int) -> void:
	match row:
		&"level":
			Graphics.set_level(n)
		&"rate":
			FrameRate.set_to(FrameRate.CHOICES[n])
		&"number":
			GameSettings.set_shows_rate(n == 1)
		&"tired":
			GameSettings.set_tired_vignette(n == 1)
		_:
			Graphics.set_part(row, n)


func act(what: StringName) -> bool:
	match what:
		&"up", &"down":
			selected = posmod(selected + (1 if what == &"down" else -1), _all().size())
		&"left", &"right", &"accept":
			_change(-1 if what == &"left" else 1, what == &"accept")
		_:
			return false
	queue_redraw()
	return true


func _change(way: int, round_: bool) -> void:
	var row := _all()[selected]
	var n := _choices(row).size()
	_take(row, posmod(_taken(row) + way, n) if round_ else clampi(_taken(row) + way, 0, n - 1))


func hover_row(i: int) -> void:
	selected = i


func click_row(i: int, at: Vector2) -> void:
	selected = i
	var row := _all()[i]
	for n in _choices(row).size():
		if _choice(i, n).grow(2.0).has_point(at):
			_take(row, n)
	queue_redraw()


func _row(i: int) -> Rect2:
	return Rect2(ROW.position + Vector2(0, i * STEP), ROW.size)


## Where a row's n-th choice stands.
func _choice(i: int, n: int) -> Rect2:
	var r := _row(i)
	return Rect2(r.end.x - 8.0 - (_choices(_all()[i]).size() - n) * (WIDE + 3.0), r.position.y + 2.0, WIDE, 15.0)


func _draw() -> void:
	_rows.clear()
	heading("Picture", Vector2(16, 17), size.x - 32)
	var all := _all()
	for i in all.size():
		var r := _row(i)
		add_row(r)
		var on := i == selected
		if on:
			lit_bar(r)
		dashes(Vector2(r.position.x, r.end.y + 1), r.size.x)
		text(_name_of(all[i]), r.position + Vector2(12, 14), LIT if on else CREAM, 13)
		var choices := _choices(all[i])
		for n in choices.size():
			button(_choice(i, n), choices[n], n == _taken(all[i]))
		if all[i] == &"level" and _taken(all[i]) == Graphics.Level.OWN:
			text_right("My own", Vector2(_choice(i, 0).position.x - 8, r.position.y + 14), GOLD)
	var chip := Graphics.short_chip(Graphics.chip())
	if Graphics.is_software(Graphics.chip()):
		text("No graphics card in use! Turn on hardware acceleration in your browser.", Vector2(28, size.y - 3), Color("e08a5a"))
	elif chip != "":
		text(cut("Drawn by: " + chip, size.x - 60), Vector2(28, size.y - 3), DIM)
