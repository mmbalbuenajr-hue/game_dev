class_name SettingsMenu
extends Control
## The menu (Esc), made like the world map and the action bar: dark leather in frames of forged iron (MenuArt), the pages' names down the left with the chosen one
## glowing, the page on the right under its name plate with the beast's skull, a line of help on the long plate at the bottom. Pages: MenuPage scripts in
## game/ui/menu/ (audio, display, controls, keys, skills, book of monsters, book of items, the town, its folk, quests, Crown & Conquest, save data), then Resume. The
## game pauses while it is open. Esc first closes any open panel in group esc_closes (the inventory); with
## none open it toggles this menu.
## Keys: Q / E turn to the previous / next page, W A S D and F / Enter work the page. Mouse: click a plate,
## and everything on the pages.

const BACKDROP := Color(0.02, 0.017, 0.013, 0.74)
const LEFT := Rect2(18, 35, 112, 261) ## the holes in the iron (tools/make_menu_paintings.py prints them)
const RIGHT := Rect2(160, 35, 462, 261)
const TAB := Rect2(21, 41.5, 106, 16.5) ## the first page's name
const TAB_STEP := 17.5
const PAGE := Rect2(163, 38, 456, 256) ## where the page draws
const NAME := Vector2(391.4, 36.5) ## the middle of the page's name on its plate
const HELP := Vector2(40, 342.5)
const KEYS_AT := Vector2(616, 311) ## the right end of the line of keys

var tab: int = 0
var pages: Array[MenuPage] = []
var _hover_tab: int = -1
var _hidden: Array[CanvasItem] = []
var _iron: Node2D
var _glow_at: float = 0.0 ## which name the ember lies on; it slides to the chosen one
var _rise: float = 1.0 ## the page comes up softly


const SCREEN := Vector2(640, 360) ## it is drawn for this; on a larger view it lies in the middle


func _ready() -> void:
	visible = false
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	size = SCREEN
	get_viewport().size_changed.connect(_settle)
	_settle()
	process_mode = Node.PROCESS_MODE_ALWAYS # works while the game is paused
	mouse_filter = Control.MOUSE_FILTER_STOP
	GameSettings.load_and_apply()
	_iron = RoundButton.painted(self, _paint)
	draw.connect(_iron.queue_redraw)
	for page: MenuPage in [AudioPage.new(), DisplayPage.new(), ControlsPage.new(), KeysPage.new(), ComboPage.new(), MonsterPage.new(), ItemPage.new(), TownPage.new(), PeoplePage.new(), QuestPage.new(), ConquestPage.new(), CoopPage.new(), SavePage.new()]:
		page.menu = self
		page.position = PAGE.position
		page.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		page.size = PAGE.size
		page.clip_contents = true
		page.visible = false
		page.draw.connect(queue_redraw) # the help line follows what the page does
		pages.append(page)
		add_child(page)


func _settle() -> void:
	position = ((get_viewport().get_visible_rect().size - SCREEN) / 2.0).floor()
	size = SCREEN
	if _iron:
		_iron.queue_redraw()


func open() -> void:
	visible = true
	Coop.pause(get_tree(), true)
	_hidden.clear()
	for node in get_parent().get_children(): # the rest of the HUD steps aside
		var other := node as CanvasItem
		if other and other != self and other.visible:
			other.visible = false
			_hidden.append(other)
	_glow_at = tab
	show_page(tab)


func _process(delta: float) -> void:
	if not visible:
		return
	if _glow_at != tab:
		_glow_at = move_toward(lerpf(_glow_at, tab, 1.0 - exp(-delta * 20.0)), tab, delta * 2.0)
		queue_redraw()
	if _rise < 1.0:
		_rise = minf(_rise + delta * 7.0, 1.0)
		pages[tab].modulate.a = smoothstep(0.0, 1.0, _rise)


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
	if posmod(index, pages.size()) != tab:
		_rise = 0.3
	tab = posmod(index, pages.size())
	for i in pages.size():
		pages[i].visible = i == tab
		pages[i].modulate.a = 1.0 if _rise >= 1.0 else smoothstep(0.0, 1.0, _rise)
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
	if event.is_action_pressed(&"full_screen"):
		ScreenMode.toggle()
		get_viewport().set_input_as_handled()
		return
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
	return Rect2(TAB.position + Vector2(0, i * TAB_STEP + (4.0 if i == pages.size() else 0.0)), TAB.size)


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

