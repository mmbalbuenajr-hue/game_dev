class_name ConquestBookScreen
extends Control
## The book of figurines (docs/conquest.md "The book"): an old leather book that fills the screen. Its ribbons lead to the
## collection, his armies, the bonuses, what came of his matches and how the game goes. Opened from the menu's page Crown &
## Conquest, from a table in the town, or from the talk with the carver. Everything about the figurines is read from their
## Resources, so new ones need no work here. Only what is on the open pages is drawn.
## Mouse, or A / D pages, Q / E ribbons, W / S the list, F, Esc. Group conquest_book.

const SECTIONS: Array[String] = ["Collection", "Armies", "Bonuses", "Matches", "How to play"]
const BOOK := Vector2(12, 22)
const LEFT := Rect2(30, 38, 278, 292)
const RIGHT := Rect2(334, 38, 276, 292)
const COLS := 6
const ROWS := 5
const CELL := Vector2(46, 42)
const GRID_AT := Vector2(31, 92)
const INK := FigurineArt.INK
const SOFT := FigurineArt.INK_SOFT
const RED := FigurineArt.INK_RED
const GREEN := FigurineArt.INK_GREEN
const ROLE_CYCLE := 12
const OWN: Array[String] = ["All", "I have", "I need", "Favourites", "New"]
const PAGES: Array = [ # how to play: [title, words, figurines shown]
	["What it is", "Two armies of small figurines stand on a board. When both players are ready, the figurines wake up and fight alone. You can not help them now! So think well before.", [&"swordsman", &"goblin_grunt", &"wolf"]],
	["Your figurines", "You begin with twelve. They are yours for ever. You never lose one in a game, not even when you lose. Buy more from Ansel, the carver, or trade with the people in the town.", [&"militia", &"royal_guard", &"longbowman", &"frost_knight", &"moonfang", &"hollow_king"]],
	["Points", "An army has at most 12 figurines and 25 points. A common one costs 1 point, a mythic one 7. A strong army is not always one with the best figurines. Five good friends beat one big hero.", [&"spearman", &"spearman", &"spearman", &"spearman", &"ember_knight"]],
	["Where to stand", "You have three rows. Guardians go in front: they take the blows. Archers and healers go behind them. Do not put all in one place: a fire pot burns everybody who stands close together.", [&"shield_bearer", &"halberdier", &"foot_archer", &"battle_cleric"]],
	["Who beats whom", "Spears stop riders and monsters. Riders catch archers. Assassins jump to the weak ones at the back. Archers are good against slow spears. Look at the strengths and weaknesses in this book.", [&"pikeman", &"royal_cavalry", &"foot_archer", &"scout"]],
	["Abilities", "The yellow bar is energy. It grows with time, with every hit, and when a figurine is hurt. When it is full, the figurine uses its ability. Some abilities wait for their moment and need no energy. Look at the page of a figurine and click on What it can do: you see it at work.", [&"fire_acolyte", &"battle_priest", &"thunder_shaman"]],
	["Bonuses", "Every figurine has a people and a class, each with a coat of arms. Same coat of arms: they belong together. When it shines gold in your box, that figurine brings a bonus now. With two, four or six different ones the army does something new: the pack chooses its prey, the dead get up, roots grow. Two of the same figurine count only once. See it on the page Bonuses.", [&"goblin_grunt", &"goblin_archer", &"goblin_spearman", &"orc_warrior"]],
	["The ground", "Many figurines change the ground. Mud, webs and roots hold feet. Mushrooms and holy ground heal. Thorns, pikes and pillars are walls: enemies must walk around them, but arrows fly over. An axe cuts walls down. Red ground that shakes? Something comes up there. Get away!", [&"thorn_matriarch", &"mushroom_keeper", &"skeletal_pikeman", &"woodcutter"]],
	["What meets what", "Fire on acid or mushrooms makes a hot cloud. Fire on ice makes steam. A very cold enemy cracks under a heavy hit. Mud makes roots hold longer, but quick feet run through it. Old stones stop magic, not steel. Poison stops healing. A fire pot is worst for those who stand close together. Guardians catch who jumps past them.", [&"goblin_alchemist", &"ember_monk", &"grave_hound", &"candle_keeper"]],
	["Think ahead", "You never see the other army before the fight. So guess! Each people beats the next two on the wheel and fears the two before it. Or play it safe: a Free Company has no weak side.", []],
	["How to win", "The last army that stands wins. If both fall together, it is a draw. When the time is over, the army with more strength left wins. You need no king. But a good leader helps!", [&"village_champion", &"shield_captain", &"crownless_king"]],
	["Play!", "Talk to the people in the town and ask them. They have more time in the evening. They also play against each other: go to their table and watch. Other hunters in your world? Ask them on the menu page PLAY TOGETHER.", [&"peasant_levy", &"trapper", &"war_hound"]],
]

var section: int = 0
var page: int = 0
var chosen: StringName = &""
var f_rarity: int = -1
var f_role: int = -1
var f_faction: int = -1
var f_cost: int = -1
var f_own: int = 0
var _word: LineEdit
var _name: LineEdit
var _player: Player
var _hidden: Array[CanvasItem] = []
var _spots: Array = [] # [rect, what to do]: made while drawing
var _mouse := Vector2(-99, -99)
var _t: float = 0.0
var _turn: float = 1.0 # 0 .. 1: a page is turning
var _back: bool = false
var _list: Array[FigurineData] = []
var _view: ConquestBoardView
var _stage: ConquestBoardView ## where an ability or a bonus is shown, alive (ConquestDemo)
var _demo := ConquestDemo.new()
var _stage_at := Vector2.ZERO
var _wants: Resource = null # what the open page wants to have shown
var _how: bool = false # a figurine's page: its ability, not its numbers
var _watch: bool = true # a bonus's page: the show, not who belongs to it
var _hand: StringName = &""
var _from := Vector2i(-1, -1)
var _held: bool = false
var _pressed := Vector2.ZERO
var _row: int = 0
var _note: String = ""
var _note_left: float = 0.0
var _bonus: int = 0
var _sure: bool = false
var _over := Control.new()


func _ready() -> void:
	name = "ConquestBookScreen"
	add_to_group(&"conquest_book")
	add_to_group(&"esc_closes")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visible = false
	_word = _line_edit("name...")
	_word.text_changed.connect(func(_s: String) -> void:
		page = 0
		_find())
	_name = _line_edit("")
	_name.text_submitted.connect(func(s: String) -> void:
		box().rename_army(s)
		_name.release_focus()
		_name.visible = false)
	_view = ConquestBoardView.new()
	_view.rules = _small_rules()
	_view.visible = false
	add_child(_view)
	_stage = ConquestBoardView.new()
	_stage.rules = ConquestDemo.rules()
	_stage.visible = false
	add_child(_stage)
	_over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_over.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_over.draw.connect(_draw_over)
	add_child(_over)
	visibility_changed.connect(func() -> void:
		if not visible:
			_leave())


static func of(tree: SceneTree) -> ConquestBookScreen:
	return tree.get_first_node_in_group(&"conquest_book") as ConquestBookScreen


func _line_edit(hint: String) -> LineEdit:
	var e := LineEdit.new()
	e.placeholder_text = hint
	e.max_length = 18
	e.flat = true
	e.visible = false
	e.add_theme_font_override(&"font", FigurineArt.HAND)
	e.add_theme_font_size_override(&"font_size", 13)
	e.add_theme_color_override(&"font_color", INK)
	e.add_theme_color_override(&"font_placeholder_color", Color(SOFT, 0.7))
	e.add_theme_color_override(&"caret_color", INK)
	e.add_theme_stylebox_override(&"normal", StyleBoxEmpty.new())
	e.add_theme_stylebox_override(&"focus", StyleBoxEmpty.new())
	add_child(e)
	return e


