extends PanelContainer
## Fishing debug tools (F6, debug_fishing; groups fishing_debug + esc_closes): drives the player's
## FishingController's debug settings while you play.
##   Force a species, a rarity, a water depth or a fight state (hold the fish in it);
##   scale the fish's pull and stamina; let a pretend angler play the fight (perfect / skilled /
##   clumsy / always wrong / idle) to see right and wrong counters;
##   cast to the nearest water, make a fish bite now, push the line to max tension (watch it snap),
##   hurt him (damage interrupts) or cancel; preview the fishing poses; refill the water's fish.
## The live readout shows the phase, water, depth, fish, state, stamina, tension and progress.

var _controller: FishingController
var _status: Label
var _fish_ids: Array[FishData] = []
var _fish_pick: OptionButton


func _ready() -> void:
	add_to_group(&"fishing_debug")
	add_to_group(&"esc_closes")
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = _compact_theme()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.08, 0.1, 0.9)
	style.border_color = Color("caa982")
	style.set_border_width_all(1)
	style.set_content_margin_all(3)
	add_theme_stylebox_override(&"panel", style)
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 2)
	add_child(box)
	var title := Label.new()
	title.text = "FISHING DEBUG (F6)"
	title.add_theme_color_override(&"font_color", Color("e0c070"))
	box.add_child(title)
	_status = Label.new()
	_status.add_theme_color_override(&"font_color", Color("caa982"))
	_status.custom_minimum_size = Vector2(236, 0)
	box.add_child(_status)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override(&"h_separation", 3)
	grid.add_theme_constant_override(&"v_separation", 2)
	box.add_child(grid)
	_fish_pick = _option(grid, "FISH", ["WATER'S CHOICE"], _on_fish)
	for path in DirAccess.get_files_at("res://data/fishing/fish/"):
		if path.ends_with(".tres") or path.ends_with(".tres.remap"):
			var f := load("res://data/fishing/fish/" + path.trim_suffix(".remap")) as FishData
			if f:
				_fish_ids.append(f)
				_fish_pick.add_item(f.display_name.to_upper())
	_option(grid, "RARITY", ["ANY", "COMMON", "UNCOMMON", "RARE", "EPIC", "LEGENDARY"], _on_rarity)
	_option(grid, "DEPTH", ["AS IT IS", "SHALLOW", "MEDIUM", "DEEP"], _on_depth)
	var states: Array[String] = ["FREE"]
	for s: String in FishingEncounter.STATE_NAMES:
		states.append(s.to_upper())
	_option(grid, "STATE", states, _on_state)
	var bots: Array[String] = ["YOU"]
	for s: String in FishingAutoPlayer.SKILL_NAMES:
		bots.append(s.to_upper())
	_option(grid, "INPUT", bots, _on_bot)
	var tune := HBoxContainer.new()
	tune.add_theme_constant_override(&"separation", 3)
	grid.add_child(Label.new())
	_stepper(tune, "PULL", _on_pull)
	_stepper(tune, "STAM", _on_stamina)
	box.add_child(tune)
	var row := HBoxContainer.new()
	box.add_child(row)
	_check(row, "QUICK BITE", _on_quick)
	_check(row, "KEEP BAIT", _on_keep_bait)
	var actions := GridContainer.new()
	actions.columns = 3
	actions.add_theme_constant_override(&"h_separation", 2)
	actions.add_theme_constant_override(&"v_separation", 2)
	box.add_child(actions)
	_button(actions, "CAST HERE", _on_cast)
	_button(actions, "BITE NOW", _on_bite)
	_button(actions, "MAX TENSION", _on_max_tension)
	_button(actions, "HURT ME", _on_hurt)
	_button(actions, "CANCEL", _on_cancel)
	_button(actions, "REFILL FISH", _on_refill)
	var poses := HBoxContainer.new()
	poses.add_theme_constant_override(&"separation", 2)
	box.add_child(poses)
	var pl := Label.new()
	pl.text = "POSE"
	poses.add_child(pl)
	for p: String in ["charge", "cast", "hook", "fight", "land", "snap"]:
		_button(poses, p.to_upper(), _on_preview.bind(StringName(p)))


