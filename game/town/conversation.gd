class_name Conversation
extends Control
## Talking with one of the townsfolk (F; docs/town.md "Talking"): the view goes close, the rest of the screen steps aside, what
## he says stands below and what the player may say on the right. W / S or the mouse choose, F, Enter or a click says it, 1-9 too;
## a click or F while he still speaks shows all of it at once. Esc is a farewell. The world goes on meanwhile.
##
## The choices are made afresh after every answer (`choices()`): only what makes sense now. Shopping opens his TownsmanPanel,
## giving shows the player's own bag. What he says always comes through Townsman.said, also from the host in co-op.
## His words are in speech.json ("talk"), the player's in "you". Made by Settlement; group conversation.

const FONT := preload("res://assets/fonts/grenze_gotisch.woff2")
const SMALL := preload("res://assets/fonts/silkscreen.woff2")
const WORDS := 18 ## the size of what he says
const SAY := 15 ## and of what the player may say
const LIST_AT := Vector2(404, 0) ## the choices' left edge
const ROW := 21.0
const PAIR_AT := Vector2(228, 168) ## where on the screen the two stand
const SPEED := 48.0 ## letters a second
const COLUMNS := 8
const CELL := 25.0
const PALE := Color("d8cdb4")
const GOLD := Color("f2c65a")
const GREY := Color("8b8272")

var who: Townsman
var town: Settlement
var step: String = "" ## "" the list, "quest" / "wish" he has asked, "give" the bag, "shop", "bye"
var _player: Player
var _line: String = ""
var _folded: PackedStringArray = PackedStringArray()
var _letters: float = 0.0
var _list: Array[Dictionary] = []
var _at: int = 0
var _pace: float = 1.0 ## a slow talker's words come slower
var _in: float = 0.0 # 0 .. 1: the screen has come in
var _bye: float = 0.0
var _hidden: Array[CanvasItem] = []
var _told: Dictionary = {} # "npc about" -> day: once a day
var _again: float = 0.0
var _after: Callable # what comes when the talk is over
var _slots: Array[int] = [] # of the bag, what can be given


func _ready() -> void:
	name = "Conversation"
	add_to_group(&"conversation")
	add_to_group(&"esc_closes")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visible = false
	visibility_changed.connect(func() -> void:
		if not visible:
			_leave())


func is_with(man: Townsman) -> bool:
	return visible and who == man


func open(man: Townsman) -> void:
	if visible:
		return
	_player = get_tree().get_first_node_in_group(&"player") as Player
	who = man
	_step_in(man.knight)
	if not man.is_seated():
		man.knight.facing = Player.facing_from(_player.global_position - man.knight.position)
		man.stand()
	for c in man.knight.get_children():
		if c is SpeechBubble:
			c.queue_free()
	visible = true
	town.relations.happen(man.data.id, &"talk")
	if man.wake():
		_reply(town.minds.talk_line(man, "woken"))
	else:
		_reply(town.minds.greeting(man))


## The view goes close to the two, and the rest of the screen steps aside.
func _step_in(partner: Player) -> void:
	_player.set_combat_stance(false, false)
	_player.talking = true
	_player.facing = Player.facing_from(partner.global_position - _player.global_position)
	for other in get_parent().get_children():
		var item := other as CanvasItem
		if item and item != self and item.visible:
			item.visible = false
			_hidden.append(item)
	if not _player.hurt.is_connected(_on_hurt):
		_player.hurt.connect(_on_hurt)
	_in = 0.0
	_bye = 0.0
	_after = Callable()
	step = ""
	CameraZoom.close = true


func close() -> void:
	visible = false


func _leave() -> void:
	if _player == null:
		return
	if town:
		town.close_shop()
	if _partner():
		Gibberish.hush(_partner())
	for item in _hidden:
		if is_instance_valid(item):
			item.visible = true
	_hidden.clear()
	CameraZoom.close = false
	_player.talking = false
	who = null


func _on_hurt(_amount: float) -> void:
	if visible:
		close()


# ---------------------------------------------------------------- his words