## His three rows and the one before them (an even number, so that the hexagons lie as on the real board).
static func _small_rules() -> ConquestRules:
	var r := ConquestBook.rules().duplicate() as ConquestRules
	r.board = Vector2i(r.board.x, r.deploy_rows + 1 + (r.deploy_rows + 1) % 2)
	return r


func box() -> FigurineBox:
	return _player.figurines


func open(at: int = 0) -> void:
	_player = get_tree().get_first_node_in_group(&"player") as Player
	if visible or _player == null or _player.is_knocked_out() or _player.talking:
		return
	section = at
	page = 0
	_player.set_combat_stance(false, false)
	_player.talking = true
	if not _player.hurt.is_connected(_on_hurt):
		_player.hurt.connect(_on_hurt)
	_hidden.clear()
	for other in get_parent().get_children():
		var item := other as CanvasItem
		if item and item != self and item.visible and not item is FigurineNews:
			item.visible = false
			_hidden.append(item)
	visible = true
	_show_section()
	_player.play_sound(&"grass_rustle")


func close() -> void:
	visible = false


func _leave() -> void:
	for item in _hidden:
		if is_instance_valid(item):
			item.visible = true
	_hidden.clear()
	if _player:
		_player.talking = false


func _on_hurt(_amount: float) -> void:
	if visible:
		close()


func _show_section() -> void:
	_hand = &""
	_sure = false
	_name.visible = false
	_word.visible = section == 0
	_view.visible = section == 1
	_find()
	if section == 1:
		_army_changed()
	queue_redraw()


func turn_to(at: int) -> void:
	if at == section:
		return
	_back = at < section
	section = posmod(at, SECTIONS.size())
	page = 0
	_row = 0
	_page_turns()
	_show_section()


func _page_turns() -> void:
	_turn = 0.0
	_player.play_sound(&"leaves_rustle")


func leaf(by: int) -> void:
	var last := _last_page()
	var to := clampi(page + by, 0, last)
	if to != page:
		_back = by < 0
		page = to
		_page_turns()
		queue_redraw()


func _last_page() -> int:
	match section:
		0:
			return maxi(ceili(_list.size() / float(COLS * ROWS)) - 1, 0)
		4:
			return ceili(PAGES.size() / 2.0) - 1
	return 0


# ---------------------------------------------------------------- the collection

func _find() -> void:
	_list.clear()
	if _player == null:
		return
	var word := _word.text.strip_edges().to_lower()
	var fresh := {}
	for s: Dictionary in box().story.slice(0, 12):
		if s["how"] != &"starter":
			fresh[s["id"]] = true
	for d in ConquestBook.units():
		var has := box().count(d.id) > 0
		if (f_rarity >= 0 and d.rarity != f_rarity) or (f_role >= 0 and d.role != f_role) or (f_faction >= 0 and not FigurineData.FACTIONS.keys()[f_faction] in d.factions()) or (f_cost > 0 and d.cost != f_cost):
			continue
		if (f_own == 1 and not has) or (f_own == 2 and has) or (f_own == 3 and not d.id in box().favourites) or (f_own == 4 and not fresh.has(d.id)):
			continue
		if word != "" and not (d.display_name.to_lower().contains(word) and _is_known(d)):
			continue
		_list.append(d)
	page = clampi(page, 0, _last_page())
	queue_redraw()


## May he read its name? (ConquestRules.show_unknown)
func _is_known(d: FigurineData) -> bool:
	return box().count(d.id) > 0 or box().seen.has(d.id) or ConquestBook.rules().show_unknown


# ---------------------------------------------------------------- his armies

func _army_changed() -> void:
	_view.clear()
	_view.cover = 0.0
	_view.show_army(box().army(), 0)


func _own_cell(at: Vector2) -> Vector2i:
	var c := _view.square_at(at - _view.position)
	return ConquestDeployment.own_cell(c, 0, _view.rules) if c.x >= 0 else c


func _drop(dragged: bool) -> void:
	var id := _hand
	var cell := _own_cell(_mouse)
	var army := box().army()
	var rules := ConquestBook.rules()
	_hand = &""
	if cell.x < 0:
		box().changed.emit()
		return
	var other: StringName = &""
	if army.at(cell) >= 0:
		other = army.units[army.at(cell)]["id"]
		army.units.remove_at(army.at(cell))
	var why := ConquestDeployment.why_not(army, id, cell, rules, box().spare())
	if why == "":
		army.units.append({"id": id, "cell": cell})
		_player.play_sound(&"trunk_knock")
	else:
		_say(why)
		if _from.x >= 0 and other == &"":
			army.units.append({"id": id, "cell": _from})
	if other != &"":
		if why != "":
			army.units.append({"id": other, "cell": cell})
		elif _from.x >= 0:
			army.units.append({"id": other, "cell": _from})
	if why == "" and _from.x < 0 and not dragged and int(box().spare().get(id, 0)) > army.count_of(id):
		_hand = id
	_from = Vector2i(-1, -1)
	_army_changed()


func _owned() -> Array[FigurineData]:
	var out: Array[FigurineData] = []
	for d in ConquestBook.units():
		if box().count(d.id) > 0:
			out.append(d)
	return FigurineSort.sorted(out, _pairs_of(box().army()))


func _say(what: String) -> void:
	_note = what
	_note_left = 4.0


# ---------------------------------------------------------------- mouse and keys

func _off() -> Vector2:
	return ((size - Vector2(640, 360)) / 2.0).floor()


func _process(delta: float) -> void:
	if not visible:
		return
	if _player == null or _player.is_knocked_out():
		close()
		return
	_t += delta
	_turn = minf(_turn + delta * 3.2, 1.0)
	_note_left = maxf(_note_left - delta, 0.0)
	_view.position = _off() + Vector2(RIGHT.position.x - 2, RIGHT.position.y + 26)
	_word.position = _off() + Vector2(LEFT.position.x + 206, LEFT.position.y + 21)
	_word.size = Vector2(76, 16)
	_view.over = _view.square_at(_mouse + _off() - _view.position) if section == 1 else Vector2i(-1, -1)
	if section == 1:
		_view.fits = []
		if _hand != &"":
			for y in _view.rules.deploy_rows:
				for x in _view.rules.board.x:
					if ConquestDeployment.why_not(box().army(), _hand, Vector2i(x, y), ConquestBook.rules(), box().spare()) == "":
						_view.fits.append(ConquestDeployment.on_board(Vector2i(x, y), 0, _view.rules))
	_stage.visible = _wants != null and _turn >= 1.0
	_stage.position = (_off() + _stage_at).round()
	if _stage.visible:
		_demo.show(_wants, _stage, delta)
	_over.size = size
	_over.queue_redraw()
	queue_redraw()


func _spot(r: Rect2, what: Callable) -> bool:
	_spots.append([r, what])
	return r.has_point(_mouse)


