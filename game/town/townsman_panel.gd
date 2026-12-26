class_name TownsmanPanel
extends StationPanel
## F at one of the townsfolk (docs/town.md): how he is, which of his needs are met, and what he sells: a click buys
## one, a right click five. In the tavern of an evening a mug stands below: click it, and for that drink he tells what
## he has heard (Rumours). The hearts are what he thinks of the hunter, the bar what he saves for; the mouth: he says
## something more. What he asks lies in slots below his wares: his `wish` (TownMinds) and, for a friend, a
## favour (Relations): a click gives your word, or hands it over when you have it all. A click on the hearts opens the menu's page of the folk.
## Anything dragged onto the panel from the hotbar or the bag is a gift. At the merchant's his own bag lies below: a click sells one, a right click the stack, as
## long as the merchant's gold and room last. Made by Settlement; closes with Esc, F or walking away.

const COLUMNS := 10
const STEP := SLOT + GAP
const ROW := 33.0 ## a row of wares with its prices
const HAND := preload("res://assets/fonts/grenze_gotisch.woff2") ## for what is his own: his dream, his wish
const UI := "res://assets/art/ui/town/"

var town: Settlement
var who: Townsman
var _coin: Texture2D
var _marks: Dictionary = {}
var _short: float = 0.0 ## he can't pay: the purse blinks


func _ready() -> void:
	super()
	add_to_group(&"townsman_panel")
	leave_distance = 58.0
	_coin = load("res://assets/art/items/coin.png")
	for need in Settlement.NEEDS:
		_marks[need] = load(UI + "need_%s.png" % need)
	for face: String in ["happy", "fair", "sad"]:
		_marks[face] = load(UI + "face_%s.png" % face)


func open_for(man: Townsman) -> void:
	if visible and who == man:
		close()
		return
	who = man
	title = "%s THE %s" % [man.data.display_name, man.data.trade.to_upper()]
	_shape()
	lift = 74.0
	open_at(man.knight)


func _merchant() -> bool:
	return who.data.id == &"jocelin"


func _wares() -> Array:
	var ids := who.person.wares.keys()
	ids.sort_custom(func(a: StringName, b: StringName) -> bool: return ItemGroups.before(Settlement.item(a), Settlement.item(b)))
	return ids


func _shape() -> void:
	var rows := clampi(ceili(_wares().size() / float(COLUMNS)), 1, 3)
	body = Vector2(COLUMNS * STEP + 18.0, 80.0 + rows * ROW + _favours().size() * (SLOT + 5.0) + (4 * STEP + 14.0 if _merchant() else 14.0) + (ROW - 5.0 if _drinks() else 0.0))


## Will he talk for a drink?
func _drinks() -> bool:
	return not _merchant() and town.rumours.can_ask(who)


## ["wish" or "quest"], those he has.
func _favours() -> Array[String]:
	var out: Array[String] = []
	if not who.person.wish.is_empty():
		out.append("wish")
	if not town.relations.quest(who.data.id).is_empty():
		out.append("quest")
	return out


func favour_rect(i: int) -> Rect2:
	var rows := clampi(ceili(_wares().size() / float(COLUMNS)), 1, 3)
	return Rect2(Vector2(12.0, TAB_H + 78.0 + rows * ROW + i * (SLOT + 5.0)), Vector2(SLOT, SLOT))


func hearts_rect() -> Rect2:
	return Rect2(10, TAB_H + 25.0, 52, 12)


## A click on what he asks: the hunter gives his word, or brings it.
func _favour(which: String) -> void:
	var rel := town.relations
	var npc := who.data.id
	if which == "wish":
		if town.minds.grant(who.person, _player):
			_player.play_sound(&"pluck")
		elif not rel.has_promised(npc):
			rel.promise(npc)
			town.minds._say_bond(who, "promise", {})
		else:
			_short = 0.6
		return
	var q := rel.quest(npc)
	if not rel.card(npc)["on_quest"]:
		rel.take_quest(npc)
		town.minds._say_bond(who, "promise", {})
	elif rel.finish_quest(npc, _player):
		_player.play_sound(&"pluck")
		who.said = q["thanks"]
		town.talk.show_words(who, who.said, "heart", 4.0)
	else:
		_short = 0.6


func talk_rect() -> Rect2:
	return Rect2(body.x - 28.0, TAB_H + 24.0, 18, 13)


