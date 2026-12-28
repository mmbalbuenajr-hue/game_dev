class_name TownsmanPanel
extends MenuPage
## The market (docs/town.md): what one of the townsfolk sells, over the whole screen, from the talk screen (Conversation).
## Left: a word to look for, the kinds of things, and what he thinks of the hunter. Middle: a card for each thing. Below: Buy,
## Sell (only the merchant buys) and the order they lie in. A click on a card opens the trade box: how many, and the button; a
## right click trades one at once. Keys: W A S D choose, F takes, Q / E change between buying and selling, Esc goes back.
## Made by Settlement. Doesn't pause the game. In the menu's own style (SettingsMenu): its plates, gilded frame, banner, key caps.

const UI := "res://assets/art/ui/town/" ## the marks of needs and faces (TownPage)
const HAND := preload("res://assets/fonts/grenze_gotisch.woff2") ## for people's names and what is their own
const SCREEN := Vector2(640, 360)
const FRAME := SettingsMenu.FRAME
const LIST := Rect2(172, 63, 444, 200) ## the cards, seen through this
const CARD := Vector2(214, 44)
const BETWEEN := Vector2(8, 6)
const BOX := Rect2(264, 78, 260, 178)
const GREEN := Color("8fbf6a")
const WARM := Color(0.45, 0.29, 0.14, 0.9) ## what is chosen
const BOARD := Color(0.03, 0.035, 0.045, 0.75)
const ORDERS: Array[String] = ["type", "price", "name"]

var town: Settlement
var who: Townsman
var selling: bool = false
var group: int = -1 ## ItemGroups.Group, -1: everything
var order: int = 0
var chosen: StringName = &"" ## in the trade box
var amount: int = 1
var _player: Player
var _coin: Texture2D
var _icons: Dictionary = {} # a group's picture
var _search: LineEdit
var _goods: Array[Dictionary] = [] # what is shown: id, item, count, price, why (it can't be, "" if it can)
var _kinds: Dictionary = {} # group -> how many
var _at: int = 0
var _scroll: float = 0.0
var _to: float = 0.0
var _mouse := Vector2(-1, -1)
var _look: float = 0.0
var _note: String = ""
var _note_left: float = 0.0
var _flash: float = 0.0 # the purse, after a trade
var _in: float = 0.0
var _t: float = 0.0
var _drag: bool = false # the bar at the side


func _ready() -> void:
	name = "Market"
	add_to_group(&"townsman_panel")
	add_to_group(&"esc_closes")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visible = false
	_coin = load("res://assets/art/items/coin.png")
	for i in ItemPage.TABS.size():
		if ItemPage.TABS[i][1] != "":
			_icons[ItemPage.TABS[i][0]] = MenuPage.art("icon_town") if ItemPage.TABS[i][0] == ItemGroups.Group.HOUSE else (load("res://data/items/%s.tres" % ItemPage.TABS[i][1]) as ItemData).icon
	_search = LineEdit.new()
	_search.placeholder_text = "SEARCH"
	_search.max_length = 20
	_search.position = Vector2(172, 38)
	_search.size = Vector2(120, 16)
	_search.context_menu_enabled = false
	_search.add_theme_font_override(&"font", UiFrame.FONT)
	_search.add_theme_font_size_override(&"font_size", 8)
	_search.add_theme_color_override(&"font_color", LIT)
	_search.add_theme_color_override(&"font_placeholder_color", DIM)
	_search.add_theme_color_override(&"caret_color", GOLD)
	var field := StyleBoxFlat.new()
	field.bg_color = Color("0a0908")
	field.border_color = LINE
	field.set_border_width_all(1)
	field.content_margin_left = 18.0
	field.content_margin_top = 0.0
	field.content_margin_bottom = 0.0
	field.content_margin_right = 4.0
	var lit := field.duplicate() as StyleBoxFlat
	lit.border_color = GOLD
	_search.add_theme_stylebox_override(&"normal", field)
	_search.add_theme_stylebox_override(&"focus", lit)
	_search.text_changed.connect(func(_t_: String) -> void:
		_to = 0.0
		_at = 0
		_fill())
	add_child(_search)
	_search.draw.connect(func() -> void: # a looking glass before the word
		var y := roundf(_search.size.y / 2.0) - 1.0
		_search.draw_arc(Vector2(9, y), 2.5, 0.0, TAU, 12, DIM, 1.0)
		_search.draw_line(Vector2(11, y + 2), Vector2(14, y + 5), DIM, 1.0))
	visibility_changed.connect(func() -> void:
		if not visible:
			_search.release_focus())