func _gui_input(event: InputEvent) -> void:
	accept_event()
	if event is InputEventMouse:
		_mouse = (event as InputEventMouse).position - _off()
	var mb := event as InputEventMouseButton
	if mb == null:
		return
	if not mb.pressed:
		if _held and mb.button_index == MOUSE_BUTTON_LEFT:
			_held = false
			if _hand != &"" and _pressed.distance_to(_mouse) > 6.0:
				_drop_at(true)
		return
	match mb.button_index:
		MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_UP:
			_wheel(1 if mb.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1)
		MOUSE_BUTTON_RIGHT:
			if section == 1:
				var cell := _own_cell(_mouse + _off())
				if _hand != &"":
					_hand = &""
				elif cell.x >= 0 and box().army().at(cell) >= 0:
					box().army().units.remove_at(box().army().at(cell))
					_army_changed()
		MOUSE_BUTTON_LEFT:
			_word.release_focus()
			_pressed = _mouse
			if section == 1 and _own_cell(_mouse + _off()).x >= 0:
				if _hand != &"":
					_drop_at(false)
				else:
					var i := box().army().at(_own_cell(_mouse + _off()))
					if i >= 0:
						_held = true
						_hand = box().army().units[i]["id"]
						_from = box().army().units[i]["cell"]
						box().army().units.remove_at(i)
						_army_changed()
				return
			for k in range(_spots.size() - 1, -1, -1):
				if (_spots[k][0] as Rect2).has_point(_mouse):
					(_spots[k][1] as Callable).call()
					return
			_hand = &""


func _drop_at(dragged: bool) -> void:
	_mouse += _off() # (the board view counts from the screen's corner)
	_drop(dragged)
	_mouse -= _off()


func _wheel(by: int) -> void:
	match section:
		0, 4:
			leaf(by)
		1:
			_row = clampi(_row + by, 0, maxi(ceili(_owned().size() / 6.0) - 4, 0))
		2:
			_bonus = clampi(_bonus + by, 0, ConquestBook.synergies().size() - 1)


func _input(event: InputEvent) -> void:
	if not visible or not event.is_pressed() or event is InputEventMouse:
		return
	if _word.has_focus() or _name.has_focus():
		if event.is_action_pressed(&"pause"):
			_word.release_focus()
			_name.release_focus()
			_name.visible = false
			get_viewport().set_input_as_handled()
		return
	get_viewport().set_input_as_handled()
	if event.is_action_pressed(&"pause"):
		if _hand != &"":
			_hand = &""
		else:
			close()
	elif event.is_action_pressed(&"move_right"):
		leaf(1)
	elif event.is_action_pressed(&"move_left"):
		leaf(-1)
	elif event.is_action_pressed(&"potion_stamina"):
		turn_to((section + 1) % SECTIONS.size())
	elif event.is_action_pressed(&"potion_health"):
		turn_to(posmod(section - 1, SECTIONS.size()))
	elif event.is_action_pressed(&"move_down"):
		_wheel(1)
	elif event.is_action_pressed(&"move_up"):
		_wheel(-1)
	elif event.is_action_pressed(&"interact") and chosen != &"" and section == 0 and box().count(chosen) > 0:
		box().toggle_favourite(chosen)


# ---------------------------------------------------------------- drawing

func write(t: String, at: Vector2, tall: int = 13, c: Color = INK) -> void:
	FigurineArt.write(self, t, at, tall, c)


func write_right(t: String, at: Vector2, tall: int = 13, c: Color = INK) -> void:
	FigurineArt.write(self, t, at - Vector2(FigurineArt.wide(t, tall), 0), tall, c)


func head(t: String, at: Vector2, width: float, tall: int = 18) -> void:
	write(t, at, tall, RED)
	rule_(at + Vector2(0, 4), width)


## A drawn line with a small lozenge in the middle.
func rule_(at: Vector2, width: float) -> void:
	draw_rect(Rect2(at, Vector2(width, 1)), Color(SOFT, 0.55))
	var m := at + Vector2(width / 2.0, 0.5)
	draw_colored_polygon(PackedVector2Array([m + Vector2(-4, 0), m + Vector2(0, -3), m + Vector2(4, 0), m + Vector2(0, 3)]), Color(RED, 0.8))


## Words one can press, underlined with ink.
func press(t: String, at: Vector2, what: Callable, on: bool = false, tall: int = 13, dead: bool = false) -> float:
	var w := FigurineArt.wide(t, tall)
	var r := Rect2(at + Vector2(-3, -tall * 0.8), Vector2(w + 6, tall + 1))
	var over := not dead and _spot(r, what)
	if on or over:
		draw_rect(r, Color(RED, 0.18 if on else 0.10))
	write(t, at, tall, Color(SOFT, 0.5) if dead else (RED if on or over else INK))
	return w + 12.0


func _draw() -> void:
	if _player == null:
		return
	_spots.clear()
	_wants = null
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.02, 0.025, 0.7))
	draw_set_transform(_off())
	for i in SECTIONS.size(): # the ribbons, sewn into the back of the book
		var w := FigurineArt.wide(SECTIONS[i], 13) + 18.0
		var x := 34.0
		for k in i:
			x += FigurineArt.wide(SECTIONS[k], 13) + 24.0
		var on := i == section
		var r := Rect2(x, 4 if on else 8, w, 26)
		var over := _spot(Rect2(x, 2, w, 22), turn_to.bind(i))
		var c: Color = [Color("8c2a22"), Color("2f4f7a"), Color("41602c"), Color("6a3f78"), Color("9a6a24")][i]
		draw_rect(r, c.lightened(0.12) if on or over else c.darkened(0.25))
		draw_rect(Rect2(r.position, Vector2(1, r.size.y)), c.darkened(0.55))
		draw_rect(Rect2(r.position + Vector2(r.size.x - 1, 0), Vector2(1, r.size.y)), c.darkened(0.55))
		for k in int(w / 5.0):
			draw_rect(Rect2(x + 2 + k * 5, r.position.y + 2, 3, 1), Color(1, 0.9, 0.7, 0.35))
		write(SECTIONS[i], Vector2(x + 9, r.position.y + 14), 13, Color("f6e8c8") if on or over else Color("d0bf9e"))
	draw_texture(FigurineArt.tex("book"), BOOK)
	match section:
		0:
			_draw_collection()
		1:
			_draw_armies()
		2:
			_draw_bonuses()
		3:
			_draw_matches()
		4:
			_draw_lessons()
	if _last_page() > 0:
		if page > 0:
			press("< back", Vector2(LEFT.position.x + 2, LEFT.end.y - 2), leaf.bind(-1))
		if page < _last_page():
			var w := FigurineArt.wide("on >", 13)
			press("on >", Vector2(LEFT.end.x - w - 4, LEFT.end.y - 2), leaf.bind(1))
		FigurineArt.write_mid(self, "%d / %d" % [page + 1, _last_page() + 1], Vector2(LEFT.get_center().x, LEFT.end.y - 2), 12, SOFT)
	var x := 606.0
	for k: Array in [["Esc", "Close"], ["Q E", "Ribbons"]]:
		x -= FigurineArt.wide(k[1], 12)
		FigurineArt.lined(self, k[1], Vector2(x, 356), 12, PanelPage.CREAM)
		var cap := FigurineArt.wide(k[0], 11) + 9.0
		x = floorf(x - cap - 4.0)
		ConquestScreen.brass(self, Rect2(x, 346, cap, 13))
		FigurineArt.write_mid(self, k[0], Vector2(x + cap / 2.0, 356), 11, PanelPage.LIT)
		x -= 10.0


