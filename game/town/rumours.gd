class_name Rumours
extends Node
## What is told in the tavern of an evening (docs/town.md): stand someone there a drink and he tells what he has heard,
## once an evening each. All of it is true: a buried chest nobody had marked, a den of the season's rarest beasts, a
## great fish and when it rises, what the merchant would pay well for. Dens stay on the maps (`marks`) till they are
## cleared or three days have gone. The host's town decides; the others are told. Child of Settlement.

const COST := 3 ## gold for the drink
const DAYS := 3
const DENS := 2 ## at once
const NEAR := 44.0 * 16.0 ## px from a hunter at which the den's beasts are really there
const KINDS: Array[String] = ["chest", "den", "fish", "trade", "chest", "den"]
const COMPASS: Array[String] = ["east", "southeast", "south", "southwest", "west", "northwest", "north", "northeast"]

var town: Settlement
var marks: Array[Dictionary] = [] ## {"at", "id", "until"} and, once they are there, "beasts"
var _told: Dictionary = {} ## townsman's id -> the day he told his
var _last: String = ""
var _look: float = 0.0


func _ready() -> void:
	name = "Rumours"


func _day() -> int:
	return int(get_node(^"/root/GameClock").get(&"day"))


## The bard tells his for nothing, once a day, wherever he is.
static func is_free(m: Townsman) -> bool:
	return m.data.id == &"lucan"


## Would he tell something now, for a drink?
func can_ask(m: Townsman) -> bool:
	if is_free(m):
		return int(_told.get(m.data.id, -1)) != _day()
	return town.is_evening() and int(_told.get(m.data.id, -1)) != _day() and TownPlan.building_at(Home.tile_at(m.knight.position)) == &"tavern"


## The player pays for the drink; the man (on the host's PC) tells. False when he can't pay or has nothing to tell.
func ask(m: Townsman, player: Player) -> bool:
	var coin := Settlement.item(Settlement.COIN)
	var cost := 0 if is_free(m) else COST
	if not can_ask(m) or player.inventory.count_of(coin) < cost:
		return false
	player.inventory.take(coin, cost)
	_told[m.data.id] = _day()
	town.relations.happen(m.data.id, &"drink")
	if Coop.guest():
		Coop.ask(&"rumour", [m.data.id])
	else:
		tell(m)
	return true


func tell(m: Townsman) -> void:
	_told[m.data.id] = _day()
	if not is_free(m):
		(town.folk[&"bart"] as Settlement.Person).gold += COST
	m.person.happy = minf(m.person.happy + 3.0, 100.0)
	var words := make()
	town.talk.say(m, words, "", 5.0)
	Coop.tell(&"rumours", [marks_told()])


## Something true and new. One kind after another is tried.
func make(only: String = "") -> String:
	var kinds: Array = KINDS.duplicate() if only == "" else [only]
	kinds.shuffle()
	kinds.sort_custom(func(a: String, b: String) -> bool: return a != _last and b == _last)
	for kind: String in kinds:
		var words := ""
		match kind:
			"chest":
				words = _chest()
			"den":
				words = _den()
			"fish":
				words = _fish()
			"trade":
				words = _trade()
		if words != "":
			_last = kind
			return words
	return "No news today, my friend. Only bad weather."


static func way_to(at: Vector2) -> String:
	return COMPASS[posmod(roundi((at - TownPlan.SQUARE * 16.0).angle() / (PI / 4.0)), 8)]


func _chest() -> String:
	var treasure := get_tree().get_first_node_in_group(&"treasure") as BuriedTreasure
	if treasure == null or treasure.marks.size() >= treasure.max_marks + 2:
		return ""
	var at := treasure.bury()
	return "" if at == Vector2.INF else "There is gold in the ground to the %s. Look at your map!" % way_to(at)


