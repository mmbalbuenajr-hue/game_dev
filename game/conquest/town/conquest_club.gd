class_name ConquestClub
extends Node
## Crown & Conquest in the town (docs/conquest.md "The town"; group conquest_club, child of Settlement): who plays and how well
## (ConquestProfile), everybody's own box, what came of the matches, the carver's stock, buying, selling and trading.
## In co-op the host's club is the real one: guests have a copy (`club`) and ask for every deal and match; the host checks them
## against his own copy of the guest's box, plays the match himself and tells what came of it.

signal changed
## A deal this player asked for is done or not: words for the screen.
signal dealt(ok: bool, words: String)

const FOLK := "res://data/conquest/folk/"
const CARVER := &"ansel"
const COUNTERS := {"archer": ["assassin", "cavalry"], "cavalry": ["spearman", "goblin_netter"], "guardian": ["controller", "archer", "woodcutter", "goblin_alchemist"], "monster": ["spearman", "goblin_netter"], "assassin": ["guardian", "warrior", "watchman", "town_sentry"], "warrior": ["guardian", "controller"],
	"spearman": ["archer"], "summoner": ["assassin", "candle_keeper", "ancient_sentinel"], "healer": ["assassin", "goblin_archer", "plague_rat"], "controller": ["assassin", "archer", "royal_standard_bearer", "relic_guardian"], "commander": ["assassin"], "support": ["assassin"]} ## what helps against a class: classes and single figurines (against a people: ConquestBook.hunters)

var town: Settlement
var rules: ConquestRules
var profiles: Dictionary = {} # npc id -> ConquestProfile
var boxes: Dictionary = {} # npc id -> FigurineBox
var records := ConquestRecords.new()
var stock: Array[Dictionary] = [] ## what the carver sells: {"id", "n"}
var stock_day: int = -99
var tables: ConquestTables
var played_on: Dictionary = {} ## npc id -> the day he last played with a hunter
var habits: Dictionary = {} ## a hunter's key -> {class: how many he had in his last army}
var _dirty: bool = true
var _tell_left: float = 0.0
var _deal: int = 0 # each deal a guest asks for has its own number
var _asked: Dictionary = {} # number -> what he asked for, until the host has answered
var _done: Dictionary = {} # peer -> the last number he has dealt with (never one twice)
var _best: Dictionary = {} # npc id -> [armies he has tried out at home] (Expert and better; thought out on a thread)
var _practice: Thread
var _enough: bool = false
var _match: Dictionary = {} # a guest's match with a townsman, until the host has answered


func _ready() -> void:
	name = "ConquestClub"
	add_to_group(&"conquest_club")
	rules = ConquestBook.rules()
	for file in ResourceLoader.list_directory(FOLK):
		if file.ends_with(".tres"):
			var p := load(FOLK + file) as ConquestProfile
			profiles[p.npc_id] = p
	tables = ConquestTables.new()
	tables.club = self
	add_child(tables)
	(get_node(^"/root/GameClock") as Node).connect(&"day_passed", func(_d: Variant = null) -> void: _dawn(true))
	_begin.call_deferred()


static func of(tree: SceneTree) -> ConquestClub:
	return tree.get_first_node_in_group(&"conquest_club") as ConquestClub


func _begin() -> void:
	if not Coop.guest():
		_fill_boxes()
		_dawn()


func day() -> int:
	return town.relations.day()


func profile(npc: StringName) -> ConquestProfile:
	return profiles.get(npc)


func box(npc: StringName) -> FigurineBox:
	if not boxes.has(npc):
		boxes[npc] = FigurineBox.new()
	return boxes[npc]


func _touch() -> void:
	_dirty = true
	changed.emit()


# ---------------------------------------------------------------- their boxes

## Everybody who plays gets his box, once in his life.
func _fill_boxes() -> void:
	for id: StringName in profiles:
		var p: ConquestProfile = profiles[id]
		if p.interest > 0.0 and box(id).owned.is_empty():
			_fill(box(id), p, randi())
			_touch()


