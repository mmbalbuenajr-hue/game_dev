class_name Settlement
extends Node
## The town as a living place (docs/town.md; group settlement; made by Main). Eighteen people (TownsmanData in data/town/)
## each with a trade, a purse, goods of his own and needs. By the hour (GameClock's 16 parts of a day):
##   dawn: the merchant's caravan, breakfast; work: each makes what his trade makes; market: what he keeps, what goes
##   to the granary and the stockpile, what he sells; the evening, each as he likes (`evening_odds`); night: bed.
## The player founds and protects; he runs none of it. He builds, keeps the stores filled if he likes, buys and sells.
##
## Stores: every Granary Bin and Stockpile (Furnishing.use) is the whole town's. Townsfolk may draw on them only for
## what they need (food, seeds, fuel, and makings for work whose fruit goes back into the stores: `draw`), never for
## goods they sell. The merchant buys with his own gold, as long as it lasts, and holds only so much.
##
## In co-op the host's town is the real one: the others get a picture of it (`town`) and ask for their trades.

signal changed

const NEEDS: Array[StringName] = [&"shelter", &"food", &"warmth", &"safety", &"supplies", &"recreation", &"luxury", &"equipment"]
const NEED_WORTH := {&"shelter": 20.0, &"food": 25.0, &"warmth": 10.0, &"safety": 15.0, &"supplies": 10.0, &"recreation": 10.0, &"luxury": 5.0, &"equipment": 5.0}
const NEED_NAMES := {&"shelter": "A HOUSE OF HIS OWN", &"food": "ENOUGH TO EAT", &"warmth": "FIRE AND LIGHT", &"safety": "WALLS ROUND THE TOWN",
	&"supplies": "WHAT HIS WORK NEEDS", &"recreation": "A GOOD EVENING IN COMPANY", &"luxury": "A LITTLE LUXURY", &"equipment": "GOOD IRON TOOLS"}
const FOLK := "res://data/town/"
const PRICES := "res://data/town/prices.json"
const ITEM := "res://data/items/%s.tres"
const COIN := &"coin"
const STALL_ROOM := 40 ## kinds of goods the merchant has room for
const STALL_STACK := 40
const WARES := 12 ## of one kind a townsman keeps to sell
const BUYS_AT := 0.6 ## of the price, what the merchant pays
const TELL := 0.12
const SEEDS := {&"spring": [&"cabbage_seeds", &"carrot_seeds", &"turnip_seeds", &"wheat_seeds", &"pea_seeds", &"bean_seeds", &"flax_seeds", &"onion_seeds"],
	&"summer": [&"carrot_seeds", &"barley_seeds", &"wheat_seeds", &"pumpkin_seeds", &"bean_seeds", &"onion_seeds"],
	&"autumn": [&"turnip_seeds", &"leek_seeds", &"cabbage_seeds", &"kale_seeds", &"pumpkin_seeds", &"onion_seeds"], &"winter": [&"leek_seeds", &"kale_seeds"], &"long_dusk": [&"leek_seeds", &"kale_seeds"]}
## What the caravan brings now and then.
const FOREIGN: Array[StringName] = [&"clay_jug", &"pewter_cup", &"pewter_plate", &"wooden_bowl", &"book_red", &"book_green", &"book_blue", &"book_brown", &"scrolls", &"torch",
	&"earthworm", &"wooden_bucket", &"sickle", &"great_tome"]

const HAY_ENOUGH := 180 ## in the stockpile: a winter's worth
const DRINK := 2 ## gold for a mug of ale at the tavern
const SUPPER := 3 ## and for a dish with it
## How a season bends the odds of an evening (`evening_odds`).
const EVENINGS := {
	&"spring": {&"social": 1.7, &"stroll": 1.4}, &"summer": {&"social": 2.0, &"stroll": 1.6, &"home": 0.8},
	&"autumn": {&"tavern": 1.2, &"social": 2.2}, &"winter": {&"tavern": 1.7, &"social": 0.3, &"stroll": 0.3},
	&"long_dusk": {&"tavern": 1.3, &"home": 1.6, &"social": 0.0, &"shop": 0.4, &"stroll": 0.0},
}

static var at_work: bool = true ## tests may give everyone the day off
static var _prices: Dictionary = {}
static var _items: Dictionary = {}


## One of them and what is his.
class Person:
	extends RefCounted
	var data: TownsmanData
	var gold: int = 0
	var goods: Dictionary = {} ## his own: food, makings, what he has made and not yet shared out
	var wares: Dictionary = {} ## for sale
	var needs: Dictionary = {} ## need -> met?
	var happy: float = 70.0
	var tools: int = 0 ## how good his tools are (0-3)
	var fed: float = 2.0 ## days he can go without
	var part: Dictionary = {} ## item -> a share of the next one
	var turn: int = 0
	var made_today: Dictionary = {}
	var energy: float = 100.0
	var dull: int = 0 ## days since he had an evening to his liking
	var evening: Array = [-1, &""] ## [hour of the year, what he chose for it]
	# his mind (TownMinds)
	var bonds: Dictionary = {} ## townsman's id -> 0 (can't abide him) .. 50 .. 100 (his best friend)
	var morale: float = 65.0 ## his will to work and to bear hard times (not his mood: `happy`)
	var memory: Array = [] ## what befell him or was told him, newest first
	var mended: int = randi() % 4 - 3 ## the day the smith last saw to his tools
	var dream: int = 0 ## how many of his dreams have come true
	var plan: Array = [-1, &"", &""] ## [day, what they agreed on for the evening, with whom]
	var wish: Dictionary = {} ## {"item", "n", "pay", "until"}: what he asks of the hunter

	func has(id: StringName) -> int:
		return int(goods.get(id, 0))

	func give(id: StringName, n: int) -> void:
		var left := has(id) + n
		if left > 0:
			goods[id] = left
		else:
			goods.erase(id)


var folk: Dictionary = {} # id -> Person
var grid: TownGrid
var talk: TownTalk
var rumours: Rumours
var minds: TownMinds
var relations: Relations
var club: ConquestClub ## who plays Crown & Conquest (docs/conquest.md)
var home: Home
var fort: Fort
var _men: Array[Townsman] = []
var _clock: Node
var _rng := RandomNumberGenerator.new()
var _stores: Dictionary = {} # &"granary" / &"stockpile" -> [piece keys]
var _stores_known: bool = false
var _tell_left: float = 0.0
var _told: Dictionary = {}
var _news: bool = true
var _news_left: float = 0.0
var _segment: int = -1
var _panel: TownsmanPanel
var _talks: Conversation


