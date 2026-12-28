class_name TownMinds
extends Node
## What goes on in the townsfolk's heads (docs/town.md "Minds"; child of Settlement; only the host's decide). Each has
## friends and rivals (`bonds`), a memory of what befell him, a dream he puts coin by for, plans for his evening, a
## wish for the hunter; what he thinks of each hunter is Relations' business. When he takes a break from work he does what he needs most:
## he walks to whoever sells what his trade lacks and buys it, brings his wares to who can use them, eats, feeds a
## hungry friend, asks one to the tavern, looks in on one, or seeks out the hunter. What they say of it is in
## data/town/speech.json (written by tools/make_town_speech.py), filled in with what really happened: tales pass
## from mouth to mouth and reach the hunter too.

const FILE := "res://data/town/speech.json"
const FAR := 75.0 * 16.0 ## px he walks for a word with somebody
const KEEP := 10 ## things one remembers
const DAYS := 4 ## and for how long
const HUNTER_REST := [70.0, 130.0] ## s between two who seek out the hunter
const MENDING := 4 ## coin the smith takes for an edge or a handle
const MEND_DAYS := 4 ## how long a tool lasts
const PRESENT_DAYS := 4 ## between two presents of one friend
const DISHES: Array[StringName] = [&"barley_bread", &"fish_soup", &"boar_pottage", &"mutton_stew", &"cheese", &"herb_omelette", &"hearty_stew", &"egg", &"milk", &"carrot"]

var town: Settlement
var deals: int = 0 ## struck face to face so far
var words: Dictionary = {}
var _t: float = 0.0
var _hunter_at: float = 45.0
var _look: float = 3.0
var _slain: Dictionary = {} # as the Book of Monsters had it last
var _tried: Dictionary = {} # "who kind whom" -> when
var _heard: Array[String] = []
var _pairs: Dictionary = {} # "who whom" -> what lies between them
var _hurt: int = -1 # the day the hunter fell and nobody has seen to him yet
var _aided: int = -1


func _ready() -> void:
	name = "TownMinds"
	words = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	_bind.call_deferred()


func _bind() -> void:
	for id: StringName in town.folk:
		var p: Settlement.Person = town.folk[id]
		if p.bonds.is_empty():
			var known: Dictionary = _about(p)["bonds"]
			for other: String in known:
				p.bonds[StringName(other)] = float(known[other])
	var player := _hunter()
	if player:
		player.knocked_out.connect(func() -> void:
			_seen({"what": "fell", "who": &"hunter"})
			_hurt = _day())
	town.relations.felt.connect(_felt)
	town.relations.level_changed.connect(func(npc: StringName, was: int, now: int) -> void:
		var m := town.man(npc)
		if now > was and now >= 3 and m and m.knight.visible:
			m.knight.play_sound(&"shield_ready"))
	_count_slain()


func _about(p: Settlement.Person) -> Dictionary:
	return words["folk"][String(p.data.id)]


func _hunter() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


func _day() -> int:
	return int(get_node(^"/root/GameClock").get(&"day"))


## A heart over his head, or a broken one, when something moved him.
func _felt(npc: StringName, points: float) -> void:
	var m := town.man(npc)
	if m and m.knight.visible and absf(points) >= 2.5 and m.doing != Townsman.Do.LIE and not m.knight.has_node(^"SpeechBubble"):
		town.talk.show_words(m, "", "heart" if points > 0.0 else "broken", 1.1)


## The hunter was carried home: a friend who can help sees to him, once a day.
func _aid() -> void:
	var player := _hunter()
	if _hurt < 0 or player == null or player.is_knocked_out():
		return
	if _aided == _day():
		_hurt = -1
		return
	for m in town.men():
		if not town.relations.has_benefits(m.data.id, "aid").is_empty() and m.doing != Townsman.Do.LIE and player.inventory.has_room(Settlement.item(&"salve"), 1):
			_aided = _day()
			_hurt = -1
			player.inventory.add(Settlement.item(&"salve"), 1)
			if m.free_to_talk() and not m.is_seated() and m.go(player.global_position, 30.0, Townsman.Do.REST, true):
				m.errand = {"kind": "hunter", "why": "aid", "who": player, "tries": 0}
			return
	_hurt = -1


func _process(delta: float) -> void:
	if _hurt >= 0 and Settlement.at_work:
		_aid()
	if Coop.guest() or not Settlement.at_work:
		return
	_t += delta
	_look -= delta
	if _look <= 0.0:
		_look = 2.5
		_count_slain()
		_seek_hunter()


# ---------------------------------------------------------------- what he thinks of whom, what he remembers

func bond(p: Settlement.Person, other: StringName) -> float:
	var at := float(p.bonds.get(other, 50.0))
	var two := pair_of(p.data.id, other)
	return at if two.is_empty() else clampf(at, float(two["keep"][0]), float(two["keep"][1]))


## What lies between two of them of old (speech.json, "pairs"): friends, partners, master and pupil; {} for the others.
func pair_of(a: StringName, b: StringName) -> Dictionary:
	if _pairs.is_empty():
		for two: Dictionary in words["pairs"]:
			_pairs["%s %s" % two["who"]] = two
			_pairs["%s %s" % [two["who"][1], two["who"][0]]] = two
	return _pairs.get("%s %s" % [a, b], {})


## All he has such a tie with: [whom, what that one is to him].
func ties(id: StringName) -> Array:
	var out: Array = []
	for two: Dictionary in words["pairs"]:
		var at := (two["who"] as Array).find(String(id))
		if at >= 0:
			out.append([StringName(two["who"][1 - at]), two["is"][at]])
	return out


## Two grow closer, or apart.
func grow(p: Settlement.Person, q: Settlement.Person, by: float) -> void:
	p.bonds[q.data.id] = clampf(bond(p, q.data.id) + by, 0.0, 100.0)
	q.bonds[p.data.id] = clampf(bond(q, p.data.id) + by, 0.0, 100.0)


## His best friend (or, `worst`, the one he can't abide), "" when nobody is either.
func dearest(p: Settlement.Person, worst: bool = false) -> StringName:
	var best: StringName = &""
	for id: StringName in p.bonds:
		if (bond(p, id) < 42.0 if worst else bond(p, id) > 62.0) and (best == &"" or (bond(p, id) < bond(p, best)) == worst):
			best = id
	return best


## {"what", "who", "with", "item", "n", "pay"}; "who" is whom it befell.
func remember(p: Settlement.Person, what: Dictionary) -> void:
	var m := what.duplicate()
	m["day"] = m.get("day", _day())
	for old: Dictionary in p.memory:
		if _same(old, m):
			return
	p.memory.push_front(m)
	while p.memory.size() > KEEP:
		p.memory.pop_back()


