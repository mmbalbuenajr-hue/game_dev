class_name ConquestScreen
extends MenuPage
## Crown & Conquest on the screen (docs/conquest.md), in the menu's style: the box of figurines on the left, the board in the middle,
## the army's points and bonuses on the right. Setting up, the reveal, the fight, the result.
## Whom he plays (Kind): a townsman (Conversation), another hunter (ConquestDuels), nobody (he looks on at a table in the town or
## at two hunters), or the test board (F9, `debug_conquest`): against the computer, both sides by hand, or two computers.
## Mouse: a figurine in the box, then a tile; or drag it; a figurine on the board: drag to move, right click to take it back.
## Keys: 1-3 the army, F ready / go on, 1 2 4 speed in the fight, Esc leaves. Group conquest_screen; made by main.gd.

enum Kind { TEST, TOWN, DUEL, WATCH }
enum Step { OFF, SETUP, WAIT, REVEAL, FIGHT, DONE }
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

var kind: Kind = Kind.TEST
var step: Step = Step.OFF
var against: Against = Against.COMPUTER
var game: ConquestMatch
var side: int = 0 ## who looks at the board now; while both sides are set up by hand, first 0, then 1
var speed: int = 1
var boxes: Array[FigurineBox] = [null, null] ## the test board's figurines (lent)
var rival: Townsman ## the townsman he plays
var peer: int = 0 ## or the other hunter
var table: ConquestTableGame ## or the match he looks on at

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
var _pairs: ConquestPairs ## what the army has of each bonus
var _then: ConquestPairs ## and what it would have with what he points at or holds
var _then_key: Array = []
var _lines: Array[Dictionary] = [] # the list of bonuses as it is shown
var _over_bonus: FigurineSynergy = null
var _only: FigurineSynergy = null # the box shows only those of this bonus
var _first: int = 0 # the list of bonuses, scrolled down
var _lit: Dictionary = {} # bonus id -> s it still shines (just reached)
var _match: Dictionary = {} # a townsman's side of it (ConquestClub.play)
var _settled: bool = true
var _gave_up: bool = false
var _liked: float = 0.0 # how much more the townsman likes him for it
var _row: int = 0 # the box, scrolled down
var _clock: float = 0.0 # s left to set up
var _words: String = "" # what the other says at the end
var _wants_again: bool = false # the other hunter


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
	if kind == Kind.TEST or _player == null:
		if boxes[side] == null:
			boxes[side] = FigurineBox.full()
		return boxes[side]
	return _player.figurines


# ---------------------------------------------------------------- beginning and leaving

func open_test() -> void:
	if _sit_down(Kind.TEST):
		game = ConquestMatch.make("You", "Rival")
		_begin_setup()


## A game with one of the townsfolk (he has said yes).
func play_with(who: Townsman) -> void:
	if _sit_down(Kind.TOWN):
		rival = who
		game = ConquestMatch.make("You", who.town.minds.called(who.data.id))
		var rel := who.town.relations
		if not rel.felt.is_connected(_on_felt):
			rel.felt.connect(_on_felt)
		_begin_setup()


## A game with another hunter (ConquestDuels): `which` side is his, `time` s to set up.
func duel(whom: int, which: int, time: float) -> void:
	if kind == Kind.DUEL and step != Step.OFF and peer == whom:
		pass # (once more)
	elif not _sit_down(Kind.DUEL):
		ConquestDuels.of(get_tree()).leave()
		return
	peer = whom
	var names := ["You", ConquestDuels.of(get_tree()).name_of(whom)]
	game = ConquestMatch.make(names[which], names[1 - which])
	_begin_setup(which)
	_clock = time


## He looks on at a table in the town.
func watch(g: ConquestTableGame) -> void:
	if g.game == null or not _sit_down(Kind.WATCH):
		return
	table = g
	game = g.game
	speed = 1
	_look_from(0)
	_board.clear()
	_board.cover = 0.0
	g.ticked.connect(_on_ticked)
	if g.state == ConquestTableGame.State.SETUP:
		step = Step.WAIT
		for i in 2:
			_board.show_army(g.armies[i], i, i * 100)
	else:
		_join_in()


## Or at two hunters: their match, played along from where it must be by now.
func watch_duel(d: Dictionary) -> void:
	if not _sit_down(Kind.WATCH):
		return
	table = null
	game = ConquestMatch.make(d["names"][0], d["names"][1])
	for i in 2:
		game.ready_up(i, ConquestArmy.from_data(d["armies"][i]), int(d["dice"][i]))
	_look_from(0)
	_board.clear()
	game.begin()
	var behind := (Time.get_ticks_msec() - int(d["since"])) / 1000.0 - 3.2
	for i in int(behind * game.rules.ticks_per_second * game.rules.shown_at):
		game.step()
	speed = 1
	_join_in()


func _join_in() -> void:
	step = Step.FIGHT if game.phase == ConquestMatch.Phase.FIGHT else Step.DONE
	_t = 1.0
	_board.take(game.fight)
	_board.awake = 1.0
	_board.cover = 0.0


func _on_ticked(what: Array[Array]) -> void:
	if step == Step.WAIT:
		_join_in()
	if step == Step.FIGHT:
		_board.play(game.fight, what, game.rules.shown_at)
		if game.phase == ConquestMatch.Phase.DONE:
			_finish()


