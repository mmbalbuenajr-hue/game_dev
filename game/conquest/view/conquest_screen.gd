class_name ConquestScreen
extends MenuPage
## Crown & Conquest on the screen (docs/conquest.md), in the menu's style: the box of figurines on the left, the board in the middle,
## the army's points and bonuses on the right. Setting up, the reveal, the fight, the result.
## For now a test board only, opened with F9 (`debug_conquest`): against the computer, both sides set up by hand, or two computers to
## watch. Who sits there in the end (townsfolk, other hunters) comes with later phases: ConquestMatch doesn't care.
## Mouse: a figurine in the box, then a tile; or drag it; a figurine on the board: drag to move, right click to take it back.
## Keys: 1-3 the army, F ready / go on, 1 2 4 speed in the fight, Esc leaves. Group conquest_screen; made by main.gd.

enum Step { OFF, SETUP, REVEAL, FIGHT, DONE }
enum Against { COMPUTER, MYSELF, WATCH }

const FRAME := Rect2(6, 22, 628, 290)
const BOARD_AT := Vector2(180, 54)
const BOX := Rect2(16, 48, 156, 144)
const CELL := Vector2(39, 36)
const CARD := Rect2(16, 196, 156, 110)
const SIDE := Rect2(470, 48, 156, 256)
const GREEN := Color("8fbf6a")
const WARM := Color(0.45, 0.29, 0.14, 0.9)
const AGAINST: Array[String] = ["COMPUTER", "BOTH ARE ME", "ONLY WATCH"]

var step: Step = Step.OFF
var against: Against = Against.COMPUTER
var game: ConquestMatch
var side: int = 0 ## who looks at the board now; while both sides are set up by hand, first 0, then 1
var speed: int = 1
var boxes: Array[FigurineBox] = [FigurineBox.new(), FigurineBox.new()] ## each side's figurines (lent ones for testing)

var _player: Player
var _board: ConquestBoardView
var _hidden: Array[CanvasItem] = []
var _hand: StringName = &"" # the figurine he has taken
var _from := Vector2i(-1, -1) # the cell it stood on
var _held: bool = false # the button is down
var _pressed_at := Vector2.ZERO
var _mouse := Vector2(-100, -100)
var _note: String = ""
var _note_left: float = 0.0
var _t: float = 0.0
var _ticks: float = 0.0
var _sure: bool = false # he has pressed "give up" once
var _bonus: Array[Dictionary] = []
var _over_bonus: int = -1


func _ready() -> void:
	name = "ConquestScreen"
	add_to_group(&"conquest_screen")
	add_to_group(&"esc_closes")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visible = false
	_board = ConquestBoardView.new()
	_board.position = BOARD_AT
	add_child(_board)
	_front.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_front.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_front.draw.connect(_draw_front)
	add_child(_front)
	visibility_changed.connect(func() -> void:
		if not visible and step != Step.OFF:
			_leave())


static func of(tree: SceneTree) -> ConquestScreen:
	return tree.get_first_node_in_group(&"conquest_screen") as ConquestScreen


func box() -> FigurineBox:
	return boxes[side]


# ---------------------------------------------------------------- beginning and leaving

func open_test() -> void:
	_player = get_tree().get_first_node_in_group(&"player") as Player
	if step != Step.OFF or _player == null or _player.is_knocked_out() or _player.talking:
		return
	_player.set_combat_stance(false, false)
	_player.talking = true
	if not _player.hurt.is_connected(_on_hurt):
		_player.hurt.connect(_on_hurt)
	game = ConquestMatch.make("You", "Rival")
	_begin_setup()
	_hidden.clear()
	for other in get_parent().get_children():
		var item := other as CanvasItem
		if item and item != self and item.visible:
			item.visible = false
			_hidden.append(item)
	visible = true