func open_for(man: Townsman) -> void:
	if visible and who == man:
		close()
		return
	who = man
	_player = get_tree().get_first_node_in_group(&"player") as Player
	selling = false
	group = -1
	chosen = &""
	_search.text = ""
	_at = 0
	_scroll = 0.0
	_to = 0.0
	_note = ""
	_in = 0.0
	_fill()
	visible = true
	queue_redraw()


func close() -> void:
	visible = false


## Only the merchant buys what the hunter has.
func buys() -> bool:
	return who != null and who.data.id == &"jocelin"


# ---------------------------------------------------------------- the goods

## What lies on the table now, by the kind, the word and the order asked for.
func _fill() -> void:
	_goods.clear()
	_kinds.clear()
	var coin := Settlement.item(Settlement.COIN)
	var purse := _player.inventory.count_of(coin)
	var p := who.person
	var all := {}
	if selling:
		for s in _player.inventory.slots:
			if not s.is_empty() and s.wear <= 0.0 and s.item != coin:
				all[s.item.id] = int(all.get(s.item.id, 0)) + s.count
	else:
		all = p.wares
	var word := _search.text.strip_edges().to_lower()
	for id: StringName in all:
		var it := Settlement.item(id)
		if it == null or int(all[id]) <= 0 or (word != "" and not it.display_name.to_lower().contains(word)):
			continue
		var kind := ItemGroups.of(it)
		_kinds[kind] = int(_kinds.get(kind, 0)) + 1
		if group >= 0 and kind != group:
			continue
		var cost := town.offer(id) if selling else town.price_for(p, id)
		var why := ""
		if selling:
			if cost <= 0:
				why = "%s does not want this." % p.data.display_name.capitalize()
			elif p.gold < cost:
				why = "%s has no more gold." % p.data.display_name.capitalize()
			elif not town._merchant_takes(p, id):
				why = "%s has no more room for this." % p.data.display_name.capitalize()
		elif purse < cost:
			why = "You need more gold."
		elif not _player.inventory.has_room(it, 1):
			why = "Your bag is full."
		_goods.append({"id": id, "item": it, "count": int(all[id]), "price": cost, "why": why})
	_goods.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if ORDERS[order] == "price" and a["price"] != b["price"]:
			return a["price"] < b["price"]
		if ORDERS[order] == "name":
			return (a["item"] as ItemData).display_name.naturalnocasecmp_to((b["item"] as ItemData).display_name) < 0
		return ItemGroups.before(a["item"], b["item"]))
	_at = clampi(_at, 0, maxi(_goods.size() - 1, 0))
	_to = clampf(_to, 0.0, _longest())
	if chosen != &"":
		if _row(chosen).is_empty():
			chosen = &""
		else:
			amount = clampi(amount, 1, maxi(most(), 1))


func _row(id: StringName) -> Dictionary:
	for r in _goods:
		if r["id"] == id:
			return r
	return {}


## How many of the chosen thing can change hands at once.
func most() -> int:
	var r := _row(chosen)
	if r.is_empty() or r["why"] != "":
		return 0
	var purse := who.person.gold if selling else _player.inventory.count_of(Settlement.item(Settlement.COIN))
	return mini(int(r["count"]), purse / maxi(int(r["price"]), 1))


