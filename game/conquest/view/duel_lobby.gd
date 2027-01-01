class_name DuelLobby
extends PanelPage
## "What shall we play?" (co-op, docs/conquest.md "More than two"): the hunter chooses the kind of game (ConquestBook.Mode) and who sits
## on each seat, other hunters or townsfolk, then asks the hunters (ConquestDuels.invite). At least two hunters play. Opened from the
## talk with another hunter (HunterTalk) and from the co-op page; in the HUD, made by Main; group duel_lobby.
## Mouse: a kind of game, a seat, then a face. Enter asks, Esc closes.

const FRAME := Rect2(58, 26, 524, 304)
const KINDS: Array[String] = ["One against one", "Two against two", "Three, each alone", "Four, each alone"]
const FACE := 88.0 / 3.0 ## 44 px at two thirds: clean pixels
const GRID := Vector2(74, 232)
const PLAYS: Array[String] = ["Still learns the game", "Plays for fun", "Plays well", "Plays very well", "Hard to beat", "A master of the game"] ## ConquestRecruiter.Skill
const LIT_ := Color("fbeccb")

var mode: int = ConquestBook.Mode.TEAMS
var seats: Array = [] ## by seat: a hunter's peer, a townsman's id (String), or null: nobody yet
var chosen: int = 1 ## the seat he fills now
var _player: Player
var _mouse := Vector2(-99, -99)
var _note: String = ""
var _hidden: Array[CanvasItem] = []


func _ready() -> void:
	name = "DuelLobby"
	add_to_group(&"duel_lobby")
	add_to_group(&"esc_closes")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visible = false
	visibility_changed.connect(func() -> void:
		if not visible:
			_leave())


static func of(tree: SceneTree) -> DuelLobby:
	return tree.get_first_node_in_group(&"duel_lobby") as DuelLobby


func _duels() -> ConquestDuels:
	return ConquestDuels.of(get_tree())


func _me() -> int:
	return multiplayer.get_unique_id()


## `with`: the hunter he wants to play with first of all.
func open_with(with: int, kind: int = ConquestBook.Mode.TEAMS) -> void:
	_player = get_tree().get_first_node_in_group(&"player") as Player
	if visible or not Coop.active() or _player == null or _player.is_knocked_out() or _duels().asking or _duels().asked_by:
		return
	seats = [_me(), with]
	_player.set_combat_stance(false, false)
	_player.talking = true
	if not _player.hurt.is_connected(_on_hurt):
		_player.hurt.connect(_on_hurt)
	_hidden.clear()
	for other in get_parent().get_children():
		var item := other as CanvasItem
		if item and item != self and item.visible and not item is ChatBox:
			item.visible = false
			_hidden.append(item)
	visible = true
	choose_mode(kind)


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


## The hunters in the world, he himself first.
func hunters() -> Array:
	var out: Array = [_me()]
	for peer: int in Coop.me.roster:
		if peer != _me() and Coop.me.roster[peer]["here"]:
			out.append(peer)
	return out


## The townsfolk, those who play this game.
func folk() -> Array[Townsman]:
	var out: Array[Townsman] = []
	var club := ConquestClub.of(get_tree())
	for m in club.town.men():
		if club.profile(m.data.id) and club.profile(m.data.id).interest > 0.0:
			out.append(m)
	return out


## Another kind of game: whoever sits there already stays, the other hunters take what is free, then some of the townsfolk.
func choose_mode(kind: int) -> void:
	mode = kind
	var had := seats.filter(func(s: Variant) -> bool: return s is int)
	for h: int in hunters():
		if not h in had:
			had.append(h)
	var n := ConquestBook.rules_for(kind).teams.size()
	var others := seats.filter(func(s: Variant) -> bool: return s is String)
	for m in folk():
		if _duels().why_not(m.data.id) == "" and not String(m.data.id) in others:
			others.append(String(m.data.id))
	if kind == ConquestBook.Mode.TEAMS and had.size() == 2: # two hunters: each with a friend from the town
		seats = [had[0], others.pop_front(), had[1], others.pop_front()]
	else:
		seats = (had + others).slice(0, n) if kind != ConquestBook.Mode.DUEL else had.slice(0, 2)
	seats.resize(n)
	chosen = 1
	_note = ""