func _same(a: Dictionary, b: Dictionary) -> bool:
	return a["what"] == b["what"] and a.get("who") == b.get("who") and a.get("with") == b.get("with") and a.get("item") == b.get("item") and a["day"] == b["day"]


## Two of the town saw it; from them it goes round.
func _seen(what: Dictionary) -> void:
	if Coop.guest():
		return
	var all := town.folk.values()
	all.shuffle()
	for p: Settlement.Person in all.slice(0, 2):
		remember(p, what)


## The newest thing of a kind he knows, {} if none.
func recall(p: Settlement.Person, what: String, who: Variant = null) -> Dictionary:
	for m: Dictionary in p.memory:
		if m["what"] == what and (who == null or m.get("who") == who):
			return m
	return {}


func _count_slain() -> void:
	var book := get_tree().get_first_node_in_group(&"bestiary") as Bestiary
	if book == null:
		return
	for id: StringName in book._slain:
		var n := int(book._slain[id]) - int(_slain.get(id, 0))
		if n > 0 and not _slain.is_empty():
			var path := "res://data/monsters/%s.tres" % id
			var kind := load(path) as MonsterData if ResourceLoader.exists(path) else null
			if kind:
				var known := {"what": "boss" if kind.is_boss else "slew", "who": &"hunter", "item": id, "n": n, "called": kind.display_name.to_lower()}
				var grew := false
				for p: Settlement.Person in town.folk.values():
					for m: Dictionary in p.memory:
						if _same(m, known.merged({"day": _day()})):
							m["n"] = int(m["n"]) + n
							grew = true
				if not grew:
					_seen(known)
	_slain = book._slain.duplicate()
	if _slain.is_empty():
		_slain[&"-"] = 0


func struck(p: Settlement.Person, by: String = Relations.ME) -> void:
	town.relations.happen(p.data.id, &"struck", {}, by)
	if not Coop.guest():
		remember(p, {"what": "struck", "who": p.data.id})


## He sees a hand in his chest.
func caught(m: Townsman) -> void:
	_say_bond(m, "caught", {}, "anger")


# ---------------------------------------------------------------- his dream

## [words, what it costs], or [] when he has all he wished for.
func dream(p: Settlement.Person) -> Array:
	var all: Array = _about(p)["dreams"]
	return all[p.dream] if p.dream < all.size() else []


## At market: has he put enough by? The merchant's carts bring it.
func market_day(p: Settlement.Person) -> void:
	if p.data.id != &"godric" and _day() - p.mended > MEND_DAYS and p.gold >= MENDING: # (he sent it round to the smithy)
		town._pay(p, town.folk[&"godric"], MENDING)
		p.mended = _day()
	var want := dream(p)
	if want.is_empty() or p.gold < int(want[1]) + 10:
		return
	p.gold -= int(want[1])
	p.dream += 1
	p.happy = 100.0
	remember(p, {"what": "dream", "who": p.data.id, "dream": want[0]})


## What of his purse is his savings, that the town's tithe leaves alone.
func saves(p: Settlement.Person) -> int:
	var want := dream(p)
	return maxi(50, int(want[1]) + 15) if not want.is_empty() else 50


# ---------------------------------------------------------------- mornings

func dawn() -> void:
	_neighbours()
	for id: StringName in town.folk:
		var p: Settlement.Person = town.folk[id]
		p.memory = p.memory.filter(func(m: Dictionary) -> bool: return _day() - int(m["day"]) <= DAYS)
		if not p.wish.is_empty() and _day() > int(p.wish["until"]):
			p.wish = {}
		if p.fed < 0.8:
			remember(p, {"what": "hunger", "who": id})
	for two: Dictionary in words["pairs"]: # those who drink together have mostly settled it by breakfast
		if two["does"] == "tavern" and randf() < 0.55:
			_both_to_tavern(town.folk[StringName(two["who"][0])], town.folk[StringName(two["who"][1])])
	var with := town.folk.values().filter(func(p: Settlement.Person) -> bool: return not p.wish.is_empty()).size()
	var all := town.folk.values()
	all.shuffle()
	for p: Settlement.Person in all:
		if with >= 3:
			break
		if p.wish.is_empty() and randf() < 0.4 and make_wish(p):
			with += 1


## Overnight: those who suit each other, or live door to door, grow a little closer; those who grate, apart.
func _neighbours() -> void:
	var ids := town.folk.keys()
	for i in ids.size():
		for k in range(i + 1, ids.size()):
			var a := town.relations.profile(ids[i])
			var b := town.relations.profile(ids[k])
			var suits := a.traits.filter(func(t: StringName) -> bool: return t in b.interests).size() + b.traits.filter(func(t: StringName) -> bool: return t in a.interests).size()
			var apart := Vector2(TownPlan.rect_of(town.folk[ids[i]].data.home).get_center()).distance_to(Vector2(TownPlan.rect_of(town.folk[ids[k]].data.home).get_center()))
			var by := 0.25 * (suits - 1) + (0.2 if apart < 18.0 else 0.0)
			if bond(town.folk[ids[i]], ids[k]) < 80.0 or by < 0.0:
				grow(town.folk[ids[i]], town.folk[ids[k]], by)


## Something he would pay the hunter well for, as far as his purse goes.
func make_wish(p: Settlement.Person) -> bool:
	var asks: Array = _about(p)["asks"]
	var id := StringName(asks[randi() % asks.size()])
	if Settlement.item(id) == null:
		return false
	var each := maxi(roundi(Settlement.price(id) * 1.5), 2)
	var n := mini(randi_range(2, 5), int(p.gold * 0.6) / each)
	if n < 1:
		return false
	p.wish = {"item": id, "n": n, "pay": each * n, "until": _day() + 2}
	return true


## The hunter brings it. True when he had enough of it.
func grant(p: Settlement.Person, player: Player) -> bool:
	if p.wish.is_empty():
		return false
	var it := Settlement.item(p.wish["item"])
	var n := int(p.wish["n"])
	if player.inventory.count_of(it) < n or p.gold < int(p.wish["pay"]):
		return false
	player.inventory.take(it, n)
	player.inventory.add(Settlement.item(Settlement.COIN), int(p.wish["pay"]))
	if Coop.guest():
		Coop.ask(&"wish", [p.data.id])
	granted(p)
	return true


