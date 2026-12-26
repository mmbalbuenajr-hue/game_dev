class_name SettingsMenu
extends Control
## The menu (Esc), like a hunting game's options screen: category plates down the left, the chosen page in
## a gilded frame on the right under a banner, a line of help at the bottom. Pages: MenuPage scripts in
## game/ui/menu/ (audio, controls, combo skills, book of monsters, book of items, the town, its folk, quests, save data), then Resume. The
## game pauses while it is open. Esc first closes any open panel in group esc_closes (the inventory); with
## none open it toggles this menu.
## Keys: Q / E turn to the previous / next page, W A S D and F / Enter work the page. Mouse: click a plate,
## and everything on the pages.

const TAB := preload("res://assets/art/ui/settings/tab.png")
const TAB_ON := preload("res://assets/art/ui/settings/tab_on.png")
const RIBBON := preload("res://assets/art/ui/settings/ribbon_wide.png")
const BACKDROP := Color(0.02, 0.025, 0.03, 0.42)
const TAB_AT := Vector2(14, 48)
const TAB_STEP := 21.0
const FRAME := Rect2(162, 26, 464, 272)
const PAGE := Rect2(166, 38, 456, 256) ## where the page draws, inside the frame
const HINT := Rect2(14, 322, 612, 20)

var tab: int = 0
var pages: Array[MenuPage] = []
var _hover_tab: int = -1
var _hidden: Array[CanvasItem] = []


func _ready() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS # works while the game is paused
	mouse_filter = Control.MOUSE_FILTER_STOP
	GameSettings.load_and_apply()
	for page: MenuPage in [AudioPage.new(), DisplayPage.new(), ControlsPage.new(), ComboPage.new(), MonsterPage.new(), ItemPage.new(), TownPage.new(), PeoplePage.new(), QuestPage.new(), CoopPage.new(), SavePage.new()]:
		page.menu = self
		page.position = PAGE.position
		page.size = PAGE.size
		page.clip_contents = true
		page.visible = false
		page.draw.connect(queue_redraw) # the help line follows what the page does
		pages.append(page)
		add_child(page)


func open() -> void:
	visible = true
	Coop.pause(get_tree(), true)
	_hidden.clear()
	for node in get_parent().get_children(): # the rest of the HUD steps aside
		var other := node as CanvasItem
		if other and other != self and other.visible:
			other.visible = false
			_hidden.append(other)
	show_page(tab)


## Straight to a page (a panel's shortcut).
func open_at(page: Script) -> void:
	for i in pages.size():
		if pages[i].get_script() == page:
			tab = i
	if visible:
		show_page(tab)
	else:
		open()


func close() -> void:
	visible = false
	for other in _hidden:
		if is_instance_valid(other):
			other.visible = true
	_hidden.clear()
	Coop.pause(get_tree(), false)


func current_page() -> MenuPage:
	return pages[tab]


func show_page(index: int) -> void:
	tab = posmod(index, pages.size())
	for i in pages.size():
		pages[i].visible = i == tab
	pages[tab].opened()
	pages[tab].queue_redraw()
	queue_redraw()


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
	get_viewport().set_input_as_handled() # nothing behind the menu hears the keys
	if _pressed(event, [&"potion_health"]):
		show_page(tab - 1)
	elif _pressed(event, [&"potion_stamina"]):
		show_page(tab + 1)
	else:
		for what: Array in [[&"up", [&"move_up", &"ui_up"]], [&"down", [&"move_down", &"ui_down"]], [&"left", [&"move_left", &"ui_left"]],
				[&"right", [&"move_right", &"ui_right"]], [&"accept", [&"interact", &"ui_accept"]]]:
			if _pressed(event, what[1]):
				current_page().act(what[0])
				current_page().queue_redraw()
				queue_redraw()
				return


func _pressed(event: InputEvent, actions: Array) -> bool:
	for a: StringName in actions:
		if InputMap.has_action(a) and event.is_action_pressed(a, true):
			return true
	return false


func tab_rect(i: int) -> Rect2:
	return Rect2(TAB_AT + Vector2(0, i * TAB_STEP + (10.0 if i == pages.size() else 0.0)), TAB.get_size())


func _tab_at(at: Vector2) -> int:
	for i in pages.size() + 1:
		if tab_rect(i).has_point(at):
			return i
	return -1


func _gui_input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion and _tab_at(motion.position) != _hover_tab:
		_hover_tab = _tab_at(motion.position)
		queue_redraw()
	var mb := event as InputEventMouseButton
	if mb and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		var i := _tab_at(mb.position)
		if i == pages.size():
			close()
		elif i >= 0:
			show_page(i)
	accept_event()