## Why that one can't take the seat; "": he can.
func why_not(who: Variant) -> String:
	if who is int:
		return "" if Coop.me.roster.has(who) else "Not here."
	if mode == ConquestBook.Mode.DUEL:
		return "Talk to the townsfolk to play one against one with them."
	return _duels().why_not(StringName(who))


## On the chosen seat; whoever sat there takes the place he comes from.
func sit(who: Variant) -> void:
	var why := why_not(who)
	if why != "":
		_note = why
		return
	var was := seats.find(who)
	if was == 0:
		return
	if was > 0:
		seats[was] = seats[chosen]
	seats[chosen] = who
	_note = ""
	_player.play_sound(&"trunk_knock")
	if was < 0:
		chosen = chosen % (seats.size() - 1) + 1


## What is still wrong; "": he may ask.
func wrong() -> String:
	if null in seats:
		return "Choose somebody for every seat."
	if ConquestDuels.hunters_in(seats).size() < 2:
		return "At least two hunters must play."
	return ""


func ask() -> void:
	if wrong() != "":
		_note = wrong()
		return
	close()
	_duels().invite(mode, seats)


## "Anna and Rowan against Bram and Hodge", "Anna, Bram and Hodge, each alone".
static func in_words(d: ConquestDuels, plan: Dictionary) -> String:
	var names := d.names_of(plan["peers"])
	for i in names.size():
		if plan["peers"][i] is int and plan["peers"][i] == d.multiplayer.get_unique_id():
			names[i] = "you"
	match int(plan["mode"]):
		ConquestBook.Mode.DUEL:
			return "%s against %s" % names
		ConquestBook.Mode.TEAMS:
			return "%s and %s against %s and %s" % names
	return "%s and %s, each alone" % [", ".join(names.slice(0, -1)), names[-1]]


# ---------------------------------------------------------------- mouse and keys

func _off() -> Vector2:
	return ((size - Vector2(640, 360)) / 2.0).floor()


func _kind_rect(i: int) -> Rect2:
	return Rect2(70 + i * 126, 50, 122, 76)


func _seat_rect(i: int) -> Rect2:
	var w := (500.0 - (seats.size() - 1) * 6.0) / seats.size()
	return Rect2(roundf(70 + i * (w + 6)), 134, floorf(w), 58)


func _faces() -> Array: # [who, rect]
	var out: Array = []
	var hunters_ := hunters().slice(1)
	for i in hunters_.size():
		out.append([hunters_[i], Rect2(GRID + Vector2(i * 92, -24), Vector2(88, 17))])
	var all := folk()
	for i in all.size():
		out.append([String(all[i].data.id), Rect2(GRID + Vector2((i % 9) * 32, (i / 9) * 32), Vector2(30, 30))])
	return out


func _buttons() -> Array:
	return [["ask", "Ask them" if ConquestDuels.hunters_in(seats).size() > 2 else "Ask %s" % _duels().name_of(_first_other()), Rect2(388, 298, 180, 21)], ["no", "Never mind", Rect2(388, 272, 180, 19)]]


func _first_other() -> int:
	for s: Variant in seats:
		if s is int and s != _me():
			return s
	return 0


func _gui_input(event: InputEvent) -> void:
	accept_event()
	if event is InputEventMouse:
		_mouse = (event as InputEventMouse).position - _off()
	var mb := event as InputEventMouseButton
	if mb == null or not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	for i in 4:
		if _kind_rect(i).has_point(_mouse):
			choose_mode(i)
			_player.play_sound(&"pluck")
			return
	for i in range(1, seats.size()):
		if _seat_rect(i).has_point(_mouse):
			chosen = i
			_player.play_sound(&"pluck")
			return
	for f: Array in _faces():
		if (f[1] as Rect2).has_point(_mouse):
			sit(f[0])
			return
	for b: Array in _buttons():
		if (b[2] as Rect2).has_point(_mouse):
			if b[0] == "ask":
				ask()
			else:
				close()
			return


func _input(event: InputEvent) -> void:
	if not visible or not event.is_pressed() or event is InputEventMouse:
		return
	get_viewport().set_input_as_handled()
	if event.is_action_pressed(&"pause"):
		close()
	elif event.is_action_pressed(&"ui_accept"):
		ask()