func _fill(b: FigurineBox, p: ConquestProfile, seed_: int) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = seed_
	var likes := p.likes()
	for id in p.favourites:
		b.owned[id] = b.count(id) + 1
	var odds := rules.box_odds[p.skill]
	for i in rules.box_size[p.skill]:
		var rarity := dice.rand_weighted(odds)
		var can: Array[FigurineData] = []
		var weights := PackedFloat32Array()
		for d in ConquestBook.units():
			if d.rarity == rarity and (d.most_in_army != 1 or b.count(d.id) == 0) and b.count(d.id) < 4:
				var w := 0.5 + float(likes.get(d.role_name().to_lower(), 0.0))
				for f in d.factions():
					w += float(likes.get(String(f), 0.0))
				can.append(d)
				weights.append(w)
		if not can.is_empty():
			var d := can[dice.rand_weighted(weights)]
			b.owned[d.id] = b.count(d.id) + 1
	while not can_play(b): # (never without an army)
		var plain: StringName = [&"militia", &"shield_bearer", &"foot_archer", &"spearman"][dice.randi() % 4]
		b.owned[plain] = b.count(plain) + 1


## Enough for an army worth the name?
func can_play(b: FigurineBox, less: Dictionary = {}) -> bool:
	var n := 0
	var points := 0
	for id: StringName in b.owned:
		var d := ConquestBook.unit(id)
		var k := maxi(b.count(id) - int(less.get(id, 0)), 0)
		n += k
		points += d.cost * (mini(k, d.most_in_army) if d.most_in_army > 0 else k)
	return n >= 6 and points >= 10


## The army he takes. `against`: a hunter's key or a townsman's id; those who play well remember what he liked to play.
func army_for(npc: StringName, against: String, seed_: int, by: ConquestRules = rules) -> ConquestArmy:
	var t: Variant = thought_for(npc, against, seed_, by)
	if t is ConquestArmy:
		return t
	while not (t as ConquestRecruiter.Thought).go_on():
		pass
	return checked(npc, (t as ConquestRecruiter.Thought).army, seed_, by)


## The same a bit at a time: an army he knows already, or the thought that will find one (then `checked`).
func thought_for(npc: StringName, against: String, seed_: int, by: ConquestRules = rules) -> Variant:
	var p := profile(npc)
	var likes := p.likes()
	if p.skill >= ConquestRecruiter.Skill.EXPERIENCED: # what will he bring this time? The same as last time, or not?
		if seed_ % 3 != 0:
			_guess(likes, habits.get(against, {}), 0.35)
		elif seed_ % 2 == 0: # he is not sure: something that is good against all
			likes["mix"] = 1.0
	var tried: Array = _best.get(npc, [])
	if not tried.is_empty() and seed_ % 5 != 0: # (now and then something new)
		var known: ConquestArmy = tried[seed_ / 5 % tried.size()]
		if ConquestDeployment.problems(known, by, box(npc).owned).is_empty():
			return known.copy()
	return ConquestRecruiter.Thought.new(seed_, by, likes, box(npc).owned, p.skill)


func checked(npc: StringName, out: ConquestArmy, seed_: int, by: ConquestRules = rules) -> ConquestArmy:
	return out if ConquestDeployment.problems(out, by, box(npc).owned).is_empty() else ConquestRecruiter.army(seed_, by, {}, box(npc).owned, 1)


## At dawn those who are good at it think out a few armies, with what is in their boxes now and what the hunters like to play.
func _guess(likes: Dictionary, last: Dictionary, much: float) -> void:
	for what: String in last:
		for good: String in COUNTERS.get(what, []):
			likes[good] = float(likes.get(good, 0.0)) + much * int(last[what])
		if int(last[what]) >= 4: # a people: the two that are good against it
			for s in ConquestBook.hunters(StringName(what)):
				likes[String(s.id)] = float(likes.get(String(s.id), 0.0)) + much * int(last[what])


