class_name FigurineTradeScreen
extends MenuPage
## Figurines for coin or for figurines (docs/conquest.md): the carver's shelf (buy), the hunter's box (sell), or two boxes side by side
## (swap) with any of the townsfolk who plays. In the menu's style, like the market screen. The deals themselves are ConquestClub's:
## this only asks, and hears by `dealt` what came of it. Opened from the talk; group figurine_trade.

const FRAME := Rect2(6, 22, 628, 290)
const CELL := Vector2(44, 41)
const HAND := FigurineArt.HAND

var mode: StringName = &"buy" ## &"buy", &"sell" or &"swap"
var who: Townsman
var _club: ConquestClub
var _player: Player
var _hidden: Array[CanvasItem] = []
var _mouse := Vector2(-99, -99)
var _spots: Array = []
var _chosen: StringName = &""
var _n: int = 1
var _give: Dictionary = {}
var _get: Dictionary = {}
var _gold: int = 0
var _row: Array[int] = [0, 0]
var _note: String = ""
var _waiting: bool = false
var _t: float = 0.0
var _shine: float = 0.0


func _ready() -> void:
	name = "FigurineTradeScreen"
	add_to_group(&"figurine_trade")
	add_to_group(&"esc_closes")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visible = false
	visibility_changed.connect(func() -> void:
		if not visible:
			_leave())


static func of(tree: SceneTree) -> FigurineTradeScreen:
	return tree.get_first_node_in_group(&"figurine_trade") as FigurineTradeScreen


func is_with(man: Townsman) -> bool:
	return visible and who == man


func open_for(man: Townsman, how: StringName) -> void:
	_player = get_tree().get_first_node_in_group(&"player") as Player
	if visible or _player == null or _player.is_knocked_out():
		return
	who = man
	mode = how
	_club = ConquestClub.of(get_tree())
	if not _club.dealt.is_connected(_on_dealt):
		_club.dealt.connect(_on_dealt)
	_player.set_combat_stance(false, false)
	_player.talking = true
	if not _player.hurt.is_connected(_on_hurt):
		_player.hurt.connect(_on_hurt)
	_clean()
	_note = _club.line({&"buy": "shop", &"sell": "shop_sell", &"swap": "swap"}[how], man.data.id)
	for s: Dictionary in _club.stock if how == &"buy" else []: # (he has seen them now)
		_player.figurines.see(s["id"])
	if how == &"swap":
		for id: StringName in _club.box(man.data.id).owned:
			_player.figurines.see(id)
	_hidden.clear()
	for other in get_parent().get_children():
		var item := other as CanvasItem
		if item and item != self and item.visible and not item is FigurineNews:
			item.visible = false
			_hidden.append(item)
	visible = true


func _clean() -> void:
	_chosen = &""
	_n = 1
	_give = {}
	_get = {}
	_gold = 0
	_waiting = false


func close() -> void:
	visible = false


func _leave() -> void:
	for item in _hidden:
		if is_instance_valid(item):
			item.visible = true
	_hidden.clear()
	if _player:
		_player.talking = false
	who = null


func _on_hurt(_amount: float) -> void:
	if visible:
		close()


func _on_dealt(ok: bool, words: String) -> void:
	if not visible:
		return
	_waiting = false
	if ok:
		_player.play_sound(&"pluck")
		_shine = 1.0
		_clean()
	else:
		_player.play_sound(&"tool_clink")
	_note = words if words != "" else ("Thank you! Take good care of it." if ok else "That does not work now.")


func _purse() -> int:
	return _player.inventory.count_of(Settlement.item(Settlement.COIN))


# ---------------------------------------------------------------- what there is