func granted(p: Settlement.Person, by: String = Relations.ME) -> void:
	if p.wish.is_empty():
		return
	var w := p.wish
	p.gold = maxi(p.gold - int(w["pay"]), 0)
	p.give(w["item"], int(w["n"]))
	p.happy = minf(p.happy + 8.0, 100.0)
	p.wish = {}
	if not Coop.guest():
		town.relations.wish_granted(p.data.id, w["item"], by)
	remember(p, {"what": "kind", "who": p.data.id, "item": w["item"], "n": w["n"]})
	town.told()
	if not Coop.guest():
		_say_to_hunter(town.man(p.data.id), "thanks", {"item": w["item"], "n": w["n"], "pay": w["pay"]})


## The hunter gives him something out of his bag (he has not refused it). Returns how he takes it.
func given(p: Settlement.Person, id: StringName, by: String = Relations.ME) -> String:
	var hungry := p.fed < 1.0 and town._meals(p) == 0
	p.give(id, 1)
	if Coop.guest():
		return town.relations.profile(p.data.id).taste(id)
	var taste := town.relations.gift(p.data.id, id, by, hungry)
	p.happy = clampf(p.happy + float({"loved": 10.0, "liked": 6.0, "neutral": 2.0, "disliked": -2.0, "hated": -6.0}[taste]), 0.0, 100.0)
	if taste != "hated":
		remember(p, {"what": "kind", "who": p.data.id, "item": id, "n": 1})
	town.told()
	_say_bond(town.man(p.data.id), "relief" if hungry and Settlement._is_food(id) else taste, {"item": id, "n": 1}, {"loved": "heart", "hated": "broken"}.get(taste, ""))
	return taste


# ---------------------------------------------------------------- what he does of his own will

## Everything he might want of somebody now: [how much, kind, whom, item, how many].
func wants(m: Townsman) -> Array:
	var p := m.person
	var out: Array = []
	if p.fed < 1.2 and town._meals(p) == 0:
		for id in DISHES:
			var s := town.seller_of(id, p)
			if s and p.gold >= Settlement.price(id):
				out.append([9.0 if p.fed < 0.8 else 4.0, "food", s.data.id, id, 1])
				break
	for line: Dictionary in p.data.makes:
		for want: StringName in line["needs"]:
			var kinds := town._kinds_of(want)
			var there := 0
			for k: StringName in kinds:
				there += p.has(k)
			if there >= int(line["needs"][want]) * 3:
				continue
			for k: StringName in kinds:
				var s := town.seller_of(k, p)
				var n := mini(mini(4, int(s.wares[k])), p.gold / maxi(Settlement.price(k), 1)) if s else 0
				if n > 0 and not out.any(func(w: Array) -> bool: return w[1] == "buy" and w[3] == k):
					out.append([6.0 if there == 0 else 3.0, "buy", s.data.id, k, n])
					break
	if p.data.id != &"godric" and p.data.id != &"jocelin" and _day() - p.mended >= MEND_DAYS and p.gold >= MENDING:
		out.append([4.5, "mend", &"godric", &"", 0])
	if p.data.id != &"jocelin":
		for good: StringName in p.wares:
			var n := int(p.wares[good])
			if n < 2:
				continue
			for other: StringName in town.folk:
				var q: Settlement.Person = town.folk[other]
				var use := _can_use(q, good) if q != p and other != &"jocelin" and q.gold >= Settlement.price(good) * 2 + 4 else 0
				if use > 0:
					out.append([3.5, "sell", other, good, mini(mini(n, use), q.gold / maxi(Settlement.price(good), 1))])
			if n >= 5 and town._merchant_takes(town.folk[&"jocelin"], good):
				out.append([3.0, "sell", &"jocelin", good, mini(n - 3, 6)])
	for other: StringName in town.folk:
		var q: Settlement.Person = town.folk[other]
		if q == p:
			continue
		var b := bond(p, other)
		if not pair_of(p.data.id, other).is_empty():
			out.append([4.5, "pair", other, &"", 0])
		if q.fed < 1.0 and b > 45.0 and town._meals(q) == 0:
			for id: StringName in p.goods:
				if Settlement._is_food(id) and p.has(id) > int(p.data.keeps.get(id, 0)):
					out.append([5.0 + b / 25.0, "gift", other, id, 1])
					break
		if b > 58.0:
			out.append([b / 45.0 + (1.5 if p.happy < 55.0 or p.dull > 1 else 0.0), "visit", other, &"", 0])
			if p.gold >= Settlement.DRINK * 2 and int(p.plan[0]) != _day() and int(q.plan[0]) != _day() and not town.is_evening() and not Routine.COOK in [p.data.id, other]:
				out.append([0.4 + 1.6 * p.data.outgoing, "invite", other, &"", 0])
		elif b < 32.0 and p.happy > 70.0:
			out.append([1.0, "peace", other, &"", 0])
	return out


## How many of a thing he has use for: makings for his trade, or one of what he is fond of.
func _can_use(q: Settlement.Person, id: StringName) -> int:
	for line: Dictionary in q.data.makes:
		for want: StringName in line["needs"]:
			if id in town._kinds_of(want) and q.has(id) < int(line["needs"][want]) * 3:
				return 4
	return 1 if id in q.data.likes and q.has(id) == 0 else 0


## He makes up his mind and sets off. False when nothing draws him.
func act(m: Townsman) -> bool:
	var all := wants(m).filter(func(w: Array) -> bool:
		var other := town.man(w[2])
		return other != null and _t >= float(_tried.get("%s %s %s" % [m.data.id, w[1], w[2]], 0.0)) and other.free_to_talk() and other.errand.is_empty() \
			and other.knight.position.distance_to(m.knight.position) < FAR)
	if all.is_empty():
		return false
	var sum := 0.0
	for w: Array in all:
		sum += float(w[0]) * float(w[0]) # (what presses him most comes first, mostly)
	var at := randf() * sum
	var pick: Array = all[0]
	for w: Array in all:
		at -= float(w[0]) * float(w[0])
		if at <= 0.0:
			pick = w
			break
	return send(m, pick)


func send(m: Townsman, w: Array) -> bool:
	_tried["%s %s %s" % [m.data.id, w[1], w[2]]] = _t + (60.0 if w[1] in ["buy", "sell", "food"] else 200.0)
	if w[1] == "pair": # (nor need the other come to him then)
		_tried["%s pair %s" % [m.data.id, w[2]]] = _t + 420.0
		_tried["%s pair %s" % [w[2], m.data.id]] = _t + 420.0
	var other := town.man(w[2])
	if not m._linger_at(other.knight.position):
		return false
	m.errand = {"kind": w[1], "with": w[2], "item": w[3], "n": w[4], "tries": 0}
	if w[1] in ["sell", "gift"]:
		m.carry(Settlement.item(w[3]))
	return true


