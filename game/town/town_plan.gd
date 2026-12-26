class_name TownPlan
extends RefCounted
## The town as it stands on the first day: walls, streets, buildings and what is in them. Tiles; places inside a
## building count from its north-west corner. Everything is made of ordinary pieces (Fort, Home), so he can take any
## of it down, move it and build more. tools/town_layout.gd clears the forest and lays the streets for it: run it
## again after moving things. (Raise Fort.TOWN_PLAN when the walls move.)

## A tight little town: the houses stand in rows, wall by wall (a tile between them), each row's front (its south wall,
## on one of ROWS) on its own lane, the next row's backs across it. Round them, inside the walls: the quarry, the pens and the
## pond in the north, the fields in the south-west, the market in the south. At least CLEAR tiles from a house to the log walls.

const VERSION := 3 ## raise it when buildings move: older games then get the new town (Home.load_state)
const TOWN := Rect2i(98, 50, 74, 92) ## the log walls included
const CLEAR := 4
const ROWS: Array[int] = [76, 86, 89, 105, 122, 128]
const SQUARE := Vector2(154, 111) ## the middle of the square, by the fire
const STABLE := Rect2i(143, 111, 8, 9) ## the stable (Stable) and the ground before it: kept clear
const NEST := Rect2i(135, 111, 7, 6) ## the griffin's nest: kept clear
const FIELD := Rect2i(138, 95, 6, 6) ## his own field
## The farmer's fields.
const FIELDS: Array[Rect2i] = [Rect2i(104, 128, 22, 6), Rect2i(104, 135, 22, 4)]
## Beaten earth: [from, to, half width], in tile corners. (The paths to the doors come by themselves.)
const STREETS: Array = [
	[Vector2(98, 109), Vector2(172, 109), 1.7], [Vector2(129, 50), Vector2(129, 132), 1.5], [Vector2(154, 103), Vector2(154, 142), 2.0],
	[Vector2(103, 91.6), Vector2(129, 91.6), 1.1], [Vector2(129, 88.6), Vector2(167, 88.6), 1.1], [Vector2(129, 132), Vector2(167, 132), 1.3], [Vector2(103, 78.6), Vector2(129, 78.6), 1.0],
	[Vector2(154, 110.5), Vector2(154.2, 110.5), 4.6], [Vector2(162, 113), Vector2(164.5, 113), 3.4], [Vector2(155, 110), Vector2(162, 113), 1.2],
	[Vector2(154, 111), Vector2(143, 112), 1.2], [Vector2(151, 109), Vector2(144, 104), 1.2], [Vector2(141, 88), Vector2(141, 95), 1.0],
	[Vector2(103, 125.2), Vector2(129, 125.2), 1.1], [Vector2(102.5, 78.6), Vector2(102.5, 125), 0.8], [Vector2(167, 76), Vector2(167, 109), 0.9],
	[Vector2(105, 59), Vector2(107, 63), 3.8], [Vector2(107, 63), Vector2(109, 66.6), 1.2], [Vector2(109, 66.6), Vector2(129, 66.6), 0.9], [Vector2(113.5, 66.6), Vector2(113.5, 78), 0.5],
	[Vector2(129, 72), Vector2(148, 72), 1.0], [Vector2(148, 64.6), Vector2(148, 76), 0.9], [Vector2(148, 64.6), Vector2(167, 64.6), 1.0], [Vector2(148, 76), Vector2(167, 76), 0.9],
	[Vector2(160, 136), Vector2(165, 136), 2.6], [Vector2(137, 136.4), Vector2(148, 136.4), 2.2],
	[Vector2(146.5, 118), Vector2(154, 118), 1.2],
]
const PLANKS := &"plank_floor"
const FLAGS := &"stone_floor"
## Each: rect (walls included), doors and windows in its walls, inner walls ("inner": [tiles], "inner_doors"),
## floor, and its things: [what, tile, turn]. "name" shows on the map. "look": its walls ("" logs, "stone_", "daub_"),
## "roof": see Home._cover.
const BUILDINGS: Dictionary = {
	&"smithy": {"look": "stone_", "roof": [&"shingle", "east", false], "name": "SMITHY", "rect": Rect2i(131, 76, 15, 11), "doors": [Vector2i(5, 10), Vector2i(6, 10)], "windows": [Vector2i(2, 10), Vector2i(8, 10), Vector2i(12, 10)],
		"inner_x": 10, "inner_door": 7, "floor": FLAGS, "floor_right": PLANKS, "things": [
		["forge", Vector2i(2, 1), 0], ["fuel_bin", Vector2i(7, 1), 0], ["anvil", Vector2i(3, 4), 0], ["bucket", Vector2i(6, 4), 0], ["barrel", Vector2i(1, 1), 0],
		["weapon_rack", Vector2i(1, 7), 0], ["armour_stand", Vector2i(8, 4), 0], ["sword_barrel", Vector2i(1, 5), 0], ["crate", Vector2i(1, 9), 0], ["grain_sacks", Vector2i(8, 9), 0],
		["single_bed", Vector2i(12, 1), 0], ["chest", Vector2i(12, 5), 0], ["candle_stand", Vector2i(11, 1), 0], ["round_table", Vector2i(12, 7), 0], ["stool", Vector2i(12, 6), 0],
		["trade_sign", Vector2i(4, 10), 1], ["wall_torch", Vector2i(7, 10), 0]]},
	&"wat": {"look": "", "roof": [&"board", "gable", false], "name": "WOODCUTTER", "rect": Rect2i(157, 120, 9, 9), "doors": [Vector2i(4, 8)], "windows": [Vector2i(2, 8), Vector2i(6, 8)], "floor": PLANKS, "things": [
		["single_bed", Vector2i(1, 1), 0], ["wardrobe", Vector2i(4, 1), 0], ["candle_stand", Vector2i(3, 1), 0], ["round_table", Vector2i(6, 4), 0], ["stool", Vector2i(5, 4), 0],
		["log_stack", Vector2i(1, 7), 0], ["rug_small", Vector2i(3, 5), 0], ["trade_sign", Vector2i(7, 8), 5]]},
	&"perrin": {"look": "daub_", "roof": [&"thatch", "long", false], "name": "FISHERMAN", "rect": Rect2i(147, 78, 9, 9), "doors": [Vector2i(4, 8)], "windows": [Vector2i(2, 8), Vector2i(6, 8)], "floor": PLANKS, "things": [
		["single_bed", Vector2i(6, 1), 0], ["chest", Vector2i(2, 1), 0], ["candle_stand", Vector2i(5, 1), 0], ["barrel", Vector2i(1, 1), 0], ["round_table", Vector2i(1, 5), 0],
		["stool", Vector2i(3, 5), 0], ["keg", Vector2i(6, 7), 0], ["trade_sign", Vector2i(7, 8), 4]]},
	&"hob": {"look": "stone_", "roof": [&"board", "gable", false], "name": "MINER", "rect": Rect2i(104, 69, 9, 8), "doors": [Vector2i(4, 7)], "windows": [Vector2i(2, 7), Vector2i(6, 7)], "floor": PLANKS, "things": [
		["single_bed", Vector2i(1, 1), 0], ["chest", Vector2i(4, 1), 0], ["candle_stand", Vector2i(3, 1), 0], ["round_table", Vector2i(6, 3), 0], ["stool", Vector2i(5, 3), 0],
		["crate", Vector2i(7, 6), 0], ["barrel", Vector2i(1, 6), 0], ["trade_sign", Vector2i(7, 7), 6]]},
	&"farm": {"look": "daub_", "roof": [&"thatch", "gable", false], "name": "FARMSTEAD", "rect": Rect2i(104, 114, 10, 9), "doors": [Vector2i(5, 8)], "windows": [Vector2i(2, 8), Vector2i(7, 8)], "floor": PLANKS, "things": [
		["single_bed", Vector2i(1, 1), 0], ["wardrobe", Vector2i(4, 1), 0], ["candle_stand", Vector2i(3, 1), 0], ["churn", Vector2i(8, 1), 0], ["round_table", Vector2i(6, 4), 0],
		["stool", Vector2i(5, 4), 0], ["basket", Vector2i(1, 7), 0], ["grain_sacks", Vector2i(7, 7), 0], ["trade_sign", Vector2i(8, 8), 3]]},
	&"granary": {"look": "", "roof": [&"board", "long", false], "name": "GRANARY", "rect": Rect2i(115, 115, 10, 8), "doors": [Vector2i(5, 7), Vector2i(4, 7)], "windows": [Vector2i(2, 7), Vector2i(7, 7)], "floor": PLANKS, "things": [
		["grain_bin", Vector2i(1, 1), 0], ["grain_bin", Vector2i(5, 1), 0], ["grain_sacks", Vector2i(1, 4), 0], ["veg_crate", Vector2i(1, 6), 0], ["barrel", Vector2i(8, 4), 0],
		["basket", Vector2i(7, 6), 0], ["candle_stand", Vector2i(4, 1), 0], ["trade_sign", Vector2i(3, 7), 10]]},
	&"lodge": {"look": "", "roof": [&"thatch", "long", true], "name": "HUNTER'S LODGE", "rect": Rect2i(117, 81, 10, 9), "doors": [Vector2i(5, 8)], "windows": [Vector2i(2, 8), Vector2i(7, 8)], "floor": PLANKS, "things": [
		["single_bed", Vector2i(7, 1), 0], ["chest", Vector2i(1, 1), 0], ["hide_rack", Vector2i(3, 1), 0], ["candle_stand", Vector2i(6, 1), 0], ["bear_rug", Vector2i(2, 3), 0],
		["round_table", Vector2i(1, 5), 0], ["stool", Vector2i(3, 5), 0], ["sword_barrel", Vector2i(8, 7), 0], ["trade_sign", Vector2i(8, 8), 7]]},
	&"apothecary": {"look": "stone_", "roof": [&"shingle", "gable", false], "name": "APOTHECARY", "rect": Rect2i(104, 81, 12, 9), "doors": [Vector2i(5, 8)], "windows": [Vector2i(2, 8), Vector2i(8, 8)], "floor": PLANKS, "things": [
		["alchemy_table", Vector2i(1, 1), 0], ["bookshelf", Vector2i(5, 1), 0], ["single_bed", Vector2i(9, 1), 0], ["chest", Vector2i(9, 5), 0], ["candle_stand", Vector2i(8, 1), 0],
		["potted_herb", Vector2i(1, 7), 0], ["potted_herb", Vector2i(2, 7), 0], ["cauldron", Vector2i(1, 4), 0], ["desk", Vector2i(7, 7), 0], ["books", Vector2i(4, 4), 0], ["trade_sign", Vector2i(7, 8), 8]]},
	&"tam": {"look": "daub_", "roof": [&"shingle", "long", false], "name": "LAMPLIGHTER", "rect": Rect2i(114, 69, 9, 8), "doors": [Vector2i(4, 7)], "windows": [Vector2i(2, 7), Vector2i(6, 7)], "floor": PLANKS, "things": [
		["single_bed", Vector2i(6, 1), 0], ["fuel_bin", Vector2i(1, 1), 0], ["chest", Vector2i(3, 1), 0], ["candle_stand", Vector2i(5, 1), 0], ["round_table", Vector2i(1, 4), 0],
		["stool", Vector2i(3, 4), 0], ["crate", Vector2i(1, 6), 0], ["trade_sign", Vector2i(7, 7), 9]]},
	&"tavern": {"look": "", "roof": [&"thatch", "east", true], "name": "TIPSY STAG TAVERN", "rect": Rect2i(110, 94, 17, 12), "doors": [Vector2i(5, 11), Vector2i(6, 11)], "windows": [Vector2i(2, 11), Vector2i(8, 11), Vector2i(13, 11)],
		"inner_x": 12, "inner_door": 8, "floor": PLANKS, "floor_right": PLANKS, "things": [
		["kitchen", Vector2i(1, 1), 0], ["counter", Vector2i(7, 1), 0], ["keg", Vector2i(9, 3), 0], ["table", Vector2i(1, 5), 0], ["table", Vector2i(7, 6), 0],
		["chair", Vector2i(2, 4), 0], ["chair", Vector2i(3, 4), 0], ["chair", Vector2i(2, 7), 2], ["chair", Vector2i(3, 7), 2], ["chair", Vector2i(8, 5), 0], ["chair", Vector2i(9, 5), 0],
		["chair", Vector2i(8, 8), 2], ["chair", Vector2i(9, 8), 2], ["stool", Vector2i(5, 6), 0], ["stool", Vector2i(5, 8), 0], ["keg", Vector2i(10, 10), 0], ["barrel", Vector2i(9, 10), 0], ["stool", Vector2i(6, 4), 0],
		["single_bed", Vector2i(13, 1), 0], ["chest", Vector2i(13, 5), 0], ["candle_stand", Vector2i(15, 1), 0], ["crate", Vector2i(15, 9), 0], ["grain_sacks", Vector2i(13, 10), 0],
		["trade_sign", Vector2i(4, 11), 0], ["wall_torch", Vector2i(7, 11), 0]]},
	&"trading": {"look": "daub_", "roof": [&"shingle", "east", true], "name": "TRADING POST", "rect": Rect2i(136, 120, 14, 9), "doors": [Vector2i(4, 8), Vector2i(5, 8)], "windows": [Vector2i(2, 8), Vector2i(7, 8), Vector2i(11, 8)],
		"inner_x": 9, "inner_door": 6, "floor": PLANKS, "floor_right": PLANKS, "things": [
		["dresser", Vector2i(1, 1), 0], ["wardrobe", Vector2i(4, 1), 0], ["shop_counter", Vector2i(2, 4), 0], ["crate", Vector2i(8, 1), 0], ["crate", Vector2i(8, 2), 1], ["barrel", Vector2i(7, 1), 0],
		["basket", Vector2i(1, 7), 0], ["candle_stand", Vector2i(7, 4), 0], ["single_bed", Vector2i(11, 1), 0], ["chest", Vector2i(11, 5), 0], ["candle_stand", Vector2i(10, 1), 0],
		["trade_sign", Vector2i(3, 8), 2], ["wall_torch", Vector2i(6, 8), 0]]},
	&"hodge": {"look": "", "roof": [&"thatch", "gable", false], "name": "HERDSMAN", "rect": Rect2i(157, 78, 9, 9), "doors": [Vector2i(4, 8)], "windows": [Vector2i(2, 8), Vector2i(6, 8)], "floor": PLANKS, "things": [
		["single_bed", Vector2i(1, 1), 0], ["chest", Vector2i(4, 1), 0], ["candle_stand", Vector2i(3, 1), 0], ["churn", Vector2i(7, 1), 0], ["round_table", Vector2i(6, 4), 0],
		["stool", Vector2i(5, 4), 0], ["bucket", Vector2i(1, 7), 0], ["wash_tub", Vector2i(6, 7), 0], ["trade_sign", Vector2i(7, 8), 12]]},
}
## Where a trade's sign hangs now that hung right beside a single door before those were wide (older games).
static func sign_place(at: Vector2i) -> Vector2i:
	for id: StringName in BUILDINGS:
		var b: Dictionary = BUILDINGS[id]
		if (b["doors"] as Array).size() == 1 and at == (b["rect"] as Rect2i).position + (b["doors"][0] as Vector2i) + Vector2i.RIGHT:
			return at + Vector2i(2 if at + Vector2i.RIGHT - (b["rect"] as Rect2i).position in b["windows"] else 1, 0)
	return at


