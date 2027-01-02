class_name Equipment
extends Node
## What the player wears and holds: three armour slots (each with its main stats) and two weapons.
##   Headgear - Precision, Armor (vest + gauntlets) - Defense and Offense,
##   Leggings (leggings + boots) - Endurance and Mobility, plus Primary and Secondary weapon, and a ring and an amulet
##   from the jeweler (ItemData.charm).

signal changed(slot: ItemData.Slot, item: ItemData)

const SLOTS: Array[ItemData.Slot] = [
	ItemData.Slot.HEAD, ItemData.Slot.CHEST, ItemData.Slot.LEGS, ItemData.Slot.PRIMARY, ItemData.Slot.SECONDARY,
	ItemData.Slot.RING, ItemData.Slot.AMULET,
]

## Sets whose bonuses count: every one in data/sets/ (ArmorSet.all).
@export var armor_sets: Array[ArmorSet] = []

## What a good meal adds while it lasts (Player.meal): counted like a set bonus.
var meal: Dictionary = {}

## What the bard's last song adds while it is in his ears (Player.song).
var song: Dictionary = {}
var whet: Dictionary = {} ## what a fresh edge gives (Player.whet)

var _items: Dictionary = {} # ItemData.Slot -> ItemData


func _ready() -> void:
	for s in ArmorSet.all():
		if not armor_sets.has(s):
			armor_sets.append(s)


func get_item(slot: ItemData.Slot) -> ItemData:
	return _items.get(slot) as ItemData


## Puts an item in its slot. Returns what was there before (null if empty), or the item itself
## if it can't be equipped.
func equip(item: ItemData) -> ItemData:
	if item == null or not item.is_equippable() or not item.slot in SLOTS:
		return item
	var previous := get_item(item.slot)
	_items[item.slot] = item
	changed.emit(item.slot, item)
	return previous


func unequip(slot: ItemData.Slot) -> ItemData:
	var previous := get_item(slot)
	if previous:
		_items.erase(slot)
		changed.emit(slot, null)
	return previous


## Sum of every equipped item's stats: {&"precision": n, &"defense": n, ...}.
func total_stats() -> Dictionary:
	var totals := {}
	for s: StringName in ItemData.STATS:
		totals[s] = 0
	for item: ItemData in _counting():
		for s: StringName in ItemData.STATS:
			totals[s] += item.stat(s)
	var bonus := set_bonus_stats()
	for s: StringName in ItemData.STATS:
		totals[s] += int(bonus.get(s, 0))
	return totals


## What he wears that counts: a shield on his back behind a weapon for both hands doesn't.
func _counting() -> Array:
	var primary := get_item(ItemData.Slot.PRIMARY)
	var both := primary and primary.weapon_class and primary.weapon_class.two_handed
	return _items.values().filter(func(i: ItemData) -> bool: return not (both and i.slot == ItemData.Slot.SECONDARY))


## Does something he wears keep the cold out?
func is_warm() -> bool:
	for slot: ItemData.Slot in SLOTS:
		var item := get_item(slot)
		if item and item.warm:
			return true
	return false


## How many pieces of each armor set are worn: {set id: count}.
func set_counts() -> Dictionary:
	var counts := {}
	for item: ItemData in _items.values():
		if item.armor_set != &"":
			counts[item.armor_set] = int(counts.get(item.armor_set, 0)) + 1
	return counts


## Every active set bonus added up: gear stats and max_health / max_stamina / health_regen /
## stamina_regen.
func set_bonus_stats() -> Dictionary:
	var total := {}
	var counts := set_counts()
	for armor_set: ArmorSet in armor_sets:
		if armor_set == null or not counts.has(armor_set.id):
			continue
		var b := armor_set.bonus_for(int(counts[armor_set.id]))
		for k: StringName in b:
			total[k] = float(total.get(k, 0.0)) + float(b[k])
	for gift: Dictionary in [meal, song, whet] + _charms():
		for k: Variant in gift:
			total[StringName(k)] = float(total.get(StringName(k), 0.0)) + float(gift[k])
	return total


func _charms() -> Array:
	return _items.values().filter(func(i: ItemData) -> bool: return not i.charm.is_empty()).map(func(i: ItemData) -> Dictionary: return i.charm)


## How much of one of the jewels' powers he wears (ItemData.charm), the bard's song counted in.
func charm(power: StringName) -> float:
	var sum := float(song.get(power, 0.0))
	for c: Dictionary in _charms():
		sum += float(c.get(power, c.get(String(power), 0.0)))
	return sum


## Extra damage by type on every hit (strike_fire ...), from jewels and armor sets.
func strikes() -> Dictionary:
	var out := {}
	var counts := set_counts()
	var worn := armor_sets.filter(func(s: ArmorSet) -> bool: return s != null and counts.has(s.id))
	for c: Dictionary in _charms() + worn.map(func(s: ArmorSet) -> Dictionary: return s.bonus_for(int(counts[s.id]))):
		for k: Variant in c:
			if String(k).begins_with("strike_"):
				var type := StringName(String(k).trim_prefix("strike_"))
				out[type] = float(out.get(type, 0.0)) + float(c[k])
	return out


func get_set(set_id: StringName) -> ArmorSet:
	for armor_set: ArmorSet in armor_sets:
		if armor_set and armor_set.id == set_id:
			return armor_set
	return null


func total(stat_name: StringName) -> int:
	return int(total_stats().get(stat_name, 0))


# ---------------------------------------------------------------- saving (SaveGame)


func save_state() -> Dictionary:
	var out := {}
	for slot: int in _items:
		out[slot] = (_items[slot] as ItemData).resource_path
	return out


func load_state(state: Dictionary) -> void:
	for slot in SLOTS:
		unequip(slot)
		if state.has(int(slot)):
			equip(SaveGame.resource(String(state[int(slot)])) as ItemData)