## He has got where he was going: is the one he wants still there? True while he is busy with it.
func meet(m: Townsman) -> bool:
	var e := m.errand
	if e["kind"] == "hunter":
		m.errand = {}
		return _speak_to_hunter(m, e)
	var other := town.man(e["with"])
	e["tries"] = int(e["tries"]) + 1
	if other == null or int(e["tries"]) > 5 or other.doing == Townsman.Do.LIE:
		m.errand = {}
		m.carry(null)
		return false
	if other.knight.position.distance_to(m.knight.position) > 62.0 or not town.talk._same_room(m, other): # he has moved on: after him
		var held := Settlement.item(e["item"]) if e["kind"] in ["sell", "gift"] else null
		if not m._linger_at(other.knight.position):
			m.errand = {}
			return false
		m.carry(held)
		return true
	if not other.free_to_talk():
		m.stand()
		m._wait = 2.0
		return true
	m.errand = {}
	var talk := conversation(m, other, e)
	if talk.is_empty():
		m.carry(null)
		return false
	return town.talk.hold(m, other, talk["lines"], talk.get("then", Callable()))


# ---------------------------------------------------------------- what they say, and what comes of it

func conversation(m: Townsman, other: Townsman, e: Dictionary) -> Dictionary:
	var p := m.person
	var q := other.person
	var id: StringName = e["item"]
	var n := int(e["n"])
	var two := pair_of(p.data.id, q.data.id)
	var haggle: Array = two.get("deals", []) if randf() < 0.65 else []
	match String(e["kind"]):
		"pair":
			return _of_old(p, q, two)
		"buy", "food":
			n = mini(n, int(q.wares.get(id, 0)))
			var each := friendly_price(q, p, id)
			n = mini(n, p.gold / each)
			if n < 1:
				return {}
			if not haggle.is_empty():
				return _pair_talk(haggle, p, q, two, {"item": id, "n": n, "pay": each * n}, func() -> void: strike(q, p, id, n, each))
			var which := "buy_food" if e["kind"] == "food" else ("buy_friend" if bond(p, q.data.id) > 68.0 and randf() < 0.6 else ("buy_cold" if bond(p, q.data.id) < 40.0 else "buy"))
			return _talk(words[which], p, q, {"item": id, "n": n, "pay": each * n}, func() -> void: strike(q, p, id, n, each))
		"sell":
			var each := maxi(roundi(Settlement.price(id) * Settlement.BUYS_AT), 1) if q.data.id == &"jocelin" else friendly_price(p, q, id)
			n = mini(mini(n, int(p.wares.get(id, 0))), q.gold / each)
			if n < 1:
				return {}
			if not haggle.is_empty():
				return _pair_talk(haggle, p, q, two, {"item": id, "n": n, "pay": each * n}, func() -> void: strike(p, q, id, n, each))
			return _talk(words["sell_merchant" if q.data.id == &"jocelin" else "sell"], p, q, {"item": id, "n": n, "pay": each * n}, func() -> void: strike(p, q, id, n, each))
		"mend":
			return _talk(words["mend"], p, q, {"pay": MENDING}, func() -> void: _mend(p, q))
		"gift":
			if p.has(id) < 1:
				return {}
			return _talk(words["gift"], p, q, {"item": id, "n": 1}, func() -> void: _give(p, q, id))
		"invite":
			return _invite(p, q)
		"peace":
			return _talk(words["peace"], p, q, {}, func() -> void: grow(p, q, 12.0))
	var t := small_talk(m, other)
	return t if not t.is_empty() and randf() < 0.6 else _talk(words["visit"], p, q, {})


## Two with a tie of old meet, and do what they always do.
func _of_old(p: Settlement.Person, q: Settlement.Person, two: Dictionary) -> Dictionary:
	if two.is_empty():
		return {}
	var a: Settlement.Person = town.folk[StringName(two["who"][0])]
	var b: Settlement.Person = town.folk[StringName(two["who"][1])]
	match String(two["does"]):
		"swap":
			var mine := _spare(a, two["gives"][0])
			var back := _spare(b, two["gives"][1])
			if mine == &"" or back == &"":
				return _pair_talk(two.get("idle", two["talks"]), p, q, two, {}, func() -> void: grow(p, q, 1.0))
			var n := mini(a.has(mine) - int(a.data.keeps.get(mine, 0)), 2)
			return _pair_talk(two["talks"], p, q, two, {"item": mine, "n": n, "back": back}, func() -> void: swap(a, b, mine, n, back))
		"tavern":
			return _pair_talk(two["talks"], p, q, two, {}, func() -> void: _both_to_tavern(a, b))
		"lesson":
			return _pair_talk(two["talks"], p, q, two, {}, func() -> void:
				b.happy = minf(b.happy + 4.0, 100.0)
				a.happy = minf(a.happy + 1.5, 100.0)
				grow(a, b, 1.0))
		"tales":
			return _pair_talk(two["talks"], p, q, two, {}, func() -> void:
				for one: Settlement.Person in [a, b]:
					one.happy = minf(one.happy + 2.5, 100.0)
				for tale: Dictionary in a.memory.slice(0, 2): # what the one has seen, the other knows now
					remember(b, tale)
				for tale: Dictionary in b.memory.slice(0, 2):
					remember(a, tale)
				grow(a, b, 1.0))
	return _pair_talk(two["talks"], p, q, two, {}, func() -> void: grow(a, b, randf_range(-1.5, 1.5)))


## One of these talks between the two; in the words the pair's first is 0, whoever of them has come.
func _pair_talk(from: Array, p: Settlement.Person, q: Settlement.Person, two: Dictionary, facts: Dictionary, then: Callable) -> Dictionary:
	var talk := _talk(from, p, q, facts, then, true)
	if String(p.data.id) != two["who"][0]:
		for line: Array in talk["lines"]:
			line[0] = 1 - int(line[0])
	return talk


## The first of these he has more of than he needs.
func _spare(p: Settlement.Person, ids: Array) -> StringName:
	var have := ids.filter(func(id: String) -> bool: return p.has(StringName(id)) > int(p.data.keeps.get(StringName(id), 0)))
	return StringName(have[randi() % have.size()]) if not have.is_empty() else &""