## The pens of the town's animals (Livestock): the fence's ring, its gate, and what stands in it (map tiles).
const PENS: Dictionary = {
	&"cow": {"rect": Rect2i(113, 55, 14, 10), "gate": Vector2i(126, 61), "things": [["cattle_barn", Vector2i(115, 56), 0], ["hay_rack", Vector2i(122, 57), 0], ["water_trough", Vector2i(115, 62), 0]]},
	&"sheep": {"rect": Rect2i(149, 54, 8, 9), "gate": Vector2i(152, 62), "things": [["sheep_fold", Vector2i(150, 55), 0], ["hay_rack", Vector2i(154, 59), 0], ["water_trough", Vector2i(150, 60), 0]]},
	&"goat": {"rect": Rect2i(158, 54, 8, 9), "gate": Vector2i(161, 62), "things": [["goat_shed", Vector2i(159, 55), 0], ["hay_rack", Vector2i(163, 59), 0], ["water_trough", Vector2i(159, 60), 0]]},
	&"pig": {"rect": Rect2i(149, 66, 9, 9), "gate": Vector2i(155, 66), "things": [["pigsty", Vector2i(150, 67), 0], ["feed_trough", Vector2i(155, 70), 0], ["water_trough", Vector2i(150, 72), 0]]},
	&"chicken": {"rect": Rect2i(159, 66, 8, 9), "gate": Vector2i(164, 66), "things": [["chicken_coop", Vector2i(160, 67), 0], ["feed_trough", Vector2i(164, 70), 0], ["water_trough", Vector2i(160, 72), 0]]},
}
## The fence round the farmer's fields: its gates (to the farmhouse, to the market road), a scarecrow in each field and one by the hunter's own.
const FIELD_FENCE := Rect2i(103, 127, 24, 13)
const FIELD_GATES: Array[Vector2i] = [Vector2i(114, 127), Vector2i(126, 134)]
const SCARECROWS: Array[Vector2i] = [Vector2i(109, 130), Vector2i(119, 133), Vector2i(137, 97)]
## Yards and what stands about in the streets: [what, tile, turn].
const YARD: Array = [
	# the quarry
	["ore_seam", Vector2i(101, 54), 0], ["ore_seam", Vector2i(109, 54), 0], ["ore_seam", Vector2i(102, 59), 0], ["crate", Vector2i(110, 62), 0], ["barrel", Vector2i(111, 62), 0],
	# the stockyard
	["stock_rack", Vector2i(158, 134), 0], ["stock_rack", Vector2i(164, 134), 0], ["log_stack", Vector2i(159, 138), 0], ["log_stack", Vector2i(161, 138), 0], ["crate", Vector2i(165, 138), 0],
	["crate", Vector2i(166, 138), 1], ["barrel", Vector2i(167, 138), 0],
	# Wat's yard by the kiln, the weapon rack and the old camp's things
	["chopping_block", Vector2i(166, 117), 0], ["weapon_rack", Vector2i(158, 117), 0], ["sword_barrel", Vector2i(160, 117), 0],
	["crate", Vector2i(163, 93), 1], ["crate", Vector2i(163, 94), 0], ["barrel", Vector2i(163, 95), 0], ["wash_tub", Vector2i(144, 106), 0], ["bucket", Vector2i(143, 105), 0],
	# the market place
	["market_stall", Vector2i(135, 135), 0], ["market_stall", Vector2i(142, 135), 0], ["basket", Vector2i(140, 135), 0], ["barrel", Vector2i(147, 135), 0], ["crate", Vector2i(148, 135), 0],
	# the fisher's frame on the shore
	["fish_rack", Vector2i(174, 104), 0], ["barrel", Vector2i(173, 105), 0], ["crate", Vector2i(174, 106), 0],
	# the tavern's yard
	["barrel", Vector2i(107, 99), 0], ["barrel", Vector2i(108, 99), 0], ["keg", Vector2i(107, 101), 0], ["crate", Vector2i(108, 103), 1],
	# before the houses: somewhere to sit, and what each trade leaves lying about
	["bench", Vector2i(151, 113), 0], ["bench", Vector2i(147, 107), 0], ["bench", Vector2i(158, 107), 0], ["bench", Vector2i(136, 56), 0],
	["bench", Vector2i(109, 77), 0], ["barrel", Vector2i(115, 77), 0], ["stool", Vector2i(116, 77), 0], ["stool", Vector2i(120, 77), 0],
	["potted_herb", Vector2i(105, 90), 0], ["potted_herb", Vector2i(106, 90), 0], ["bench", Vector2i(111, 90), 0], ["potted_herb", Vector2i(115, 90), 0],
	["bench", Vector2i(117, 90), 0], ["hide_rack", Vector2i(124, 90), 0],
	["bench", Vector2i(110, 106), 0], ["bench", Vector2i(119, 106), 0], ["keg", Vector2i(124, 106), 0],
	["weapon_rack", Vector2i(132, 87), 0], ["sword_barrel", Vector2i(134, 87), 0], ["bench", Vector2i(140, 87), 0],
	["fish_rack", Vector2i(147, 87), 0], ["stool", Vector2i(153, 87), 0], ["keg", Vector2i(154, 87), 0], ["grain_sacks", Vector2i(158, 87), 0], ["stool", Vector2i(163, 87), 0],
	["basket", Vector2i(104, 123), 0], ["bench", Vector2i(110, 123), 0], ["grain_sacks", Vector2i(116, 123), 0], ["barrel", Vector2i(123, 123), 0],
	["crate", Vector2i(137, 129), 0], ["crate", Vector2i(138, 129), 1], ["bench", Vector2i(144, 129), 0],
	["log_stack", Vector2i(158, 129), 0], ["stool", Vector2i(163, 129), 0], ["stool", Vector2i(164, 129), 0],
	# light along the streets and by the gates
	["lamp_post", Vector2i(126, 53), 0], ["lamp_post", Vector2i(132, 54), 0], ["lamp_post", Vector2i(127, 68), 0], ["lamp_post", Vector2i(104, 77), 0], ["lamp_post", Vector2i(125, 77), 0],
	["lamp_post", Vector2i(104, 90), 0], ["lamp_post", Vector2i(116, 90), 0], ["lamp_post", Vector2i(127, 93), 0], ["lamp_post", Vector2i(131, 87), 0], ["lamp_post", Vector2i(146, 87), 0], ["lamp_post", Vector2i(156, 87), 0], ["lamp_post", Vector2i(165, 90), 0],
	["lamp_post", Vector2i(104, 106), 0], ["lamp_post", Vector2i(126, 107), 0], ["lamp_post", Vector2i(132, 107), 0], ["lamp_post", Vector2i(144, 108), 0], ["lamp_post", Vector2i(168, 106), 0], ["lamp_post", Vector2i(132, 98), 0],
	["lamp_post", Vector2i(114, 123), 0], ["lamp_post", Vector2i(126, 123), 0], ["lamp_post", Vector2i(127, 130), 0], ["lamp_post", Vector2i(132, 130), 0], ["lamp_post", Vector2i(151, 130), 0], ["lamp_post", Vector2i(151, 138), 0], ["lamp_post", Vector2i(157, 137), 0], ["lamp_post", Vector2i(166, 130), 0],
	["lamp_post", Vector2i(146, 70), 0], ["lamp_post", Vector2i(157, 63), 0], ["lamp_post", Vector2i(158, 75), 0],
]
## The town's gates (cells of the fort) and what else its walls have.
const WALLS := Rect2i(49, 25, 37, 46) ## cells
const TOWERS: Array[Vector2i] = [Vector2i(49, 25), Vector2i(85, 25), Vector2i(49, 70), Vector2i(85, 70), Vector2i(75, 70), Vector2i(78, 70), Vector2i(49, 52), Vector2i(49, 56),
	Vector2i(85, 52), Vector2i(85, 56), Vector2i(62, 25), Vector2i(66, 25)]
