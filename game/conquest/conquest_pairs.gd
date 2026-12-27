class_name ConquestPairs
extends RefCounted
## Who goes well with whom (docs/conquest.md "Seeing what belongs together"): what an army has of each bonus, and what one figurine more
## would do for it. Only looks: ConquestSynergies says what counts. Made anew whenever the army changes.

enum Gain { NONE, STARTS, ADDS, COMPLETES } ## nothing (his like stands there already); the first of a kind; one more; one more and a step is reached

var army: ConquestArmy
var found: Array[Dictionary] = [] ## ConquestSynergies.of, those with a step first, then the nearly full ones
var _has: Dictionary = {} # bonus id -> found's row


func _init(of_army: ConquestArmy) -> void:
	army = of_army
	found = ConquestSynergies.of(army)
	for f in found:
		_has[(f["synergy"] as FigurineSynergy).id] = f
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a["step"] != b["step"]:
			return int(a["step"]) > int(b["step"])
		if missing(a) != missing(b):
			return missing(a) < missing(b)
		return ConquestBook.synergies().find(a["synergy"]) < ConquestBook.synergies().find(b["synergy"]))


## How many more it takes for the next step, 0: it is full.
static func missing(f: Dictionary) -> int:
	var s: FigurineSynergy = f["synergy"]
	var next := int(f["step"]) + 1
	return s.steps[next] - int(f["n"]) if next < s.steps.size() else 0


## The bonuses a figurine can count for: his peoples, then his class.
static func of_unit(d: FigurineData) -> Array[FigurineSynergy]:
	var out: Array[FigurineSynergy] = []
	for f in d.factions():
		for s in ConquestBook.synergies():
			if s.kind == FigurineSynergy.Kind.FACTION and s.key == f:
				out.append(s)
	for s in ConquestBook.synergies():
		if s.kind == FigurineSynergy.Kind.ROLE and String(s.key) == d.role_name().to_lower():
			out.append(s)
	return out


static func shared(a: FigurineData, b: FigurineData) -> Array[FigurineSynergy]:
	var his := of_unit(b)
	return of_unit(a).filter(func(s: FigurineSynergy) -> bool: return s in his)


func n_of(id: StringName) -> int:
	return int(_has[id]["n"]) if _has.has(id) else 0


func step_of(id: StringName) -> int:
	return int(_has[id]["step"]) if _has.has(id) else -1


## What one more of `d` does for a bonus of his.
func gain(d: FigurineData, s: FigurineSynergy) -> Gain:
	var n := n_of(s.id)
	if army.count_of(d.id) > 0 and not ConquestBook.rules().duplicates_count or n >= s.steps[-1]:
		return Gain.NONE
	if n + 1 in s.steps:
		return Gain.COMPLETES
	return Gain.ADDS if n > 0 else Gain.STARTS


## The army with one more at `cell` (Vector2i(-99, -99): somewhere, so that only people and class count).
func with(id: StringName, cell: Vector2i = Vector2i(-99, -99)) -> ConquestPairs:
	var more := ConquestArmy.new()
	more.units = army.units.duplicate()
	more.units.append({"id": id, "cell": cell})
	return ConquestPairs.new(more)


## Of these cells, where the way they stand would give a bonus more (or a better one) with him there.
func good_spots(id: StringName, cells: Array[Vector2i]) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for c in cells:
		var then := with(id, c)
		for s in ConquestBook.synergies():
			if s.kind == FigurineSynergy.Kind.FORMATION and then.step_of(s.id) > step_of(s.id):
				out.append(c)
				break
	return out