func _ready() -> void:
	name = "Settlement"
	add_to_group(&"settlement")
	_rng.randomize()
	_clock = get_node(^"/root/GameClock")
	home = get_tree().get_first_node_in_group(&"home") as Home
	fort = get_tree().get_first_node_in_group(&"fort") as Fort
	grid = TownGrid.new()
	add_child(grid)
	talk = TownTalk.new()
	talk.town = self
	add_child(talk)
	relations = Relations.new()
	relations.town = self
	add_child(relations)
	club = ConquestClub.new()
	club.town = self
	add_child(club)
	minds = TownMinds.new()
	minds.town = self
	add_child(minds)
	rumours = Rumours.new()
	rumours.town = self
	add_child(rumours)
	var all: Array[TownsmanData] = []
	for file in ResourceLoader.list_directory(FOLK):
		var d := load(FOLK + file) as TownsmanData if file.ends_with(".tres") else null
		if d:
			all.append(d)
	all.sort_custom(func(a: TownsmanData, b: TownsmanData) -> bool: return a.order < b.order)
	for d in all:
		var p := Person.new()
		p.data = d
		p.gold = d.gold
		p.goods = d.starts_with.duplicate()
		for need in NEEDS:
			p.needs[need] = true
		folk[d.id] = p
		var man: Townsman
		match d.id:
			&"wat":
				man = Woodcutter.new()
			&"tam":
				man = Lamplighter.new()
			&"hodge":
				man = Herdsman.new()
			&"garrick":
				man = Guard.new()
			&"oswin":
				man = Stablemaster.new()
			&"lucan":
				man = Bard.new()
			&"barnaby":
				man = Idler.new()
			&"wilkin":
				man = Drunkard.new()
			_:
				man = Townsman.new()
		man.setup(self, p)
		_men.append(man)
		add_child(man)
	folk[&"jocelin"].wares = {&"carrot_seeds": 10, &"cabbage_seeds": 8, &"torch": 4, &"barley_bread": 4, &"clay_jug": 1, &"iron_tools": 1, &"salve": 2, &"ale": 4}
	folk[&"bart"].wares = {&"ale": 6, &"fish_soup": 2, &"boar_pottage": 3, &"roast_boar": 2, &"hearty_stew": 2, &"fish_pie": 2}
	folk[&"hodge"].wares = {&"live_hen": 2, &"live_calf": 1, &"live_lamb": 1, &"live_piglet": 2, &"live_kid": 1, &"egg": 6, &"milk": 3, &"hay": 12, &"cheese": 2}
	for row: Array in [[&"edmund", {&"home_stool": 2, &"home_chair": 1, &"wooden_bowl": 2}], [&"edith", {&"peasant_hood": 1, &"linen_tunic": 1, &"home_rug_small": 1}], [&"isolde", {&"garnet": 1}], [&"hob", {&"toadstone": 1}]]:
		(folk[row[0]] as Person).wares = row[1]
	if home:
		home.changed.connect(func() -> void: _stores_known = false)
	_clock.connect(&"segment_passed", _on_segment)
	_segment = int(_clock.call(&"segment"))
	_first_stock.call_deferred()
	var hud := get_tree().get_first_node_in_group(&"kiln_panel")
	if hud:
		_panel = TownsmanPanel.new()
		_panel.town = self
		_talks = Conversation.new()
		_talks.town = self
		hud.get_parent().add_child.call_deferred(_talks)
		hud.get_parent().add_child.call_deferred(_panel) # (over the talk screen)


## What lies in the stores on the first day.
func _first_stock() -> void:
	if Coop.guest() or commons_total(&"granary") > 0:
		return
	for row: Array in [[&"barley", 30], [&"carrot", 20], [&"cabbage", 12], [&"mud_carp", 8], [&"boar_meat", 6], [&"barley_seeds", 12], [&"carrot_seeds", 12], [&"barley_bread", 8],
			[&"logs", 30], [&"charcoal", 24], [&"stones", 40], [&"sticks", 30], [&"plant_fiber", 16], [&"iron_ore", 10], [&"hay", 40]]:
		store(row[0], row[1])
	survey()


# ---------------------------------------------------------------- asking

static func item(id: StringName) -> ItemData:
	if not _items.has(id):
		var path := ITEM % id
		_items[id] = load(path) as ItemData if ResourceLoader.exists(path) else null
	return _items[id]


## What a thing is worth: from data/town/prices.json, else from what it is made of.
static func price(id: StringName) -> int:
	if _prices.is_empty():
		_prices = JSON.parse_string(FileAccess.get_file_as_string(PRICES))
	if _prices.has(String(id)):
		return int(_prices[String(id)])
	_prices[String(id)] = 6 # (while its recipe is looked at: no going round in circles)
	var worth := 0.0
	for r: Recipe in ItemBook._all(ItemBook.RECIPES):
		if r.result and r.result.id == id:
			for i in r.ingredients.size():
				worth += (4.0 if r.ingredients[i].any_of != &"" else float(price(r.ingredients[i].id))) * r.amount(i)
			worth = worth * 1.25 / maxi(r.result_count, 1)
			break
	_prices[String(id)] = maxi(roundi(worth), 2) if worth > 0.0 else 6
	return _prices[String(id)]


func men() -> Array[Townsman]:
	return _men


func figures() -> Array[Player]:
	var out: Array[Player] = []
	for m in _men:
		out.append(m.knight)
	return out


func man(id: StringName) -> Townsman:
	for m in _men:
		if m.data.id == id:
			return m
	return null


func season() -> StringName:
	var seasons := Seasons.of(get_tree())
	return seasons.season if seasons else StringName(_clock.get(&"season"))


## When the working day ends: the hour of the market, two in the tavern, then night.
func _night_from() -> int:
	var s: Vector3i = _clock.get(&"segments")
	return s.x + s.y


## What someone does at an hour of the day: by the season's routine (Routine), unless the sky forbids it.
func role(p: Person, at: int = -1) -> StringName:
	var hour := int(_clock.call(&"segment")) if at < 0 else at
	var now := Routine.role(p.data.id, hour, _night_from(), season(), int(_clock.get(&"day_in_season")))
	if now == &"sleep" and p.data.id == &"garrick" and hour < _night_from() + Guard.hours(season()) and not _storm(): # the last round
		return &"watch"
	if p.data.id == &"barnaby" and Idler.sleeps_in(now, hour, season()):
		return &"sleep"
	if p.data.id == &"wilkin" and hour < Drunkard.LATE and now in [&"home", &"work", &"together"]:
		return &"sleep"
	if now == &"sleep" and TownField.now and hour == int(_clock.call(&"segment")) and not _storm() and TownField.now.theft.keeps_watch(p.data.id, hour): # up again, to look after the crops
		return &"crops"
	if _storm() and (now == &"together" or (now == &"work" and Routine.outdoors(p.data, season()))):
		return &"home"
	if now == &"together" and p.morale < 25.0: # he has no heart for more than his own work
		return &"work"
	if now == &"feast" and talk.is_wet():
		return &"tavern" if p.data.id != Routine.COOK else &"work"
	return choice(p, hour) if now == &"evening" else now


