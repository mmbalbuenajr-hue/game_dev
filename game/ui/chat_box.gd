class_name ChatBox
extends Control
## The hunters' chat (docs/coop.md): Enter opens a line to write in, B the emotes. What is said stands in a bubble over
## the speaker's head and for a while at the lower left. Made by Main in the HUD; other screens hide it.

const LONGEST := 100 ## letters
const KEEP := 40 ## lines remembered
const SHOWN := 7 ## rows on the screen
const STAY := 12.0 ## s a line is seen
const PAUSE := 0.4 ## s between two things he says
const ROW := 11.0
const WIDE := 206.0
const AT := Vector2(6, 250) ## the line to write in
const CELL := Vector2(21, 21)
const FONT := SpeechBubble.FONT
const SIZE := 12
## [picture (SpeechBubble.EMOTES), what the chat says he does], on the keys 1 to 0.
const EMOTES: Array = [["hello", "waves"], ["laugh", "laughs"], ["sad", "is sad"], ["anger", "is angry"], ["heart", "sends love"],
	["question", "wonders"], ["help", "calls for help!"], ["mug", "raises a mug"], ["note", "sings"], ["zzz", "is tired"]]

static var typing: bool = false ## the keys are letters now
static var _log: Array[Dictionary] = [] # {"name", "color", "text", "emote", "age"}; stays when the world is loaded anew

var picking: bool = false ## the emotes are open without the line
var _line: LineEdit
var _row: Control # the emotes
var _over: int = -1
var _rest: float = 0.0
var _left: float = 0.0
var _was_together: bool = false


static func of(tree: SceneTree) -> ChatBox:
	return tree.get_first_node_in_group(&"chat_box") as ChatBox


func _ready() -> void:
	name = "ChatBox"
	add_to_group(&"chat_box")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_line = LineEdit.new()
	_line.position = AT
	_line.size = Vector2(WIDE + 8, 17)
	_line.max_length = LONGEST
	_line.placeholder_text = "Say something..."
	_line.context_menu_enabled = false
	_line.caret_blink = true
	_line.visible = false
	_line.add_theme_font_override(&"font", FONT)
	_line.add_theme_font_size_override(&"font_size", SIZE)
	_line.add_theme_color_override(&"font_color", UiFrame.CREAM_LIT)
	_line.add_theme_color_override(&"font_placeholder_color", UiFrame.DIM)
	_line.add_theme_color_override(&"caret_color", UiFrame.CREAM_LIT)
	for state: StringName in [&"normal", &"focus"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0.035, 0.04, 0.05, 0.92) if state == &"normal" else Color(0, 0, 0, 0)
		box.border_color = Color("b08d4e")
		box.set_border_width_all(1)
		box.content_margin_left = 6
		box.content_margin_right = 4
		box.content_margin_top = 0
		box.content_margin_bottom = 1
		_line.add_theme_stylebox_override(state, box)
	_line.text_submitted.connect(_submit)
	add_child(_line)
	_row = Control.new()
	_row.position = AT - Vector2(0, CELL.y + 2)
	_row.size = Vector2(CELL.x * EMOTES.size() + 4, CELL.y)
	_row.visible = false
	_row.draw.connect(_draw_row)
	_row.gui_input.connect(_on_row)
	_row.mouse_exited.connect(func() -> void: _over = -1)
	add_child(_row)
	visibility_changed.connect(func() -> void:
		if not is_visible_in_tree(): # another screen came up
			close())


func _exit_tree() -> void:
	typing = false


# ---------------------------------------------------------------- opening and closing

func open() -> void:
	picking = false
	typing = true
	_line.text = ""
	_line.visible = true
	_row.visible = true
	_line.grab_focus()


func open_emotes() -> void:
	picking = true
	_left = 8.0
	_row.visible = true


func close() -> void:
	typing = false
	picking = false
	_over = -1
	if _line.has_focus():
		_line.release_focus()
	_line.visible = false
	_row.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if typing or not is_visible_in_tree():
		return
	var p := get_tree().get_first_node_in_group(&"player") as Player
	if p == null or p.is_deaf():
		return
	if event.is_action_pressed(&"chat"):
		open()
	elif event.is_action_pressed(&"emotes"):
		if picking:
			close()
		else:
			open_emotes()
	else:
		return
	get_viewport().set_input_as_handled()


