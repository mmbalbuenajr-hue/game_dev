class_name AudioPage
extends MenuPage
## Music and sound volumes (GameSettings), 0-100 in ten steps.

## [label, audio bus, what it is]
const ROWS := [["MUSIC", &"Music", "The forest's music, by day and by night."],
	["SOUNDS", &"SFX", "Footsteps, blades, beasts, rain and fire."],
	["VOICES", &"Voices", "How the people of the town talk."]]
const ROW_H := 26.0
const TOP := 34.0
const TRACK_W := 130.0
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
	return "AUDIO"


func icon() -> String:
	return "audio"


func hint() -> String:
	return ROWS[selected][2]


func keys() -> Array:
	return [["W", ""], ["S", "CHOOSE"], ["A", ""], ["D", "ADJUST"]]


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
			_voice.stream = bank.sound(["ba", "lo", "mi", "da"].pick_random())
			_voice.play()


func _track(row: int) -> Rect2:
	return Rect2(size.x - TRACK_W - 60.0, TOP + row * ROW_H + 12.0, TRACK_W, 2.0)


func _draw() -> void:
	_rows.clear()
	heading("VOLUME", Vector2(16, 20), size.x - 32)
	for i in ROWS.size():
		var r := Rect2(16, TOP + i * ROW_H, size.x - 32, ROW_H - 2)
		add_row(r)
		var on := i == selected
		if on:
			lit_bar(r)
		else:
			dashes(Vector2(r.position.x, r.end.y), r.size.x)
		text(ROWS[i][0], r.position + Vector2(10, 15), LIT if on else CREAM)
		_draw_slider(_track(i), GameSettings.volume(ROWS[i][1]), on)


## A groove filled up to the handle, a tick for each step, the value at its end.
func _draw_slider(track: Rect2, steps: int, on: bool) -> void:
	var x := track.position.x
	var y := track.position.y
	var knob := roundf(x + float(steps) / GameSettings.VOLUME_STEPS * track.size.x)
	draw_rect(track.grow(1), UiFrame.INK)
	draw_rect(track, Color("4b4f55"))
	draw_rect(Rect2(x, y, knob - x, 2), LIT if on else CREAM)
	for s in GameSettings.VOLUME_STEPS + 1:
		draw_rect(Rect2(roundf(x + float(s) / GameSettings.VOLUME_STEPS * track.size.x), y + 5, 1, 1), DIM)
	draw_texture(art("knob"), Vector2(knob - 4, y - 3))
	text_right("OFF" if steps == 0 else str(steps * 10), Vector2(x + track.size.x + 42, y + 4), LIT if on else CREAM)