const GATES: Array[Vector2i] = [Vector2i(76, 70), Vector2i(77, 70), Vector2i(49, 54), Vector2i(85, 54), Vector2i(64, 25)]
const STAIRS: Array[Vector3i] = [Vector3i(53, 25, Fort.Side.S), Vector3i(83, 25, Fort.Side.S), Vector3i(49, 45, Fort.Side.E), Vector3i(85, 38, Fort.Side.W)]


static func rect_of(building: StringName) -> Rect2i:
	return BUILDINGS[building]["rect"] if BUILDINGS.has(building) else YARDS.get(building, Rect2i())


## Places of work under the open sky.
const YARDS: Dictionary = {&"quarry": Rect2i(101, 53, 11, 12), &"fields": Rect2i(103, 127, 24, 13), &"kilnyard": Rect2i(156, 108, 14, 12), &"shore": Rect2i(172, 100, 9, 9),
	&"stockyard": Rect2i(157, 131, 12, 9), &"market": Rect2i(133, 119, 18, 20), &"pens": Rect2i(112, 53, 56, 23)}


## The building a tile is in (&"" outside).
static func building_at(tile: Vector2i) -> StringName:
	for id: StringName in BUILDINGS:
		if (BUILDINGS[id]["rect"] as Rect2i).has_point(tile):
			return id
	return &""


