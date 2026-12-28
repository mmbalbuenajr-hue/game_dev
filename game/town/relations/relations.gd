class_name Relations
extends Node
## How the townsfolk feel about each player (docs/relationships.md; group relations; child of Settlement). Every player has
## a book of his own (`books`: player key -> {"folk": npc id -> card, "repute", ...}), so in co-op nobody shares a
## friendship. Everything goes through `happen(npc, event, facts, player)`: the rules (RelationshipRules) say what it is
## worth and how often it counts, the profile (RelationshipProfile) and his traits bend it. The host keeps the books;
## a guest asks (`Coop.ask(&"relate", ..)`) and is shown his own.
## Apart from this: `Person.happy` (how he is), `Person.morale` (his will to work and bear hard times), `repute()` (what
## the town as a whole thinks of a player), `Person.bonds` (what they think of each other, TownMinds).

signal changed(npc: StringName)
signal level_changed(npc: StringName, was: int, now: int)
## He warms (or cools) to the player at this PC by so much at once.
signal felt(npc: StringName, points: float)
signal learned(npc: StringName, what: String)

const FOLDER := "res://data/town/relations/"
const ME := "me" ## the player at this PC (in a guest's game: his copy of his own book)
const PROTECT_NEAR := 12.0 * 16.0
const COMPANY_NEAR := 5.5 * 16.0
const COMPANY_TIME := 30.0

var town: Settlement
var rules: RelationshipRules
var profiles: Dictionary = {}
var books: Dictionary = {}
var _with: Dictionary = {} # "player npc" -> s spent together today
var _look: float = 0.0
var _dirty: bool = false
var _tell_left: float = 0.0
var _housed: Dictionary = {}
var _slain: Dictionary = {}


func _ready() -> void:
	name = "Relations"
	add_to_group(&"relations")
	rules = load(FOLDER + "rules.tres") as RelationshipRules
	for file in ResourceLoader.list_directory(FOLDER):
		var p := load(FOLDER + file) as RelationshipProfile if file.ends_with(".tres") else null
		if p:
			profiles[p.npc_id] = p


static func of(tree: SceneTree) -> Relations:
	return tree.get_first_node_in_group(&"relations") as Relations


func profile(npc: StringName) -> RelationshipProfile:
	if not profiles.has(npc): # one nobody has written yet: a plain neighbour
		var p := RelationshipProfile.new()
		p.npc_id = npc
		profiles[npc] = p
	return profiles[npc]


func day() -> int:
	return int(get_node(^"/root/GameClock").get(&"day"))


# ---------------------------------------------------------------- the books

func book(player: String = ME) -> Dictionary:
	if not books.has(player):
		books[player] = {"folk": {}, "repute": 0.0, "given": 0.0, "best": 0.0, "lent": {}}
	return books[player]


## What there is between one of them and a player.
func card(npc: StringName, player: String = ME) -> Dictionary:
	var folk: Dictionary = book(player)["folk"]
	if not folk.has(npc):
		folk[npc] = {"score": float(profile(npc).starts_at), "used": {}, "day": 0, "last": {}, "gifts": [], "traits": [], "tastes": [], "knows": [], "stories": 0,
			"log": [], "promise": {}, "quest": 0, "on_quest": false, "had": [], "missed": 0}
	return folk[npc]


func score(npc: StringName, player: String = ME) -> float:
	return float(card(npc, player)["score"])


func level(npc: StringName, player: String = ME) -> int:
	return rules.level_of(score(npc, player))


func level_id(npc: StringName, player: String = ME) -> StringName:
	return rules.levels[level(npc, player)][1]


func level_name(npc: StringName, player: String = ME) -> String:
	return rules.levels[level(npc, player)][2]


## What the town as a whole thinks of a player, -100 .. 100.
func repute(player: String = ME) -> float:
	return float(book(player)["repute"])