## Is this the time when they are at leisure and the tavern is full?
func is_evening(at: int = -1) -> bool:
	var hour := int(_clock.call(&"segment")) if at < 0 else at
	return hour >= Routine.evening(season(), _night_from()) and hour < _night_from()


## What he does with an hour of his evening: thrown once an hour by his odds. The merchant keeps his stall open for
## the first.
func choice(p: Person, hour: int) -> StringName:
	if p.data.id in [&"lucan", &"wilkin"] and has_workplace(folk[&"bart"]): # the one sings there every evening, the other drinks
		return &"tavern"
	if p.data.id == &"jocelin" and hour == Routine.evening(season(), _night_from()):
		return &"work"
	var now := int(_clock.get(&"day")) * 16 + hour
	if int(p.evening[0]) != now:
		var odds := evening_odds(p)
		if int(p.plan[0]) == int(_clock.get(&"day")) and hour <= Routine.evening(season(), _night_from()) + 1 and float(odds.get(p.plan[1], 0.0)) > 0.0:
			p.evening = [now, p.plan[1]] # he gave his word
			return p.plan[1]
		var sum := 0.0
		for what: StringName in odds:
			sum += float(odds[what])
		var at := _rng.randf() * sum
		p.evening = [now, &"home"]
		for what: StringName in odds:
			at -= float(odds[what])
			if at <= 0.0:
				p.evening[1] = what
				break
	return p.evening[1]


## How he is likely to spend an evening hour, in parts of about 100: by his nature (TownsmanData.outgoing), his mood
## and needs, his purse, the season and the sky.
func evening_odds(p: Person) -> Dictionary:
	var out := p.data.outgoing
	var wet := talk.is_wet()
	var by_season: Dictionary = EVENINGS.get(season(), {})
	var odds := {
		&"tavern": 35.0 * (0.25 + 1.5 * out) * (1.4 if p.happy < 55.0 else 1.0) * (1.3 if wet else 1.0),
		&"home": 30.0 * (1.85 - 1.7 * out) * (1.4 if wet else 1.0) * (1.5 if p.energy < 45.0 else 1.0),
		&"social": 15.0 * (0.4 + 1.2 * out),
		&"shop": 10.0 * (1.8 if not p.needs[&"luxury"] or not p.needs[&"equipment"] else 0.8),
		&"stroll": 10.0,
	}
	if TownField.now and p.data.id in FieldWork.ABLE and p.energy > 30.0 and TownField.now.work.wants_help(): # the harvest won't wait
		odds[&"lend_hand"] = 45.0 * (0.6 + p.morale / 160.0)
	for what: StringName in odds:
		odds[what] = float(odds[what]) * float(by_season.get(what, 1.0)) * float((p.data.evenings.get(season(), {}) as Dictionary).get(what, 1.0))
	if wet: # nobody stands about in it
		odds[&"social"] = 0.0
		odds[&"stroll"] = 0.0
	if p.gold < DRINK or not has_workplace(folk[&"bart"]):
		odds[&"tavern"] = 0.0
	if p.gold < 8 or p.data.id == &"jocelin":
		odds[&"shop"] = 0.0
	return odds


func _storm() -> bool:
	var weather := get_tree().get_first_node_in_group(&"weather") as Weather
	return weather != null and weather.current != null and weather.current.id in [&"blizzard", &"thunderstorm"]


# ---------------------------------------------------------------- the stores

func _find_stores() -> void:
	if _stores_known or home == null:
		return
	_stores_known = true
	_stores = {&"granary": [], &"stockpile": []}
	for key: Vector3i in home.pieces:
		var use: StringName = (home.pieces[key]["data"] as Furnishing).use
		if _stores.has(use):
			(_stores[use] as Array).append(key)


## Which of the stores a thing belongs in.
static func store_for(id: StringName) -> StringName:
	var it := item(id)
	return &"granary" if it and (it.kind == ItemData.Kind.FOOD or it.kind == ItemData.Kind.SEED) else &"stockpile"


func stored(id: StringName) -> int:
	_find_stores()
	var n := 0
	for use: StringName in _stores:
		for key: Vector3i in _stores[use]:
			n += (home.pieces[key]["store"] as Inventory).count_of(item(id))
	return n


## Everything in one of the stores: id -> count.
func contents(use: StringName) -> Dictionary:
	_find_stores()
	var out := {}
	for key: Vector3i in _stores.get(use, []):
		for s in (home.pieces[key]["store"] as Inventory).slots:
			if not s.is_empty():
				out[s.item.id] = int(out.get(s.item.id, 0)) + s.count
	return out


func commons_total(use: StringName) -> int:
	var n := 0
	var all := contents(use)
	for id: StringName in all:
		n += int(all[id])
	return n


## Puts things into the common stores. Returns what there was no room for.
func store(id: StringName, n: int) -> int:
	_find_stores()
	for key: Vector3i in _stores.get(store_for(id), []):
		if n <= 0:
			break
		if bool(home.pieces[key].get("busy", false)):
			continue # another player has his hands in it
		var left := (home.pieces[key]["store"] as Inventory).add(item(id), n)
		if left < n:
			home.store_changed(key)
		n = left
	return n


## Takes things a townsman needs out of the common stores. Returns how many he got.
func draw(id: StringName, n: int) -> int:
	_find_stores()
	var got := 0
	for key: Vector3i in _stores.get(store_for(id), []):
		if got >= n:
			break
		if bool(home.pieces[key].get("busy", false)):
			continue
		var took := (home.pieces[key]["store"] as Inventory).take(item(id), n - got)
		if took > 0:
			got += took
			home.store_changed(key)
	return got


func store_place(use: StringName) -> Vector2:
	_find_stores()
	var keys: Array = _stores.get(use, [])
	return foot_of(keys[_rng.randi() % keys.size()]) if not keys.is_empty() else Vector2.INF


# ---------------------------------------------------------------- places

## The pieces of these kinds in a building or yard.
func pieces_in(place: StringName, kinds: Array[StringName]) -> Array:
	var out: Array = []
	var r := TownPlan.grounds_of(place)
	if home:
		for key: Vector3i in home.pieces:
			if r.has_point(Vector2i(key.x, key.y)) and home.pieces[key]["id"] in kinds:
				out.append(key)
	return out


