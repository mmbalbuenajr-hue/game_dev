class_name KeysPage
extends MenuPage
## The keys he chooses himself (KeyMap): his eight skills and the ping. Enter or a click on a row, then the new key, alone or with Alt or Ctrl; the wheel's
## click and the mouse's side buttons do as well. Two never share one: the other takes what is free. The last row brings the usual keys back.

const ROW_H := 18.5
const TOP := 26.0
const RESET := KeyMap.SKILLS + 1

var selected: int = 0
var listening: bool = false
var _said: String = ""
var _time: float = 0.0


func title() -> String:
	return "Keys"


func icon() -> String:
	return "keys"


func hint() -> String:
	if listening:
		return "Press the new key now. You can hold Alt or Ctrl with it. Esc: keep the old one."
	if _said != "":
		return _said
	return "Bring back the usual keys." if selected == RESET else "Choose a row, then press the key you want for it."


func keys() -> Array:
	return [["W", ""], ["S", "Choose"], ["F", "Change"]]


func opened() -> void:
	selected = 0
	listening = false
	_said = ""


func act(what: StringName) -> bool:
	match what:
		&"up", &"down":
			selected = posmod(selected + (1 if what == &"down" else -1), RESET + 1)
			_said = ""
		&"accept":
			_choose()
		_:
			return false
	queue_redraw()
	return true


func hover_row(i: int) -> void:
	if not listening:
		selected = i


func click_row(i: int, _at: Vector2) -> void:
	selected = i
	_choose()
	queue_redraw()


func _choose() -> void:
	if selected == RESET:
		KeyMap.reset()
		_said = "The usual keys are back."
	else:
		listening = true
		_said = ""


func _process(delta: float) -> void:
	if listening:
		_time += delta
		if not is_visible_in_tree():
			listening = false
		queue_redraw()


## While it listens every press is its own.
func _input(event: InputEvent) -> void:
	if not listening or not is_visible_in_tree():
		return
	if event is InputEventMouseMotion:
		return
	get_viewport().set_input_as_handled()
	var key := event as InputEventKey
	var mouse := event as InputEventMouseButton
	if key and key.pressed and key.keycode == KEY_ESCAPE or mouse and mouse.pressed and mouse.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		listening = false
	elif KeyMap.fits(event):
		listening = false
		var action := KeyMap.actions()[selected]
		var other := KeyMap.bind(action, event)
		_said = "%s is now on %s." % [_name(selected), KeyMap.label(action)]
		if other != &"":
			_said += " %s took %s." % [_name(KeyMap.actions().find(other)), KeyMap.label(other)]
	queue_redraw()


func _name(i: int) -> String:
	return "Skill %d" % (i + 1) if i < KeyMap.SKILLS else "Ping"


func _draw() -> void:
	_rows.clear()
	heading("Your keys", Vector2(16, 17), size.x - 32)
	var player := get_tree().get_first_node_in_group(&"player") as Player
	var wc := player.weapon_class() if player else null
	var skills := player.skills() if player else ([] as Array[AttackData])
	var element := Elements.of_item(player.equipment.get_item(ItemData.Slot.PRIMARY)) if wc else &""
	for i in RESET + 1:
		var r := Rect2(16, TOP + i * ROW_H, size.x - 32, ROW_H)
		add_row(r)
		var on := i == selected
		if on:
			lit_bar(r)
		var y := r.position.y + 12.0
		if i == RESET:
			text("Usual keys", Vector2(r.position.x + 34, y), LIT if on else GOLD)
			continue
		text(_name(i), Vector2(r.position.x + 34, y), LIT if on else CREAM)
		if not on:
			dashes(Vector2(r.position.x, r.end.y), r.size.x)
		if i < skills.size() and skills[i]:
			draw_texture_rect_region(Hotbar.sheet_of(wc.skills[i]), Rect2(r.position + Vector2(10, 1), Vector2(16, 16)), Hotbar.picture_of(wc.skills[i], element))
			text(skills[i].display_name, Vector2(r.position.x + 98, y), LIT if on else DIM)
		elif i == KeyMap.SKILLS:
			text("Look here, for other hunters", Vector2(r.position.x + 98, y), LIT if on else DIM)
		var words := KeyMap.label(KeyMap.actions()[i])
		if on and listening:
			words = "Press a key" if fmod(_time, 0.8) < 0.5 else ""
			if words != "":
				text_right(words, Vector2(r.end.x - 10, y), GOLD)
			continue
		cap(words, Vector2(r.end.x - 10 - cap_width(words), r.position.y + 3))