func drink_rect() -> Rect2:
	return Rect2(Vector2(roundf((body.x - SLOT) / 2.0), TAB_H + body.y - SLOT - 8.0), Vector2(SLOT, SLOT))


func ware_rect(i: int) -> Rect2:
	return Rect2(Vector2(10.0 + (i % COLUMNS) * STEP, TAB_H + 76.0 + (i / COLUMNS) * ROW), Vector2(SLOT, SLOT))


## His own bag, the hotbar's ten at the bottom as on the screen.
func bag_rect(i: int) -> Rect2:
	var row := 3 if i < COLUMNS else i / COLUMNS - 1
	return Rect2(Vector2(10.0 + (i % COLUMNS) * STEP, TAB_H + body.y - 8.0 - (4 - row) * STEP), Vector2(SLOT, SLOT))


func _process(delta: float) -> void:
	_short = maxf(_short - delta, 0.0)
	if visible and who and who.doing == Townsman.Do.LIE:
		close()
		return
	if visible:
		_shape()
	super(delta)


func _clicked(at: Vector2, right: bool) -> void:
	if talk_rect().has_point(at):
		who.answer()
		return
	if hearts_rect().has_point(at):
		var menu := get_parent().find_children("*", "SettingsMenu", false, false)
		PeoplePage.selected = town.men().find(who)
		close()
		if not menu.is_empty():
			(menu[0] as SettingsMenu).open_at(PeoplePage)
		return
	var favours := _favours()
	for i in favours.size():
		if favour_rect(i).grow(2).has_point(at):
			_favour(favours[i])
			return
	if _drinks() and drink_rect().has_point(at):
		if town.rumours.ask(who, _player):
			_player.play_sound(&"potion_drink")
			close()
		else:
			_short = 0.6
		return
	var ids := _wares()
	for i in ids.size():
		if ware_rect(i).has_point(at):
			if town.sell_to(_player, who.person, ids[i], 5 if right else 1) == 0:
				_short = 0.6
			else:
				_player.play_sound(&"pluck")
			return
	if not _merchant():
		return
	for i in _player.inventory.slots.size():
		if bag_rect(i).has_point(at) and not _player.inventory.slots[i].is_empty():
			if town.buy_from(_player, who.person, i, 9999 if right else 1) > 0:
				_player.play_sound(&"pluck")
			else:
				_short = 0.6
			return


