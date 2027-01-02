class_name KeyMap
extends RefCounted
## The keys the player may choose himself (the menu's Keys page): one for each of his eight skills, and the ping. Kept in GameSettings' file; what he never
## touched keeps its usual key. Skills are asked for with `skill_of(event)`: Alt and Ctrl count (Alt + 1 isn't 1, it is 5), Shift doesn't, for with it he blocks.
## They are input actions too (skill_1 .. skill_8, ping), so everything that shows a key reads the right one.

const SKILLS := 8
const PING := &"ping"
## Alt and Ctrl by themselves can't be a key: they go with one. Esc leaves the menu and F-keys test.
const NEVER: Array[Key] = [KEY_ALT, KEY_CTRL, KEY_SHIFT, KEY_META, KEY_ESCAPE, KEY_ENTER]

static var _ready: bool = false


static func actions() -> Array[StringName]:
	var out: Array[StringName] = []
	for i in SKILLS:
		out.append(StringName("skill_%d" % (i + 1)))
	out.append(PING)
	return out


## 1 to 8, as they lie side by side on the bar; the ping is a click on the wheel.
static func usual(action: StringName) -> InputEvent:
	if action == PING:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_MIDDLE
		return click
	var i := int(String(action).trim_prefix("skill_")) - 1
	var key := InputEventKey.new()
	key.physical_keycode = (KEY_1 + i) as Key
	return key


static func load_and_apply() -> void:
	_ready = true
	var cfg := ConfigFile.new()
	cfg.load(GameSettings.PATH)
	for action in actions():
		var kept := read(String(cfg.get_value("keys", String(action), "")))
		_put(action, kept if kept else usual(action))


static func _put(action: StringName, event: InputEvent) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	InputMap.action_erase_events(action)
	InputMap.action_add_event(action, event)


static func now(action: StringName) -> InputEvent:
	if not _ready:
		load_and_apply()
	var all := InputMap.action_get_events(action)
	return all[0] if not all.is_empty() else null


## May this be somebody's key? (A press of it, on the page that listens.)
static func fits(event: InputEvent) -> bool:
	var key := event as InputEventKey
	if key:
		return key.pressed and not key.echo and not _code(key) in NEVER and not (_code(key) >= KEY_F1 and _code(key) <= KEY_F12)
	var mouse := event as InputEventMouseButton
	return mouse != null and mouse.pressed and mouse.button_index in [MOUSE_BUTTON_MIDDLE, MOUSE_BUTTON_XBUTTON1, MOUSE_BUTTON_XBUTTON2]


## Gives `action` this key. Whoever had it takes the one that is free now. Returns that action (&"": nobody had it).
static func bind(action: StringName, event: InputEvent) -> StringName:
	var fresh := _plain(event)
	var old := now(action)
	var other := &""
	for a in actions():
		if a != action and same(now(a), fresh):
			other = a
			_put(a, old)
			_keep(a, old)
	_put(action, fresh)
	_keep(action, fresh)
	return other


static func reset() -> void:
	for a in actions():
		_put(a, usual(a))
		_keep(a, null)


static func _keep(action: StringName, event: InputEvent) -> void:
	var cfg := ConfigFile.new()
	cfg.load(GameSettings.PATH)
	cfg.set_value("keys", String(action), written(event) if event else "")
	cfg.save(GameSettings.PATH)


## Only what matters of a press.
static func _plain(event: InputEvent) -> InputEvent:
	return read(written(event))


## "alt+key:49", "mouse:3"
static func written(event: InputEvent) -> String:
	var out := ""
	var with := event as InputEventWithModifiers
	if with.alt_pressed:
		out += "alt+"
	if with.ctrl_pressed:
		out += "ctrl+"
	var key := event as InputEventKey
	return out + ("key:%d" % _code(key) if key else "mouse:%d" % (event as InputEventMouseButton).button_index)


static func read(words: String) -> InputEvent:
	var last := words.get_slice("+", words.get_slice_count("+") - 1)
	var out: InputEventWithModifiers
	if last.begins_with("key:") and int(last.trim_prefix("key:")) > 0:
		out = InputEventKey.new()
		(out as InputEventKey).physical_keycode = int(last.trim_prefix("key:")) as Key
	elif last.begins_with("mouse:"):
		out = InputEventMouseButton.new()
		(out as InputEventMouseButton).button_index = int(last.trim_prefix("mouse:")) as MouseButton
	else:
		return null
	out.alt_pressed = words.contains("alt+")
	out.ctrl_pressed = words.contains("ctrl+")
	return out


static func _code(key: InputEventKey) -> Key:
	return key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode


static func same(a: InputEvent, b: InputEvent) -> bool:
	return a != null and b != null and written(a) == written(b)


## Which skill this press asks for (-1: none).
static func skill_of(event: InputEvent) -> int:
	var key := event as InputEventKey
	var mouse := event as InputEventMouseButton
	if (key == null or not key.pressed or key.echo) and (mouse == null or not mouse.pressed):
		return -1
	for i in SKILLS:
		if same(event, now(StringName("skill_%d" % (i + 1)))):
			return i
	if key and key.alt_pressed and not key.ctrl_pressed: # (Alt + 1 to 4 was the way to the last four: it still is)
		var i := int(_code(key)) - int(KEY_1)
		if i >= 0 and i < 4:
			return i + 4
	return -1


## The key's name: "1", "Alt+1", "Q", "Wheel".
static func label(action: StringName) -> String:
	var event := now(action)
	if event == null:
		return "-"
	var with := event as InputEventWithModifiers
	var out := ("Alt+" if with.alt_pressed else "") + ("Ctrl+" if with.ctrl_pressed else "")
	var key := event as InputEventKey
	if key:
		return out + OS.get_keycode_string(_code(key))
	return out + String({MOUSE_BUTTON_MIDDLE: "Wheel", MOUSE_BUTTON_XBUTTON1: "Mouse 4", MOUSE_BUTTON_XBUTTON2: "Mouse 5"}.get((event as InputEventMouseButton).button_index, "Mouse"))
