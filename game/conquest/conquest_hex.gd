class_name ConquestHex
extends RefCounted
## The hexagons of the board. A tile is Vector2i(column, row), pointed at the top; odd rows stand half a tile to the right
## ("odd-r"). Distances are worked out in cube coordinates. No occupancy here: that is ConquestNav's.

## The six ways as (q, r) steps, for the side at the bottom: forward first.
const WAYS: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, -1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(-1, 1), Vector2i(0, 1)]


static func to_axial(c: Vector2i) -> Vector2i:
	return Vector2i(c.x - (c.y - (c.y & 1)) / 2, c.y)


static func to_tile(a: Vector2i) -> Vector2i:
	return Vector2i(a.x + (a.y - (a.y & 1)) / 2, a.y)


## Tiles from one to the other.
static func gap(a: Vector2i, b: Vector2i) -> int:
	var d := to_axial(a) - to_axial(b)
	return (absi(d.x) + absi(d.y) + absi(d.x + d.y)) / 2


## How far apart their middles are, squared, in whole numbers (neighbours: 4). Finer than `gap`.
static func apart(a: Vector2i, b: Vector2i) -> int:
	var x := (a.x - b.x) * 2 + (a.y & 1) - (b.y & 1)
	var y := a.y - b.y
	return x * x + 3 * y * y


static func beside(c: Vector2i, way: Vector2i) -> Vector2i:
	return to_tile(to_axial(c) + way)


## A step (q, r) turned by so many sixths to the right.
static func turned(by: Vector2i, sixths: int) -> Vector2i:
	for i in sixths:
		by = Vector2i(-by.y, by.x + by.y)
	return by


static func round_(c: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for w in WAYS:
		out.append(beside(c, w))
	return out


## The same tile as the other side sees it. With an even number of rows the board is turned half round, with an odd number it is
## mirrored: either way every tile has its twin and neighbours stay neighbours.
static func opposite(c: Vector2i, board: Vector2i) -> Vector2i:
	return Vector2i(board.x - 1 - c.x if board.y % 2 == 0 else c.x, board.y - 1 - c.y)


## The tiles from `a` toward `b` and on, `long` steps (0: just to `b`); `a` itself is the first of them. On the board or not.
static func line(a: Vector2i, b: Vector2i, long: int = 0) -> Array[Vector2i]:
	var n := gap(a, b)
	if n == 0:
		return [a]
	var from := to_axial(a)
	var by := to_axial(b) - from
	var out: Array[Vector2i] = [a]
	for i in range(1, maxi(long, n) + 1 if long == 0 else long + 1):
		# cube coordinates x 2n, rounded in whole numbers
		var q := _round(from.x * n + by.x * i, n)
		var r := _round(from.y * n + by.y * i, n)
		var s := _round((-from.x - from.y) * n + (-by.x - by.y) * i, n)
		var dq := absi(q * n - (from.x * n + by.x * i))
		var dr := absi(r * n - (from.y * n + by.y * i))
		var ds := absi(s * n - ((-from.x - from.y) * n + (-by.x - by.y) * i))
		if dq > dr and dq > ds:
			q = -r - s
		elif dr > ds:
			r = -q - s
		out.append(to_tile(Vector2i(q, r)))
	return out


static func _round(x: int, n: int) -> int:
	return (2 * x + n) / (2 * n) if 2 * x + n >= 0 else -((-2 * x - n + 2 * n - 1) / (2 * n))