func _begin_setup() -> void:
	step = Step.SETUP
	_hand = &""
	_ticks = 0.0
	_sure = false
	_note_left = 0.0
	_look_from(0)
	_board.clear()
	_army_changed()


func _look_from(which: int) -> void:
	side = which
	_board.mine = which


func close() -> void:
	visible = false


func _leave() -> void:
	step = Step.OFF
	for item in _hidden:
		if is_instance_valid(item):
			item.visible = true
	_hidden.clear()
	for b in boxes:
		b.give_back()
	if _player:
		_player.talking = false
	game = null
	_board.clear()


func _on_hurt(_amount: float) -> void:
	if visible:
		close()


# ---------------------------------------------------------------- setting up

func _army_changed() -> void:
	_board.show_army(box().army(), side)
	_bonus = ConquestSynergies.of(box().army())
	_bonus.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["step"]) > int(b["step"]) if a["step"] != b["step"] else int(a["n"]) > int(b["n"]))


func choose_army(i: int) -> void:
	if step == Step.SETUP:
		box().chosen = clampi(i, 0, FigurineBox.ARMIES - 1)
		_army_changed()


## Puts one on a square of his own rows. Returns why not ("": it stands).
func place(id: StringName, cell: Vector2i) -> String:
	var why := ConquestDeployment.why_not(box().army(), id, cell, game.rules, box().spare())
	if why == "":
		box().army().units.append({"id": id, "cell": cell})
		_army_changed()
	return why


func take_off(cell: Vector2i) -> StringName:
	var i := box().army().at(cell)
	if i < 0:
		return &""
	var id: StringName = box().army().units[i]["id"]
	box().army().units.remove_at(i)
	_army_changed()
	return id


func ready_up() -> void:
	if step != Step.SETUP:
		return
	if against == Against.WATCH and box().army().units.is_empty():
		press("auto")
	var wrong := game.ready_up(side, box().army(), randi() & 0x3fffffff, box().spare())
	if not wrong.is_empty():
		_say(wrong[0])
		return
	box().lend(box().army())
	if against == Against.MYSELF and side == 0: # now the other side, unseen by the first
		_hand = &""
		_board.clear()
		_look_from(1)
		_army_changed()
		_say("%s is ready. Now set up the army of %s." % [game.names[0], game.names[1]])
		return
	if against != Against.MYSELF:
		var seed_ := randi() & 0x3fffffff
		game.ready_up(1, ConquestRecruiter.army(seed_, game.rules), seed_)
	step = Step.REVEAL
	_t = 0.0
	_look_from(0)
	_board.clear()
	for i in 2:
		_board.show_army(game.army(i), i, i * 100)
	_board.fits = []
	_player.play_sound(&"leaves_rustle")


func again() -> void:
	for b in boxes:
		b.give_back()
	game = game.rematch()
	_begin_setup()


## He has had enough (asked twice).
func give_up() -> void:
	if step != Step.FIGHT:
		return
	if not _sure:
		_sure = true
		_say("Do you want to give up? Press it again.")
		return
	game.give_up(side)
	_finish()


# ---------------------------------------------------------------- every frame

func _process(delta: float) -> void:
	_note_left = maxf(_note_left - delta, 0.0)
	if not visible:
		return
	if _player == null or _player.is_knocked_out():
		close()
		return
	_t += delta
	_board.position = _off() + BOARD_AT
	match step:
		Step.REVEAL:
			_board.cover = clampf(1.0 - (_t - 0.3) / 0.8, 0.0, 1.0)
			_board.awake = clampf((_t - 2.0) / 0.9, 0.0, 1.0)
			if _t > 3.1:
				game.begin()
				_board.take(game.fight)
				_board.hint_cells = []
				_board.awake = 1.0
				_board.cover = 0.0
				step = Step.FIGHT
				_player.play_sound(&"shield_slam")
		Step.FIGHT:
			_ticks += minf(delta, 0.1) * game.rules.ticks_per_second * speed * game.rules.shown_at
			while _ticks >= 1.0 and step == Step.FIGHT:
				_ticks -= 1.0
				_board.play(game.fight, game.step(), speed * game.rules.shown_at)
				if game.phase == ConquestMatch.Phase.DONE:
					_finish()
	_show_where()
	queue_redraw()


