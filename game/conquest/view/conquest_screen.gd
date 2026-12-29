class_name ConquestScreen
extends MenuPage
## Crown & Conquest on the screen (docs/conquest.md), in the menu's style: the box of figurines on the left, the board in the middle,
## the army's points and bonuses on the right. Setting up, the reveal, the fight, the result.
## Whom he plays (Kind): a townsman (Conversation), another hunter (ConquestDuels), nobody (he looks on at a table in the town or
## at two hunters), or the test board (F9, `debug_conquest`): against the computer, both sides by hand, or two computers.
## Mouse: a figurine in the box, then a tile; or drag it; a figurine on the board: drag to move, right click to take it back.
## Keys: 1-3 the army, F ready / go on, 1 2 4 speed in the fight, Esc asks whether he wants to leave (`ask_to_leave`). Group conquest_screen; made by main.gd.

enum Kind { TEST, TOWN, DUEL, WATCH }
enum Step { OFF, SETUP, WAIT, REVEAL, FIGHT, DONE }
enum Against { COMPUTER, MYSELF, WATCH }

const FRAME := Rect2(4, 20, 632, 298)
const BOARD_AT := Vector2(180, 54)
const TABS := Rect2(13, 32, 156, 13) ## how the box is sorted
const PEOPLES := Vector2(13, 48) ## the coats of arms that show one people only
const BOX := Rect2(13, 65, 156, 121)
const CELL := Vector2(39, 36)
const HEAD := 12.0 ## a heading in the box: One point
const BAR := Rect2(171, 65, 3, 120) ## how far down the box he is
const CARD := Rect2(12, 189, 162, 123)
const SIDE := Rect2(468, 32, 158, 279)
const LIST_Y := 92.0 ## where the list of his army begins
const MAN_H := 11.0 ## a row of it
const TALL := 10 ## the size of the writing
const GREEN := Color("8fbf6a")
const WARM := Color(0.45, 0.29, 0.14, 0.9)
const ASK := Rect2(210, 122, 220, 92) ## "Leave the game?"
const TESTS := {ConquestBook.Mode.DUEL: "1 against 1", ConquestBook.Mode.THREE: "3, each alone", ConquestBook.Mode.FOUR: "4, each alone"} ## what the test board offers
const AGAINST: Array[String] = ["the computer", "both are me", "only watch"]

var kind: Kind = Kind.TEST
var step: Step = Step.OFF
var against: Against = Against.COMPUTER
var test_mode: int = ConquestBook.Mode.DUEL ## the kind of game on the test board (TESTS)
var game: ConquestMatch
var side: int = 0 ## who looks at the board now (his seat: in a battle of two against two, two seats are on one side: `team`); while both sides are set up by hand, first 0, then 1
var speed: int = 1
var boxes: Array[FigurineBox] = [null, null] ## the test board's figurines (lent)
var rival: Townsman ## the townsman he plays
var peer: int = 0 ## or the other hunter (one of them)
var seats: Array = [] ## everybody at the board with him: hunters (their peer) and townsfolk (ConquestDuels)
var watched: Dictionary = {} ## or the two hunters (ConquestDuels.running)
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
var _man: int = 0 # the list of his army, scrolled down
var _pulls: bool = false # he drags the box's bar
var _clock: float = 0.0 # s left to set up
var _words: String = "" # what the other says at the end
var _wants_again: bool = false # the other hunter
var _heard: float = 0.0 # s since the host was told that the townsman is busy with him
var asking: bool = false ## "Leave the game?" is on the screen
var _ask_mouse := Vector2(-100, -100)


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
	_make_line()
	visibility_changed.connect(func() -> void:
		if not visible:
			stop_writing())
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
		_new_test()


func _new_test() -> void:
	game = ConquestMatch.of_many(["You", "Red", "Green", "Yellow"].slice(0, ConquestBook.rules_for(test_mode).teams.size()) if test_mode != ConquestBook.Mode.DUEL else ["You", "Rival"], ConquestBook.rules_for(test_mode))
	side = 0
	box().with_band = game.rules.is_big()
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


## A game with other hunters (ConquestDuels): `who` sit there by seat, `which` is his own, `time` s to set up.
func duel(mode: int, who: Array, called: Array, which: int, time: float) -> void:
	if kind == Kind.DUEL and step != Step.OFF and seats == who:
		pass # (once more)
	elif not _sit_down(Kind.DUEL):
		ConquestDuels.of(get_tree()).leave()
		return
	seats = who
	for other: Variant in who:
		if other is int and other != who[which]:
			peer = other
	var names := called.duplicate()
	names[which] = "You"
	game = ConquestMatch.of_many(names, ConquestBook.rules_for(mode))
	_player.figurines.with_band = game.rules.is_big()
	_begin_setup(which)
	_clock = time


## Which side a seat fights on.
func team(seat: int) -> int:
	return game.rules.teams[seat]


## Those against him, by seat.
func _foes() -> Array:
	return range(game.names.size()).filter(func(i: int) -> bool: return team(i) != team(side))


func _is_big() -> bool:
	return game != null and game.rules.is_big()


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
	if _sit_down(Kind.WATCH):
		_show_duel(d)


## The two he looks on at begin another match: he stays and sees that one, too.
func next_match(d: Dictionary) -> void:
	if step == Step.DONE and kind == Kind.WATCH and not watched.is_empty() and watched["peers"] == d["peers"]:
		_show_duel(d)


func _show_duel(d: Dictionary) -> void:
	watched = d
	_t = 0.0
	_ticks = 0.0
	_note_left = 0.0
	table = null
	game = ConquestMatch.of_many(d["names"], ConquestBook.rules_for(int(d["mode"])))
	for i in game.names.size():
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
	_board.use(game.rules)
	_board.mine = which


func close() -> void:
	visible = false


## Esc: nothing is lost once the match is over; before that he is asked first. (F9 closes the board this way, too.)
func ask_to_leave() -> void:
	if step == Step.DONE:
		close()
		return
	stop_writing()
	asking = true
	_ask_mouse = _mouse
	_mouse = Vector2(-100, -100) # (nothing behind it is pointed at)
	_held = false
	_pulls = false
	_board.over = Vector2i(-1, -1)
	_board.pointed = -1


func stay() -> void:
	asking = false
	_mouse = _ask_mouse


func _ask_buttons() -> Array: # [words, rect, stay]
	return [["Keep playing" if kind != Kind.WATCH else "Keep watching", Rect2(ASK.position.x + 12, ASK.end.y - 28, 96, 17), true], ["Leave", Rect2(ASK.end.x - 108, ASK.end.y - 28, 96, 17), false]]


func _what_is_lost() -> String:
	if kind == Kind.WATCH:
		return "The game goes on without you."
	if _is_big() and kind == Kind.DUEL:
		return "The game ends for all of you." if step in [Step.SETUP, Step.WAIT] else "Your army fights on without you."
	if kind == Kind.DUEL:
		return "Your game with %s ends." % game.names[1 - side]
	if step == Step.SETUP:
		return "Your army stays as it is."
	return "If you leave now, you lose this game." if kind == Kind.TOWN else "This fight ends."


func _leave() -> void:
	if kind == Kind.TOWN and step in [Step.REVEAL, Step.FIGHT]: # he gets up from the table: lost
		_gave_up = true
	_settle()
	if kind == Kind.DUEL:
		ConquestDuels.of(get_tree()).leave()
	if table and table.ticked.is_connected(_on_ticked):
		table.ticked.disconnect(_on_ticked)
	step = Step.OFF
	asking = false
	for item in _hidden:
		if is_instance_valid(item):
			item.visible = true
	_hidden.clear()
	for b in boxes:
		if b:
			b.give_back()
	if _player:
		_player.figurines.give_back()
		_player.figurines.with_band = false
		_player.talking = false
	if rival and _words != "" and is_instance_valid(rival):
		SpeechBubble.say(rival.knight, _words, 24.0 if rival.is_seated() else 36.0, 2.2)
	game = null
	table = null
	watched = {}
	rival = null
	peer = 0
	seats = []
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
			_board.cheer(cells, s.display_name + "!", FigurineArt.RARITY[4] if FigurineArt.rim_of(s, f["step"]) == FigurineArt.Rim.GOLD else (FigurineArt.RARITY[3] if int(f["step"]) == 1 else FigurineArt.RARITY[2]))


## Which figurine he is thinking of: the one in his hand, or under the mouse in the box or on the board.
func _thought() -> StringName:
	if step != Step.SETUP:
		return &""
	if _hand != &"":
		return _hand
	var id := _on_shelf(_mouse)
	if id == &"" and _own_cell(_mouse).x >= 0 and box().army().at(_own_cell(_mouse)) >= 0:
		id = box().army().units[box().army().at(_own_cell(_mouse))]["id"]
	return id if id != &"" else _on_list(_mouse)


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
			for x in game.rules.width():
				if ConquestDeployment.why_not(box().army(), _hand, Vector2i(x, y), game.rules, box().spare()) == "":
					free.append(Vector2i(x, y))
		for c in _pairs.good_spots(_hand, free):
			_board.gold.append(ConquestDeployment.on_board(c, side, game.rules))