## Whose book a knight's deeds go into.
static func key_of(who: Player) -> String:
	if who == null or who.remote_peer == 0 or Coop.me == null or not Coop.me.roster.has(who.remote_peer):
		return ME
	return String(Coop.me.roster[who.remote_peer]["id"])


# ---------------------------------------------------------------- things happen

## Something between a player and one of them. Returns what it changed (0 when it didn't count).
func happen(npc: StringName, event: StringName, facts: Dictionary = {}, player: String = ME) -> float:
	if Coop.guest():
		if player == ME:
			Coop.ask(&"relate", [npc, event, facts])
		return 0.0
	if not rules.events.has(event):
		return 0.0
	var c := card(npc, player)
	var rule: Dictionary = rules.events[event]
	_new_day(c)
	var used := int((c["used"] as Dictionary).get(event, 0))
	if int(rule.get("per_day", 0)) > 0 and used >= int(rule["per_day"]):
		return 0.0
	var now := _now()
	if rule.has("cooldown") and now - float((c["last"] as Dictionary).get(event, -999999.0)) < float(rule["cooldown"]):
		return 0.0
	c["used"][event] = used + 1
	c["last"][event] = now
	var points := worth(npc, event, facts, player)
	_move(npc, points, player)
	if rule.has("repute"):
		var b := book(player)
		b["repute"] = clampf(float(b["repute"]) + points * float(rule["repute"]), -100.0, 100.0)
	_note(c, event, points, facts)
	return points


## What an event is worth to him: the rule, his traits, his pace, the season.
func worth(npc: StringName, event: StringName, facts: Dictionary = {}, player: String = ME) -> float:
	var rule: Dictionary = rules.events[event]
	var p := profile(npc)
	var points := float(rule["points"]) * float(facts.get("times", 1.0)) + float(facts.get("extra", 0.0))
	for t in p.traits:
		points *= float((rules.traits.get(t, {}) as Dictionary).get("scale", {}).get(rule.get("like", event), 1.0))
	if points > 0.0:
		points *= p.pace
		if rule.get("help", false) and town.season() in [&"winter", &"long_dusk"]:
			points *= rules.hard_times
		points *= 1.0 + repute(player) / 500.0 # (a good name opens doors a little)
	return points


func _move(npc: StringName, points: float, player: String) -> void:
	var c := card(npc, player)
	var was := rules.level_of(c["score"])
	c["score"] = clampf(float(c["score"]) + points, -100.0, 100.0)
	var now := rules.level_of(c["score"])
	_changed(npc)
	if player == ME and points != 0.0:
		felt.emit(npc, points)
	if now != was and player == ME:
		level_changed.emit(npc, was, now)
	if now != was:
		_note(c, &"level", 0.0, {"level": now})


func _note(c: Dictionary, event: StringName, points: float, facts: Dictionary) -> void:
	var log_: Array = c["log"]
	if event != &"level" and not log_.is_empty() and log_[0]["what"] == event and int(log_[0]["day"]) == day() and log_[0].get("item", &"") == facts.get("item", &""):
		log_[0]["points"] = float(log_[0]["points"]) + points
		return
	log_.push_front({"what": event, "day": day(), "points": points, "item": facts.get("item", &""), "level": facts.get("level", -1)})
	if log_.size() > rules.log_size:
		log_.pop_back()


func _new_day(c: Dictionary) -> void:
	if int(c["day"]) != day():
		c["day"] = day()
		c["used"] = {}


func _now() -> float:
	return day() * GameClock.DAY_SECONDS + float(get_node(^"/root/GameClock").get(&"elapsed"))


func _changed(npc: StringName) -> void:
	_dirty = true
	changed.emit(npc)


## To everybody at once (what is done for the whole town).
func happen_to_all(event: StringName, facts: Dictionary = {}, player: String = ME) -> void:
	if Coop.guest():
		Coop.ask(&"relate", [&"", event, facts])
		return
	for npc: StringName in town.folk:
		happen(npc, event, facts, player)