## The ground in front of a piece.
func foot_of(key: Vector3i) -> Vector2:
	var data: Furnishing = home.pieces[key]["data"]
	return Vector2(key.x + data.size.x / 2.0, key.y + data.size.y) * 16.0 + Vector2(0, 6)


## A free bed or seat in a building for someone: [piece, place], or [].
func seat_for(who: Townsman, use: StringName, building: StringName) -> Array:
	var found: Array = []
	var r := TownPlan.rect_of(building)
	for key: Vector3i in home.pieces if home else {}:
		var data: Furnishing = home.pieces[key]["data"]
		if data.use != use or not r.has_point(Vector2i(key.x, key.y)):
			continue
		for i in data.places.size():
			if home.sitter(key, i) == null and not _men.any(func(m: Townsman) -> bool: return m != who and m._seat == [key, i] and m._then in [Townsman.Do.SIT, Townsman.Do.LIE]):
				found.append([key, i])
	return found[_rng.randi() % found.size()] if not found.is_empty() else []


## A free seat within reach of him: out of doors, or in his own house or workplace (`indoors`: only there).
func seat_near(who: Townsman, at: Vector2, reach: float, indoors: bool) -> Array:
	var found: Array = []
	for key: Vector3i in home.pieces if home else {}:
		var data: Furnishing = home.pieces[key]["data"]
		var tile := Vector2i(key.x, key.y)
		if data.use != &"sit" or Vector2(tile * 16).distance_to(at) > reach or not TownPlan.TOWN.has_point(tile):
			continue
		var house := TownPlan.building_at(tile)
		if (house == &"" and (indoors or home.is_indoor(tile))) or (house != &"" and not house in [who.data.home, who.data.workplace]):
			continue
		for i in data.places.size():
			if home.sitter(key, i) == null and not _men.any(func(m: Townsman) -> bool: return m != who and m._seat == [key, i] and m._then == Townsman.Do.SIT):
				found.append([key, i])
	var beside := found.filter(func(s: Array) -> bool: # rather where someone sits already
		return _men.any(func(m: Townsman) -> bool: return m != who and m.is_seated() and m.knight.rest.key == s[0]))
	if not beside.is_empty() and _rng.randf() < 0.7:
		found = beside
	return found[_rng.randi() % found.size()] if not found.is_empty() else []


## Where he goes when the working day is over: [place, what he carries there].
func errands(p: Person) -> Array:
	var out: Array = []
	var to_store := {}
	for id: StringName in p.made_today:
		to_store[store_for(id)] = id
	for use: StringName in to_store:
		var at := store_place(use)
		if at != Vector2.INF:
			out.append([at, item(to_store[use])])
	var stalls := pieces_in(&"market", [&"market_stall"] as Array[StringName])
	if not stalls.is_empty() and not p.wares.is_empty():
		out.append([foot_of(stalls[_rng.randi() % stalls.size()]), item(p.wares.keys()[0])])
	return out


# ---------------------------------------------------------------- the hours

func _on_segment(hour: int) -> void:
	if Coop.guest() or not is_inside_tree():
		return
	var was := _segment
	_segment = hour
	if was == hour:
		return
	pass_hour(hour)


func pass_hour(hour: int) -> void:
	var night := _night_from()
	if hour == 0:
		_dawn()
	for id: StringName in folk:
		var p: Person = folk[id]
		if role(p, hour) == &"together" and season() == &"summer": # the haymaking
			if stored(&"hay") < HAY_ENOUGH:
				store(&"hay", 4)
		if role(p, hour) in [&"work", &"meal", &"together"]: # (a bite at noon and a hand lent cost his trade nothing)
			work(p)
	if hour > 0 and hour < Routine.market(season(), night) and TownField.now:
		TownField.now.work.hour()
	if hour == Routine.market(season(), night):
		for id: StringName in folk:
			share_out(folk[id])
		_market()
		if TownField.now:
			TownField.now.work.fill_stall()
	elif is_evening(hour) and hour < Routine.home_again(night):
		_leisure(hour)
	elif hour == Routine.home_again(night):
		_day_ends()
	_news = true
	changed.emit()


## An hour's work.
func work(p: Person) -> void:
	var own := man(p.data.id)
	if own is Herdsman: # (his beasts are real: what they give is his trade)
		(own as Herdsman).hour()
	if p.data.makes.is_empty():
		return
	if not has_workplace(p):
		return
	var how_much := productivity(p)
	p.energy = maxf(p.energy - 9.0, 0.0)
	for tries in p.data.makes.size():
		var line: Dictionary = p.data.makes[p.turn % p.data.makes.size()]
		p.turn += 1
		if float(line["count"]) <= 0.0:
			continue # (it comes from elsewhere, and is only his to sell)
		if line["item"] == &"hay" and stored(&"hay") >= HAY_ENOUGH:
			continue
		var when: Array = line.get("seasons", [])
		if not when.is_empty() and not season() in when:
			continue
		var made: StringName = line["item"]
		var for_all := false
		if not _makings(p, line["needs"], false):
			# his own have run out: the town's, if the town needs the thing, and then it is the town's
			if stored(made) >= _town_wants(made) or not _makings(p, line["needs"], true):
				continue
			for_all = true
		var n := float(line["count"]) * how_much + float(p.part.get(made, 0.0))
		p.part[made] = fposmod(n, 1.0)
		if int(n) > 0:
			p.made_today[made] = int(p.made_today.get(made, 0)) + int(n)
			if for_all:
				var left := store(made, int(n))
				if left > 0:
					p.give(made, left)
			else:
				p.give(made, int(n))
		return


## How much of a thing the town likes to have in its stores.
func _town_wants(id: StringName) -> int:
	return {&"iron_tools": 3, &"iron_ingot": 6, &"torch": 6, &"salve": 4, &"fish_soup": 6, &"barley_bread": 10, &"boar_pottage": 6, &"leather": 3}.get(id, 0)


## Uses up what a thing takes: his own, or the town's. False (and nothing is taken) when something is missing.
func _makings(p: Person, needs: Dictionary, of_town: bool) -> bool:
	var take: Array = []
	for want: StringName in needs:
		var n := int(needs[want])
		var found: StringName = &""
		for id: StringName in _kinds_of(want):
			if (stored(id) if of_town else p.has(id)) >= n:
				found = id
				break
		if found == &"":
			return false
		take.append([found, n])
	for t: Array in take:
		if of_town:
			draw(t[0], t[1])
		else:
			p.give(t[0], -int(t[1]))
	return true