## Makes room on the screen. False if he can't sit down now.
func _sit_down(what: Kind) -> bool:
	_player = get_tree().get_first_node_in_group(&"player") as Player
	if step != Step.OFF or _player == null or _player.is_knocked_out() or _player.in_boat() or _player.is_flying():
		return false
	for node in get_tree().get_nodes_in_group(&"esc_closes"): # whatever is open makes way
		if node != self and node is CanvasItem and (node as CanvasItem).visible:
			(node as CanvasItem).visible = false
	for menu in get_parent().get_children():
		if menu is SettingsMenu and (menu as SettingsMenu).visible:
			(menu as SettingsMenu).close()
	kind = what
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
	return true


func _on_felt(npc: StringName, points: float) -> void:
	if rival and npc == rival.data.id:
		_liked += points


func _begin_setup(which: int = 0) -> void:
	step = Step.SETUP
	_hand = &""
	_ticks = 0.0
	_sure = false
	_note_left = 0.0
	_row = 0
	_only = null
	_first = 0
	_lit = {}
	_clock = 0.0
	_match = {}
	_settled = true
	_gave_up = false
	_liked = 0.0
	_words = ""
	_wants_again = false
	_look_from(which)
	_board.clear()
	_drop_unowned()
	_army_changed()


## A saved army may name figurines he hasn't got any more: they stay out, and he is told.
func _drop_unowned() -> void:
	var kept := ConquestArmy.new()
	var lost: Array[String] = []
	for u in box().army().units:
		if ConquestDeployment.why_not(kept, u["id"], u["cell"], game.rules, box().spare()) == "":
			kept.units.append(u)
		else:
			lost.append(ConquestBook.unit(u["id"]).display_name if ConquestBook.unit(u["id"]) else "?")
	if not lost.is_empty():
		box().set_army(kept)
		_say("Not in your box any more: %s." % ", ".join(lost))


func _look_from(which: int) -> void:
	side = which
	_board.mine = which


func close() -> void:
	visible = false


func _leave() -> void:
	if kind == Kind.TOWN and step in [Step.REVEAL, Step.FIGHT]: # he gets up from the table: lost
		_gave_up = true
	_settle()
	if kind == Kind.DUEL:
		ConquestDuels.of(get_tree()).leave()
	if table and table.ticked.is_connected(_on_ticked):
		table.ticked.disconnect(_on_ticked)
	step = Step.OFF
	for item in _hidden:
		if is_instance_valid(item):
			item.visible = true
	_hidden.clear()
	for b in boxes:
		if b:
			b.give_back()
	if _player:
		_player.figurines.give_back()
		_player.talking = false
	if rival and _words != "" and is_instance_valid(rival):
		SpeechBubble.say(rival.knight, _words, 24.0 if rival.is_seated() else 36.0, 2.2)
	game = null
	table = null
	rival = null
	peer = 0
	_board.clear()


## The match with a townsman is written down and felt, once.
func _settle() -> void:
	if _settled or kind != Kind.TOWN:
		return
	_settled = true
	var club := ConquestClub.of(get_tree())
	if Coop.guest():
		club.ask_settle(_gave_up)
	else:
		club.settle(_match, 1 if _gave_up else -9)


func _on_hurt(_amount: float) -> void:
	if visible:
		close()


# ---------------------------------------------------------------- setting up

func _army_changed() -> void:
	_board.show_army(box().army(), side)
	_pairs = ConquestPairs.new(box().army())
	_then_key = []
	_look_ahead()


## A step more than `before`: it is shown.
func _cheer(before: ConquestPairs) -> void:
	for f in _pairs.found:
		var s: FigurineSynergy = f["synergy"]
		if int(f["step"]) > before.step_of(s.id):
			_lit[s.id] = 1.6
			var cells: Array[Vector2i] = []
			for i: int in f["who"]:
				cells.append(ConquestDeployment.on_board(box().army().units[i]["cell"], side, game.rules))
			_board.cheer(cells, s.display_name.to_upper() + "!", FigurineArt.RARITY[4] if FigurineArt.rim_of(s, f["step"]) == FigurineArt.Rim.GOLD else (FigurineArt.RARITY[3] if int(f["step"]) == 1 else FigurineArt.RARITY[2]))


## Which figurine he is thinking of: the one in his hand, or under the mouse in the box or on the board.
func _thought() -> StringName:
	if step != Step.SETUP:
		return &""
	if _hand != &"":
		return _hand
	var id := _on_shelf(_mouse)
	if id == &"" and _own_cell(_mouse).x >= 0 and box().army().at(_own_cell(_mouse)) >= 0:
		id = box().army().units[box().army().at(_own_cell(_mouse))]["id"]
	return id


## May one more of him join (there is one left, and points and room for him)?
func _can_join(d: FigurineData) -> bool:
	var army := box().army()
	return int(box().spare().get(d.id, 0)) > army.count_of(d.id) and army.units.size() < game.rules.max_units and army.cost() + d.cost <= game.rules.budget \
			and (d.most_in_army <= 0 or army.count_of(d.id) < d.most_in_army)