## The tiles where what he has in his hand may stand.
func _show_where() -> void:
	_board.fits = []
	if step == Step.SETUP and _hand != &"":
		for y in game.rules.deploy_rows:
			for x in game.rules.board.x:
				if ConquestDeployment.why_not(box().army(), _hand, Vector2i(x, y), game.rules, box().spare()) == "":
					_board.fits.append(ConquestDeployment.on_board(Vector2i(x, y), side, game.rules))


func _finish() -> void:
	step = Step.DONE
	_t = 0.0
	for b in boxes: # all go home, the fallen too
		b.give_back()
	_player.play_sound(&"shield_ready" if game.result.winner == side else (&"shield_break" if game.result.winner == 1 - side else &"trunk_knock"))


## Straight to the end.
func skip() -> void:
	if step == Step.FIGHT:
		while game.phase == ConquestMatch.Phase.FIGHT:
			_board.play(game.fight, game.step(), 8.0)
		_board.settle()
		_finish()


func _say(what: String) -> void:
	_note = what
	_note_left = 4.0


# ---------------------------------------------------------------- mouse and keys

func _off() -> Vector2:
	return ((size - Vector2(640, 360)) / 2.0).floor()


func _buttons() -> Array: # [what, words, rect, lit]
	var x := SIDE.position.x + 13.0
	match step:
		Step.SETUP:
			return [["against", "AGAINST: " + AGAINST[against], Rect2(x, 231, 130, 16), false], ["auto", "CHOOSE FOR ME", Rect2(x, 249, 130, 16), false], ["clear", "TAKE ALL OFF", Rect2(x, 267, 130, 16), false],
				["ready", "READY", Rect2(x, 288, 130, 16), true]]
		Step.FIGHT:
			return [["speed", "SPEED  X%d" % speed, Rect2(x, 252, 130, 16), false], ["skip", "SHOW THE END", Rect2(x, 270, 130, 16), false], ["give_up", "GIVE UP?" if _sure else "GIVE UP", Rect2(x, 288, 130, 16), _sure]]
		Step.DONE:
			return [["again", "PLAY AGAIN", Rect2(320 - 134, 222, 130, 16), true], ["leave", "LEAVE", Rect2(320 + 4, 222, 130, 16), false]]
	return []


func press(what: String) -> void:
	match what:
		"against":
			if side == 0:
				against = ((against + 1) % 3) as Against
		"auto":
			box().armies[box().chosen] = ConquestRecruiter.army(randi() & 0xffffff, game.rules, {}, box().spare())
			_army_changed()
		"clear":
			box().armies[box().chosen] = ConquestArmy.new()
			_army_changed()
		"ready":
			ready_up()
		"speed":
			speed = {1: 2, 2: 4, 4: 1}[speed]
		"skip":
			skip()
		"give_up":
			give_up()
		"again":
			again()
		"leave":
			close()


func _shelf(i: int) -> Rect2:
	return Rect2(BOX.position + Vector2(i % 4, i / 4) * CELL, CELL - Vector2(1, 1))


func _slot(i: int) -> Rect2:
	return Rect2(SIDE.position.x + 50 + i * 34, SIDE.position.y + 38, 30, 14)


func _on_shelf(at: Vector2) -> StringName:
	var all := ConquestBook.units()
	for i in all.size():
		if _shelf(i).has_point(at):
			return all[i].id
	return &""


## His own cell under the mouse.
func _own_cell(at: Vector2) -> Vector2i:
	var c := _board.square_at(at - BOARD_AT)
	return ConquestDeployment.own_cell(c, side, game.rules) if c.x >= 0 else c