## Side 0: the hunter's box; 1: the other's shelf or box. [[data, how many can still go], ...]
func _things(side: int) -> Array:
	var out := []
	if side == 1 and mode == &"buy":
		for s in _club.stock:
			out.append([ConquestBook.unit(s["id"]), int(s["n"])])
		return out
	var box: FigurineBox = _player.figurines if side == 0 else _club.box(who.data.id)
	var spare := box.mine() if side == 0 else box.spare()
	for d in ConquestBook.units():
		if int(spare[d.id]) > 0:
			out.append([d, int(spare[d.id]) - int((_give if side == 0 else _get).get(d.id, 0))])
	return out


func _grid(side: int) -> Rect2: # where a side's things stand
	if mode == &"swap":
		return Rect2(16 if side == 0 else 448, 56, 176, 205)
	return Rect2(16, 56, 396, 246)


func _pick(side: int, d: FigurineData, left: int) -> void:
	if mode != &"swap":
		_n = 1 if _chosen != d.id else mini(_n + 1, left)
		_chosen = d.id
		return
	_chosen = d.id
	var list := _give if side == 0 else _get
	if left > 0:
		list[d.id] = int(list.get(d.id, 0)) + 1
		_player.play_sound(&"trunk_knock")


func _put_back(side: int, id: StringName) -> void:
	var list := _give if side == 0 else _get
	list[id] = int(list.get(id, 0)) - 1
	if int(list[id]) <= 0:
		list.erase(id)


func trade() -> void:
	if _waiting or who == null:
		return
	match mode:
		&"buy":
			if _chosen != &"":
				_waiting = true
				_club.deal(&"buy", who.data.id, {}, {_chosen: _n}, 0, _player)
		&"sell":
			if _chosen != &"":
				_waiting = true
				_club.deal(&"sell", who.data.id, {_chosen: _n}, {}, 0, _player)
		&"swap":
			_waiting = true
			_club.deal(&"swap", who.data.id, _give.duplicate(), _get.duplicate(), _gold, _player)


# ---------------------------------------------------------------- mouse and keys

func _off() -> Vector2:
	return ((size - Vector2(640, 360)) / 2.0).floor()


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	_shine = maxf(_shine - delta * 1.5, 0.0)
	if who == null or not is_instance_valid(who) or _player.is_knocked_out() or _player.global_position.distance_to(who.knight.global_position) > 160.0:
		close()
		return
	who.listen()
	if Coop.guest() and fmod(_t, 6.0) < delta:
		Coop.ask(&"talk", [who.data.id])
	queue_redraw()


func _spot(r: Rect2, what: Callable, other: Callable = Callable()) -> bool:
	_spots.append([r, what, other])
	return r.has_point(_mouse)


func _gui_input(event: InputEvent) -> void:
	accept_event()
	if event is InputEventMouse:
		_mouse = (event as InputEventMouse).position - _off()
	var mb := event as InputEventMouseButton
	if mb == null or not mb.pressed:
		return
	if mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		var side := 1 if mode == &"swap" and _mouse.x > 320 else 0
		_row[side] = maxi(_row[side] + (1 if mb.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1), 0)
		return
	for k in range(_spots.size() - 1, -1, -1):
		if (_spots[k][0] as Rect2).has_point(_mouse):
			var act_: Callable = _spots[k][1] if mb.button_index == MOUSE_BUTTON_LEFT else _spots[k][2]
			if act_.is_valid():
				act_.call()
			return


func _input(event: InputEvent) -> void:
	if not visible or not event.is_pressed() or event is InputEventMouse:
		return
	get_viewport().set_input_as_handled()
	if event.is_action_pressed(&"pause"):
		close()
	elif event.is_action_pressed(&"interact") or event.is_action_pressed(&"ui_accept"):
		trade()


# ---------------------------------------------------------------- drawing

func _plate_at(r: Rect2, label: String, on: bool, what: Callable, dead: bool = false) -> void:
	var over := not dead and _spot(r, what)
	draw_texture(SettingsMenu.TAB_ON if on and not dead else SettingsMenu.TAB, r.position, Color(0.55, 0.52, 0.5) if dead else (Color(1.3, 1.25, 1.15) if over else Color.WHITE))
	UiFrame.text_centered(self, label, r.get_center() + Vector2(0, 3), Color("241509") if on and not dead else (FAINT if dead else CREAM), not on or dead)


