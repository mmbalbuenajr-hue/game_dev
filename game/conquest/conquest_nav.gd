class_name ConquestNav
extends RefCounted
## Who stands on which tile (never two on one), and the way from one tile to another.

var size: Vector2i
var _who: PackedInt32Array = PackedInt32Array() # unit id + 1 on each tile


func _init(board: Vector2i) -> void:
	size = board
	_who.resize(board.x * board.y)


func inside(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < size.x and c.y < size.y


func who(c: Vector2i) -> int:
	return _who[c.y * size.x + c.x] - 1 if inside(c) else -1


func is_free(c: Vector2i) -> bool:
	return inside(c) and _who[c.y * size.x + c.x] == 0


func put(id: int, c: Vector2i) -> void:
	_who[c.y * size.x + c.x] = id + 1


func clear(c: Vector2i) -> void:
	_who[c.y * size.x + c.x] = 0


func move(id: int, from: Vector2i, to: Vector2i) -> void:
	clear(from)
	put(id, to)


## A tile's place in the order in which `side` looks at them: twins have the same, so that both sides are treated alike.
func rank(c: Vector2i, side: int) -> int:
	var own := c if side == 0 else ConquestHex.opposite(c, size)
	return own.y * size.x + own.x


## The tiles round `from`, those that lie nearer to `goal` first.
func ways(from: Vector2i, goal: Vector2i, side: int) -> Array[Vector2i]:
	var keyed: Array[Vector3i] = []
	for n in ConquestHex.round_(from):
		if inside(n):
			keyed.append(Vector3i(ConquestHex.apart(n, goal) * 1024 + rank(n, side), n.x, n.y))
	keyed.sort()
	var out: Array[Vector2i] = []
	for k in keyed:
		out.append(Vector2i(k.y, k.z))
	return out


## The next tile on the shortest way to within `reach` of `goal`; `from` itself if it is there or can get no nearer.
func step(from: Vector2i, goal: Vector2i, reach: int, side: int) -> Vector2i:
	if ConquestHex.gap(from, goal) <= reach:
		return from
	var first := {from: from}
	var line: Array[Vector2i] = [from]
	var best := from
	var least := ConquestHex.apart(from, goal)
	var i := 0
	while i < line.size():
		var c := line[i]
		i += 1
		for n in ways(c, goal, side):
			if first.has(n) or not is_free(n):
				continue
			first[n] = n if c == from else first[c]
			if ConquestHex.gap(n, goal) <= reach:
				return first[n]
			var g := ConquestHex.apart(n, goal)
			if g < least:
				least = g
				best = n
			line.append(n)
	return first[best]


## How many steps to within `reach` of it (99: no way there).
func steps_to(from: Vector2i, goal: Vector2i, reach: int) -> int:
	if ConquestHex.gap(from, goal) <= reach:
		return 0
	var far := {from: 0}
	var line: Array[Vector2i] = [from]
	var i := 0
	while i < line.size():
		var c := line[i]
		i += 1
		for n in ConquestHex.round_(c):
			if far.has(n) or not is_free(n):
				continue
			far[n] = int(far[c]) + 1
			if ConquestHex.gap(n, goal) <= reach:
				return far[n]
			line.append(n)
	return 99


## A free tile beside `goal` (or up to `reach` away), the nearest to `from`; (-1, -1) if there is none.
func free_by(goal: Vector2i, from: Vector2i, side: int, reach: int = 1) -> Vector2i:
	var best := Vector2i(-1, -1)
	var least := 1 << 40
	for y in range(maxi(goal.y - reach, 0), mini(goal.y + reach, size.y - 1) + 1):
		for x in size.x:
			var c := Vector2i(x, y)
			var g := ConquestHex.gap(c, goal)
			if g < 1 or g > reach or not is_free(c):
				continue
			var score := g * 1000000 + ConquestHex.apart(c, from) * 1024 + rank(c, side)
			if score < least:
				least = score
				best = c
	return best
