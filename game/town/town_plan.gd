class_name TownPlan
extends RefCounted
## The town as it stands on the first day: walls, streets, buildings and what is in them. Tiles; places inside a
## building count from its north-west corner. Everything is made of ordinary pieces (Fort, Home), so he can take any
## of it down, move it and build more. tools/town_layout.gd clears the forest and lays the streets for it: run it
## again after moving things. (Raise Fort.TOWN_PLAN when the walls move.)

## A village that grew (Manny: it must feel natural): no two houses in line, winding lanes trodden from door to door, trees and
## greens between, uneven pens. North: the quarry, the pens and the pond; south-west the farm (docs/farm.md), south the market, and beyond it
## the new quarter round the second pond (carpenter, guard, tailor, jeweller, stablemaster). A house's
## front needs 5 tiles to the back of the next (7 before a gable that faces it), and CLEAR tiles to the log walls.

const VERSION := 8 ## raise it when buildings move: older games then get the new town (Home.load_state)
const TOWN := Rect2i(98, 50, 74, 116) ## the log walls included
const CLEAR := 4
const SQUARE := Vector2(154, 111) ## the middle of the square, by the fire
const STABLE := Rect2i(143, 111, 8, 9) ## the stable (Stable) and the ground before it: kept clear
const NEST := Rect2i(135, 111, 7, 6) ## the griffin's nest: kept clear
const OLD_FIELD := Rect2i(138, 95, 6, 6) ## the dead plot that lay by the well (taken out: it looked misplaced)
## The farmer's plots, each closed in by what lies about: dry-stone walls, rails, the garden by wattle ("borders": the first rule whose
## ground has the tile says what stands there, "" an opening; the rest is "edge"). What grows on them when: data/town/fields.json, TownField.
const PLOTS: Dictionary = {
	&"great_field": {"rect": Rect2i(101, 128, 15, 11), "cut": [Rect2i(101, 128, 2, 2), Rect2i(113, 136, 3, 3), Rect2i(101, 137, 4, 2)], "edge": "field_wall", "borders": [
		[Rect2i(109, 128, 1, 1), "pen_gate"], [Rect2i(115, 132, 1, 2), ""], [Rect2i(103, 128, 3, 1), "fence"], [Rect2i(108, 138, 2, 1), ""], [Rect2i(105, 138, 3, 1), "fence"], [Rect2i(101, 130, 1, 4), "fence"]]},
	&"strips": {"rect": Rect2i(119, 128, 8, 10), "cut": [Rect2i(119, 136, 2, 2), Rect2i(125, 128, 2, 2)], "edge": "fence", "borders": [
		[Rect2i(119, 131, 1, 1), "pen_gate"], [Rect2i(126, 134, 1, 1), ""], [Rect2i(121, 137, 6, 1), "field_wall"], [Rect2i(126, 135, 1, 3), "field_wall"], [Rect2i(119, 128, 3, 1), "field_wall"], [Rect2i(119, 129, 1, 2), "field_wall"]]},
	&"low_field": {"rect": Rect2i(101, 142, 12, 9), "cut": [Rect2i(110, 142, 3, 2), Rect2i(101, 149, 2, 2)], "edge": "field_wall", "borders": [
		[Rect2i(106, 142, 1, 1), "pen_gate"], [Rect2i(112, 146, 1, 2), ""], [Rect2i(107, 142, 3, 1), "fence"], [Rect2i(105, 150, 2, 1), ""], [Rect2i(107, 150, 3, 1), "fence"]]},
	&"garden": {"rect": Rect2i(101, 155, 11, 7), "cut": [Rect2i(110, 155, 2, 2), Rect2i(101, 160, 2, 2)], "edge": "wattle", "borders": [[Rect2i(106, 155, 1, 1), "pen_gate"], [Rect2i(111, 159, 1, 1), ""]]},
}
## Beaten earth: [half width, then where it winds along], in tile corners. (The paths to the doors come by themselves.)
const STREETS: Array = [
	[1.7, Vector2(97, 109), Vector2(103, 110.4), Vector2(112, 112), Vector2(121, 111.6), Vector2(129, 109.6), Vector2(137, 108), Vector2(146, 109.4), Vector2(154, 110.5), Vector2(162, 109.5), Vector2(173, 109)], # High Street
	[1.5, Vector2(129, 49), Vector2(129.3, 56), Vector2(128.6, 64), Vector2(127.8, 72), Vector2(129.2, 80), Vector2(128.6, 88), Vector2(130, 96), Vector2(129.2, 104), Vector2(129.4, 112), Vector2(130.6, 120), Vector2(129, 127), Vector2(129.4, 133), Vector2(128, 140), Vector2(128.8, 148)], # the avenue
	[1.9, Vector2(154, 103), Vector2(154.5, 112), Vector2(153, 120), Vector2(154.6, 130), Vector2(153.4, 142), Vector2(154.8, 153), Vector2(154, 166)], # south gate
	[1.1, Vector2(102, 91.8), Vector2(109, 91.6), Vector2(115, 92.4), Vector2(122, 92.8), Vector2(129.5, 92.4)],
	[1.1, Vector2(107.5, 77.6), Vector2(114, 79.2), Vector2(121, 80), Vector2(128.8, 79)],
	[1.1, Vector2(129, 88), Vector2(136, 87.2), Vector2(146, 88.6), Vector2(153, 88.9), Vector2(163, 87.8), Vector2(167.6, 90), Vector2(168, 98), Vector2(167, 108.5)],
	[1.3, Vector2(130, 132), Vector2(138, 132.2), Vector2(147, 131.4), Vector2(154.5, 132.6), Vector2(163, 131.4)],
	[0.8, Vector2(102, 92), Vector2(101.4, 100), Vector2(101.6, 109)],
	[1.0, Vector2(103.4, 126.2), Vector2(109, 126.4), Vector2(116, 125.4), Vector2(122, 124), Vector2(129.4, 125.4)],
	[0.9, Vector2(117.4, 125.6), Vector2(117.2, 132), Vector2(117.6, 139.4), Vector2(115, 143), Vector2(114.4, 149), Vector2(113.4, 153.4)], [0.9, Vector2(129, 139.2), Vector2(122, 139.8), Vector2(116, 140), Vector2(109, 140.4), Vector2(102, 140.2)], # the farm lanes
	[0.9, Vector2(102, 153), Vector2(107, 153.2), Vector2(113.4, 153.2)], [1.9, Vector2(119.4, 144), Vector2(124, 144.4)],
	[3.6, Vector2(105, 59), Vector2(107, 62.4)], [0.9, Vector2(107, 63), Vector2(110, 66.4), Vector2(119, 67), Vector2(128.3, 66.2)],
	[0.9, Vector2(128.2, 71.2), Vector2(138, 71.6), Vector2(145.5, 70.2), Vector2(147.4, 67.4), Vector2(149, 64.6), Vector2(157, 64.9), Vector2(166, 64.8)],
	[0.6, Vector2(159.2, 65), Vector2(159.4, 71), Vector2(156.6, 75), Vector2(156.4, 88)],
	[1.0, Vector2(151, 109), Vector2(146.4, 105.8), Vector2(142.4, 102.4), Vector2(137.4, 102.6), Vector2(129.6, 101.4)], [3.0, Vector2(110.5, 111), Vector2(115, 111)],
	[4.4, Vector2(154, 110.5), Vector2(154.2, 110.5)], [3.2, Vector2(162, 113.4), Vector2(164.5, 113)], [1.2, Vector2(155, 110), Vector2(162, 113)],
	[1.2, Vector2(154, 111), Vector2(147, 113), Vector2(143, 112)], [1.1, Vector2(146.5, 117.6), Vector2(153.4, 118.6)],
	[1.5, Vector2(143.5, 135.8), Vector2(149.4, 136)], [2.3, Vector2(160, 136.4), Vector2(164.4, 136)],
	[1.1, Vector2(128.8, 147.6), Vector2(136, 148.6), Vector2(144, 148), Vector2(154, 150.4), Vector2(162, 152.4), Vector2(164.6, 154)], # the new quarter
	[1.1, Vector2(154, 161), Vector2(146, 162), Vector2(136, 161.6), Vector2(127, 161.4), Vector2(119, 160.8), Vector2(114.6, 158.6), Vector2(113.4, 153.4)],
	[0.8, Vector2(128.4, 143), Vector2(124, 144.4)], [2.6, Vector2(160, 156), Vector2(163.4, 156.4)],
]
const PLANKS := &"plank_floor"
const FLAGS := &"stone_floor"
## Each: rect (walls included), doors and windows in its walls, inner walls ("inner": [tiles], "inner_doors"),
## floor, and its things: [what, tile, turn, what is in it]. "name" shows on the map. "look": its walls ("" logs, "stone_", "daub_"),
## "roof": see Home._cover.
const BUILDINGS: Dictionary = {
	&"smithy": {"look": "stone_", "roof": [&"shingle", "east", false], "name": "Smithy", "rect": Rect2i(131, 74, 15, 11), "doors": [Vector2i(5, 10), Vector2i(6, 10)], "windows": [Vector2i(2, 10), Vector2i(8, 10), Vector2i(12, 10)],
		"inner_x": 10, "inner_door": 7, "floor": FLAGS, "floor_right": PLANKS, "things": [
		["forge", Vector2i(2, 1), 0], ["fuel_bin", Vector2i(7, 1), 0], ["anvil", Vector2i(3, 4), 0], ["bucket", Vector2i(6, 4), 0], ["barrel", Vector2i(1, 1), 0],
		["weapon_rack", Vector2i(1, 7), 0], ["armour_stand", Vector2i(8, 4), 0], ["sword_barrel", Vector2i(1, 5), 0], ["crate", Vector2i(1, 9), 0], ["grain_sacks", Vector2i(8, 9), 0],
		["single_bed", Vector2i(12, 1), 0], ["chest", Vector2i(12, 5), 0], ["candle_stand", Vector2i(11, 1), 0], ["round_table", Vector2i(12, 7), 0], ["stool", Vector2i(12, 6), 0],
		["trade_sign", Vector2i(4, 10), 1], ["wall_torch", Vector2i(7, 10), 0], ["tool_board", Vector2i(6, 0), 0], ["shield_plaque", Vector2i(12, 0), 0], ["yard_tools", Vector2i(9, 6), 0], ["rug_small", Vector2i(11, 8), 0]]},
	&"wat": {"look": "", "roof": [&"board", "gable", false], "name": "Woodcutter", "rect": Rect2i(157, 121, 9, 9), "doors": [Vector2i(4, 8)], "windows": [Vector2i(2, 8), Vector2i(6, 8)], "floor": PLANKS, "things": [
		["single_bed", Vector2i(1, 1), 0], ["wardrobe", Vector2i(4, 1), 0], ["candle_stand", Vector2i(3, 1), 0], ["round_table", Vector2i(6, 4), 0], ["stool", Vector2i(5, 4), 0],
		["log_stack", Vector2i(1, 7), 0], ["rug_small", Vector2i(3, 5), 0], ["trade_sign", Vector2i(7, 8), 5], ["antlers", Vector2i(1, 0), 0], ["tool_board", Vector2i(7, 0), 0], ["crate", Vector2i(7, 1), 0], ["basket", Vector2i(7, 6), 0], ["barrel", Vector2i(7, 7), 0]]},
	&"perrin": {"look": "daub_", "roof": [&"thatch", "long", false], "name": "Fisherman", "rect": Rect2i(147, 78, 9, 9), "doors": [Vector2i(4, 8)], "windows": [Vector2i(2, 8), Vector2i(6, 8)], "floor": PLANKS, "things": [
		["single_bed", Vector2i(6, 1), 0], ["chest", Vector2i(2, 1), 0], ["candle_stand", Vector2i(5, 1), 0], ["barrel", Vector2i(1, 1), 0], ["round_table", Vector2i(1, 5), 0],
		["stool", Vector2i(3, 5), 0], ["keg", Vector2i(6, 7), 0], ["trade_sign", Vector2i(7, 8), 4], ["wall_shelf", Vector2i(2, 0), 0], ["cloth_shelf", Vector2i(6, 0), 0], ["rug_small", Vector2i(3, 3), 0], ["basket", Vector2i(1, 7), 0], ["yard_tools", Vector2i(7, 4), 0]]},
	&"hob": {"look": "stone_", "roof": [&"board", "gable", false], "name": "Miner", "rect": Rect2i(104, 68, 9, 8), "doors": [Vector2i(4, 7)], "windows": [Vector2i(2, 7), Vector2i(6, 7)], "floor": PLANKS, "things": [
		["single_bed", Vector2i(1, 1), 0], ["chest", Vector2i(4, 1), 0], ["candle_stand", Vector2i(3, 1), 0], ["round_table", Vector2i(6, 3), 0], ["stool", Vector2i(5, 3), 0],
		["crate", Vector2i(7, 6), 0], ["barrel", Vector2i(1, 6), 0], ["trade_sign", Vector2i(7, 7), 6], ["wall_shelf", Vector2i(4, 0), 0], ["tool_board", Vector2i(7, 0), 0], ["grain_sacks", Vector2i(6, 1), 0], ["yard_tools", Vector2i(1, 5), 0], ["rug_small", Vector2i(3, 4), 0], ["bucket", Vector2i(7, 5), 0]]},
	&"farm": {"look": "daub_", "roof": [&"thatch", "gable", false], "name": "Farmstead", "rect": Rect2i(104, 116, 10, 9), "doors": [Vector2i(5, 8)], "windows": [Vector2i(2, 8), Vector2i(7, 8)], "floor": PLANKS, "things": [
		["single_bed", Vector2i(1, 1), 0], ["wardrobe", Vector2i(4, 1), 0], ["candle_stand", Vector2i(3, 1), 0], ["churn", Vector2i(8, 1), 0], ["round_table", Vector2i(6, 4), 0],
		["stool", Vector2i(5, 4), 0], ["basket", Vector2i(1, 7), 0], ["grain_sacks", Vector2i(7, 7), 0], ["trade_sign", Vector2i(8, 8), 3], ["herbs", Vector2i(1, 0), 0], ["sausages", Vector2i(7, 0), 0], ["broom", Vector2i(8, 3), 0], ["barrel", Vector2i(7, 1), 0], ["rug_small", Vector2i(4, 5), 0], ["veg_crate", Vector2i(1, 6), 0], ["bucket", Vector2i(8, 6), 0]]},
	&"granary": {"look": "", "roof": [&"board", "long", false], "name": "Granary", "rect": Rect2i(117, 114, 10, 8), "doors": [Vector2i(5, 7), Vector2i(4, 7)], "windows": [Vector2i(2, 7), Vector2i(7, 7)], "floor": PLANKS, "things": [
		["grain_bin", Vector2i(1, 1), 0], ["grain_bin", Vector2i(5, 1), 0], ["grain_sacks", Vector2i(1, 4), 0], ["veg_crate", Vector2i(1, 6), 0], ["barrel", Vector2i(8, 4), 0],
		["basket", Vector2i(7, 6), 0], ["candle_stand", Vector2i(4, 1), 0], ["trade_sign", Vector2i(3, 7), 10], ["tool_board", Vector2i(8, 0), 0], ["crate", Vector2i(8, 1), 0], ["broom", Vector2i(8, 2), 0], ["barrel", Vector2i(8, 3), 0], ["crate", Vector2i(8, 5), 0]]},
	&"lodge": {"look": "", "roof": [&"thatch", "long", true], "name": "Hunter's Lodge", "rect": Rect2i(132, 91, 10, 9), "doors": [Vector2i(5, 8)], "windows": [Vector2i(2, 8), Vector2i(7, 8)], "floor": PLANKS, "things": [
		["single_bed", Vector2i(7, 1), 0], ["chest", Vector2i(1, 1), 0], ["hide_rack", Vector2i(3, 1), 0], ["candle_stand", Vector2i(6, 1), 0], ["bear_rug", Vector2i(2, 3), 0],
		["round_table", Vector2i(1, 5), 0], ["stool", Vector2i(3, 5), 0], ["sword_barrel", Vector2i(8, 7), 0], ["trade_sign", Vector2i(8, 8), 7], ["antlers", Vector2i(7, 0), 0], ["sausages", Vector2i(1, 0), 0], ["crate", Vector2i(5, 1), 0], ["log_stack", Vector2i(1, 7), 0], ["basket", Vector2i(8, 6), 0]]},
	&"apothecary": {"look": "stone_", "roof": [&"shingle", "gable", false], "name": "Apothecary", "rect": Rect2i(104, 81, 12, 9), "doors": [Vector2i(5, 8)], "windows": [Vector2i(2, 8), Vector2i(8, 8)], "floor": PLANKS, "things": [
		["alchemy_table", Vector2i(1, 1), 0], ["bookshelf", Vector2i(5, 1), 0, [["book_green", 3], ["scrolls", 2], [], ["great_tome", 1], ["book_brown", 2], ["scrolls", 1], [], ["book_green", 1]]], ["single_bed", Vector2i(9, 1), 0], ["chest", Vector2i(9, 5), 0], ["candle_stand", Vector2i(8, 1), 0],
		["potted_herb", Vector2i(1, 7), 0], ["potted_herb", Vector2i(2, 7), 0], ["cauldron", Vector2i(1, 4), 0], ["desk", Vector2i(7, 7), 0], ["books", Vector2i(4, 4), 0], ["trade_sign", Vector2i(7, 8), 8], ["herbs", Vector2i(9, 0), 0], ["rug_small", Vector2i(5, 5), 0], ["basket", Vector2i(1, 5), 0], ["crate", Vector2i(1, 6), 0], ["potted_herb", Vector2i(10, 7), 0]]},
	&"tam": {"look": "daub_", "roof": [&"shingle", "long", false], "name": "Lamplighter", "rect": Rect2i(117, 70, 9, 8), "doors": [Vector2i(4, 7)], "windows": [Vector2i(2, 7), Vector2i(6, 7)], "floor": PLANKS, "things": [
		["single_bed", Vector2i(6, 1), 0], ["fuel_bin", Vector2i(1, 1), 0], ["chest", Vector2i(3, 1), 0], ["candle_stand", Vector2i(5, 1), 0], ["round_table", Vector2i(1, 4), 0],
		["stool", Vector2i(3, 4), 0], ["crate", Vector2i(1, 6), 0], ["trade_sign", Vector2i(7, 7), 9], ["wall_shelf", Vector2i(3, 0), 0], ["cloth_shelf", Vector2i(6, 0), 0], ["rug_small", Vector2i(4, 3), 0], ["barrel", Vector2i(7, 6), 0], ["bucket", Vector2i(7, 5), 0]]},
	# the heart of the evenings: hearth and long tables on the left, three tables for Crown & Conquest on the right with the carver's counter over
	# them, and behind the wall the cook's bed and the carver's
	&"tavern": {"look": "", "roof": [&"thatch", "east", true], "name": "Tipsy Stag Tavern", "rect": Rect2i(104, 95, 23, 14), "doors": [Vector2i(8, 13), Vector2i(9, 13)],
		"windows": [Vector2i(3, 13), Vector2i(5, 13), Vector2i(12, 13), Vector2i(15, 13), Vector2i(20, 13)],
		"inner_x": 17, "inner_door": 6, "floor": PLANKS, "floor_right": PLANKS, "things": [
		["kitchen", Vector2i(1, 1), 0], ["counter", Vector2i(7, 1), 0], ["keg", Vector2i(1, 3), 0], ["barrel", Vector2i(3, 3), 0], ["stool", Vector2i(8, 3), 0], ["stool", Vector2i(10, 3), 0],
		["table", Vector2i(1, 6), 0], ["table", Vector2i(6, 6), 0],
		["chair", Vector2i(2, 5), 0], ["chair", Vector2i(3, 5), 0], ["chair", Vector2i(2, 8), 2], ["chair", Vector2i(3, 8), 2], ["chair", Vector2i(7, 5), 0], ["chair", Vector2i(8, 5), 0],
		["chair", Vector2i(7, 8), 2], ["chair", Vector2i(8, 8), 2], ["round_table", Vector2i(2, 11), 0], ["stool", Vector2i(1, 11), 0], ["stool", Vector2i(4, 11), 0],
		["shop_counter", Vector2i(12, 1), 0], ["conquest_table", Vector2i(12, 4), 0], ["conquest_table", Vector2i(12, 7), 0], ["conquest_table", Vector2i(12, 10), 0], ["candle_stand", Vector2i(16, 1), 0], ["candle_stand", Vector2i(11, 12), 0],
		["antlers", Vector2i(8, 0), 0], ["shield_plaque", Vector2i(15, 0), 0], ["rug_small", Vector2i(7, 10), 0],
		["single_bed", Vector2i(20, 1), 0], ["candle_stand", Vector2i(19, 1), 0], ["chest", Vector2i(20, 5), 0],
		["single_bed", Vector2i(20, 7), 0], ["candle_stand", Vector2i(19, 7), 0], ["chest", Vector2i(20, 11), 0], ["crate", Vector2i(18, 12), 0], ["grain_sacks", Vector2i(19, 12), 0],
		["trade_sign", Vector2i(7, 13), 0], ["wall_torch", Vector2i(10, 13), 0], ["sausages", Vector2i(10, 0), 0], ["cloth_shelf", Vector2i(20, 0), 0], ["broom", Vector2i(16, 12), 0], ["keg", Vector2i(4, 3), 0], ["potted_herb", Vector2i(11, 1), 0], ["rug_small", Vector2i(18, 4), 0]]},
	&"trading": {"look": "daub_", "roof": [&"shingle", "east", true], "name": "Trading Post", "rect": Rect2i(133, 121, 14, 9), "doors": [Vector2i(4, 8), Vector2i(5, 8)], "windows": [Vector2i(2, 8), Vector2i(7, 8), Vector2i(11, 8)],
		"inner_x": 9, "inner_door": 6, "floor": PLANKS, "floor_right": PLANKS, "things": [
		["dresser", Vector2i(1, 1), 0, [["clay_jug", 2], ["pewter_plate", 1], [], ["pewter_cup", 2], ["wooden_bowl", 2]]], ["wardrobe", Vector2i(4, 1), 0], ["shop_counter", Vector2i(2, 4), 0], ["crate", Vector2i(8, 1), 0], ["crate", Vector2i(8, 2), 1], ["barrel", Vector2i(7, 1), 0],
		["basket", Vector2i(1, 7), 0], ["candle_stand", Vector2i(7, 4), 0], ["single_bed", Vector2i(11, 1), 0], ["chest", Vector2i(11, 5), 0], ["candle_stand", Vector2i(10, 1), 0],
		["trade_sign", Vector2i(3, 8), 2], ["wall_torch", Vector2i(6, 8), 0], ["wall_shelf", Vector2i(7, 0), 0], ["cloth_shelf", Vector2i(11, 0), 0], ["grain_sacks", Vector2i(1, 6), 0], ["crate", Vector2i(8, 3), 0], ["rug_small", Vector2i(10, 6), 0]]},
	# the new quarter
	&"lucan": {"look": "daub_", "roof": [&"thatch", "gable", true], "name": "Bard", "rect": Rect2i(118, 82, 8, 8), "doors": [Vector2i(4, 7)], "windows": [Vector2i(2, 7), Vector2i(6, 7)], "floor": PLANKS, "things": [
		["single_bed", Vector2i(1, 1), 0], ["bookshelf", Vector2i(4, 1), 0, [["scrolls", 3], ["book_red", 1], [], ["scrolls", 2], ["book_brown", 1]]], ["candle_stand", Vector2i(3, 1), 0], ["desk", Vector2i(3, 4), 0], ["stool", Vector2i(4, 5), 0],
		["keg", Vector2i(1, 6), 0], ["trade_sign", Vector2i(1, 7), 18], ["banner", Vector2i(1, 0), 0], ["rug_small", Vector2i(3, 2), 0], ["crate", Vector2i(1, 5), 0], ["potted_herb", Vector2i(6, 6), 0]]},
	&"edmund": {"look": "", "roof": [&"shingle", "gable", false], "name": "Carpenter", "rect": Rect2i(157, 141, 9, 9), "doors": [Vector2i(3, 8), Vector2i(4, 8)], "windows": [Vector2i(1, 8), Vector2i(6, 8)], "floor": PLANKS, "things": [
		["single_bed", Vector2i(6, 1), 0], ["chest", Vector2i(3, 1), 0], ["candle_stand", Vector2i(5, 1), 0], ["carpenters_bench", Vector2i(1, 4), 0], ["log_stack", Vector2i(1, 1), 0],
		["round_table", Vector2i(1, 7), 0], ["stool", Vector2i(1, 6), 0], ["chair", Vector2i(7, 6), 3], ["trade_sign", Vector2i(7, 8), 13], ["tool_board", Vector2i(1, 0), 0], ["wall_shelf", Vector2i(3, 0), 0], ["broom", Vector2i(7, 4), 0], ["rug_small", Vector2i(3, 2), 0], ["barrel", Vector2i(6, 7), 0]]},
	&"garrick": {"look": "stone_", "roof": [&"board", "gable", false], "name": "Guardhouse", "rect": Rect2i(142, 152, 9, 8), "doors": [Vector2i(4, 7)], "windows": [Vector2i(2, 7), Vector2i(6, 7)], "floor": FLAGS, "things": [
		["single_bed", Vector2i(1, 1), 0], ["chest", Vector2i(4, 1), 0], ["candle_stand", Vector2i(3, 1), 0], ["armour_stand", Vector2i(6, 1), 0], ["weapon_rack", Vector2i(6, 4), 0],
		["round_table", Vector2i(3, 4), 0], ["stool", Vector2i(2, 4), 0], ["sword_barrel", Vector2i(1, 6), 0], ["trade_sign", Vector2i(7, 7), 14], ["shield_plaque", Vector2i(6, 0), 0], ["crest", Vector2i(4, 0), 0], ["banner", Vector2i(1, 0), 0], ["rug_small", Vector2i(3, 5), 0], ["crate", Vector2i(7, 6), 0], ["barrel", Vector2i(7, 5), 0]]},
	&"edith": {"look": "daub_", "roof": [&"thatch", "long", true], "name": "Tailor", "rect": Rect2i(131, 137, 10, 9), "doors": [Vector2i(5, 8)], "windows": [Vector2i(2, 8), Vector2i(7, 8)], "floor": PLANKS, "things": [
		["loom", Vector2i(1, 1), 0], ["single_bed", Vector2i(7, 1), 0], ["wardrobe", Vector2i(4, 1), 0], ["cutting_table", Vector2i(1, 5), 0], ["spinning_wheel", Vector2i(7, 5), 0],
		["candle_stand", Vector2i(8, 7), 0], ["rug_small", Vector2i(4, 3), 0], ["cloth_shelf", Vector2i(4, 0), 0], ["stool", Vector2i(6, 5), 0], ["trade_sign", Vector2i(3, 8), 15], ["herbs", Vector2i(7, 0), 0], ["basket", Vector2i(1, 7), 0], ["crate", Vector2i(8, 4), 0]]},
	&"oswin": {"look": "", "roof": [&"thatch", "long", false], "name": "Stablemaster", "rect": Rect2i(131, 151, 9, 8), "doors": [Vector2i(4, 7)], "windows": [Vector2i(2, 7), Vector2i(6, 7)], "floor": PLANKS, "things": [
		["single_bed", Vector2i(6, 1), 0], ["chest", Vector2i(3, 1), 0], ["candle_stand", Vector2i(5, 1), 0], ["grain_sacks", Vector2i(1, 1), 0], ["round_table", Vector2i(1, 4), 0],
		["stool", Vector2i(3, 4), 0], ["bucket", Vector2i(1, 6), 0], ["barrel", Vector2i(7, 6), 0], ["trade_sign", Vector2i(7, 7), 16], ["tool_board", Vector2i(1, 0), 0], ["wall_shelf", Vector2i(3, 0), 0], ["rug_small", Vector2i(3, 2), 0], ["yard_tools", Vector2i(7, 4), 0], ["basket", Vector2i(1, 3), 0]]},
	&"isolde": {"look": "stone_", "roof": [&"shingle", "long", true], "name": "Jeweler", "rect": Rect2i(142, 139, 9, 8), "doors": [Vector2i(4, 7)], "windows": [Vector2i(2, 7), Vector2i(6, 7)], "floor": PLANKS, "things": [
		["jewellers_bench", Vector2i(1, 1), 0], ["bookshelf", Vector2i(5, 1), 0, [["great_tome", 1], ["book_blue", 1], ["book_green", 1], [], ["scrolls", 1], ["great_tome", 1], ["book_brown", 1]]], ["single_bed", Vector2i(1, 4), 0], ["chest", Vector2i(6, 4), 0], ["candle_stand", Vector2i(4, 1), 0],
		["rug_small", Vector2i(3, 4), 0], ["round_table", Vector2i(6, 6), 0], ["trade_sign", Vector2i(7, 7), 17], ["potted_herb", Vector2i(7, 3), 0], ["crate", Vector2i(7, 2), 0]]},
	&"hodge": {"look": "", "roof": [&"thatch", "gable", false], "name": "Herdsman", "rect": Rect2i(157, 77, 9, 9), "doors": [Vector2i(4, 8)], "windows": [Vector2i(2, 8), Vector2i(6, 8)], "floor": PLANKS, "things": [
		["single_bed", Vector2i(1, 1), 0], ["chest", Vector2i(4, 1), 0], ["candle_stand", Vector2i(3, 1), 0], ["churn", Vector2i(7, 1), 0], ["round_table", Vector2i(6, 4), 0],
		["stool", Vector2i(5, 4), 0], ["bucket", Vector2i(1, 7), 0], ["wash_tub", Vector2i(6, 7), 0], ["trade_sign", Vector2i(7, 8), 12], ["herbs", Vector2i(1, 0), 0], ["sausages", Vector2i(4, 0), 0], ["basket", Vector2i(1, 6), 0], ["rug_small", Vector2i(3, 5), 0], ["crate", Vector2i(6, 1), 0], ["barrel", Vector2i(7, 6), 0]]},
}
## Where a trade's sign hangs now that hung right beside a single door before those were wide (older games).
static func sign_place(at: Vector2i) -> Vector2i:
	for id: StringName in BUILDINGS:
		var b: Dictionary = BUILDINGS[id]
		if (b["doors"] as Array).size() == 1 and at == (b["rect"] as Rect2i).position + (b["doors"][0] as Vector2i) + Vector2i.RIGHT:
			return at + Vector2i(2 if at + Vector2i.RIGHT - (b["rect"] as Rect2i).position in b["windows"] else 1, 0)
	return at