## Buys or sells `n` of it. Returns how many went over the table.
func trade(id: StringName, n: int) -> int:
	var done := 0
	if selling:
		var slots := _player.inventory.slots
		for i in slots.size():
			if done < n and not slots[i].is_empty() and slots[i].item.id == id:
				done += town.buy_from(_player, who.person, i, n - done)
	else:
		done = town.sell_to(_player, who.person, id, n)
	if done > 0:
		_player.play_sound(&"pluck")
		_flash = 0.5
		_say("%s %d %s." % ["Sold" if selling else "Bought", done, Settlement.item(id).display_name])
	else:
		var r := _row(id)
		_say(String(r.get("why", "")) if String(r.get("why", "")) != "" else "That did not work.")
	_fill()
	return done


func _say(what: String) -> void:
	_note = what
	_note_left = 2.6


func turn(to_sell: bool) -> void:
	if to_sell and not buys():
		_say("Only Jocelin buys things.")
		return
	if selling == to_sell:
		return
	selling = to_sell
	group = -1
	chosen = &""
	_at = 0
	_to = 0.0
	_scroll = 0.0
	_fill()


func pick(id: StringName) -> void:
	chosen = id
	amount = 1
	_search.release_focus()


# ---------------------------------------------------------------- where things stand

func _off() -> Vector2:
	return ((size - SCREEN) / 2.0).floor()


func card_rect(i: int) -> Rect2:
	return Rect2(LIST.position + Vector2((i % 2) * (CARD.x + BETWEEN.x), (i / 2) * (CARD.y + BETWEEN.y) - roundf(_scroll)), CARD)


func _longest() -> float:
	return maxf(ceilf(_goods.size() / 2.0) * (CARD.y + BETWEEN.y) - BETWEEN.y - LIST.size.y + BETWEEN.y, 0.0)


func kind_rect(i: int) -> Rect2:
	return Rect2(SettingsMenu.TAB_AT + Vector2(0, i * SettingsMenu.TAB_STEP), SettingsMenu.TAB.get_size())


func close_rect() -> Rect2:
	return Rect2(SettingsMenu.TAB_AT + Vector2(0, 252), SettingsMenu.TAB.get_size())


func buy_rect() -> Rect2:
	return Rect2(Vector2(256, 271), SettingsMenu.TAB.get_size())


func sell_rect() -> Rect2:
	return Rect2(Vector2(402, 271), SettingsMenu.TAB.get_size())


func order_rect() -> Rect2:
	return Rect2(297, 39, 74, 16)


func hearts_rect() -> Rect2:
	return Rect2(14, 202, 138, 52)


func _less() -> Rect2:
	return Rect2(BOX.position + Vector2(16, 116), Vector2(16, 16))


func _more() -> Rect2:
	return Rect2(BOX.position + Vector2(74, 116), Vector2(16, 16))


func _whole() -> Rect2:
	return Rect2(BOX.position + Vector2(94, 116), Vector2(26, 16))


func _deal() -> Rect2:
	return Rect2(BOX.position + Vector2(roundf((BOX.size.x - SettingsMenu.TAB.get_width()) / 2.0), 146), SettingsMenu.TAB.get_size())


func _groups() -> Array[int]:
	var out: Array[int] = [-1]
	for g: int in ItemGroups.NAMES:
		out.append(g)
	return out


# ---------------------------------------------------------------- keys and mouse