func choose_army(i: int) -> void:
	if step == Step.SETUP and not box().armies.is_empty() and not _is_big():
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
				for i in range(1, game.names.size()):
					var seed_ := randi() & 0x3fffffff
					game.ready_up(i, ConquestRecruiter.army(seed_, game.rules, {}, {}, 3), seed_)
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
		"is_ready": # [seat]
			_say("%s is ready." % game.names[int(more[0])])
		"wrong":
			_player.figurines.give_back()
			step = Step.SETUP
			_say(String(more[0]))
		"fight": # [both armies, both dice]
			game = game.rematch()
			for i in game.names.size():
				game.ready_up(i, ConquestArmy.from_data(more[0][i]), int(more[1][i]))
			_reveal()
		"again":
			_wants_again = true
			_say("%s wants to play again." % game.names[int(more[0])])
		"result": # the host saw it end another way: his word counts
			if game.result:
				game.result.winner = int(more[0])
		"gone": # [why, seat]
			var who: String = game.names[int(more[1])]
			if more[0] == "went":
				peer = 0
				_say("%s has left the table." % who)
				return
			_say({"late": "Time is up. The game is off.", "left": "%s has left the table.", "lost": "%s is gone."}[more[0]].replace("%s", who))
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
	for i in game.names.size():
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
			_say("Waiting for %s." % (game.names[1 - side] if not _is_big() else "the others"))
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
	if step != Step.FIGHT or _is_big():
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
		_heard += delta
		if Coop.guest() and _heard > 6.0:
			_heard = 0.0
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
	if asking and step == Step.DONE: # it ended meanwhile: he sees how
		stay()
	if asking and kind in [Kind.TEST, Kind.TOWN] and step != Step.SETUP:
		delta = 0.0 # the fight waits for his answer (another hunter doesn't)
	_t += delta
	_board.position = _off() + _board_at()
	_line.position = _off() + Vector2(LINE_AT.position.x, LINE_AT.end.y - _line.size.y) # (its font makes it taller: it grows upward)
	_emotes.position = _line.position - Vector2(0, 16)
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
			for x in game.rules.width():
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
	elif kind == Kind.DUEL and (peer or _is_big()): # (if one of several has left, his army has fought on)
		ConquestDuels.of(get_tree()).done(game.result.digest)
	_player.play_sound(&"shield_ready" if game.result.winner == team(side) else (&"shield_break" if game.result.winner >= 0 else &"trunk_knock"))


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

## Where the time stands over the board: at the right, or in the middle between two names.
func _clock_x() -> float:
	if not _is_big() or game.rules.sides() == 3 and not _board.is_turned():
		return 430.0
	return 310.0


## Where the board lies: in the middle between the two columns.
func _board_at() -> Vector2:
	return BOARD_AT if not _is_big() else Vector2(roundf(320.0 - _board.size.x * _board.scale.x / 2.0), 59)


## The mouse, as the board counts.
func _on_board() -> Vector2:
	return (_mouse - _board_at()) / _board.scale


func _off() -> Vector2:
	return ((size - Vector2(640, 360)) / 2.0).floor()


func _buttons() -> Array: # [what, words, rect, lit]
	var x := SIDE.position.x
	var w := SIDE.size.x
	match step:
		Step.SETUP:
			var out: Array = [["mode", "Game: " + TESTS[test_mode], Rect2(x, 233, w, 16), false], ["against", "Against: " + AGAINST[against], Rect2(x, 252, w, 16), false]] if kind == Kind.TEST else []
			out.append_array([["auto", "Choose for me", Rect2(x, 271, w / 2.0 - 2, 17), false], ["clear", "Take all off", Rect2(x + w / 2.0 + 2, 271, w / 2.0 - 2, 17), false],
				["ready", "Ready", Rect2(x, 291, w, 20), true]])
			return out
		Step.WAIT when kind == Kind.WATCH:
			return [["leave", "Leave", Rect2(x, 292, w, 18), false]]
		Step.FIGHT when kind == Kind.WATCH:
			return [["leave", "Leave", Rect2(x, 292, w, 18), false]]
		Step.DONE when kind == Kind.WATCH or (kind == Kind.DUEL and peer == 0):
			return [["leave", "Leave", Rect2(320 - 65, 222, 130, 17), true]]
		Step.FIGHT:
			return [["speed", "Speed x%d" % speed, Rect2(x, 271, w / 2.0 - 2, 17), false], ["skip", "Show the end", Rect2(x + w / 2.0 + 2, 271, w / 2.0 - 2, 17), false], ["away", "Leave", Rect2(x, 292, w, 18), false] if _is_big() else ["give_up", "Really give up?" if _sure else "Give up", Rect2(x, 292, w, 18), _sure]]
		Step.DONE:
			return [["again", "Play again", Rect2(320 - 134, 222, 130, 17), true], ["leave", "Leave", Rect2(320 + 4, 222, 130, 17), false]]
	return []


func press(what: String) -> void:
	match what:
		"against":
			if side == 0:
				against = ((against + 1) % 3) as Against
				if _is_big() and against == Against.MYSELF: # (by hand only where two play)
					against = Against.WATCH
		"mode":
			if side == 0:
				test_mode = TESTS.keys()[(TESTS.keys().find(test_mode) + 1) % TESTS.size()]
				if test_mode != ConquestBook.Mode.DUEL and against == Against.MYSELF:
					against = Against.COMPUTER
				_new_test()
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
		"away":
			ask_to_leave()
		"leave":
			close()


## Where the figurine `i` of `_shown` stands.
func _shelf(i: int) -> Rect2:
	var n := 0
	for l: Array in _view_lines():
		if l[1] is Array:
			if i < n + (l[1] as Array).size():
				return Rect2(BOX.position + Vector2((i - n) * CELL.x, float(l[0])), CELL - Vector2(1, 1))
			n += (l[1] as Array).size()
	return Rect2(-999, -999, 0, 0)


## The box in lines: a heading (String) or up to four figurines (Array), as it is sorted.
func _box_rows() -> Array:
	var out: Array = []
	var under := ""
	for d in _in_box():
		var head_ := FigurineSort.heading(d, _pairs)
		if head_ != under:
			under = head_
			out.append(head_)
		if out.is_empty() or not out[-1] is Array or (out[-1] as Array).size() == 4:
			out.append([])
		(out[-1] as Array).append(d)
	return out


## Those of the lines that are in view: [y, line]. He scrolls from one line of figurines to the next; its heading comes along.
func _view_lines() -> Array:
	var all := _box_rows()
	var starts: Array[int] = [] # where a view can begin
	for i in all.size():
		if all[i] is Array:
			starts.append(i - 1 if i > 0 and all[i - 1] is String else i)
	if starts.is_empty():
		return []
	var last := starts.size() - 1 # the last view shows the end, and is full
	var tall := 0.0
	for k in range(starts.size() - 1, -1, -1):
		var to := starts[k + 1] if k + 1 < starts.size() else all.size()
		for i in range(starts[k], to):
			tall += CELL.y if all[i] is Array else HEAD
		if tall > BOX.size.y:
			break
		last = k
	_row_last = last
	_row = clampi(_row, 0, last)
	var out: Array = []
	var y := 0.0
	for i in range(starts[_row], all.size()):
		var h := CELL.y if all[i] is Array else HEAD
		if y + h > BOX.size.y or all[i] is String and y + h + CELL.y > BOX.size.y:
			break
		out.append([y, all[i]])
		y += h
	return out


var _row_last: int = 0 # how far down it goes


## What he owns, in order.
func _in_box() -> Array[FigurineData]:
	var out: Array[FigurineData] = []
	for d in ConquestBook.units():
		if box().count(d.id) > 0 and (_only == null or _belongs(d, _only)):
			out.append(d)
	return FigurineSort.sorted(out, _pairs)


## The five tabs over the box that sort it, as wide as their words need.
func _sort_rect(i: int) -> Rect2:
	var words := 0.0
	for n in FigurineSort.NAMES:
		words += FigurineArt.wide(n, TALL)
	var pad := (TABS.size.x - words - (FigurineSort.NAMES.size() - 1)) / FigurineSort.NAMES.size()
	var x := TABS.position.x
	for k in i:
		x += FigurineArt.wide(FigurineSort.NAMES[k], TALL) + pad + 1.0
	var to := x + FigurineArt.wide(FigurineSort.NAMES[i], TALL) + pad
	return Rect2(roundf(x), TABS.position.y, roundf(to) - roundf(x), TABS.size.y)


## The coats of arms of the eight peoples, in the order of the wheel.
func _people_rect(i: int) -> Rect2:
	return Rect2((PEOPLES + Vector2(i * 20.4, 0)).round(), FigurineArt.EMBLEM)


func _peoples() -> Array[FigurineSynergy]:
	if _eight.is_empty():
		var at := &"kingdom"
		for i in 8:
			_eight.append(ConquestBook.synergy(at))
			at = _eight[-1].beats[0]
	return _eight


var _eight: Array[FigurineSynergy] = []


