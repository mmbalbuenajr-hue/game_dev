class_name SortButtons
extends RefCounted
## Three small brass buttons that put a bag or a chest in order: by type, by name, by amount (ItemGroups.By).
## Drawn by the panel they stand on (InventoryScreen, StoragePanel); their bottom right corner is `corner`.

const NAMES: Array[String] = ["SORT BY TYPE", "SORT BY NAME", "SORT BY AMOUNT"]
const BUTTON := Vector2(17, 12)
const STEP := 18.0
const WIDTH := 3 * STEP + 4.0
const EDGE := Color("8a6a38")
const EDGE_LIT := Color("ecd08f")
const FACE := Color("2b241b")
const FACE_LIT := Color("4a3a24")
const DARK := Color("0a0908")
const COLORS := {"C": Color("e8dcc0"), "S": Color("a9b0b8"), "R": Color("c4553f"), "G": Color("7fa35a"), "B": Color("a87a4c")}
const PICTURES: Array = [
	["SSS.RRR", "SSS.RRR", "SSS.RRR", ".......", "GGG.BBB", "GGG.BBB", "GGG.BBB"], # four kinds of thing
	[".C...CCC", "C.C....C", "CCC...C.", "C.C..C..", "C.C..CCC"], # A Z
	["CCCCCCCC", "........", "CCCCC...", "........", "CCC.....", "........", "C......."], # from much to little
]

var corner := Vector2.ZERO


func rect(i: int) -> Rect2:
	return Rect2(corner + Vector2(-(3 - i) * STEP, -BUTTON.y), BUTTON)


## Which button is at a point (-1: none).
func at(point: Vector2) -> int:
	for i in 3:
		if rect(i).has_point(point):
			return i
	return -1


func draw(ci: CanvasItem, mouse: Vector2) -> void:
	for i in 3:
		var r := rect(i)
		var lit := r.has_point(mouse)
		ci.draw_rect(r, DARK)
		ci.draw_rect(r.grow(-1), EDGE_LIT if lit else EDGE)
		ci.draw_rect(r.grow(-2), FACE_LIT if lit else FACE)
		var rows: Array = PICTURES[i]
		var from := (r.position + (r.size - Vector2((rows[0] as String).length(), rows.size())) / 2.0).round()
		for y in rows.size():
			for x in (rows[y] as String).length():
				var c: String = rows[y][x]
				if c != ".":
					ci.draw_rect(Rect2(from + Vector2(x, y), Vector2.ONE), COLORS[c])
