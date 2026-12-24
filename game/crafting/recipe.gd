class_name Recipe
extends Resource
## Something made at a crafting station (data/recipes/<id>.tres, designer-editable): the item, how
## many, and the materials it takes (ingredients[i] x amounts[i]).

@export var id: StringName
@export var result: ItemData
@export var result_count: int = 1
@export var ingredients: Array[ItemData] = []
@export var amounts: PackedInt32Array = PackedInt32Array()
## Where it is made (&"workbench").
@export var station: StringName = &"workbench"
## Group it is listed under at the station (the armor set's name, e.g. "Slimeguard").
@export var category: String = ""
## Off: kept in data/ but not offered at the station (the armour sets are switched off for now).
@export var enabled: bool = true


func amount(i: int) -> int:
	return amounts[i] if i < amounts.size() else 1


## True if the inventory holds every ingredient.
func can_craft(inventory: Inventory) -> bool:
	for i in ingredients.size():
		if inventory.count_of(ingredients[i]) < amount(i):
			return false
	return true


## Takes the ingredients and adds the result. False (and nothing changes) without the materials
## or without room for the result.
func craft(inventory: Inventory) -> bool:
	if not can_craft(inventory):
		return false
	for i in ingredients.size():
		inventory.take(ingredients[i], amount(i))
	if not inventory.has_room(result, result_count):
		for i in ingredients.size():
			inventory.add(ingredients[i], amount(i))
		return false
	inventory.add(result, result_count)
	return true