func _practise() -> void:
	if not OS.has_feature("threads") and OS.has_feature("web") or _practice != null:
		return
	var who: Array = []
	for id: StringName in profiles:
		var p: ConquestProfile = profiles[id]
		if p.skill >= ConquestRecruiter.Skill.EXPERT and p.interest > 0.0:
			var likes := p.likes()
			for player: String in habits:
				_guess(likes, habits[player], 0.2)
			who.append([id, likes, box(id).owned.duplicate(), 3 if p.skill == ConquestRecruiter.Skill.EXPERT else 6, randi() & 0xfffffff])
	var by := rules
	_enough = false
	_practice = Thread.new()
	_practice.start(func() -> void:
		var found := {}
		for w: Array in who:
			found[w[0]] = []
			for i in 2:
				var a := ConquestRecruiter.practised(int(w[4]) + i * 7919, by, w[1], w[2], w[3], ConquestRecruiter.Skill.EXPERT, func() -> bool:
					OS.delay_msec(70) # (there is no hurry: the game goes first)
					return not _enough)
				if a:
					(found[w[0]] as Array).append(a)
		_practised.call_deferred(found), Thread.PRIORITY_LOW)


func _practised(found: Dictionary) -> void:
	_end_practice()
	_best = found


func _end_practice() -> void:
	if _practice:
		_enough = true
		_practice.wait_to_finish()
		_practice = null


func _exit_tree() -> void:
	_end_practice()


# ---------------------------------------------------------------- "Do you want to play?"

func line(kind: String, who: StringName = &"", other: Variant = "", facts: Dictionary = {}) -> String:
	var words: String = town.talk._fresh(town.minds.said_by(who, "conquest", kind))
	return town.minds.fill(words.replace("{0}", town.minds.called(who)).replace("{1}", town.minds.called(other) if String(other) != "" else ""), facts)


## What he answers: [yes?, the kind of words (speech.json "conquest")].
func answer(who: Townsman) -> Array:
	var id := who.data.id
	var p := profile(id)
	var rel := town.relations
	if p == null or p.interest <= 0.0 or box(id).owned.is_empty():
		return [false, "never"]
	if rel.level_id(id) == &"hostile":
		return [false, "cold"]
	if tables.game_of(who) != null or ConquestDuels.of(get_tree()) and ConquestDuels.of(get_tree()).seats_him(id):
		return [false, "at_table"]
	if who.doing == Townsman.Do.LIE:
		return [false, "night"]
	var again := int(played_on.get(id, -9)) == day()
	if again:
		return [true, "yes_again"]
	var past := records.against(String(id), Relations.ME)
	if p.temper == ConquestProfile.Temper.RIVAL or int(past["n"]) >= 6 or (p.temper == ConquestProfile.Temper.COMPETITIVE and int(past["last"]) < 0 and int(past["n"]) > 0):
		return [true, "yes_rival"]
	if who.role in [&"work", &"together", &"market", &"sleep"] and id != CARVER: # wherever he is, whatever he does: a game is always welcome
		return [true, "yes_break"]
	return [true, "yes"]


## What he says when it is over (`winner`: 1 the hunter, -1 he himself, 0 nobody).
func after_words(npc: StringName, winner: int, close: bool, player: String = Relations.ME) -> String:
	if winner == 0:
		return line("draw")
	if winner < 0:
		return line("won_close" if close else "won")
	var p := profile(npc)
	var past := records.against(String(npc), player)
	if p.temper == ConquestProfile.Temper.PROUD:
		return line("lost_proud")
	if p.temper == ConquestProfile.Temper.COMPETITIVE and int(past["lost"]) >= 2:
		return line("lost_respect")
	if p.temper == ConquestProfile.Temper.RIVAL:
		return line("lost_rival")
	if close:
		return line("lost_close")
	return line("lost_better" if int(past["n"]) >= 3 and int(past["won"]) > 0 else "lost")