func _input(event: InputEvent) -> void:
	if not visible or not event.is_pressed() or event is InputEventMouse:
		return
	var esc := event.is_action_pressed(&"pause")
	if _search.has_focus():
		if esc or event.is_action_pressed(&"ui_accept") or event.is_action_pressed(&"ui_down"):
			_search.release_focus()
			get_viewport().set_input_as_handled()
		return # (he writes)
	get_viewport().set_input_as_handled()
	var take := event.is_action_pressed(&"interact") or event.is_action_pressed(&"ui_accept")
	var dx := int(_hit(event, &"move_right", &"ui_right")) - int(_hit(event, &"move_left", &"ui_left"))
	var dy := int(_hit(event, &"move_down", &"ui_down")) - int(_hit(event, &"move_up", &"ui_up"))
	if chosen != &"":
		if esc:
			chosen = &""
		elif take:
			_confirm()
		elif dx != 0 or dy != 0:
			amount = clampi(amount + dx - dy * 5, 1, maxi(most(), 1))
		return
	if esc:
		close()
	elif event.is_action_pressed(&"potion_health"):
		turn(false)
	elif event.is_action_pressed(&"potion_stamina"):
		turn(true)
	elif take and _at < _goods.size():
		pick(_goods[_at]["id"])
	elif dx != 0 or dy != 0:
		_at = clampi(_at + dx + dy * 2, 0, maxi(_goods.size() - 1, 0))
		var top := (_at / 2) * (CARD.y + BETWEEN.y)
		_to = clampf(_to, top + CARD.y + BETWEEN.y - LIST.size.y, top)
		_to = clampf(_to, 0.0, _longest())


func _hit(event: InputEvent, a: StringName, b: StringName) -> bool:
	return event.is_action_pressed(a, true) or event.is_action_pressed(b, true)


func _confirm() -> void:
	if most() <= 0:
		_say(_row(chosen).get("why", ""))
		return
	if trade(chosen, amount) > 0:
		chosen = &""


func _gui_input(event: InputEvent) -> void:
	accept_event()
	var motion := event as InputEventMouseMotion
	if motion:
		_mouse = motion.position - _off()
		if _drag:
			_pull(_mouse.y)
		elif chosen == &"" and LIST.has_point(_mouse):
			for i in _goods.size():
				if card_rect(i).has_point(_mouse):
					_at = i
		return
	var mb := event as InputEventMouseButton
	if mb == null:
		return
	_mouse = mb.position - _off()
	if not mb.pressed:
		_drag = false
		return
	var wheel := int(mb.button_index == MOUSE_BUTTON_WHEEL_DOWN) - int(mb.button_index == MOUSE_BUTTON_WHEEL_UP)
	if wheel != 0:
		if chosen != &"":
			amount = clampi(amount - wheel, 1, maxi(most(), 1))
		else:
			_to = clampf(_to + wheel * (CARD.y + BETWEEN.y), 0.0, _longest())
		return
	if mb.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		_search.release_focus()
		_clicked(_mouse, mb.button_index == MOUSE_BUTTON_RIGHT)


func _pull(y: float) -> void:
	_to = clampf((y - LIST.position.y) / LIST.size.y, 0.0, 1.0) * _longest()


func _clicked(at: Vector2, right: bool) -> void:
	if chosen != &"":
		if _deal().has_point(at):
			_confirm()
		elif _less().has_point(at):
			amount = maxi(amount - (10 if right else 1), 1)
		elif _more().has_point(at):
			amount = clampi(amount + (10 if right else 1), 1, maxi(most(), 1))
		elif _whole().has_point(at):
			amount = maxi(most(), 1)
		elif not BOX.has_point(at) or right:
			chosen = &""
		return
	if close_rect().has_point(at):
		close()
	elif buy_rect().has_point(at):
		turn(false)
	elif sell_rect().has_point(at):
		turn(true)
	elif order_rect().has_point(at):
		order = (order + 1) % ORDERS.size()
		_fill()
	elif hearts_rect().has_point(at):
		_to_his_page()
	elif Rect2(LIST.end.x + 2, LIST.position.y, 12, LIST.size.y).has_point(at) and _longest() > 0.0:
		_drag = true
		_pull(at.y)
	elif LIST.has_point(at):
		for i in _goods.size():
			if card_rect(i).has_point(at):
				_at = i
				if right:
					trade(_goods[i]["id"], 1)
				else:
					pick(_goods[i]["id"])
				return
	else:
		var kinds := _groups()
		for i in kinds.size():
			if kind_rect(i).has_point(at):
				group = kinds[i]
				_at = 0
				_to = 0.0
				_scroll = 0.0
				_fill()


