class_name AudioPage
extends MenuPage
## Music and sound volumes (GameSettings), 0-100 in ten steps.

## [label, audio bus, what it is]
const ROWS := [["Music", &"Music", "The forest's music, by day and by night."],
	["Sounds", &"SFX", "Footsteps, blades, beasts, rain and fire."],
	["Voices", &"Voices", "How the people of the town talk."]]
const ROW_H := 34.0
const TOP := 32.0
const TRACK_W := 190.0
## A short sound played when the sound volume changes, so it can be heard.
const SAMPLE := "res://assets/audio/sfx/leaves_rustle.tres"

var selected: int = 0
var _dragging: int = -1
var _sample: AudioStreamPlayer
var _voice: AudioStreamPlayer


func _ready() -> void:
	_voice = AudioStreamPlayer.new()
	_voice.bus = &"Voices"
	add_child(_voice)
	if ResourceLoader.exists(SAMPLE):
		_sample = AudioStreamPlayer.new()
		_sample.stream = load(SAMPLE)
		_sample.bus = &"SFX"
		add_child(_sample)


func title() -> String:
	return "Audio"


func icon() -> String:
	return "audio"


func hint() -> String:
	return ROWS[selected][2]


func keys() -> Array:
	return [["W", ""], ["S", "Choose"], ["A", ""], ["D", "Adjust"]]


func opened() -> void:
	selected = 0
	_dragging = -1


func act(what: StringName) -> bool:
	match what:
		&"up", &"down":
			selected = posmod(selected + (1 if what == &"down" else -1), ROWS.size())
		&"left", &"right":
			_set_volume(selected, GameSettings.volume(ROWS[selected][1]) + (1 if what == &"right" else -1))
		_:
			return false
	return true


func hover_row(i: int) -> void:
	if _dragging < 0:
		selected = i


func click_row(i: int, at: Vector2) -> void:
	selected = i
	if at.x >= _track(i).position.x - 8.0:
		_dragging = i
		_drag_to(at.x)


func _gui_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb and mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed:
		_dragging = -1
	if event is InputEventMouseMotion and _dragging >= 0:
		_drag_to((event as InputEventMouseMotion).position.x)
		accept_event()
		return
	super(event)


func _drag_to(x: float) -> void:
	var track := _track(_dragging)
	_set_volume(_dragging, roundi(clampf((x - track.position.x) / track.size.x, 0.0, 1.0) * GameSettings.VOLUME_STEPS))
	queue_redraw()


func _set_volume(row: int, steps: int) -> void:
	var bus: StringName = ROWS[row][1]
	steps = clampi(steps, 0, GameSettings.VOLUME_STEPS)
	if steps == GameSettings.volume(bus):
		return
	GameSettings.set_volume(bus, steps)
	if bus == &"SFX" and _sample and steps > 0:
		_sample.play()
	elif bus == &"Voices" and steps > 0:
		var bank := Gibberish._bank_of([&"hob", &"edith", &"bart", &"lucan", &"barnaby"].pick_random())
		if bank:
			_voice.stream = bank.sound(["0", "3", "5", "8"].pick_random())
			_voice.play()


func _track(row: int) -> Rect2:
	return Rect2(size.x - TRACK_W - 66.0, TOP + row * ROW_H + 11.0, TRACK_W, 8.0)


func _draw() -> void:
	_rows.clear()
	heading("Volume", Vector2(16, 20), size.x - 32)
	for i in ROWS.size():
		var r := Rect2(16, TOP + i * ROW_H, size.x - 32, ROW_H - 4)
		add_row(r)
		var on := i == selected
		if on:
			lit_bar(r)
		dashes(Vector2(r.position.x, r.end.y + 2), r.size.x)
		text(ROWS[i][0], r.position + Vector2(12, 20), LIT if on else CREAM, 15)
		_draw_slider(_track(i), GameSettings.volume(ROWS[i][1]), on)


## An iron channel, molten up to the handle; the value at its end.
func _draw_slider(track: Rect2, steps: int, on_: bool) -> void:
	var share := float(steps) / GameSettings.VOLUME_STEPS
	paint(func(on: CanvasItem) -> void:
		for s in GameSettings.VOLUME_STEPS + 1:
			on.draw_rect(Rect2(track.position.x + track.size.x * s / GameSettings.VOLUME_STEPS - 0.35, track.end.y + 1.5, 0.7, 2.0), Color(GOLD, 0.45))
		MenuArt.long(on, "groove", track.grow_side(SIDE_LEFT, 6).grow_side(SIDE_RIGHT, 6), 30, 30)
		if share > 0.0:
			var t := MenuArt.tex("molten")
			on.draw_texture_rect_region(t, Rect2(track.position + Vector2(0, 2.2), Vector2(track.size.x * share, track.size.y - 4.4)), Rect2(0, 0, t.get_width() * share, t.get_height()), Color.WHITE if on_ else Color(0.8, 0.72, 0.68))
		MenuArt.small(on, "knob", Vector2(track.position.x + track.size.x * share, track.get_center().y), 13.0, Color(1.2, 1.15, 1.05) if on_ else Color.WHITE))
	text_right("Off" if steps == 0 else str(steps * 10), Vector2(track.end.x + 46, track.end.y + 1.5), LIT if on_ else CREAM, 15)
