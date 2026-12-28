class_name ConquestDeployment
extends RefCounted
## What an army may be and where it may stand.

const HOME := 5 ## the row his front stands on when only two play: a battle of more keeps its place among odd and even rows


## "" if one more `id` can stand on `cell`, else why not. `owned`: id -> how many he has ({}: as many as he likes).
static func why_not(army: ConquestArmy, id: StringName, cell: Vector2i, rules: ConquestRules, owned: Dictionary = {}) -> String:
	var d := ConquestBook.unit(id)
	if d == null or d.called_only:
		return "There is no such figurine."
	if not in_zone(cell, rules):
		return "Place it in your own rows."
	if army.at(cell) >= 0:
		return "That tile is taken."
	if army.units.size() >= rules.max_units:
		return "An army has at most %d figurines." % rules.max_units
	if army.cost() + d.cost > rules.budget:
		return "You need %d more points for this." % (army.cost() + d.cost - rules.budget)
	if d.most_in_army > 0 and army.count_of(id) >= d.most_in_army:
		return "Only %s %s in an army." % [["", "one", "two", "three"][mini(d.most_in_army, 3)], d.display_name]
	if not owned.is_empty() and army.count_of(id) >= int(owned.get(id, 0)):
		return "You have no more of these."
	return ""


static func in_zone(cell: Vector2i, rules: ConquestRules) -> bool:
	return Rect2i(0, 0, rules.width(), rules.deploy_rows).has_point(cell)


## All that is wrong with a whole army; empty: it may fight.
static func problems(army: ConquestArmy, rules: ConquestRules, owned: Dictionary = {}) -> Array[String]:
	var out: Array[String] = []
	if army.units.is_empty():
		out.append("Your army is empty.")
	var so_far := ConquestArmy.new()
	for u in army.units:
		var why := why_not(so_far, u["id"], u["cell"], rules, owned)
		if why != "" and not why in out:
			out.append(why)
		so_far.units.append(u)
	return out


## Where a cell of `side`'s own lies on the board: side 0 at the bottom, side 1 opposite. In a battle of more than two `side` is the
## seat, and his rows are the same, only turned (ConquestRules.spots): whoever stand beside each other do so for every seat.
static func on_board(cell: Vector2i, side: int, rules: ConquestRules) -> Vector2i:
	if rules.is_big():
		var spot := rules.spots[side]
		var by := ConquestHex.to_axial(Vector2i(cell.x, HOME + cell.y)) - ConquestHex.to_axial(Vector2i(rules.width() / 2, HOME))
		return ConquestHex.to_tile(ConquestHex.to_axial(Vector2i(spot.y, spot.z)) + ConquestHex.turned(by, spot.x))
	var c := Vector2i(cell.x, rules.board.y - rules.deploy_rows + cell.y)
	return c if side == 0 else ConquestHex.opposite(c, rules.board)


## The other way round: whose own cell a tile of the board is ((-1, -1): not his).
static func own_cell(tile: Vector2i, side: int, rules: ConquestRules) -> Vector2i:
	if rules.is_big():
		for y in rules.deploy_rows:
			for x in rules.width():
				if on_board(Vector2i(x, y), side, rules) == tile:
					return Vector2i(x, y)
		return Vector2i(-1, -1)
	var c := tile if side == 0 else ConquestHex.opposite(tile, rules.board)
	c.y -= rules.board.y - rules.deploy_rows
	return c if in_zone(c, rules) else Vector2i(-1, -1)