## Works out what the figurine he thinks of would bring, once for each figurine and tile; and the list of bonuses.
func _look_ahead() -> void:
	var id := _thought()
	var on_board := _hand == &"" and _on_shelf(_mouse) == &""
	var cell := Vector2i(-99, -99)
	if _hand != &"" and _own_cell(_mouse).x >= 0 and box().army().at(_own_cell(_mouse)) < 0:
		cell = _own_cell(_mouse)
	var key := [id, cell, on_board, _hand]
	if key == _then_key:
		return
	_then_key = key
	_then = _pairs.with(id, cell) if id != &"" and not on_board and _can_join(ConquestBook.unit(id)) else null
	_lines = _pairs.found.duplicate()
	if _then: # what he would begin
		for f in _then.found:
			var s: FigurineSynergy = f["synergy"]
			if _pairs.n_of(s.id) == 0:
				_lines.append({"synergy": s, "n": 0, "step": -1, "who": [] as Array[int]})
	_board.gold = []
	if _hand != &"":
		var free: Array[Vector2i] = []
		for y in game.rules.deploy_rows:
			for x in game.rules.board.x:
				if ConquestDeployment.why_not(box().army(), _hand, Vector2i(x, y), game.rules, box().spare()) == "":
					free.append(Vector2i(x, y))
		for c in _pairs.good_spots(_hand, free):
			_board.gold.append(ConquestDeployment.on_board(c, side, game.rules))


func choose_army(i: int) -> void:
	if step == Step.SETUP and not box().armies.is_empty():
		box().chosen = posmod(i, box().armies.size())
		_drop_unowned()
		_army_changed()


## Puts one on a square of his own rows. Returns why not ("": it stands).
func place(id: StringName, cell: Vector2i) -> String:
	var why := ConquestDeployment.why_not(box().army(), id, cell, game.rules, box().spare())
	if why == "":
		var before := _pairs
		box().army().units.append({"id": id, "cell": cell})
		_army_changed()
		_cheer(before)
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
	if kind == Kind.TEST and against == Against.WATCH and box().army().units.is_empty():
		press("auto")
	var dice := randi() & 0x3fffffff
	var wrong := ConquestDeployment.problems(box().army(), game.rules, box().spare())
	if not wrong.is_empty():
		_say(wrong[0])
		return
	_hand = &""
	var army := box().army().copy()
	match kind:
		Kind.TEST:
			game.ready_up(side, army, dice)
			box().lend(army)
			if against == Against.MYSELF and side == 0: # now the other side, unseen by the first
				_board.clear()
				_look_from(1)
				_army_changed()
				_say("%s is ready. Now set up the army of %s." % [game.names[0], game.names[1]])
				return
			if against != Against.MYSELF:
				var seed_ := randi() & 0x3fffffff
				game.ready_up(1, ConquestRecruiter.army(seed_, game.rules, {}, {}, 3), seed_)
			_reveal()
		Kind.TOWN:
			game.ready_up(0, army, dice)
			box().lend(army)
			step = Step.WAIT
			var club := ConquestClub.of(get_tree())
			if Coop.guest():
				club.ask_match(rival.data.id, army, dice, _his_army)
			else:
				_match = club.play(rival.data.id, army, dice, box().owned, Relations.ME, "You")
				_his_army([_match["army"], _match["dice"]] if not _match.is_empty() else [])
		Kind.DUEL:
			box().lend(army)
			step = Step.WAIT
			ConquestDuels.of(get_tree()).ready_up(army, dice)


## The townsman has set up, too.
func _his_army(his: Array) -> void:
	if step != Step.WAIT or kind != Kind.TOWN:
		return
	if his.is_empty() or not game.ready_up(1, ConquestArmy.from_data(his[0]), int(his[1])).is_empty():
		box().give_back()
		game = game.rematch()
		_begin_setup()
		_say("That did not work. Try again.")
		return
	_settled = false
	_reveal()


## What comes from the other hunter, by way of the host.
func hear(what: String, more: Array) -> void:
	if kind != Kind.DUEL or step == Step.OFF:
		return
	match what:
		"is_ready":
			_say("%s is ready." % game.names[1 - side])
		"wrong":
			_player.figurines.give_back()
			step = Step.SETUP
			_say(String(more[0]))
		"fight": # [both armies, both dice]
			game = ConquestMatch.make(game.names[0], game.names[1])
			for i in 2:
				game.ready_up(i, ConquestArmy.from_data(more[0][i]), int(more[1][i]))
			_reveal()
		"again":
			_wants_again = true
			_say("%s wants to play again." % game.names[1 - side])
		"result": # the host saw it end another way: his word counts
			if game.result:
				game.result.winner = int(more[0])
		"gone":
			if more[0] == "went":
				peer = 0
				_say("%s has left the table." % game.names[1 - side])
				return
			_say({"late": "Time is up. The game is off.", "left": "%s has left the table.", "lost": "%s is gone."}[more[0]].replace("%s", game.names[1 - side]))
			if step == Step.DONE:
				peer = 0
			else:
				Coop.me.notice.emit(_note.to_upper())
				close()


func _reveal() -> void:
	step = Step.REVEAL
	_t = 0.0
	if kind == Kind.TEST:
		_look_from(0)
	_board.clear()
	for i in 2:
		_board.show_army(game.army(i), i, i * 100)
		for u in game.army(i).units: # he has met them now
			_player.figurines.see(u["id"])
	_board.fits = []
	_player.play_sound(&"leaves_rustle")