func _gui_input(event: InputEvent) -> void:
	accept_event()
	if event is InputEventMouse:
		_mouse = (event as InputEventMouse).position - _off()
	if step == Step.OFF or game == null:
		return
	_board.over = _board.square_at(_mouse - BOARD_AT) if step == Step.SETUP else Vector2i(-1, -1)
	_board.pointed = _board.who_at(_mouse - BOARD_AT) if step == Step.FIGHT else -1
	var mb := event as InputEventMouseButton
	if mb == null:
		return
	if mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed and step == Step.SETUP:
		if _hand != &"":
			_hand = &""
		elif _own_cell(_mouse).x >= 0:
			take_off(_own_cell(_mouse))
		return
	if mb.button_index != MOUSE_BUTTON_LEFT:
		return
	if mb.pressed:
		_down()
	elif _held:
		_held = false
		if _hand != &"" and _pressed_at.distance_to(_mouse) > 6.0:
			_drop(true)


func _down() -> void:
	for b: Array in _buttons():
		if (b[2] as Rect2).has_point(_mouse):
			press(b[0])
			return
	if step != Step.SETUP:
		return
	for i in FigurineBox.ARMIES:
		if _slot(i).has_point(_mouse):
			choose_army(i)
			return
	if _hand != &"" and _own_cell(_mouse).x >= 0:
		_drop()
		return
	_pressed_at = _mouse
	_held = true
	_from = Vector2i(-1, -1)
	var id := _on_shelf(_mouse)
	if id != &"":
		_hand = &"" if id == _hand else id
		return
	_hand = &""
	var cell := _own_cell(_mouse)
	if cell.x >= 0:
		_hand = take_off(cell)
		_from = cell


func _drop(dragged: bool = false) -> void:
	var id := _hand
	var cell := _own_cell(_mouse)
	_hand = &""
	if cell.x < 0:
		return # off the board: back into the box
	var there := box().army().at(cell)
	var other: StringName = &""
	if there >= 0: # they change places
		other = take_off(cell)
	var why := place(id, cell)
	if why != "":
		_say(why)
		if _from.x >= 0 and other == &"":
			place(id, _from)
	if other != &"":
		if why != "":
			place(other, cell)
		elif _from.x >= 0:
			place(other, _from)
	if why == "":
		_player.play_sound(&"trunk_knock")
		if _from.x < 0 and int(box().spare().get(id, 0)) > box().army().count_of(id) and not dragged:
			_hand = id # another of the same
	_from = Vector2i(-1, -1)


func _input(event: InputEvent) -> void:
	if event.is_action_pressed(&"debug_conquest"):
		if visible:
			close()
		else:
			open_test()
		get_viewport().set_input_as_handled()
		return
	if not visible or not event.is_pressed() or event is InputEventMouse:
		return
	get_viewport().set_input_as_handled()
	if event.is_action_pressed(&"pause"):
		if _hand != &"":
			_hand = &""
		else:
			close()
	elif event.is_action_pressed(&"interact") or event.is_action_pressed(&"ui_accept"):
		match step:
			Step.SETUP:
				ready_up()
			Step.DONE:
				again()
	for i in 4:
		if event.is_action_pressed(StringName("hotbar_%d" % (i + 1))):
			if step == Step.SETUP:
				choose_army(mini(i, FigurineBox.ARMIES - 1))
			elif step == Step.FIGHT and i != 2:
				speed = i + 1


# ---------------------------------------------------------------- drawing