## The menu's page of the folk, at him.
func _to_his_page() -> void:
	var menu := get_parent().find_children("*", "SettingsMenu", false, false)
	PeoplePage.selected = town.men().find(who)
	close()
	get_tree().call_group(&"conversation", &"close")
	if not menu.is_empty():
		(menu[0] as SettingsMenu).open_at(PeoplePage)


func _process(delta: float) -> void:
	if not visible:
		return
	if who == null or not is_instance_valid(who) or _player == null or _player.is_knocked_out() or who.doing == Townsman.Do.LIE \
			or _player.global_position.distance_to(who.knight.global_position) > 90.0:
		close()
		return
	_t += delta
	_in = minf(_in + delta * 6.0, 1.0)
	modulate.a = _in
	_note_left = maxf(_note_left - delta, 0.0)
	_flash = maxf(_flash - delta, 0.0)
	_scroll = roundf(_to / (CARD.y + BETWEEN.y)) * (CARD.y + BETWEEN.y) # (row by row, like the Book of Items)
	_search.position = _off() + Vector2(172, 38)
	_search.size = Vector2(120, 16)
	_search.visible = chosen == &""
	_look -= delta
	if _look <= 0.0:
		_look = 0.25
		_fill()
	queue_redraw()


# ---------------------------------------------------------------- drawing

func _draw() -> void:
	if who == null or _player == null:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.025, 0.03, 0.55))
	draw_set_transform(_off())
	var band := FRAME.position.x + 10.0 # darker behind the plates, as in the menu
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(band, 0), Vector2(band, 360), Vector2(0, 360)]),
		PackedColorArray([Color(0, 0, 0, 0.6), Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 0.6)]))
	UiFrame.gilded(self, FRAME)
	_draw_cards()
	_draw_head()
	_draw_side()
	_draw_foot()
	if chosen != &"":
		draw_rect(FRAME.grow(-6), Color(0, 0, 0, 0.6))
		_draw_box()


func _over(r: Rect2) -> bool:
	return r.has_point(_mouse) and chosen == &""


func _draw_head() -> void:
	var ribbon := Vector2(FRAME.get_center().x - SettingsMenu.RIBBON.get_width() / 2.0, FRAME.position.y - 9).floor()
	draw_texture(SettingsMenu.RIBBON, ribbon)
	text_mid_plain("%s THE %s" % [who.data.display_name.to_upper(), who.data.trade.to_upper()], Vector2(FRAME.get_center().x, ribbon.y + 11), UiFrame.INK)
	var o := order_rect()
	plate(o, WARM if _over(o) else BOARD, LINE)
	text_mid("BY " + ["KIND", "PRICE", "NAME"][order], o.get_center() + Vector2(0, 3), LIT if _over(o) else CREAM)
	var right := _purse("YOU", _player.inventory.count_of(Settlement.item(Settlement.COIN)), LIST.end.x) - 10.0
	_purse(who.data.display_name.to_upper(), who.person.gold, right)
	dashes(Vector2(LIST.position.x, 59), LIST.size.x)


## Without a shadow: on the banner and on brass.
func text_mid_plain(t: String, at: Vector2, c: Color) -> void:
	UiFrame.text_centered(self, t, at, c, false)


## Whose, a coin, how much, right-aligned; returns where it begins.
func _purse(of: String, gold: int, right: float) -> float:
	text_right(str(gold), Vector2(right, 51), LIT if _flash <= 0.0 or fmod(_flash, 0.2) > 0.1 else GOLD)
	var x := right - UiFrame.width(str(gold)) - 18.0
	draw_texture(_coin, Vector2(x, 40))
	text_right(of, Vector2(x - 2, 51), DIM)
	return x - 2.0 - UiFrame.width(of)


