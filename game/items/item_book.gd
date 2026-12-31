class_name ItemBook
extends Node
## What he knows of things (the Book of Items in the menu): an item is written down once he has carried or
## worn one. Group: item_book; a child of the Bestiary, which saves it along with the monsters.
##
## Where a thing comes from and what it is good for isn't written by hand: prepare() works it out from the
## recipes, monsters, forest objects, crops, seasons, fish and treasure, so new data turns up by itself.
## A thing there is no way to get (the switched-off armour sets) isn't listed.

const ITEMS := "res://data/items/"
const RECIPES := "res://data/recipes/"
const STATIONS := {
	&"workbench": "Workbench", &"hand": "Made by hand", &"kitchen": "Kitchen table", &"pot": "Cooking pot",
	&"stew": "Kitchen pot", &"oven": "Kitchen oven", &"spit": "Kitchen spit",
}
const SEASONS := {&"spring": "Spring", &"summer": "Summer", &"autumn": "Autumn", &"winter": "Winter", &"long_dusk": "The Long Dusk"}
## What the forest's objects are called, by how their names begin.
const OBJECTS := {
	"stump": "Tree stumps", "log": "Fallen logs", "rock": "Rocks", "iron_rock": "Rusty rocks", "boulder": "Boulders", "stones": "Loose stones",
	"pond": "Pond shores", "marshwort": "Pond shores", "cattails": "Reeds", "reeds": "Reeds", "sedge": "Reeds",
	"mushrooms": "Forest floor", "sticks": "Forest floor", "branch": "Forest floor", "grass": "Tall grass", "fern": "Ferns",
}
## What only code hands out.
const ELSEWHERE := {&"charcoal": "Charcoal kiln", &"earthworm": "Mud after rain, with a shovel", &"truffle": "In the ground: a pig smells them", &"nuts": "Squirrels drop them", &"garnet": "In rocks, now and then", &"moonstone": "In rocks, now and then", &"toadstone": "In rocks, now and then", &"lute": "Lucan gives it to a good friend"}

## Everything the book lists, in order.
var items: Array[ItemData] = []

var _known: Dictionary = {} # item id -> true
var _sources: Dictionary = {} # id -> Array of [text, monster id or &""]
var _recipes: Dictionary = {} # id -> Recipe that makes it
var _uses: Dictionary = {} # id -> Array[ItemData] made with it
var _player: Player


func _ready() -> void:
	name = "ItemBook"
	add_to_group(&"item_book")
	_watch.call_deferred()


func _watch() -> void:
	_player = get_tree().get_first_node_in_group(&"player") as Player
	if _player == null:
		return
	_player.inventory.slot_changed.connect(func(i: int) -> void: learn(_player.inventory.get_stack(i).item))
	_player.equipment.changed.connect(func(_slot: ItemData.Slot, item: ItemData) -> void: learn(item))
	_look_through()


func _look_through() -> void:
	for s in _player.inventory.slots:
		learn(s.item)
	for slot: ItemData.Slot in Equipment.SLOTS:
		learn(_player.equipment.get_item(slot))


func learn(item: ItemData) -> void:
	if item:
		_known[item.id] = true


func is_known(id: StringName) -> bool:
	return _known.has(id)


func known_count() -> int:
	var n := 0
	for item in items:
		n += 1 if is_known(item.id) else 0
	return n


## Where one comes from: [text, monster id (&"" if it isn't a monster's)].
func sources(id: StringName) -> Array:
	return _sources.get(id, [])


## How it is made, or null.
func recipe_for(id: StringName) -> Recipe:
	return _recipes.get(id)


func uses(id: StringName) -> Array:
	return _uses.get(id, [])


static func _named(all: Array[ItemData], id: StringName) -> ItemData:
	for item in all:
		if item.id == id:
			return item
	return null