func again() -> void:
	if kind == Kind.WATCH:
		return
	if kind == Kind.DUEL:
		if peer:
			_say("Waiting for %s." % game.names[1 - side])
			ConquestDuels.of(get_tree()).again()
		return
	if kind == Kind.TOWN and rival:
		var said := ConquestClub.of(get_tree()).answer(rival)
		if not said[0]:
			_say(ConquestClub.of(get_tree()).line(said[1], rival.data.id))
			return
	for b: FigurineBox in boxes + [_player.figurines]:
		if b:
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
	_gave_up = true
	if kind == Kind.DUEL:
		ConquestDuels.of(get_tree()).leave()
		peer = 0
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
	if rival and (not is_instance_valid(rival) or _player.global_position.distance_to(rival.knight.global_position) > 160.0) and step == Step.SETUP:
		close()
		return
	if rival: # (he waits for him: no walking off to work)
		rival.listen()
		if Coop.guest() and fmod(_t, 6.0) < delta:
			Coop.ask(&"talk", [rival.data.id])
	if table and table.state == ConquestTableGame.State.GONE and step != Step.DONE:
		close()
		return
	if _clock > 0.0 and step == Step.SETUP:
		_clock -= delta
		if _clock <= 0.0: # time is up: as it stands
			if box().army().units.is_empty():
				press("auto")
			ready_up()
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
		Step.FIGHT when table == null:
			_ticks += minf(delta, 0.1) * game.rules.ticks_per_second * speed * game.rules.shown_at
			while _ticks >= 1.0 and step == Step.FIGHT:
				_ticks -= 1.0
				_board.play(game.fight, game.step(), speed * game.rules.shown_at)
				if game.phase == ConquestMatch.Phase.DONE:
					_finish()
	_show_where()
	for id: StringName in _lit.keys():
		_lit[id] -= delta
		if _lit[id] <= 0.0:
			_lit.erase(id)
	queue_redraw()


## The tiles where what he has in his hand may stand.
func _show_where() -> void:
	_board.fits = []
	_board.hint_cells = []
	_board.tags = []
	if step != Step.SETUP:
		_board.gold = []
		_over_bonus = _bonus_under(_mouse) if step in [Step.FIGHT, Step.DONE] else null
		return
	_look_ahead()
	_over_bonus = null
	for i in _rows_shown():
		if _bonus_rect(i).has_point(_mouse) and _first + i < _lines.size():
			_over_bonus = _lines[_first + i]["synergy"]
	var army := box().army()
	var id := _thought()
	for u in army.units: # who belongs with the bonus or the figurine he looks at
		var d := ConquestBook.unit(u["id"])
		var with: Array[FigurineSynergy] = []
		if _over_bonus and _over_bonus.kind == FigurineSynergy.Kind.FORMATION:
			for f in _pairs.found:
				if f["synergy"] == _over_bonus and army.units.find(u) in f["who"]:
					with.append(_over_bonus)
		elif _over_bonus:
			with.assign(ConquestPairs.of_unit(d).filter(func(s: FigurineSynergy) -> bool: return s == _over_bonus))
		elif id != &"" and d.id != id:
			with = ConquestPairs.shared(ConquestBook.unit(id), d)
		if not with.is_empty():
			var tile := ConquestDeployment.on_board(u["cell"], side, game.rules)
			_board.hint_cells.append(tile)
			_board.tags.append([tile, with])
	if step == Step.SETUP and _hand != &"":
		for y in game.rules.deploy_rows:
			for x in game.rules.board.x:
				if ConquestDeployment.why_not(box().army(), _hand, Vector2i(x, y), game.rules, box().spare()) == "":
					_board.fits.append(ConquestDeployment.on_board(Vector2i(x, y), side, game.rules))


func _finish() -> void:
	step = Step.DONE
	_t = 0.0
	for b: FigurineBox in boxes + [_player.figurines]: # all go home, the fallen too
		if b:
			b.give_back()
	_settle()
	if kind == Kind.TOWN:
		var won := 1 if game.result.winner == 0 else (-1 if game.result.winner == 1 else 0)
		_words = ConquestClub.of(get_tree()).after_words(rival.data.id, won, absi(game.result.strength[0] - game.result.strength[1]) < 250)
	elif kind == Kind.DUEL and peer:
		ConquestDuels.of(get_tree()).done(game.result.digest)
	_player.play_sound(&"shield_ready" if game.result.winner == side else (&"shield_break" if game.result.winner == 1 - side else &"trunk_knock"))


## Straight to the end.
func skip() -> void:
	if step == Step.FIGHT and table == null:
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
			var out: Array = [["against", "AGAINST: " + AGAINST[against], Rect2(x, 231, 130, 16), false]] if kind == Kind.TEST else []
			out.append_array([["auto", "CHOOSE FOR ME", Rect2(x, 249, 130, 16), false], ["clear", "TAKE ALL OFF", Rect2(x, 267, 130, 16), false],
				["ready", "READY", Rect2(x, 288, 130, 16), true]])
			return out
		Step.WAIT when kind == Kind.WATCH:
			return [["leave", "LEAVE", Rect2(x, 288, 130, 16), false]]
		Step.FIGHT when kind == Kind.WATCH:
			return [["leave", "LEAVE", Rect2(x, 288, 130, 16), false]]
		Step.DONE when kind == Kind.WATCH or (kind == Kind.DUEL and peer == 0):
			return [["leave", "LEAVE", Rect2(320 - 65, 222, 130, 16), true]]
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
			box().set_army(ConquestRecruiter.army(randi() & 0xffffff, game.rules, {}, box().spare(), 3))
			_army_changed()
		"clear":
			box().set_army(ConquestArmy.new())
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


## What he owns, sixteen to a view; the wheel turns on.
func _in_box() -> Array[FigurineData]:
	var out: Array[FigurineData] = []
	for d in ConquestBook.units():
		if box().count(d.id) > 0 and (_only == null or _belongs(d, _only)):
			out.append(d)
	return FigurineSort.sorted(out, _pairs)