func _draw_body() -> void:
	if who == null:
		return
	var p := who.person
	var y := TAB_H + 8.0
	draw_texture(_marks["happy" if p.happy >= 65.0 else ("fair" if p.happy >= 40.0 else "sad")], Vector2(10, y))
	draw_rect(Rect2(24, y + 3, 50, 5), SHADOW)
	draw_rect(Rect2(25, y + 4, roundf(48.0 * p.happy / 100.0), 3), Color("8fbf6a") if p.happy >= 65.0 else (Color("d6b14a") if p.happy >= 40.0 else Color("d0644a")))
	draw_rect(Rect2(24, y + 9, 50, 3), SHADOW)
	draw_rect(Rect2(25, y + 10, roundf(48.0 * p.energy / 100.0), 1), Color("7fb0c8")) # his strength
	var over := ""
	var tip := _mouse
	for i in Settlement.NEEDS.size():
		var need := Settlement.NEEDS[i]
		var r := Rect2(84 + i * 15, y, 11, 11)
		draw_texture(_marks[need], r.position, Color.WHITE if p.needs[need] else Color(0.3, 0.27, 0.25, 0.75))
		if not p.needs[need]:
			draw_rect(Rect2(r.position + Vector2(8, 7), Vector2(4, 4)), Color("d0644a"))
		if r.grow(1).has_point(_mouse):
			over = Settlement.NEED_NAMES[need]
	_money(p.gold, Vector2(body.x - 10, y + 9), false)
	draw_rect(Rect2(10, y + 15, body.x - 20, 1), Color(0, 0, 0, 0.5))
	# what he thinks of the hunter, and what he saves for
	var liking := town.relations.score(who.data.id)
	for i in 5:
		_heart(Vector2(11 + i * 10, y + 21), clampf(absf(liking) / 20.0 - i, 0.0, 1.0), liking < 0.0)
	if hearts_rect().has_point(_mouse):
		over = town.relations.level_name(who.data.id).to_upper()
	var want := town.minds.dream(p)
	var line := "Saving for %s" % want[0] if not want.is_empty() else "He has all he wished for"
	draw_string(HAND, Vector2(68, y + 26), line, HORIZONTAL_ALIGNMENT_LEFT, body.x - 100, 12, TITLE)
	if not want.is_empty():
		draw_rect(Rect2(68, y + 29, body.x - 104, 3), SHADOW)
		draw_rect(Rect2(69, y + 30, roundf((body.x - 106) * clampf(float(p.gold) / float(want[1]), 0.0, 1.0)), 1), Color("e8b341"))
		if Rect2(68, y + 17, body.x - 104, 16).has_point(_mouse):
			over = "%d OF %d GOLD" % [mini(p.gold, int(want[1])), int(want[1])]
	_mouth(talk_rect())
	if talk_rect().has_point(_mouse):
		over = "TALK"
	var paper := Rect2(10, y + 36, body.x - 20, 28) # what he says (the panel hides the bubble over his head)
	draw_rect(paper, SHADOW)
	draw_rect(paper.grow(-1), SpeechBubble.PAPER)
	draw_rect(Rect2(paper.position + Vector2(1, paper.size.y - 2), Vector2(paper.size.x - 2, 1)), SpeechBubble.PAPER_SHADE)
	var said := SpeechBubble.fold(who.said, paper.size.x - 14.0)
	for i in mini(said.size(), 2):
		draw_string(HAND, Vector2(paper.position.x + 7, paper.position.y + (18.0 if said.size() == 1 else 12.0 + 11.0 * i)), said[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, SpeechBubble.TEXT)
	var ids := _wares()
	for i in COLUMNS * clampi(ceili(ids.size() / float(COLUMNS)), 1, 3):
		var r := ware_rect(i)
		draw_slot(r)
		if i >= ids.size():
			continue
		var it := Settlement.item(ids[i])
		var cost := town.price_for(p, ids[i])
		var can := _player.inventory.count_of(Settlement.item(Settlement.COIN)) >= cost
		draw_item(r, it, int(p.wares[ids[i]]))
		var t := str(cost)
		var w := _text_width(t)
		_text(t, Vector2(r.get_center().x - w / 2.0, r.end.y + 7), COUNT if can else Color("a05a48"))
		if r.has_point(_mouse):
			over = "%s   %d GOLD%s" % [it.display_name.to_upper(), cost, "   " + it.meal_text() if not it.meal.is_empty() else ""]
	var favours := _favours()
	for i in favours.size():
		var r := favour_rect(i)
		var quest := favours[i] == "quest"
		var ask: Dictionary = town.relations.quest(who.data.id) if quest else p.wish
		var given: bool = town.relations.card(who.data.id)["on_quest"] if quest else town.relations.has_promised(who.data.id)
		var it := Settlement.item(ask["item"])
		var have := _player.inventory.count_of(it)
		var enough := have >= int(ask["n"])
		draw_slot(r, enough)
		draw_item(r, it, int(ask["n"]), not enough)
		var says := SpeechBubble.fold(ask["words"] if quest and not given else "Bring me %s" % town.minds.fill("{goods}", ask), body.x - 80.0)
		for k in mini(says.size(), 2):
			draw_string(HAND, Vector2(r.end.x + 6, r.position.y + 8 + k * 11), says[k], HORIZONTAL_ALIGNMENT_LEFT, body.x - 60.0, 12, TITLE)
		if says.size() < 2:
			var reward := Settlement.item(StringName(String(ask["reward"]))) if quest else Settlement.item(Settlement.COIN)
			draw_texture_rect(reward.icon, Rect2(r.end.x + 5, r.position.y + 11, 12, 12), false)
			_text(str(int(ask["reward_n"]) if quest else int(ask["pay"])), Vector2(r.end.x + 20, r.position.y + 20), COUNT)
		if given:
			PeoplePage.draw_sign(self, "hand", Vector2(body.x - 22.0, r.position.y + 8))
		if r.has_point(_mouse):
			over = "HAND IT OVER" if enough and (given or not quest) else ("GIVE YOUR WORD" if not given else "%s   YOU HAVE %d OF %d" % [it.display_name.to_upper(), have, int(ask["n"])])
	if _drinks():
		var r := drink_rect()
		draw_slot(r, r.has_point(_mouse))
		draw_item(r, Settlement.item(&"ale"), 1)
		draw_rect(Rect2(r.end.x + 6, r.position.y + 4, 15, 11), Color("ece2c4")) # he talks
		draw_rect(Rect2(r.end.x + 8, r.position.y + 15, 3, 3), Color("ece2c4"))
		for k in 3:
			draw_rect(Rect2(r.end.x + 9 + k * 4, r.position.y + 9, 2, 2), SHADOW)
		_money(Rumours.COST, r.position + Vector2(-5, 16), false)
		if r.has_point(_mouse):
			over = "STAND HIM A DRINK, HEAR A RUMOUR"
	if _merchant():
		draw_rect(Rect2(10, bag_rect(COLUMNS).position.y - 5, body.x - 20, 1), Color(0, 0, 0, 0.5))
		for i in _player.inventory.slots.size():
			var r := bag_rect(i)
			var s := _player.inventory.slots[i]
			draw_slot(r)
			if s.is_empty():
				continue
			draw_item(r, s.item, s.count, s.item.id == Settlement.COIN)
			if r.has_point(_mouse) and s.item.id != Settlement.COIN:
				over = "%s   SELL FOR %d" % [s.item.display_name.to_upper(), town.offer(s.item.id)]
	_money(_player.inventory.count_of(Settlement.item(Settlement.COIN)), Vector2(size.x - 8, 9), true)
	if over != "":
		var w := _text_width(over)
		var at := Vector2(clampf(tip.x - w / 2.0, 4, size.x - w - 6), maxf(tip.y - 12.0, 12.0)).round()
		draw_rect(Rect2(at + Vector2(-3, -8), Vector2(w + 6, 11)), SHADOW)
		_text(over, at, TITLE)


func _can_drop_data(at: Vector2, data: Variant) -> bool:
	_mouse = at
	var stack := dragged_stack(data)
	return stack != null and who != null and stack.item.id != Settlement.COIN and stack.wear <= 0.0


## A gift.
func _drop_data(at: Vector2, data: Variant) -> void:
	if _merchant() and bag_rect(COLUMNS).position.y < at.y: # (over his own bag: he only changed his mind)
		return
	if town.gift_to(_player, who.person, int(data["inventory_slot"])):
		_player.play_sound(&"pluck")


func _heart(at: Vector2, full: float, black: bool = false) -> void:
	const HEART := [".##.##.", "#######", "#######", ".#####.", "..###..", "...#..."]
	for y in 6:
		for x in 7:
			if HEART[y][x] == "#":
				draw_rect(Rect2(at + Vector2(x, y + 1), Vector2.ONE), SHADOW)
				draw_rect(Rect2(at + Vector2(x, y), Vector2.ONE), (Color("7d6a8c") if black else Color("c8483a")) if x < roundi(full * 7.0) else Color("4a3a36"))


func _mouth(r: Rect2) -> void:
	var lit := r.has_point(_mouse)
	draw_rect(r, SHADOW)
	draw_rect(r.grow(-1), Color("f4e7c6") if lit else Color("cdbd97"))
	draw_rect(Rect2(r.position + Vector2(4, r.size.y - 1), Vector2(4, 3)), Color("cdbd97"))
	for k in 3:
		draw_rect(Rect2(r.position + Vector2(4 + k * 4, 6), Vector2(2, 2)), SHADOW)


## A purse, right-aligned at `at`: his, or (`mine`) the player's own on the panel's corner.
func _money(gold: int, at: Vector2, mine: bool) -> void:
	var t := str(gold)
	var w := _text_width(t)
	if mine:
		draw_rect(Rect2(at - Vector2(w + 20, 10), Vector2(w + 22, 13)), SHADOW)
	draw_texture(_coin, at - Vector2(w + 16, 10))
	_text(t, at - Vector2(w, 0), Color("ff7a5a") if mine and _short > 0.0 and fmod(_short, 0.2) > 0.1 else COUNT)


func _text_width(t: String) -> float:
	return FONT.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x


func _text(t: String, at: Vector2, c: Color) -> void:
	draw_string(FONT, at.round() + Vector2(0, 1), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, SHADOW)
	draw_string(FONT, at.round(), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, c)