func _draw() -> void:
	if who == null or _player == null:
		return
	_spots.clear()
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.025, 0.03, 0.62))
	draw_set_transform(_off())
	UiFrame.gilded(self, FRAME)
	var ribbon := Vector2(320 - SettingsMenu.RIBBON.get_width() / 2.0, FRAME.position.y - 9).floor()
	draw_texture(SettingsMenu.RIBBON, ribbon)
	UiFrame.text_centered(self, {&"buy": "FIGURINES", &"sell": "SELL FIGURINES", &"swap": "TRADE FIGURINES"}[mode], Vector2(320, ribbon.y + 11), UiFrame.INK, false)
	var coin := Settlement.item(Settlement.COIN)
	draw_texture_rect(coin.icon, Rect2(576, 34, 12, 12), false)
	text(str(_purse()), Vector2(591, 44), GOLD)
	if mode == &"swap":
		_draw_swap()
	else:
		_draw_shop()
	_draw_hint()


func _draw_cell(d: FigurineData, r: Rect2, n: int, on: bool, note: String = "", dead: bool = false) -> void:
	var over := r.has_point(_mouse)
	plate(r, Color(0.45, 0.29, 0.14, 0.9) if on else (Color(0.2, 0.17, 0.13, 0.9) if over else Color(0.03, 0.035, 0.045, 0.75)), GOLD if on else FigurineArt.RARITY[d.rarity].darkened(0.45))
	draw_texture_rect_region(FigurineArt.tex(String(d.id) + "_carved"), Rect2(r.position + Vector2(roundf((r.size.x - 42) / 2.0), 0), Vector2(42, 37)), Rect2(6, 2, 42, 37), Color(0.4, 0.38, 0.36) if dead else Color.WHITE)
	if n > 1:
		text_right("x%d" % n, r.position + Vector2(r.size.x - 2, 9), CREAM)
	if note != "":
		text_mid(note, Vector2(r.get_center().x, r.end.y - 3), GOLD if not dead else RED)