## Something one of them may tell another about the game: of what really happened ("": nothing to tell).
func gossip(a: StringName, b: StringName) -> String:
	if profile(a) == null or profile(a).interest <= 0.0:
		return ""
	var mine := records.book(String(a))
	var kinds: Array = []
	if not (mine["recent"] as Array).is_empty():
		var last: Dictionary = mine["recent"][0]
		if last["who"] != String(b) and int(last["came"]) != 0 and town.folk.has(StringName(last["who"])):
			kinds.append(["gossip_won" if int(last["came"]) > 0 else "gossip_lost", last["who"], {}])
	var rival := records.rival(String(a))
	if rival != "" and rival != String(b) and town.folk.has(StringName(rival)):
		var r := records.against(String(a), rival)
		kinds.append(["gossip_rival", rival, r])
	var best := ""
	var row: Array = []
	for id: StringName in profiles:
		if id != a and id != b and int(records.book(String(id))["n"]) >= 3 and (best == "" or records.win_rate(String(id)) > records.win_rate(best)):
			best = String(id)
		if id != a and id != b:
			for f: StringName in box(id).owned:
				if ConquestBook.unit(f).rarity >= FigurineData.Rarity.LEGENDARY:
					row.append(["gossip_box", id, {"piece": ConquestBook.unit(f).display_name}])
	if best != "" and records.win_rate(best) > 0.6:
		kinds.append(["gossip_best", best, {}])
	if not row.is_empty():
		kinds.append(row[randi() % row.size()])
	if kinds.is_empty():
		return ""
	var k: Array = kinds[randi() % kinds.size()]
	var words: String = town.talk._fresh(town.minds.words["conquest"][k[0]])
	return words.replace("{1}", town.minds.called(k[1])).replace("{w}", str((k[2] as Dictionary).get("won", 0))).replace("{l}", str((k[2] as Dictionary).get("lost", 0))).replace("{goods}", String((k[2] as Dictionary).get("piece", "")))


# ---------------------------------------------------------------- a match with a hunter

## The hunter is ready: the townsman's army and dice, and the match is written down. Host only. {} if his army isn't allowed.
func play(npc: StringName, army: ConquestArmy, dice: int, owned: Dictionary, player: String, player_name: String) -> Dictionary:
	if profile(npc) == null or not ConquestDeployment.problems(army, rules, owned).is_empty():
		return {}
	var his_dice := randi() & 0x3fffffff
	var his := army_for(npc, player, his_dice)
	var r := ConquestMatch.between_two(army, his, dice, rules, his_dice)
	return {"army": his.to_data(), "dice": his_dice, "result": r, "player": player, "name": player_name, "npc": npc, "mine": army.to_data()}


## What it does to him, to the hunter's name and to the book (host only; once for each match, when it is over).
func settle(m: Dictionary, winner: int = -9) -> void:
	if m.is_empty() or m.has("settled"):
		return
	m["settled"] = true
	var r: ConquestResult = m["result"]
	if winner == -9:
		winner = r.winner
	var npc: StringName = m["npc"]
	var player: String = m["player"]
	var p := profile(npc)
	var rel := town.relations
	records.note(player, String(npc), winner, r.seconds, day(), [m["name"], town.minds.called(npc)])
	played_on[npc] = day()
	var roles := {}
	for u: Array in m["mine"]:
		var role := ConquestBook.unit(StringName(u[0])).role_name().to_lower()
		roles[role] = int(roles.get(role, 0)) + 1
		var people := String(ConquestBook.unit(StringName(u[0])).faction)
		roles[people] = int(roles.get(people, 0)) + 1
	habits[player] = roles
	var often := int((rel.card(npc, player)["used"] as Dictionary).get(&"match", 0)) if int(rel.card(npc, player)["day"]) == day() else 0
	var times := (1.0 if often == 0 else 0.5) * (1.3 if p.temper == ConquestProfile.Temper.FRIENDLY else 1.0)
	rel.happen(npc, &"match", {"times": times}, player)
	if winner == 0:
		if p.temper == ConquestProfile.Temper.PROUD:
			town.folk[npc].happy = maxf(town.folk[npc].happy - 2.0, 0.0)
		else:
			rel.happen(npc, &"match_won", {"times": times * (1.5 if p.temper == ConquestProfile.Temper.COMPETITIVE else 1.0)}, player)
		if p.skill >= ConquestRecruiter.Skill.EXPERIENCED and not rel.had(npc, &"conquest_won", player):
			rel.give_once(npc, &"conquest_won", player)
			rel.happen(npc, &"match_first_master" if p.skill == ConquestRecruiter.Skill.MASTER else &"match_first", {}, player)
	_touch()