## The town's ground at a tile corner: 0 beaten earth, 1 grass, -1 not the town's business.
static func ground(at: Vector2) -> int:
	var strayed := at + Vector2(1.15 * sin(at.y * 0.24 + 0.8) + 0.55 * sin(at.y * 0.57 + at.x * 0.13), 1.15 * sin(at.x * 0.21 + 2.1) + 0.55 * sin(at.x * 0.53 - at.y * 0.11))
	var worn := 1.0 + 0.30 * sin(at.x * 0.31 + at.y * 0.23) + 0.18 * sin(at.x * 0.71 - at.y * 0.47) # wider here, a track there
	var wobble := 0.35 * sin(at.x * 1.7 + at.y * 0.9) + 0.25 * sin(at.y * 2.3 - at.x * 0.7)
	for street: Array in STREETS:
		var near := Geometry2D.get_closest_point_to_segment(strayed, street[0], street[1])
		if strayed.distance_to(near) <= maxf(float(street[2]) * worn, 0.8) + (wobble * 2.0 if float(street[2]) > 3.0 else wobble * 0.3):
			return 0
	for id: StringName in BUILDINGS: # from every door down to its street
		var r: Rect2i = BUILDINGS[id]["rect"]
		for door: Vector2i in BUILDINGS[id]["doors"]:
			if Rect2(r.position + door, Vector2(1, 5)).grow_individual(0.4, 0, 0.4, 0).has_point(at):
				return 0
	for id: StringName in PENS: # trodden before the animals' houses, grass everywhere else
		var gate: Vector2i = PENS[id]["gate"]
		if at.distance_to(Vector2(gate) + Vector2(0.5, 0.5)) < 1.2:
			return 0
		for row: Array in PENS[id]["things"]:
			if at.distance_to(Vector2(row[1] as Vector2i) + Vector2(1.4, 1.6)) < 1.7 + wobble:
				return 0
	if Rect2(FIELD).grow(0.1).has_point(at) or Rect2(HomeStarter.HOUSE).grow(-1.0).has_point(at):
		return 0
	for f in FIELDS:
		if Rect2(f).grow(0.1).has_point(at):
			return 0
	for id: StringName in BUILDINGS:
		if Rect2(BUILDINGS[id]["rect"] as Rect2i).grow(-1.0).has_point(at):
			return 0
	return 1 if Rect2(TOWN).grow(1.0).has_point(at) else -1