## A pointed plate, as in the menu.
func _plate_at(r: Rect2, label: String, on: bool, picture: Texture2D = null, faint: bool = false) -> void:
	draw_texture(SettingsMenu.TAB_ON if on else SettingsMenu.TAB, r.position, Color(1.35, 1.3, 1.2) if _over(r) and not on and not faint else (Color(0.7, 0.7, 0.7) if faint else Color.WHITE))
	var c := Color("241509") if on else (FAINT if faint else CREAM)
	if picture == null:
		UiFrame.text_centered(self, label, r.get_center() + Vector2(0, 3), c, not on)
		return
	draw_texture(picture, (r.position + Vector2(17, r.size.y / 2.0) - picture.get_size() / 2.0).floor(), Color(0.45, 0.45, 0.45) if faint else Color.WHITE)
	UiFrame.text(self, label, r.position + Vector2(29, 11), c, not on)


func _draw_side() -> void:
	var top := SettingsMenu.TAB_AT
	var x := top.x + 16.0
	x += MenuPage.key_cap(self, _key(&"potion_health"), Vector2(x, top.y - 20)) + 3
	x += MenuPage.key_cap(self, _key(&"potion_stamina"), Vector2(x, top.y - 20)) + 5
	text("BUY / SELL", Vector2(x, top.y - 11), DIM)
	var kinds := _groups()
	for i in kinds.size():
		var r := kind_rect(i)
		var on := kinds[i] == group
		var n := 0
		for k: int in _kinds:
			n += int(_kinds[k]) if kinds[i] == -1 or k == kinds[i] else 0
		if on:
			r.position.x += 6
		_plate_at(r, "EVERYTHING" if kinds[i] == -1 else String(ItemGroups.NAMES[kinds[i]]).to_upper().replace("WEAPONS AND", "WEAPONS &"), on, MenuPage.art("icon_items") if kinds[i] == -1 else _icons.get(kinds[i]) as Texture2D, n == 0 and not on)
	# himself: what he thinks of the hunter, what he saves for
	var h := hearts_rect()
	var lit := _over(h)
	_face(Rect2(h.position + Vector2(4, 4), Vector2(34, 34)), lit)
	var npc := who.data.id
	draw_string(HAND, h.position + Vector2(44, 13), who.data.display_name.capitalize(), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, LIT)
	var liking := town.relations.score(npc)
	for i in 5:
		_heart(h.position + Vector2(44 + i * 9, 18), clampf(absf(liking) / 20.0 - i, 0.0, 1.0), liking < 0.0)
	draw_string(HAND, h.position + Vector2(44, 37), town.relations.level_name(npc), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, GOLD if lit else CREAM)
	_plate_at(close_rect(), "LEAVE", false, MenuPage.art("icon_resume"))


## His head and shoulders out of his figure (PeoplePage draws the same).
func _face(r: Rect2, lit: bool) -> void:
	draw_rect(r, Color("0e0c0b"))
	if who.data.figure:
		var picture := who.data.figure.get_frame_texture(&"idle_south", 0) as AtlasTexture
		draw_texture_rect_region(picture.atlas, r.grow(-1), Rect2(picture.region.position + Vector2(15, 8), Vector2(18, 18)))
	draw_rect(r, GOLD if lit else LINE, false, 1.0)


func _draw_cards() -> void:
	for i in _goods.size():
		var r := card_rect(i)
		if r.position.y < LIST.position.y or r.end.y > LIST.end.y:
			continue
		var it: ItemData = _goods[i]["item"]
		var on := i == _at
		var off: bool = _goods[i]["why"] != ""
		plate(r, BOARD, GOLD if on else LINE)
		if on:
			lit_bar(r.grow(-1), 0.75)
		var pic := Rect2(r.position + Vector2(4, 4), Vector2(36, 36))
		draw_rect(pic, Color("2a2419"))
		draw_rect(pic, GOLD if on else LINE, false, 1.0)
		_picture(it, pic, 2.0, off)
		text(_cut(it.display_name.to_upper(), CARD.x - 52.0), r.position + Vector2(47, 15), DIM if off else LIT)
		draw_texture(_coin, r.position + Vector2(45, 23), Color(0.6, 0.58, 0.55) if off else Color.WHITE)
		var cheap: bool = not selling and int(_goods[i]["price"]) < Settlement.price(_goods[i]["id"])
		text(str(_goods[i]["price"]), r.position + Vector2(63, 34), RED if off and _goods[i]["why"] != "Your bag is full." else (GREEN if cheap else GOLD))
		text_right("%s %s" % ["YOU HAVE" if selling else "LEFT", _short_count(int(_goods[i]["count"]))], Vector2(r.end.x - 7.0, r.position.y + 34), CREAM if on else DIM)
	if _goods.is_empty():
		text_mid("NOTHING HERE", LIST.get_center() - Vector2(0, 10), DIM)
	if _longest() > 0.0:
		var track := Rect2(LIST.end.x + 3, LIST.position.y, 2, LIST.size.y)
		draw_rect(track, LINE)
		var tall := maxf(track.size.y * LIST.size.y / (LIST.size.y + _longest()), 20.0)
		draw_rect(Rect2(track.position + Vector2(0, roundf((track.size.y - tall) * _scroll / _longest())), Vector2(2, tall)), GOLD)