## Can he count for that bonus? (Those who stand well together: whoever may stand there.)
func _belongs(d: FigurineData, s: FigurineSynergy) -> bool:
	if s.key in [&"free_company", &"alliance"]:
		return true
	if s.kind != FigurineSynergy.Kind.FORMATION:
		return s in ConquestPairs.of_unit(d)
	return d.role in {&"shield_wall": [FigurineData.Role.GUARDIAN, FigurineData.Role.WARRIOR, FigurineData.Role.SPEARMAN], &"bow_line": [FigurineData.Role.ARCHER],
		&"bodyguard": [FigurineData.Role.COMMANDER], &"wedge": [FigurineData.Role.CAVALRY]}.get(s.key, [])


func _shown() -> Array[FigurineData]:
	var out: Array[FigurineData] = []
	for l: Array in _view_lines():
		if l[1] is Array:
			for d: FigurineData in l[1]:
				out.append(d)
	return out


func _slot(i: int) -> Rect2: # < the army >
	return Rect2(SIDE.position.x + (0.0 if i == 0 else SIDE.size.x - 15.0), SIDE.position.y + 1, 15, 15)


func _on_shelf(at: Vector2) -> StringName:
	var all := _shown()
	for i in all.size():
		if _shelf(i).has_point(at):
			return all[i].id
	return &""


## His own cell under the mouse.
func _own_cell(at: Vector2) -> Vector2i:
	var c := _board.square_at((at - _board_at()) / _board.scale)
	return ConquestDeployment.own_cell(c, side, game.rules) if c.x >= 0 else c


func _gui_input(event: InputEvent) -> void:
	accept_event()
	if asking:
		if event is InputEventMouse:
			_ask_mouse = (event as InputEventMouse).position - _off()
		var click := event as InputEventMouseButton
		if click and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
			for b: Array in _ask_buttons():
				if (b[1] as Rect2).has_point(_ask_mouse):
					if b[2]:
						stay()
					else:
						close()
					return
		return
	if event is InputEventMouse:
		_mouse = (event as InputEventMouse).position - _off()
	if step == Step.OFF or game == null:
		return
	_board.over = _board.square_at(_on_board()) if step == Step.SETUP else Vector2i(-1, -1)
	_board.pointed = _board.who_at(_on_board()) if step == Step.FIGHT else -1
	if _pulls:
		_pull()
	var mb := event as InputEventMouseButton
	if mb == null:
		return
	if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		if can_chat() and _card_is_chat() and CARD.has_point(_mouse):
			write_line()
			return
		stop_writing()
	if mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed and step == Step.SETUP:
		if _hand != &"":
			_hand = &""
		elif _own_cell(_mouse).x >= 0:
			take_off(_own_cell(_mouse))
		elif _on_list(_mouse) != &"": # one of them
			for u in box().army().units:
				if u["id"] == _on_list(_mouse):
					take_off(u["cell"])
					break
		return
	if mb.pressed and step == Step.SETUP and mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		if _mouse.x > SIDE.position.x - 4.0 and _mouse.y < _bonus_top() - HEAD:
			_man += 1 if mb.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1
			return
		if _mouse.x > SIDE.position.x - 4.0:
			_first = clampi(_first + (1 if mb.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1), 0, maxi(_lines.size() - _rows_shown(), 0))
			return
		_row += 1 if mb.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1
		return
	if mb.button_index != MOUSE_BUTTON_LEFT:
		return
	if mb.pressed:
		_down()
	elif _pulls:
		_pulls = false
	elif _held:
		_held = false
		if _hand != &"" and _pressed_at.distance_to(_mouse) > 6.0:
			_drop(true)


## The bar beside the box follows the mouse.
func _pull() -> void:
	_row = clampi(roundi((_mouse.y - BAR.position.y) / BAR.size.y * _row_last), 0, _row_last)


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
	for i in 8: # one people only; once more: all
		if _people_rect(i).grow(2.0).has_point(_mouse):
			_only = null if _only == _peoples()[i] else _peoples()[i]
			_row = 0
			_player.play_sound(&"pluck")
			return
	if BAR.grow(3.0).has_point(_mouse) and _row_last > 0:
		_pulls = true
		_pull()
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
	if id == &"":
		id = _on_list(_mouse) # (another of him)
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
	if event.is_action_pressed(&"debug_conquest") and not is_writing():
		if visible and not asking:
			ask_to_leave()
		elif not visible:
			open_test()
		get_viewport().set_input_as_handled()
		return
	if visible and is_writing() and event is InputEventKey: # the keys are letters now
		var key := (event as InputEventKey).keycode
		ChatBox.of(get_tree())._let_go(event)
		if event.is_action_pressed(&"pause"):
			stop_writing()
			get_viewport().set_input_as_handled()
		elif key == KEY_TAB or (key >= KEY_F1 and key <= KEY_F12) or (event.is_echo() and key in [KEY_ENTER, KEY_KP_ENTER]):
			get_viewport().set_input_as_handled()
		return
	if not visible or not event.is_pressed() or event is InputEventMouse:
		return
	get_viewport().set_input_as_handled()
	if event.is_action_pressed(&"chat") and can_chat() and not asking:
		write_line()
		return
	if asking: # Esc once more: he stays
		if event.is_action_pressed(&"pause"):
			stay()
		elif event.is_action_pressed(&"interact") or event.is_action_pressed(&"ui_accept"):
			close()
		return
	if event.is_action_pressed(&"pause"):
		if _hand != &"":
			_hand = &""
		else:
			ask_to_leave()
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
	FigurineArt.write_mid(self, "Crown & Conquest", Vector2(320, ribbon.y + 12), 14, UiFrame.INK)
	for x: float in [177.0, 462.0]: # three parts, with brass between them
		draw_rect(Rect2(x, FRAME.position.y + 6, 1, FRAME.size.y - 12), Color("5c4526"))
		draw_rect(Rect2(x + 1, FRAME.position.y + 6, 1, FRAME.size.y - 12), Color("b08d4e"))
		for y: float in [FRAME.position.y + 5, FRAME.end.y - 8]:
			draw_rect(Rect2(x - 1, y, 4, 3), Color("d9b566"))
	if _is_big():
		_draw_names()
	else:
		_name_plate(game.names[1 - side], Vector2(320, 47), ConquestBoardView.THEIRS, step == Step.SETUP and game.is_ready(1 - side))
		_name_plate(game.names[side], Vector2(320, 295), ConquestBoardView.MINE, false)
	if kind == Kind.WATCH and step == Step.WAIT:
		_draw_watch_setup()
	elif step in [Step.SETUP, Step.WAIT, Step.REVEAL]:
		_draw_shelf()
		_draw_side()
	elif _is_big():
		for i in game.names.size():
			_draw_band(i)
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
		FigurineArt.write_mid(_front, "%d:%02d" % [left / 60, left % 60], Vector2(_clock_x() + 10, 47), 14, c)
	elif step == Step.REVEAL and _t > 1.2:
		_big("They wake up..." if _t < 2.6 else "Fight!", 150.0, clampf((_t - 1.2) * 4.0, 0.0, 1.0))
	elif step == Step.DONE and _t > 0.8:
		_draw_result()
	if _hand != &"":
		var tex := _board.picture(_hand, true)
		_front.draw_texture_rect_region(tex, Rect2((_mouse - ConquestBoardView.STAND + Vector2(0, 6)).round(), ConquestBoardView.FRAME), Rect2(Vector2.ZERO, ConquestBoardView.FRAME), Color(1, 1, 1, 0.92))
	if asking:
		_front.draw_rect(FRAME.grow(-3), Color(0.01, 0.01, 0.015, 0.6))
		UiFrame.gilded(_front, ASK)
		FigurineArt.write_mid(_front, "Leave the game?" if kind != Kind.WATCH else "Stop watching?", Vector2(320, ASK.position.y + 27), 18, LIT)
		FigurineArt.write_mid(_front, _what_is_lost(), Vector2(320, ASK.position.y + 45), 12, CREAM)
		for b: Array in _ask_buttons():
			var on: bool = b[2]
			var at: Rect2 = b[1]
			brass(_front, at, on, at.has_point(_ask_mouse))
			FigurineArt.write_mid(_front, b[0], at.get_center() + Vector2(0, 4), 12, Color("241509") if on else LIT)


func _big(words: String, y: float, a: float) -> void:
	var w := HAND.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
	for o: Vector2 in [Vector2(2, 0), Vector2(-2, 0), Vector2(0, 2), Vector2(0, -2)]:
		_front.draw_string(HAND, Vector2(320 - w / 2.0, y) + o, words, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color(0.06, 0.03, 0.02, a))
	_front.draw_string(HAND, Vector2(320 - w / 2.0, y), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color(1.0, 0.88, 0.6, a))


const HAND := preload("res://assets/fonts/grenze_gotisch.woff2")
var _front := Control.new()
var _line: LineEdit ## the chat's line on the parchment (co-op)
var _emotes := Control.new() ## the emotes over it