func _reply(words: String) -> void:
	who.said = words
	_hear()


func _hear() -> void:
	_line = who.said
	_folded = _fold(_line, 470.0)
	_letters = 0.0
	_pace = clampf(float(Gibberish.voice_of(who.data.id).get("speed", 5.5)) / 5.5, 0.62, 1.3)
	Gibberish.speak(who.knight, _line, 30.0, "", true)
	_list = choices()
	_at = 0


func _fold(words: String, most: float) -> PackedStringArray:
	var out := PackedStringArray()
	var line := ""
	for word in words.split(" "):
		var longer := word if line == "" else line + " " + word
		if line != "" and FONT.get_string_size(longer, HORIZONTAL_ALIGNMENT_LEFT, -1, WORDS).x > most:
			out.append(line)
			line = word
		else:
			line = longer
	out.append(line)
	return out


func is_speaking() -> bool:
	return _letters < _line.length()


# ---------------------------------------------------------------- what the player may say

## [{"id", "text", "sign" or "item", "main": worth a look, "off": he can't now}], the farewell last.
func choices() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var npc := who.data.id
	var p := who.person
	var rel := town.relations
	var minds := town.minds
	match step:
		"bye", "shop", "table":
			return out
		"quest", "wish":
			out.append(_choice("yes", "", "hand", true))
			out.append(_choice("no", "", "cross"))
			return out
		"song":
			for id in Songs.known(get_tree()):
				out.append(_choice("song:" + String(id), "%s  (%s)" % [Songs.title(id), String(Songs.all()[String(id)]["says"]).to_lower()], "note"))
			out.append(_choice("back", town.minds.you("enough"), "cross"))
			return out
		"give":
			_slots.clear()
			for i in _player.inventory.slots.size():
				var s := _player.inventory.slots[i]
				if not s.is_empty() and s.item.id != Settlement.COIN and s.wear <= 0.0:
					_slots.append(i)
			out.append(_choice("back", "", "cross"))
			return out
	if rel.level_id(npc) != &"hostile":
		var q := rel.quest(npc)
		if not q.is_empty():
			var item := Settlement.item(q["item"])
			if not rel.card(npc)["on_quest"]:
				out.append(_choice("ask_quest", "", "star", true))
			elif _player.inventory.count_of(item) >= int(q["n"]):
				out.append(_choice("bring_quest", minds.fill(minds.you("bring"), q), item, true))
			else:
				out.append(_choice("again_quest", minds.fill(minds.you("again"), q), "star"))
		if not p.wish.is_empty():
			var item := Settlement.item(p.wish["item"])
			if _player.inventory.count_of(item) >= int(p.wish["n"]):
				out.append(_choice("bring_wish", minds.fill(minds.you("bring"), p.wish), item, true))
			elif rel.has_promised(npc):
				out.append(_choice("again_wish", minds.fill(minds.you("again"), p.wish), "star"))
			else:
				out.append(_choice("ask_wish", "", "star", true))
	if not p.wares.is_empty() or npc == &"jocelin":
		out.append(_choice("shop", minds.you("shop_sell" if npc == &"jocelin" else "shop"), Settlement.item(Settlement.COIN)))
	if npc == &"isolde" and rel.level_id(npc) != &"hostile":
		out.append(_choice("jewels", "", Settlement.item(&"ring_garnet"), true))
	if npc == &"lucan" and rel.level_id(npc) != &"hostile":
		out.append(_choice("song", "", "note", true))
	out.append(_choice("how", "", "smile"))
	if rel.level_id(npc) != &"hostile":
		if not _done("about") or minds.has_surprise(who):
			out.append(_choice("about", "", "book"))
		if not _done("news"):
			out.append(_choice("news", "", "mouth"))
		if town.rumours.can_ask(who):
			var drink := _choice("drink", "%s  (%d)" % [minds.you("drink"), Rumours.COST], Settlement.item(&"ale")) if not Rumours.is_free(who) else _choice("drink", minds.you("tale"), "mouth")
			drink["off"] = not Rumours.is_free(who) and _player.inventory.count_of(Settlement.item(Settlement.COIN)) < Rumours.COST
			out.append(drink)
		var player := town.club.profile(npc)
		if player and player.interest > 0.0:
			out.append(_choice("play", "", "crown"))
			if npc == ConquestClub.CARVER:
				out.append(_choice("figures", "", "coin_stack"))
				out.append(_choice("sell_figures", "", "coin_stack"))
			if player.trades:
				out.append(_choice("swap", "", "hand"))
		out.append(_choice("give", "", "gift"))
	out.append(_choice("bye", "", "wave"))
	return out