## The words over the box that sort it.
func _sort_rect(i: int) -> Rect2:
	var x := BOX.position.x
	for k in i:
		x += UiFrame.width(FigurineSort.NAMES[k].to_upper()) + 12.0
	return Rect2(x, BOX.position.y - 14.0, UiFrame.width(FigurineSort.NAMES[i].to_upper()) + 9.0, 12)


## Can he count for that bonus? (Those who stand well together: whoever may stand there.)
func _belongs(d: FigurineData, s: FigurineSynergy) -> bool:
	if s.key in [&"free_company", &"alliance"]:
		return true
	if s.kind != FigurineSynergy.Kind.FORMATION:
		return s in ConquestPairs.of_unit(d)
	return d.role in {&"shield_wall": [FigurineData.Role.GUARDIAN, FigurineData.Role.WARRIOR, FigurineData.Role.SPEARMAN], &"bow_line": [FigurineData.Role.ARCHER],
		&"bodyguard": [FigurineData.Role.COMMANDER], &"wedge": [FigurineData.Role.CAVALRY]}.get(s.key, [])


func _shown() -> Array[FigurineData]:
	var all := _in_box()
	_row = clampi(_row, 0, maxi(ceili(all.size() / 4.0) - 4, 0))
	return all.slice(_row * 4, _row * 4 + 16)


func _slot(i: int) -> Rect2: # < the army >
	return Rect2(SIDE.position.x + (0.0 if i == 0 else SIDE.size.x - 14.0), SIDE.position.y + 34, 14, 14)


func _on_shelf(at: Vector2) -> StringName:
	var all := _shown()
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
	if mb.pressed and step == Step.SETUP and mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		if _mouse.x > SIDE.position.x - 4.0:
			_first = clampi(_first + (1 if mb.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1), 0, maxi(_lines.size() - _rows_shown(), 0))
			return
		_row += 1 if mb.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1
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
	for i in 2:
		if _slot(i).has_point(_mouse):
			choose_army(box().chosen + (1 if i == 1 else -1))
			return
	for i in FigurineSort.NAMES.size():
		if _sort_rect(i).has_point(_mouse):
			FigurineSort.choose(i as FigurineSort.By)
			_row = 0
			_player.play_sound(&"pluck")
			return
	for i in _rows_shown(): # a bonus: the box shows only those who belong to it; once more: all
		if _bonus_rect(i).has_point(_mouse) and _first + i < _lines.size():
			var s: FigurineSynergy = _lines[_first + i]["synergy"]
			_only = null if _only == s else s
			_row = 0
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
				if kind == Kind.WATCH:
					close()
				else:
					again()
	for i in 4:
		if event.is_action_pressed(StringName("hotbar_%d" % (i + 1))):
			if step == Step.SETUP:
				choose_army(i)
			elif step == Step.FIGHT and i != 2 and kind != Kind.WATCH:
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
	if kind == Kind.WATCH and step == Step.WAIT:
		_draw_watch_setup()
	elif step in [Step.SETUP, Step.WAIT, Step.REVEAL]:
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
	var all := _shown()
	if step == Step.SETUP:
		for i in FigurineSort.NAMES.size():
			var r := _sort_rect(i)
			var on := int(FigurineSort.by) == i
			text(FigurineSort.NAMES[i].to_upper(), r.position + Vector2(1, 9), GOLD if on else (LIT if r.has_point(_mouse) else DIM))
			if on: # a line under it, and which way round
				draw_rect(Rect2(r.position + Vector2(1, 11), Vector2(r.size.x - 9, 1)), GOLD)
				var tip := Vector2(r.end.x - 4, r.position.y + (3 if FigurineSort.turned else 8))
				for k in 3:
					draw_rect(Rect2(tip + Vector2(-k, k if FigurineSort.turned else -k), Vector2(k * 2 + 1, 1)), GOLD)
		var many := ceili(_in_box().size() / 4.0)
		if many > 4: # how far down he is
			var tall := BOX.size.y - 1.0
			draw_rect(Rect2(BOX.end.x + 1, BOX.position.y, 2, tall), Color(LINE, 0.6))
			draw_rect(Rect2(BOX.end.x + 1, BOX.position.y + roundf(tall * _row / many), 2, roundf(tall * 4.0 / many)), GOLD)
	var free := box().spare()
	var army := box().army()
	var thought := ConquestBook.unit(_thought()) if _thought() != &"" else null
	var pulse := 0.5 + 0.5 * sin(_t * 5.0)
	for i in all.size():
		var r := _shelf(i)
		var d := all[i]
		var left := int(free.get(d.id, 0)) - (army.count_of(d.id) if step == Step.SETUP else 0)
		var on := d.id == _hand and _from.x < 0
		var may := step == Step.SETUP and _can_join(d)
		var out_ := _over_bonus != null and not _belongs(d, _over_bonus) # (he looks at a bonus this one has no part in)
		var edge := GOLD if on else LINE
		var his := ConquestPairs.of_unit(d)
		var pair: Array[FigurineSynergy] = []
		if thought and thought != d:
			pair = ConquestPairs.shared(thought, d)
		if not on and (not pair.is_empty() or (_over_bonus and not out_)):
			edge = Color("c79a4e")
		plate(r, WARM if on else (Color(0.2, 0.17, 0.13, 0.9) if r.has_point(_mouse) and step == Step.SETUP else Color(0.03, 0.035, 0.045, 0.75)), edge)
		var dim := 0.35 if out_ else 1.0
		draw_texture_rect_region(_board.picture(d.id, true), Rect2(r.position + Vector2(1, 1), Vector2(30, 34)), Rect2(14, 5, 30, 34), Color(dim, dim, dim) if left > 0 else Color(0.35, 0.33, 0.32, 0.8))
		text(str(d.cost), r.position + Vector2(2, 8), GOLD if left > 0 else FAINT)
		if left > 1:
			text_right("x%d" % left, r.position + Vector2(37, 34), CREAM)
		# his coats of arms: gold and beating, if he would fill a step now; bright, if he adds to one begun; else dark
		for k in his.size():
			var at := r.position + (Vector2(24, 1 + (k - his.size() + 2) * 13) if k >= his.size() - 2 else Vector2(1, 20))
			var gain := _pairs.gain(d, his[k]) if may else ConquestPairs.Gain.NONE
			if gain == ConquestPairs.Gain.COMPLETES and not out_:
				draw_rect(Rect2(at - Vector2(1, 1), FigurineArt.EMBLEM + Vector2(2, 2)), Color(1.0, 0.8, 0.3, 0.25 + 0.5 * pulse))
				FigurineArt.emblem(self, his[k], at, FigurineArt.Rim.GOLD)
			else:
				var bright := 1.0 if gain == ConquestPairs.Gain.ADDS or his[k] in pair or his[k] == _over_bonus else 0.45
				FigurineArt.emblem(self, his[k], at, FigurineArt.Rim.NONE, Color(bright * dim, bright * dim, bright * dim))
	if all.is_empty() and _only:
		paragraph("You have none of these.", BOX.position + Vector2(8, 14), BOX.size.x - 12, DIM)