## The pens of the town's animals (Livestock): their ground, corners left out of it ("cut"), the gate in the fence, and what
## stands in it (map tiles).
const PENS: Dictionary = {
	&"cow": {"rect": Rect2i(114, 54, 13, 11), "cut": [Rect2i(114, 61, 3, 4), Rect2i(125, 54, 2, 3)], "gate": Vector2i(126, 60), "things": [["cattle_barn", Vector2i(115, 55), 0], ["hay_rack", Vector2i(121, 56), 0], ["water_trough", Vector2i(119, 62), 0]]},
	&"sheep": {"rect": Rect2i(147, 53, 11, 10), "cut": [Rect2i(147, 58, 3, 5)], "gate": Vector2i(154, 62), "things": [["sheep_fold", Vector2i(149, 54), 0], ["hay_rack", Vector2i(154, 56), 0], ["water_trough", Vector2i(152, 60), 0]]},
	&"goat": {"rect": Rect2i(160, 54, 8, 10), "cut": [Rect2i(165, 54, 3, 3)], "gate": Vector2i(164, 63), "things": [["goat_shed", Vector2i(161, 55), 0], ["hay_rack", Vector2i(164, 59), 0], ["water_trough", Vector2i(161, 61), 0]]},
	&"pig": {"rect": Rect2i(149, 66, 9, 8), "cut": [Rect2i(155, 71, 3, 3)], "gate": Vector2i(155, 66), "things": [["pigsty", Vector2i(150, 67), 0], ["feed_trough", Vector2i(154, 68), 0], ["water_trough", Vector2i(150, 71), 0]]},
	&"chicken": {"rect": Rect2i(160, 66, 8, 8), "cut": [Rect2i(166, 72, 2, 2)], "gate": Vector2i(165, 66), "things": [["chicken_coop", Vector2i(161, 67), 0], ["feed_trough", Vector2i(164, 70), 0], ["water_trough", Vector2i(161, 72), 0]]},
}
const SCARECROWS: Array[Vector2i] = [Vector2i(107, 133), Vector2i(122, 134), Vector2i(105, 158)]
## Yards and what stands about: [what, tile, turn]. Only what somebody uses: a seat, a trade's tool, a light.
const YARD: Array = [
	# the quarry
	["ore_seam", Vector2i(101, 54), 0], ["ore_seam", Vector2i(109, 55), 0], ["ore_seam", Vector2i(102, 60), 0], ["crate", Vector2i(110, 62), 0],
	# the stockyard
	["stock_rack", Vector2i(158, 134), 0], ["stock_rack", Vector2i(163, 133), 0], ["log_stack", Vector2i(159, 138), 0], ["crate", Vector2i(167, 138), 0],
	# the guard's practice ground by the south gate
	["training_dummy", Vector2i(160, 155), 0], ["training_dummy", Vector2i(165, 156), 0], ["weapon_rack", Vector2i(162, 153), 0], ["bench", Vector2i(161, 160), 0],
	# Wat's yard by the kiln
	["chopping_block", Vector2i(166, 117), 0], ["log_stack", Vector2i(163, 130), 0],
	# the market place
	["market_stall", Vector2i(142, 134), 0], ["market_stall", Vector2i(147, 134), 0], ["basket", Vector2i(151, 135), 0], ["basket_cabbage", Vector2i(141, 134), 0],
	# the farm: its yard by the lane, with the barn, the ricks and what the season's work needs
	["field_barn", Vector2i(119, 141), 0], ["hayrick", Vector2i(125, 141), 0], ["farm_cart_full", Vector2i(121, 146), 0], ["dung_heap", Vector2i(126, 144), 0], ["plough", Vector2i(118, 144), 0], ["harrow", Vector2i(121, 144), 0],
	["wheelbarrow", Vector2i(107, 153), 0], ["beehives", Vector2i(101, 153), 0], ["basket_roots", Vector2i(110, 156), 0], ["bucket", Vector2i(105, 154), 0], ["pumpkin_pile", Vector2i(114, 124), 0],
	["field_stones", Vector2i(113, 137), 0], ["broken_wall", Vector2i(108, 152), 1], ["field_stones", Vector2i(110, 142), 1], ["hayrick", Vector2i(101, 124), 1], ["farm_cart", Vector2i(121, 126), 1],
	["apple_tree", Vector2i(101, 121), 0], ["apple_tree", Vector2i(115, 120), 1], ["apple_tree", Vector2i(125, 129), 1], ["apple_tree", Vector2i(101, 151), 1],
	# the fisher's frame on the shore
	["fish_rack", Vector2i(174, 104), 0], ["barrel", Vector2i(173, 105), 0],
	# what each trade works with before its door
	["weapon_rack", Vector2i(132, 85), 0], ["fish_rack", Vector2i(147, 87), 0], ["hide_rack", Vector2i(133, 100), 0], ["potted_herb", Vector2i(105, 90), 0], ["potted_herb", Vector2i(106, 90), 0],
	["grain_sacks", Vector2i(118, 122), 0], ["wash_tub", Vector2i(144, 106), 0], ["barrel", Vector2i(125, 109), 0],
	# against the houses: firewood, lean-tos, rain water, the washing
	["woodshed", Vector2i(166, 128), 0], ["rain_barrel", Vector2i(146, 84), 0], ["lean_to", Vector2i(101, 74), 0], ["cart_wheel", Vector2i(113, 75), 0],
	["rain_barrel", Vector2i(114, 122), 0], ["canvas_pile", Vector2i(127, 120), 0], ["log_stack", Vector2i(142, 99), 0], ["rain_barrel", Vector2i(103, 89), 0], ["potted_herb", Vector2i(114, 90), 0],
	["ladder", Vector2i(118, 78), 0], ["cart_wheel", Vector2i(122, 109), 0], ["canvas_pile", Vector2i(147, 128), 1], ["cart_wheel", Vector2i(134, 130), 0], ["potted_herb", Vector2i(119, 90), 0],
	["woodshed", Vector2i(166, 148), 1], ["ladder", Vector2i(158, 150), 0], ["rain_barrel", Vector2i(141, 159), 0], ["clothes_line", Vector2i(128, 144), 0], ["lean_to", Vector2i(128, 157), 1],
	["cart_wheel", Vector2i(138, 159), 0], ["woodshed", Vector2i(166, 84), 0], ["yard_tools", Vector2i(158, 86), 1], ["rain_barrel", Vector2i(145, 104), 0],
	# somewhere to sit: the square, the tavern, the pond, the oak on the green
	["bench", Vector2i(151, 113), 0], ["bench", Vector2i(147, 107), 0], ["bench", Vector2i(158, 107), 0], ["bench", Vector2i(106, 109), 0], ["bench", Vector2i(118, 109), 0],
	["bench", Vector2i(137, 57), 0], ["bench", Vector2i(134, 106), 0], ["bench", Vector2i(119, 160), 0], ["bench", Vector2i(133, 162), 0], ["bench", Vector2i(141, 130), 0], ["stool", Vector2i(105, 125), 0],
	# light: at the gates and where lanes meet
	["lantern_post", Vector2i(126, 53), 0], ["lantern_post", Vector2i(101, 106), 0], ["lantern_post", Vector2i(169, 106), 1], ["lantern_post", Vector2i(151, 162), 0],
	["lantern_post", Vector2i(131, 69), 1], ["lantern_post", Vector2i(116, 80), 0], ["lantern_post", Vector2i(131, 86), 1], ["lantern_post", Vector2i(157, 90), 0], ["lantern_post", Vector2i(127, 98), 0],
	["lantern_post", Vector2i(132, 111), 1], ["lantern_post", Vector2i(115, 114), 0], ["lantern_post", Vector2i(150, 130), 0], ["lantern_post", Vector2i(158, 65), 0],
	["lantern_post", Vector2i(151, 146), 0], ["lantern_post", Vector2i(129, 163), 0], ["lantern_post", Vector2i(157, 158), 1],
	["lantern_post", Vector2i(117, 127), 0], ["lantern_post", Vector2i(127, 131), 0], ["lantern_post", Vector2i(116, 138), 1], ["lantern_post", Vector2i(104, 141), 0], ["lantern_post", Vector2i(127, 140), 0], ["lantern_post", Vector2i(113, 148), 0],
	["lantern_post", Vector2i(110, 154), 0], ["lantern_post", Vector2i(107, 127), 1], ["lantern_post", Vector2i(130, 149), 0], ["lantern_post", Vector2i(116, 161), 1], ["lantern_post", Vector2i(141, 147), 0],
]
## Trees left standing when the village was cleared, and planted since: [prop, foot in tiles, turned round]. (tools/town_layout.gd
## puts them in the map, and small rocks, weeds and shrubs by chance on what is free.)
const TREES: Array = [
	["tree_round", Vector2(167.6, 140.6), false], ["birch", Vector2(115.0, 76.6), false], ["tree_young", Vector2(132.6, 106.4), true],
	["tree_round", Vector2(142.6, 57.4), true], ["birch_pair", Vector2(133.4, 58.4), false], ["tree_young", Vector2(131.8, 72.6), false], ["tree_tall", Vector2(165.0, 102.4), false],
	["birch", Vector2(149.4, 126.8), true], ["tree_round", Vector2(122.8, 163.0), true], 
	["tree_young", Vector2(167.4, 161.4), true], ["tree_young", Vector2(141.0, 163.2), false],
	["birch", Vector2(169.0, 61.0), false], ["birch_pair", Vector2(168.8, 122.6), true], ["tree_young", Vector2(112.6, 67.6), true], ["birch", Vector2(169.4, 91.0), false],
]
## The town's gates (cells of the fort) and what else its walls have.
const WALLS := Rect2i(49, 25, 37, 58) ## cells
const TOWERS: Array[Vector2i] = [Vector2i(49, 25), Vector2i(85, 25), Vector2i(49, 82), Vector2i(85, 82), Vector2i(75, 82), Vector2i(78, 82), Vector2i(49, 52), Vector2i(49, 56),
	Vector2i(85, 52), Vector2i(85, 56), Vector2i(62, 25), Vector2i(66, 25)]