## Small, flat buttons and pickers in the HUD's pixel font.
func _compact_theme() -> Theme:
	var th := Theme.new()
	th.default_font = load("res://assets/fonts/silkscreen.woff2")
	th.default_font_size = 8
	for kind: String in ["Button", "OptionButton", "CheckBox"]:
		for state: String in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
			var s := StyleBoxFlat.new()
			s.bg_color = Color("1d2630") if state != "hover" else Color("2a3644")
			if state == "pressed" or state == "hover_pressed":
				s.bg_color = Color("3a4a58")
			if kind == "CheckBox" or state == "focus":
				s.bg_color = Color(0, 0, 0, 0)
			s.border_color = Color("6f6455") if kind != "CheckBox" and state != "focus" else Color(0, 0, 0, 0)
			s.set_border_width_all(1)
			s.content_margin_left = 3
			s.content_margin_right = 3
			s.content_margin_top = 1
			s.content_margin_bottom = 1
			th.set_stylebox(state, kind, s)
		th.set_color("font_color", kind, Color("caa982"))
		th.set_color("font_hover_color", kind, Color("efdcb6"))
		th.set_color("font_pressed_color", kind, Color("e0c070"))
	th.set_constant("arrow_margin", "OptionButton", 2)
	th.set_color("font_color", "Label", Color("caa982"))
	return th


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"debug_fishing"):
		visible = not visible
		get_viewport().set_input_as_handled()


func _find() -> FishingController:
	if _controller == null:
		var player := get_tree().get_first_node_in_group(&"player")
		if player and player.has_node(^"Fishing"):
			_controller = player.get_node(^"Fishing") as FishingController
	return _controller


func _process(_delta: float) -> void:
	if not visible or _find() == null:
		return
	var c := _controller
	var lines: Array[String] = ["PHASE %s" % c.phase_name().to_upper()]
	var at := c.bobber_pos if c.bobber_pos != Vector2.INF else c.cast_target
	if c.waters and at != Vector2.INF and c.waters.is_water(at):
		var b := c.waters.body_at(at)
		var d := int(c.waters.depth_at(at))
		lines.append("%s %s %.1f TILES  STOCK %d" % [c.waters.body_name(b), String(WaterAreaData.DEPTH_NAMES[d]).to_upper(),
			c.waters.depth_tiles(at), c.waters.stock(b, d)])
	if c.fish:
		lines.append("FISH %s (%s)" % [c.fish.display_name.to_upper(), c.fish.rarity_name().to_upper()])
	var enc := c.encounter
	if enc:
		lines.append("%s  %.1fS" % [String(FishingEncounter.STATE_NAMES[enc.state]).to_upper(), enc.time])
		lines.append("STAM %.2f/%.2f  TENS %.2f  CATCH %d%%" % [enc.stamina, enc.max_stamina, enc.tension, roundi(enc.progress * 100.0)])
		lines.append("PULL %s  INPUT %.1f  CRIT %.1fS  SLACK %.1fS" % [String(FishingEncounter.DIR_NAMES[enc.pull_index]).to_upper(),
			enc.input_quality, enc.critical_time, enc.slack_time])
	_status.text = "\n".join(lines)


func _option(parent: Control, label: String, items: Array, handler: Callable) -> OptionButton:
	var l := Label.new()
	l.text = label
	parent.add_child(l)
	var o := OptionButton.new()
	o.focus_mode = Control.FOCUS_NONE
	o.fit_to_longest_item = false
	o.custom_minimum_size = Vector2(70, 0)
	for item: String in items:
		o.add_item(item)
	o.item_selected.connect(handler)
	parent.add_child(o)
	return o