const BONUS_H := 15.0


func _bonus_top() -> float:
	return SIDE.position.y + 54.0


## How many bonuses there is room for over the buttons.
func _rows_shown() -> int:
	return int(((_buttons()[0][2] as Rect2).position.y - 3.0 - _bonus_top()) / BONUS_H) if step == Step.SETUP else 8


func _bonus_rect(i: int) -> Rect2:
	return Rect2(SIDE.position.x - 3, _bonus_top() + i * BONUS_H, SIDE.size.x + 6, BONUS_H)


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
	for i in 2:
		var r := _slot(i)
		plate(r, Color(0.03, 0.035, 0.045, 0.75), GOLD if r.has_point(_mouse) and step == Step.SETUP else LINE)
		text_mid("<" if i == 0 else ">", r.get_center() + Vector2(0, 3), CREAM)
	FigurineArt.write_mid(self, box().armies[box().chosen]["name"], Vector2(x + w / 2.0, y + 45), 13, LIT)
	if kind == Kind.DUEL and step == Step.SETUP and _clock > 0.0:
		text_mid("%d:%02d" % [int(_clock) / 60, int(_clock) % 60], Vector2(BOARD_AT.x + 262, 48), RED if _clock < 15.0 else LIT)
	if _lines.is_empty():
		heading("BONUSES", Vector2(x, y + 68), w)
		paragraph("Figurines with the same coat of arms make each other stronger.", Vector2(x, y + 82), w, DIM)
	var pulse := 0.5 + 0.5 * sin(_t * 5.0)
	var room := _rows_shown()
	_first = clampi(_first, 0, maxi(_lines.size() - room, 0))
	for i in mini(_lines.size() - _first, room):
		var s: FigurineSynergy = _lines[_first + i]["synergy"]
		var n := int(_lines[_first + i]["n"])
		var at_step := int(_lines[_first + i]["step"])
		var more := maxi(_then.n_of(s.id) - n, 0) if _then else 0
		var grows := _then != null and _then.step_of(s.id) > at_step
		var r := _bonus_rect(i)
		if _over_bonus == s or _only == s:
			lit_bar(r, 0.6)
		elif _lit.has(s.id):
			lit_bar(r, 1.4 * float(_lit[s.id]) / 1.6)
		elif more > 0:
			lit_bar(r, 0.35 + (0.35 * pulse if grows else 0.0))
		# with what he holds it would be the next metal: the coat of arms beats between the two
		var rim := FigurineArt.rim_of(s, _then.step_of(s.id) if grows and fmod(_t, 0.8) < 0.5 else at_step)
		FigurineArt.emblem(self, s, r.position + Vector2(2, 0), rim)
		text(FigurineArt.kin(s).to_upper(), r.position + Vector2(19, 10), LIT if at_step >= 0 or grows else DIM)
		FigurineArt.pips(self, s, n, more, r.position + Vector2(r.size.x - 3, 3), FigurineArt.METAL[rim], Color("2e2a26"), 0.35 + 0.65 * pulse)
	if _lines.size() > room: # there are more: the wheel
		var tall_ := room * BONUS_H
		draw_rect(Rect2(x + w + 5, _bonus_top() + tall_ * _first / _lines.size(), 1, tall_ * room / _lines.size()), GOLD)


## He looks on while they set up: what each has on the board.
func _draw_watch_setup() -> void:
	for i in 2:
		var x := BOX.position.x if i == 0 else SIDE.position.x
		var army: ConquestArmy = table.armies[i] if table else null
		text(game.names[i].to_upper(), Vector2(x, BOX.position.y + 8), (ConquestBoardView.MINE if i == 0 else ConquestBoardView.THEIRS).lightened(0.3))
		for k in mini(army.units.size(), 12) if army else 0:
			text(ConquestBook.unit(army.units[k]["id"]).display_name.to_upper(), Vector2(x, BOX.position.y + 24 + k * 10), CREAM)
	_draw_card(CARD)


