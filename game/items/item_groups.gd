class_name ItemGroups
extends RefCounted
## How items are grouped and put in order: the pages of the Book of Items, and sorting a bag or a chest
## (Inventory.sort, SortButtons).

enum Group { TOOLS, ARMOR, FOOD, FISH, MATERIALS, HOUSE }
enum By { TYPE, NAME, AMOUNT }

const NAMES := {
	Group.TOOLS: "Weapons and tools", Group.ARMOR: "Armor and jewelry", Group.FOOD: "Food", Group.FISH: "Fish",
	Group.MATERIALS: "Materials", Group.HOUSE: "House and fort",
}


static func of(item: ItemData) -> Group:
	if item.furnishing or item.structure != &"" or item.shelf != &"":
		return Group.HOUSE
	if item.slot in [ItemData.Slot.HEAD, ItemData.Slot.CHEST, ItemData.Slot.LEGS, ItemData.Slot.RING, ItemData.Slot.AMULET]:
		return Group.ARMOR
	if item.kind == ItemData.Kind.TOOL or item.kind == ItemData.Kind.WEAPON:
		return Group.TOOLS
	if item.food_group == &"fish":
		return Group.FISH
	return Group.FOOD if item.kind == ItemData.Kind.FOOD else Group.MATERIALS


## Where it stands inside its group: weapons before shields before tools, meals before makings, helm, chest,
## legs from the top down, seeds after the other materials, the fort after the furniture.
static func rank(item: ItemData) -> int:
	match of(item):
		Group.TOOLS:
			return 2 if item.kind == ItemData.Kind.TOOL else (0 if item.slot == ItemData.Slot.PRIMARY else 1)
		Group.ARMOR:
			return item.slot
		Group.FOOD:
			return 0 if not item.meal.is_empty() else (1 if item.eat_health > 0.0 or item.eat_stamina > 0.0 else 2)
		Group.MATERIALS:
			return 1 if item.kind == ItemData.Kind.SEED else 0
		Group.HOUSE:
			return 0 if item.furnishing else (1 if item.shelf != &"" else 2)
	return 0


static func before(a: ItemData, b: ItemData) -> bool:
	if of(a) != of(b):
		return of(a) < of(b)
	if rank(a) != rank(b):
		return rank(a) < rank(b)
	return _by_name(a, b)


static func _by_name(a: ItemData, b: ItemData) -> bool:
	var c := a.display_name.naturalnocasecmp_to(b.display_name)
	return c < 0 if c != 0 else String(a.id) < String(b.id)


## Is stack `a` to lie before stack `b`?
static func stack_before(a: ItemStack, b: ItemStack, by: By) -> bool:
	if a.item == b.item:
		return a.count > b.count if a.count != b.count else a.wear < b.wear
	match by:
		By.NAME:
			return _by_name(a.item, b.item)
		By.AMOUNT:
			if a.count != b.count:
				return a.count > b.count
	return before(a.item, b.item)