## A name on its brass plate.
func _name_plate(who: String, at: Vector2, c: Color, ready_: bool) -> void:
	var w := maxf(FigurineArt.wide(who, 14) + 24.0, 84.0)
	brass(self, Rect2(at.x - w / 2.0, at.y - 12, w, 17).abs())
	pen(who, Vector2(at.x - FigurineArt.wide(who, 14) / 2.0, at.y), 14, c.lightened(0.25))
	if ready_:
		pen("Ready", Vector2(at.x + w / 2.0 + 6, at.y - 1), 12, GREEN)


## More than two: everybody's name stands over or under his place.
func _draw_names() -> void:
	var inks := ConquestBoardView.palette(game.rules, side)
	for i in game.names.size():
		var mid := Vector2.ZERO
		for x in game.rules.width():
			mid += _board.foot(ConquestDeployment.on_board(Vector2i(x, 1), i, game.rules)) / game.rules.width()
		var tall := fit(game.names[i], 13, 78.0)
		var at := Vector2(roundf(_board_at().x + mid.x * _board.scale.x), 47 if mid.y < _board.size.y / 2.0 else 295)
		var w := maxf(FigurineArt.wide(game.names[i], tall) + 18.0, 60.0)
		brass(self, Rect2(at.x - w / 2.0, at.y - 12, w, 17))
		pen(game.names[i], Vector2(at.x - FigurineArt.wide(game.names[i], tall) / 2.0, at.y), tall, inks[i].lightened(0.25))


## Where a player's army stands in the columns during a fight of more than two: he and his friend on the left, else he alone.
func _band_at(seat: int) -> Vector2:
	var left: Array = range(game.names.size()).filter(func(i: int) -> bool: return i == side or (game.rules.sides() == 2 and team(i) == team(side)))
	left.sort_custom(func(a: int, _b: int) -> bool: return a == side)
	var right: Array = range(game.names.size()).filter(func(i: int) -> bool: return not i in left)
	return Vector2(BOX.position.x, 32 + left.find(seat) * 62) if seat in left else Vector2(SIDE.position.x, 32 + right.find(seat) * 62)


## One of three or four armies in the fight: its name, what is left of it, its figurines and its bonuses.
func _draw_band(seat: int) -> void:
	var at := _band_at(seat)
	var c := ConquestBoardView.palette(game.rules, side)[seat]
	var w := 156.0
	var left := "%d%%" % (game.fight.strength_of_seat(seat) / 10)
	pen(game.names[seat], at + Vector2(0, 11), 13, c.lightened(0.3))
	pen(left, at + Vector2(w - FigurineArt.wide(left, 13), 11), 13, LIT)
	var n := 0
	var all := game.fight.units.filter(func(u: ConquestUnit) -> bool: return u.seat == seat and not u.called).size()
	var each := minf(19.5, floorf(w * 2.0 / maxi(all, 1)) / 2.0) # a larger army stands closer
	for u in game.fight.units:
		if u.seat != seat or u.called:
			continue
		var r := Rect2(at + Vector2(n * each, 15), Vector2(minf(18.0, each - 0.5), 24))
		plate(r, Color(0.2, 0.17, 0.13, 0.9) if u.id == _board.pointed or r.has_point(_mouse) else Color(0.03, 0.035, 0.045, 0.75), LINE if u.alive else Color(LINE, 0.4))
		var wide_ := minf(15.0, r.size.x - 1.0)
		draw_texture_rect_region(_board.picture(u.data.id, true), Rect2(r.position + Vector2((r.size.x - wide_) / 2.0, 1), Vector2(wide_, 17)), Rect2(29 - wide_, 5, wide_ * 2.0, 34), Color.WHITE if u.alive else Color(0.3, 0.27, 0.26, 0.75))
		draw_rect(Rect2(r.position + Vector2(2, 19), Vector2(r.size.x - 4, 3)), Color("0a0908"))
		if u.alive:
			draw_rect(Rect2(r.position + Vector2(2, 19), Vector2(ceilf((r.size.x - 4) * u.health / u.most), 3)), c)
		n += 1
	_draw_badges(seat)


## A dark plate with a brass edge and a stud on each corner; `on`: all of gold.
static func brass(to: CanvasItem, r: Rect2, on: bool = false, over: bool = false) -> void:
	r = Rect2(r.position.round(), r.size.round())
	to.draw_rect(r, Color("14100c"))
	if on:
		to.draw_rect(r.grow(-1), Color("c98f35") if not over else Color("dba448"))
		to.draw_rect(Rect2(r.position + Vector2(2, 2), Vector2(r.size.x - 4, 1)), Color("f3cf7c"))
		to.draw_rect(Rect2(r.position + Vector2(2, r.size.y - 4), Vector2(r.size.x - 4, 2)), Color("96622a"))
	else:
		to.draw_rect(r.grow(-1), Color("191512") if not over else Color("33281b"))
	to.draw_rect(r.grow(-1), Color("f0d28a") if on else Color("8a6a38") if not over else Color("d9b566"), false, 1.0)
	for x: float in [r.position.x, r.end.x - 3]:
		for y: float in [r.position.y, r.end.y - 3]:
			to.draw_rect(Rect2(x, y, 3, 3), Color("3a2a16"))
			to.draw_rect(Rect2(x + 1, y + 1, 1, 1), Color("f3dfae"))


func _plate_at(r: Rect2, label: String, on: bool, ci: CanvasItem = null) -> void:
	var to: CanvasItem = ci if ci else self
	brass(to, r, on, r.has_point(_mouse))
	var tall := 14 if r.size.y > 18 else 12
	while FigurineArt.wide(label, tall) > r.size.x - 8.0:
		tall -= 1
	var at := Vector2(r.get_center().x, r.get_center().y + tall * 0.29)
	if not on:
		FigurineArt.write_mid(to, label, at + Vector2(1, 1), tall, Color(0, 0, 0, 0.6))
	FigurineArt.write_mid(to, label, at, tall, Color("241509") if on else LIT)


# All words here are written by hand (Grenze Gotisch), like in the book; the menu's pages have their own letters.

func pen(t: String, at: Vector2, tall: int, c: Color, to: CanvasItem = null) -> void:
	FigurineArt.write(to if to else self, t, at + Vector2(0.7, 0.7), tall, Color(0, 0, 0, 0.7))
	FigurineArt.write(to if to else self, t, at, tall, c)


func text(t: String, at: Vector2, c: Color = CREAM) -> void:
	pen(t, at, TALL, c)


func text_right(t: String, at: Vector2, c: Color = CREAM) -> void:
	pen(t, at - Vector2(FigurineArt.wide(t, TALL), 0), TALL, c)


func text_mid(t: String, at: Vector2, c: Color = CREAM) -> void:
	pen(t, at - Vector2(FigurineArt.wide(t, TALL) / 2.0, 0), TALL, c)


func paragraph(t: String, at: Vector2, width: float, c: Color = CREAM) -> float:
	return FigurineArt.passage(self, t, at, width, TALL, c, 10.0)


func heading(t: String, at: Vector2, width: float) -> void:
	pen(t, at, 12, LIT)
	var x := at.x + FigurineArt.wide(t, 12) + 5.0
	draw_rect(Rect2(x, at.y - 3, at.x + width - x, 1), Color("5c4526"))
	draw_rect(Rect2(at.x + width - 2, at.y - 4, 3, 3), Color("b08d4e"))


## The largest writing, from `tall` down, in which it is no wider than `width`.
static func fit(t: String, tall: int, width: float) -> int:
	while tall > 7 and FigurineArt.wide(t, tall) > width:
		tall -= 1
	return tall