func _process(_delta: float) -> void:
	if not visible:
		return
	if not Coop.active() or _player == null or _player.is_knocked_out() or _duels().asked_by:
		close()
		return
	for i in seats.size(): # he has gone meanwhile
		if seats[i] is int and not Coop.me.roster.has(seats[i]):
			seats[i] = null
	queue_redraw()


# ---------------------------------------------------------------- drawing

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.025, 0.03, 0.62))
	draw_set_transform(_off())
	UiFrame.gilded(self, FRAME)
	var ribbon := Vector2(320 - UiFrame.WIDE_RIBBON.get_width() / 2.0, FRAME.position.y - 9).floor()
	draw_texture(UiFrame.WIDE_RIBBON, ribbon)
	FigurineArt.write_mid(self, "Crown & Conquest", Vector2(320, ribbon.y + 12), 14, UiFrame.INK)
	for i in 4:
		_draw_kind(i)
	for i in seats.size():
		_draw_seat(i)
	var over: Variant = null
	for f: Array in _faces():
		var r: Rect2 = f[1]
		var hot := r.has_point(_mouse)
		var sits: bool = f[0] in seats
		if hot:
			over = f[0]
		if f[0] is int:
			ConquestScreen.brass(self, r, sits, hot)
			var tall := ConquestScreen.fit(_duels().name_of(f[0]), 12, r.size.x - 10.0)
			FigurineArt.write_mid(self, _duels().name_of(f[0]), r.get_center() + Vector2(0, 4), tall, Color("241509") if sits else LIT_)
			continue
		var can := why_not(f[0]) == ""
		draw_rect(r, Color("14100c"))
		var tex: Texture2D = ConquestClub.of(get_tree()).town.man(StringName(f[0])).data.portrait
		draw_texture_rect(tex, Rect2(r.position + Vector2(0.33, 0.33), Vector2(FACE, FACE)), false, Color.WHITE if can else Color(0.3, 0.28, 0.28))
		draw_rect(r, Color("f0d28a") if sits or hot else Color("6b5230"), false, 1.0)
	FigurineArt.write(self, "Who plays here?", Vector2(74, 204), 12, PanelPage.GOLD)
	_draw_about(over)
	for b: Array in _buttons():
		var on: bool = b[0] == "ask" and wrong() == ""
		var r: Rect2 = b[2]
		ConquestScreen.brass(self, r, on, r.has_point(_mouse))
		FigurineArt.write_mid(self, b[1], r.get_center() + Vector2(0, 4), ConquestScreen.fit(b[1], 14, r.size.x - 12.0), Color("241509") if on else LIT_)


## A kind of game: a small board with everybody's place on it.
func _draw_kind(i: int) -> void:
	var r := _kind_rect(i)
	var on := mode == i
	var hot := r.has_point(_mouse)
	draw_rect(r, Color(0.45, 0.29, 0.14, 0.9) if on else Color(0.2, 0.17, 0.13, 0.9) if hot else Color(0.03, 0.035, 0.045, 0.75))
	draw_rect(r, Color("f0d28a") if on else Color("6b5230"), false, 1.0)
	var rules := ConquestBook.rules_for(i)
	var inks := ConquestBoardView.palette(rules, 0)
	var whose := {}
	for seat in rules.teams.size():
		for y in rules.deploy_rows - 1:
			for x in rules.width():
				if rules.is_big() or x > 1 and x < 6:
					whose[ConquestDeployment.on_board(Vector2i(x, y), seat, rules)] = seat
	var step := Vector2(6, 5) if not rules.is_big() else Vector2(5, 4)
	var from := Vector2(roundf(r.get_center().x - (rules.board.x + 0.5) * step.x / 2.0), r.position.y + 6 + roundf((49.0 - rules.board.y * step.y) / 2.0))
	for y in rules.board.y:
		for x in rules.board.x:
			var c := Vector2i(x, y)
			draw_rect(Rect2((from + Vector2(x + 0.5 * (y & 1), y) * step).floor(), step - Vector2(1, 1)), inks[whose[c]] if whose.has(c) else Color(0.55, 0.47, 0.36, 0.28))
	FigurineArt.write_mid(self, KINDS[i], Vector2(r.get_center().x, r.end.y - 6), 12, LIT_ if on or hot else PanelPage.CREAM)