func _choice(id: String, text: String, picture: Variant, main: bool = false) -> Dictionary:
	return {"id": id, "text": text if text != "" else town.minds.you(id), "picture": picture, "main": main, "off": false}


func _done(what: String) -> bool:
	return int(_told.get("%s %s" % [who.data.id, what], -1)) == town.relations.day()


func choose(id: String) -> void:
	if id.begins_with("song:"):
		_hear_song(StringName(id.trim_prefix("song:")))
		return
	var npc := who.data.id
	var rel := town.relations
	var minds := town.minds
	var before := who.said
	match id:
		"ask_quest":
			step = "quest"
			_reply(rel.quest(npc)["words"])
		"ask_wish":
			step = "wish"
			_reply(minds._to_him(who.person, "wish", who.person.wish))
		"yes":
			if step == "quest":
				rel.take_quest(npc)
			else:
				rel.promise(npc)
			step = ""
			_reply(minds.bond_line(who.person, "promise"))
		"no":
			step = ""
			_reply(minds.talk_line(who, "later"))
		"again_quest", "again_wish":
			var ask: Dictionary = rel.quest(npc) if id == "again_quest" else who.person.wish
			var facts := ask.duplicate()
			facts["left"] = maxi(int(ask["n"]) - _player.inventory.count_of(Settlement.item(ask["item"])), 0)
			_reply(minds.talk_line(who, "remind", facts))
		"bring_quest":
			var q := rel.quest(npc)
			if rel.finish_quest(npc, _player):
				_player.play_sound(&"pluck")
				_reply(q["thanks"])
			else:
				_reply(minds.talk_line(who, "bag_full"))
		"bring_wish":
			if minds.grant(who.person, _player):
				_player.play_sound(&"pluck")
				if who.said == before and not Coop.guest():
					_reply(minds.talk_line(who, "else"))
			else:
				_reply(minds.talk_line(who, "bag_full"))
		"how":
			_reply(minds.to_hunter(who, false))
		"about":
			_told["%s about" % npc] = rel.day()
			_reply(minds.about(who))
		"news":
			_told["%s news" % npc] = rel.day()
			_reply(minds.news(who))
		"drink":
			if town.rumours.ask(who, _player):
				_player.play_sound(&"potion_drink")
		"shop":
			step = "shop"
			_list = []
			town.open_panel(who)
		"jewels":
			close()
			var bench := get_tree().get_first_node_in_group(&"crafting_panel") as CraftingPanel
			if bench:
				bench.open_station(&"jeweller")
			return
		"song":
			if _done("song"):
				_reply(minds.talk_line(who, "song_again"))
			else:
				step = "song"
				_reply(minds.talk_line(who, "song"))
		"play": # he says yes or no; then the talk makes way for the board
			var said := town.club.answer(who)
			_reply(town.club.line(said[1], npc))
			if said[0]:
				_after = func(man: Townsman) -> void: ConquestScreen.of(get_tree()).play_with(man)
				step = "table"
				_bye = 1.5
		"swap":
			if rel.level(npc) <= 1:
				_reply(town.club.line("swap_no", npc))
			else:
				_open_box(&"swap")
		"figures":
			_open_box(&"buy")
		"sell_figures":
			_open_box(&"sell")
		"give":
			step = "give"
			_reply(minds.talk_line(who, "gift"))
		"back":
			step = ""
			_reply(minds.talk_line(who, "else"))
		"bye":
			step = "bye"
			_bye = 1.1
			_reply(minds.talk_line(who, "bye_cold" if rel.level(npc) < 2 else "bye"))
	if visible and who and who.said != _line: # (it came another way: a gift, the thanks, the rumour)
		_hear()


