class_name CoopPage
extends MenuPage
## Playing together (Coop): his name, opening his world to others or joining someone's, and while together
## who is here and the addresses the others need. A click on an address copies it.

const FIELD := Vector2(180, 17)

var selected: int = 0
var _name: LineEdit
var _address: LineEdit
var _addresses: Array = [] # [[address, what it is], ...] of a host
var _copied: String = ""


func _ready() -> void:
	_name = _field("YOUR NAME", 12)
	_address = _field("HOST'S ADDRESS", 64)
	_name.text_changed.connect(func(t: String) -> void: Coop.me.set_player_name(t))
	_name.focus_entered.connect(_select.bind(0))
	_address.focus_entered.connect(_select.bind(2))
	_name.text_submitted.connect(func(_t: String) -> void: _name.release_focus())
	_address.text_submitted.connect(func(_t: String) -> void:
		_address.release_focus()
		_join())
	if Coop.me:
		Coop.me.changed.connect(_refresh)


func _field(hint_text: String, longest: int) -> LineEdit:
	var f := LineEdit.new()
	f.size = FIELD
	f.max_length = longest
	f.placeholder_text = hint_text
	f.context_menu_enabled = false
	f.caret_blink = true
	f.add_theme_font_override(&"font", UiFrame.FONT)
	f.add_theme_font_size_override(&"font_size", UiFrame.FONT_SIZE)
	f.add_theme_color_override(&"font_color", LIT)
	f.add_theme_color_override(&"font_placeholder_color", FAINT)
	f.add_theme_color_override(&"caret_color", GOLD)
	for state: Array in [[&"normal", LINE], [&"focus", GOLD]]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0.02, 0.022, 0.028, 0.95) if state[0] == &"normal" else Color(0, 0, 0, 0)
		box.border_color = state[1]
		box.set_border_width_all(1)
		box.content_margin_left = 6
		box.content_margin_right = 4
		box.content_margin_top = 1
		box.content_margin_bottom = 1
		f.add_theme_stylebox_override(state[0], box)
	add_child(f)
	return f


func _select(i: int) -> void:
	selected = i
	queue_redraw()


func title() -> String:
	return "PLAY TOGETHER"


func icon() -> String:
	return "coop"


func hint() -> String:
	if not Coop.available():
		return "Co-op needs the Windows version of the game."
	if _copied != "":
		return "%s copied. Send it to your friends." % _copied
	if Coop.me.status != "":
		return Coop.me.status
	return "Up to %d hunters in one world." % Coop.MAX_PLAYERS


func keys() -> Array:
	return [["W", ""], ["S", "CHOOSE"], ["F", "CONFIRM"]] if Coop.available() else []


func opened() -> void:
	selected = 0
	_copied = ""
	_name.text = Coop.me.my_name
	_address.text = Coop.me.last_address
	_refresh()


func _refresh() -> void:
	var idle := Coop.available() and Coop.me.mode == Coop.Mode.OFF
	_name.visible = idle
	_address.visible = idle
	_addresses.clear()
	if Coop.hosting():
		if Coop.me.public_address.count(".") == 3:
			_addresses.append([Coop.me.public_address, "OVER THE INTERNET"])
		_addresses.append_array(Coop.local_addresses())
	queue_redraw()


## Rows: solo: name, host, address, join. Together: the addresses, then leave.
func _count() -> int:
	return 4 if Coop.me.mode == Coop.Mode.OFF else _addresses.size() + 1 + _others().size() + ConquestDuels.of(get_tree()).running.size()


## The other hunters who are in the world.
func _others() -> Array[int]:
	var out: Array[int] = []
	for peer: int in Coop.me.roster:
		if peer != multiplayer.get_unique_id() and Coop.me.roster[peer]["here"]:
			out.append(peer)
	return out


func act(what: StringName) -> bool:
	if not Coop.available():
		return false
	match what:
		&"up", &"down":
			selected = posmod(selected + (1 if what == &"down" else -1), _count())
		&"accept":
			_choose()
		_:
			return false
	return true


func hover_row(i: int) -> void:
	selected = i


func click_row(i: int, _at: Vector2) -> void:
	selected = i
	_choose()


func _choose() -> void:
	_copied = ""
	if Coop.me.mode != Coop.Mode.OFF:
		if selected < _addresses.size():
			_copied = String(_addresses[selected][0])
			DisplayServer.clipboard_set(_copied)
		elif selected > _addresses.size() + _others().size(): # two others play: look on
			var d: Dictionary = ConquestDuels.of(get_tree()).running[selected - _addresses.size() - _others().size() - 1]
			menu.close()
			ConquestScreen.of(get_tree()).watch_duel(d)
		elif selected > _addresses.size(): # a game of Crown & Conquest
			var whom := _others()[selected - _addresses.size() - 1]
			menu.close()
			DuelLobby.of(get_tree()).open_with(whom, ConquestBook.Mode.DUEL)
		else:
			Coop.me.leave()
		return
	match selected:
		0:
			_name.grab_focus()
		1:
			_name.release_focus()
			Coop.me.host()
		2:
			_address.grab_focus()
		3:
			_join()