# ---------------------------------------------------------------- gifts

## "" when he would take it, else why he won't: "day", "week" or "hostile".
func refuses(npc: StringName, player: String = ME) -> String:
	if level_id(npc, player) == &"hostile":
		return "hostile"
	var days: Array = card(npc, player)["gifts"]
	if days.filter(func(g: Array) -> bool: return int(g[0]) == day()).size() >= rules.gifts_per_day:
		return "day"
	if days.filter(func(g: Array) -> bool: return day() - int(g[0]) < 7).size() >= rules.gifts_per_week:
		return "week"
	return ""


## A gift: how he takes it ("loved" .. "hated").
func gift(npc: StringName, id: StringName, player: String = ME, hungry: bool = false) -> String:
	var taste := profile(npc).taste(id)
	var c := card(npc, player)
	var before: int = (c["gifts"] as Array).filter(func(g: Array) -> bool: return StringName(g[1]) == id and day() - int(g[0]) < rules.gift_repeat_days).size()
	c["gifts"].push_front([day(), id])
	(c["gifts"] as Array).resize(mini((c["gifts"] as Array).size(), 12))
	var times := 1.0 if taste in ["disliked", "hated"] else 1.0 / pow(2.0, before)
	happen(npc, StringName("gift_" + taste), {"item": id, "times": times}, player)
	if hungry and Settlement._is_food(id) and taste != "hated":
		happen(npc, &"relief", {"item": id}, player)
	if taste != "neutral":
		learn(npc, "taste:%s" % id, player)
	return taste


# ---------------------------------------------------------------- getting to know him

## "trait:<id>", "taste:<item>", "hobby", "fear" or "food". True when it was news.
func learn(npc: StringName, what: String, player: String = ME) -> bool:
	var c := card(npc, player)
	var into := "traits" if what.begins_with("trait:") else ("tastes" if what.begins_with("taste:") else "knows")
	var it := StringName(what.get_slice(":", 1)) if ":" in what else StringName(what)
	if it in c[into]:
		return false
	if Coop.guest() and player == ME:
		Coop.ask(&"learnt", [npc, what])
	(c[into] as Array).append(it)
	if player == ME:
		learned.emit(npc, what)
	_changed(npc)
	return true


## Something of him the player doesn't know yet, "" when he knows it all. How much he lets slip grows with the level.
func secret(npc: StringName, player: String = ME) -> String:
	var p := profile(npc)
	var c := card(npc, player)
	var at := level(npc, player)
	if at < 2:
		return ""
	var all: Array[String] = []
	for i in p.traits.size():
		if at >= 2 + i and not p.traits[i] in c["traits"]:
			all.append("trait:%s" % p.traits[i])
	for list: Array in [[p.liked, 2], [p.disliked, 2], [p.hated, 3], [p.loved, 4]]:
		for id: StringName in list[0]:
			if at >= int(list[1]) and not id in c["tastes"]:
				all.append("taste:%s" % id)
	for row: Array in [["hobby", 3], ["food", 3], ["fear", 5]]:
		if at >= int(row[1]) and not StringName(row[0]) in c["knows"]:
			all.append(row[0])
	return all[randi() % all.size()] if not all.is_empty() else ""


## The next story of his life he would tell now, -1 if none.
func story(npc: StringName, player: String = ME) -> int:
	var next := int(card(npc, player)["stories"])
	return next if next < profile(npc).stories.size() and level(npc, player) >= 3 + next else -1


func story_told(npc: StringName, player: String = ME) -> void:
	if Coop.guest() and player == ME:
		Coop.ask(&"learnt", [npc, "story"])
	card(npc, player)["stories"] = int(card(npc, player)["stories"]) + 1
	_changed(npc)


# ---------------------------------------------------------------- promises and quests