func _draw_shop() -> void:
	var g := _grid(0)
	FigurineArt.write(self, "%s: %s" % [_club.town.minds.called(who.data.id), _note], Vector2(18, 50), 14, LIT)
	var side := 1 if mode == &"buy" else 0
	var all := _things(side)
	var cols := 8
	var cell := Vector2(49, 54) if mode == &"sell" else Vector2(98, 80)
	if mode == &"buy":
		cols = 4
	var rows := int(g.size.y / cell.y)
	_row[0] = clampi(_row[0], 0, maxi(ceili(all.size() / float(cols)) - rows, 0))
	for i in cols * rows:
		var k := _row[0] * cols + i
		if k >= all.size():
			break
		var d: FigurineData = all[k][0]
		var r := Rect2(g.position + Vector2(i % cols, i / cols) * cell, cell - Vector2(3, 3))
		var cost := _club.price_here(d.id) if mode == &"buy" else _club.pays(d.id)
		_spot(r, _pick.bind(side, d, all[k][1]))
		if mode == &"buy":
			plate(r, Color(0.45, 0.29, 0.14, 0.9) if d.id == _chosen else (Color(0.2, 0.17, 0.13, 0.9) if r.has_point(_mouse) else Color(0.03, 0.035, 0.045, 0.75)), GOLD if d.id == _chosen else FigurineArt.RARITY[d.rarity].darkened(0.4))
			FigurineArt.carved(self, d.id, r.position + Vector2(18, 12))
			FigurineArt.write_mid(self, d.display_name, r.position + Vector2(r.size.x / 2.0, 12), 13, FigurineArt.RARITY[d.rarity].lightened(0.2))
			text(str(cost), r.position + Vector2(18, r.size.y - 6), GOLD if cost <= _purse() else RED)
			draw_texture_rect(Settlement.item(Settlement.COIN).icon, Rect2(r.position + Vector2(5, r.size.y - 15), Vector2(10, 10)), false)
			if int(all[k][1]) > 1:
				text_right("x%d" % all[k][1], r.position + Vector2(r.size.x - 4, r.size.y - 6), CREAM)
			if _player.figurines.count(d.id) == 0:
				text_right("NEW", r.position + Vector2(r.size.x - 4, 24), Color("a6dc84"))
		else:
			_draw_cell(d, r, all[k][1], d.id == _chosen, str(cost))
	if all.is_empty():
		paragraph("Nothing left. New ones come in a few days.", g.position + Vector2(8, 24), 300, DIM)
	_draw_card(Rect2(422, 56, 204, 186), ConquestBook.unit(_chosen) if _chosen != &"" else _under(all, g, cols, cell))
	if _chosen == &"":
		return
	var left := 0
	for e: Array in all:
		if (e[0] as FigurineData).id == _chosen:
			left = e[1]
	if left <= 0:
		_chosen = &""
		return
	_n = clampi(_n, 1, left)
	var each := _club.price_here(_chosen) if mode == &"buy" else _club.pays(_chosen)
	var sum := each * _n
	var can := sum <= (_purse() if mode == &"buy" else int(who.person.gold))
	_step(Vector2(440, 252), str(_n), func(by: int) -> void: _n = clampi(_n + by, 1, left))
	text("%d GOLD" % sum, Vector2(530, 262), GOLD if can else RED)
	if mode == &"sell" and not can:
		text_right("HE HAS ONLY %d" % who.person.gold, Vector2(624, 274), RED)
	_plate_at(Rect2(459, 282, 130, 16), "BUY" if mode == &"buy" else "SELL", true, trade, not can or _waiting)


func _under(all: Array, g: Rect2, cols: int, cell: Vector2) -> FigurineData:
	for i in all.size():
		if Rect2(g.position + Vector2(i % cols, i / cols - _row[0]) * cell, cell - Vector2(3, 3)).has_point(_mouse):
			return all[i][0]
	return null


## < 3 >
func _step(at: Vector2, words: String, by: Callable) -> void:
	for i in 2:
		var r := Rect2(at + Vector2(0 if i == 0 else 66, 0), Vector2(14, 14))
		plate(r, Color(0.03, 0.035, 0.045, 0.75), GOLD if _spot(r, by.bind(-1 if i == 0 else 1), by.bind(-10 if i == 0 else 10)) else LINE)
		text_mid("-" if i == 0 else "+", r.get_center() + Vector2(0, 3), CREAM)
	text_mid(words, at + Vector2(40, 10), LIT)