func _draw() -> void:
	if step == Step.OFF or game == null:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.025, 0.03, 0.62))
	draw_set_transform(_off())
	UiFrame.gilded(self, FRAME)
	var ribbon := Vector2(320 - SettingsMenu.RIBBON.get_width() / 2.0, FRAME.position.y - 9).floor()
	draw_texture(SettingsMenu.RIBBON, ribbon)
	UiFrame.text_centered(self, "CROWN & CONQUEST", Vector2(320, ribbon.y + 11), UiFrame.INK, false)
	_name_plate(game.names[1 - side], Vector2(320, 48), ConquestBoardView.THEIRS, step == Step.SETUP and game.is_ready(1 - side))
	_name_plate(game.names[side], Vector2(320, 298), ConquestBoardView.MINE, false)
	if step in [Step.SETUP, Step.REVEAL]:
		_draw_shelf()
		_draw_side()
	else:
		_draw_ranks(BOX.position.x, side)
		_draw_ranks(SIDE.position.x, 1 - side)
	_draw_card(CARD)
	if step != Step.DONE:
		for b: Array in _buttons():
			_plate_at(b[2], b[1], b[3])
	_draw_hint()
	_front.queue_redraw()


## What lies over the board: the result, what he has in his hand.
func _draw_front() -> void:
	if game == null:
		return
	_front.draw_set_transform(_off())
	if step == Step.FIGHT:
		var left := maxi(ceili(game.rules.time_limit - float(game.fight.tick) / game.rules.ticks_per_second), 0)
		var c := RED if left <= 10 else LIT
		UiFrame.text_centered(_front, "%d:%02d" % [left / 60, left % 60], Vector2(440, 48), c)
	elif step == Step.REVEAL and _t > 1.2:
		_big("THEY WAKE UP..." if _t < 2.6 else "FIGHT!", 150.0, clampf((_t - 1.2) * 4.0, 0.0, 1.0))
	elif step == Step.DONE and _t > 0.8:
		_draw_result()
	if _hand != &"":
		var tex := _board.picture(_hand, true)
		_front.draw_texture_rect_region(tex, Rect2((_mouse - ConquestBoardView.STAND + Vector2(0, 6)).round(), ConquestBoardView.FRAME), Rect2(Vector2.ZERO, ConquestBoardView.FRAME), Color(1, 1, 1, 0.92))


func _big(words: String, y: float, a: float) -> void:
	var w := HAND.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
	for o: Vector2 in [Vector2(2, 0), Vector2(-2, 0), Vector2(0, 2), Vector2(0, -2)]:
		_front.draw_string(HAND, Vector2(320 - w / 2.0, y) + o, words, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color(0.06, 0.03, 0.02, a))
	_front.draw_string(HAND, Vector2(320 - w / 2.0, y), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color(1.0, 0.88, 0.6, a))


const HAND := preload("res://assets/fonts/grenze_gotisch.woff2")
var _front := Control.new()


func _name_plate(who: String, at: Vector2, c: Color, ready_: bool) -> void:
	var w := HAND.get_string_size(who, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	draw_string(HAND, Vector2(at.x - w / 2.0, at.y + 1), who, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0, 0, 0, 0.8))
	draw_string(HAND, Vector2(at.x - w / 2.0, at.y), who, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, c.lightened(0.25))
	if ready_:
		text("READY", Vector2(at.x + w / 2.0 + 6, at.y - 1), GREEN)


func _plate_at(r: Rect2, label: String, on: bool, ci: CanvasItem = null) -> void:
	var to: CanvasItem = ci if ci else self
	to.draw_texture(SettingsMenu.TAB_ON if on else SettingsMenu.TAB, r.position, Color(1.3, 1.25, 1.15) if r.has_point(_mouse) else Color.WHITE)
	UiFrame.text_centered(to, label, r.get_center() + Vector2(0, 3), Color("241509") if on else CREAM, not on)


