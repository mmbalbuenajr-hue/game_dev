class_name CraftingPanel
extends Control
## The workbench's crafting panel (opened with F at a Workbench): armor sets as tabs on the left,
## each set's five pieces under it; on the right the selected piece with its stats, the set's bonuses
## (the tiers reached with what is worn now are lit) and the materials it needs (have / need, red when
## short), and a CRAFT button. The game pauses while it is open; F / Enter crafts, A/D change set,
## W/S choose a piece, Esc closes (group esc_closes). Recipes come from `recipes` (the build fills it
## from data/recipes/); sets from the player's Equipment. Group: crafting_panel.

signal crafted(recipe: Recipe)

## Tabs in this order; ones not named here come first.
const ORDER: Array[String] = ["Knight", "Raven", "Storm", "Rings", "Amulets", "Slimeguard", "Wolfpelt", "Rootwarden", "Fort", "River", "House", "Furniture", "Kitchen", "Storage",
	"Fire and light", "On the wall", "Hall and yard", "Farmyard", "Trades", "Books and ware"]
const RECIPES := "res://data/recipes/"
const PANEL_SIZE := Vector2(440, 288)
const LIST_W := 150.0
const ROW_H := 20.0
const TAB_H := 12.0
const TABS := 9 ## that many tabs at once; more of them move with the chosen one
const GOOD := Color("8fbf6a")
const BAD := Color("d0644a")
const BACKDROP := Color(0.02, 0.03, 0.04, 0.6)
const HILITE := Color(0.79, 0.66, 0.51, 0.16)

@export var recipes: Array[Recipe] = []

var tab: int = 0
var selected: int = 0
var _station: StringName = &"workbench"
var _player: Player
var _paused_by_me: bool = false
var _message: String = ""
var _message_ok: bool = true
var _message_left: float = 0.0


func _ready() -> void:
	add_to_group(&"crafting_panel")
	add_to_group(&"esc_closes")
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	visibility_changed.connect(_on_visibility_changed)
	for file in ResourceLoader.list_directory(RECIPES): # any other workbench recipe in the folder
		var r := load(RECIPES + file) as Recipe
		if r and r.station in [&"workbench", &"jeweller"] and not r in recipes:
			recipes.append(r)


## Opens for a station (the Workbench node, or nothing for the default station).
func open(at: Node = null) -> void:
	if visible:
		return
	_player = get_tree().get_first_node_in_group(&"player") as Player
	if _player == null:
		return
	var was := _station
	_station = at.get(&"station") if at and &"station" in at else &"workbench"
	if was != _station:
		tab = 0
		selected = 0
	tab = clampi(tab, 0, maxi(categories().size() - 1, 0))
	selected = clampi(selected, 0, maxi(_tab_recipes().size() - 1, 0))
	_message_left = 0.0
	visible = true


## A craftsman's own bench, opened by talking to him (&"jeweller": Isolde).
func open_station(station: StringName) -> void:
	var at := Node.new()
	at.set_script(preload("res://game/crafting/station_at.gd"))
	at.set(&"station", station)
	open(at)
	at.free()


func close() -> void:
	visible = false


func _on_visibility_changed() -> void:
	if visible:
		_paused_by_me = not Coop.is_paused(get_tree())
		Coop.pause(get_tree(), true)
		queue_redraw()
	elif _paused_by_me:
		_paused_by_me = false
		Coop.pause(get_tree(), false)


func _knows(r: Recipe) -> bool:
	var relations := Relations.of(get_tree())
	return relations == null or relations.knows_recipe(r)


## Set names in the order their recipes come.
func categories() -> Array[String]:
	var out: Array[String] = []
	for r in recipes:
		if r and r.enabled and _knows(r) and r.station == _station and not out.has(r.category):
			out.append(r.category)
	out.sort_custom(func(a: String, b: String) -> bool: return ORDER.find(a) < ORDER.find(b))
	return out


func _tab_recipes() -> Array[Recipe]:
	var cats := categories()
	var out: Array[Recipe] = []
	if cats.is_empty():
		return out
	for r in recipes:
		if r and r.enabled and _knows(r) and r.station == _station and r.category == cats[clampi(tab, 0, cats.size() - 1)]:
			out.append(r)
	return out