func _input(event: InputEvent) -> void:
	if not typing and not picking:
		return
	var mouse := event as InputEventMouseButton
	if mouse:
		var here := (make_input_local(mouse) as InputEventMouseButton).position
		if mouse.pressed and typing and not Rect2(_line.position, _line.size).has_point(here) and not Rect2(_row.position, _row.size).has_point(here):
			close()
			get_viewport().set_input_as_handled()
		return
	if not event is InputEventKey:
		return
	if event.is_action_pressed(&"pause"):
		close()
		get_viewport().set_input_as_handled()
	elif picking:
		for i in EMOTES.size():
			if event.is_action_pressed(StringName("hotbar_%d" % (i + 1))):
				say("", EMOTES[i][0])
				close()
				get_viewport().set_input_as_handled()
				return
	else:
		_let_go(event)
		var key := (event as InputEventKey).keycode
		if key == KEY_TAB or (key >= KEY_F1 and key <= KEY_F12) or (event.is_echo() and key in [KEY_ENTER, KEY_KP_ENTER]):
			get_viewport().set_input_as_handled() # no letters, and nobody else's now


## What asks Input for a key (T: time runs faster) must not hear the letters.
func _let_go(event: InputEvent) -> void:
	if not event.is_pressed():
		return
	for action in InputMap.get_actions():
		if not String(action).begins_with("ui_") and event.is_action(action):
			Input.action_release(action)


# ---------------------------------------------------------------- saying and hearing

func _submit(words: String) -> void:
	if say_line(words):
		close()


## A line somebody wrote ("/laugh hello": with an emote). False: too soon after the last, it stays in the line.
func say_line(words: String) -> bool:
	var emote := ""
	words = words.strip_edges()
	if words.begins_with("/"): # /laugh hello
		var first := words.get_slice(" ", 0).substr(1).to_lower()
		if _does(first) != "":
			emote = first
			words = words.substr(first.length() + 1)
	return (words == "" and emote == "") or say(words, emote)


## He says it: over his head, in the chat, and to the others.
func say(words: String, emote: String = "") -> bool:
	words = clean(words)
	if _rest > 0.0 or (words == "" and _does(emote) == ""):
		return false
	_rest = PAUSE
	if emote == "question":
		var p := get_tree().get_first_node_in_group(&"player") as Player
		p.wonder()
	Coop.tell(&"chat", [words, emote])
	hear(0, words, emote)
	return true


## Somebody said it (peer 0: he himself).
func hear(peer: int, words: String, emote: String) -> void:
	words = clean(words)
	if _does(emote) == "":
		emote = ""
	if words == "" and emote == "":
		return
	var who: Dictionary = {"name": Coop.me.my_name, "color": 0}
	var knight := get_tree().get_first_node_in_group(&"player") as Player
	if Coop.active():
		var id := peer if peer != 0 else multiplayer.get_unique_id()
		if not Coop.me.roster.has(id):
			return
		who = Coop.me.roster[id]
	if peer != 0:
		var body := Coop.me.body(peer)
		knight = body.knight if is_instance_valid(body) else null
		var own := get_tree().get_first_node_in_group(&"player") as Player
		if own:
			own.play_sound(&"pluck")
	_note(String(who["name"]).capitalize(), Coop.COLORS[int(who["color"]) % Coop.COLORS.size()], words, emote)
	_log[-1]["peer"] = peer if peer != 0 else (multiplayer.get_unique_id() if Coop.active() else 0)
	if knight and not knight.is_knocked_out():
		SpeechBubble.say(knight, words, (26.0 if knight.is_resting() else 38.0) + knight.head_over(), 2.2 + words.length() * 0.05, emote)


func _note(who: String, color: Color, words: String, emote: String) -> void:
	_log.append({"name": who, "color": color, "text": words, "emote": emote, "age": 0.0, "t": Time.get_ticks_msec(), "peer": 0})
	if _log.size() > KEEP:
		_log.pop_front()


## One line, not too long, and no word so long that it can't be folded.
static func clean(words: String) -> String:
	var out := ""
	var run := 0
	for c in words.left(LONGEST * 2):
		if c.unicode_at(0) < 32 or c.unicode_at(0) == 127 or (c.unicode_at(0) >= 0x200b and c.unicode_at(0) <= 0x202e) or (c.unicode_at(0) >= 0x2066 and c.unicode_at(0) <= 0x2069):
			c = " "
		run = 0 if c == " " else run + 1
		if run > 22:
			out += " "
			run = 1
		out += c
	return out.strip_edges().left(LONGEST)


static func _does(emote: String) -> String:
	for e: Array in EMOTES:
		if e[0] == emote:
			return e[1]
	return ""


# ---------------------------------------------------------------- on the screen