## Lucan plays one of his songs: its two lines, and what it leaves in the hunter's ears.
func _hear_song(id: StringName) -> void:
	_told["%s song" % who.data.id] = town.relations.day()
	step = ""
	if who is Bard:
		(who as Bard).perform(id)
	_player.hear_song(id, Songs.SECONDS)
	town.relations.happen(who.data.id, &"company")
	_reply(" ".join(Songs.all()[String(id)]["words"]))


## The talk makes way for the figurines.
func _open_box(how: StringName) -> void:
	var man := who
	close()
	FigurineTradeScreen.of(get_tree()).open_for(man, how)


func give(slot: int) -> void:
	step = ""
	var before := who.said
	if town.gift_to(_player, who.person, slot):
		_player.play_sound(&"pluck")
	if who.said != before:
		_hear()
	else:
		_reply(town.minds.talk_line(who, "else"))


# ---------------------------------------------------------------- every frame

## It is laid out for 640 x 360: on a larger view the two and the choices stay round the middle.
func _spare() -> Vector2:
	return ((size - SettingsMenu.SCREEN) / 2.0).floor().max(Vector2.ZERO)


func _list_x() -> float:
	return LIST_AT.x + _spare().x


func _process(delta: float) -> void:
	if _player:
		var shift := Vector2.ZERO
		var partner := _partner() if visible else null
		if partner:
			var pair := (_player.body_position() + partner.global_position) / 2.0 - Vector2(0, 12)
			shift = pair - _player.drawn_position() + (size / 2.0 - PAIR_AT - _spare()) / CameraZoom.now
		_player.view_shift = _player.view_shift.lerp(shift, 1.0 - exp(-5.0 * delta))
		if not visible and _player.view_shift.length() < 0.6:
			_player.view_shift = Vector2.ZERO
	if not visible:
		return
	if _partner() == null or _player.is_knocked_out() or _player.global_position.distance_to(_partner().global_position) > 80.0:
		close()
		return
	_in = minf(_in + delta * 3.5, 1.0)
	_letters += delta * SPEED * _pace
	_go_on(delta)
	queue_redraw()


## Whom he talks with, null when he is gone.
func _partner() -> Player:
	return who.knight if who and is_instance_valid(who) else null


func _go_on(delta: float) -> void:
	if who.said != _line:
		_hear()
	if Coop.guest(): # the host keeps him from walking off
		_again -= delta
		if _again <= 0.0:
			_again = 6.0
			Coop.ask(&"talk", [who.data.id])
	if step == "shop" and not town.is_shopping():
		step = ""
		_reply(town.minds.talk_line(who, "else"))
	if step in ["bye", "table"] and not is_speaking():
		_bye -= delta
		if _bye <= 0.0 and _after.is_valid(): # (he has agreed to a game)
			var then := _after
			var man := who
			_after = Callable()
			close()
			then.call(man)
			return
		if _bye <= 0.0:
			close()


func _input(event: InputEvent) -> void:
	if not visible or not event.is_pressed() or event is InputEventMouse:
		return
	if step == "shop" and town.is_shopping(): # the market screen hears them
		return
	get_viewport().set_input_as_handled() # nothing behind hears the keys
	var esc := event.is_action_pressed(&"pause")
	var say := event.is_action_pressed(&"interact") or event.is_action_pressed(&"ui_accept")
	if is_speaking() and (say or esc):
		_letters = _line.length()
		return
	if step == "bye":
		if say or esc:
			close()
		return
	if esc:
		choose("back" if step in ["give", "song"] else ("no" if step != "" else "bye"))
	elif say:
		_take(_at)
	elif event.is_action_pressed(&"move_down", true) or event.is_action_pressed(&"ui_down", true):
		_at = posmod(_at + 1, maxi(_count(), 1))
	elif event.is_action_pressed(&"move_up", true) or event.is_action_pressed(&"ui_up", true):
		_at = posmod(_at - 1, maxi(_count(), 1))
	elif step == "give" and (event.is_action_pressed(&"move_right", true) or event.is_action_pressed(&"move_left", true)):
		_at = posmod(_at + (1 if event.is_action_pressed(&"move_right", true) else -1), maxi(_count(), 1))
	else:
		for i in mini(_list.size(), 9):
			if step != "give" and event.is_action_pressed(StringName("hotbar_%d" % (i + 1))):
				_take(i)