## The player gives his word to bring what he asked for (TownMinds' wish).
func promise(npc: StringName, player: String = ME) -> void:
	var p: Settlement.Person = town.folk[npc]
	if p.wish.is_empty():
		return
	if Coop.guest() and player == ME:
		Coop.ask(&"promise", [npc])
	card(npc, player)["promise"] = {"item": p.wish["item"], "n": p.wish["n"], "until": day() + rules.promise_days}
	p.wish["until"] = maxi(int(p.wish["until"]), day() + rules.promise_days)
	_changed(npc)


func has_promised(npc: StringName, player: String = ME) -> bool:
	return not (card(npc, player)["promise"] as Dictionary).is_empty()


## Somebody brought it: whoever had promised it is free of his word.
func wish_granted(npc: StringName, item: StringName, player: String) -> void:
	for key: String in books:
		card(npc, key)["promise"] = {}
	happen(npc, &"request", {"item": item}, player)


## The favour he would ask of this player now, {} if none.
func quest(npc: StringName, player: String = ME) -> Dictionary:
	var c := card(npc, player)
	var all := profile(npc).quests
	var i := int(c["quest"])
	if i >= all.size() or (not c["on_quest"] and score(npc, player) < float(all[i]["at"])):
		return {}
	return all[i]


func take_quest(npc: StringName, player: String = ME) -> void:
	if Coop.guest() and player == ME:
		Coop.ask(&"quest", [npc, false])
	if not quest(npc, player).is_empty():
		card(npc, player)["on_quest"] = true
		_changed(npc)


## He brings it: the things go, the thanks come. True when he had them (and room for the reward).
func finish_quest(npc: StringName, who: Player) -> bool:
	var q := quest(npc)
	if q.is_empty() or not card(npc)["on_quest"]:
		return false
	var it := Settlement.item(q["item"])
	if who.inventory.count_of(it) < int(q["n"]):
		return false
	who.inventory.take(it, int(q["n"]))
	var reward := Settlement.item(StringName(String(q.get("reward", ""))))
	if reward and who.inventory.add(reward, int(q.get("reward_n", 1))) > 0:
		who.inventory.add(it, int(q["n"])) # no room: another time
		return false
	if Coop.guest():
		Coop.ask(&"quest", [npc, true])
	quest_done(npc)
	return true


func quest_done(npc: StringName, player: String = ME) -> void:
	var q := quest(npc, player)
	var c := card(npc, player)
	if q.is_empty() or not c["on_quest"]:
		return
	c["on_quest"] = false
	c["quest"] = int(c["quest"]) + 1
	if not Coop.guest():
		var p: Settlement.Person = town.folk[npc]
		p.give(q["item"], int(q["n"]))
		p.happy = minf(p.happy + 12.0, 100.0)
		happen(npc, &"quest", {"item": q["item"], "extra": float(q.get("points", 0))}, player)
	_changed(npc)


# ---------------------------------------------------------------- what a friendship brings

## The benefits of this kind the player has with him now.
func has_benefits(npc: StringName, kind: String, player: String = ME) -> Array[Dictionary]:
	return profile(npc).benefits.filter(func(b: Dictionary) -> bool: return b["kind"] == kind and score(npc, player) >= float(b["at"]))


## What his wares cost this player: less for a friend, more for one he can't abide.
func price_share(npc: StringName, player: String = ME) -> float:
	var off := 0.0
	for b in has_benefits(npc, "discount", player):
		off = maxf(off, float(b["share"]))
	return 1.0 - off if off > 0.0 else {&"hostile": 1.5, &"disliked": 1.2}.get(level_id(npc, player), 1.0)


## May this recipe be made? Those a friend teaches (Recipe.taught_by) wait for the friendship.
func knows_recipe(r: Recipe, player: String = ME) -> bool:
	return r.taught_by == &"" or r.id in card(r.taught_by, player)["had"]