func _picture(it: ItemData, r: Rect2, by: float, faint: bool) -> void:
	if it.icon == null:
		return
	var s := it.icon.get_size()
	s *= by if maxf(s.x, s.y) <= 17.0 else 1.0
	draw_texture_rect(it.icon, Rect2((r.get_center() - s / 2.0).floor(), s), false, Color(0.5, 0.48, 0.46) if faint else Color.WHITE)


func _draw_foot() -> void:
	dashes(Vector2(LIST.position.x, 266), LIST.size.x)
	_plate_at(buy_rect(), "BUY", not selling)
	_plate_at(sell_rect(), "SELL", selling, null, not buys())
	# the keys, and a line about what is chosen, as in the menu
	var list: Array = [["W", ""], ["A", ""], ["S", ""], ["D", "CHOOSE" if chosen == &"" else "HOW MANY"], ["F", "TAKE" if chosen == &"" else ("SELL" if selling else "BUY")], ["ESC", "LEAVE" if chosen == &"" else "BACK"]]
	var wide := 0.0
	for k: Array in list:
		wide += UiFrame.width(k[0]) + 7.0 + (UiFrame.width(k[1]) + 14.0 if k[1] != "" else 2.0)
	var x := FRAME.end.x - wide + 8.0
	for k: Array in list:
		x += MenuPage.key_cap(self, k[0], Vector2(x, FRAME.end.y + 5))
		if k[1] == "":
			x += 2.0
			continue
		text(k[1], Vector2(x + 4, FRAME.end.y + 14), DIM)
		x += UiFrame.width(k[1]) + 14.0
	var hint := SettingsMenu.HINT
	draw_rect(hint, Color(0.02, 0.025, 0.03, 0.9))
	draw_rect(Rect2(hint.position, Vector2(hint.size.x, 1)), GOLD.darkened(0.35))
	draw_rect(Rect2(hint.position + Vector2(0, hint.size.y - 1), Vector2(hint.size.x, 1)), GOLD.darkened(0.55))
	var line := _note
	if _note_left <= 0.0:
		var want := town.minds.dream(who.person)
		line = "%s saves for %s: %d of %d gold." % [who.data.display_name.capitalize(), want[0], mini(who.person.gold, int(want[1])), int(want[1])] if not want.is_empty() else ""
		if not _over(hearts_rect()) and _at < _goods.size():
			line = String(_goods[_at]["why"]) if _goods[_at]["why"] != "" else (_goods[_at]["item"] as ItemData).description
	text(_cut(line.to_upper(), hint.size.x - 20.0), hint.position + Vector2(10, 13), GOLD if _note_left > 0.0 else LIT)


