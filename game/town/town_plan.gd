class_name TownPlan
extends RefCounted
## The town as it stands on the first day: walls, streets, buildings and what is in them. Tiles; places inside a
## building count from its north-west corner. Everything is made of ordinary pieces (Fort, Home), so he can take any
## of it down, move it and build more. tools/town_layout.gd clears the forest and lays the streets for it: run it
## again after moving things. (Raise Fort.TOWN_PLAN when the walls move.)

const TOWN := Rect2i(100, 74, 72, 68) ## the log walls included
const FIELD := Rect2i(138, 95, 6, 6) ## his own field
## The farmer's fields.
const FIELDS: Array[Rect2i] = [Rect2i(113, 88, 14, 9), Rect2i(113, 100, 14, 6)]
## Beaten earth: [from, to, half width], in tile corners.
const STREETS: Array = [
	[Vector2(100, 109), Vector2(172, 109), 1.7], [Vector2(130.5, 74), Vector2(130.5, 133), 1.4], [Vector2(154, 103), Vector2(154, 142), 2.0],
	[Vector2(154, 110.5), Vector2(154.2, 110.5), 4.6], [Vector2(162, 113), Vector2(164.5, 113), 3.4], [Vector2(155, 110), Vector2(162, 113), 1.2],
	[Vector2(154, 111), Vector2(143, 112), 1.2], [Vector2(151, 109), Vector2(144, 104), 1.2], [Vector2(141, 91.5), Vector2(143, 95), 1.0],
	[Vector2(130, 88.6), Vector2(168, 88.6), 1.1], [Vector2(112, 86), Vector2(131, 86.4), 1.0], [Vector2(106.5, 98.2), Vector2(131, 98.4), 0.9],
	[Vector2(102, 123.2), Vector2(131, 123.2), 1.1], [Vector2(130, 131.6), Vector2(154, 131.6), 1.1], [Vector2(154, 136.6), Vector2(163, 136.6), 1.0],
	[Vector2(106, 80), Vector2(107, 84), 3.6], [Vector2(108, 130), Vector2(110, 132), 4.4], [Vector2(154, 124.2), Vector2(168, 124.2), 1.2], [Vector2(168, 88), Vector2(168, 109), 1.0],
]
const PLANKS := &"plank_floor"
const FLAGS := &"stone_floor"
## Each: rect (walls included), doors and windows in its walls, inner walls ("inner": [tiles], "inner_doors"),
## floor, and its things: [what, tile, turn]. "name" shows on the map.
const BUILDINGS: Dictionary = {
	&"smithy": {"name": "SMITHY", "rect": Rect2i(134, 76, 15, 11), "doors": [Vector2i(5, 10), Vector2i(6, 10)], "windows": [Vector2i(2, 10), Vector2i(8, 10), Vector2i(12, 10)],
		"inner_x": 10, "inner_door": 7, "floor": FLAGS, "floor_right": PLANKS, "things": [
		["forge", Vector2i(2, 1), 0], ["fuel_bin", Vector2i(7, 1), 0], ["anvil", Vector2i(3, 4), 0], ["bucket", Vector2i(6, 4), 0], ["barrel", Vector2i(1, 1), 0],
		["weapon_rack", Vector2i(1, 7), 0], ["armour_stand", Vector2i(8, 4), 0], ["sword_barrel", Vector2i(1, 5), 0], ["crate", Vector2i(1, 9), 0], ["grain_sacks", Vector2i(8, 9), 0],
		["single_bed", Vector2i(12, 1), 0], ["chest", Vector2i(12, 5), 0], ["candle_stand", Vector2i(11, 1), 0], ["round_table", Vector2i(12, 9), 0], ["stool", Vector2i(11, 9), 0],
		["trade_sign", Vector2i(4, 10), 1], ["wall_torch", Vector2i(7, 10), 0]]},
	&"wat": {"name": "WAT'S CABIN", "rect": Rect2i(152, 77, 9, 9), "doors": [Vector2i(4, 8)], "windows": [Vector2i(2, 8), Vector2i(6, 8)], "floor": PLANKS, "things": [
		["single_bed", Vector2i(1, 1), 0], ["wardrobe", Vector2i(4, 1), 0], ["candle_stand", Vector2i(3, 1), 0], ["round_table", Vector2i(6, 4), 0], ["stool", Vector2i(5, 4), 0],
		["log_stack", Vector2i(1, 7), 0], ["rug_small", Vector2i(3, 5), 0], ["trade_sign", Vector2i(5, 8), 5]]},
	&"perrin": {"name": "FISHER'S HOUSE", "rect": Rect2i(162, 77, 9, 9), "doors": [Vector2i(4, 8)], "windows": [Vector2i(2, 8), Vector2i(6, 8)], "floor": PLANKS, "things": [
		["single_bed", Vector2i(6, 1), 0], ["chest", Vector2i(2, 1), 0], ["candle_stand", Vector2i(5, 1), 0], ["barrel", Vector2i(1, 1), 0], ["round_table", Vector2i(1, 5), 0],
		["stool", Vector2i(3, 5), 0], ["keg", Vector2i(6, 7), 0], ["trade_sign", Vector2i(5, 8), 4]]},
	&"hob": {"name": "MINER'S CABIN", "rect": Rect2i(114, 77, 9, 8), "doors": [Vector2i(4, 7)], "windows": [Vector2i(2, 7), Vector2i(6, 7)], "floor": PLANKS, "things": [
		["single_bed", Vector2i(1, 1), 0], ["chest", Vector2i(4, 1), 0], ["candle_stand", Vector2i(3, 1), 0], ["round_table", Vector2i(6, 3), 0], ["stool", Vector2i(5, 3), 0],
		["crate", Vector2i(7, 6), 0], ["barrel", Vector2i(1, 6), 0], ["trade_sign", Vector2i(5, 7), 6]]},
	&"farm": {"name": "FARMSTEAD", "rect": Rect2i(102, 87, 10, 9), "doors": [Vector2i(5, 8)], "windows": [Vector2i(2, 8), Vector2i(7, 8)], "floor": PLANKS, "things": [
		["single_bed", Vector2i(1, 1), 0], ["wardrobe", Vector2i(4, 1), 0], ["candle_stand", Vector2i(3, 1), 0], ["churn", Vector2i(8, 1), 0], ["round_table", Vector2i(6, 4), 0],
		["stool", Vector2i(5, 4), 0], ["basket", Vector2i(1, 7), 0], ["grain_sacks", Vector2i(7, 7), 0], ["trade_sign", Vector2i(6, 8), 3]]},
	&"granary": {"name": "GRANARY", "rect": Rect2i(102, 99, 10, 8), "doors": [Vector2i(5, 7), Vector2i(4, 7)], "windows": [Vector2i(2, 7), Vector2i(7, 7)], "floor": PLANKS, "things": [
		["grain_bin", Vector2i(1, 1), 0], ["grain_bin", Vector2i(5, 1), 0], ["grain_sacks", Vector2i(1, 4), 0], ["veg_crate", Vector2i(1, 6), 0], ["barrel", Vector2i(8, 4), 0],
		["basket", Vector2i(7, 6), 0], ["candle_stand", Vector2i(4, 1), 0], ["trade_sign", Vector2i(3, 7), 10]]},
	&"lodge": {"name": "HUNTER'S LODGE", "rect": Rect2i(102, 113, 10, 9), "doors": [Vector2i(5, 8)], "windows": [Vector2i(2, 8), Vector2i(7, 8)], "floor": PLANKS, "things": [
		["single_bed", Vector2i(7, 1), 0], ["chest", Vector2i(1, 1), 0], ["hide_rack", Vector2i(3, 1), 0], ["candle_stand", Vector2i(6, 1), 0], ["bear_rug", Vector2i(2, 3), 0],
		["round_table", Vector2i(1, 7), 0], ["stool", Vector2i(3, 7), 0], ["sword_barrel", Vector2i(8, 7), 0], ["trade_sign", Vector2i(6, 8), 7]]},
	&"apothecary": {"name": "APOTHECARY", "rect": Rect2i(115, 113, 12, 9), "doors": [Vector2i(5, 8)], "windows": [Vector2i(2, 8), Vector2i(8, 8)], "floor": PLANKS, "things": [
		["alchemy_table", Vector2i(1, 1), 0], ["bookshelf", Vector2i(5, 1), 0], ["single_bed", Vector2i(9, 1), 0], ["chest", Vector2i(9, 5), 0], ["candle_stand", Vector2i(8, 1), 0],
		["potted_herb", Vector2i(1, 7), 0], ["potted_herb", Vector2i(2, 7), 0], ["cauldron", Vector2i(1, 4), 0], ["desk", Vector2i(7, 7), 0], ["books", Vector2i(4, 4), 0], ["trade_sign", Vector2i(6, 8), 8]]},
	&"tam": {"name": "LAMPLIGHTER'S SHED", "rect": Rect2i(118, 126, 9, 8), "doors": [Vector2i(4, 7)], "windows": [Vector2i(2, 7), Vector2i(6, 7)], "floor": PLANKS, "things": [
		["single_bed", Vector2i(6, 1), 0], ["fuel_bin", Vector2i(1, 1), 0], ["chest", Vector2i(3, 1), 0], ["candle_stand", Vector2i(5, 1), 0], ["round_table", Vector2i(1, 4), 0],
		["stool", Vector2i(3, 4), 0], ["crate", Vector2i(1, 6), 0], ["trade_sign", Vector2i(5, 7), 9]]},
	&"tavern": {"name": "THE TIPSY STAG", "rect": Rect2i(134, 118, 17, 12), "doors": [Vector2i(5, 11), Vector2i(6, 11)], "windows": [Vector2i(2, 11), Vector2i(8, 11), Vector2i(13, 11)],
		"inner_x": 12, "inner_door": 8, "floor": PLANKS, "floor_right": PLANKS, "things": [
		["kitchen", Vector2i(1, 1), 0], ["counter", Vector2i(7, 1), 0], ["keg", Vector2i(9, 3), 0], ["table", Vector2i(1, 5), 0], ["table", Vector2i(7, 6), 0],
		["chair", Vector2i(2, 4), 0], ["chair", Vector2i(3, 4), 0], ["chair", Vector2i(2, 7), 2], ["chair", Vector2i(3, 7), 2], ["chair", Vector2i(8, 5), 0], ["chair", Vector2i(9, 5), 0],
		["chair", Vector2i(8, 8), 2], ["chair", Vector2i(9, 8), 2], ["bench", Vector2i(1, 9), 0], ["keg", Vector2i(10, 10), 0], ["barrel", Vector2i(9, 10), 0], ["stool", Vector2i(6, 4), 0],
		["single_bed", Vector2i(13, 1), 0], ["chest", Vector2i(13, 5), 0], ["candle_stand", Vector2i(15, 1), 0], ["crate", Vector2i(15, 9), 0], ["grain_sacks", Vector2i(13, 10), 0],
		["trade_sign", Vector2i(4, 11), 0], ["wall_torch", Vector2i(7, 11), 0]]},
	&"trading": {"name": "TRADING POST", "rect": Rect2i(157, 126, 14, 9), "doors": [Vector2i(4, 8), Vector2i(5, 8)], "windows": [Vector2i(2, 8), Vector2i(7, 8), Vector2i(11, 8)],
		"inner_x": 9, "inner_door": 6, "floor": PLANKS, "floor_right": PLANKS, "things": [
		["dresser", Vector2i(1, 1), 0], ["wardrobe", Vector2i(4, 1), 0], ["shop_counter", Vector2i(2, 4), 0], ["crate", Vector2i(8, 1), 0], ["crate", Vector2i(8, 2), 1], ["barrel", Vector2i(7, 1), 0],
		["basket", Vector2i(1, 7), 0], ["candle_stand", Vector2i(7, 4), 0], ["single_bed", Vector2i(11, 1), 0], ["chest", Vector2i(11, 5), 0], ["candle_stand", Vector2i(10, 1), 0],
		["trade_sign", Vector2i(3, 8), 2], ["wall_torch", Vector2i(6, 8), 0]]},
}
## Yards and what stands about in the streets: [what, tile, turn].
const YARD: Array = [
	# the quarry
	["ore_seam", Vector2i(102, 77), 0], ["ore_seam", Vector2i(105, 79), 0], ["ore_seam", Vector2i(102, 82), 0], ["crate", Vector2i(110, 80), 0], ["barrel", Vector2i(110, 81), 0],
	# the stockyard
	["stock_rack", Vector2i(103, 128), 0], ["stock_rack", Vector2i(109, 128), 0], ["log_stack", Vector2i(107, 133), 0], ["log_stack", Vector2i(109, 133), 0], ["crate", Vector2i(112, 133), 0],
	["crate", Vector2i(113, 133), 1], ["barrel", Vector2i(114, 133), 0],
	# Wat's yard by the kiln, the smith's rack and the old camp's things
	["chopping_block", Vector2i(166, 116), 0], ["log_stack", Vector2i(168, 116), 0], ["weapon_rack", Vector2i(158, 117), 0], ["sword_barrel", Vector2i(160, 117), 0],
	["log_stack", Vector2i(164, 93), 0], ["crate", Vector2i(166, 93), 1], ["crate", Vector2i(165, 94), 0], ["barrel", Vector2i(164, 95), 0],
	["wash_tub", Vector2i(144, 106), 0], ["bucket", Vector2i(143, 105), 0], ["bench", Vector2i(151, 113), 0],
	# the market
	["market_stall", Vector2i(157, 121), 0], ["market_stall", Vector2i(163, 121), 0], ["basket", Vector2i(162, 121), 0], ["barrel", Vector2i(168, 121), 0],
	# the hunter's and the fisher's frames
	["hide_rack", Vector2i(112, 119), 0], ["fish_rack", Vector2i(174, 104), 0], ["barrel", Vector2i(173, 105), 0], ["crate", Vector2i(174, 106), 0],
	# light along the streets and by the gates
	["lamp_post", Vector2i(128, 107), 0], ["lamp_post", Vector2i(133, 111), 0], ["lamp_post", Vector2i(113, 107), 0], ["lamp_post", Vector2i(103, 111), 0], ["lamp_post", Vector2i(144, 107), 0],
	["lamp_post", Vector2i(168, 111), 0], ["lamp_post", Vector2i(128, 90), 0], ["lamp_post", Vector2i(133, 90), 0], ["lamp_post", Vector2i(128, 78), 0], ["lamp_post", Vector2i(113, 124), 0],
	["lamp_post", Vector2i(128, 125), 0], ["lamp_post", Vector2i(151, 131), 0], ["lamp_post", Vector2i(157, 138), 0], ["lamp_post", Vector2i(151, 138), 0], ["lamp_post", Vector2i(151, 120), 0], ["lamp_post", Vector2i(163, 90), 0],
]
## The town's gates (cells of the fort) and what else its walls have.
const WALLS := Rect2i(50, 37, 36, 34) ## cells
const TOWERS: Array[Vector2i] = [Vector2i(50, 37), Vector2i(85, 37), Vector2i(50, 70), Vector2i(85, 70), Vector2i(75, 70), Vector2i(78, 70), Vector2i(50, 52), Vector2i(50, 56),
	Vector2i(85, 52), Vector2i(85, 56), Vector2i(63, 37), Vector2i(67, 37)]