## A game of more than two with hunters (ConquestDuels): he had a good time with each of them, whoever won.
func sat_with(npc: StringName, players: Array) -> void:
	played_on[npc] = day()
	for player: String in players:
		town.relations.happen(npc, &"match", {"times": 0.5}, player)


# ---------------------------------------------------------------- prices and deals

## What one costs at the carver's, for this player.
func price(id: StringName) -> int:
	var d := ConquestBook.unit(id)
	var base := float(rules.rarity_price[d.rarity]) * (0.88 + 0.24 * (absi(hash(String(id))) % 100) / 100.0)
	return maxi(roundi(base), 1)


func price_here(id: StringName, player: String = Relations.ME) -> int:
	return maxi(roundi(price(id) * maxf(town.relations.price_share(CARVER, player), 0.7)), 1)


func pays(id: StringName) -> int:
	return maxi(int(price(id) * rules.sells_back), 1)


## `new_day`: not when a game is loaded.
func _dawn(new_day: bool = false) -> void:
	if Coop.guest() or not town.folk.has(CARVER):
		return
	get_tree().create_timer(30.0).timeout.connect(_practise)
	var carver: Settlement.Person = town.folk[CARVER]
	carver.gold = maxi(carver.gold, 90) + 15 # (he sells his bowls and figurines on the road, too)
	if day() - stock_day >= rules.stock_days or stock.is_empty():
		stock_day = day()
		for i in mini(rules.stock_changes, stock.size()):
			stock.remove_at(randi() % stock.size())
		while stock.size() < rules.stock_size:
			_carve()
		stock.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return ConquestBook.units().find(ConquestBook.unit(a["id"])) < ConquestBook.units().find(ConquestBook.unit(b["id"])))
		_touch()
	if new_day:
		_they_buy()
		_they_swap()


## Those of the town who play look at the carver's shelf, too. They pay with their own gold, and what they buy is gone from it.
func _they_buy() -> void:
	var who: Array = profiles.keys().filter(func(id: StringName) -> bool: return id != CARVER and town.folk.has(id) and profile(id).interest > 0.0)
	who.shuffle()
	var sold := 0
	for id: StringName in who:
		if sold >= 2 or randf() > 0.12 + 0.3 * profile(id).interest:
			continue
		var purse: int = town.folk[id].gold
		var best: Dictionary = {}
		var most := 0.0
		for s in stock:
			var d := ConquestBook.unit(s["id"])
			if price(d.id) + 40 > purse or box(id).count(d.id) > 0 and (d.most_in_army == 1 or box(id).count(d.id) >= 2): # (he keeps something for his bread)
				continue
			var n := randf() + (1.0 if box(id).count(d.id) == 0 else 0.0) + would_like(id, d.id) / maxf(price(d.id), 1.0)
			for o: StringName in box(id).owned: # what goes well with his own
				n += 0.08 * ConquestLore.together(d, ConquestBook.unit(o))
			if n > most:
				most = n
				best = s
		if best.is_empty():
			continue
		town.folk[id].gold -= price(best["id"])
		town.folk[CARVER].gold += price(best["id"])
		box(id).owned[best["id"]] = box(id).count(best["id"]) + 1
		best["n"] = int(best["n"]) - 1
		if int(best["n"]) <= 0:
			stock.erase(best)
		sold += 1
	if sold > 0:
		_touch()