func _draw_shelf() -> void:
	var all := _shown()
	if step == Step.SETUP:
		for i in FigurineSort.NAMES.size():
			var r := _sort_rect(i)
			var on := int(FigurineSort.by) == i
			var over := r.has_point(_mouse)
			draw_rect(r, Color("c98f35") if on else Color("33281b") if over else Color("191512"))
			draw_rect(r, Color("f0d28a") if on else Color("6b5230"), false, 1.0)
			FigurineArt.write_mid(self, FigurineSort.NAMES[i], r.get_center() + Vector2(0, 3), TALL, Color("241509") if on else LIT if over else CREAM)
			if on: # which way round
				var tip := Vector2(roundf(r.get_center().x), r.end.y + (0 if FigurineSort.turned else 2))
				for k in 3:
					draw_rect(Rect2(tip + Vector2(-k, k if FigurineSort.turned else -k), Vector2(k * 2 + 1, 1)), Color("f0d28a"))
		for i in 8:
			var r := _people_rect(i)
			var on := _only == _peoples()[i]
			var dull := 1.0 if on or r.grow(2.0).has_point(_mouse) or _only == null else 0.4
			FigurineArt.emblem(self, _peoples()[i], r.position - Vector2(0, 1 if on else 0), FigurineArt.Rim.GOLD if on else FigurineArt.Rim.NONE, Color(dull, dull, dull))
	for l: Array in _view_lines():
		if l[1] is String:
			var y := BOX.position.y + float(l[0]) + 9.0
			pen(l[1], Vector2(BOX.position.x, y), 11, LIT)
			var x := BOX.position.x + FigurineArt.wide(l[1], 11) + 5.0
			draw_rect(Rect2(x, y - 3, BOX.end.x - 1 - x, 1), Color("5c4526"))
	if _row_last > 0 and step == Step.SETUP: # how far down he is
		draw_rect(BAR, Color(LINE, 0.6))
		var knob := maxf(BAR.size.y / (_row_last + 1), 14.0)
		draw_rect(Rect2(BAR.position + Vector2(0, roundf((BAR.size.y - knob) * _row / _row_last)), Vector2(BAR.size.x, knob)), GOLD)
	var free := box().spare()
	var army := box().army()
	var thought := ConquestBook.unit(_thought()) if _thought() != &"" else null
	var pulse := 0.5 + 0.5 * sin(_t * 5.0)
	for i in all.size():
		var r := _shelf(i)
		var d := all[i]
		var left := int(free.get(d.id, 0)) - (army.count_of(d.id) if step == Step.SETUP else 0)
		var on := d.id == _hand and _from.x < 0
		var stands := army.count_of(d.id) # so many of him are on the board now
		var may := step == Step.SETUP and _can_join(d)
		var out_ := _over_bonus != null and not _belongs(d, _over_bonus) # (he looks at a bonus this one has no part in)
		var edge := GOLD if on else LINE
		var his := ConquestPairs.of_unit(d)
		var pair: Array[FigurineSynergy] = []
		if thought and thought != d:
			pair = ConquestPairs.shared(thought, d)
		if not on and (not pair.is_empty() or (_over_bonus and not out_)):
			edge = Color("c79a4e")
		if stands > 0 and not on:
			edge = GREEN
		plate(r, WARM if on else Color(0.17, 0.27, 0.13, 0.95) if stands > 0 else (Color(0.2, 0.17, 0.13, 0.9) if r.has_point(_mouse) and step == Step.SETUP else Color(0.03, 0.035, 0.045, 0.75)), edge)
		var dim := 0.35 if out_ else 1.0
		draw_texture_rect_region(_board.picture(d.id, true), Rect2(r.position + Vector2(1, 1), Vector2(30, 34)), Rect2(14, 5, 30, 34), Color(dim, dim, dim) if left > 0 else Color(0.62 * dim, 0.60 * dim, 0.58 * dim) if stands > 0 else Color(0.35, 0.33, 0.32, 0.8))
		pen(str(d.cost), r.position + Vector2(3, 10), 11, GOLD if left > 0 else FAINT)
		if left > 1:
			FigurineArt.lined(self, "x%d" % left, r.position + Vector2(36 - FigurineArt.wide("x%d" % left, TALL), 33), TALL, LIT)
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
		if stands > 0: # a green edge, and a green tag with how many
			draw_rect(r.grow(-1), Color(GREEN, 0.55), false, 1.0)
			var tag := Rect2(r.position + Vector2(2 if his.size() < 3 else 14, r.size.y - 12), Vector2(10, 10))
			draw_rect(tag, Color("1d2b14"))
			draw_rect(tag.grow(-1), GREEN)
			FigurineArt.write_mid(self, str(stands), tag.get_center() + Vector2(0, 3), TALL, Color("16210f"))
	if all.is_empty() and _only:
		paragraph("You have none of these.", BOX.position + Vector2(8, 14), BOX.size.x - 12, DIM)


const BONUS_H := 15.0


## Who is in his army, each kind once, in the order in which the box is sorted: [[FigurineData, how many], ...].
func _men() -> Array:
	var army := box().army()
	var kinds: Array[FigurineData] = []
	for u in army.units:
		var d := ConquestBook.unit(u["id"])
		if not d in kinds:
			kinds.append(d)
	return FigurineSort.sorted(kinds, _pairs).map(func(d: FigurineData) -> Array: return [d, army.count_of(d.id)])


## How many rows of them there is room for: the bonuses keep place for four.
func _men_shown() -> int:
	var kinds := maxi(_men().size(), 2)
	if step != Step.SETUP or _pairs == null:
		return mini(kinds, 9)
	var room := (_buttons()[0][2] as Rect2).position.y - 4.0 - LIST_Y - 16.0
	return mini(kinds, int((room - mini(_pairs.found.size(), 4) * BONUS_H) / MAN_H))


func _man_rect(i: int) -> Rect2:
	return Rect2(SIDE.position.x, LIST_Y + i * MAN_H, SIDE.size.x, MAN_H)


## The one of his army under the mouse in the list.
func _on_list(at: Vector2) -> StringName:
	var men := _men()
	for i in mini(_men_shown(), men.size() - _man):
		if i + _man >= 0 and _man_rect(i).has_point(at):
			return (men[i + _man][0] as FigurineData).id
	return &""


func _bonus_top() -> float:
	return LIST_Y + _men_shown() * MAN_H + 16.0


## How many bonuses there is room for over the buttons.
func _rows_shown() -> int:
	return maxi(int(((_buttons()[0][2] as Rect2).position.y - 2.0 - _bonus_top()) / BONUS_H), 0) if step == Step.SETUP else 6


func _bonus_rect(i: int) -> Rect2:
	return Rect2(SIDE.position.x, _bonus_top() + i * BONUS_H, SIDE.size.x, BONUS_H)


func _draw_side() -> void:
	var x := SIDE.position.x
	var y := SIDE.position.y
	var w := SIDE.size.x
	var army := box().army()
	var points := army.cost()
	for i in 2 if not _is_big() else 0:
		var r := _slot(i)
		brass(self, r, false, r.has_point(_mouse) and step == Step.SETUP)
		var tip := (r.get_center() + Vector2(-3 if i == 0 else 2, -0.5)).floor()
		for k in 5:
			draw_rect(Rect2(tip + Vector2(k if i == 0 else -k, -k), Vector2(1, k * 2 + 1)), GOLD)
	var called: String = box().armies[box().chosen]["name"] if not _is_big() else "Big battle army"
	FigurineArt.write_mid(self, called, Vector2(x + w / 2.0, y + 13), fit(called, 15, w - 36.0), LIT)
	for i in 2: # points and figurines, each with a bar that fills
		var r := Rect2(x + i * (w / 2.0 + 2), y + 20, w / 2.0 - 2, 23)
		var n := points if i == 0 else army.units.size()
		var most := game.rules.budget if i == 0 else game.rules.max_units
		plate(r, Color(0.03, 0.035, 0.045, 0.75), Color("6b5230"))
		text(["Points", "Figurines"][i], r.position + Vector2(5, 12), CREAM)
		text_right("%d / %d" % [n, most], Vector2(r.end.x - 5, r.position.y + 12), RED if n > most else LIT)
		draw_rect(Rect2(r.position + Vector2(5, 16), Vector2(r.size.x - 10, 3)), Color("0a0908"))
		draw_rect(Rect2(r.position + Vector2(5, 16), Vector2(roundf((r.size.x - 10) * minf(float(n) / most, 1.0)), 3)), Color("c8963a"))
	if kind == Kind.DUEL and step == Step.SETUP and _clock > 0.0:
		pen("%d:%02d" % [int(_clock) / 60, int(_clock) % 60], Vector2(_clock_x(), 47), 14, RED if _clock < 15.0 else LIT)
	heading("Your army", Vector2(x, LIST_Y - 5), w)
	var men := _men()
	var fits := _men_shown()
	_man = clampi(_man, 0, maxi(men.size() - fits, 0))
	if men.is_empty():
		paragraph("Nobody yet. Click a figurine, then a place on the board.", Vector2(x, LIST_Y + 9), w, DIM)
	for i in mini(men.size(), fits):
		var d: FigurineData = men[i + _man][0]
		var n := int(men[i + _man][1])
		var r := _man_rect(i)
		var over := r.has_point(_mouse) and step == Step.SETUP
		if over:
			lit_bar(r, 0.5)
		var top := _head_of(d.id)
		draw_texture_rect_region(_board.picture(d.id, true), Rect2(r.position + Vector2(2, 0), Vector2(14, 10)), Rect2(top, Vector2(14, 10)))
		var name_ := d.display_name + ("  x%d" % n if n > 1 else "")
		pen(name_, r.position + Vector2(20, 9), fit(name_, TALL, w - 36.0), LIT if over else CREAM)
		text_right(str(d.cost * n), Vector2(r.end.x - 4, r.position.y + 9), GOLD)
		draw_rect(Rect2(r.position + Vector2(0, MAN_H - 1), Vector2(w, 1)), Color(LINE, 0.45))
	if men.size() > fits:
		draw_rect(Rect2(x + w + 1, LIST_Y + fits * MAN_H * _man / men.size(), 1, fits * MAN_H * fits / men.size()), GOLD)
	heading("Bonuses", Vector2(x, _bonus_top() - 4), w)
	if _lines.is_empty():
		paragraph("Figurines with the same coat of arms make each other stronger.", Vector2(x, _bonus_top() + 9), w, DIM)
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
		FigurineArt.emblem(self, s, r.position + Vector2(2, 1), rim)
		pen(FigurineArt.kin(s), r.position + Vector2(19, 11), 11, LIT if at_step >= 0 or grows else DIM)
		FigurineArt.pips(self, s, n, more, r.position + Vector2(r.size.x - 3, 3), FigurineArt.METAL[rim], Color("2e2a26"), 0.35 + 0.65 * pulse)
	if _lines.size() > room: # there are more: the wheel
		var tall_ := room * BONUS_H
		draw_rect(Rect2(x + w + 1, _bonus_top() + tall_ * _first / _lines.size(), 1, tall_ * room / _lines.size()), GOLD)


