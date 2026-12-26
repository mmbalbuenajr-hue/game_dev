class_name ConquestRecruiter
extends RefCounted
## Puts an army together by itself: for the townsfolk, and for a hunter who can't be bothered. The same seed, the same army.

const R := FigurineData.Role
const MOST := {R.HEALER: 2, R.SUPPORT: 1, R.COMMANDER: 1, R.SUMMONER: 1, R.CONTROLLER: 2, R.TANK: 3, R.ASSASSIN: 2, R.CAVALRY: 2}


## `taste`: faction or role name -> how much more he likes it. `owned`: what he may take ({}: anything).
static func army(seed_: int, rules: ConquestRules, taste: Dictionary = {}, owned: Dictionary = {}) -> ConquestArmy:
	var dice := RandomNumberGenerator.new()
	dice.seed = seed_
	var out: Array[FigurineData] = []
	var points := rules.budget
	while out.size() < rules.max_units:
		var can: Array[FigurineData] = []
		var weights := PackedFloat32Array()
		var front := out.filter(func(d: FigurineData) -> bool: return not _behind(d)).size()
		for d in ConquestBook.units():
			var n := out.count(d)
			if d.cost > points or (d.one_only and n > 0) or (not owned.is_empty() and n >= int(owned.get(d.id, 0))):
				continue
			if out.filter(func(o: FigurineData) -> bool: return o.role == d.role).size() >= int(MOST.get(d.role, 99)):
				continue
			var w := 1.0 + d.cost * 0.35 # (many small ones fill the rows too soon)
			w *= 0.45 if n > 0 else 1.0
			w *= 1.0 + float(taste.get(d.faction, 0.0)) + float(taste.get(StringName(d.role_name().to_lower()), 0.0))
			if out.any(func(o: FigurineData) -> bool: return o.faction == d.faction):
				w *= 1.5 # they belong together
			if _behind(d) == (front * 2 < out.size() + 1): # somebody must stand in front
				w *= 0.25
			can.append(d)
			weights.append(w)
		if can.is_empty():
			break
		var got := can[dice.rand_weighted(weights)]
		out.append(got)
		points -= got.cost
	return place(out, rules, dice)


static func _behind(d: FigurineData) -> bool:
	return d.keeps_back() or d.shoots() or d.role == R.CONTROLLER


## Each where it belongs: who takes blows in front, who shoots and helps behind, riders on the wings.
static func place(who: Array[FigurineData], rules: ConquestRules, dice: RandomNumberGenerator) -> ConquestArmy:
	var a := ConquestArmy.new()
	var line := who.duplicate()
	line.sort_custom(func(x: FigurineData, y: FigurineData) -> bool: return _order(x) < _order(y) if _order(x) != _order(y) else String(x.id) < String(y.id))
	var tilt := dice.randi_range(-1, 1)
	for d: FigurineData in line:
		var row := 0
		if _behind(d):
			row = rules.deploy_rows - 1
		elif d.role in [R.ASSASSIN, R.CAVALRY]:
			row = mini(1, rules.deploy_rows - 1)
		if d.role in [R.COMMANDER, R.CONTROLLER]:
			row = mini(1, rules.deploy_rows - 1)
		var best := Vector2i(-1, -1)
		var least := 1 << 30
		for y in rules.deploy_rows:
			for x in rules.board.x:
				var c := Vector2i(x, y)
				if a.at(c) >= 0:
					continue
				var mid := absi(x * 2 - (rules.board.x - 1) - tilt * 2)
				var score := absi(y - row) * 40 + (rules.board.x * 2 - mid if d.role in [R.CAVALRY, R.ASSASSIN] else mid)
				if score < least:
					least = score
					best = c
		if best.x >= 0:
			a.units.append({"id": d.id, "cell": best})
	return a


static func _order(d: FigurineData) -> int:
	return [0, 2, 7, 6, 5, 1, 9, 8, 10, 11, 4, 3][d.role]