## Now and then two of them swap: each has a spare one that the other would like, both of the same rarity.
func _they_swap() -> void:
	var who: Array = profiles.keys().filter(func(id: StringName) -> bool: return id != CARVER and town.folk.has(id) and profile(id).trades and not box(id).owned.is_empty())
	if who.size() < 2 or randf() > 0.35:
		return
	who.shuffle()
	var a: StringName = who[0]
	var b: StringName = who[1]
	for x: StringName in box(a).owned.keys():
		if box(a).count(x) < 2 or x in profile(a).favourites or box(b).count(x) > 0:
			continue
		for y: StringName in box(b).owned.keys():
			if box(b).count(y) < 2 or y in profile(b).favourites or box(a).count(y) > 0 or ConquestBook.unit(x).rarity != ConquestBook.unit(y).rarity:
				continue
			box(a).take(x)
			box(b).take(y)
			box(a).owned[y] = 1
			box(b).owned[x] = 1
			_touch()
			return


func _carve() -> void:
	var rarity := RandomNumberGenerator.new()
	rarity.randomize()
	var can := ConquestBook.units().filter(func(d: FigurineData) -> bool: return not stock.any(func(s: Dictionary) -> bool: return s["id"] == d.id))
	var kind := 0 if stock.filter(func(s: Dictionary) -> bool: return ConquestBook.unit(s["id"]).rarity == 0).size() < 2 else rarity.rand_weighted(PackedFloat32Array(rules.rarity_weight))
	can = can.filter(func(d: FigurineData) -> bool: return d.rarity == kind)
	if not can.is_empty():
		var d: FigurineData = can[randi() % can.size()]
		stock.append({"id": d.id, "n": [3, 2, 1, 1, 1, 1][d.rarity]})


func in_stock(id: StringName) -> int:
	for s in stock:
		if s["id"] == id:
			return s["n"]
	return 0


## What his own is worth to him.
func holds_dear(npc: StringName, id: StringName, player: String = Relations.ME) -> float:
	var p := profile(npc)
	var worth := float(price(id)) * (rules.swap_wants - 0.05 * clampi(town.relations.level(npc, player) - 2, 0, 4))
	if ConquestBook.unit(id).factions().any(func(f: StringName) -> bool: return p.taste.has(String(f)) or p.taste.has(f)):
		worth *= 1.15
	if id in p.favourites:
		worth *= 2.0
	elif box(npc).count(id) == 1:
		worth *= 1.1
	return worth


## What one of the hunter's is worth to him.
func would_like(npc: StringName, id: StringName) -> float:
	var p := profile(npc)
	var worth := float(price(id)) * rules.swap_worth
	if ConquestBook.unit(id).factions().any(func(f: StringName) -> bool: return p.taste.has(String(f)) or p.taste.has(f)) or id in p.favourites:
		worth *= 1.15
	if box(npc).count(id) >= 3:
		worth *= 0.5
	return worth


## Does he take it? `give`, `get`: figurine id -> how many, as the hunter gives and gets; `gold`: what the hunter puts on top (minus: what he
## asks for). [yes?, kind of words, how much is missing]
func judge(npc: StringName, give: Dictionary, get_: Dictionary, gold: int, player: String = Relations.ME) -> Array:
	var p := profile(npc)
	var rel := town.relations
	if p == null or not p.trades or rel.level(npc, player) <= 1:
		return [false, "swap_no", 0]
	if give.is_empty() and get_.is_empty():
		return [false, "deal_empty", 0]
	var b := box(npc)
	var asks := 0.0
	var gets := 0.0
	for id: StringName in get_:
		if int(get_[id]) <= 0 or b.count(id) < int(get_[id]):
			return [false, "swap_no", 0]
		if id in p.favourites and rel.level(npc, player) < 5:
			return [false, "deal_loved", 0]
		asks += holds_dear(npc, id, player) * int(get_[id])
	for id: StringName in give:
		gets += would_like(npc, id) * int(give[id])
	if not can_play(b, get_):
		return [false, "deal_army", 0]
	if gold < 0:
		if town.folk[npc].gold < -gold:
			return [false, "deal_poor", 0]
		asks += -gold * 1.6 # (coins are dearer to him than wood)
	else:
		gets += gold
	return [true, "deal", 0] if gets >= asks else [false, "deal_low", ceili(asks - gets)]