## Goods for goods, and nobody counts.
func swap(a: Settlement.Person, b: Settlement.Person, mine: StringName, n: int, back: StringName) -> void:
	if a.has(mine) < n or b.has(back) < 1:
		return
	a.give(mine, -n)
	b.give(mine, n)
	b.give(back, -1)
	a.give(back, 1)
	deals += 1
	for one: Settlement.Person in [a, b]:
		one.happy = minf(one.happy + 3.0, 100.0)
	grow(a, b, 2.0)
	var m := town.man(a.data.id)
	m.carry(Settlement.item(back))
	town.man(b.data.id).carry(Settlement.item(mine))
	if m.knight.visible:
		m.knight.play_sound(&"pluck")
	town.told()


func _both_to_tavern(a: Settlement.Person, b: Settlement.Person) -> void:
	if a.gold < Settlement.DRINK or b.gold < Settlement.DRINK or int(a.plan[0]) == _day() or int(b.plan[0]) == _day() or not Settlement.at_work:
		return
	a.plan = [_day(), &"tavern", b.data.id]
	b.plan = [_day(), &"tavern", a.data.id]


## A little less for a friend, a little more for one he can't abide.
func friendly_price(seller: Settlement.Person, buyer: Settlement.Person, id: StringName) -> int:
	var b := bond(seller, buyer.data.id)
	return maxi(roundi(Settlement.price(id) * (0.9 if b > 68.0 else (1.15 if b < 40.0 else 1.0))), 1)


## Hand on it: the goods and the coin change hands.
func strike(seller: Settlement.Person, buyer: Settlement.Person, id: StringName, n: int, each: int) -> void:
	var done := 0
	while done < n and int(seller.wares.get(id, 0)) > 0 and buyer.gold >= each:
		town._hand_over(seller, buyer, id, each)
		done += 1
	if done == 0:
		return
	deals += 1
	grow(seller, buyer, 1.0)
	if id == &"iron_tools" and buyer.data.id != &"jocelin" and buyer.tools < 3:
		buyer.give(id, -1)
		buyer.tools += 1
	elif Settlement._is_food(id) and buyer.fed < 1.2 and buyer.has(id) > 0:
		buyer.give(id, -1) # (he eats it there and then)
		buyer.fed = minf(buyer.fed + 0.75, 2.0)
	var sale := {"what": "sale", "who": seller.data.id, "with": buyer.data.id, "item": id, "n": done, "pay": done * each}
	remember(seller, sale)
	remember(buyer, sale)
	var a := town.man(seller.data.id)
	var b := town.man(buyer.data.id)
	a.carry(null)
	b.carry(Settlement.item(id)) # till he is back at his work
	if a.knight.visible:
		a.knight.play_sound(&"pluck")
	town.told()


func _give(p: Settlement.Person, q: Settlement.Person, id: StringName) -> void:
	if p.has(id) < 1:
		return
	p.give(id, -1)
	q.fed = minf(q.fed + 0.75, 2.0)
	q.happy = minf(q.happy + 5.0, 100.0)
	p.happy = minf(p.happy + 3.0, 100.0)
	grow(p, q, 9.0)
	for one: Settlement.Person in [p, q]:
		remember(one, {"what": "gift", "who": q.data.id, "with": p.data.id, "item": id, "n": 1})
	town.man(p.data.id).carry(null)
	town.told()


func _mend(p: Settlement.Person, smith: Settlement.Person) -> void:
	if p.gold < MENDING:
		return
	town._pay(p, smith, MENDING)
	p.mended = _day()
	deals += 1
	grow(p, smith, 1.0)
	var at := town.man(smith.data.id)
	if at.knight.visible:
		at.knight.play_sound(&"shield_block")
	town.told()


## "The tavern tonight?" He says yes if he has the coin and the mind for it; then they both go.
func _invite(p: Settlement.Person, q: Settlement.Person) -> Dictionary:
	var odds := town.evening_odds(q)
	var sum := 0.0
	for what: StringName in odds:
		sum += float(odds[what])
	var yes: bool = float(odds[&"tavern"]) > 0.0 and randf() < clampf(float(odds[&"tavern"]) / maxf(sum, 1.0) + bond(q, p.data.id) / 220.0, 0.05, 0.95)
	return _talk(words["invite_yes" if yes else "invite_no"], p, q, {}, func() -> void:
		if yes:
			p.plan = [_day(), &"tavern", q.data.id]
			q.plan = [_day(), &"tavern", p.data.id])


## What two who meet have to say to each other out of their own lives; {} leaves it to TownTalk's chats.
func small_talk(m: Townsman, other: Townsman) -> Dictionary:
	var p := m.person
	var q := other.person
	var b := bond(p, q.data.id)
	var two := pair_of(p.data.id, q.data.id)
	if not two.is_empty() and randf() < 0.4:
		return _pair_talk(two.get("idle", two["talks"]) if two["does"] == "swap" else two["talks"], p, q, two, {}, Callable())
	if b < 38.0 and randf() < 0.35:
		return _talk(words["tiff"], p, q, {}, func() -> void:
			grow(p, q, -2.0)
			for one: Settlement.Person in [p, q]:
				remember(one, {"what": "tiff", "who": p.data.id, "with": q.data.id}), true)
	if randf() < 0.12:
		var word := town.club.gossip(p.data.id, q.data.id)
		if word != "":
			return _talk([[[0, word], [1, town.talk._fresh(["Really?", "I heard that, too.", "One day I will play against them all.", "It is only a game! ...Is it?"])]]], p, q, {})
	if randf() < 0.55:
		for tale: Dictionary in p.memory:
			var t := tell(p, q, tale)
			if not t.is_empty():
				return t
	var how := state(q)
	if how == "hungry" and b > 45.0:
		for id: StringName in p.goods:
			if Settlement._is_food(id) and p.has(id) > int(p.data.keeps.get(id, 0)):
				return _talk(words["gift"], p, q, {"item": id, "n": 1}, func() -> void: _give(p, q, id))
	return _talk(said_by(q.data.id, "how", how), p, q, _dream_facts(q))


## A tale he knows and the other doesn't, not told to whom it is about.
func tell(p: Settlement.Person, q: Settlement.Person, tale: Dictionary) -> Dictionary:
	if tale.get("who") == q.data.id or tale.get("with") == q.data.id or q.memory.any(func(m: Dictionary) -> bool: return _same(m, tale)):
		return {}
	var own: bool = tale.get("who") == p.data.id or (tale["what"] == "gift" and tale.get("with") == p.data.id)
	if own and tale["what"] == "gift" and tale.get("with") == p.data.id:
		return {} # (he does not boast of it)
	if tale["what"] == "hunger" and own:
		return {}
	var key := "%s_%s" % [tale["what"], "own" if own else "of"]
	if tale["what"] == "sale" and tale.get("with") == p.data.id:
		return {}
	if not (words["news"] as Dictionary).has(key):
		return {}
	return _talk(words["news"][key], p, q, tale, func() -> void: remember(q, tale), true)