# ---------------------------------------------------------------- drawing

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), BACKDROP)
	# a darker band behind the plates, fading toward the page
	var band := FRAME.position.x + 10.0
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(band, 0), Vector2(band, size.y), Vector2(0, size.y)]),
		PackedColorArray([Color(0, 0, 0, 0.55), Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 0.55)]))
	for i in pages.size() + 1:
		_draw_tab(i)
	# Q / E beside the plates
	var top := tab_rect(0).position
	var x := top.x + 16.0
	x += MenuPage.key_cap(self, _key(&"potion_health"), Vector2(x, top.y - 20)) + 3
	x += MenuPage.key_cap(self, _key(&"potion_stamina"), Vector2(x, top.y - 20)) + 5
	UiFrame.text(self, "TURN PAGE", Vector2(x, top.y - 11), MenuPage.DIM)
	_draw_frame(FRAME)
	var ribbon := Vector2(FRAME.get_center().x - RIBBON.get_width() / 2.0, FRAME.position.y - 9).floor()
	draw_texture(RIBBON, ribbon)
	UiFrame.text_centered(self, current_page().title(), Vector2(FRAME.get_center().x, ribbon.y + 11), UiFrame.INK, false)
	_draw_keys()
	draw_rect(HINT, Color(0.02, 0.025, 0.03, 0.9))
	draw_rect(Rect2(HINT.position, Vector2(HINT.size.x, 1)), MenuPage.GOLD.darkened(0.35))
	draw_rect(Rect2(HINT.position + Vector2(0, HINT.size.y - 1), Vector2(HINT.size.x, 1)), MenuPage.GOLD.darkened(0.55))
	UiFrame.text(self, current_page().hint().to_upper(), HINT.position + Vector2(10, 13), UiFrame.CREAM_LIT)


func _draw_tab(i: int) -> void:
	var r := tab_rect(i)
	var on := i == tab
	var resume := i == pages.size()
	if on:
		r.position.x += 6 # the chosen plate slides toward its page
	draw_texture(TAB_ON if on else TAB, r.position, Color.WHITE if on or i != _hover_tab else Color(1.35, 1.3, 1.2))
	var icon := MenuPage.art("icon_" + ("resume" if resume else pages[i].icon()))
	draw_texture(icon, (r.position + Vector2(17 - icon.get_width() / 2.0, (r.size.y - icon.get_height()) / 2.0)).floor(),
		Color("241509") if on and icon else Color.WHITE)
	var label := "RESUME" if resume else pages[i].title()
	UiFrame.text(self, label, r.position + Vector2(28, 11), Color("241509") if on else UiFrame.CREAM, not on)


## The gilded frame: near-black, a double gold line, a square knot on each corner.
func _draw_frame(r: Rect2) -> void:
	draw_rect(r, Color(0.035, 0.04, 0.05, 0.95))
	draw_rect(r, UiFrame.INK, false, 1.0)
	draw_rect(r.grow(-1), Color("b08d4e"), false, 1.0)
	draw_rect(r.grow(-2), Color("5c4526"), false, 1.0)
	draw_rect(r.grow(-5), Color("5c4526"), false, 1.0)
	for corner: Vector2 in [r.position, Vector2(r.end.x, r.position.y), Vector2(r.position.x, r.end.y), r.end]:
		var c := corner + Vector2(3 if corner.x == r.position.x else -4, 3 if corner.y == r.position.y else -4)
		draw_rect(Rect2(c - Vector2(5, 5), Vector2(11, 11)), UiFrame.INK)
		draw_rect(Rect2(c - Vector2(4, 4), Vector2(9, 9)), Color("d9b566"), false, 1.0)
		draw_rect(Rect2(c - Vector2(2, 2), Vector2(5, 5)), Color("8a6a38"))
		draw_rect(Rect2(c - Vector2(1, 1), Vector2(3, 3)), Color("f3dfae"))
	for side: float in [r.position.x + 1.0, r.end.x - 2.0]: # a diamond half way down each side
		var m := Vector2(side, r.get_center().y).floor()
		for d in 4:
			draw_rect(Rect2(m + Vector2(-d, -3 + d), Vector2(2 * d + 1, 1)), Color("d9b566"))
			draw_rect(Rect2(m + Vector2(-d, 3 - d), Vector2(2 * d + 1, 1)), Color("b08d4e"))


## What the keys do on this page, right-aligned under the frame.
func _draw_keys() -> void:
	var list: Array = current_page().keys().duplicate()
	list.append(["ESC", "CLOSE"])
	var width := 0.0
	for k: Array in list:
		width += UiFrame.width(k[0]) + 7.0 + (UiFrame.width(k[1]) + 14.0 if k[1] != "" else 2.0)
	var x := FRAME.end.x - width + 8.0
	for k: Array in list:
		x += MenuPage.key_cap(self, k[0], Vector2(x, FRAME.end.y + 5))
		if k[1] == "":
			x += 2.0
			continue
		UiFrame.text(self, k[1], Vector2(x + 4, FRAME.end.y + 14), MenuPage.DIM)
		x += UiFrame.width(k[1]) + 14.0


func _key(action: StringName) -> String:
	var names := MenuPage.keys_of(action)
	return names[0] if not names.is_empty() else "?"
