class_name RelationDebugPanel
extends PanelContainer
## Relationship debug tools (F8, debug_folk; group esc_closes; the host's or a lone player's): pick one of the townsfolk (or all),
## move his score, jump to a level's threshold, set off an event of the rules, clear the day's limits, reveal his secrets,
## make him wish for something, set happiness and morale. The readout shows the four values apart. Made by Main.

var _town: Settlement
var _rel: Relations
var _pick: OptionButton
var _event: OptionButton
var _status: Label


func _ready() -> void:
	add_to_group(&"esc_closes")
	visible = false
	position = Vector2(6, 96)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var font := preload("res://assets/fonts/silkscreen.woff2")
	theme = Theme.new()
	theme.default_font = font
	theme.default_font_size = 8
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.08, 0.1, 0.92)
	style.border_color = Color("caa982")
	style.set_border_width_all(1)
	style.set_content_margin_all(4)
	add_theme_stylebox_override(&"panel", style)


func _build() -> void:
	_town = get_tree().get_first_node_in_group(&"settlement") as Settlement
	_rel = Relations.of(get_tree())
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 2)
	add_child(box)
	_label(box, "FOLK DEBUG (F8)")
	_status = _label(box, "")
	_status.custom_minimum_size = Vector2(230, 0)
	_pick = OptionButton.new()
	for m in _town.men():
		_pick.add_item(m.data.display_name)
	_pick.add_item("EVERYBODY")
	box.add_child(_pick)
	var by := _row(box)
	for n: int in [-10, -1, 1, 10]:
		_button(by, "%+d" % n, func() -> void: _each(func(npc: StringName) -> void: _rel._move(npc, n, Relations.ME)))
	var to := _row(box)
	for l: Array in _rel.rules.levels:
		_button(to, (l[2] as String).left(6), func() -> void: _each(func(npc: StringName) -> void: _rel._move(npc, float(l[0]) - _rel.score(npc), Relations.ME)))
	var ev := _row(box)
	_event = OptionButton.new()
	for e: StringName in _rel.rules.events:
		_event.add_item(String(e))
	ev.add_child(_event)
	_button(ev, "HAPPEN", func() -> void: _each(func(npc: StringName) -> void: _rel.happen(npc, StringName(_event.get_item_text(_event.selected)))))
	_button(ev, "CLEAR LIMITS", func() -> void: _each(func(npc: StringName) -> void:
		_rel.card(npc)["used"] = {}
		_rel.card(npc)["last"] = {}
		_rel.card(npc)["gifts"] = []))
	var more := _row(box)
	_button(more, "REVEAL", func() -> void: _each(func(npc: StringName) -> void:
		var p := _rel.profile(npc)
		for t in p.traits:
			_rel.learn(npc, "trait:%s" % t)
		for list: Array in [p.loved, p.liked, p.disliked, p.hated]:
			for id: StringName in list:
				_rel.learn(npc, "taste:%s" % id)
		for k: String in ["hobby", "fear", "food"]:
			_rel.learn(npc, k)))
	_button(more, "WISH", func() -> void: _each(func(npc: StringName) -> void: _town.minds.make_wish(_town.folk[npc])))
	_button(more, "FORGET ALL", func() -> void: _each(func(npc: StringName) -> void: (_rel.book()["folk"] as Dictionary).erase(npc)))
	var mood := _row(box)
	for row: Array in [["HAPPY", "happy"], ["MORALE", "morale"]]:
		for n: int in [-20, 20]:
			_button(mood, "%s %+d" % [row[0], n], func() -> void: _each(func(npc: StringName) -> void:
				var p: Settlement.Person = _town.folk[npc]
				p.set(row[1], clampf(float(p.get(row[1])) + n, 0.0, 100.0))))


func _each(what: Callable) -> void:
	if Coop.guest():
		return # (the books are the host's)
	if _pick.selected >= _town.men().size():
		for m in _town.men():
			what.call(m.data.id)
	else:
		what.call(_town.men()[_pick.selected].data.id)
	_rel.changed.emit(&"")


func _label(to: Node, t: String) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_color_override(&"font_color", Color("e0c070"))
	to.add_child(l)
	return l


func _row(to: Node) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override(&"separation", 2)
	to.add_child(r)
	return r


func _button(to: Node, t: String, what: Callable) -> void:
	var b := Button.new()
	b.text = t
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(what)
	to.add_child(b)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"debug_folk"):
		if _pick == null:
			_build()
		visible = not visible
		get_viewport().set_input_as_handled()


func close() -> void:
	visible = false


func _process(_delta: float) -> void:
	if not visible or _pick == null:
		return
	var npc: StringName = _town.men()[mini(_pick.selected, _town.men().size() - 1)].data.id
	var p: Settlement.Person = _town.folk[npc]
	var c := _rel.card(npc)
	_status.text = "%s %.1f   HAPPY %d   MORALE %d\nREPUTE %.1f   GIFTS LEFT %s   USED %s" % [_rel.level_name(npc).to_upper(), _rel.score(npc), p.happy, p.morale, _rel.repute(),
		"NO: " + _rel.refuses(npc) if _rel.refuses(npc) != "" else "YES", str((c["used"] as Dictionary).keys()).replace("&", "").replace("\"", "")]