## How he fares, in a word: what troubles him first.
func state(p: Settlement.Person) -> String:
	if p.fed < 0.9:
		return "hungry"
	if not p.needs.get(&"supplies", true):
		return "idle"
	if p.happy < 45.0:
		return "low"
	if p.energy < 35.0:
		return "tired"
	if p.gold < 6:
		return "poor"
	var want := dream(p)
	if not want.is_empty() and int(want[1]) > p.gold and randf() < 0.45:
		return "dream"
	return "rich" if p.gold > 110 and randf() < 0.5 else "well"


func _dream_facts(p: Settlement.Person) -> Dictionary:
	var want := dream(p)
	return {"dream": want[0], "left": maxi(int(want[1]) - p.gold, 1)} if not want.is_empty() else {}


## One of these talks with the facts put in. `at_end`: what comes of it comes when it is over.
func _talk(from: Array, p: Settlement.Person, q: Settlement.Person, facts: Dictionary, then: Callable = Callable(), at_end: bool = false) -> Dictionary:
	var pick: Array = from[randi() % from.size()]
	for tries in 4:
		if not String(pick[0][1]) in _heard:
			break
		pick = from[randi() % from.size()]
	_heard.append(String(pick[0][1]))
	if _heard.size() > 30:
		_heard.pop_front()
	var with := facts.duplicate()
	with["a"] = p.data.id
	with["b"] = q.data.id
	var lines: Array = []
	for l: Array in pick:
		var row := l.duplicate()
		row[1] = fill(l[1], with)
		lines.append(row)
	if at_end and then.is_valid():
		lines[-1][1] = "*" + String(lines[-1][1]).trim_prefix("*")
	return {"lines": lines, "then": then}


# ---------------------------------------------------------------- with the hunter

## A line of what lies between them (speech.json, "bond").
func bond_line(p: Settlement.Person, kind: String, facts: Dictionary = {}) -> String:
	var with := facts.duplicate()
	with["a"] = p.data.id
	return fill(town.talk._fresh(said_by(p.data.id, "bond", kind)), with)


func _say_bond(m: Townsman, kind: String, facts: Dictionary, emote: String = "") -> void:
	m.said = bond_line(m.person, kind, facts)
	if Coop.guest():
		town.talk.show_words(m, m.said, emote, 2.6)
	else:
		town.talk.say(m, m.said, emote, 2.6)


## He says something of himself the hunter didn't know (Relations.secret).
func _reveal(p: Settlement.Person, what: String) -> String:
	var who := town.relations.profile(p.data.id)
	town.relations.learn(p.data.id, what)
	if what.begins_with("trait:"):
		return bond_line(p, "trait_" + what.get_slice(":", 1))
	if what.begins_with("taste:"):
		var id := StringName(what.get_slice(":", 1))
		return bond_line(p, "taste_" + who.taste(id), {"item": id, "n": 2})
	return bond_line(p, what, {"item": who.food, "n": 1, "dream": who.hobby if what == "hobby" else who.fear})


## What only a friend is told, taught or given: "" when there is nothing just now.
func _of_friendship(m: Townsman) -> String:
	var p := m.person
	var npc := p.data.id
	var rel := town.relations
	var player := _hunter()
	for b in rel.has_benefits(npc, "recipe"):
		if not rel.had(npc, b["recipe"]):
			rel.give_once(npc, b["recipe"])
			return bond_line(p, "recipe")
	for b in rel.has_benefits(npc, "rare"):
		var it := Settlement.item(b["item"])
		if not rel.had(npc, &"rare") and player.inventory.has_room(it, int(b["n"])):
			rel.give_once(npc, &"rare")
			player.inventory.add(it, int(b["n"]))
			return bond_line(p, "rare", b)
	var tale := rel.story(npc)
	if tale >= 0 and randf() < 0.6:
		rel.story_told(npc)
		return rel.profile(npc).stories[tale]
	if not Coop.guest() and not rel.has_benefits(npc, "secret").is_empty() and _day() - int(rel.card(npc)["last"].get("secret", -9)) >= 7:
		rel.card(npc)["last"]["secret"] = _day()
		return town.rumours.make()
	var word := rel.secret(npc)
	return _reveal(p, word) if word != "" and randf() < 0.45 else ""


func you(what: String) -> String:
	return words["you"][what]


## What he says of such a thing: in his own words, if he has a voice of his own (speech.json, "voices"), else in everybody's.
func said_by(npc: StringName, group: String, kind: String) -> Array:
	var own: Dictionary = (words["voices"] as Dictionary).get(String(npc), {})
	var his: Array = (own.get(group, {}) as Dictionary).get(kind, [])
	return his if not his.is_empty() else (words.get(group, {}) as Dictionary).get(kind, [])


func talk_line(m: Townsman, kind: String, facts: Dictionary = {}) -> String:
	return fill(town.talk._fresh(said_by(m.data.id, "talk", kind)), facts)


## His first words on the talk screen.
func greeting(m: Townsman) -> String:
	var p := m.person
	var stand := town.relations.level(p.data.id)
	if stand <= 1:
		return talk_line(m, "greet_hostile" if stand == 0 else "greet_cold")
	if not p.wish.is_empty() and _hunter().inventory.count_of(Settlement.item(p.wish["item"])) >= int(p.wish["n"]):
		return talk_line(m, "greet_ready", p.wish)
	if town.talk.time_of_day() == "night" and randf() < 0.6:
		return talk_line(m, "greet_night")
	if _hunter().wading.soaking.amount > 0.6 and randf() < 0.7:
		return talk_line(m, "greet_wet")
	return talk_line(m, "greet_friend" if stand >= 4 else "greet")


## Has he something to teach or to hand over, now that they are friends?
func has_surprise(m: Townsman) -> bool:
	var npc := m.data.id
	var rel := town.relations
	return rel.has_benefits(npc, "recipe").any(func(b: Dictionary) -> bool: return not rel.had(npc, b["recipe"])) \
		or rel.has_benefits(npc, "rare").any(func(b: Dictionary) -> bool: return not rel.had(npc, &"rare") and _hunter().inventory.has_room(Settlement.item(b["item"]), int(b["n"])))


## "Tell me about yourself": what he teaches or gives a friend, the next story of his life, else something he likes or is.
func about(m: Townsman) -> String:
	var npc := m.data.id
	var rel := town.relations
	if has_surprise(m):
		return _of_friendship(m)
	var tale := rel.story(npc)
	if tale >= 0:
		rel.story_told(npc)
		return rel.profile(npc).stories[tale]
	var word := rel.secret(npc)
	if word != "":
		return _reveal(m.person, word)
	return talk_line(m, "about_done" if rel.level(npc) >= 5 else "about_cold")