func _draw_over() -> void:
	if _player == null:
		return
	_over.draw_set_transform(_off())
	if _note_left > 0.0:
		var w := FigurineArt.wide(_note, 14)
		_over.draw_rect(Rect2(320 - w / 2.0 - 8, 334, w + 16, 19), Color(0.1, 0.05, 0.03, 0.92 * minf(_note_left * 2.0, 1.0)))
		FigurineArt.write_mid(_over, _note, Vector2(320, 348), 14, Color("ffe6b0", minf(_note_left * 2.0, 1.0)))
	if _hand != &"" and section == 1:
		FigurineArt.carved(_over, _hand, (_mouse - ConquestBoardView.STAND + Vector2(0, 6)).round())
	if _turn < 1.0: # the leaf goes over
		var k := 1.0 - _turn if _back else _turn
		var fold := BOOK.x + 308.0
		var x := fold + cos(k * PI) * 292.0
		var a := minf(fold, x)
		var b := maxf(fold, x)
		var c := Color("d9c498").darkened(0.05 + 0.25 * absf(cos(k * PI)) * 0.4 + 0.12 * sin(k * PI))
		_over.draw_polygon(PackedVector2Array([Vector2(fold, 34), Vector2(x, 34 - sin(k * PI) * 10.0), Vector2(x, 334 - sin(k * PI) * 10.0), Vector2(fold, 334)]), PackedColorArray([c.darkened(0.3), c, c, c.darkened(0.3)]))
		_over.draw_rect(Rect2(a, 34, 1, 300), Color(INK, 0.2))
		_over.draw_rect(Rect2(b, 34, 1, 300), Color(INK, 0.2))


func _draw_collection() -> void:
	var all := box().progress()
	head("My figurines", LEFT.position + Vector2(0, 14), LEFT.size.x)
	write_right("%d / %d" % [all.x, all.y], LEFT.position + Vector2(LEFT.size.x, 14), 18, INK)
	# what to look for
	var at := LEFT.position + Vector2(3, 38)
	for k in 6: # by rarity
		var r := Rect2(at + Vector2(k * 13 - 5, -11), Vector2(12, 12))
		var over := _spot(r, func() -> void:
			f_rarity = -1 if f_rarity == k else k
			_find())
		if f_rarity == k or over:
			draw_rect(r, Color(RED, 0.25))
		FigurineArt.gem(self, at + Vector2(k * 13 + 1, -5), k, f_rarity < 0 or f_rarity == k)
	var x := at.x + 86.0
	x += press("Class" if f_role < 0 else FigurineData.ROLE_NAMES[f_role], Vector2(x, at.y), func() -> void:
		f_role = f_role + 1 if f_role < 11 else -1
		_find(), f_role >= 0)
	press("People" if f_faction < 0 else FigurineData.FACTIONS.values()[f_faction], Vector2(LEFT.position.x + 145, at.y), func() -> void:
		f_faction = f_faction + 1 if f_faction < FigurineData.FACTIONS.size() - 1 else -1
		_find(), f_faction >= 0)
	draw_rect(Rect2(LEFT.position.x + 206, at.y + 2, 72, 1), Color(SOFT, 0.6))
	var x2 := LEFT.position.x + 3
	for i in OWN.size():
		x2 += press(OWN[i], Vector2(x2, at.y + 13), func() -> void:
			f_own = i
			_find(), f_own == i, 12) - 3.0
	press("Points" if f_cost < 0 else "%d points" % f_cost, Vector2(LEFT.position.x + 206, at.y + 13), func() -> void:
		var costs: Array = [-1] + ConquestBook.rules().rarity_cost
		f_cost = costs[(costs.find(f_cost) + 1) % costs.size()]
		_find(), f_cost > 0, 12)
	for i in COLS * ROWS:
		var n := page * COLS * ROWS + i
		if n >= _list.size():
			break
		_draw_cell(_list[n], Rect2(GRID_AT + Vector2(i % COLS, i / COLS) * CELL, CELL - Vector2(2, 2)))
	if _list.is_empty():
		write("Nothing like that in the book.", GRID_AT + Vector2(6, 20), 14, SOFT)
	if chosen != &"":
		_draw_figurine(ConquestBook.unit(chosen))
	else:
		_draw_overview()


func _draw_cell(d: FigurineData, r: Rect2) -> void:
	var n := box().count(d.id)
	var over := _spot(r, func() -> void:
		chosen = &"" if chosen == d.id else d.id)
	draw_rect(r, Color(0.36, 0.22, 0.12, 0.16 if n > 0 else 0.07))
	draw_rect(r, RED if chosen == d.id else (INK if over else Color(FigurineArt.RARITY[d.rarity].darkened(0.45), 0.8 if n > 0 else 0.35)), false, 1.0)
	var pic := Rect2(r.position + Vector2(1, 1), Vector2(42, 37))
	draw_texture_rect_region(FigurineArt.tex(String(d.id) + "_carved"), pic, Rect2(6, 2, 42, 37), Color.WHITE if n > 0 else Color(0.13, 0.08, 0.05, 0.62 if box().seen.has(d.id) else 0.38))
	if n > 1:
		FigurineArt.lined(self, "x%d" % n, r.position + Vector2(r.size.x - 3 - FigurineArt.wide("x%d" % n, 11), r.size.y - 3), 11, Color("fff2d0"))
	if n > 0 and d.id in box().favourites:
		_heart(r.position + Vector2(r.size.x - 9, 3))
	elif n == 0 and not _is_known(d):
		FigurineArt.write_mid(self, "?", r.get_center() + Vector2(0, 6), 18, Color(SOFT, 0.9))


func _heart(at: Vector2, c: Color = Color("b8322a")) -> void:
	for row: Array in [[0, 1, 2], [0, 4, 2], [1, 0, 7], [2, 0, 7], [3, 1, 5], [4, 2, 3], [5, 3, 1]]:
		draw_rect(Rect2(at + Vector2(row[1], row[0]), Vector2(row[2], 1)), c)


func _bar(at: Vector2, width: float, has: Vector2i, c: Color) -> void:
	draw_rect(Rect2(at, Vector2(width, 5)), Color(INK, 0.75))
	draw_rect(Rect2(at + Vector2(1, 1), Vector2(roundf((width - 2) * has.x / maxf(has.y, 1)), 3)), c)


func _draw_overview() -> void:
	var o := RIGHT.position
	var all := box().progress()
	head("What I have", o + Vector2(0, 14), RIGHT.size.x)
	write_right("%d%%" % roundi(100.0 * all.x / all.y), o + Vector2(RIGHT.size.x, 14), 18)
	for k in 6:
		var has := box().progress(func(d: FigurineData) -> bool: return d.rarity == k)
		FigurineArt.gem(self, o + Vector2(6, 29 + k * 15), k)
		write(FigurineData.RARITY_NAMES[k], o + Vector2(16, 34 + k * 15), 13)
		_bar(o + Vector2(80, 27 + k * 15), 28, has, FigurineArt.RARITY[k])
		write("%d/%d" % [has.x, has.y], o + Vector2(111, 34 + k * 15), 12, SOFT)
	var fs := FigurineData.FACTIONS.keys()
	for k in fs.size():
		var has := box().progress(func(d: FigurineData) -> bool: return fs[k] in d.factions())
		write(FigurineData.FACTIONS[fs[k]], o + Vector2(146, 34 + k * 13), 13)
		_bar(o + Vector2(206, 27 + k * 13), 40, has, Color("b8763a"))
		write("%d/%d" % [has.x, has.y], o + Vector2(250, 34 + k * 13), 12, SOFT)
	head("New in the box", o + Vector2(0, 152), RIGHT.size.x, 16)
	var y := 170.0
	for s: Dictionary in box().story.slice(0, 3):
		var d := ConquestBook.unit(s["id"])
		if s["how"] == &"starter":
			FigurineArt.carved(self, &"militia", o + Vector2(-8, y - 12))
			write("My first twelve figurines", o + Vector2(46, y + 8), 14)
			write("A present. Everybody begins with them.", o + Vector2(46, y + 20), 12, SOFT)
		else:
			FigurineArt.carved(self, d.id, o + Vector2(-8, y - 12))
			write(d.display_name + ("  x%d" % s["n"] if int(s["n"]) > 1 else ""), o + Vector2(46, y + 8), 14)
			write("%s, day %d" % [HOW.get(s["how"], "Found"), s["day"]], o + Vector2(46, y + 20), 12, SOFT)
		y += 38.0
	write("Choose a figurine on the left page.", o + Vector2(0, RIGHT.size.y - 4), 13, SOFT)