func selected_recipe() -> Recipe:
	var list := _tab_recipes()
	return list[selected] if selected >= 0 and selected < list.size() else null


## Crafts the selected recipe. True if it was made.
func craft_selected() -> bool:
	var r := selected_recipe()
	if r == null or _player == null:
		return false
	if not r.can_craft(_player.inventory):
		_say("NOT ENOUGH MATERIALS", false)
		return false
	if not r.craft(_player.inventory):
		_say("NO ROOM IN THE BAG", false)
		return false
	_say("MADE: " + r.result.display_name.to_upper(), true)
	if _station == &"jeweller": # her pay goes to her
		var town := get_tree().get_first_node_in_group(&"settlement") as Settlement
		for i in r.ingredients.size():
			if town and r.ingredients[i].id == Settlement.COIN:
				town.paid(&"isolde", r.amount(i))
	crafted.emit(r)
	return true


func _say(t: String, ok: bool) -> void:
	_message = t
	_message_ok = ok
	_message_left = 2.5
	queue_redraw()


func _process(delta: float) -> void:
	if visible and _message_left > 0.0:
		_message_left -= delta
		if _message_left <= 0.0:
			queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	var cats := categories().size()
	if _pressed(event, [&"move_left", &"ui_left"]):
		tab = posmod(tab - 1, maxi(cats, 1))
		selected = 0
	elif _pressed(event, [&"move_right", &"ui_right"]):
		tab = posmod(tab + 1, maxi(cats, 1))
		selected = 0
	elif _pressed(event, [&"move_up", &"ui_up"]):
		selected = posmod(selected - 1, maxi(_tab_recipes().size(), 1))
	elif _pressed(event, [&"move_down", &"ui_down"]):
		selected = posmod(selected + 1, maxi(_tab_recipes().size(), 1))
	elif _pressed(event, [&"interact", &"ui_accept"]):
		craft_selected()
	elif _pressed(event, [&"inventory", &"map", &"attack"]):
		pass # nothing else while crafting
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
	accept_event()
	var mb := event as InputEventMouseButton
	if mb == null or not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	for i in categories().size():
		if _tab_shown(i) and _tab_rect(i).has_point(mb.position):
			tab = i
			selected = 0
			queue_redraw()
			return
	for i in _tab_recipes().size():
		if _is_shown(i) and _row_rect(i).has_point(mb.position):
			selected = i
			queue_redraw()
			return
	if _button_rect().has_point(mb.position):
		craft_selected()
		queue_redraw()
	elif not _panel_rect().has_point(mb.position):
		close()


# ---------------------------------------------------------------- layout

func _panel_rect() -> Rect2:
	return Rect2(((size - PANEL_SIZE) / 2.0).floor() + Vector2(0, 4), PANEL_SIZE)


func _tab_rect(i: int) -> Rect2:
	var p := _panel_rect().position + Vector2(10, 20)
	return Rect2(p + Vector2(0, (i - _first_tab()) * (TAB_H + 1)), Vector2(LIST_W, TAB_H))


func _first_tab() -> int:
	return clampi(tab - TABS / 2, 0, maxi(categories().size() - TABS, 0))


func _tab_shown(i: int) -> bool:
	return i >= _first_tab() and i < _first_tab() + TABS


func _tabs_end() -> float:
	return _tab_rect(_first_tab() + mini(categories().size(), TABS) - 1).end.y


func _row_rect(i: int) -> Rect2:
	var top := _tabs_end() + 8.0
	return Rect2(Vector2(_panel_rect().position.x + 10, top + (i - _first_row()) * ROW_H), Vector2(LIST_W, ROW_H - 2))


## Long lists scroll with the chosen piece: how many rows fit, and the first one shown.
func _rows_shown() -> int:
	return maxi(floori((_panel_rect().end.y - 20.0 - _tabs_end() - 8.0) / ROW_H), 1)