## "PULL [-] 1.00 [+]": steps of 0.25 between 0.25 and 3.
func _stepper(parent: Control, label: String, handler: Callable) -> void:
	var l := Label.new()
	l.text = label
	parent.add_child(l)
	var v := Label.new()
	v.text = "1.00"
	var minus := Button.new()
	minus.text = "-"
	minus.focus_mode = Control.FOCUS_NONE
	minus.pressed.connect(_step.bind(v, -0.25, handler))
	var plus := Button.new()
	plus.text = "+"
	plus.focus_mode = Control.FOCUS_NONE
	plus.pressed.connect(_step.bind(v, 0.25, handler))
	parent.add_child(minus)
	parent.add_child(v)
	parent.add_child(plus)


func _step(v: Label, by: float, handler: Callable) -> void:
	var value := clampf(float(v.text) + by, 0.25, 3.0)
	v.text = "%.2f" % value
	handler.call(value)


func _check(parent: Control, label: String, handler: Callable) -> void:
	var c := Button.new()
	c.toggle_mode = true
	c.text = "[ ] " + label
	c.focus_mode = Control.FOCUS_NONE
	c.toggled.connect(_on_toggle.bind(c, label, handler))
	parent.add_child(c)


func _on_toggle(on: bool, c: Button, label: String, handler: Callable) -> void:
	c.text = ("[X] " if on else "[ ] ") + label
	handler.call(on)


func _button(parent: Control, label: String, handler: Callable) -> void:
	var b := Button.new()
	b.text = label
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(handler)
	parent.add_child(b)


func _on_fish(i: int) -> void:
	if _find():
		_controller.debug_force_fish = _fish_ids[i - 1] if i > 0 else null


func _on_rarity(i: int) -> void:
	if _find():
		_controller.debug_force_rarity = i - 1


func _on_depth(i: int) -> void:
	if _find():
		_controller.debug_force_depth = i - 1


func _on_state(i: int) -> void:
	if _find():
		_controller.debug_force_state = i - 1
		if _controller.encounter:
			_controller.encounter.force_state(i - 1)


func _on_bot(i: int) -> void:
	if _find():
		_controller.debug_auto_play = i - 1


func _on_pull(v: float) -> void:
	if _find():
		_controller.debug_pull_multiplier = v
		if _controller.encounter:
			_controller.encounter.pull_multiplier = v


func _on_stamina(v: float) -> void:
	if _find():
		_controller.debug_stamina_multiplier = v


func _on_quick(on: bool) -> void:
	if _find():
		_controller.debug_quick_bite = on


func _on_keep_bait(on: bool) -> void:
	if _find():
		_controller.debug_keep_bait = on


func _on_cast() -> void:
	if _find() and not _controller.debug_cast_nearest():
		_controller.notice.emit("NO WATER IN REACH (ROD IN HAND?)", Color("c38b80"), _controller.player.global_position)


func _on_bite() -> void:
	if _find():
		_controller.debug_bite_now()


func _on_max_tension() -> void:
	if _find():
		_controller.debug_set_tension(1.2)


func _on_hurt() -> void:
	if _find():
		_controller.player.take_hit(1.0, _controller.player.global_position + Vector2(0, -20))


func _on_cancel() -> void:
	if _find():
		_controller.cancel()


func _on_refill() -> void:
	if _find() and _controller.waters:
		_controller.waters.refill_all()


func _on_preview(which: StringName) -> void:
	if _find():
		_controller.player.fishing_lock = which != &"idle"
		_controller.debug_preview(which)
		get_tree().create_timer(1.2).timeout.connect(_end_preview)


func _end_preview() -> void:
	if _controller and not _controller.is_active():
		_controller.player.fishing_lock = false
		_controller.player.sprite.speed_scale = 1.0
		_controller.player.sprite.play(_controller.player.idle_animation())
