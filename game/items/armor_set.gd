class_name ArmorSet
extends Resource
## A matching set of armor (data/sets/<id>.tres): wearing 2, 3 or all 5 of its pieces gives bonuses
## on top of the pieces' own stats. Bonus keys: the five gear stats (precision, defense, offense,
## endurance, mobility) and max_health, max_stamina, health_regen (per second), stamina_regen
## (per second), strike_<type> (extra damage of that type on every hit).

@export var id: StringName
@export var display_name: String = ""
@export var pieces: Array[ItemData] = []
## The sword and the shield that go with it (they don't count as pieces).
@export var weapons: Array[ItemData] = []
## Its weapons of the later classes by id (data/items/<id>.tres): loaded only when somebody asks (`arms`), there are more than two hundred.
@export var more_weapons: PackedStringArray = PackedStringArray()
## Its element (Elements), &"" = none; a line about it; its place in the armoury (Armoury; 0: not in it).
@export var element: StringName = &""
@export_multiline var about: String = ""
@export var order: int = 0
## Pieces worn -> {stat: amount}, e.g. {2: {&"defense": 2}, 3: {...}, 5: {...}}.
@export var bonuses: Dictionary = {}
## One line per tier for the crafting panel, e.g. {2: "+2 Defense"}.
@export var bonus_text: Dictionary = {}


static var _all: Array[ArmorSet] = []


## Every set there is (data/sets/), in the armoury's order.
static func all() -> Array[ArmorSet]:
	if _all.is_empty():
		for file in ResourceLoader.list_directory("res://data/sets/"):
			var s := load("res://data/sets/" + file) as ArmorSet
			if s:
				_all.append(s)
		_all.sort_custom(func(a: ArmorSet, b: ArmorSet) -> bool: return a.order < b.order)
	return _all


static func named(id: StringName) -> ArmorSet:
	for s in all():
		if s.id == id:
			return s
	return null


## Its weapons, one for each weapon class: the sword first (its shield is in `weapons`).
func arms() -> Array[ItemData]:
	var out: Array[ItemData] = weapons.filter(func(w: ItemData) -> bool: return w.slot == ItemData.Slot.PRIMARY)
	for id_ in more_weapons:
		out.append(load("res://data/items/%s.tres" % id_) as ItemData)
	return out


## The set a piece or a weapon belongs to.
static func holding(item: ItemData) -> ArmorSet:
	if not _holding.has(item):
		_holding[item] = null
		for s in all():
			if s.pieces.has(item) or s.weapons.has(item) or s.more_weapons.has(String(item.id) if item else ""):
				_holding[item] = s
				break
	return _holding[item]


static var _holding: Dictionary = {} # item -> its set (asked every frame)


## The bonus stats for wearing `worn` of its pieces (every tier reached adds up).
func bonus_for(worn: int) -> Dictionary:
	var total := {}
	for tier: int in bonuses:
		if worn >= tier:
			var b: Dictionary = bonuses[tier]
			for k: StringName in b:
				total[k] = float(total.get(k, 0.0)) + float(b[k])
	return total