## He looks on while they set up: what each has on the board.
func _draw_watch_setup() -> void:
	for i in 2:
		var x := BOX.position.x if i == 0 else SIDE.position.x
		var army: ConquestArmy = table.armies[i] if table else null
		pen(game.names[i], Vector2(x, 43), 13, (ConquestBoardView.MINE if i == 0 else ConquestBoardView.THEIRS).lightened(0.3))
		for k in mini(army.units.size(), 12) if army else 0:
			text(ConquestBook.unit(army.units[k]["id"]).display_name, Vector2(x, 57 + k * 11), CREAM)
	_draw_card(CARD)


## The coats of arms of the bonuses an army has reached, in a row (while it fights): [FigurineSynergy, step, rect].
func _badges(of_side: int) -> Array:
	var out: Array = []
	if game == null or game.army(of_side) == null:
		return out
	if not _reached.has(game.army(of_side)):
		if _reached.size() > 4:
			_reached.clear()
		_reached[game.army(of_side)] = ConquestPairs.new(game.army(of_side)).found.filter(func(f: Dictionary) -> bool: return int(f["step"]) >= 0)
	for f: Dictionary in _reached[game.army(of_side)]:
		out.append([f["synergy"], f["step"], Rect2(Vector2(BOX.position.x if of_side == side else SIDE.position.x, 0) + Vector2(out.size() * 15.0, 172.0), FigurineArt.EMBLEM) if not _is_big() else Rect2(_band_at(of_side) + Vector2(out.size() * 15.0, 42), FigurineArt.EMBLEM)])
	return out.slice(0, 10)


var _reached: Dictionary = {} # army -> its bonuses


func _bonus_under(at: Vector2) -> FigurineSynergy:
	for of_side in game.names.size() if game else 0:
		for b: Array in _badges(of_side):
			if (b[2] as Rect2).grow(1.0).has_point(at):
				return b[0]
	return null


## A side's figurines in the fight, with what is left of them.
func _draw_ranks(x: float, of_side: int) -> void:
	var y := 32.0
	var w := 156.0
	var c := ConquestBoardView.MINE if of_side == side else ConquestBoardView.THEIRS
	pen(game.names[of_side] if kind == Kind.WATCH else ("Your army" if of_side == side else "Their army"), Vector2(x, y + 11), 13, c.lightened(0.3))
	pen("%d%%" % (game.fight.strength(of_side) / 10), Vector2(x + w - FigurineArt.wide("%d%%" % (game.fight.strength(of_side) / 10), 13), y + 11), 13, LIT)
	var row := 0
	for u in game.fight.units:
		if u.side != of_side or (u.called and not u.alive) or row >= 11:
			continue
		var at := Vector2(x, y + 16 + row * 11)
		if u.id == _board.pointed:
			lit_bar(Rect2(at + Vector2(-2, -1), Vector2(w + 4, 11)), 0.6)
		pen(u.data.display_name, at + Vector2(0, 8), fit(u.data.display_name, TALL, 112.0), (LIT if u.alive else FAINT) if not u.called else (DIM if u.alive else FAINT))
		draw_rect(Rect2(at + Vector2(116, 2), Vector2(40, 5)), Color("0a0908"))
		if u.alive:
			draw_rect(Rect2(at + Vector2(117, 3), Vector2(roundf(38.0 * u.health / u.most), 3)), c)
		row += 1
	_draw_badges(of_side)


func _draw_badges(seat: int) -> void:
	for b: Array in _badges(seat):
		var shine := float(_board.shines.get([team(seat), (b[0] as FigurineSynergy).id], 0.0)) # it does something now
		if shine > 0.0:
			draw_rect((b[2] as Rect2).grow(2.0), Color(1.0, 0.85, 0.4, minf(shine, 1.0) * 0.75))
		FigurineArt.emblem(self, b[0], (b[2] as Rect2).position - Vector2(0, roundf(shine * 2.0)), FigurineArt.rim_of(b[0], b[1]))


## The figurine or the bonus he points at, on a piece of parchment: what it is and does. Nothing may stand over its edge: the last words
## are written smaller if they need more room (tests/conquest_test.gd looks at all of them).
func _draw_card(r: Rect2) -> void:
	var d: FigurineData = null
	if _over_bonus == null:
		if step == Step.FIGHT or step == Step.DONE:
			if _board.pointed >= 0 and _board.pointed < game.fight.units.size():
				d = game.fight.units[_board.pointed].data
		else:
			d = ConquestBook.unit(_thought()) if _thought() != &"" else null
	var words := _all_words()
	if is_writing():
		d = null
	var bonus := _over_bonus if not is_writing() else null
	if d == null and bonus == null and not can_chat() and words.is_empty() and not step in [Step.SETUP, Step.FIGHT]:
		return
	draw_rect(r.grow(1), Color("14100c"))
	draw_texture_rect_region(FigurineArt.tex("book"), r, Rect2(PAPER, r.size))
	draw_rect(r, Color("8a6a38"), false, 1.0)
	draw_rect(r.grow(-2), Color(0.36, 0.22, 0.12, 0.35), false, 1.0)
	for x: float in [r.position.x - 1, r.end.x - 2]:
		for y: float in [r.position.y - 1, r.end.y - 2]:
			draw_rect(Rect2(x, y, 3, 3), Color("d9b566"))
	if bonus:
		var reached := _pairs.step_of(_over_bonus.id) if step == Step.SETUP else -1
		if step != Step.SETUP:
			for of_side in game.names.size():
				for b: Array in _badges(of_side):
					if b[0] == _over_bonus and (b[2] as Rect2).grow(1.0).has_point(_mouse):
						reached = b[1]
		write_bonus(self, r, _over_bonus, reached)
	elif d:
		draw_rect(Rect2(r.position + Vector2(6, 6), Vector2(34, 36)), Color(0.36, 0.22, 0.12, 0.2))
		draw_rect(Rect2(r.position + Vector2(6, 6), Vector2(34, 36)), Color(FigurineArt.RARITY[d.rarity].darkened(0.35)), false, 1.0)
		draw_texture_rect_region(_board.picture(d.id, true), Rect2(r.position + Vector2(8, 7), Vector2(30, 34)), Rect2(14, 5, 30, 34))
		write_figurine(self, r, d)
	elif not words.is_empty() or can_chat():
		_draw_words(r, words)
	else:
		FigurineArt.passage(self, "Click a figurine, then a place in your own rows. Right click takes it off. Green: it is on the board. The same coat of arms: they belong together. If it shines gold, this one brings a bonus now." if step == Step.SETUP \
			else "The figurines fight alone now. Point at one to see what it can do.", r.position + Vector2(9, 18), r.size.x - 18, 12, FigurineArt.INK, 12.5)


## The table in the world at which this match stands (two hunters), null: another kind of match.
func _stage() -> DuelStage:
	if kind == Kind.DUEL:
		return ConquestDuels.of(get_tree()).stage_of(multiplayer.get_unique_id())
	return ConquestDuels.of(get_tree()).stage_of(watched["peers"][0]) if not watched.is_empty() else null


# ---------------------------------------------------------------- the chat on the parchment

const LINE_AT := Rect2(16, 292, 154, 16) ## the line to write in, at the card's foot
const EMOTE := 15.4 ## px from one emote to the next


## Together with others he can talk with them while the board is open (Enter).
func can_chat() -> bool:
	return Coop.active() and step != Step.OFF and game != null and ChatBox.of(get_tree()) != null


func is_writing() -> bool:
	return _line != null and _line.visible


func write_line() -> void:
	if is_writing():
		return
	_hand = &""
	_line.text = ""
	_line.visible = true
	_line.size = LINE_AT.size
	_emotes.visible = true
	_line.grab_focus()


func stop_writing() -> void:
	if not is_writing():
		return
	_line.release_focus()
	_line.visible = false
	_emotes.visible = false