func _kinds_of(id: StringName) -> Array:
	var it := item(id)
	if it == null or it.any_of == &"":
		return [id]
	return {&"fish": [&"mud_carp", &"silver_roach", &"reed_perch", &"spotted_tench"], &"veg": [&"carrot", &"cabbage", &"turnip", &"leek", &"pea", &"bean", &"onion", &"kale", &"pumpkin"], &"grain": [&"barley", &"wheat"]}.get(it.any_of, [])


## 0 .. about 2: his mood, his tools and the season.
func productivity(p: Person) -> float:
	var by_season := float(p.data.season_yield.get(season(), 1.0))
	return (0.55 + p.happy / 300.0 + p.morale / 500.0) * (1.0 + 0.03 * p.dream) * (1.0 + 0.12 * p.tools) * by_season * (1.0 if p.needs[&"shelter"] else 0.6) * (0.85 + 0.15 * p.energy / 100.0)


## The day's work divided: what he needs to go on, the town's share, and what he sells.
func share_out(p: Person) -> void:
	p.made_today.clear()
	for id: StringName in p.goods.keys():
		var spare := p.has(id) - int(p.data.keeps.get(id, 0))
		if spare <= 0 or not _his_product(p, id):
			continue
		var commons := roundi(spare * p.data.commons_share)
		if commons > 0:
			var left := store(id, commons)
			p.give(id, -(commons - left))
			p.made_today[id] = commons # (what he carries over, Townsman)
		var sell := mini(spare - commons, WARES - int(p.wares.get(id, 0)))
		if sell > 0:
			p.wares[id] = int(p.wares.get(id, 0)) + sell
			p.give(id, -sell)


func _his_product(p: Person, id: StringName) -> bool:
	return p.data.makes.any(func(line: Dictionary) -> bool: return line["item"] == id) and not (id in [&"iron_ingot"] and p.has(id) <= 2)


## Everyone sells to the merchant while his gold and his room last, then buys what he needs.
func _market() -> void:
	var shop: Person = folk.get(&"jocelin")
	if shop == null:
		return
	var order := folk.keys()
	order.shuffle()
	for id: StringName in order:
		var p: Person = folk[id]
		if p == shop:
			continue
		for good: StringName in p.wares.keys():
			var keep := 3 # a few stay on his own shelf, for the player and the neighbours
			while int(p.wares.get(good, 0)) > keep and _merchant_takes(shop, good):
				var pay := maxi(roundi(price(good) * BUYS_AT), 1)
				if shop.gold < pay:
					break
				_hand_over(p, shop, good, pay)
	for id: StringName in order:
		_go_shopping(folk[id], shop)
		minds.market_day(folk[id])


func _merchant_takes(shop: Person, id: StringName) -> bool:
	return int(shop.wares.get(id, 0)) < STALL_STACK and (shop.wares.has(id) or shop.wares.size() < STALL_ROOM)


## One thing from one's wares to another's: the merchant puts it on his stall, anyone else keeps it.
func _hand_over(from: Person, to: Person, id: StringName, pay: int) -> void:
	from.wares[id] = int(from.wares[id]) - 1
	if int(from.wares[id]) <= 0:
		from.wares.erase(id)
	from.gold += pay
	to.gold -= pay
	if to.data.id == &"jocelin":
		to.wares[id] = int(to.wares.get(id, 0)) + 1
	else:
		to.give(id, 1)


## Whoever sells it cheapest: the one who makes it, else the merchant.
func seller_of(id: StringName, not_him: Person) -> Person:
	for other: StringName in folk:
		var p: Person = folk[other]
		if p != not_him and p.data.id != &"jocelin" and int(p.wares.get(id, 0)) > 0:
			return p
	var shop: Person = folk.get(&"jocelin")
	return shop if shop and shop != not_him and int(shop.wares.get(id, 0)) > 0 else null


func buy(p: Person, id: StringName) -> bool:
	var from := seller_of(id, p)
	var cost := price(id)
	if from == null or p.gold < cost:
		return false
	_hand_over(from, p, id, cost)
	return true


func _go_shopping(p: Person, shop: Person) -> void:
	# makings for his own trade
	for line: Dictionary in p.data.makes:
		for want: StringName in line["needs"]:
			var kinds := _kinds_of(want)
			var there := 0
			for k: StringName in kinds:
				there += p.has(k)
			var tries := 4
			while there < int(line["needs"][want]) * 2 and tries > 0:
				tries -= 1
				for k: StringName in kinds:
					if buy(p, k):
						there += 1
						break
	# something to eat
	while _meals(p) < 3 and p.gold > 6:
		var got := false
		for id: StringName in [&"fish_soup", &"barley_bread", &"boar_pottage", &"mutton_stew", &"cheese", &"egg", &"milk", &"carrot", &"mud_carp", &"cabbage", &"turnip", &"barley"]:
			if buy(p, id):
				got = true
				break
		if not got:
			break
	# better tools; the first the town lends him
	if p.tools == 0 and p != shop and draw(&"iron_tools", 1) == 1:
		p.tools = 1
	if p.tools < 3 and p != shop and p.gold >= price(&"iron_tools") + 10 and buy(p, &"iron_tools"):
		p.give(&"iron_tools", -1)
		p.tools += 1
	# a little luxury
	p.needs[&"luxury"] = false
	for id: StringName in p.data.likes:
		if p.has(id) > 0 or (p.gold >= price(id) + 12 and buy(p, id)):
			p.needs[&"luxury"] = true
			if id == &"ale":
				p.give(id, -1)
			break


static func _is_food(id: StringName) -> bool:
	var it := item(id)
	return it != null and it.kind == ItemData.Kind.FOOD and id != &"ale" and id != &"salve" and id != &"flour"


func _meals(p: Person) -> int:
	var n := 0
	for id: StringName in p.goods:
		n += p.has(id) if _is_food(id) else 0
	return n


## An hour of the evening. In the tavern they pay the cook for a mug and, if hungry, a dish of his: it cheers them and
## gives them back their strength. The others rest at home, talk by the fire, buy something, or stretch their legs.
func _leisure(hour: int) -> void:
	var cook: Person = folk[&"bart"]
	var shop: Person = folk[&"jocelin"]
	var songs := folk.has(&"lucan") and role(folk[&"lucan"], hour) == &"tavern"
	for id: StringName in folk:
		var p: Person = folk[id]
		var good := true
		match role(p, hour):
			&"tavern":
				_pay(p, cook, DRINK)
				cook.give(&"ale", -mini(cook.has(&"ale"), 1))
				if p.fed < 1.6 and p.gold >= SUPPER and _supper(cook):
					_pay(p, cook, SUPPER)
					p.fed = minf(p.fed + 0.75, 2.0)
				p.happy += 5.0 if songs else 3.0 # (Lucan plays)
				p.energy += 14.0
			&"social":
				p.happy += 2.0
				p.energy += 8.0
			&"stroll":
				p.happy += 1.5
				p.energy += 5.0
			&"shop":
				_go_shopping(p, shop)
				p.happy += 1.0
			&"home":
				p.energy += 14.0
				good = p.data.outgoing < 0.45 # (the quiet ones like it there)
				p.happy += 2.0 if good else 0.0
			&"feast":
				p.happy += 4.0
			&"lend_hand": # tired, and glad of it: bread and ale at the field's edge
				p.happy += 2.5
				p.energy = maxf(p.energy - 4.0, 0.0)
				p.fed = minf(p.fed + 0.3, 2.0)
				minds.grow(folk[&"osric"], p, 1.0)
			_:
				good = p == cook or p == shop # his guests are company enough
		p.happy = minf(p.happy, 100.0)
		p.energy = minf(p.energy, 100.0)
		if good:
			p.dull = -1