func _first_row() -> int:
	return clampi(selected - _rows_shown() / 2, 0, maxi(_tab_recipes().size() - _rows_shown(), 0))


func _is_shown(i: int) -> bool:
	return i >= _first_row() and i < _first_row() + _rows_shown()


func _button_rect() -> Rect2:
	var p := _panel_rect()
	return Rect2(Vector2(p.end.x - 86, p.end.y - 30), Vector2(74, 18))


# ---------------------------------------------------------------- drawing

func _draw() -> void:
	if _player == null:
		return
	draw_rect(Rect2(Vector2.ZERO, size), BACKDROP)
	var p := _panel_rect()
	UiFrame.panel(self, p)
	UiFrame.banner(self, p, "WORKBENCH" if _station == &"workbench" else "JEWELS")
	var cats := categories()
	var worn := _player.equipment.set_counts()
	_bar(_tab_rect(_first_tab()).position, TABS * (TAB_H + 1) - 1, _first_tab(), TABS, cats.size())
	for i in cats.size():
		if not _tab_shown(i):
			continue
		var r := _tab_rect(i)
		var on := i == tab
		draw_rect(r, Color("2b4a30") if on else Color("1f2832"))
		draw_rect(r, UiFrame.INK, false, 1.0)
		var label := cats[i].to_upper()
		var set_data := _set_named(cats[i])
		if set_data and worn.has(set_data.id):
			label += "  %d/%d" % [int(worn[set_data.id]), set_data.pieces.size()]
		UiFrame.text(self, label, r.position + Vector2(6, 10), UiFrame.CREAM_LIT if on else UiFrame.CREAM)
	var list := _tab_recipes()
	for i in list.size():
		if not _is_shown(i):
			continue
		var r := _row_rect(i)
		var recipe := list[i]
		if i == selected:
			draw_rect(r, HILITE)
		if recipe.result.icon:
			draw_texture(recipe.result.icon, (r.position + Vector2(9, 9) - recipe.result.icon.get_size() / 2.0).round())
		var ok := recipe.can_craft(_player.inventory)
		UiFrame.text(self, recipe.result.display_name.to_upper(), r.position + Vector2(21, 12),
			UiFrame.CREAM_LIT if i == selected else (UiFrame.CREAM if ok else UiFrame.DIM))
		if ok:
			draw_rect(Rect2(r.end - Vector2(6, 11), Vector2(3, 3)), GOOD)
	_bar(_row_rect(_first_row()).position, _rows_shown() * ROW_H - 2, _first_row(), _rows_shown(), list.size())
	draw_rect(Rect2(Vector2(p.position.x + LIST_W + 18, p.position.y + 18), Vector2(1, p.size.y - 30)), UiFrame.PANEL_LIT)
	_draw_detail(selected_recipe(), Vector2(p.position.x + LIST_W + 28, p.position.y + 22))
	UiFrame.text(self, "A/D SET   W/S PIECE   F CRAFT   ESC CLOSE", Vector2(p.position.x + 10, p.end.y - 8), UiFrame.DIM, false)
	if _message_left > 0.0:
		UiFrame.text(self, _message, Vector2(p.position.x + LIST_W + 28, p.end.y - 35), GOOD if _message_ok else BAD)


## Where in a list he is: a thin line beside it.
func _bar(at: Vector2, long: float, from: int, seen: int, all: int) -> void:
	if all <= seen:
		return
	var track := Rect2(at + Vector2(LIST_W + 3, 0), Vector2(2, long))
	draw_rect(track, Color("1f2832"))
	draw_rect(Rect2(track.position + Vector2(0, long * from / all), Vector2(2, long * seen / all)), UiFrame.CREAM)