func _make_line() -> void:
	_line = LineEdit.new()
	_line.size = LINE_AT.size
	_line.max_length = ChatBox.LONGEST
	_line.context_menu_enabled = false
	_line.caret_blink = true
	_line.visible = false
	_line.add_theme_font_override(&"font", ChatBox.FONT)
	_line.add_theme_font_size_override(&"font_size", 12)
	for c: StringName in [&"font_color", &"caret_color"]:
		_line.add_theme_color_override(c, FigurineArt.INK)
	for state: StringName in [&"normal", &"focus"]:
		var box_ := StyleBoxFlat.new()
		box_.bg_color = Color("f2e6c4") if state == &"normal" else Color(0, 0, 0, 0)
		box_.border_color = Color("8a6a38")
		box_.set_border_width_all(1)
		box_.content_margin_left = 4
		box_.content_margin_right = 3
		box_.content_margin_top = 0
		box_.content_margin_bottom = 1
		_line.add_theme_stylebox_override(state, box_)
	_line.text_submitted.connect(func(words: String) -> void:
		if ChatBox.of(get_tree()).say_line(words):
			stop_writing())
	add_child(_line)
	_line.size = LINE_AT.size # (only now is its writing small)
	_emotes.size = Vector2(LINE_AT.size.x, 15)
	_emotes.visible = false
	_emotes.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_emotes.draw.connect(func() -> void:
		for i in ChatBox.EMOTES.size():
			var r := Rect2(i * EMOTE, 0, EMOTE - 1.0, 15)
			_emotes.draw_rect(r, Color("f2e6c4"))
			_emotes.draw_rect(r, Color("8a6a38"), false, 1.0)
			var rows := SpeechBubble.EMOTES[ChatBox.EMOTES[i][0]] as Array
			SpeechBubble.picture(_emotes, ChatBox.EMOTES[i][0], (r.get_center() - Vector2(String(rows[0]).length(), rows.size()) / 2.0).floor()))
	_emotes.gui_input.connect(func(event: InputEvent) -> void:
		var click := event as InputEventMouseButton
		if click and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
			_emotes.accept_event()
			if ChatBox.of(get_tree()).say(_line.text, ChatBox.EMOTES[clampi(int(click.position.x / EMOTE), 0, ChatBox.EMOTES.size() - 1)][0]):
				stop_writing())
	add_child(_emotes)


## Does the card at the lower left show the words now (and not a figurine or a bonus)?
func _card_is_chat() -> bool:
	return is_writing() or (_over_bonus == null and _thought() == &"" and not (step in [Step.FIGHT, Step.DONE] and _board.pointed >= 0))


## All that was said, oldest first: by the townsfolk at the table, and by the hunters in the chat.
## {"name", "text", "emote", "t", "color"}
func _all_words() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var stage := _stage()
	var inks := ConquestBoardView.palette(game.rules, side)
	if stage:
		for l in stage.last_words(step == Step.DONE):
			out.append({"name": stage.names[l["side"]], "text": l["text"], "emote": "", "t": l["t"], "color": _word_ink(inks, int(l["side"]))})
	if can_chat():
		for l in ChatBox._log:
			if l["name"] == "" or String(l["emote"]).begins_with("p_"): # (what the chat itself says; marks on the map)
				continue
			var seat := stage.peers.find(l["peer"]) if stage else -1
			var own: bool = int(l["peer"]) == multiplayer.get_unique_id()
			out.append({"name": "You" if own else l["name"], "text": l["text"] if l["text"] != "" else "(%s)" % ChatBox._does(l["emote"]).trim_suffix("!"), "emote": l["emote"], "t": l["t"],
				"color": _word_ink(inks, side) if own else _word_ink(inks, seat) if seat >= 0 else FigurineArt.INK})
		out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["t"]) < int(b["t"]))
	return out


func _word_ink(inks: Array[Color], seat: int) -> Color:
	return Color("2c5478") if seat == side else Color("8a2f20") if not _is_big() else inks[seat].darkened(0.42)


## What was said, the newest at the foot, and under it the line to write in.
func _draw_words(r: Rect2, words: Array[Dictionary]) -> void:
	var wide := r.size.x - 18.0
	var chats := can_chat()
	var most := 9 if not chats else 7 if not is_writing() else 5
	var rows: Array = [] # [words, colour, does a new one begin, emote]
	for i in range(words.size() - 1, -1, -1):
		var l := words[i]
		var block: Array = []
		var row := ""
		for word: String in ("%s: %s" % [l["name"], l["text"]]).split(" ", false):
			var longer := word if row == "" else row + " " + word
			if FigurineArt.wide(longer, 11) > wide - (12.0 if l["emote"] != "" else 0.0) and row != "":
				block.append([row, l["color"], block.is_empty(), ""])
				row = word
			else:
				row = longer
		block.append([row, l["color"], block.is_empty(), l["emote"]])
		if rows.size() + block.size() > most:
			break
		rows = block + rows
	var y := r.position.y + 16.0
	for row: Array in rows:
		if row[2] and y > r.position.y + 17.0:
			y += 2.0
		FigurineArt.write(self, row[0], Vector2(r.position.x + 9, y), 11, row[1])
		if row[3] != "":
			SpeechBubble.picture(self, row[3], Vector2(r.position.x + 13 + ceilf(FigurineArt.wide(row[0], 11)), y - 8))
		y += 11.0
	if not chats or is_writing():
		return
	draw_rect(LINE_AT, Color(0.36, 0.22, 0.12, 0.16 if not LINE_AT.has_point(_mouse) else 0.3))
	draw_rect(LINE_AT, Color(0.36, 0.22, 0.12, 0.6), false, 1.0)
	FigurineArt.write(self, "Enter: say something", LINE_AT.position + Vector2(5, 11.5), 11, FigurineArt.INK_SOFT)


const PAPER := Vector2(20, 30) ## a clean piece of the book's page
const EDGE := 8.0 ## of the parchment, left free


## Words from the baseline `y` to the card's foot, as large as they can be. Returns the last baseline.
static func write_rest(ci: CanvasItem, t: String, r: Rect2, y: float, tall: int, c: Color, x: float = EDGE) -> float:
	while tall > 7 and y + (lines_of(t, r.size.x - x - EDGE, tall) - 1) * (tall - 0.5) > r.end.y - 5.0:
		tall -= 1
	return FigurineArt.passage(ci, t, Vector2(r.position.x + x, y), r.size.x - x - EDGE, tall, c, tall - 0.5) - (tall - 0.5)


static func write_figurine(ci: CanvasItem, r: Rect2, d: FigurineData) -> float:
	var x := r.position.x + 45
	var room := r.end.x - EDGE - x
	FigurineArt.write(ci, d.display_name, Vector2(x, r.position.y + 16), fit(d.display_name, 14, room), FigurineArt.INK_RED)
	var kin_ := ", ".join(d.factions().map(func(f: StringName) -> String: return FigurineData.FACTIONS[f]) + [d.role_name()])
	FigurineArt.write(ci, kin_, Vector2(x, r.position.y + 28), fit(kin_, 11, room), FigurineArt.INK)
	FigurineArt.gem(ci, Vector2(x + 4, r.position.y + 36), d.rarity)
	FigurineArt.write(ci, "%s, %d %s" % [d.rarity_name(), d.cost, "point" if d.cost == 1 else "points"], Vector2(x + 12, r.position.y + 39), TALL, FigurineArt.INK_SOFT)
	var n := func(v: float) -> String: return str(snappedf(v, 0.1)).trim_suffix(".0")
	var facts: Array = [["Health", n.call(d.health)], ["Damage", n.call(d.damage)], ["Hits/s", n.call(d.attack_speed)], ["Armor", n.call(d.armor)], ["Magic a.", n.call(d.magic_resist)], ["Luck", "%d%%" % roundi(d.crit_chance * 100.0)],
		["Walk", n.call(d.move_speed)], ["Reach", str(d.attack_range)], ["Energy", str(roundi(d.energy_max)) if d.uses_energy() else "-"]]
	var from: Array[float] = [0.0, 48.0, 104.0] # three columns
	var wide_: Array[float] = [42.0, 50.0, 42.0]
	for i in facts.size():
		var at := r.position + Vector2(EDGE + from[i % 3], 52 + (i / 3) * 10)
		FigurineArt.write(ci, facts[i][0], at, TALL, FigurineArt.INK_SOFT)
		FigurineArt.write(ci, facts[i][1], at + Vector2(wide_[i % 3] - FigurineArt.wide(facts[i][1], TALL), 0), TALL, FigurineArt.INK)
	ci.draw_rect(Rect2(r.position + Vector2(EDGE, 76), Vector2(r.size.x - EDGE * 2.0, 1)), Color(0.36, 0.22, 0.12, 0.45))
	if d.ability == null:
		return write_rest(ci, d.words, r, r.position.y + 88, 11, FigurineArt.INK)
	FigurineArt.write(ci, d.ability.display_name, r.position + Vector2(EDGE, 88), fit(d.ability.display_name, 13, r.size.x - EDGE * 2.0), FigurineArt.INK_GREEN)
	return write_rest(ci, d.ability.words, r, r.position.y + 99, 11, FigurineArt.INK)