func _pay(from: Person, to: Person, gold: int) -> void:
	from.gold -= gold
	to.gold += gold


## A dish of the cook's for a guest: one he has, for sale or not.
func _supper(cook: Person) -> bool:
	for id: StringName in [&"barley_bread", &"fish_soup", &"boar_pottage", &"fish_pie"]:
		if cook.has(id) > 0:
			cook.give(id, -1)
			return true
		if int(cook.wares.get(id, 0)) > 2: # (the last two stay for the hunter)
			cook.wares[id] = int(cook.wares[id]) - 1
			return true
	return false


## The last hour: home, and a bite before bed. Three dull evenings on end and he misses company.
func _day_ends() -> void:
	for id: StringName in folk:
		var p: Person = folk[id]
		p.dull += 1
		p.needs[&"recreation"] = p.dull < 3
	_eat_all()


## A new day: the caravan, breakfast, and how everyone feels.
func _dawn() -> void:
	(man(&"hodge") as Herdsman).dawn()
	_caravan()
	_alms()
	_eat_all()
	survey()
	_morale()
	_put_by()
	relations.dawn()
	minds.dawn()
	for id: StringName in folk:
		var p: Person = folk[id]
		p.happy = lerpf(p.happy, well_being(p), 0.4)
		p.energy = 100.0


func _eat_all() -> void:
	for id: StringName in folk:
		_eat(folk[id])


## One meal: his own food, else the granary's.
func _eat(p: Person) -> void:
	for id: StringName in p.goods.keys():
		if _is_food(id) and p.has(id) > int(p.data.keeps.get(id, 0)) - (p.has(id) if p.fed < 1.0 else 0):
			p.give(id, -1)
			p.fed = minf(p.fed + 0.75, 2.0)
			return
	var larder := contents(&"granary")
	for id: StringName in larder:
		if _is_food(id) and draw(id, 1) == 1:
			p.fed = minf(p.fed + 0.75, 2.0)
			return
	p.fed = maxf(p.fed - 0.5, 0.0)


## The merchant's carts from beyond the forest: they take half of what lies on his stall, pay well, and bring seeds
## and foreign goods. Gold beyond what he needs goes with them.
func _caravan() -> void:
	var shop: Person = folk.get(&"jocelin")
	if shop == null:
		return
	for id: StringName in shop.wares.keys():
		if id in FOREIGN or id == &"iron_tools" or item(id).kind == ItemData.Kind.SEED: # (the smith's tools stay in town)
			continue
		var n := int(shop.wares[id]) / 2
		shop.gold += roundi(n * price(id) * 1.05)
		shop.wares[id] = int(shop.wares[id]) - n
	shop.gold = clampi(shop.gold, 90, 700)
	for id: StringName in SEEDS.get(season(), []):
		_restock(shop, id, 12)
	for i in 3:
		_restock(shop, FOREIGN[_rng.randi() % FOREIGN.size()], 2)
	if TownField.now:
		TownField.now.work.fill_stall()


## The town's purse: whoever has plenty gives a tenth of it, and those who work for everyone and earn little (the
## lamplighter, the lumberjack) or have nothing left share it.
func _alms() -> void:
	var purse := 0
	var poor: Array[Person] = []
	for id: StringName in folk:
		var p: Person = folk[id]
		if p.data.id != &"jocelin" and p.gold > 30:
			var gives := ceili((p.gold - 30) * 0.05 + maxi(p.gold - minds.saves(p), 0) * 0.2)
			p.gold -= gives
			purse += gives
		elif p.gold < 25:
			poor.append(p)
	for i in poor.size():
		var gets := purse / (poor.size() - i)
		poor[i].gold += gets
		purse -= gets
	if purse > 0 and folk.has(&"jocelin"):
		(folk[&"jocelin"] as Person).gold += purse


func _restock(shop: Person, id: StringName, up_to: int) -> void:
	var n := up_to - int(shop.wares.get(id, 0))
	if n > 0 and (shop.wares.has(id) or shop.wares.size() < STALL_ROOM):
		shop.wares[id] = up_to
		shop.gold -= mini(shop.gold - 90, roundi(n * price(id) * 0.5)) if shop.gold > 90 else 0


# ---------------------------------------------------------------- what they need

## His bed's room: closed in, with a door, a roof, a light and somewhere to put his things? What is missing.
func housing(p: Person) -> Array[StringName]:
	var missing: Array[StringName] = []
	var beds: Array = []
	var r := TownPlan.rect_of(p.data.home)
	for key: Vector3i in home.pieces if home else {}:
		if (home.pieces[key]["data"] as Furnishing).use == &"sleep" and r.has_point(Vector2i(key.x, key.y)):
			beds.append(key)
	if beds.is_empty():
		return [&"bed"]
	var bed: Vector3i = beds[0]
	var room := home.room_of(Vector2i(bed.x, bed.y))
	if room.is_empty():
		return [&"walls"]
	if int(room["doors"]) == 0:
		missing.append(&"door")
	var light := false
	var chest := false
	for key: Vector3i in room["pieces"]:
		var data: Furnishing = home.pieces[key]["data"]
		light = light or data.light > 0.0
		chest = chest or data.slots > 0
	if not light:
		missing.append(&"light")
	if not chest:
		missing.append(&"chest")
	return missing


## Does a fire or candle burn in his house?
func _warm(p: Person) -> bool:
	var r := TownPlan.rect_of(p.data.home)
	for key: Vector3i in home.pieces if home else {}:
		var lamp := home.pieces[key]["lamp"] as Lamp
		if lamp and r.has_point(Vector2i(key.x, key.y)) and lamp.is_lit():
			return true
	return false


func has_workplace(p: Person) -> bool:
	for kind in p.data.needs_pieces:
		if pieces_in(p.data.workplace, [kind] as Array[StringName]).is_empty():
			return false
	return true