func _draw_card(r: Rect2, d: FigurineData) -> void:
	plate(r, Color(0.03, 0.035, 0.045, 0.75), FigurineArt.RARITY[d.rarity].darkened(0.4) if d else LINE)
	if d == null:
		paragraph("Point at a figurine to look at it. Click to choose it." if mode != &"swap" else "Click figurines on both sides. He says what he thinks of it.", r.position + Vector2(8, 16), r.size.x - 16, DIM)
		return
	var x := r.position.x + 8
	var y := r.position.y
	FigurineArt.write(self, d.display_name, Vector2(x, y + 15), 16, FigurineArt.RARITY[d.rarity].lightened(0.25))
	text_right("YOU HAVE %d" % _player.figurines.count(d.id), Vector2(r.end.x - 7, y + 13), DIM)
	FigurineArt.gem(self, Vector2(x + 4, y + 24), d.rarity)
	text("%s, %s" % [FigurineData.RARITY_NAMES[d.rarity].to_upper(), d.role_name().to_upper()], Vector2(x + 12, y + 27), CREAM)
	text(" + ".join(d.factions().map(func(f: StringName) -> String: return FigurineData.FACTIONS[f])).to_upper(), Vector2(x, y + 38), DIM)
	text_right("%d POINT%s" % [d.cost, "S" if d.cost != 1 else ""], Vector2(r.end.x - 7, y + 38), GOLD)
	var arms := ConquestPairs.of_unit(d)
	for i in arms.size():
		FigurineArt.emblem(self, arms[i], Vector2(r.end.x - 7 - (arms.size() - i) * 15, y + 15))
	var facts := FigurineArt.facts(d)
	for i in facts.size():
		var at := Vector2(x + (i % 2) * 98, y + 51 + (i / 2) * 10)
		text(String(facts[i][0]).to_upper().replace(" A SECOND", "/S"), at, DIM)
		text_right(facts[i][1], at + Vector2(88, 0), CREAM)
	y += 105
	if d.ability:
		text(d.ability.display_name.to_upper(), Vector2(x, y), Color("8fbf6a"))
		y = paragraph(d.ability.words, Vector2(x, y + 11), r.size.x - 14, CREAM) + 1
	if y < r.end.y - 22:
		y = paragraph("+ " + d.strengths(), Vector2(x, y), r.size.x - 14, Color("8fbf6a").darkened(0.1))
	if y < r.end.y - 14:
		paragraph("- " + d.weaknesses(), Vector2(x, y), r.size.x - 14, RED)