const HOW := {&"starter": "A present", &"bought": "Bought", &"traded": "Traded", &"quest": "A reward", &"chest": "From a chest", &"dungeon": "From the deep", &"boss": "From a great beast", &"gift": "A gift"}


func _draw_figurine(d: FigurineData) -> void:
	var o := RIGHT.position
	var n := box().count(d.id)
	var known := n > 0 or box().seen.has(d.id)
	write(d.display_name if _is_known(d) else "???", o + Vector2(0, 16), 22, RED)
	if n > 0:
		var r := Rect2(o + Vector2(RIGHT.size.x - 14, 3), Vector2(13, 12))
		r.position.x = o.x + FigurineArt.wide(d.display_name, 22) + 6
		_spot(r, func() -> void: box().toggle_favourite(d.id))
		_heart(r.position + Vector2(3, 3), Color("b8322a") if d.id in box().favourites else Color(SOFT, 0.35))
	rule_(o + Vector2(0, 21), RIGHT.size.x)
	FigurineArt.gem(self, o + Vector2(5, 32), d.rarity)
	write("%s %s" % [FigurineData.RARITY_NAMES[d.rarity], d.role_name()], o + Vector2(14, 37), 13)
	write(", ".join(d.factions().map(func(f: StringName) -> String: return FigurineData.FACTIONS[f])), o + Vector2(14, 49), 13, SOFT)
	var arms := ConquestPairs.of_unit(d)
	for i in arms.size(): # a click: the bonus's own page
		var at := o + Vector2(126 + i * 17, 33)
		FigurineArt.emblem(self, arms[i], at)
		if _spot(Rect2(at, FigurineArt.EMBLEM), func() -> void:
			_bonus = ConquestBook.synergies().find(arms[i])
			turn_to(2)):
			_say("%s: %s" % [FigurineArt.kin(arms[i]), arms[i].display_name])
	write_right("%d point%s" % [d.cost, "s" if d.cost != 1 else ""], o + Vector2(RIGHT.size.x, 37), 13)
	write_right("I have %d" % n if n > 0 else "not mine yet", o + Vector2(RIGHT.size.x, 49), 13, GREEN if n > 0 else SOFT)
	if known and d.ability:
		press("What it can do" if not _how else "Back to the figurine", o + Vector2(RIGHT.size.x - (74 if not _how else 100), 17), func() -> void: _how = not _how, _how, 13)
		if _how:
			_draw_ability(d)
			return
	# the figurine, and how it fights
	draw_rect(Rect2(o + Vector2(0, 55), Vector2(134, 76)), Color(0.36, 0.22, 0.12, 0.14))
	draw_rect(Rect2(o + Vector2(142, 55), Vector2(134, 76)), Color(0.36, 0.22, 0.12, 0.14))
	var dark := Color.WHITE if n > 0 else (Color(1, 1, 1, 0.55) if known else Color(0.10, 0.06, 0.04, 0.8))
	FigurineArt.carved(self, d.id, o + Vector2(13, 52), 2.0 if d.id != &"ancient_treant" else 1.9, dark)
	var turn := fmod(_t, 6.0)
	var clip := &"idle" if turn < 1.4 else (&"walk" if turn < 3.0 else (&"strike" if turn < 5.0 else &"work"))
	FigurineArt.alive(self, d.id, o + Vector2(151, 52), 2.0, clip, turn, dark)
	if not known:
		FigurineArt.passage(self, "Nobody in the town has shown you this one yet. You will know more when you meet it in a game, or see it at the carver's.", o + Vector2(0, 150), RIGHT.size.x, 14, SOFT)
		return
	var facts := FigurineArt.facts(d)
	for i in facts.size():
		var p := o + Vector2((i % 3) * 94, 143 + (i / 3) * 12)
		write(facts[i][0], p, 12, SOFT)
		write_right(facts[i][1], p + Vector2(86, 0), 12)
	var y := 183.0
	if d.ability:
		write(d.ability.display_name, o + Vector2(0, y), 14, GREEN)
		write_right(ConquestLore.kind(d.ability).to_lower() if d.ability.always_on() else "energy %d" % roundi(d.energy_max), o + Vector2(RIGHT.size.x, y), 12, SOFT)
		y = FigurineArt.passage(self, d.ability.words, o + Vector2(0, y + 12), RIGHT.size.x, 12, INK) - o.y + 1
	y = FigurineArt.passage(self, "+ " + d.strengths(), o + Vector2(0, y), RIGHT.size.x, 12, GREEN) - o.y
	y = FigurineArt.passage(self, "- " + d.weaknesses(), o + Vector2(0, y), RIGHT.size.x, 12, RED) - o.y
	y = FigurineArt.passage(self, "Goes for %s." % FigurineArt.goes_for(d), o + Vector2(0, y), RIGHT.size.x, 12, SOFT) - o.y + 1
	if y < 282:
		FigurineArt.passage(self, d.lore, o + Vector2(0, maxf(y + 2, 256)), RIGHT.size.x, 13, SOFT)