func _den() -> String:
	var spawner := get_tree().get_first_node_in_group(&"monster_spawner") as MonsterSpawner
	var wilds := Wilds.of(get_tree())
	if spawner == null or wilds == null or marks.size() >= DENS or spawner.species.is_empty():
		return ""
	var by_number: Array = range(spawner.species.size()) # the rarest kinds the season has
	by_number.sort_custom(func(a: int, b: int) -> bool: return spawner.counts[a] < spawner.counts[b])
	var kind: MonsterData = spawner.species[by_number[randi() % mini(2, by_number.size())]]
	for tries in 80:
		var at := (TownPlan.SQUARE + Vector2.RIGHT.rotated(randf() * TAU) * randf_range(75.0, 170.0)) * 16.0
		if TownPlan.TOWN.grow(24).has_point(Home.tile_at(at)) or not wilds.is_open(at) or Fort.enclosed(get_tree(), at):
			continue
		marks.append({"at": at.round(), "id": kind.id, "until": _day() + DAYS})
		return "I saw %s tracks to the %s. Be careful!" % [kind.display_name.to_lower(), way_to(at)]
	return ""


func _fish() -> String:
	var lake := load("res://data/fishing/areas/lake.tres") as WaterAreaData
	var all: Array[FishData] = []
	for table: FishTable in [lake.shallow, lake.medium, lake.deep]:
		for f in table.fish:
			if f.rarity >= FishData.Rarity.RARE and not f in all:
				all.append(f)
	if all.is_empty():
		return ""
	var fish := all[randi() % all.size()]
	var when: String = {&"day": "by day", &"dusk": "at dusk", &"night": "by night"}.get(fish.active_phases[0], "all day") if not fish.active_phases.is_empty() else "all day"
	return "You can catch a %s in the lake %s." % [fish.display_name.to_lower(), when]


func _trade() -> String:
	var shop: Settlement.Person = town.folk[&"jocelin"]
	var best: Array = []
	var spawner := get_tree().get_first_node_in_group(&"monster_spawner") as MonsterSpawner
	for kind in spawner.species if spawner else []:
		for it: ItemData in kind.drop_items:
			if it.id != Settlement.COIN and town.offer(it.id) >= 6 and int(shop.wares.get(it.id, 0)) < Settlement.STALL_STACK:
				best.append(it)
	if best.is_empty():
		return ""
	var it: ItemData = best[randi() % best.size()]
	return "Jocelin pays %d coins for %s. I told you nothing!" % [town.offer(it.id), it.display_name.to_lower()]


# ---------------------------------------------------------------- the dens

func _process(delta: float) -> void:
	if Coop.guest():
		return
	_look -= delta
	if _look > 0.0:
		return
	_look = 1.0
	var were := marks.size()
	for m: Dictionary in marks.duplicate():
		if m.has("beasts"):
			if not (m["beasts"] as Array).any(func(b: Variant) -> bool: return is_instance_valid(b) and (b as Monster).state != Monster.State.DEAD):
				marks.erase(m)
		elif _day() >= int(m["until"]):
			marks.erase(m)
		else:
			for p in Coop.players(get_tree()):
				if p.global_position.distance_to(m["at"]) < NEAR and not m.has("beasts"):
					_fill(m)
	if marks.size() != were:
		Coop.tell(&"rumours", [marks_told()])


func _fill(m: Dictionary) -> void:
	var spawner := get_tree().get_first_node_in_group(&"monster_spawner") as MonsterSpawner
	var i := -1
	for k in spawner.species.size():
		i = k if spawner.species[k].id == m["id"] else i
	if i < 0: # their season is over
		marks.erase(m)
		return
	var beasts: Array = []
	for tries in 60:
		if beasts.size() >= maxi(spawner.pack_sizes[i], 1) + 2:
			break
		var at: Vector2 = (m["at"] as Vector2) + Vector2(randf_range(-70, 70), randf_range(-55, 55))
		if spawner.is_free(at):
			beasts.append(spawner.spawn(spawner.species[i], at))
	if not beasts.is_empty():
		m["beasts"] = beasts


func marks_told() -> Array:
	return marks.map(func(m: Dictionary) -> Array: return [m["at"], m["id"], m["until"]])


func take_marks(all: Array) -> void:
	marks.clear()
	for m: Array in all:
		marks.append({"at": m[0], "id": m[1], "until": m[2]})


func save_state() -> Dictionary:
	return {"marks": marks_told(), "told": _told}


func load_state(state: Dictionary) -> void:
	take_marks(state.get("marks", []))
	_told = (state.get("told", {}) as Dictionary).duplicate()