func _draw_swap() -> void:
	var npc := who.data.id
	FigurineArt.write(self, "Your box", Vector2(18, 50), 15, ConquestBoardView.MINE.lightened(0.25))
	var name_ := "%s's box" % _club.town.minds.called(npc)
	FigurineArt.write(self, name_, Vector2(450, 50), 15, ConquestBoardView.THEIRS.lightened(0.25))
	for side in 2:
		var g := _grid(side)
		var all := _things(side)
		_row[side] = clampi(_row[side], 0, maxi(ceili(all.size() / 4.0) - 5, 0))
		for i in 20:
			var k := _row[side] * 4 + i
			if k >= all.size():
				break
			var d: FigurineData = all[k][0]
			var r := Rect2(g.position + Vector2(i % 4, i / 4) * CELL, CELL - Vector2(2, 2))
			_spot(r, _pick.bind(side, d, all[k][1]))
			if r.has_point(_mouse):
				_chosen = d.id
			_draw_cell(d, r, all[k][1], false, "", int(all[k][1]) <= 0)
			if side == 1 and d.id in _club.profile(npc).favourites:
				for row: Array in [[0, 1, 2], [0, 4, 2], [1, 0, 7], [2, 0, 7], [3, 1, 5], [4, 2, 3], [5, 3, 1]]:
					draw_rect(Rect2(r.position + Vector2(3 + row[1], 3 + row[0]), Vector2(row[2], 1)), Color("c8453a"))
	# the two heaps
	for side in 2:
		var y := 56.0 + side * 60.0
		text("YOU GIVE" if side == 0 else "YOU GET", Vector2(202, y + 6), GOLD)
		plate(Rect2(200, y + 10, 240, 42))
		var i := 0
		var list := _give if side == 0 else _get
		for id: StringName in list:
			if i > 4:
				break
			var r := Rect2(202 + i * 47, y + 12, 45, 38)
			_spot(r, _put_back.bind(side, id), _put_back.bind(side, id))
			if r.has_point(_mouse):
				_chosen = id
			_draw_cell(ConquestBook.unit(id), r, list[id], false)
			i += 1
	text("GOLD YOU GIVE" if _gold >= 0 else "GOLD YOU GET", Vector2(202, 186), CREAM)
	_step(Vector2(330, 176), str(absi(_gold)), func(by: int) -> void: _gold = clampi(_gold + by * 5, -int(who.person.gold), _purse()))
	var said := _club.judge(npc, _give, _get, _gold, Coop.me.my_id if Coop.guest() else Relations.ME)
	var words := _note
	if not (_give.is_empty() and _get.is_empty()):
		words = {"deal": "He nods.", "deal_low": "He shakes his head. He wants more.", "deal_loved": "He holds that one tight. It is his favourite.", "deal_army": "He needs some of them for his own army.", "deal_poor": "He does not have so much gold."}.get(said[1], "He does not want to trade.")
	FigurineArt.passage(self, words, Vector2(202, 208), 238, 14, Color("a6dc84") if said[0] else LIT)
	var have := 0.0 # how far the scale has tipped
	if not _get.is_empty() and not said[0] and said[1] == "deal_low":
		var asks := 0.0
		for id: StringName in _get:
			asks += _club.holds_dear(npc, id) * int(_get[id])
		have = clampf(1.0 - float(said[2]) / maxf(asks, 1.0), 0.0, 0.98)
	elif said[0]:
		have = 1.0
	draw_rect(Rect2(202, 230, 236, 6), Color("0a0908"))
	draw_rect(Rect2(203, 231, roundf(234.0 * have), 4), Color("8fbf6a") if said[0] else Color("c8963a"))
	_plate_at(Rect2(206, 244, 113, 16), "TRADE", true, trade, _waiting or (_give.is_empty() and _get.is_empty()))
	_plate_at(Rect2(318, 244, 104, 16), "TAKE BACK", false, _clean)
	var d := ConquestBook.unit(_chosen) if _chosen != &"" else null
	plate(Rect2(16, 266, 610, 38), Color(0.03, 0.035, 0.045, 0.75), FigurineArt.RARITY[d.rarity].darkened(0.4) if d else LINE)
	if d:
		FigurineArt.write(self, d.display_name, Vector2(24, 280), 15, FigurineArt.RARITY[d.rarity].lightened(0.25))
		text("%s %s, %d POINT%s" % [FigurineData.RARITY_NAMES[d.rarity].to_upper(), d.role_name().to_upper(), d.cost, "S" if d.cost != 1 else ""], Vector2(24, 296), CREAM)
		text("HEALTH %d   DAMAGE %s   ARMOR %s   REACH %d" % [roundi(d.health), str(snappedf(d.damage, 0.1)), str(snappedf(d.armor, 0.1)), d.attack_range], Vector2(190, 279), DIM)
		if d.ability:
			paragraph("%s: %s" % [d.ability.display_name, d.ability.words], Vector2(190, 290), 430, Color("8fbf6a"))
	else:
		text("CLICK FIGURINES ON BOTH SIDES. A HEART MARKS HIS FAVOURITES.", Vector2(24, 289), DIM)


func _draw_hint() -> void:
	var h := SettingsMenu.HINT
	draw_rect(h, Color(0.02, 0.025, 0.03, 0.9))
	draw_rect(Rect2(h.position, Vector2(h.size.x, 1)), GOLD.darkened(0.35))
	draw_rect(Rect2(h.position + Vector2(0, h.size.y - 1), Vector2(h.size.x, 1)), GOLD.darkened(0.55))
	text(({&"buy": "New figurines come every %d days." % ConquestBook.rules().stock_days, &"sell": "He pays about a third of the price.", &"swap": "Right click + or - for bigger steps."}[mode] as String).to_upper(), h.position + Vector2(10, 13), LIT)
	var x := h.end.x - 10.0
	for k: Array in [["ESC", "LEAVE"], ["F", {&"buy": "BUY", &"sell": "SELL", &"swap": "TRADE"}[mode]]]:
		x -= UiFrame.width(k[1])
		text(k[1], Vector2(x, h.position.y + 13), DIM)
		x -= UiFrame.width(k[0]) + 11.0
		MenuPage.key_cap(self, k[0], Vector2(x, h.position.y + 4))
		x -= 10.0