## Once only: a benefit he has now been given ("rare", "recipe").
func had(npc: StringName, what: StringName, player: String = ME) -> bool:
	return what in card(npc, player)["had"]


func give_once(npc: StringName, what: StringName, player: String = ME) -> void:
	if Coop.guest() and player == ME:
		Coop.ask(&"learnt", [npc, "had:%s" % what])
	if not had(npc, what, player):
		card(npc, player)["had"].append(what)
		_changed(npc)


# ---------------------------------------------------------------- what the town sees

func _process(delta: float) -> void:
	if Coop.guest():
		return
	_tell_left -= delta
	if _dirty and _tell_left <= 0.0:
		_dirty = false
		_tell_left = 0.8
		Coop.tell(&"relations", [books])
	_look -= delta
	if _look <= 0.0:
		_look = 1.0
		_watch()


## Who spends his evening, or the common work, by whom; whose house has been put right; who was saved from a beast.
func _watch() -> void:
	for node in get_tree().get_nodes_in_group(&"monster"):
		var m := node as Monster
		if m and not _slain.has(m.get_instance_id()):
			_slain[m.get_instance_id()] = true
			m.died.connect(_on_died)
	if not Settlement.at_work:
		return
	for who in Coop.players(get_tree()):
		if who.is_knocked_out() or who.is_flying():
			continue
		for m in town.men():
			if not m.role in [&"feast", &"tavern", &"social", &"together", &"meal"] or m.doing == Townsman.Do.WALK or m.knight.position.distance_to(who.global_position) > COMPANY_NEAR:
				continue
			if town.home.is_indoor(Home.tile_at(who.global_position)) != town.home.is_indoor(Home.tile_at(m.knight.position)):
				continue
			var k := "%s %s" % [key_of(who), m.data.id]
			_with[k] = float(_with.get(k, 0.0)) + 1.0
			if is_equal_approx(_with[k], COMPANY_TIME):
				happen(m.data.id, &"feast" if m.role == &"feast" else &"company", {}, key_of(who))


## A beast falls near one of them: whoever killed it (the nearest hunter) has protected him.
func _on_died(m: Monster) -> void:
	_slain.erase(m.get_instance_id())
	if Coop.guest():
		return
	var by: Player = null
	for who in Coop.players(get_tree()):
		if who.global_position.distance_to(m.global_position) < 260.0 and (by == null or who.global_position.distance_to(m.global_position) < by.global_position.distance_to(m.global_position)):
			by = who
	if by == null:
		return
	for one in town.men():
		if one.knight.position.distance_to(m.global_position) < PROTECT_NEAR:
			happen(one.data.id, &"protect", {}, key_of(by))
	happen_to_all(&"great_hunt" if m.data.is_boss else &"hunt", {}, key_of(by))


## After every look at the houses (Settlement.survey): a roof put right is a kindness of every hunter there.
func housing_seen() -> void:
	for npc: StringName in town.folk:
		var good := bool((town.folk[npc] as Settlement.Person).needs[&"shelter"])
		if good and _housed.get(npc, true) == false:
			for who in Coop.players(get_tree()):
				happen(npc, &"housing", {}, key_of(who))
		_housed[npc] = good


func dawn() -> void:
	_with.clear()
	for player: String in books:
		var b := book(player)
		b["repute"] = move_toward(float(b["repute"]), 0.0, 0.25)
		for npc: StringName in town.folk:
			var c := card(npc, player)
			var word: Dictionary = c["promise"]
			if not word.is_empty() and day() > int(word["until"]):
				c["promise"] = {}
				happen(npc, &"broken_promise", {"item": word["item"]}, player)
			if int(c["missed"]) > 0: # he has found out what is gone
				var n := int(c["missed"])
				c["missed"] = 0
				happen(npc, &"theft", {"extra": -float(n)}, player)


# ---------------------------------------------------------------- his things, and the town's