func _draw_shelf() -> void:
	var all := ConquestBook.units()
	var free := box().spare()
	var army := box().army()
	for i in all.size():
		var r := _shelf(i)
		var d := all[i]
		var left := int(free.get(d.id, 0)) - (army.count_of(d.id) if step == Step.SETUP else 0)
		var on := d.id == _hand and _from.x < 0
		plate(r, WARM if on else (Color(0.2, 0.17, 0.13, 0.9) if r.has_point(_mouse) and step == Step.SETUP else Color(0.03, 0.035, 0.045, 0.75)), GOLD if on else LINE)
		draw_texture_rect_region(_board.picture(d.id, true), Rect2(r.position + Vector2(1, 1), Vector2(36, 34)), Rect2(11, 5, 36, 34), Color.WHITE if left > 0 else Color(0.35, 0.33, 0.32, 0.8))
		text(str(d.cost), r.position + Vector2(2, 8), GOLD if left > 0 else FAINT)
		if left > 1:
			text_right("x%d" % left, r.position + Vector2(37, 34), CREAM)


func _draw_side() -> void:
	var x := SIDE.position.x
	var y := SIDE.position.y
	var w := SIDE.size.x
	var army := box().army()
	var points := army.cost()
	text("POINTS", Vector2(x, y + 8), CREAM)
	text_right("%d / %d" % [points, game.rules.budget], Vector2(x + w, y + 8), GOLD if points <= game.rules.budget else RED)
	draw_rect(Rect2(x, y + 12, w, 5), Color("0a0908"))
	draw_rect(Rect2(x + 1, y + 13, roundf((w - 2) * minf(float(points) / game.rules.budget, 1.0)), 3), Color("c8963a"))
	text("FIGURINES", Vector2(x, y + 29), CREAM)
	text_right("%d / %d" % [army.units.size(), game.rules.max_units], Vector2(x + w, y + 29), LIT)
	text("ARMY", Vector2(x, y + 48), CREAM)
	for i in FigurineBox.ARMIES:
		var r := _slot(i)
		var on := i == box().chosen
		plate(r, WARM if on else Color(0.03, 0.035, 0.045, 0.75), GOLD if on or r.has_point(_mouse) else LINE)
		text_mid(["I", "II", "III"][i], r.get_center() + Vector2(0, 3), LIT if on else CREAM)
	heading("BONUSES", Vector2(x, y + 68), w)
	_over_bonus = -1
	_board.hint_cells = []
	if _bonus.is_empty():
		paragraph("Put figurines together that belong together.", Vector2(x, y + 82), w, DIM)
	for i in mini(_bonus.size(), 9):
		var b := _bonus[i]
		var s: FigurineSynergy = b["synergy"]
		var r := Rect2(x - 2, y + 73 + i * 12, w + 4, 12)
		var on := int(b["step"]) >= 0
		if r.has_point(_mouse) and step == Step.SETUP:
			_over_bonus = i
			lit_bar(r, 0.6)
			for j: int in b["who"]:
				_board.hint_cells.append(ConquestDeployment.on_board(army.units[j]["cell"], side, game.rules))
		draw_rect(Rect2(x, y + 76 + i * 12, 6, 6), GOLD if on else Color("3a342c"))
		text(s.display_name.to_upper(), Vector2(x + 10, y + 82 + i * 12), LIT if on else DIM)
		var next := s.steps[mini(int(b["step"]) + 1, s.steps.size() - 1)]
		text_right("%d / %d" % [b["n"], next], Vector2(x + w, y + 82 + i * 12), GREEN if on else DIM)


## A side's figurines in the fight, with what is left of them.
func _draw_ranks(x: float, of_side: int) -> void:
	var y := BOX.position.y
	var w := 156.0
	var c := ConquestBoardView.MINE if of_side == side else ConquestBoardView.THEIRS
	text("YOUR ARMY" if of_side == side else "THEIR ARMY", Vector2(x, y + 8), c.lightened(0.3))
	text_right("%d%%" % (game.fight.strength(of_side) / 10), Vector2(x + w, y + 8), LIT)
	var row := 0
	for u in game.fight.units:
		if u.side != of_side or (u.called and not u.alive) or row >= 13:
			continue
		var at := Vector2(x, y + 15 + row * 10)
		if u.id == _board.pointed:
			lit_bar(Rect2(at + Vector2(-2, -1), Vector2(w + 4, 10)), 0.6)
		text(u.data.display_name.to_upper(), at + Vector2(0, 7), (LIT if u.alive else FAINT) if not u.called else (DIM if u.alive else FAINT))
		draw_rect(Rect2(at + Vector2(116, 2), Vector2(40, 4)), Color("0a0908"))
		if u.alive:
			draw_rect(Rect2(at + Vector2(117, 3), Vector2(roundf(38.0 * u.health / u.most), 2)), c)
		row += 1


