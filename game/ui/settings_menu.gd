class_name SettingsMenu
extends Control
## Settings screen (Esc), dark medieval style: a slate panel with filigree corners under a green
## "SETTINGS" banner, with Music and Sounds volume sliders and Resume. The game pauses while it is
## open. Esc first closes any open panel in group esc_closes (the inventory); with none open it
## toggles this screen.
## Keys: W/S or up/down choose a row, A/D or left/right change a volume, F / Enter picks Resume.
## Mouse: drag a slider, click Resume. Volumes are saved (GameSettings).

const PANEL := preload("res://assets/art/ui/settings/panel.png")
const RIBBON := preload("res://assets/art/ui/settings/ribbon.png")
const KNOB := preload("res://assets/art/ui/settings/knob.png")
const KNOB_END := preload("res://assets/art/ui/settings/knob_end.png")
const BULLET := preload("res://assets/art/ui/settings/bullet.png")
## A short sound played on the SFX bus when its volume changes, so it can be heard.
const SFX_SAMPLE := "res://assets/audio/sfx/leaves_rustle.tres"

const CREAM := Color("caa982")
const CREAM_LIT := Color("efdcb6")
const DIM := Color("6f6455")
const INK := Color("0c1014")
const TRACK_EMPTY := Color("2c3542")
const BACKDROP := Color(0.02, 0.03, 0.04, 0.6)
const FONT_SIZE := 8

## Rows: [label, audio bus or "" for the Resume button].
const ROWS := [["MUSIC", &"Music"], ["SOUNDS", &"SFX"], ["RESUME", &""]]
const ROW_TOP := 30
const ROW_STEP := 20
const LABEL_X := 26
const TRACK_X := 92
const TRACK_W := 96

var selected: int = 0
var _dragging: int = -1
var _font: Font
var _sample: AudioStreamPlayer


func _ready() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS # works while the game is paused
	mouse_filter = Control.MOUSE_FILTER_STOP
	_font = get_theme_font(&"font", &"Label")
	GameSettings.load_and_apply()
	if ResourceLoader.exists(SFX_SAMPLE):
		_sample = AudioStreamPlayer.new()
		_sample.stream = load(SFX_SAMPLE)
		_sample.bus = &"SFX"
		add_child(_sample)


func open() -> void:
	selected = 0
	visible = true
	get_tree().paused = true
	queue_redraw()


func close() -> void:
	visible = false
	_dragging = -1
	get_tree().paused = false


## Hides every open panel that Esc should close first. True if one was open.
func _close_panels() -> bool:
	var closed := false
	for node: Node in get_tree().get_nodes_in_group(&"esc_closes"):
		var c := node as CanvasItem
		if c and c.visible:
			c.visible = false
			closed = true
	return closed


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause"):
		if visible:
			close()
		elif not _close_panels():
			open()
		get_viewport().set_input_as_handled()
		return
	if not visible:
		return
	if _pressed(event, [&"move_up", &"ui_up"]):
		selected = posmod(selected - 1, ROWS.size())
	elif _pressed(event, [&"move_down", &"ui_down"]):
		selected = posmod(selected + 1, ROWS.size())
	elif _pressed(event, [&"move_left", &"ui_left"]):
		_nudge(selected, -1)
	elif _pressed(event, [&"move_right", &"ui_right"]):
		_nudge(selected, 1)
	elif _pressed(event, [&"interact", &"ui_accept"]) and _bus(selected) == &"":
		close()
		get_viewport().set_input_as_handled()
		return
	else:
		return
	queue_redraw()
	get_viewport().set_input_as_handled()


func _pressed(event: InputEvent, actions: Array[StringName]) -> bool:
	for a in actions:
		if InputMap.has_action(a) and event.is_action_pressed(a, true):
			return true
	return false


func _gui_input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion:
		if _dragging >= 0:
			_set_from_x(_dragging, motion.position.x)
		else:
			var row := _row_at(motion.position)
			if row >= 0 and row != selected:
				selected = row
				queue_redraw()
		accept_event()
		return
	var mb := event as InputEventMouseButton
	if mb == null or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	accept_event()
	if not mb.pressed:
		_dragging = -1
		return
	var row := _row_at(mb.position)
	if row < 0:
		return
	selected = row
	if _bus(row) == &"":
		close()
		return
	_dragging = row
	_set_from_x(row, mb.position.x)