const GATES: Array[Vector2i] = [Vector2i(76, 82), Vector2i(77, 82), Vector2i(49, 54), Vector2i(85, 54), Vector2i(64, 25)]
const STAIRS: Array[Vector3i] = [Vector3i(53, 25, Fort.Side.S), Vector3i(83, 25, Fort.Side.S), Vector3i(49, 45, Fort.Side.E), Vector3i(85, 38, Fort.Side.W)]


static func rect_of(building: StringName) -> Rect2i:
	return BUILDINGS[building]["rect"] if BUILDINGS.has(building) else YARDS.get(building, Rect2i())


## Places of work under the open sky.
const YARDS: Dictionary = {&"quarry": Rect2i(101, 53, 11, 12), &"fields": Rect2i(100, 126, 28, 37), &"kilnyard": Rect2i(156, 108, 14, 12), &"shore": Rect2i(172, 100, 9, 9),
	&"stockyard": Rect2i(157, 131, 12, 9), &"market": Rect2i(127, 119, 24, 20), &"yard": Rect2i(158, 152, 9, 8), &"stable": Rect2i(142, 110, 11, 10), &"pens": Rect2i(112, 53, 56, 23)}


## The building a tile is in (&"" outside).
static func building_at(tile: Vector2i) -> StringName:
	for id: StringName in BUILDINGS:
		if (BUILDINGS[id]["rect"] as Rect2i).has_point(tile):
			return id
	return &""


