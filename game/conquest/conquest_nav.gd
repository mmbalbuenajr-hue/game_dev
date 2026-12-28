class_name ConquestNav
extends RefCounted
## Who stands on which tile (never two on one), and the way from one tile to another.

static var _maps: Dictionary = {} # board size -> what never changes on it, worked out once
static var _lock := Mutex.new()

var size: Vector2i
var _near: Array # side -> tile index -> the indices of its neighbours, in that side's order
var _ranks: Array[PackedInt32Array] = [] # each side: every tile's place in its order (more than two players)
var _gaps: PackedByteArray # tiles from one index to another
var _who: PackedInt32Array = PackedInt32Array() # unit id + 1 on each tile
var _shut: Array[PackedInt32Array] = [] # each side: how many walls keep it off a tile


## `turns`: in a battle of more than two, for each side how many sixths it is turned (ConquestRules.spots): each looks at the tiles
## in its own order, forward first, as those at the bottom do. That decides between ways that are equally good.
func _init(board: Vector2i, sides: int = 2, turns: Array[int] = []) -> void:
	size = board
	_who.resize(board.x * board.y)
	for side in sides:
		_shut.append(PackedInt32Array())
		_shut[side].resize(board.x * board.y)
	_lock.lock()
	if not _maps.has(board):
		_maps[board] = _survey(board)
	_near = _maps[board][0]
	_gaps = _maps[board][1]
	if not turns.is_empty():
		_near = []
		for t in turns:
			if not _maps.has([board, t]):
				_maps[[board, t]] = _as_seen(board, t, _maps[board][0][0])
			_near.append(_maps[[board, t]][0])
			_ranks.append(_maps[[board, t]][1])
	_lock.unlock()


## [neighbours, ranks] for a side that is turned so far.
static func _as_seen(board: Vector2i, sixths: int, near: Array) -> Array:
	var keyed: Array[Vector3i] = []
	for y in board.y:
		for x in board.x:
			var own := ConquestHex.turned(ConquestHex.to_axial(Vector2i(x, y)), (6 - sixths) % 6)
			keyed.append(Vector3i(own.y, own.x, y * board.x + x))
	keyed.sort()
	var ranks := PackedInt32Array()
	ranks.resize(keyed.size())
	for i in keyed.size():
		ranks[keyed[i].z] = i
	return [near.map(func(all: PackedInt32Array) -> PackedInt32Array:
		var order := Array(all)
		order.sort_custom(func(a: int, b: int) -> bool: return ranks[a] < ranks[b])
		return PackedInt32Array(order)), ranks]


static func _survey(board: Vector2i) -> Array:
	var n := board.x * board.y
	var near: Array = [[], []]
	var gaps := PackedByteArray()
	gaps.resize(n * n)
	for i in n:
		var c := Vector2i(i % board.x, i / board.x)
		for side in 2:
			var order: Array[int] = []
			for o in ConquestHex.round_(c):
				if Rect2i(Vector2i.ZERO, board).has_point(o):
					order.append(o.y * board.x + o.x)
			if side == 1: # as its twin has them
				order.sort_custom(func(a: int, b: int) -> bool:
					var ta := ConquestHex.opposite(Vector2i(a % board.x, a / board.x), board)
					var tb := ConquestHex.opposite(Vector2i(b % board.x, b / board.x), board)
					return ta.y * board.x + ta.x < tb.y * board.x + tb.x)
			else:
				order.sort()
			near[side].append(PackedInt32Array(order))
		for j in n:
			gaps[i * n + j] = ConquestHex.gap(c, Vector2i(j % board.x, j / board.x))
	return [near, gaps]


## ConquestHex.gap, looked up.
func gap(a: Vector2i, b: Vector2i) -> int:
	return _gaps[(a.y * size.x + a.x) * size.x * size.y + b.y * size.x + b.x]