## The coats of arms of the bonuses an army has reached, in a row (while it fights): [FigurineSynergy, step, rect].
func _badges(of_side: int) -> Array:
	var out: Array = []
	if game == null or game.army(of_side) == null:
		return out
	if not _reached.has(game.army(of_side)):
		if _reached.size() > 3:
			_reached.clear()
		_reached[game.army(of_side)] = ConquestPairs.new(game.army(of_side)).found.filter(func(f: Dictionary) -> bool: return int(f["step"]) >= 0)
	for f: Dictionary in _reached[game.army(of_side)]:
		out.append([f["synergy"], f["step"], Rect2(Vector2(BOX.position.x if of_side == side else SIDE.position.x, 0) + Vector2(out.size() * 15.0, 180.0), FigurineArt.EMBLEM)])
	return out.slice(0, 10)


var _reached: Dictionary = {} # army -> its bonuses


func _bonus_under(at: Vector2) -> FigurineSynergy:
	for of_side in 2:
		for b: Array in _badges(of_side):
			if (b[2] as Rect2).grow(1.0).has_point(at):
				return b[0]
	return null


## A side's figurines in the fight, with what is left of them.
func _draw_ranks(x: float, of_side: int) -> void:
	var y := BOX.position.y
	var w := 156.0
	var c := ConquestBoardView.MINE if of_side == side else ConquestBoardView.THEIRS
	text(game.names[of_side].to_upper() if kind == Kind.WATCH else ("YOUR ARMY" if of_side == side else "THEIR ARMY"), Vector2(x, y + 8), c.lightened(0.3))
	text_right("%d%%" % (game.fight.strength(of_side) / 10), Vector2(x + w, y + 8), LIT)
	var row := 0
	for u in game.fight.units:
		if u.side != of_side or (u.called and not u.alive) or row >= 11:
			continue
		var at := Vector2(x, y + 15 + row * 10)
		if u.id == _board.pointed:
			lit_bar(Rect2(at + Vector2(-2, -1), Vector2(w + 4, 10)), 0.6)
		text(u.data.display_name.to_upper(), at + Vector2(0, 7), (LIT if u.alive else FAINT) if not u.called else (DIM if u.alive else FAINT))
		draw_rect(Rect2(at + Vector2(116, 2), Vector2(40, 4)), Color("0a0908"))
		if u.alive:
			draw_rect(Rect2(at + Vector2(117, 3), Vector2(roundf(38.0 * u.health / u.most), 2)), c)
		row += 1
	for b: Array in _badges(of_side):
		var shine := float(_board.shines.get([of_side, (b[0] as FigurineSynergy).id], 0.0)) # it does something now
		if shine > 0.0:
			draw_rect((b[2] as Rect2).grow(2.0), Color(1.0, 0.85, 0.4, minf(shine, 1.0) * 0.75))
		FigurineArt.emblem(self, b[0], (b[2] as Rect2).position - Vector2(0, roundf(shine * 2.0)), FigurineArt.rim_of(b[0], b[1]))


## The figurine he points at: what it is and does.
func _draw_card(r: Rect2) -> void:
	var d: FigurineData = null
	if _over_bonus:
		var s := _over_bonus
		var reached := _pairs.step_of(s.id) if step == Step.SETUP else -1
		if step != Step.SETUP:
			for of_side in 2:
				for b: Array in _badges(of_side):
					if b[0] == s and (b[2] as Rect2).grow(1.0).has_point(_mouse):
						reached = b[1]
		plate(r)
		FigurineArt.emblem(self, s, r.position + Vector2(5, 4), FigurineArt.rim_of(s, reached))
		text(s.display_name.to_upper(), r.position + Vector2(22, 13), GOLD)
		var y := r.position.y + 25
		if not s.beats.is_empty(): # whom it is good against, and who is good against it
			for k in 2:
				var them: Array = s.beats.map(func(p: StringName) -> FigurineSynergy: return ConquestBook.synergy(p)) if k == 0 else ConquestBook.hunters(s.key)
				text(["BEATS", "FEARS"][k], Vector2(r.position.x + 6 + k * 76, y + 5), GREEN if k == 0 else RED)
				for i in them.size():
					FigurineArt.emblem(self, them[i], Vector2(r.position.x + 41 + k * 76 + i * 15, y - 5))
			y += 17
		var show_ := ([reached, reached + 1] if reached < s.steps.size() - 1 else [maxi(reached - 1, 0), reached]) if reached >= 0 else [0, 1]
		for i: int in show_: # what it does now, and what the next step would add
			if i >= s.steps.size() or y > r.end.y - 14:
				break
			var lines := _lines_of(FigurineArt.step_words(s, i), r.size.x - 24)
			if y + lines * 9 > r.end.y + 6 and i != show_[0]:
				break
			text("%d" % s.steps[i], Vector2(r.position.x + 6, y), GOLD if reached >= i else DIM)
			y = paragraph(FigurineArt.step_words(s, i), Vector2(r.position.x + 18, y), r.size.x - 24, GREEN if reached >= i else DIM) + 2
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
	plate(r, Color(0.03, 0.035, 0.045, 0.75), FigurineArt.RARITY[d.rarity].darkened(0.4) if d else LINE)
	if d == null:
		paragraph("Click a figurine, then a place in your three rows. Right click takes it off. Same coat of arms: they belong together. If it shines gold, this one brings a bonus now." if step == Step.SETUP else ("The figurines fight alone now. Point at one to see what it can do." if step == Step.FIGHT else ""), r.position + Vector2(7, 14), r.size.x - 14, DIM)
		return
	var x := r.position.x + 7
	text(d.display_name.to_upper(), Vector2(x, r.position.y + 11), LIT)
	text_right(str(d.cost), Vector2(r.end.x - 7, r.position.y + 11), GOLD)
	FigurineArt.gem(self, Vector2(r.end.x - 22, r.position.y + 8), d.rarity)
	text(" + ".join(d.factions().map(func(f: StringName) -> String: return FigurineData.FACTIONS[f]) + [d.role_name()]).to_upper(), Vector2(x, r.position.y + 21), GOLD)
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