## The other side of a figurine's page: his ability at work, its numbers, who goes well with him, who is bad for him.
func _draw_ability(d: FigurineData) -> void:
	var o := RIGHT.position
	var a := d.ability
	_wants = d
	_stage_at = o + Vector2(-4, 54)
	var y := 55.0 + _stage.size.y + 13.0
	write(a.display_name, o + Vector2(0, y), 17, GREEN)
	write_right(ConquestLore.kind(a) + (" (%d)" % roundi(d.energy_max) if not a.always_on() else ""), o + Vector2(RIGHT.size.x, y), 12, SOFT)
	y = FigurineArt.passage(self, a.words, o + Vector2(0, y + 12), RIGHT.size.x, 13, INK) - o.y + 1
	var n := func(x: float) -> String: return str(snappedf(x, 0.1)).trim_suffix(".0")
	var facts: Array = [["For", ConquestLore.reaches(a)], ["From", "%d tile%s away" % [a.reach, "s" if a.reach != 1 else ""] if a.aim in [FigurineAbility.Aim.TARGET, FigurineAbility.Aim.AREA, FigurineAbility.Aim.CHAIN, FigurineAbility.Aim.LINE, FigurineAbility.Aim.LEAP, FigurineAbility.Aim.FRIEND, FigurineAbility.Aim.PASSAGE, FigurineAbility.Aim.HERD, FigurineAbility.Aim.BONES, FigurineAbility.Aim.WALLS, FigurineAbility.Aim.MIRROR, FigurineAbility.Aim.BURROW] or a.where != &"" else "where he stands"],
		["How wide", ["a wide line" if a.aim == FigurineAbility.Aim.LINE and a.radius > 1 else "one tile", "a ring of tiles", "two rings of tiles"][clampi(maxi(a.radius if a.aim in [FigurineAbility.Aim.AREA, FigurineAbility.Aim.AROUND, FigurineAbility.Aim.FRIENDS, FigurineAbility.Aim.GROUND, FigurineAbility.Aim.BURROW] else 0, 1 if a.splash > 0.0 else 0), 0, 2)]],
		["Lasts", "%s s" % n.call(ConquestLore.lasts(a)) if ConquestLore.lasts(a) > 0.0 else "a moment"], ["Again after", "%s s" % n.call(a.cooldown) if not a.aim in FigurineAbility.ONCE else "never"], ["Goes for", FigurineArt.goes_for(d)]]
	for i in facts.size():
		var p := o + Vector2(_stage.size.x + 1, 64 + i * 21)
		write(facts[i][0], p, 11, SOFT)
		FigurineArt.passage(self, facts[i][1], p + Vector2(0, 9), RIGHT.size.x - _stage.size.x - 1, 11, INK, 8.0)
	for k in 2: # one line each
		var t := ("+ " if k == 0 else "- ") + (ConquestLore.good(d) if k == 0 else ConquestLore.bad(d))
		while FigurineArt.wide(t, 12) > RIGHT.size.x and t.count(". ") > 0:
			t = t.left(t.rfind(". ") + 1)
		y = FigurineArt.passage(self, t, o + Vector2(0, y), RIGHT.size.x, 12, GREEN if k == 0 else RED) - o.y
	y = maxf(y + 2, 0.0)
	for k in 2:
		var x := k * 140.0
		write(["Goes well with", "Look out for"][k], o + Vector2(x, y), 12, SOFT)
		var who := ConquestLore.partners(d) if k == 0 else ConquestLore.counters(d)
		for i in who.size():
			var small := Rect2(o + Vector2(x + i * 33, y + 2), Vector2(32, 28))
			if small.end.y > RIGHT.end.y + 14:
				break
			if _spot(small, func() -> void: chosen = who[i].id):
				draw_rect(small, Color(RED, 0.15))
				_say(who[i].display_name)
			draw_texture_rect_region(FigurineArt.tex(String(who[i].id) + "_carved"), small, Rect2(9, 5, 36, 32), Color.WHITE if box().count(who[i].id) > 0 else (Color(1, 1, 1, 0.6) if _is_known(who[i]) else Color(0.13, 0.08, 0.05, 0.4)))


func _draw_armies() -> void:
	var o := LEFT.position
	var b := box()
	head("My armies", o + Vector2(0, 14), LEFT.size.x)
	b.army()
	for i in mini(b.armies.size(), FigurineBox.MOST_ARMIES):
		var at := o + Vector2((i % 2) * 142, 33 + (i / 2) * 14)
		var bad := not b.problems(i).is_empty()
		press(b.armies[i]["name"], at + Vector2(3, 0), func() -> void:
			b.chosen = i
			_sure = false
			_army_changed(), i == b.chosen)
		write_right(str((b.armies[i]["army"] as ConquestArmy).cost()), at + Vector2(132, 0), 12, RED if bad else SOFT)
	var y := o.y + 122
	var x := o.x + 3
	x += press("New", Vector2(x, y), func() -> void:
		if b.new_army():
			_army_changed(), false, 13, b.armies.size() >= FigurineBox.MOST_ARMIES)
	x += press("Copy", Vector2(x, y), func() -> void:
		if b.new_army(String(b.armies[b.chosen]["name"]).left(14) + " 2", b.army()):
			_army_changed(), false, 13, b.armies.size() >= FigurineBox.MOST_ARMIES)
	x += press("Rename", Vector2(x, y), func() -> void:
		_name.text = b.armies[b.chosen]["name"]
		_name.position = _off() + RIGHT.position + Vector2(-2, 0)
		_name.size = Vector2(150, 20)
		_name.visible = true
		_name.grab_focus()
		_name.select_all())
	x += press("Choose for me", Vector2(x, y), func() -> void:
		b.set_army(ConquestRecruiter.army(randi() & 0xffffff, ConquestBook.rules(), {}, b.spare(), 3))
		_army_changed())
	press("Really?" if _sure else "Delete", Vector2(x, y), func() -> void:
		if _sure:
			b.delete_army()
			_army_changed()
		_sure = not _sure, _sure)
	rule_(Vector2(o.x, y + 7), LEFT.size.x)
	var mine := _owned()
	var pairs := _pairs_of(b.army())
	_row = clampi(_row, 0, maxi(ceili(mine.size() / 6.0) - 4, 0))
	for i in 24:
		var n := _row * 6 + i
		if n >= mine.size():
			break
		var d := mine[n]
		var r := Rect2(Vector2(GRID_AT.x, y + 12) + Vector2(i % 6, i / 6) * Vector2(46, 39), Vector2(44, 37))
		var left := int(b.spare().get(d.id, 0)) - b.army().count_of(d.id)
		var over := r.has_point(_mouse)
		_spots.append([r, func() -> void:
			_held = true
			_from = Vector2i(-1, -1)
			chosen = d.id
			_hand = &"" if _hand == d.id else d.id])
		draw_rect(r, Color(RED, 0.2) if _hand == d.id and _from.x < 0 else Color(0.36, 0.22, 0.12, 0.2 if over else 0.12))
		draw_texture_rect_region(FigurineArt.tex(String(d.id) + "_carved"), Rect2(r.position + Vector2(1, 0), Vector2(42, 37)), Rect2(6, 2, 42, 37), Color.WHITE if left > 0 else Color(0.4, 0.32, 0.26, 0.5))
		FigurineArt.lined(self, str(d.cost), r.position + Vector2(3, 10), 11, Color("fff2d0"))
		var arms := ConquestPairs.of_unit(d) # gold: with him a bonus comes together
		for k in arms.size():
			var gain := pairs.gain(d, arms[k]) if left > 0 and b.army().units.size() < ConquestBook.rules().max_units else ConquestPairs.Gain.NONE
			var bright := 1.0 if gain == ConquestPairs.Gain.ADDS else 0.62
			FigurineArt.emblem(self, arms[k], r.position + (Vector2(30, 1 + (k - arms.size() + 2) * 13) if k >= arms.size() - 2 else Vector2(1, 22)), FigurineArt.Rim.GOLD if gain == ConquestPairs.Gain.COMPLETES else FigurineArt.Rim.NONE,
				Color.WHITE if gain == ConquestPairs.Gain.COMPLETES else Color(bright, bright, bright))
		if left > 1:
			FigurineArt.lined(self, "x%d" % left, r.position + Vector2(41 - FigurineArt.wide("x%d" % left, 11), 35), 11, Color("fff2d0"))
	x = GRID_AT.x + 2
	for i in FigurineSort.NAMES.size():
		x += press(FigurineSort.NAMES[i], Vector2(x, LEFT.end.y + 5), func() -> void:
			FigurineSort.choose(i as FigurineSort.By)
			_row = 0, int(FigurineSort.by) == i, 12)
	if mine.size() > 24:
		write_right("wheel: more", Vector2(LEFT.end.x - 6, LEFT.end.y + 5), 11, SOFT)
	_draw_army_page()


var _known: ConquestPairs


## Worked out once for each army as it stands.
func _pairs_of(army: ConquestArmy) -> ConquestPairs:
	if _known == null or _known.army != army or _known_as != str(army.to_data()):
		_known = ConquestPairs.new(army)
		_known_as = str(army.to_data())
	return _known


var _known_as: String = ""