## Reads all the data, once, when the book is first opened.
func prepare() -> void:
	if not items.is_empty():
		return
	var all: Array[ItemData] = []
	for item: ItemData in _all(ITEMS):
		if item.any_of == &"":
			all.append(item)
	for r: Recipe in _all(RECIPES):
		if not r.enabled or r.result == null:
			continue
		if not _recipes.has(r.result.id):
			_recipes[r.result.id] = r
		_from(r.result, STATIONS.get(r.station, String(r.station).capitalize()))
		for part in r.ingredients:
			if part.any_of == &"":
				_use(part, r.result)
			else:
				for item in all:
					if item.food_group == part.any_of:
						_use(item, r.result)
	var bestiary := get_parent() as Bestiary
	for q: Array in GoblinCamps.PLUNDER:
		_from(_named(all, StringName(q[0])), "Plunder in camps")
	for whose: StringName in GoblinCamps.OWN:
		for q: Array in GoblinCamps.OWN[whose]:
			_from(_named(all, StringName(q[0])), "%s, plunder" % GoblinCamps.TITLES[whose])
	_from(_named(all, &"blood_shard"), "Elites, and the plunder of large camps")
	for m in bestiary.kinds if bestiary else ([] as Array[MonsterData]):
		if m.gone:
			continue
		for i in m.drop_items.size():
			if m.drop_items[i]:
				_from(m.drop_items[i], "%s  %d%%" % [m.display_name, roundi(m.drop_chances[i] * 100.0)], m.id)
	for d: AnimalData in _all("res://data/animals/"):
		_from(d.live, "Hodge the herdsman")
		for g: Dictionary in d.gives:
			_from(_named(all, g["item"]), d.display_name)
		if d.fleece > 0.0:
			_from(_named(all, &"wool"), d.display_name)
		for id: StringName in d.butcher:
			_from(_named(all, id), d.display_name)
	_from(_named(all, &"hay"), "Tall grass, with a sickle")
	var by_id := {}
	for item in all:
		by_id[item.id] = item
	var props: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/world/forest_props.json"))
	for prop: Dictionary in props if props is Array else []:
		var called := "Trees" if prop.get("kind", "") == "tree" else "Bushes"
		for begin: String in OBJECTS:
			if String(prop["name"]).begins_with(begin):
				called = OBJECTS[begin]
				break
		for drop: Array in prop.get("drops", []):
			_from(by_id.get(StringName(drop[0])), called)
	for s: SeasonData in _all("res://data/seasons/"):
		var when: String = SEASONS.get(s.id, String(s.id).capitalize())
		for item in s.forage:
			_from(item, "Forest, " + when)
		for item in s.wild_seeds:
			_from(item, "Tall grass, " + when)
	for c: CropData in _all("res://data/crops/"):
		_from(c.harvest_item, "Farm field")
		_from(c.seed_item, "Harvests")
	for f: FishData in _all("res://data/fishing/fish/"):
		_from(f.item, "Fishing" + ("  (rare)" if f.rarity > FishData.Rarity.UNCOMMON else ""))
	for t: TownsmanData in _all(Settlement.FOLK):
		for line in t.makes:
			_from(by_id.get(line["item"]), "%s the %s" % [t.display_name.capitalize(), t.trade.to_lower()])
	for id: StringName in Settlement.FOREIGN:
		_from(by_id.get(id), "The merchant's caravan")
	for id: StringName in ELSEWHERE:
		_from(by_id.get(id), ELSEWHERE[id])
	for item in (load("res://data/world/treasure.tres") as TreasureData).items:
		_from(item, "Buried treasure")
	if _player and _player.start_kit: # what nothing else gives
		for item in _player.start_kit.equipped + _player.start_kit.items:
			if item and not _sources.has(item.id):
				_from(item, "Yours from the start")
	for item in all:
		if _sources.has(item.id) or is_known(item.id):
			items.append(item)
	items.sort_custom(ItemGroups.before)


func _from(item: ItemData, text: String, monster: StringName = &"") -> void:
	if item == null:
		return
	var list: Array = _sources.get_or_add(item.id, [])
	if not list.any(func(s: Array) -> bool: return s[0] == text):
		list.append([text, monster])


func _use(item: ItemData, result: ItemData) -> void:
	var list: Array = _uses.get_or_add(item.id, [])
	if not list.has(result):
		list.append(result)


static func _all(folder: String) -> Array[Resource]:
	var out: Array[Resource] = []
	for file in ResourceLoader.list_directory(folder):
		if file.ends_with(".tres"):
			out.append(load(folder + file))
	return out


func save_state() -> Array:
	return _known.keys()


func load_state(ids: Array) -> void:
	_known.clear()
	for id: Variant in ids:
		_known[StringName(id)] = true
	if _player:
		_look_through()