## The leather, the iron and the glowing name's bar, smooth, under the words.
func _paint(on: CanvasItem) -> void:
	on.draw_rect(Rect2(-position, get_viewport().get_visible_rect().size + Vector2(2, 2)), BACKDROP)
	for hole: Rect2 in [LEFT, RIGHT]:
		MenuArt.leather(on, hole, Color(0.5, 0.48, 0.47))
		for k in 5: # darker toward its edges, as if the iron lay deep on it
			on.draw_rect(hole.grow(-k * 2.5), Color(0, 0, 0, 0.16 - k * 0.03), false, 2.5)
	for i in pages.size(): # a thin line between the names
		if i != pages.size() - 1:
			var y := tab_rect(i).end.y + 0.3
			on.draw_rect(Rect2(TAB.position.x + 4, y, TAB.size.x - 8, 0.6), Color(0.45, 0.35, 0.22, 0.3))
	on.draw_rect(Rect2(TAB.position.x, tab_rect(pages.size()).position.y - 2.0, TAB.size.x, 0.8), Color("6e5230"))
	if _hover_tab >= 0 and _hover_tab != tab:
		MenuArt.long(on, "bar", Rect2(TAB.position.x - 1, tab_rect(_hover_tab).position.y, TAB.size.x + 2, TAB.size.y), 24, 52, Color(1, 1, 1, 0.9))
	on.draw_texture_rect(MenuArt.tex("frame"), Rect2(0, 0, 640, 360), false)
	# the chosen one glows, and points over the iron at its page
	MenuArt.long(on, "bar_lit", Rect2(TAB.position.x - 2, TAB.position.y + _glow_at * TAB_STEP - 0.5, TAB.size.x + 14, TAB.size.y + 1), 24, 52, Color(0.84, 0.74, 0.7))
	for i in pages.size() + 1:
		var r := tab_rect(i)
		var near := 1.3 if i == tab or i == _hover_tab else 1.05
		MenuArt.icon(on, "resume" if i == pages.size() else pages[i].icon(), Rect2(r.position + Vector2(4, 1), Vector2(14.5, 14.5)), Color(near, near, near))
	MenuPage.cap_on(on, _key(&"potion_health"), Vector2(NAME.x - 110.0, 23.5))
	MenuPage.cap_on(on, _key(&"potion_stamina"), Vector2(NAME.x + 97.0, 23.5))
	var x := KEYS_AT.x - _keys_width()
	for k: Array in _keys():
		MenuPage.cap_on(on, k[0], Vector2(x, KEYS_AT.y))
		x += MenuPage.cap_width(k[0]) + 3.0
		if k[1] != "":
			x += MenuPage.wide(k[1]) + 10.0


func _draw() -> void:
	for i in pages.size() + 1:
		var r := tab_rect(i)
		var on := i == tab
		MenuPage.write(self, "Resume" if i == pages.size() else pages[i].title(), r.position + Vector2(23, 12.2), MenuPage.LIT if on or i == _hover_tab else MenuPage.CREAM)
	var called := current_page().title()
	MenuPage.write(self, called, NAME - Vector2(MenuPage.wide(called, 17) / 2.0, 0), Color("f3dca8"), 17)
	MenuPage.write(self, MenuPage.cut(current_page().hint(), 560.0, 13), HELP, MenuPage.LIT, 13)
	# which build this is, on every page: two testers compare it
	MenuPage.write(self, "Version " + GameVersion.NUMBER, Vector2(24, KEYS_AT.y + 9.3), MenuPage.GOLD)
	MenuPage.write(self, GameVersion.MADE, Vector2(30 + MenuPage.wide("Version " + GameVersion.NUMBER), KEYS_AT.y + 9.3), MenuPage.DIM)
	var x := KEYS_AT.x - _keys_width()
	for k: Array in _keys():
		x += MenuPage.cap_width(k[0]) + 3.0
		if k[1] != "":
			MenuPage.write(self, k[1], Vector2(x, KEYS_AT.y + 9.3), MenuPage.DIM)
			x += MenuPage.wide(k[1]) + 10.0


## What the keys do on this page, right-aligned under the iron.
func _keys() -> Array:
	return current_page().keys() + [["Esc", "Close"]]


func _keys_width() -> float:
	var width := 0.0
	for k: Array in _keys():
		width += MenuPage.cap_width(k[0]) + 3.0 + (MenuPage.wide(k[1]) + 10.0 if k[1] != "" else 0.0)
	return width - 10.0


func _key(action: StringName) -> String:
	var names := MenuPage.keys_of(action)
	return names[0] if not names.is_empty() else "?"
