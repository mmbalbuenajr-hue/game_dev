class_name Recipe
extends Resource
## Something made at a crafting station (data/recipes/<id>.tres, designer-editable): the item, how
## many, and the materials it takes (ingredients[i] x amounts[i]).

@export var id: StringName
@export var result: ItemData
@export var result_count: int = 1
@export var ingredients: Array[ItemData] = []
@export var amounts: PackedInt32Array = PackedInt32Array()
## Food cooked over a fire: game seconds it takes (Cooker).
@export var cook_seconds: float = 0.0
## Where it is made (&"workbench", &"hand"; food: &"kitchen", &"pot", &"stew", &"oven", &"spit", see Cooker).
@export var station: StringName = &"workbench"
## Group it is listed under at the station (the armor set's name, e.g. "Slimeguard").
@export var category: String = ""
## Off: kept in data/ but not offered at the station (the armour sets are switched off for now).
@export var enabled: bool = true
## Only for who has learnt it from this one of the townsfolk (Relations; empty: everybody knows it).
@export var taught_by: StringName = &""


func amount(i: int) -> int:
	return amounts[i] if i < amounts.size() else 1


## How many he carries of an ingredient. One with `any_of` (any fish) counts everything of that food_group.
static func have(inventory: Inventory, item: ItemData) -> int:
	if item.any_of == &"":
		return inventory.count_of(item)
	var n := 0
	for s in inventory.slots:
		if not s.is_empty() and s.item.food_group == item.any_of:
			n += s.count
	return n


## Takes an ingredient out of the bag. Returns what was taken: [[item, count], ...].
static func take(inventory: Inventory, item: ItemData, count: int) -> Array:
	if item.any_of == &"":
		return [[item, inventory.take(item, count)]]
	var out: Array = []
	for i in inventory.slots.size():
		var s := inventory.slots[i]
		if count > 0 and not s.is_empty() and s.item.food_group == item.any_of:
			var n := mini(count, s.count)
			out.append([s.item, n])
			inventory.remove(i, n)
			count -= n
	return out


## True if the inventory holds every ingredient.
func can_craft(inventory: Inventory) -> bool:
	for i in ingredients.size():
		if have(inventory, ingredients[i]) < amount(i):
			return false
	return true


## Takes the ingredients and adds the result. False (and nothing changes) without the materials
## or without room for the result.
func craft(inventory: Inventory) -> bool:
	if not can_craft(inventory):
		return false
	var used: Array = []
	for i in ingredients.size():
		used.append_array(take(inventory, ingredients[i], amount(i)))
	if not inventory.has_room(result, result_count):
		for u: Array in used:
			inventory.add(u[0], u[1])
		return false
	inventory.add(result, result_count)
	return true