func _join() -> void:
	_name.release_focus() # (a field that still has the keys would keep them)
	_address.release_focus()
	Coop.me.join(_address.text)


func _draw() -> void:
	_rows.clear()
	if not Coop.available():
		text_mid("CO-OP NEEDS THE WINDOWS VERSION", Vector2(size.x / 2.0, 104), LIT)
		paragraph("A game in the browser can't open its world to others or join one.", Vector2(84, 124), size.x - 168, DIM)
		return
	if Coop.me.mode == Coop.Mode.OFF:
		_draw_idle()
	else:
		_draw_together()


func _draw_idle() -> void:
	heading("YOUR NAME", Vector2(16, 20), size.x - 32)
	_name.position = Vector2(18, 30)
	_name.size = FIELD
	add_row(Rect2(16, 28, 200, 21))
	_mark(0, Rect2(_name.position, FIELD))
	var w := (size.x - 44) / 2.0
	for i in 2:
		var box := Rect2(16 + i * (w + 12), 64, w, 128)
		plate(box)
		text(["HOST", "JOIN"][i], box.position + Vector2(10, 16), GOLD)
		draw_rect(Rect2(box.position + Vector2(10, 21), Vector2(w - 20, 1)), LINE)
	paragraph("Open the world you are playing. Your friends come to your camp.", Vector2(26, 100), w - 20, CREAM)
	_button(1, Rect2(26, 164, w - 20, 18), "OPEN MY WORLD")
	var x := 16 + w + 12 + 10
	paragraph("Enter a friend's world. Type or paste the address they give you.", Vector2(x, 100), w - 20, CREAM)
	_address.position = Vector2(x, 138)
	_address.size = Vector2(w - 20, FIELD.y)
	add_row(Rect2(_address.position, _address.size))
	_mark(2, Rect2(_address.position, _address.size))
	_button(3, Rect2(x, 164, w - 20, 18), "JOIN")
	paragraph("The host saves the world. Each hunter keeps their own gear and gets their own loot.", Vector2(16, 214), size.x - 32, DIM)


func _draw_together() -> void:
	heading("HUNTERS", Vector2(16, 20), size.x - 32)
	var y := 36.0
	for peer: int in Coop.me.roster:
		var who: Dictionary = Coop.me.roster[peer]
		draw_rect(Rect2(24, y - 7, 3, 9), Coop.COLORS[int(who["color"]) % Coop.COLORS.size()])
		text(who["name"], Vector2(33, y), LIT)
		text("HOST" if peer == 1 else ("" if who["here"] else "ENTERING..."), Vector2(130, y), DIM)
		var version := String(who.get("version", "?")) # red: another build than this one
		text(version, Vector2(192, y), GOLD if version == GameVersion.NUMBER else RED)
		y += 14
	if Coop.me.is_joining():
		text(Coop.me.status, Vector2(24, y), CREAM)
	if Coop.hosting():
		heading("GIVE ONE OF THESE TO YOUR FRIENDS", Vector2(16, 108), size.x - 32)
		y = 114
		for i in _addresses.size():
			var r := Rect2(16, y, size.x - 32, 16)
			add_row(r)
			if selected == i:
				lit_bar(r)
			text(_addresses[i][0], Vector2(26, y + 11), LIT)
			text(_addresses[i][1], Vector2(170, y + 11), CREAM)
			text_right("COPY", Vector2(size.x - 24, y + 11), GOLD if selected == i else FAINT)
			y += 17
		if Coop.me.public_address.begins_with("ASKING"):
			text(Coop.me.public_address, Vector2(26, y + 12), DIM)
		elif Coop.me.public_address == "":
			paragraph("For friends elsewhere: install Tailscale on both PCs.", Vector2(26, y + 12), size.x - 52, DIM)
	_button(_addresses.size(), Rect2(size.x / 2.0 - 70, size.y - 30, 140, 18),
		"CLOSE MY WORLD" if Coop.hosting() else ("CANCEL" if Coop.me.is_joining() else "LEAVE"))
	var row := _addresses.size() + 1
	y = 36.0
	for peer: int in Coop.me.roster:
		if peer in _others():
			_button(row, Rect2(size.x - 176, y - 10, 160, 13), "PLAY CROWN & CONQUEST")
			row += 1
		y += 14
	for d in ConquestDuels.of(get_tree()).running:
		_button(row, Rect2(size.x - 176, y - 10, 160, 13), ("WATCH " + " - ".join(d["names"])).to_upper().left(26))
		row += 1
		y += 14


func _button(row: int, r: Rect2, label: String) -> void:
	add_row(r)
	var on := selected == row
	plate(r, Color(0.5, 0.33, 0.16, 0.95) if on else Color(0.09, 0.09, 0.1, 0.9), GOLD if on else LINE)
	text_mid(label, Vector2(r.get_center().x, r.position.y + 12), LIT if on else CREAM)


func _mark(row: int, r: Rect2) -> void:
	if selected == row:
		draw_rect(r.grow(2), Color(GOLD, 0.55), false, 1.0)