## A deal the hunter at this PC wants. `kind`: &"buy", &"sell" (the carver) or &"swap". Answers with `dealt`.
func deal(kind: StringName, npc: StringName, give: Dictionary, get_: Dictionary, gold: int, who: Player) -> void:
	var purse := who.inventory.count_of(Settlement.item(Settlement.COIN))
	var pay := _sum(kind, give, get_, gold)
	if pay > purse:
		dealt.emit(false, "")
		return
	for id: StringName in give:
		if int(who.figurines.mine().get(id, 0)) < int(give[id]) or int(give[id]) <= 0:
			dealt.emit(false, "")
			return
	if Coop.guest():
		_deal += 1
		_asked[_deal] = [kind, npc, give, get_, pay]
		Coop.me.send_own_state()
		Coop.ask(&"club", ["deal", [_deal, kind, npc, give, get_, gold]])
		return
	var no := _do(kind, npc, give, get_, gold, Relations.ME)
	if no == "":
		_hand_over(kind, give, get_, pay, who)
	dealt.emit(no == "", line("deal" if no == "" else no) if kind == &"swap" else "")


## What the hunter pays for it (minus: gets).
func _sum(kind: StringName, give: Dictionary, get_: Dictionary, gold: int, player: String = Relations.ME) -> int:
	var sum := gold if kind == &"swap" else 0
	if kind == &"buy":
		for id: StringName in get_:
			sum += price_here(id, player) * int(get_[id])
	elif kind == &"sell":
		for id: StringName in give:
			sum -= pays(id) * int(give[id])
	return sum


## The townsman's side of a deal, on the host. "" when it is done, else why not.
func _do(kind: StringName, npc: StringName, give: Dictionary, get_: Dictionary, gold: int, player: String) -> String:
	var p: Settlement.Person = town.folk.get(npc)
	if p == null or (kind != &"swap" and npc != CARVER):
		return "swap_no"
	for list: Dictionary in [give, get_]:
		for id: Variant in list:
			if ConquestBook.unit(id) == null or int(list[id]) <= 0:
				return "swap_no"
	var pay := _sum(kind, give, get_, gold, player)
	match kind:
		&"buy":
			for id: StringName in get_:
				if in_stock(id) < int(get_[id]):
					return "swap_no"
			for id: StringName in get_:
				for s in stock.duplicate():
					if s["id"] == id:
						s["n"] = int(s["n"]) - int(get_[id])
						if int(s["n"]) <= 0:
							stock.erase(s)
			town.relations.happen(npc, &"trade", {}, player)
		&"sell":
			if p.gold < -pay:
				return "deal_poor"
			for id: StringName in give: # (some he puts on his own shelf)
				var had := false
				for s in stock:
					if s["id"] == id:
						s["n"] = int(s["n"]) + int(give[id])
						had = true
				if not had:
					stock.append({"id": id, "n": int(give[id])})
		_:
			var said := judge(npc, give, get_, gold, player)
			if not said[0]:
				return said[1]
			for id: StringName in get_:
				box(npc).take(id, int(get_[id]))
			for id: StringName in give:
				box(npc).owned[id] = box(npc).count(id) + int(give[id])
			town.relations.happen(npc, &"swap", {}, player)
	p.gold = maxi(p.gold + pay, 0)
	town._news = true
	_touch()
	return ""


## The hunter's side of it.
func _hand_over(kind: StringName, give: Dictionary, get_: Dictionary, pay: int, who: Player) -> void:
	var coin := Settlement.item(Settlement.COIN)
	if pay > 0:
		who.inventory.take(coin, pay)
	elif pay < 0:
		who.inventory.add(coin, -pay)
	for id: StringName in give:
		who.figurines.take(id, int(give[id]))
	for id: StringName in get_:
		who.figurines.add(id, int(get_[id]), &"traded" if kind == &"swap" else &"bought", day())


# ---------------------------------------------------------------- co-op

func _process(delta: float) -> void:
	_tell_left -= delta
	if _dirty and Coop.hosting() and _tell_left <= 0.0:
		_dirty = false
		_tell_left = 1.0
		Coop.tell(&"club", ["state", save_state()])