func _bus(row: int) -> StringName:
	return ROWS[row][1]


func _nudge(row: int, by: int) -> void:
	var bus := _bus(row)
	if bus != &"":
		_set_volume(bus, GameSettings.volume(bus) + by)


func _set_from_x(row: int, x: float) -> void:
	var t := clampf((x - (_panel_pos().x + TRACK_X)) / TRACK_W, 0.0, 1.0)
	_set_volume(_bus(row), roundi(t * GameSettings.VOLUME_STEPS))


func _set_volume(bus: StringName, steps: int) -> void:
	steps = clampi(steps, 0, GameSettings.VOLUME_STEPS)
	if steps == GameSettings.volume(bus):
		return
	GameSettings.set_volume(bus, steps)
	if bus == &"SFX" and _sample and steps > 0:
		_sample.play()
	queue_redraw()


# ---------------------------------------------------------------- layout and drawing

func _panel_pos() -> Vector2:
	return ((size - PANEL.get_size()) / 2.0).floor()


func _row_rect(row: int) -> Rect2:
	var p := _panel_pos()
	return Rect2(p.x + 10, p.y + ROW_TOP + row * ROW_STEP - 7, PANEL.get_width() - 20, ROW_STEP - 2)


func _row_at(pos: Vector2) -> int:
	for i in ROWS.size():
		if _row_rect(i).has_point(pos):
			return i
	return -1


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), BACKDROP)
	var p := _panel_pos()
	draw_texture(PANEL, p)
	var ribbon_pos := Vector2(p.x + (PANEL.get_width() - RIBBON.get_width()) / 2.0, p.y - 9).floor()
	draw_texture(RIBBON, ribbon_pos)
	_text_centered("SETTINGS", Vector2(ribbon_pos.x + RIBBON.get_width() / 2.0, ribbon_pos.y + 11), INK)
	for i in ROWS.size():
		var y := p.y + ROW_TOP + i * ROW_STEP
		var on := i == selected
		var colour := CREAM_LIT if on else CREAM
		if on:
			draw_texture(BULLET, Vector2(p.x + LABEL_X - 10, y - 3))
		var bus := _bus(i)
		if bus == &"":
			_text(ROWS[i][0], Vector2(p.x + LABEL_X, y + 3), colour)
			continue
		_text(ROWS[i][0], Vector2(p.x + LABEL_X, y + 3), colour)
		_draw_slider(Vector2(p.x + TRACK_X, y), GameSettings.volume(bus), on)
	_text_centered("ESC  RESUME      A / D  ADJUST", Vector2(p.x + PANEL.get_width() / 2.0, p.y + PANEL.get_height() - 12), DIM)


## A slider: hollow diamonds at both ends, a cream line up to the handle, dark after it.
func _draw_slider(left: Vector2, steps: int, on: bool) -> void:
	var t := float(steps) / GameSettings.VOLUME_STEPS
	var knob_x := roundf(left.x + t * TRACK_W)
	draw_rect(Rect2(left.x, left.y, TRACK_W, 2), TRACK_EMPTY)
	draw_rect(Rect2(left.x, left.y, knob_x - left.x, 2), CREAM if on else CREAM.darkened(0.25))
	# Tick marks for each step.
	for s in range(1, GameSettings.VOLUME_STEPS):
		var x := roundf(left.x + float(s) / GameSettings.VOLUME_STEPS * TRACK_W)
		draw_rect(Rect2(x, left.y + 3, 1, 1), DIM)
	draw_texture(KNOB_END, Vector2(left.x - 3 - 4, left.y - 2))
	draw_texture(KNOB_END, Vector2(left.x + TRACK_W + 4 - 3, left.y - 2))
	draw_texture(KNOB, Vector2(knob_x - 4, left.y - 3))
	var label := "OFF" if steps == 0 else str(steps * 10)
	_text(label, Vector2(left.x + TRACK_W + 12, left.y + 4), CREAM_LIT if on else CREAM)


func _text(t: String, at: Vector2, colour: Color) -> void:
	draw_string(_font, at.floor(), t, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, colour)


func _text_centered(t: String, center: Vector2, colour: Color) -> void:
	var w := _font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
	_text(t, Vector2(center.x - w / 2.0, center.y), colour)
