class_name FigurineBox
extends RefCounted
## A hunter's own figurines and the armies he has set up (the test board fills it; collecting them comes later). A match only lends them: `lend` marks
## those on the board so that they can't stand on two at once, `give_back` frees them. Nothing here is ever taken away by a match.

signal changed

const ARMIES := 3
var owned: Dictionary = {} ## figurine id -> how many
var armies: Array[ConquestArmy] = []
var chosen: int = 0
var _lent: Dictionary = {}


func _init() -> void:
	for d in ConquestBook.units(): # (till they can be found and won, everybody has some of each)
		owned[d.id] = 1 if d.one_only else 3
	for i in ARMIES:
		armies.append(ConquestArmy.new())


func army() -> ConquestArmy:
	return armies[chosen]


## How many of each he can put on a board now.
func spare() -> Dictionary:
	var out := {}
	for id: StringName in owned:
		out[id] = int(owned[id]) - int(_lent.get(id, 0))
	return out


func add(id: StringName, n: int = 1) -> void:
	owned[id] = maxi(int(owned.get(id, 0)) + n, 0)
	changed.emit()


func lend(a: ConquestArmy) -> void:
	for u in a.units:
		_lent[u["id"]] = int(_lent.get(u["id"], 0)) + 1


func give_back() -> void:
	_lent.clear()
	changed.emit()


func save_state() -> Dictionary:
	var had := {}
	for id: StringName in owned:
		had[String(id)] = owned[id]
	return {"owned": had, "chosen": chosen, "armies": armies.map(func(a: ConquestArmy) -> Array: return a.to_data())}


func load_state(state: Dictionary) -> void:
	_lent.clear()
	if state.is_empty(): # a game from before there were any
		return
	owned.clear()
	for id: Variant in state.get("owned", {}):
		if ConquestBook.unit(StringName(str(id))):
			owned[StringName(str(id))] = int(state["owned"][id])
	chosen = clampi(int(state.get("chosen", 0)), 0, ARMIES - 1)
	var kept: Array = state.get("armies", [])
	for i in mini(kept.size(), ARMIES):
		armies[i] = ConquestArmy.from_data(kept[i])
	changed.emit()