func _draw_army_page() -> void:
	var o := RIGHT.position
	var rules := ConquestBook.rules()
	var army := box().army()
	if not _name.visible:
		write(box().armies[box().chosen]["name"], o + Vector2(0, 15), 19, RED)
	write_right("%d / %d points" % [army.cost(), rules.budget], o + Vector2(RIGHT.size.x, 10), 13, INK if army.cost() <= rules.budget else RED)
	write_right("%d / %d figurines" % [army.units.size(), rules.max_units], o + Vector2(RIGHT.size.x, 22), 12, SOFT)
	var y := o.y + 26 + _view.size.y + 13
	var wrong := box().problems()
	if not wrong.is_empty():
		y = FigurineArt.passage(self, wrong[0] if not wrong[0].begins_with("You have no more") else "You do not have all of these any more. Take some off.", Vector2(o.x, y), RIGHT.size.x, 13, RED)
	else:
		write("Ready to play.", Vector2(o.x, y), 13, GREEN)
		y += 12
	_view.hint_cells = []
	# the one he points at, else the bonuses
	var cell := _own_cell(_mouse + _off())
	var at := army.at(cell) if cell.x >= 0 else -1
	var d: FigurineData = ConquestBook.unit(army.units[at]["id"]) if at >= 0 else (ConquestBook.unit(_hand) if _hand != &"" else null)
	if d:
		write(d.display_name, Vector2(o.x, y + 3), 15, INK)
		write_right("%s, %s" % [d.role_name(), d.faction_name()], Vector2(o.x + RIGHT.size.x, y + 3), 12, SOFT)
		var facts := FigurineArt.facts(d)
		for i in facts.size():
			var p := Vector2(o.x + (i % 3) * 94, y + 16 + (i / 3) * 12)
			write(facts[i][0], p, 12, SOFT)
			write_right(facts[i][1], p + Vector2(86, 0), 12)
		if d.ability:
			write(d.ability.display_name, Vector2(o.x, y + 54), 13, GREEN)
			FigurineArt.passage(self, d.ability.words, Vector2(o.x, y + 66), RIGHT.size.x, 12, INK)
		return
	var found := _pairs_of(army).found
	for i in mini(found.size(), 14):
		var s: FigurineSynergy = found[i]["synergy"]
		var p := Vector2(o.x + 15 + (i % 2) * 142, y + 8 + (i / 2) * 15)
		var on := int(found[i]["step"]) >= 0
		var next := s.steps[mini(int(found[i]["step"]) + 1, s.steps.size() - 1)]
		if Rect2(p + Vector2(-16, -11), Vector2(136, 15)).has_point(_mouse):
			for j: int in found[i]["who"]:
				_view.hint_cells.append(ConquestDeployment.on_board(army.units[j]["cell"], 0, _view.rules))
			draw_rect(Rect2(p + Vector2(-16, -11), Vector2(136, 15)), Color(RED, 0.12))
			_say(FigurineArt.step_words(s, maxi(int(found[i]["step"]), 0)).left(120))
		FigurineArt.emblem(self, s, p + Vector2(-15, -10), FigurineArt.rim_of(s, found[i]["step"]))
		write(FigurineArt.kin(s), p + Vector2(1, 0), 13, GREEN if on else SOFT)
		write_right("%d/%d" % [found[i]["n"], next], p + Vector2(117, 0), 12, GREEN if on else SOFT)


func _draw_bonuses() -> void:
	var all := ConquestBook.synergies()
	var o := LEFT.position
	head("Bonuses", o + Vector2(0, 14), LEFT.size.x)
	var y := 32.0
	for k in 3:
		write(["Peoples", "Classes", "How they stand"][k], o + Vector2(0, y), 14, SOFT)
		y += 13.0
		var i := 0
		for s in all:
			if int(s.kind) != k:
				continue
			var at := o + Vector2(20 + (i % 2) * 140, y + (i / 2) * 14)
			FigurineArt.emblem(self, s, at + Vector2(-16, -11))
			var n := all.find(s)
			press(FigurineArt.kin(s), at, func() -> void: _bonus = n, _bonus == n, 14)
			i += 1
		y += ceili(i / 2.0) * 14.0 + 8.0
	FigurineArt.passage(self, "Only different figurines count. Two of the same count as one.", o + Vector2(0, y + 6), LEFT.size.x, 13, SOFT)
	var s := all[clampi(_bonus, 0, all.size() - 1)]
	o = RIGHT.position
	head("     " + s.display_name, o + Vector2(0, 16), RIGHT.size.x, 22)
	write_right(FigurineArt.kin(s) if s.kind != FigurineSynergy.Kind.FORMATION else "", o + Vector2(RIGHT.size.x, 15), 14, SOFT)
	FigurineArt.emblem(self, s, o + Vector2(1, 3), FigurineArt.Rim.GOLD)
	y = FigurineArt.passage(self, s.words, o + Vector2(0, 38), RIGHT.size.x, 15, INK) - o.y + 6
	for i in s.steps.size():
		write("%d" % s.steps[i], o + Vector2(2, y), 18, RED)
		y = FigurineArt.passage(self, FigurineArt.step_words(s, i), o + Vector2(18, y - 1), RIGHT.size.x - 18, 13, INK) - o.y + 4
	if s.kind == FigurineSynergy.Kind.FORMATION:
		return
	if not s.beats.is_empty(): # the wheel
		for k in 2:
			var them: Array = s.beats.map(func(p: StringName) -> FigurineSynergy: return ConquestBook.synergy(p)) if k == 0 else ConquestBook.hunters(s.key)
			var x := 2.0
			write(["Good against", "Look out for"][k], o + Vector2(x, y + 4 + k * 15), 13, [GREEN, RED][k])
			x = 72.0
			for i in them.size():
				var at := o + Vector2(x, y + 4 + k * 15)
				FigurineArt.emblem(self, them[i], at + Vector2(0, -11))
				var why: String = s.beats_why[i] if k == 0 else (them[i] as FigurineSynergy).beats_why[(them[i] as FigurineSynergy).beats.find(s.key)]
				if _spot(Rect2(at + Vector2(-2, -12), Vector2(90, 15)), func() -> void: _bonus = all.find(them[i])):
					_say(why)
				write(FigurineArt.kin(them[i]), at + Vector2(17, 0), 13)
				x += 94.0
		y += 32.0
	rule_(o + Vector2(0, y - 7), RIGHT.size.x)
	press("Watch it", o + Vector2(4, y + 5), func() -> void: _watch = true, _watch, 13)
	press("Who belongs to it", o + Vector2(64, y + 5), func() -> void: _watch = false, not _watch, 13)
	if _watch:
		_wants = s
		_stage_at = Vector2(o.x - 4, minf(o.y + y + 11, RIGHT.end.y + 12 - _stage.size.y))
		FigurineArt.passage(self, s.plan, Vector2(o.x + _stage.size.x + 1, _stage_at.y + 12), RIGHT.size.x - _stage.size.x - 1, 13, SOFT)
		return
	y = FigurineArt.passage(self, s.plan, o + Vector2(0, y + 19), RIGHT.size.x, 13, SOFT) - o.y - 10
	var i := 0
	for d in ConquestBook.units():
		if not (s.key in d.factions() if s.kind == FigurineSynergy.Kind.FACTION else d.role_name().to_lower() == String(s.key)):
			continue
		var r := Rect2(o + Vector2((i % 6) * 46, y + 8 + (i / 6) * 40), Vector2(44, 38))
		if r.end.y > RIGHT.end.y + 6:
			break
		var over := _spot(r, func() -> void:
			chosen = d.id
			turn_to(0))
		if over:
			draw_rect(r, Color(RED, 0.15))
			_say(d.display_name)
		draw_texture_rect_region(FigurineArt.tex(String(d.id) + "_carved"), Rect2(r.position + Vector2(1, 1), Vector2(42, 37)), Rect2(6, 2, 42, 37), Color.WHITE if box().count(d.id) > 0 else Color(0.13, 0.08, 0.05, 0.4))
		i += 1


