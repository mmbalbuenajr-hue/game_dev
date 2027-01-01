class_name DisplayPage
extends MenuPage
## How the game stands on the screen (ScreenMode), what it shows: how much work the picture is (Graphics: Low, Medium, High, or each part by itself), how many pictures a second (FrameRate), the
## number that says so, the white edges when he is worn out; at the bottom the graphics chip the game is drawn with.

const TOP := 23.0
const TALL := 219.0 ## all the rows together
const WIDE := 52.0 ## a choice's button

var selected: int = 0
var _stands: int = -1 ## the window as last drawn: it changes a moment after it is asked to, and by Esc or F11


func _process(_delta: float) -> void:
	if is_visible_in_tree() and _stands != ScreenMode.now():
		_stands = ScreenMode.now()
		queue_redraw()


func title() -> String:
	return "Display"


func icon() -> String:
	return "display"


func hint() -> String:
	var row := _all()[selected]
	if row == &"mode":
		return "The game in a window, or over the whole screen. F11 switches." if ScreenMode.can_fill() else "This page doesn't allow full screen. Press F11: then your browser fills the screen."
	if row == &"size":
		return "How large the window is." if ScreenMode.now() == 0 else "How large the window is, when you go back to it."
	if row == &"vsync":
		return "On: a calm picture. Off: a little quicker, but it may tear."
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
	var out: Array[StringName] = [&"mode"]
	if not ScreenMode.is_web(): # (in the browser the window is the browser's)
		out.append_array([&"size", &"vsync"] as Array[StringName])
	out.append_array([&"level", &"rate"] as Array[StringName])
	out.append_array(Graphics.PARTS.keys())
	out.append_array([&"number", &"tired"] as Array[StringName])
	return out


static func _name_of(row: StringName) -> String:
	return {&"mode": "Screen", &"size": "Window size", &"vsync": "V-Sync", &"level": "Graphics", &"rate": "FPS", &"number": "Show the FPS", &"tired": "Tired edges"}.get(row, Graphics.PARTS.get(row, {}).get("name", ""))


static func _choices(row: StringName) -> Array:
	match row:
		&"mode":
			return ScreenMode.names()
		&"size":
			return ScreenMode.sizes().map(func(s: Vector2i) -> String: return "%d x %d" % [s.x, s.y])
		&"level":
			return ["Low", "Medium", "High"]
		&"rate":
			return FrameRate.CHOICES.map(func(n: int) -> String: return str(n))
		&"number", &"tired", &"vsync":
			return ["Off", "On"]
	return Graphics.PARTS[row]["choices"]


## Which choice is taken (one past the last: his own mix).
static func _taken(row: StringName) -> int:
	match row:
		&"mode":
			return ScreenMode.now()
		&"size":
			return ScreenMode.size_index()
		&"vsync":
			return int(ScreenMode.waits())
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
		&"mode":
			ScreenMode.set_to(n)
		&"size":
			ScreenMode.set_size(n)
		&"vsync":
			ScreenMode.set_waits(n == 1)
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
	var step := minf(TALL / _all().size(), 20.5)
	return Rect2(16, TOP + i * step, 424, step - 1.5)


## Where a row's n-th choice stands.
func _choice(i: int, n: int) -> Rect2:
	var r := _row(i)
	return Rect2(r.end.x - 8.0 - (_choices(_all()[i]).size() - n) * (WIDE + 3.0), r.position.y + 1.2, WIDE, r.size.y - 2.4)


func _draw() -> void:
	_rows.clear()
	heading("Picture", Vector2(16, 15), size.x - 32)
	var all := _all()
	for i in all.size():
		var r := _row(i)
		add_row(r)
		var on := i == selected
		if on:
			lit_bar(r)
		dashes(Vector2(r.position.x, r.end.y + 1), r.size.x)
		text(_name_of(all[i]), Vector2(r.position.x + 12, r.get_center().y + 4.5), LIT if on else CREAM, 13)
		var choices := _choices(all[i])
		for n in choices.size():
			button(_choice(i, n), choices[n], n == _taken(all[i]), all[i] != &"mode" or n == 0 or ScreenMode.can_fill())
		if all[i] == &"level" and _taken(all[i]) == Graphics.Level.OWN:
			text_right("My own", Vector2(_choice(i, 0).position.x - 8, r.get_center().y + 4.5), GOLD)
	var chip := Graphics.short_chip(Graphics.chip())
	if Graphics.is_software(Graphics.chip()):
		text("No graphics card in use! Turn on hardware acceleration in your browser.", Vector2(28, size.y - 3), Color("e08a5a"))
	elif chip != "":
		text(cut("Drawn by: " + chip, size.x - 60), Vector2(28, size.y - 3), DIM)