func _process(delta: float) -> void:
	_rest = maxf(_rest - delta, 0.0)
	if Coop.active() != _was_together:
		_was_together = Coop.active()
		if _was_together:
			_note("", UiFrame.CREAM, "Press Enter to chat, B for emotes.", "")
	if is_visible_in_tree():
		for l in _log:
			l["age"] += delta
	if picking:
		_left -= delta
		var p := get_tree().get_first_node_in_group(&"player") as Player
		if _left <= 0.0 or p == null or p.is_deaf():
			close()
	if _row.visible:
		_row.queue_redraw()
	queue_redraw()


func _draw() -> void:
	var rows: Array = [] # [line, its words, is it its first row, its last], newest last
	for i in range(_log.size() - 1, -1, -1):
		if rows.size() >= SHOWN or (not typing and float(_log[i]["age"]) > STAY):
			break
		var parts := _fold(_log[i])
		for j in range(parts.size() - 1, -1, -1):
			rows.push_front([_log[i], parts[j], j == 0, j == parts.size() - 1])
	rows = rows.slice(maxi(rows.size() - SHOWN, 0))
	if rows.is_empty():
		return
	var bottom := (_row.position.y - 3.0) if _row.visible else AT.y + 14.0
	var y := bottom - ROW * rows.size()
	var dark := 0.0
	for r: Array in rows:
		dark = maxf(dark, _seen(r[0]))
	draw_rect(Rect2(AT.x, y - 2.0, WIDE + 8, ROW * rows.size() + 4.0), Color(0.04, 0.035, 0.03, (0.80 if typing else 0.5) * dark))
	for r: Array in rows:
		var l: Dictionary = r[0]
		var a := _seen(l)
		var at := Vector2(AT.x + 5, y + 9)
		if r[2] and l["name"] != "":
			var name_ := String(l["name"]) + (":" if l["text"] != "" else "")
			_text(name_, at, Color(l["color"], a))
			at.x += _wide(name_ + " ")
		_text(r[1], at, Color(UiFrame.CREAM if l["text"] == "" or l["name"] == "" else UiFrame.CREAM_LIT, a))
		if l["emote"] != "" and r[3]:
			SpeechBubble.picture(self, l["emote"], Vector2(at.x + ceilf(_wide(r[1])) + 4, y + 1), a)
		y += ROW


func _seen(l: Dictionary) -> float:
	return 1.0 if typing else clampf(STAY - float(l["age"]), 0.0, 1.0)


## The words in rows; the first leaves room for the name.
func _fold(l: Dictionary) -> PackedStringArray:
	if l.has("rows"):
		return l["rows"]
	var out := PackedStringArray()
	var room := WIDE - 16.0 - (_wide(l["name"] + ": ") if l["name"] != "" else 0.0)
	var row := ""
	for word: String in (l["text"] if l["text"] != "" else _does(l["emote"])).split(" ", false):
		var longer := word if row == "" else row + " " + word
		if _wide(longer) > room and row != "":
			out.append(row)
			row = word
			room = WIDE - 16.0
		else:
			row = longer
	out.append(row)
	l["rows"] = out
	return out


func _wide(words: String) -> float:
	return FONT.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE).x


func _text(words: String, at: Vector2, color: Color) -> void:
	draw_string(FONT, at + Vector2(1, 1), words, HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE, Color(0, 0, 0, 0.7 * color.a))
	draw_string(FONT, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE, color)


func _draw_row() -> void:
	_row.draw_rect(Rect2(Vector2.ZERO, _row.size), Color(0.035, 0.04, 0.05, 0.92))
	_row.draw_rect(Rect2(Vector2.ZERO, _row.size), Color("5c4526"), false, 1.0)
	for i in EMOTES.size():
		var r := Rect2(2 + i * CELL.x, 2, CELL.x - 1, CELL.y - 4)
		_row.draw_rect(r, SpeechBubble.PAPER if i == _over else SpeechBubble.PAPER_SHADE)
		var tall := (SpeechBubble.EMOTES[EMOTES[i][0]] as Array).size()
		SpeechBubble.picture(_row, EMOTES[i][0], r.position + Vector2(8 if picking else 5, floorf((r.size.y - tall) / 2.0)))
		if picking:
			_row.draw_string(UiFrame.FONT, r.position + Vector2(1, 7), str((i + 1) % 10), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, UiFrame.INK)


func _on_row(event: InputEvent) -> void:
	if event is InputEventMouse:
		var x := (event as InputEventMouse).position.x - 2.0
		_over = int(x / CELL.x) if x >= 0.0 and x < CELL.x * EMOTES.size() else -1
	var click := event as InputEventMouseButton
	if click and click.pressed and click.button_index == MOUSE_BUTTON_LEFT and _over >= 0:
		_row.accept_event()
		if say(_line.text if typing else "", EMOTES[_over][0]):
			close()