const GATES: Array[Vector2i] = [Vector2i(76, 70), Vector2i(77, 70), Vector2i(50, 54), Vector2i(85, 54), Vector2i(65, 37)]


static func rect_of(building: StringName) -> Rect2i:
	return BUILDINGS[building]["rect"] if BUILDINGS.has(building) else YARDS.get(building, Rect2i())


## Places of work under the open sky.
const YARDS: Dictionary = {&"quarry": Rect2i(101, 75, 11, 10), &"fields": Rect2i(112, 87, 16, 20), &"kilnyard": Rect2i(156, 108, 15, 12), &"shore": Rect2i(172, 100, 9, 9),
	&"stockyard": Rect2i(102, 126, 14, 10), &"market": Rect2i(156, 119, 14, 16)}


## The building a tile is in (&"" outside).
static func building_at(tile: Vector2i) -> StringName:
	for id: StringName in BUILDINGS:
		if (BUILDINGS[id]["rect"] as Rect2i).has_point(tile):
			return id
	return &""


## The town's ground at a tile corner: 0 beaten earth, 1 grass, -1 not the town's business.
static func ground(at: Vector2) -> int:
	var wobble := 0.35 * sin(at.x * 1.7 + at.y * 0.9) + 0.25 * sin(at.y * 2.3 - at.x * 0.7)
	for street: Array in STREETS:
		var near := Geometry2D.get_closest_point_to_segment(at, street[0], street[1])
		if at.distance_to(near) <= float(street[2]) + (wobble if float(street[2]) > 3.0 else wobble * 0.3):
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