func inside(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < size.x and c.y < size.y


func who(c: Vector2i) -> int:
	return _who[c.y * size.x + c.x] - 1 if inside(c) else -1


## The units on the tiles round it.
func beside(c: Vector2i) -> PackedInt32Array:
	var out := PackedInt32Array()
	for k: int in _near[0][c.y * size.x + c.x]:
		if _who[k] > 0:
			out.append(_who[k] - 1)
	return out


## `side`: may that side walk there? (-1: only whether somebody stands there)
func is_free(c: Vector2i, side: int = -1) -> bool:
	return inside(c) and _who[c.y * size.x + c.x] == 0 and (side < 0 or _shut[side][c.y * size.x + c.x] == 0)


## A wall that keeps `side` off that tile comes (1) or goes (-1).
func shut(c: Vector2i, side: int, by: int) -> void:
	_shut[side][c.y * size.x + c.x] += by


func is_shut(c: Vector2i, side: int) -> bool:
	return inside(c) and _shut[side][c.y * size.x + c.x] > 0


func put(id: int, c: Vector2i) -> void:
	_who[c.y * size.x + c.x] = id + 1


func clear(c: Vector2i) -> void:
	_who[c.y * size.x + c.x] = 0


func move(id: int, from: Vector2i, to: Vector2i) -> void:
	clear(from)
	put(id, to)


## A tile's place in the order in which `side` looks at them: twins have the same, so that both sides are treated alike.
func rank(c: Vector2i, side: int) -> int:
	if not _ranks.is_empty():
		return _ranks[side][c.y * size.x + c.x]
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
	if gap(from, goal) <= reach:
		return from
	var n := size.x * size.y
	var to := (goal.y * size.x + goal.x) * n
	var first := PackedInt32Array()
	first.resize(n)
	first.fill(-1)
	first[from.y * size.x + from.x] = 0
	var line := PackedInt32Array()
	var best := -1
	var least := ConquestHex.apart(from, goal)
	for c in ways(from, goal, side): # (the first step: whichever leads nearest)
		if is_free(c, side):
			var k := c.y * size.x + c.x
			first[k] = k
			if _gaps[to + k] <= reach:
				return c
			line.append(k)
	var near: Array = _near[side]
	var walls := _shut[side]
	var i := 0
	while i < line.size():
		var k := line[i]
		i += 1
		var far := ConquestHex.apart(Vector2i(k % size.x, k / size.x), goal)
		if far < least:
			least = far
			best = first[k]
		for o: int in near[k]:
			if first[o] >= 0 or _who[o] != 0 or walls[o] > 0:
				continue
			first[o] = first[k]
			if _gaps[to + o] <= reach:
				return Vector2i(first[o] % size.x, first[o] / size.x)
			line.append(o)
	return from if best < 0 else Vector2i(best % size.x, best / size.x)


## How many steps to within `reach` of it (99: no way there).
func steps_to(from: Vector2i, goal: Vector2i, reach: int, side: int) -> int:
	if gap(from, goal) <= reach:
		return 0
	var n := size.x * size.y
	var to := (goal.y * size.x + goal.x) * n
	var far := PackedInt32Array()
	far.resize(n)
	far[from.y * size.x + from.x] = 1
	var line := PackedInt32Array([from.y * size.x + from.x])
	var i := 0
	while i < line.size():
		var k := line[i]
		i += 1
		for o: int in _near[0][k]:
			if far[o] > 0 or _who[o] != 0 or _shut[side][o] > 0:
				continue
			far[o] = far[k] + 1
			if _gaps[to + o] <= reach:
				return far[o] - 1
			line.append(o)
	return 99


## A free tile beside `goal` (or up to `reach` away), the nearest to `from`; (-1, -1) if there is none.
func free_by(goal: Vector2i, from: Vector2i, side: int, reach: int = 1) -> Vector2i:
	var best := Vector2i(-1, -1)
	var least := 1 << 40
	for y in range(maxi(goal.y - reach, 0), mini(goal.y + reach, size.y - 1) + 1):
		for x in size.x:
			var c := Vector2i(x, y)
			var g := ConquestHex.gap(c, goal)
			if g < 1 or g > reach or not is_free(c, side):
				continue
			var score := g * 1000000 + ConquestHex.apart(c, from) * 1024 + rank(c, side)
			if score < least:
				least = score
				best = c
	return best