static func write_bonus(ci: CanvasItem, r: Rect2, s: FigurineSynergy, reached: int) -> float:
	FigurineArt.emblem(ci, s, r.position + Vector2(EDGE, 6), FigurineArt.rim_of(s, reached))
	FigurineArt.write(ci, s.display_name, r.position + Vector2(EDGE + 18, 17), fit(s.display_name, 14, r.size.x - EDGE * 2.0 - 18), FigurineArt.INK_RED)
	var y := r.position.y + 31
	if not s.beats.is_empty(): # whom it is good against, and who is good against it
		for k in 2:
			var them: Array = s.beats.map(func(p: StringName) -> FigurineSynergy: return ConquestBook.synergy(p)) if k == 0 else ConquestBook.hunters(s.key)
			FigurineArt.write(ci, ["Beats", "Fears"][k], Vector2(r.position.x + EDGE + k * 74, y + 3), 11, FigurineArt.INK_GREEN if k == 0 else FigurineArt.INK_RED)
			for i in them.size():
				FigurineArt.emblem(ci, them[i], Vector2(r.position.x + EDGE + 29 + k * 74 + i * 15, y - 7))
		y += 17
	var steps := ([reached, reached + 1] if reached < s.steps.size() - 1 else [maxi(reached - 1, 0), reached]) if reached >= 0 else [0, 1]
	var shown: Array = [] # what it does now, and what the next step would add
	for i: int in steps:
		if i < s.steps.size() and not i in shown:
			shown.append(i)
	var width := r.size.x - EDGE * 2.0 - 13.0
	var tall := 11
	while tall > 7:
		var lines := 0
		for i: int in shown:
			lines += lines_of(FigurineArt.step_words(s, i), width, tall)
		if y + (lines - 1) * (tall - 0.5) + (shown.size() - 1) * 3.0 <= r.end.y - 5.0:
			break
		tall -= 1
	for i: int in shown:
		FigurineArt.write(ci, str(s.steps[i]), Vector2(r.position.x + EDGE, y), tall + 1, FigurineArt.INK_RED if reached >= i else FigurineArt.INK_SOFT)
		y = FigurineArt.passage(ci, FigurineArt.step_words(s, i), Vector2(r.position.x + EDGE + 13, y), width, tall, FigurineArt.INK if reached >= i else FigurineArt.INK_SOFT, tall - 0.5) + 3.0
	return y - 3.0 - (tall - 0.5)


## How many lines FigurineArt.passage makes of it.
static func lines_of(t: String, width: float, tall: int) -> int:
	var n := 1
	var line := ""
	for word in t.split(" ", false):
		var longer := word if line == "" else line + " " + word
		if line != "" and FigurineArt.wide(longer, tall) > width:
			n += 1
			line = word
		else:
			line = longer
	return n


## Where his head is in his picture, for the small rows.
func _head_of(id: StringName) -> Vector2:
	if not _heads.has(id):
		var image := _board.picture(id, true).get_image()
		if image.is_compressed():
			image.decompress()
		var at := Vector2(ConquestBoardView.STAND.x - 7, 5)
		for y in range(0, 30):
			var seen: Array[int] = []
			for x in 60:
				if image.get_pixel(x, y).a > 0.5:
					seen.append(x)
			if seen.size() >= 4: # (not the tip of a spear)
				at = Vector2(clampi((seen[0] + seen[-1]) / 2 - 7, 0, 46), y)
				break
		_heads[id] = at
	return _heads[id]


var _heads: Dictionary = {}


func _draw_result() -> void:
	var r := game.result
	var b := Rect2(176, 104, 288, 144)
	UiFrame.gilded(_front, b)
	_front.draw_rect(b.grow(-6), Color("0b0c0f"))
	var won := r.winner == team(side) or kind == Kind.WATCH and r.winner >= 0
	if _is_big():
		_write_places(r)
	else:
		_big(game.names[r.winner] + " wins!" if kind == Kind.WATCH and r.winner >= 0 else "Victory!" if won else ("A Draw" if r.winner < 0 else "Defeat"), 142, 1.0)
		var why := "Both armies fell together." if r.winner < 0 and not r.out_of_time else ("Time is up. " + ("Both armies are equally strong." if r.winner < 0 else "The stronger army wins.") if r.out_of_time else ("%s's army is beaten." % game.names[1 - r.winner] if kind == Kind.WATCH else "Their army is beaten." if won else "Your army is beaten."))
		if r.gave_up >= 0:
			why = "You gave up." if r.gave_up == side else "They gave up."
		FigurineArt.write_mid(_front, why, Vector2(320, 158), 12, CREAM)
		FigurineArt.write_mid(_front, "Left: %s %d%%, %s %d%%, after %d seconds" % [game.names[side], r.strength[side] / 10, game.names[1 - side], r.strength[1 - side] / 10, roundi(r.seconds)], Vector2(320, 171), 11, DIM)
	var best := r.best_of(side)
	if not best.is_empty():
		_front.draw_texture_rect_region(_board.picture(best["id"]), Rect2(180, 177, 60, 40), Rect2(0, 0, 60, 40))
		pen(("Best: %s" if kind == Kind.WATCH else "Your best: %s") % ConquestBook.unit(best["id"]).display_name, Vector2(238, 193), 13, LIT, _front)
		var did: Array[String] = ["%d damage" % best["dealt"]]
		if int(best["healed"]) > 0:
			did.append("%d healed" % best["healed"])
		if int(best["kills"]) > 0:
			did.append("%d beaten" % best["kills"])
		pen(", ".join(did), Vector2(238, 205), 11, GREEN, _front)
	if _words != "":
		FigurineArt.write_mid(_front, "\"%s\"" % _words, Vector2(320, 258), 14, LIT)
	if absf(_liked) >= 0.5:
		pen("%s likes you more" % game.names[1] if _liked > 0.0 else "%s is angry" % game.names[1], Vector2(238, 217), 11, Color("e89aa0"), _front)
	for p: Array in _buttons():
		_plate_at(p[2], p[1], p[3], _front)


## The names of a side: "Anna and Bram".
func _side_names(which: int) -> String:
	var who: Array = range(game.names.size()).filter(func(i: int) -> bool: return team(i) == which).map(func(i: int) -> String: return game.names[i])
	return " and ".join(who)


## More than two: who came first, second, ...
func _write_places(r: ConquestResult) -> void:
	var title := "A Draw"
	if r.winner >= 0:
		title = "Victory!" if r.winner == team(side) and kind != Kind.WATCH else _side_names(r.winner) + (" win!" if game.rules.sides() == 2 else " wins!")
	_big(title, 138, 1.0)
	var inks := ConquestBoardView.palette(game.rules, side)
	for i in r.places.size():
		var s := r.places[i]
		var y := 151 + i * 9 + (4 if r.places.size() == 2 else 0)
		pen(["1st", "2nd", "3rd", "4th"][i], Vector2(222, y), 11, LIT if i == 0 else DIM, _front)
		pen(_side_names(s), Vector2(248, y), 11, inks[game.rules.teams.find(s)].lightened(0.3), _front)
		var left := "%d%% left" % (r.strength[s] / 10) if r.left[s] > 0 else "beaten"
		pen(left, Vector2(418 - FigurineArt.wide(left, 11), y), 11, CREAM if i == 0 else DIM, _front)


func _draw_hint() -> void:
	var hint_ := SettingsMenu.HINT
	draw_rect(hint_, Color(0.02, 0.025, 0.03, 0.9))
	draw_rect(Rect2(hint_.position, Vector2(hint_.size.x, 1)), GOLD.darkened(0.35))
	draw_rect(Rect2(hint_.position + Vector2(0, hint_.size.y - 1), Vector2(hint_.size.x, 1)), GOLD.darkened(0.55))
	var words := _note if _note_left > 0.0 else ("Only %s in the box. Click it again to see all." % FigurineArt.kin(_only) if _only and step == Step.SETUP else "") if _note_left > 0.0 or (_only and step == Step.SETUP) else String({Step.SETUP: "Set up your army. It is hidden until %s are ready." % ("all" if _is_big() else "both"), Step.WAIT: "They set up their armies." if kind == Kind.WATCH else "You are ready. Waiting for %s." % (game.names[1 - side] if not _is_big() else "the others"), Step.REVEAL: "", Step.FIGHT: "", Step.DONE: "All figurines go back to their box."}.get(step, ""))
	if _note_left <= 0.0 and not _card_is_chat(): # something else lies over the words: the newest are seen here
		var said := _all_words()
		if not said.is_empty() and Time.get_ticks_msec() - int(said[-1]["t"]) < 4500 and said[-1]["text"] != "":
			words = "%s: %s" % [said[-1]["name"], said[-1]["text"]]
	pen(words, hint_.position + Vector2(10, 14), 13, GOLD if _note_left > 0.0 else LIT)
	var x := hint_.end.x - 10.0
	for k: Array in [["Esc", "Leave"], ["F", {Step.SETUP: "Ready", Step.DONE: "Leave" if kind == Kind.WATCH else "" if kind == Kind.DUEL and peer == 0 else "Again"}.get(step, "")]]:
		if k[1] == "":
			continue
		x -= FigurineArt.wide(k[1], 13)
		pen(k[1], Vector2(x, hint_.position.y + 14), 13, CREAM)
		var w := FigurineArt.wide(k[0], 12) + 10.0
		x = floorf(x - w - 5.0)
		brass(self, Rect2(x, hint_.position.y + 3, w, 14))
		FigurineArt.write_mid(self, k[0], Vector2(x + w / 2.0, hint_.position.y + 13), 12, LIT)
		x -= 12.0