## How many lines `paragraph` makes of it.
func _lines_of(t: String, width: float) -> int:
	var n := 1
	var line := ""
	for word in t.to_upper().split(" "):
		var longer := word if line == "" else line + " " + word
		if line != "" and UiFrame.width(longer) > width:
			n += 1
			line = word
		else:
			line = longer
	return n


func _draw_result() -> void:
	var r := game.result
	var b := Rect2(176, 104, 288, 144)
	UiFrame.gilded(_front, b)
	_front.draw_rect(b.grow(-6), Color("0b0c0f"))
	var won := r.winner == side or kind == Kind.WATCH and r.winner >= 0
	_big(game.names[r.winner] + " wins!" if kind == Kind.WATCH and r.winner >= 0 else "Victory!" if won else ("A Draw" if r.winner < 0 else "Defeat"), 142, 1.0)
	var why := "Both armies fell together." if r.winner < 0 and not r.out_of_time else ("Time is up. " + ("Both armies are equally strong." if r.winner < 0 else "The stronger army wins.") if r.out_of_time else ("%s's army is beaten." % game.names[1 - r.winner] if kind == Kind.WATCH else "Their army is beaten." if won else "Your army is beaten."))
	if r.gave_up >= 0:
		why = "You gave up." if r.gave_up == side else "They gave up."
	UiFrame.text_centered(_front, why.to_upper(), Vector2(320, 158), CREAM)
	UiFrame.text_centered(_front, "LEFT: %s %d%%   %s %d%%   AFTER %d SECONDS" % [game.names[side].to_upper(), r.strength[side] / 10, game.names[1 - side].to_upper(), r.strength[1 - side] / 10, roundi(r.seconds)], Vector2(320, 171), DIM)
	var best := r.best_of(side)
	if not best.is_empty():
		_front.draw_texture_rect_region(_board.picture(best["id"]), Rect2(180, 177, 60, 40), Rect2(0, 0, 60, 40))
		UiFrame.text(_front, ("BEST: %s" if kind == Kind.WATCH else "YOUR BEST: %s") % ConquestBook.unit(best["id"]).display_name.to_upper(), Vector2(238, 194), LIT)
		var did: Array[String] = ["%d damage" % best["dealt"]]
		if int(best["healed"]) > 0:
			did.append("%d healed" % best["healed"])
		if int(best["kills"]) > 0:
			did.append("%d beaten" % best["kills"])
		UiFrame.text(_front, ", ".join(did).to_upper(), Vector2(238, 206), GREEN)
	if _words != "":
		FigurineArt.write_mid(_front, "\"%s\"" % _words, Vector2(320, 258), 14, LIT)
	if absf(_liked) >= 0.5:
		UiFrame.text(_front, "%s LIKES YOU MORE" % game.names[1].to_upper() if _liked > 0.0 else "%s IS ANGRY" % game.names[1].to_upper(), Vector2(238, 217), Color("e89aa0"))
	for p: Array in _buttons():
		_plate_at(p[2], p[1], p[3], _front)


func _draw_hint() -> void:
	var hint_ := SettingsMenu.HINT
	draw_rect(hint_, Color(0.02, 0.025, 0.03, 0.9))
	draw_rect(Rect2(hint_.position, Vector2(hint_.size.x, 1)), GOLD.darkened(0.35))
	draw_rect(Rect2(hint_.position + Vector2(0, hint_.size.y - 1), Vector2(hint_.size.x, 1)), GOLD.darkened(0.55))
	var words := _note if _note_left > 0.0 else ("Only %s in the box. Click it again to see all." % FigurineArt.kin(_only) if _only and step == Step.SETUP else "") if _note_left > 0.0 or (_only and step == Step.SETUP) else String({Step.SETUP: "Set up your army. It is hidden until both are ready.", Step.WAIT: "They set up their armies." if kind == Kind.WATCH else "You are ready. Waiting for %s." % game.names[1 - side], Step.REVEAL: "", Step.FIGHT: "", Step.DONE: "All figurines go back to their box."}.get(step, ""))
	text(words.to_upper(), hint_.position + Vector2(10, 13), GOLD if _note_left > 0.0 else LIT)
	var x := hint_.end.x - 10.0
	for k: Array in [["ESC", "LEAVE"], ["F", {Step.SETUP: "READY", Step.DONE: "AGAIN" if kind != Kind.WATCH else "LEAVE"}.get(step, "")]]:
		if k[1] == "":
			continue
		x -= UiFrame.width(k[1])
		text(k[1], Vector2(x, hint_.position.y + 13), DIM)
		x -= UiFrame.width(k[0]) + 11.0
		MenuPage.key_cap(self, k[0], Vector2(x, hint_.position.y + 4))
		x -= 10.0