## "Is there any news?": a place he knows of, for a friend; else what he heard of the others.
func news(m: Townsman) -> String:
	var p := m.person
	var rel := town.relations
	if not Coop.guest() and not rel.has_benefits(p.data.id, "secret").is_empty() and _day() - int(rel.card(p.data.id)["last"].get("secret", -9)) >= 7:
		rel.card(p.data.id)["last"]["secret"] = _day()
		return town.rumours.make()
	var tales := p.memory.filter(func(t: Dictionary) -> bool:
		return t.get("who") != p.data.id and t.get("with") != p.data.id and (words["hunter_news"] as Dictionary).has("%s_of" % t["what"]))
	if tales.is_empty():
		return talk_line(m, "news_none")
	var tale: Dictionary = tales[randi() % tales.size()]
	return _to_him(p, "%s_of" % tale["what"], tale)


## What he says when the hunter speaks to him: what is on his mind.
func to_hunter(m: Townsman, all: bool = true) -> String:
	var p := m.person
	var rel := town.relations
	var stand := rel.level_id(p.data.id)
	if stand == &"hostile":
		return bond_line(p, "hostile")
	var close: String = _of_friendship(m) if all else ""
	if close != "":
		return close
	if stand == &"close" and randf() < 0.12:
		return town.talk._fresh(Array(rel.profile(p.data.id).lines.get("close", ["You are my best friend."])))
	var kinds: Array = [] # [how much, kind, facts]
	kinds.append([1.6, {&"close": "loved", &"trusted": "loved", &"friendly": "liked", &"acquaintance": "liked", &"disliked": "disliked"}.get(stand, "stranger"), {}])
	if not said_by(p.data.id, "season", String(town.season())).is_empty():
		kinds.append([2.2, "season", {}])
	for what: String in ["slew", "boss", "fell"]:
		var tale := recall(p, what)
		if not tale.is_empty():
			kinds.append([5.0 if what == "boss" else 2.0, what, tale])
	for what: String in ["kind", "struck", "sale", "gift", "tiff"]:
		var tale := recall(p, what, p.data.id)
		if not tale.is_empty():
			kinds.append([1.4, what, tale])
	var how := state(p)
	if how in ["hungry", "poor", "tired", "low", "idle"]:
		kinds.append([3.0, how, {}])
	kinds.append([1.2, "dream", _dream_facts(p)] if not dream(p).is_empty() else [0.8, "content", {"dream": (_about(p)["dreams"] as Array)[-1][0]}])
	if int(p.plan[0]) == _day() and p.plan[1] != &"":
		kinds.append([2.2, "plan", {"with": p.plan[2]}])
	if not p.wish.is_empty():
		kinds.append([4.0, "wish", p.wish])
	for two: Dictionary in words["pairs"]: # and of those he has always had to do with
		if String(p.data.id) in two["who"]:
			kinds.append([1.1, "tie", two])
	if dearest(p) != &"":
		kinds.append([0.8, "friend", {"with": dearest(p)}])
	if dearest(p, true) != &"":
		kinds.append([0.8, "rival", {"with": dearest(p, true)}])
	if not m.errand.is_empty() and m.errand["kind"] != "hunter":
		kinds.append([6.0, "errand", {"with": m.errand["with"]}])
	if town.talk.time_of_day() == "night":
		kinds.append([3.0, "night", {}])
	for tale: Dictionary in p.memory:
		var key := "%s_of" % tale["what"]
		if tale.get("who") != p.data.id and tale.get("with") != p.data.id and (words["hunter_news"] as Dictionary).has(key):
			kinds.append([1.2, key, tale])
	var sum := 0.0
	for k: Array in kinds:
		sum += float(k[0])
	var at := randf() * sum
	for k: Array in kinds:
		at -= float(k[0])
		if at <= 0.0:
			return _to_him(p, k[1], k[2])
	return _to_him(p, "stranger", {})


func _to_him(p: Settlement.Person, kind: String, facts: Dictionary) -> String:
	if kind == "season":
		return town.talk._fresh(said_by(p.data.id, "season", String(town.season())))
	if kind == "tie":
		return town.talk._fresh(facts["says"][(facts["who"] as Array).find(String(p.data.id))])
	var all := said_by(p.data.id, "hunter", kind)
	if all.is_empty():
		all = words["hunter_news"][kind]
	var with := facts.duplicate()
	with["a"] = p.data.id
	return fill(town.talk._fresh(all), with)


func _say_to_hunter(m: Townsman, kind: String, facts: Dictionary) -> void:
	m.said = _to_him(m.person, kind, facts)
	town.talk.say(m, m.said, "", 3.0)


## Now and then somebody walks up to a hunter who has time: to ask for something, to thank him, to tell him the news.
func _seek_hunter() -> void:
	if _t < _hunter_at:
		return
	for who in Coop.players(get_tree()):
		if who.combat_stance or who.is_riding() or who.on_boards or who.is_knocked_out() or not TownPlan.TOWN.has_point(Home.tile_at(who.global_position)) or town.home.is_indoor(Home.tile_at(who.global_position)):
			continue
		var best: Townsman = null
		var why := ""
		var most := 0.0
		for m in town.men():
			var far := m.knight.position.distance_to(who.global_position)
			if far > 16.0 * 16.0 or far < 40.0 or not m.free_to_talk() or m.is_seated() or not m.errand.is_empty() or town.home.is_indoor(Home.tile_at(m.knight.position)) or m.spoke_to_hunter == _day():
				continue
			var p := m.person
			var reason := ["", 0.0]
			if town.relations.level(p.data.id, Relations.key_of(who)) < 2:
				pass # (he keeps away from him)
			elif not p.wish.is_empty():
				var has: bool = who == _hunter() and who.inventory.count_of(Settlement.item(p.wish["item"])) >= int(p.wish["n"])
				reason = ["wish_ready" if has else "wish", 6.0 if has else 3.0]
			elif who == _hunter() and not town.relations.has_benefits(p.data.id, "present").is_empty() and _day() - int(town.relations.card(p.data.id)["last"].get("present", -9)) >= PRESENT_DAYS and _present(p) != &"":
				reason = ["present", 4.0]
			elif town.relations.level(p.data.id, Relations.key_of(who)) >= 3:
				reason = ["news", 1.0 + town.relations.score(p.data.id, Relations.key_of(who)) / 40.0]
			if float(reason[1]) * randf_range(0.6, 1.4) > most:
				most = float(reason[1])
				best = m
				why = reason[0]
		if best and best.go(who.global_position, 30.0, Townsman.Do.REST, true):
			_hunter_at = _t + randf_range(HUNTER_REST[0], HUNTER_REST[1])
			best.errand = {"kind": "hunter", "why": why, "who": who, "tries": 0}
			best.spoke_to_hunter = _day()
			return