func _count() -> int:
	return _slots.size() + 1 if step == "give" else _list.size()


func _take(i: int) -> void:
	if step == "give" and i < _slots.size():
		give(_slots[i])
		return
	var c := i - _slots.size() if step == "give" else i
	if c >= 0 and c < _list.size() and not _list[c]["off"]:
		choose(_list[c]["id"])


func _gui_input(event: InputEvent) -> void:
	accept_event()
	var motion := event as InputEventMouseMotion
	if motion and not is_speaking():
		var over := _under(motion.position)
		_at = over if over >= 0 else _at
	var mb := event as InputEventMouseButton
	if mb == null or not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	if step == "shop":
		town.close_shop()
	elif is_speaking():
		_letters = _line.length()
	elif step == "bye":
		close()
	elif _under(mb.position) >= 0:
		_take(_under(mb.position))


func _under(at: Vector2) -> int:
	for i in _count():
		if rect_of(i).has_point(at):
			return i
	return -1


## Where a choice (or a thing of the bag) stands.
func rect_of(i: int) -> Rect2:
	if step == "give":
		var from := Vector2(_list_x(), 96 + _spare().y)
		if i < _slots.size():
			return Rect2(from + Vector2(i % COLUMNS, i / COLUMNS) * CELL, Vector2(CELL - 1, CELL - 1))
		return Rect2(from + Vector2(0, ceilf(_slots.size() / float(COLUMNS)) * CELL + 6.0), Vector2(200, ROW))
	return Rect2(Vector2(_list_x(), 252.0 + _spare().y - _list.size() * ROW + i * ROW), Vector2(size.x - _list_x(), ROW))


# ---------------------------------------------------------------- drawing

func _draw() -> void:
	if _partner() == null:
		return
	var a := smoothstep(0.0, 1.0, _in)
	# dark above, below and behind the choices, clear where the two stand
	_shade(Rect2(0, size.y - 128, size.x, 128), Color(0, 0, 0, 0), Color(0, 0, 0, 0.88 * a), true)
	if step != "shop" and step != "bye":
		_shade(Rect2(_list_x() - 90, 0, size.x - _list_x() + 90, size.y), Color(0, 0, 0, 0), Color(0, 0, 0, 0.62 * a), false)
	draw_rect(Rect2(0, 0, size.x, 22 * a), Color.BLACK)
	draw_rect(Rect2(0, size.y - 18 * a, size.x, 18 * a), Color.BLACK)
	if step == "shop":
		return
	_draw_words(a)
	if is_speaking() or step == "bye" or _in < 1.0:
		return
	if step == "give":
		_draw_bag()
	for i in _list.size():
		var n := i + _slots.size() if step == "give" else i
		_draw_choice(_list[i], rect_of(n), n == _at)


