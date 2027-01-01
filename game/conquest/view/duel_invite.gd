class_name DuelInvite
extends Control
## "Anna wants to play Crown & Conquest" (or to fight a duel): a small plate at the top of the screen, for whoever is asked (Enter or a click: yes) and,
## while he waits for the answer, for whoever asks (ConquestDuels). In the HUD, made by Main.

const BOX := Vector2(250, 42)


func _ready() -> void:
	name = "DuelInvite"
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	size = BOX
	z_index = 40
	visible = false


func _process(_delta: float) -> void:
	var d: Variant = _duels()
	var talk := HunterTalk.of(get_tree()) # (face to face it is said there)
	visible = d != null and (d.asked_by != 0 or d.asking != 0) and not (talk and talk.visible and talk.peer in [d.asked_by, d.asking])
	if visible:
		size = BOX + Vector2(0, 14 if _is_big() else 0)
		position = Vector2((get_viewport_rect().size.x - BOX.x) / 2.0, 6).floor()
		queue_redraw()


func _input(event: InputEvent) -> void:
	var d: Variant = _duels()
	if visible and d.asked_by and event.is_action_pressed(&"ui_accept") and get_viewport().gui_get_focus_owner() == null:
		d.reply(true)
		get_viewport().set_input_as_handled()


## Whose question it is: that of a game (ConquestDuels) or of a fight (KnightDuels). Both know asked_by, asking, reply, cancel and name_of.
func _duels() -> Node:
	var steel := KnightDuels.now
	return steel if steel and (steel.asked_by or steel.asking) else ConquestDuels.of(get_tree())


func _is_big() -> bool:
	return _duels() is ConquestDuels and int(_duels().plan.get("mode", 0)) != ConquestBook.Mode.DUEL


func _button(i: int) -> Rect2:
	var y := 37 if _is_big() else 23
	return Rect2(27 + i * 100, y, 96, 13) if _duels().asked_by else Rect2(77, y, 96, 13)


func _gui_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		var d: Variant = _duels()
		if d.asked_by:
			if _button(0).has_point(mb.position):
				d.reply(true)
			elif _button(1).has_point(mb.position):
				d.reply(false)
		elif _button(0).has_point(mb.position):
			d.cancel()
	accept_event()


func _draw() -> void:
	var d: Variant = _duels()
	UiFrame.gilded(self, Rect2(Vector2.ZERO, size))
	draw_rect(Rect2(Vector2.ZERO, size).grow(-6), Color("0d0c0e"))
	var words := "" if d is KnightDuels else "%s wants to play Crown & Conquest!" % d.name_of(d.asked_by) if d.asked_by else ("You asked %s for a game..." % d.name_of(d.asking) if ConquestDuels.hunters_in(d.plan["peers"]).size() == 2 else "You asked the others for a game...")
	if d is KnightDuels:
		words = "%s wants to fight a duel with you!" % d.name_of(d.asked_by) if d.asked_by else "You asked %s for a duel..." % d.name_of(d.asking)
	FigurineArt.write_mid(self, words, Vector2(BOX.x / 2.0, 18), 14, Color("fbeccb"))
	if _is_big():
		var who := DuelLobby.in_words(d, d.plan)
		who = who.left(1).to_upper() + who.substr(1)
		FigurineArt.write_mid(self, who, Vector2(BOX.x / 2.0, 31), ConquestScreen.fit(who, 12, BOX.x - 20.0), Color("e0c48a"))
	for i in 2 if d.asked_by else 1:
		var r := _button(i)
		var on := r.has_point(get_local_mouse_position())
		draw_rect(r, Color(0.45, 0.29, 0.14) if i == 0 and d.asked_by else Color("1a1b1f"))
		draw_rect(r, PanelPage.GOLD if on or i == 0 else PanelPage.LINE, false, 1.0)
		UiFrame.text_centered(self, (["FIGHT (ENTER)" if d is KnightDuels else "PLAY (ENTER)", "NOT NOW"] if d.asked_by else ["NEVER MIND"])[i], r.get_center() + Vector2(0, 3), UiFrame.CREAM_LIT)
