class_name ConquestArmy
extends RefCounted
## An army on its own rows: figurine id and cell for each. Cells are the owner's own: x from his left, y 0 the row nearest the
## enemy. `to_data` / `from_data`: plain arrays, for saving and for the other player.

var units: Array[Dictionary] = [] ## {"id": StringName, "cell": Vector2i}


static func from_data(data: Array) -> ConquestArmy:
	var a := ConquestArmy.new()
	for u: Variant in data:
		if u is Array and (u as Array).size() == 3:
			a.units.append({"id": StringName(str(u[0])), "cell": Vector2i(int(u[1]), int(u[2]))})
	return a


func to_data() -> Array:
	return units.map(func(u: Dictionary) -> Array: return [String(u["id"]), u["cell"].x, u["cell"].y])


func copy() -> ConquestArmy:
	return ConquestArmy.from_data(to_data())


func at(cell: Vector2i) -> int:
	for i in units.size():
		if units[i]["cell"] == cell:
			return i
	return -1


func count_of(id: StringName) -> int:
	return units.filter(func(u: Dictionary) -> bool: return u["id"] == id).size()


func cost() -> int:
	var sum := 0
	for u in units:
		var d := ConquestBook.unit(u["id"])
		sum += d.cost if d else 0
	return sum