## How many, for how much.
func _draw_box() -> void:
	var row := _row(chosen)
	if row.is_empty():
		return
	var it: ItemData = row["item"]
	var o := BOX.position
	UiFrame.gilded(self, BOX)
	draw_rect(BOX.grow(-6), Color("0b0c0f"))
	draw_texture(UiFrame.RIBBON, Vector2(BOX.get_center().x - UiFrame.RIBBON.get_width() / 2.0, o.y - 9).floor())
	text_mid_plain("SELL" if selling else "BUY", Vector2(BOX.get_center().x, o.y + 2), UiFrame.INK)
	var pic := Rect2(o + Vector2(16, 20), Vector2(54, 54))
	draw_rect(pic, Color("2a2419"))
	draw_rect(pic, GOLD, false, 1.0)
	_picture(it, pic, 3.0, false)
	text(_cut(it.display_name.to_upper(), 168.0), o + Vector2(78, 28), LIT)
	draw_rect(Rect2(o + Vector2(78, 32), Vector2(166, 1)), LINE)
	var y := paragraph(it.description, o + Vector2(78, 44), 166.0, CREAM)
	var good := _good(it)
	if good != "":
		paragraph(good, Vector2(o.x + 78, y + 1), 166.0, GREEN)
	dashes(o + Vector2(14, 108), BOX.size.x - 28)
	var top := most()
	for b: Array in [[_less(), "-", amount > 1], [_more(), "+", amount < top], [_whole(), "ALL", amount < top]]:
		var r: Rect2 = b[0]
		var over: bool = r.has_point(_mouse) and b[2]
		plate(r, WARM if over else BOARD, GOLD if over else LINE)
		text_mid(b[1], r.get_center() + Vector2(0, 3), FAINT if not b[2] else LIT)
	plate(Rect2(o + Vector2(35, 116), Vector2(36, 16)), Color("0a0908"), LINE)
	text_mid(str(amount), o + Vector2(53, 127), LIT)
	var sum := str(amount * int(row["price"]))
	text_right(sum, Vector2(BOX.end.x - 16, o.y + 127), GOLD if top > 0 else RED)
	draw_texture(_coin, Vector2(BOX.end.x - 34 - UiFrame.width(sum), o.y + 116))
	var d := _deal()
	if top > 0:
		draw_texture(SettingsMenu.TAB_ON, d.position, Color(1.15, 1.12, 1.05) if d.has_point(_mouse) else Color.WHITE)
		text_mid_plain("SELL" if selling else "BUY", d.get_center() + Vector2(0, 3), Color("241509"))
	else:
		text_mid(String(row["why"]).to_upper(), d.get_center() + Vector2(0, 3), RED)


## What it does, in a few words.
func _good(it: ItemData) -> String:
	var out: Array[String] = []
	if it.base_damage > 0.0:
		out.append("%d damage" % roundi(it.base_damage))
	for s: StringName in ItemData.STATS:
		if it.stat(s) != 0:
			out.append("%+d %s" % [it.stat(s), String(s)])
	out.append_array(Array(it.charm_lines()))
	if not it.meal.is_empty():
		out.append(it.meal_text())
	elif it.eat_health > 0.0:
		out.append("+%d health" % roundi(it.eat_health))
	return ", ".join(out)


func _short_count(n: int) -> String:
	return str(n) if n < 1000 else "%dK" % (n / 1000)


func _key(action: StringName) -> String:
	var names := MenuPage.keys_of(action)
	return names[0] if not names.is_empty() else "?"


func _heart(at: Vector2, full: float, black: bool = false) -> void:
	const HEART := [".##.##.", "#######", "#######", ".#####.", "..###..", "...#..."]
	for y in 6:
		for x in 7:
			if HEART[y][x] == "#":
				draw_rect(Rect2(at + Vector2(x, y + 1), Vector2.ONE), Color("0a0908"))
				draw_rect(Rect2(at + Vector2(x, y), Vector2.ONE), (Color("7d6a8c") if black else Color("c8483a")) if x < roundi(full * 7.0) else Color("4a3a36"))


func _cut(t: String, most_: float) -> String:
	if UiFrame.width(t) <= most_:
		return t
	while t.length() > 3 and UiFrame.width(t + "...") > most_:
		t = t.left(-1)
	return t.strip_edges() + "..."