func _draw_words(a: float) -> void:
	var name_ := _name_of()
	var w := FONT.get_string_size(name_, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	var y := size.y - 78.0
	var mid := size.x / 2.0
	_write(name_, Vector2(mid - w / 2.0, y), 14, Color(_ink(), a))
	# hearts by his name: what he thinks of the player
	var liking := town.relations.score(who.data.id) if who else 0.0
	for i in 5 if who else 0:
		var full := absf(liking) / 20.0 - i > 0.45
		PeoplePage.draw_sign(self, "heart", Vector2(mid + w / 2.0 + 8 + i * 9, y - 8), a if full and liking > 0.0 else 0.16 * a)
	if who and who.data.portrait: # his face, on a little picture; it moves while he talks
		var r := Rect2(26, size.y - 88.0 + (1.0 - a) * 20.0, 50, 50)
		ConquestScreen.brass(self, r)
		draw_rect(r.grow(-3), Color("4a4a38"))
		draw_rect(Rect2(r.position + Vector2(3, 3), Vector2(44, 18)), Color("5c5c44"))
		var up := 1.0 if is_speaking() and fmod(_letters, 9.0) < 4.0 else 0.0
		draw_texture_rect_region(who.data.portrait, Rect2(r.position + Vector2(3, 3 + up), Vector2(44, 44 - up)), Rect2(0, 0, 44, 44 - up), Color(1, 1, 1, a))
	var left := int(_letters)
	for i in mini(_folded.size(), 3):
		var part := _folded[i]
		var x := mid - FONT.get_string_size(part, HORIZONTAL_ALIGNMENT_LEFT, -1, WORDS).x / 2.0
		_write(part.left(maxi(left, 0)), Vector2(x, y + 20.0 + i * 18.0), WORDS, Color(1.0, 0.97, 0.9, a))
		left -= part.length() + 1


func _name_of() -> String:
	return who.data.display_name


func _ink() -> Color:
	return GOLD


func _draw_choice(c: Dictionary, r: Rect2, on: bool) -> void:
	var ink: Color = GREY if c["off"] else (Color("fff3cf") if on else (GOLD if c["main"] else PALE))
	if on:
		_shade(Rect2(r.position + Vector2(-8, 1), Vector2(r.size.x + 8, r.size.y - 2)), Color(0.75, 0.52, 0.16, 0.5), Color(0.75, 0.52, 0.16, 0.0), false)
		draw_colored_polygon(PackedVector2Array([r.position + Vector2(-16, 6), r.position + Vector2(-10, 10.5), r.position + Vector2(-16, 15)]), GOLD)
	if c["picture"] is ItemData:
		draw_texture_rect((c["picture"] as ItemData).icon, Rect2(r.position + Vector2(-1, 2), Vector2(16, 16)), false, Color(1, 1, 1, 0.5 if c["off"] else 1.0))
	else:
		PeoplePage.draw_sign(self, c["picture"], r.position + Vector2(3, 6))
	_write(c["text"], r.position + Vector2(20, 15), SAY, ink)


## A word about what he likes, over the bag.
func _draw_hint() -> void:
	var rows := PeoplePage.fold(town.relations.profile(who.data.id).wants, size.x - _list_x() - 42.0)
	draw_rect(Rect2(_list_x() - 6, 25, size.x - _list_x(), rows.size() * 13 + 8), Color(0.05, 0.04, 0.03, 0.78))
	PeoplePage.draw_sign(self, "gift", Vector2(_list_x(), 31))
	for i in rows.size():
		draw_string(FONT, Vector2(_list_x() + 12, 38 + i * 13), rows[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, PALE)


func _draw_bag() -> void:
	_draw_hint()
	for i in _slots.size():
		var r := rect_of(i)
		var s := _player.inventory.slots[_slots[i]]
		draw_rect(r, Color("2a221a") if i == _at else Color(0.06, 0.05, 0.04, 0.85))
		draw_rect(r, GOLD if i == _at else Color("4a3f30"), false, 1.0)
		if s.is_empty():
			continue
		draw_texture_rect(s.item.icon, Rect2(r.position + Vector2(3, 3), Vector2(18, 18)), false)
		if i == _at:
			_write(s.item.display_name, Vector2(_list_x(), 88 + _spare().y), SAY, GOLD)


func _write(t: String, at: Vector2, tall: int, c: Color) -> void:
	draw_string_outline(FONT, at.round(), t, HORIZONTAL_ALIGNMENT_LEFT, -1, tall, 4, Color(0, 0, 0, 0.75 * c.a))
	draw_string(FONT, at.round(), t, HORIZONTAL_ALIGNMENT_LEFT, -1, tall, c)


func _shade(r: Rect2, from: Color, to: Color, down: bool) -> void:
	draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
		PackedColorArray([from, from, to, to] if down else [from, to, to, from]))