func _draw_detail(recipe: Recipe, at: Vector2) -> void:
	if recipe == null:
		UiFrame.text(self, "NOTHING TO CRAFT YET", at + Vector2(0, 10), UiFrame.DIM)
		return
	var item := recipe.result
	if item.icon:
		var twice := item.icon.get_size() * 2.0
		draw_texture_rect(item.icon, Rect2((at + Vector2(16, 16) - twice / 2.0).round(), twice), false)
	UiFrame.text(self, item.display_name.to_upper() + ("  x%d" % recipe.result_count if recipe.result_count > 1 else ""), at + Vector2(40, 10), UiFrame.CREAM_LIT)
	var element := Elements.of_item(item)
	var place := String(ItemData.SLOT_NAMES.get(item.slot, "")).to_upper()
	UiFrame.text(self, place, at + Vector2(40, 21), UiFrame.DIM)
	if element != &"":
		var x := at.x + 48 + UiFrame.FONT.get_string_size(place, HORIZONTAL_ALIGNMENT_LEFT, -1, UiFrame.FONT_SIZE).x
		draw_texture(Elements.icon(element), Vector2(x, at.y + 12))
		UiFrame.text(self, Elements.title(element).to_upper(), Vector2(x + 14, at.y + 21), Elements.color(element))
	var stats: Array[String] = []
	for s: StringName in ItemData.STATS:
		var v := item.stat(s)
		if v != 0:
			stats.append("%s%d %s" % ["+" if v > 0 else "", v, String(s).to_upper()])
	if not item.extra_damage.is_empty():
		stats.append(" + ".join(item.damage_lines()).to_upper())
	UiFrame.text(self, "   ".join(stats), at + Vector2(40, 32), GOOD)
	var y := at.y + 50
	if item.slot == ItemData.Slot.NONE: # no slot, no stats: what it is for
		var line := ""
		y = at.y + 21
		for word in item.description.to_upper().split(" "):
			if line.length() + word.length() > 32:
				UiFrame.text(self, line, Vector2(at.x + 40, y), UiFrame.DIM)
				y += 10
				line = ""
			line += word + " "
		UiFrame.text(self, line, Vector2(at.x + 40, y), UiFrame.DIM)
		y += 14
	for power in item.charm_lines():
		UiFrame.text(self, power.to_upper(), Vector2(at.x + 40, y - 6), Color("e6c878"))
		y += 11
	var armor_set := _set_named(recipe.category)
	if armor_set:
		var worn := int(_player.equipment.set_counts().get(armor_set.id, 0))
		UiFrame.text(self, "%s SET   %d/%d WORN" % [armor_set.display_name.to_upper(), worn, armor_set.pieces.size()],
			Vector2(at.x, y), UiFrame.CREAM)
		y += 11
		var tiers := armor_set.bonus_text.keys()
		tiers.sort()
		for tier: int in tiers:
			var lit := worn >= tier
			UiFrame.text(self, "%d: %s" % [tier, String(armor_set.bonus_text[tier]).to_upper()], Vector2(at.x + 4, y),
				GOOD if lit else UiFrame.DIM)
			y += 10
	y += 6
	UiFrame.text(self, "NEEDS", Vector2(at.x, y), UiFrame.CREAM)
	y += 4
	for i in recipe.ingredients.size():
		var ing := recipe.ingredients[i]
		var have := _player.inventory.count_of(ing)
		var need := recipe.amount(i)
		if ing.icon:
			draw_texture(ing.icon, Vector2(at.x, y))
		UiFrame.text(self, ing.display_name.to_upper(), Vector2(at.x + 20, y + 11), UiFrame.CREAM)
		UiFrame.text(self, "%d/%d" % [have, need], Vector2(at.x + 160, y + 11), GOOD if have >= need else BAD)
		y += 17
	var b := _button_rect()
	var ok := recipe.can_craft(_player.inventory)
	draw_rect(b, Color("2b4a30") if ok else Color("2a2f36"))
	draw_rect(b, UiFrame.INK, false, 1.0)
	draw_rect(Rect2(b.position + Vector2(1, 1), Vector2(b.size.x - 2, 1)), Color(1, 1, 1, 0.12))
	UiFrame.text_centered(self, "CRAFT", b.get_center() + Vector2(0, 4), UiFrame.CREAM_LIT if ok else UiFrame.DIM)


func _set_named(set_name: String) -> ArmorSet:
	if _player == null:
		return null
	for s: ArmorSet in _player.equipment.armor_sets:
		if s and s.display_name == set_name:
			return s
	return null