## Is the tile the plot's, its walls included?
static func in_plot(id: StringName, tile: Vector2i) -> bool:
	return (PLOTS[id]["rect"] as Rect2i).has_point(tile) and not (PLOTS[id]["cut"] as Array).any(func(c: Rect2i) -> bool: return c.has_point(tile))


## What stands on each tile of a plot's edge: tile -> piece ("" an opening).
static func border(id: StringName) -> Dictionary:
	var out := {}
	for at in ring(PLOTS[id]["rect"], PLOTS[id]["cut"]):
		out[at] = PLOTS[id]["edge"]
		for rule: Array in PLOTS[id]["borders"]:
			if (rule[0] as Rect2i).has_point(at):
				out[at] = rule[1]
				break
	return out


## The tiles of the fence round a piece of ground with corners cut out of it.
static func ring(ground_: Rect2i, cuts: Array) -> Array[Vector2i]:
	var inside := func(t: Vector2i) -> bool: return ground_.has_point(t) and not cuts.any(func(c: Rect2i) -> bool: return c.has_point(t))
	var out: Array[Vector2i] = []
	for y in range(ground_.position.y, ground_.end.y):
		for x in range(ground_.position.x, ground_.end.x):
			var t := Vector2i(x, y)
			if inside.call(t) and range(9).any(func(k: int) -> bool: return not inside.call(t + Vector2i(k % 3 - 1, k / 3 - 1))):
				out.append(t)
	return out