## Whose is a chest? The one who lives there, &"town" for the common stores, &"" for the hunters' own.
func owner_of(piece: Vector3i) -> StringName:
	if town.home == null or not town.home.pieces.has(piece):
		return &""
	var use: StringName = (town.home.pieces[piece]["data"] as Furnishing).use
	if use in [&"granary", &"stockpile"]:
		return &"town"
	var house := TownPlan.building_at(Vector2i(piece.x, piece.y))
	for npc: StringName in town.folk:
		if house != &"" and (town.folk[npc] as Settlement.Person).data.home == house:
			return npc
	return &""


## The player at this PC moved things: `n` > 0 into the chest, < 0 out of it.
func moved(piece: Vector3i, item: ItemData, n: int) -> void:
	var whose := owner_of(piece)
	if whose == &"" or n == 0:
		return
	var b := book()
	if whose == &"town": # what he adds to the stores, over all he ever took out
		b["given"] = float(b["given"]) + float(Settlement.price(item.id) * n)
		while float(b["given"]) >= float(b["best"]) + 20.0:
			b["best"] = float(b["best"]) + 20.0
			happen_to_all(&"supply")
		return
	var lent: Dictionary = b["lent"]
	var k := "%s %s" % [piece, item.id]
	if n > 0:
		lent[k] = int(lent.get(k, 0)) + n
		return
	var own := mini(int(lent.get(k, 0)), -n) # (what he had put there himself he may take)
	lent[k] = int(lent.get(k, 0)) - own
	var stolen := -n - own
	if stolen > 0:
		var cost := clampf(Settlement.price(item.id) * stolen / 5.0, 0.0, 15.0)
		if _seen_at(piece):
			happen(whose, &"theft", {"item": item.id, "extra": -cost})
			var man := town.man(whose)
			if man:
				town.minds.caught(man)
		elif Coop.guest():
			Coop.ask(&"stole", [whose, ceili(cost)])
		else:
			card(whose)["missed"] = int(card(whose)["missed"]) + maxi(ceili(cost), 1)


## Is anybody in that room, awake?
func _seen_at(piece: Vector3i) -> bool:
	var at := Vector2(piece.x, piece.y) * 16.0
	return town.men().any(func(m: Townsman) -> bool:
		return m.doing != Townsman.Do.LIE and m.knight.position.distance_to(at) < 9.0 * 16.0 and TownPlan.building_at(Home.tile_at(m.knight.position)) == TownPlan.building_at(Vector2i(piece.x, piece.y)))


# ---------------------------------------------------------------- co-op and saving

func take_books(all: Dictionary) -> void:
	var mine: Dictionary = all.get(Coop.me.my_id, {}) if Coop.me else {}
	var was := {}
	var felt_was := {}
	for npc: StringName in town.folk:
		was[npc] = level(npc)
		felt_was[npc] = score(npc)
	if not mine.is_empty():
		books = {ME: mine}
	for npc: StringName in town.folk:
		if absf(score(npc) - float(felt_was[npc])) > 0.4:
			felt.emit(npc, score(npc) - float(felt_was[npc]))
		if level(npc) != int(was[npc]):
			level_changed.emit(npc, was[npc], level(npc))
	changed.emit(&"")


func save_state() -> Dictionary:
	return {"books": books.duplicate(true)}


func load_state(state: Dictionary) -> void:
	var all: Dictionary = (state.get("books", {}) as Dictionary).duplicate(true)
	if Coop.guest():
		all = {ME: all.get(Coop.me.my_id, {})} if all.has(Coop.me.my_id) else {}
	books = all
	for player: String in books: # (cards from before something was added to them)
		var folk: Dictionary = books[player]["folk"]
		for npc: StringName in folk.keys():
			var old: Dictionary = folk[npc]
			folk.erase(npc)
			card(npc, player).merge(old, true)
	_housed.clear()
	changed.emit(&"")