## The peoples in a ring; from the one he points at, red arrows go to the two it beats.
func _draw_wheel(mid: Vector2, wide: float) -> void:
	var ring: Array[FigurineSynergy] = [ConquestBook.synergy(&"kingdom")]
	while ring.size() < 8: # (each beats the next one first)
		ring.append(ConquestBook.synergy(_next_on_wheel(ring[-1])))
	var spots: Array[Vector2] = []
	var over := int(_t / 2.0) % 8
	for i in 8:
		spots.append(mid + Vector2(sin(i * TAU / 8.0) * wide * 1.9, -cos(i * TAU / 8.0) * wide))
		if _spot(Rect2(spots[i] - Vector2(30, 14), Vector2(60, 28)), func() -> void:
			_bonus = ConquestBook.synergies().find(ring[i])
			turn_to(2)):
			over = i
	for i in 8:
		draw_line(spots[i].lerp(spots[(i + 1) % 8], 0.2).round(), spots[i].lerp(spots[(i + 1) % 8], 0.8).round(), Color(SOFT, 0.25), 1.0)
	for k: int in [1, 2]:
		_arrow(spots[over], spots[(over + k) % 8], GREEN)
		_arrow(spots[(over + 8 - k) % 8], spots[over], Color(RED, 0.55))
	for i in 8:
		var beaten := posmod(i - over, 8) in [1, 2]
		var beats_him := posmod(i - over, 8) in [6, 7]
		FigurineArt.emblem(self, ring[i], spots[i] - Vector2(6, 12), FigurineArt.Rim.GOLD if i == over else FigurineArt.Rim.NONE)
		FigurineArt.write_mid(self, FigurineArt.kin(ring[i]), spots[i] + Vector2(0, 13), 13, INK if i == over else (GREEN if beaten else (RED if beats_him else SOFT)))
	var s := ring[over]
	FigurineArt.passage(self, "%s: %s" % [FigurineArt.kin(ConquestBook.synergy(s.beats[0])), s.beats_why[0]], Vector2(mid.x - 128, mid.y + wide + 32), 258, 13, GREEN)
	FigurineArt.passage(self, "%s: %s" % [FigurineArt.kin(ConquestBook.synergy(s.beats[1])), s.beats_why[1]], Vector2(mid.x - 128, mid.y + wide + 58), 258, 13, GREEN)


static func _next_on_wheel(s: FigurineSynergy) -> StringName: # of the two it beats, the one that beats the other
	return s.beats[0] if s.beats[1] in ConquestBook.synergy(s.beats[0]).beats else s.beats[1]


func _arrow(from: Vector2, to: Vector2, c: Color) -> void:
	var d := (to - from).normalized()
	var a := from + d * 24.0
	var b := to - d * 22.0
	draw_line(a.round(), b.round(), c, 2.0)
	for s in [-1, 1]:
		draw_line(b.round(), (b - d * 6.0 + d.orthogonal() * 4.0 * s).round(), c, 2.0)


func _draw_matches() -> void:
	var o := LEFT.position
	var club := ConquestClub.of(get_tree())
	var b := club.records.book(_my_key())
	head("My matches", o + Vector2(0, 14), LEFT.size.x)
	var rows := [["Matches", b["n"]], ["Won", b["won"]], ["Lost", b["lost"]], ["Draws", b["drawn"]], ["I win", "%d%%" % roundi(club.records.win_rate(_my_key()) * 100) if int(b["n"]) > 0 else "-"], ["Won in a row now", b["streak"]], ["Best row", b["best"]],
		["First victory", "day %d" % b["first"] if int(b["first"]) > 0 else "-"], ["A match lasts", "%d seconds" % roundi(float(b["seconds"]) / maxi(int(b["n"]), 1)) if int(b["n"]) > 0 else "-"]]
	for i in rows.size():
		write(rows[i][0], o + Vector2(4, 36 + i * 15), 14, SOFT)
		write_right(str(rows[i][1]), o + Vector2(LEFT.size.x - 6, 36 + i * 15), 14)
		draw_rect(Rect2(o + Vector2(4, 40 + i * 15), Vector2(LEFT.size.x - 10, 1)), Color(SOFT, 0.15))
	head("The last ones", o + Vector2(0, 186), LEFT.size.x, 16)
	var recent: Array = b["recent"]
	for i in mini(recent.size(), 7):
		var m: Dictionary = recent[i]
		write(["Lost against", "Draw with", "Won against"][int(m["came"]) + 1] + " %s" % String(m["name"]).capitalize(), o + Vector2(4, 204 + i * 13), 13, [RED, SOFT, GREEN][int(m["came"]) + 1])
		write_right("day %d" % m["day"], o + Vector2(LEFT.size.x - 6, 204 + i * 13), 12, SOFT)
	if recent.is_empty():
		write("No match yet. Ask somebody in the town!", o + Vector2(4, 206), 14, SOFT)
	o = RIGHT.position
	head("Who plays in the town", o + Vector2(0, 14), RIGHT.size.x)
	var i := 0
	for id: StringName in club.profiles:
		var p: ConquestProfile = club.profiles[id]
		if p.interest <= 0.0:
			continue
		var his := club.records.book(String(id))
		var us := club.records.against(_my_key(), String(id))
		var at := o + Vector2(0, 34 + i * 22)
		write(club.town.minds.called(id), at, 15)
		for k in 6:
			draw_rect(Rect2(at + Vector2(60 + k * 6, -7), Vector2(4, 7)), Color("b8763a") if k <= p.skill else Color(SOFT, 0.25))
		write(ConquestRecruiter.SKILL_NAMES[p.skill], at + Vector2(100, 0), 12, SOFT)
		write_right("he won %d of %d" % [his["won"], his["n"]] if int(his["n"]) > 0 else "", at + Vector2(RIGHT.size.x, 0), 12, SOFT)
		if int(us["n"]) > 0:
			write("against you: you won %d, he won %d" % [us["won"], us["lost"]], at + Vector2(6, 10), 12, GREEN if int(us["won"]) >= int(us["lost"]) else RED)
		i += 1


func _my_key() -> String:
	return Coop.me.my_id if Coop.guest() else Relations.ME


func _draw_lessons() -> void:
	for k in 2:
		var n := page * 2 + k
		if n >= PAGES.size():
			return
		var r := LEFT if k == 0 else RIGHT
		head(PAGES[n][0], r.position + Vector2(0, 18), r.size.x, 22)
		var y := FigurineArt.passage(self, PAGES[n][1], r.position + Vector2(0, 42), r.size.x, 16, INK, 17.0)
		var who: Array = PAGES[n][2]
		if who.is_empty():
			_draw_wheel(Vector2(r.get_center().x, y + 62), 50.0)
			continue
		var wide := minf(r.size.x / who.size(), 62.0)
		var x := r.get_center().x - wide * who.size() / 2.0
		draw_rect(Rect2(r.position.x, y + 16, r.size.x, 60), Color(0.36, 0.22, 0.12, 0.12))
		for i in who.size():
			var turn := fmod(_t + i * 0.7, 5.0)
			if turn < 2.0:
				FigurineArt.carved(self, who[i], Vector2(x + i * wide + wide / 2.0 - 30, y + 28).round())
			else:
				FigurineArt.alive(self, who[i], Vector2(x + i * wide + wide / 2.0 - 30, y + 28).round(), 1.0, &"idle" if turn < 3.4 else &"strike", turn)