func _draw_seat(i: int) -> void:
	var r := _seat_rect(i)
	var rules := ConquestBook.rules_for(mode)
	var ink := ConquestBoardView.palette(rules, 0)[i]
	var hot := i > 0 and r.has_point(_mouse)
	draw_rect(r, Color(0.2, 0.17, 0.13, 0.95) if hot or i == chosen else Color(0.03, 0.035, 0.045, 0.75))
	draw_rect(Rect2(r.position, Vector2(r.size.x, 3)), ink)
	draw_rect(r, Color("f0d28a") if i == chosen else Color("6b5230"), false, 1.0)
	var who: Variant = seats[i]
	var x := r.position.x + 8
	if who is String:
		draw_texture_rect(ConquestClub.of(get_tree()).town.man(StringName(who)).data.portrait, Rect2(r.position + Vector2(5, 8), Vector2(44, 44)), false)
		x += 46
	elif who is int: # a hunter: his shield, in his colour
		var at := r.position + Vector2(27, 30)
		var c: Color = Coop.COLORS[int(Coop.me.roster[who]["color"]) % Coop.COLORS.size()]
		var shield := PackedVector2Array([Vector2(-13, -15), Vector2(13, -15), Vector2(13, 2), Vector2(0, 17), Vector2(-13, 2)])
		draw_colored_polygon(PackedVector2Array(Array(shield).map(func(p: Vector2) -> Vector2: return at + p * 1.15)), Color("b08d4e"))
		draw_colored_polygon(PackedVector2Array(Array(shield).map(func(p: Vector2) -> Vector2: return at + p)), c.darkened(0.25))
		draw_rect(Rect2(at + Vector2(-2, -15), Vector2(4, 27)), c.lightened(0.35))
		draw_rect(Rect2(at + Vector2(-13, -6), Vector2(26, 4)), c.lightened(0.35))
		x += 46
	var room := r.end.x - x - 4
	var called := "Nobody yet" if who == null else "You" if i == 0 else _duels().name_of(who)
	FigurineArt.write(self, called, Vector2(x, r.position.y + 24), ConquestScreen.fit(called, 14, room), ink.lightened(0.35))
	var part := "" if i == 0 else ("With you" if rules.teams[i] == rules.teams[0] else "Against you")
	FigurineArt.write(self, part, Vector2(x, r.position.y + 37), ConquestScreen.fit(part, 11, room), PanelPage.DIM)
	if i == chosen:
		FigurineArt.write(self, "Choose below", Vector2(x, r.position.y + 49), ConquestScreen.fit("Choose below", 11, room), PanelPage.GOLD)


## The one he points at, or what is wrong.
func _draw_about(who: Variant) -> void:
	var r := Rect2(388, 200, 180, 66)
	draw_rect(r, Color(0.03, 0.035, 0.045, 0.75))
	draw_rect(r, Color("6b5230"), false, 1.0)
	var at := r.position + Vector2(8, 15)
	if who == null:
		var words := _note if _note != "" else wrong()
		FigurineArt.passage(self, words if words != "" else "Each brings an army: up to %d figurines, %d points." % [ConquestBook.rules_for(mode).max_units, ConquestBook.rules_for(mode).budget], at, r.size.x - 16, 12, PanelPage.CREAM if words == "" else Color("f0a070"), 13.0)
		return
	FigurineArt.write(self, _duels().name_of(who), at, 14, LIT_)
	if who is int:
		FigurineArt.write(self, "A hunter like you", at + Vector2(0, 14), 12, PanelPage.CREAM)
		return
	var m := ConquestClub.of(get_tree()).town.man(StringName(who))
	FigurineArt.write(self, m.data.trade, at + Vector2(0, 14), 12, PanelPage.CREAM)
	var why := why_not(who)
	FigurineArt.passage(self, why if why != "" else PLAYS[ConquestClub.of(get_tree()).profile(StringName(who)).skill], at + Vector2(0, 28), r.size.x - 16, 12, Color("f0a070") if why != "" else PanelPage.GOLD, 13.0)