## A thing of his he could give the hunter for the road.
func _present(p: Settlement.Person) -> StringName:
	for id: StringName in p.wares:
		var it := Settlement.item(id)
		if int(p.wares[id]) > 1 and it.kind == ItemData.Kind.FOOD and Settlement.price(id) <= 24:
			return id
	return &""


func _speak_to_hunter(m: Townsman, e: Dictionary) -> bool:
	var who := e["who"] as Player if is_instance_valid(e["who"]) else null
	if who == null or who.global_position.distance_to(m.knight.position) > 70.0:
		return false
	var p := m.person
	m.greet(who.global_position)
	m._wait = 6.5
	var first := _to_him(p, "approach", {})
	var second := ""
	match String(e["why"]):
		"wish", "wish_ready":
			if p.wish.is_empty():
				return false
			second = _to_him(p, e["why"], p.wish)
		"aid":
			second = bond_line(p, "aid")
		"present":
			var id := _present(p)
			if id == &"" or not who.inventory.has_room(Settlement.item(id), 1):
				return false
			second = _to_him(p, "present", {"item": id, "n": 1})
			p.wares[id] = int(p.wares[id]) - 1
			who.inventory.add(Settlement.item(id), 1)
			who.play_sound(&"pluck")
			town.relations.card(p.data.id)["last"]["present"] = _day()
			town.told()
		_:
			second = to_hunter(m)
	town.talk.say(m, first, "", 2.0)
	town.talk.later(2.5, m, second)
	town.talk._hush("hunter " + m.data.id, 90.0)
	town.talk._hush("self " + m.data.id, 20.0)
	return true


# ---------------------------------------------------------------- to himself

func alone(m: Townsman) -> String:
	var p := m.person
	var kinds: Array = []
	var how := state(p)
	if how in ["hungry", "poor", "tired"]:
		kinds.append([how, {}])
	if not dream(p).is_empty() and p.gold < int(dream(p)[1]) and randf() < 0.4:
		kinds.append(["dream", _dream_facts(p)])
	var sale := recall(p, "sale", p.data.id)
	if not sale.is_empty():
		kinds.append(["sale", sale])
	var tiff := recall(p, "tiff")
	if not tiff.is_empty() and p.data.id in [tiff["who"], tiff["with"]]:
		kinds.append(["tiff", {"with": tiff["with"] if tiff["who"] == p.data.id else tiff["who"]}])
	if int(p.plan[0]) == _day() and p.plan[1] != &"" and not town.is_evening():
		kinds.append(["plan", {"with": p.plan[2]}])
	if kinds.is_empty():
		return ""
	var k: Array = kinds[randi() % kinds.size()]
	return fill(town.talk._fresh(said_by(p.data.id, "alone", k[0])), k[1])


# ---------------------------------------------------------------- the words

func fill(line: String, facts: Dictionary) -> String:
	var n := int(facts.get("n", 1))
	var with := {"a": called(facts.get("a", &"")), "b": called(facts.get("b", &"")), "w": called(facts.get("with", &"")), "s": called(facts.get("who", &"")),
		"pay": number(int(facts.get("pay", 0))), "ask": number(int(facts.get("pay", 0)) + maxi(int(facts.get("pay", 0)) / 3, 2)), "left": number(int(facts.get("left", 0))), "dream": String(facts.get("dream", "")), "dreamt": _whose(facts, "your", "yourself", "you did"), "dreamh": _whose(facts, "his", "himself", "he did") if not _is_woman(facts.get("who", &"")) else _whose(facts, "her", "herself", "she did")}
	for k: Array in [["w", facts.get("with", &"")], ["s", facts.get("who", &"")]]: # {whe}, {whim}, {whis}: him who is {w}; {she}, {shim}, {shis}: him who is {s}
		var she := _is_woman(k[1])
		with[k[0] + "he"] = "she" if she else "he"
		with[k[0] + "him"] = "her" if she else "him"
		with[k[0] + "his"] = "her" if she else "his"
	if facts.has("back"):
		with["back"] = String(thing(facts["back"])[0])
	if facts.has("item"):
		var name_: Array = [facts["called"], "%ss" % facts["called"]] if facts.has("called") else thing(facts["item"])
		if facts.has("called"):
			name_ = [("the " if facts["what"] == "boss" else ("an " if String(name_[0])[0] in "aeiou" else "a ")) + String(name_[0]), {"wolf": "wolves"}.get(name_[0], name_[1]), {"wolf": "wolves"}.get(name_[0], name_[1])]
		with["goods"] = String(name_[0]) if n == 1 else "%s %s" % [number(n), name_[1]]
		with["item"] = String(name_[2])
	for key: String in with.keys():
		with[key.capitalize()] = String(with[key]).left(1).to_upper() + String(with[key]).substr(1)
	return line.format(with).replace(" one coins", " one coin").replace("One coins", "One coin")


## His dream as another says it: "an axe with my name" is "thy name" to him, "his name" of him.
func _whose(facts: Dictionary, my: String, myself: String, i_did: String) -> String:
	return String(facts.get("dream", "")).replace("myself", myself).replace(" my ", " %s " % my).replace("I did", i_did)


func _is_woman(who: Variant) -> bool:
	var p: Settlement.Person = town.folk.get(StringName(String(who)))
	return p != null and p.data.woman


func called(who: Variant) -> String:
	var p: Settlement.Person = town.folk.get(StringName(String(who)))
	return p.data.display_name if p else ("the hunter" if String(who) == "hunter" else "")


## ["a carrot", "carrots", "carrots"]
func thing(id: StringName) -> Array:
	if (words["names"] as Dictionary).has(String(id)):
		return words["names"][String(id)]
	var it := Settlement.item(id)
	var n := it.display_name.to_lower() if it else "thing"
	var many := n if n.ends_with("s") else n + "s"
	return [("an " if n.left(1) in "aeiou" else "a ") + n if not n.ends_with("s") else n, many, many]


func number(n: int) -> String:
	var small: Array = words["numbers"]
	if n >= 0 and n < small.size():
		return small[n]
	return str(n) # (longer ones are read faster as figures)