## Looks at every house and workplace again.
func survey() -> void:
	for id: StringName in folk:
		var p: Person = folk[id]
		p.needs[&"shelter"] = housing(p).is_empty()
		p.needs[&"food"] = p.fed >= 1.0
		p.needs[&"warmth"] = _warm(p)
		var r := TownPlan.rect_of(p.data.home)
		p.needs[&"safety"] = fort != null and fort.is_enclosed(r.position + Vector2i(1, 1)) and _gates_whole()
		p.needs[&"supplies"] = has_workplace(p) and _supplied(p)
		p.needs[&"equipment"] = p.tools > 0
	relations.housing_seen()


func _gates_whole() -> bool:
	return true # (monsters can't break in yet)


func _supplied(p: Person) -> bool:
	if p.data.makes.is_empty():
		return true
	return p.data.makes.any(func(line: Dictionary) -> bool:
		return (line["needs"] as Dictionary).keys().all(func(want: StringName) -> bool:
			return _kinds_of(want).any(func(id: StringName) -> bool: return p.has(id) >= int(line["needs"][want]) or stored(id) >= int(line["needs"][want]))))


## 0 .. 100: how well he is looked after.
func well_being(p: Person) -> float:
	var sum := 0.0
	for need in NEEDS:
		sum += float(NEED_WORTH[need]) if p.needs.get(need, false) else 0.0
	return sum


## What troubles him most, in his own words ("" if nothing does).
func complaint(p: Person) -> String:
	if not p.needs[&"shelter"]:
		return {&"bed": "I have no bed! I sleep on the floor!", &"walls": "There is a hole in my house!", &"door": "My room has no door. Everybody looks in!", &"light": "It is so dark in my house",
			&"chest": "Where do I put my things?"}.get(housing(p)[0] if not housing(p).is_empty() else &"bed", "My house is broken")
	if not has_workplace(p):
		return "I cannot work. I need a " + home.kind(p.data.needs_pieces.filter(func(k: StringName) -> bool: return pieces_in(p.data.workplace, [k] as Array[StringName]).is_empty())[0]).id.capitalize().to_lower()
	if not p.needs[&"food"]:
		return "The food store is empty, and so is my belly"
	if not p.needs[&"warmth"]:
		return "It is cold in my house. I need a fire!"
	if not p.needs[&"safety"]:
		return "The town wall is open! I cannot sleep!"
	if not p.needs[&"supplies"]:
		return "I have nothing to work with"
	return ""


# ---------------------------------------------------------------- trade with the player

## What the merchant gives for a thing (0: he won't have it).
func offer(id: StringName) -> int:
	return maxi(roundi(price(id) * BUYS_AT), 1) if id != COIN and item(id) and item(id).any_of == &"" else 0


## A player buys `n` of someone's wares. Returns how many he got.
func sell_to(player: Player, p: Person, id: StringName, n: int) -> int:
	var coin := item(COIN)
	var got := 0
	var cost := price_for(p, id)
	while got < n and int(p.wares.get(id, 0)) > 0 and player.inventory.count_of(coin) >= cost and player.inventory.has_room(item(id), 1):
		player.inventory.take(coin, cost)
		player.inventory.add(item(id), 1)
		p.gold += cost
		p.wares[id] = int(p.wares[id]) - 1
		if int(p.wares[id]) <= 0:
			p.wares.erase(id)
		got += 1
	if got > 0:
		relations.happen(p.data.id, &"trade")
		_traded(p, id, -got, cost * got)
	return got


## A player sells to the merchant, as long as his gold and his room last. Returns how many he took.
func buy_from(player: Player, p: Person, slot: int, n: int) -> int:
	var s := player.inventory.slots[slot]
	if s.is_empty() or s.wear > 0.0 or p.data.id != &"jocelin":
		return 0
	var id := s.item.id
	var pay := offer(id)
	var done := 0
	while done < n and not s.is_empty() and pay > 0 and p.gold >= pay and _merchant_takes(p, id):
		player.inventory.remove(slot, 1)
		p.gold -= pay
		p.wares[id] = int(p.wares.get(id, 0)) + 1
		done += 1
	if done > 0:
		relations.happen(p.data.id, &"trade")
		player.inventory.add(item(COIN), pay * done)
		_traded(p, id, done, -pay * done)
	return done


func _traded(p: Person, id: StringName, n: int, gold: int) -> void:
	_news = true
	changed.emit()
	if Coop.guest():
		Coop.ask(&"trade", [p.data.id, id, n, gold])


## The hunter paid one of them for his work (a jewel made).
func paid(npc: StringName, gold: int) -> void:
	var p: Person = folk.get(npc)
	if p:
		p.gold += gold
		relations.happen(npc, &"trade")
		_traded(p, COIN, 0, gold)


## A guest traded: the host's books follow.
func remote_trade(args: Array) -> void:
	var p: Person = folk.get(args[0])
	if Coop.guest() or p == null or item(args[1]) == null:
		return
	p.wares[args[1]] = maxi(int(p.wares.get(args[1], 0)) + int(args[2]), 0)
	if int(p.wares[args[1]]) == 0:
		p.wares.erase(args[1])
	p.gold = maxi(p.gold + int(args[3]), 0)
	_news = true
	changed.emit()


## Something changed hands: the others are told soon.
func told() -> void:
	_news = true
	changed.emit()


## His heart for the work, a day at a time: how he is, whether he is safe and fed, his friends, and the season.
func _morale() -> void:
	for id: StringName in folk:
		var p: Person = folk[id]
		var to := 45.0 + (p.happy - 50.0) * 0.4 + (6.0 if p.needs[&"safety"] else -12.0) + (4.0 if p.needs[&"food"] else -14.0)
		to += 3.0 * mini(p.bonds.values().filter(func(b: float) -> bool: return b > 62.0).size(), 3)
		to -= float({&"winter": 6.0, &"long_dusk": 16.0}.get(season(), 0.0)) * (0.5 if &"brave" in relations.profile(id).traits else 1.0)
		p.morale = lerpf(p.morale, clampf(to, 0.0, 100.0), 0.3)


## A thing or two of his own he keeps in his chest at home.
func _put_by() -> void:
	for id: StringName in folk:
		var p: Person = folk[id]
		for key: Vector3i in home.pieces if home else {}:
			var chest := home.pieces[key]["store"] as Inventory
			if chest == null or relations.owner_of(key) != id or (home.pieces[key]["data"] as Furnishing).shelf != &"" or bool(home.pieces[key].get("busy", false)):
				continue
			if chest.slots.filter(func(s: ItemStack) -> bool: return s != null and not s.is_empty()).size() < 3:
				for good: StringName in p.goods.keys():
					if p.has(good) > int(p.data.keeps.get(good, 0)) + 1 and chest.count_of(item(good)) == 0:
						p.give(good, -(1 - chest.add(item(good), 1)))
						home.store_changed(key)
						break
			break