## The town's ground at a tile corner: 0 beaten earth, 1 grass, -1 not the town's business.
static func ground(at: Vector2) -> int:
	var strayed := at + Vector2(1.15 * sin(at.y * 0.24 + 0.8) + 0.55 * sin(at.y * 0.57 + at.x * 0.13), 1.15 * sin(at.x * 0.21 + 2.1) + 0.55 * sin(at.x * 0.53 - at.y * 0.11))
	var worn := 1.0 + 0.30 * sin(at.x * 0.31 + at.y * 0.23) + 0.18 * sin(at.x * 0.71 - at.y * 0.47) # wider here, a track there
	var wobble := 0.35 * sin(at.x * 1.7 + at.y * 0.9) + 0.25 * sin(at.y * 2.3 - at.x * 0.7)
	for street: Array in STREETS:
		var wide := maxf(float(street[0]) * worn, 0.8) + (wobble * 2.0 if float(street[0]) > 3.0 else wobble * 0.3)
		for i in range(1, street.size() - 1):
			if strayed.distance_to(Geometry2D.get_closest_point_to_segment(strayed, street[i], street[i + 1])) <= wide:
				return 0
	for id: StringName in BUILDINGS: # from every door down to its street
		var r: Rect2i = BUILDINGS[id]["rect"]
		for door: Vector2i in BUILDINGS[id]["doors"]:
			if Rect2(r.position + door, Vector2(1, 4)).grow_individual(0.4, 0, 0.4, 0).has_point(at):
				return 0
	for id: StringName in PENS: # trodden before the animals' houses, grass everywhere else
		var gate: Vector2i = PENS[id]["gate"]
		if at.distance_to(Vector2(gate) + Vector2(0.5, 0.5)) < 1.2:
			return 0
		for row: Array in PENS[id]["things"]:
			if at.distance_to(Vector2(row[1] as Vector2i) + Vector2(1.4, 1.6)) < 1.7 + wobble:
				return 0
	if Rect2(HomeStarter.HOUSE).grow(-1.0).has_point(at):
		return 0
	for id: StringName in PLOTS: # (corner by corner: what is inside the walls)
		if range(4).all(func(k: int) -> bool: return in_plot(id, Vector2i(at) - Vector2i(k & 1, k >> 1))):
			return 0
	for id: StringName in BUILDINGS:
		if Rect2(BUILDINGS[id]["rect"] as Rect2i).grow(-1.0).has_point(at):
			return 0
	return 1 if Rect2(TOWN).grow(1.0).has_point(at) else -1