## A guest's match with a townsman: the host is asked for the townsman's army. `back` gets [army data, dice] or nothing.
func ask_match(npc: StringName, army: ConquestArmy, dice: int, back: Callable) -> void:
	_match = {"back": back}
	Coop.me.send_own_state()
	Coop.ask(&"club", ["play", [npc, army.to_data(), dice]])


## Tells the host that the guest's match is over (`gave_up`: he left it).
func ask_settle(gave_up: bool) -> void:
	Coop.ask(&"club", ["over", [gave_up]])


var _guest_matches: Dictionary = {} # peer -> the match the host has played for him


func remote(sender: int, what: String, more: Variant) -> void:
	if sender == 1 and Coop.guest():
		match what:
			"state":
				load_state(more)
			"dealt": # [number, ok, why]
				if _asked.has(more[0]):
					var a: Array = _asked[more[0]]
					_asked.erase(more[0])
					var who := get_tree().get_first_node_in_group(&"player") as Player
					if more[1]:
						_hand_over(a[0], a[2], a[3], a[4], who)
						Coop.me.send_own_state()
					dealt.emit(more[1], line("deal" if more[1] else more[2]) if a[0] == &"swap" else "")
			"army":
				if _match.has("back"):
					(_match["back"] as Callable).call(more)
					_match = {}
			"table":
				tables.remote(more)
		return
	if not Coop.hosting() or not Coop.me.roster.has(sender):
		return
	var key := Coop.me._book_of(sender)
	var kept := guest_box(sender)
	match what:
		"deal": # [number, kind, npc, give, get, gold]
			if int(more[0]) <= int(_done.get(sender, 0)): # (never one twice)
				return
			_done[sender] = int(more[0])
			var no := ""
			for id: StringName in more[3]:
				if int(kept.mine().get(id, 0)) < int(more[3][id]):
					no = "swap_no"
			if no == "":
				no = _do(more[1], more[2], more[3], more[4], int(more[5]), key)
			Coop.tell_to(sender, &"club", ["dealt", [more[0], no == "", no]])
		"play": # [npc, army, dice]
			var m := play(more[0], ConquestArmy.from_data(more[1]), int(more[2]), kept.owned, key, String(Coop.me.roster[sender]["name"]).capitalize())
			_guest_matches[sender] = m
			Coop.tell_to(sender, &"club", ["army", [m["army"], m["dice"]] if not m.is_empty() else []])
		"over":
			if _guest_matches.has(sender):
				settle(_guest_matches[sender], 1 if more[0] else -9)
				_guest_matches.erase(sender)


## The host's own copy of a guest's box: what counts when something is checked.
func guest_box(peer: int) -> FigurineBox:
	var b := FigurineBox.new()
	var kept: Dictionary = Coop.me.kept_knight(peer)
	b.load_state(kept.get("figurines", {}))
	return b


# ---------------------------------------------------------------- saving (with the Settlement)

func save_state() -> Dictionary:
	var had := {}
	for id: StringName in boxes:
		had[String(id)] = (boxes[id] as FigurineBox).save_state()
	return {"boxes": had, "records": records.of.duplicate(true), "stock": stock.duplicate(true), "stock_day": stock_day, "played": played_on.duplicate(), "habits": habits.duplicate(true)}


func load_state(state: Dictionary) -> void:
	if not state.is_empty():
		for id: String in state.get("boxes", {}):
			box(StringName(id)).load_state(state["boxes"][id], false)
		records.of = (state.get("records", {}) as Dictionary).duplicate(true)
		stock.clear()
		for s: Dictionary in state.get("stock", []):
			if ConquestBook.unit(StringName(str(s["id"]))) and int(s["n"]) > 0:
				stock.append({"id": StringName(str(s["id"])), "n": int(s["n"])})
		stock_day = int(state.get("stock_day", -99))
		played_on = (state.get("played", {}) as Dictionary).duplicate()
		habits = (state.get("habits", {}) as Dictionary).duplicate(true)
	if not Coop.guest():
		tables.clear()
		_fill_boxes() # (an older game, or somebody new)
		_dawn()
	changed.emit()