## What a thing of his costs the hunter: a friend pays a little less.
func price_for(p: Person, id: StringName) -> int:
	return maxi(roundi(price(id) * relations.price_share(p.data.id) * (TownField.now.work.plenty(id) if TownField.now else 1.0)), 1)


## The hunter gives him one of a stack out of his bag.
func gift_to(player: Player, p: Person, slot: int) -> bool:
	var s := player.inventory.slots[slot]
	if s.is_empty() or s.item.id == COIN or s.wear > 0.0:
		return false
	var id := s.item.id
	var no := relations.refuses(p.data.id)
	if no != "":
		minds._say_bond(man(p.data.id), "refuse_" + no, {})
		return false
	player.inventory.remove(slot, 1)
	if Coop.guest():
		Coop.ask(&"gift", [p.data.id, id])
	minds.given(p, id)
	return true


func is_talking(who: Townsman) -> bool:
	var board := ConquestScreen.of(get_tree())
	var swap := FigurineTradeScreen.of(get_tree())
	if (board and board.step != ConquestScreen.Step.OFF and board.rival == who) or (swap and swap.is_with(who)):
		return true
	return (_panel != null and _panel.visible and _panel.who == who) or (_talks != null and _talks.is_with(who))


## The player talks to him (Conversation).
## The one the hunter turns to: he stands right before him, on his feet or in his seat. F talks to him then, before it does anything
## with the bench he sits on or whatever else is near. null: nobody.
func faced(player: Player) -> Townsman:
	if player.on_boards or player.is_resting() or player.is_riding() or player.in_boat() or player.is_flying():
		return null
	var look := Vector2.from_angle(PI / 4.0 * [&"east", &"south_east", &"south", &"south_west", &"west", &"north_west", &"north", &"north_east"].find(player.facing))
	var best: Townsman = null
	var least := INF
	for m in _men:
		if m.knight == null or m.knight.rest.kind == RestPose.Kind.LIE or not m.knight.visible:
			continue
		var way := m.knight.position - player.global_position
		var far := way.length()
		if far > (34.0 if m.is_seated() else 28.0) or far > 13.0 and absf(look.angle_to(way)) > deg_to_rad(48.0):
			continue
		far += absf(look.angle_to(way)) * 6.0
		if far < least:
			least = far
			best = m
	return best


func converse(who: Townsman) -> void:
	if _talks:
		_talks.open(who)


func is_shopping() -> bool:
	return _panel != null and _panel.visible


func close_shop() -> void:
	if _panel and _panel.visible:
		_panel.close()


func open_panel(who: Townsman) -> void:
	if _panel:
		_panel.open_for(who)


# ---------------------------------------------------------------- co-op and saving

func _process(delta: float) -> void:
	if not Coop.hosting():
		return
	_tell_left -= delta
	_news_left -= delta
	if _tell_left <= 0.0:
		_tell_left = TELL
		var moved := {}
		for m in _men:
			var now := m.tell_state()
			if _told.get(m.data.id) != now:
				_told[m.data.id] = now
				moved[m.data.id] = now
		if not moved.is_empty():
			Coop.tell(&"folk", [moved])
	if _news and _news_left <= 0.0:
		_news = false
		_news_left = 1.5
		Coop.tell(&"town", [_people()])


func remote_folk(moved: Dictionary) -> void:
	for id: StringName in moved:
		var m := man(id)
		if m:
			m.remote(moved[id])


func _people() -> Dictionary:
	var out := {}
	for id: StringName in folk:
		var p: Person = folk[id]
		out[id] = {"gold": p.gold, "goods": p.goods, "wares": p.wares, "needs": p.needs, "happy": p.happy, "tools": p.tools, "fed": p.fed, "energy": p.energy, "dull": p.dull, "evening": p.evening, "part": p.part, "turn": p.turn,
			"bonds": p.bonds, "morale": p.morale, "memory": p.memory, "dream": p.dream, "mended": p.mended, "plan": p.plan, "wish": p.wish}
	return out


func take_people(all: Dictionary) -> void:
	for id: StringName in all:
		var p: Person = folk.get(id)
		if p == null:
			continue
		var s: Dictionary = all[id]
		p.gold = int(s["gold"])
		p.goods = (s["goods"] as Dictionary).duplicate()
		p.wares = (s["wares"] as Dictionary).duplicate()
		for need in NEEDS:
			p.needs[need] = bool((s["needs"] as Dictionary).get(need, true))
		p.happy = float(s["happy"])
		p.tools = int(s["tools"])
		p.fed = float(s["fed"])
		p.energy = float(s.get("energy", 100.0))
		p.dull = int(s.get("dull", 0))
		p.evening = (s.get("evening", [-1, &""]) as Array).duplicate()
		p.part = (s["part"] as Dictionary).duplicate()
		p.turn = int(s["turn"])
		if s.has("bonds"):
			p.bonds = (s["bonds"] as Dictionary).duplicate()
			p.morale = float(s.get("morale", 65.0))
			if s.has("regard") and not Coop.guest(): # (from before Relations)
				relations.card(id)["score"] = clampf((float(s["regard"]) - 50.0) * 1.2, -100.0, 100.0)
			p.memory = (s["memory"] as Array).duplicate(true)
			p.dream = int(s["dream"])
			p.mended = int(s.get("mended", 0))
			p.plan = (s["plan"] as Array).duplicate()
			p.wish = (s["wish"] as Dictionary).duplicate()
	changed.emit()


func save_state() -> Dictionary:
	var where := {}
	for m in _men:
		where[m.data.id] = m.save_state()
	return {"people": _people(), "men": where, "town": TownPlan.VERSION, "rumours": rumours.save_state(), "relations": relations.save_state(), "fields": TownField.now.work.save_state() if TownField.now else {}, "conquest": club.save_state()}


func load_state(state: Dictionary) -> void:
	take_people(state.get("people", {}))
	if state.has("relations"):
		relations.load_state(state["relations"])
	if TownField.now:
		TownField.now.work.load_state(state.get("fields", {}))
	rumours.load_state(state.get("rumours", {}))
	club.load_state(state.get("conquest", {}))
	minds._slain = {}
	minds._count_slain()
	var where: Dictionary = state.get("men", {}) if int(state.get("town", 1)) == TownPlan.VERSION else {}
	for id: StringName in where:
		var m := man(id)
		if m:
			m.load_state(where[id])
	_segment = int(_clock.call(&"segment"))
	_stores_known = false
