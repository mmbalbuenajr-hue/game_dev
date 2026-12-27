class_name ConquestSynergies
extends RefCounted
## Which bonuses an army has: by faction and by class (different figurines count, the same one twice counts once: ConquestRules.duplicates_count), and by how it stands.

const FORMATIONS: Array[StringName] = [&"shield_wall", &"bodyguard", &"bow_line", &"wedge"]


## For each bonus with anybody in it: {"synergy", "n", "step" (-1: not yet), "who": indices of army.units}.
static func of(army: ConquestArmy) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for s in ConquestBook.synergies():
		var who: Array[int] = []
		var n := 0
		if s.kind == FigurineSynergy.Kind.FORMATION:
			who = _formation(s.key, army)
			n = who.size()
		else:
			var kinds := {}
			for i in army.units.size():
				var d := ConquestBook.unit(army.units[i]["id"])
				if d and (s.key in d.factions() if s.kind == FigurineSynergy.Kind.FACTION else d.role_name().to_lower() == String(s.key)):
					who.append(i)
					kinds[d.id] = true
			n = who.size() if ConquestBook.rules().duplicates_count else kinds.size()
		if n > 0:
			out.append({"synergy": s, "n": n, "step": s.step_for(n), "who": who})
	return out


## Each unit's bonuses added up: index -> {stat: value}.
static func bonuses(army: ConquestArmy) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for u in army.units:
		out.append({})
	for found in of(army):
		if int(found["step"]) < 0 or (found["synergy"] as FigurineSynergy).bonuses.size() <= int(found["step"]):
			continue
		var s: FigurineSynergy = found["synergy"]
		var give: Dictionary = s.bonuses[found["step"]]
		for i in army.units.size():
			if s.for_all or i in found["who"]:
				for stat: Variant in give:
					out[i][StringName(stat)] = float(out[i].get(StringName(stat), 0.0)) + float(give[stat])
	return out


static func _is(army: ConquestArmy, cell: Vector2i, roles: Array) -> int:
	var i := army.at(cell)
	return i if i >= 0 and ConquestBook.unit(army.units[i]["id"]).role in roles else -1


static func _formation(key: StringName, army: ConquestArmy) -> Array[int]:
	var out: Array[int] = []
	match key:
		&"shield_wall": # three or more fighters on foot side by side
			out = _row(army, [FigurineData.Role.GUARDIAN, FigurineData.Role.WARRIOR, FigurineData.Role.SPEARMAN], 3)
		&"bow_line": # three or more archers side by side
			out = _row(army, [FigurineData.Role.ARCHER], 3)
		&"bodyguard": # a commander with three or more round him
			for i in army.units.size():
				if ConquestBook.unit(army.units[i]["id"]).role != FigurineData.Role.COMMANDER:
					continue
				var ring: Array[int] = [i]
				for c in ConquestHex.round_(_tile(army, i)):
					var j := _at(army, c)
					if j >= 0:
						ring.append(j)
				if ring.size() >= 4:
					for j in ring:
						if not j in out:
							out.append(j)
		&"wedge": # a rider with a figurine behind him on each side
			for i in army.units.size():
				if ConquestBook.unit(army.units[i]["id"]).role != FigurineData.Role.CAVALRY:
					continue
				var c := _tile(army, i)
				var three: Array[int] = [i, _at(army, ConquestHex.beside(c, Vector2i(-1, 1))), _at(army, ConquestHex.beside(c, Vector2i(0, 1)))]
				if three.min() >= 0:
					for j in three:
						if not j in out:
							out.append(j)
	return out


## Neighbours are looked for on the board itself: which tiles touch depends on the row.
static func _tile(army: ConquestArmy, i: int) -> Vector2i:
	return ConquestDeployment.on_board(army.units[i]["cell"], 0, ConquestBook.rules())


static func _at(army: ConquestArmy, tile: Vector2i) -> int:
	return army.at(ConquestDeployment.own_cell(tile, 0, ConquestBook.rules()))


static func _row(army: ConquestArmy, roles: Array, least: int) -> Array[int]:
	var out: Array[int] = []
	var rules := ConquestBook.rules()
	for y in rules.deploy_rows:
		var line: Array[int] = []
		for x in rules.board.x + 1:
			var i := _is(army, Vector2i(x, y), roles)
			if i >= 0:
				line.append(i)
				continue
			if line.size() >= least:
				out.append_array(line)
			line = []
	return out