const BONUS_WORDS := {&"magic": "magic armor", &"speed": "hit speed", &"move": "walking speed", &"crit": "lucky hits", &"steady": "less stun and poison", &"regen": "health a second"}


## The figurine he points at: what it is and does.
func _draw_card(r: Rect2) -> void:
	var d: FigurineData = null
	if _over_bonus >= 0 and step == Step.SETUP:
		var s: FigurineSynergy = _bonus[_over_bonus]["synergy"]
		plate(r)
		text(s.display_name.to_upper(), r.position + Vector2(7, 12), GOLD)
		var y := paragraph(s.words, r.position + Vector2(7, 26), r.size.x - 12, CREAM) + 3
		for i in s.steps.size():
			var parts: Array[String] = []
			for k: Variant in s.bonuses[i]:
				parts.append("+%s%s %s" % [str(snappedf(float(s.bonuses[i][k]), 0.1)).trim_suffix(".0"), "" if String(k) in ["armor", "magic", "energy"] else "%", BONUS_WORDS.get(StringName(k), String(k))])
			y = paragraph("%d: %s" % [s.steps[i], ", ".join(parts)], Vector2(r.position.x + 7, y), r.size.x - 12, GREEN if int(_bonus[_over_bonus]["step"]) >= i else DIM)
		return
	if step == Step.FIGHT or step == Step.DONE:
		if _board.pointed >= 0 and _board.pointed < game.fight.units.size():
			d = game.fight.units[_board.pointed].data
	else:
		var id := _on_shelf(_mouse)
		if id == &"" and _hand != &"":
			id = _hand
		if id == &"" and _own_cell(_mouse).x >= 0 and box().army().at(_own_cell(_mouse)) >= 0:
			id = box().army().units[box().army().at(_own_cell(_mouse))]["id"]
		d = ConquestBook.unit(id) if id != &"" else null
	if d == null and not step in [Step.SETUP, Step.FIGHT]:
		return
	plate(r)
	if d == null:
		paragraph("Click a figurine, then a square in your three rows. Right click takes it off." if step == Step.SETUP else ("The figurines fight alone now. Point at one to see what it can do." if step == Step.FIGHT else ""), r.position + Vector2(7, 14), r.size.x - 14, DIM)
		return
	var x := r.position.x + 7
	text(d.display_name.to_upper(), Vector2(x, r.position.y + 11), LIT)
	text_right(str(d.cost), Vector2(r.end.x - 7, r.position.y + 11), GOLD)
	text("%s, %s" % [d.role_name().to_upper(), d.faction_name().to_upper()], Vector2(x, r.position.y + 21), GOLD)
	var half := r.size.x / 2.0
	var facts: Array = [["HEALTH", d.health], ["DAMAGE", d.damage], ["ARMOR", d.armor], ["HITS/S", d.attack_speed], ["MAGIC AR.", d.magic_resist], ["LUCK %", d.crit_chance * 100.0], ["WALK", d.move_speed], ["REACH", d.attack_range]]
	for i in facts.size():
		var at := Vector2(x + (i % 2) * half, r.position.y + 32 + (i / 2) * 9)
		text(facts[i][0], at, DIM)
		text_right(str(snappedf(float(facts[i][1]), 0.1)).trim_suffix(".0"), at + Vector2(half - 14, 0), CREAM)
	if d.ability:
		text(d.ability.display_name.to_upper(), Vector2(x, r.position.y + 72), GREEN)
		if d.uses_energy():
			text_right(str(roundi(d.energy_max)), Vector2(r.end.x - 7, r.position.y + 72), GOLD)
		paragraph(d.ability.words, Vector2(x, r.position.y + 82), r.size.x - 12, CREAM)
	else:
		paragraph(d.words, Vector2(x, r.position.y + 74), r.size.x - 12, CREAM)


func _draw_result() -> void:
	var r := game.result
	var b := Rect2(176, 104, 288, 144)
	UiFrame.gilded(_front, b)
	_front.draw_rect(b.grow(-6), Color("0b0c0f"))
	var won := r.winner == side
	_big("Victory!" if won else ("A Draw" if r.winner < 0 else "Defeat"), 142, 1.0)
	var why := "Both armies fell together." if r.winner < 0 and not r.out_of_time else ("Time is up. " + ("Both armies are equally strong." if r.winner < 0 else "The stronger army wins.") if r.out_of_time else ("Their army is beaten." if won else "Your army is beaten."))
	if r.gave_up >= 0:
		why = "You gave up." if r.gave_up == side else "They gave up."
	UiFrame.text_centered(_front, why.to_upper(), Vector2(320, 158), CREAM)
	UiFrame.text_centered(_front, "LEFT: YOU %d%%   %s %d%%   AFTER %d SECONDS" % [r.strength[side] / 10, game.names[1 - side].to_upper(), r.strength[1 - side] / 10, roundi(r.seconds)], Vector2(320, 171), DIM)
	var best := r.best_of(side)
	if not best.is_empty():
		_front.draw_texture_rect_region(_board.picture(best["id"]), Rect2(180, 177, 60, 40), Rect2(0, 0, 60, 40))
		UiFrame.text(_front, "YOUR BEST: %s" % ConquestBook.unit(best["id"]).display_name.to_upper(), Vector2(238, 194), LIT)
		var did: Array[String] = ["%d damage" % best["dealt"]]
		if int(best["healed"]) > 0:
			did.append("%d healed" % best["healed"])
		if int(best["kills"]) > 0:
			did.append("%d beaten" % best["kills"])
		UiFrame.text(_front, ", ".join(did).to_upper(), Vector2(238, 206), GREEN)
	for p: Array in _buttons():
		_plate_at(p[2], p[1], p[3], _front)


func _draw_hint() -> void:
	var hint_ := SettingsMenu.HINT
	draw_rect(hint_, Color(0.02, 0.025, 0.03, 0.9))
	draw_rect(Rect2(hint_.position, Vector2(hint_.size.x, 1)), GOLD.darkened(0.35))
	draw_rect(Rect2(hint_.position + Vector2(0, hint_.size.y - 1), Vector2(hint_.size.x, 1)), GOLD.darkened(0.55))
	var words := _note if _note_left > 0.0 else String({Step.SETUP: "Set up your army. It is hidden until both are ready.", Step.REVEAL: "", Step.FIGHT: "", Step.DONE: "All figurines go back to their box."}.get(step, ""))
	text(words.to_upper(), hint_.position + Vector2(10, 13), GOLD if _note_left > 0.0 else LIT)
	var x := hint_.end.x - 10.0
	for k: Array in [["ESC", "LEAVE"], ["F", {Step.SETUP: "READY", Step.DONE: "AGAIN"}.get(step, "")]]:
		if k[1] == "":
			continue
		x -= UiFrame.width(k[1])
		text(k[1], Vector2(x, hint_.position.y + 13), DIM)
		x -= UiFrame.width(k[0]) + 11.0
		MenuPage.key_cap(self, k[0], Vector2(x, hint_.position.y + 4))
		x -= 10.0
