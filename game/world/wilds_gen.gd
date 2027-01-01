class_name WildsGen
extends RefCounted
## The forest beyond the old map, worked out from a seed: ask for any tile or chunk and it is always the same,
## in every game and on every player's PC. The old map (CORE: the town, the lake and the forest round them,
## test_map.tscn) lies in the middle; its ground goes on seamlessly out here. Tiles; nothing is kept in files.
## Wilds puts it on the screen.

const RECT := Rect2i(-720, -504, 1752, 1200) ## the whole land, 34 times the old map
const CORE := Rect2i(0, 0, 304, 202)
const CHUNK := 24
const SEED := 2026
const WATER_CELL := 88 ## tiles: at most one pond or lake in each square of this size
## Roads of beaten earth from the town's gates to the ends of the land.
const ROADS: Array = [
	[Vector2(129, 51), Vector2(128, 40), Vector2(128, 20), Vector2(122, -40), Vector2(150, -150), Vector2(138, -260), Vector2(150, -360), Vector2(134, -436), Vector2(146, -504)],
	[Vector2(101, 109), Vector2(84, 111), Vector2(50, 108), Vector2(0, 104), Vector2(-90, 118), Vector2(-240, 84), Vector2(-380, 110), Vector2(-528, 92), Vector2(-630, 118), Vector2(-720, 104)],
	[Vector2(171, 109), Vector2(180, 113), Vector2(206, 115), Vector2(250, 106), Vector2(304, 104), Vector2(400, 128), Vector2(560, 90), Vector2(700, 122), Vector2(840, 106), Vector2(940, 82), Vector2(1032, 98)],
	[Vector2(154, 165), Vector2(150, 180), Vector2(152, 202), Vector2(170, 280), Vector2(140, 380), Vector2(166, 470), Vector2(150, 552), Vector2(170, 632), Vector2(158, 696)],
]
const ROAD_HALF := 1.5
const NAMES_A: Array[String] = ["OTTER", "HERON", "WITCH", "CROW", "ELDER", "HAG'S", "PIKE", "ASHEN", "MOSS", "ROOK", "DEER", "WOLF", "HOLLOW",
	"BRIAR", "RAVEN", "SILENT", "HART'S", "MONK'S", "ADDER", "THORN", "OWL", "LOST", "TWILIGHT", "MISER'S", "SALLOW", "BADGER", "WINTER", "PALE", "DROWNED"]
const NAMES_B: Array[String] = ["MERE", "POOL", "TARN", "WATER", "MARSH"]
## Parts of the forest, by where he is.
const REGIONS: Array[String] = ["NORTHWOLD", "THE HIGH BRAKES", "FROSTFELL EDGE", "WESTMARCH", "WHISPERWOOD", "EASTMERE WOODS", "THORNWEALD", "SOUTHDOWN WOODS", "GALLOWS FEN"]

const TREES := {"birch": 0.8, "birch_pair": 0.6, "dead_tree": 0.5, "dead_trunk_broken": 0.25, "oak_large": 1.3, "tree_round": 1.3, "tree_tall": 1.3, "tree_young": 0.8}
const LARGE := {"boulder_large": 0.6, "bramble_large": 1.0, "fern_large": 1.0, "log_large": 1.0, "stump_large": 0.5, "twig_shrub_large": 1.0}
const SMALL := {"bramble": 1.0, "branch": 1.0, "bush_round": 1.0, "dead_bush": 1.0, "dead_sapling": 1.0, "fern": 1.0, "grass_tuft": 1.0, "mushrooms": 0.6,
	"rock_small": 0.6, "sapling": 1.0, "shrub_leafy": 1.0, "sticks": 1.0, "stones": 0.7, "stump_cut": 0.3, "stump_mossy": 0.6, "twig_shrub": 1.0}
const ROCKY := {"boulder_large": 1.0, "rock_small": 1.4, "iron_rock": 1.6, "stones": 0.8}
const REEDS: Array[String] = ["reeds_1", "reeds_2", "reeds_3", "reeds_4", "cattails_1", "cattails_2", "cattails_3", "cattails_4"]


static func is_tree(prop: String) -> bool:
	return TREES.has(prop) or prop.begins_with("land_") and prop.contains("_tree_")


## Something common that grows (it takes on the color of a giant's land).
static func is_plant(prop: String) -> bool:
	if TREES.has(prop):
		return true
	for kind: String in ["bramble", "bush", "fern", "grass", "shrub", "sapling", "sedge", "reeds", "cattails", "twig", "dead_bush"]:
		if prop.begins_with(kind):
			return true
	return false


var _dirt := FastNoiseLite.new()
var _thick := FastNoiseLite.new()
var _broad := FastNoiseLite.new()
var _bank := FastNoiseLite.new()
var _rock := FastNoiseLite.new()
var _waters: Dictionary = {} # square -> {} or {"at", "lobes", "lake", "name", "reach"}
var _feet: Dictionary = {} # prop -> Vector2 footprint px (zero: walk through)
var _wang: Array[Vector2i] = []


func _init(tiles: Dictionary) -> void:
	for bits in 16: # top left, top right, bottom left, bottom right
		var key := ""
		for i in 4:
			key += "G" if bits & (1 << i) else "D"
		_wang.append(tiles[key])
	_dirt.seed = SEED
	_dirt.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_dirt.frequency = 0.08
	_dirt.fractal_octaves = 3
	_thick.seed = 77
	_thick.frequency = 0.012
	_broad.seed = 311
	_broad.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_broad.frequency = 0.014
	_bank.seed = 4711
	_bank.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_bank.frequency = 0.2
	_rock.seed = 905
	_rock.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_rock.frequency = 0.02
	for entry: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://data/world/forest_props.json")):
		var foot: Variant = entry["footprint"]
		_feet[entry["name"]] = Vector2(foot[0], foot[1]) if foot != null else Vector2.ZERO
	RiverMap.prepare()
	OldGraveyard.things() # (worked out once, before any thread asks)
	var stones: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world/graveyard_props.json"))
	for prop: String in stones:
		_feet[prop] = Vector2(float(stones[prop]["half"]) * 2.0, stones[prop]["deep"])
	var tents: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world/goblin_camp_props.json"))
	for prop: String in tents:
		_feet[prop] = Vector2(float(tents[prop]["half"]) * 2.0, tents[prop]["deep"])
	GoblinCamp.prepare(self)


static func region_name(tile: Vector2i) -> String:
	if CORE.has_point(tile):
		return REGIONS[4]
	var c := 0 if tile.x < CORE.position.x - 40 else (2 if tile.x >= CORE.end.x + 40 else 1)
	var r := 0 if tile.y < CORE.position.y - 40 else (2 if tile.y >= CORE.end.y + 40 else 1)
	return REGIONS[r * 3 + c]


# ---------------------------------------------------------------- water

## The pond or lake of a square of the land ({} if it has none).
func water_in(square: Vector2i) -> Dictionary:
	if _waters.has(square):
		return _waters[square]
	var found := {}
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([SEED, "water", square])
	var middle := (Vector2(square) + Vector2(0.5, 0.5)) * WATER_CELL
	if rng.randf() < 0.82:
		var lake := rng.randf() < 0.16
		var lobes: Array = []
		var reach := 0.0
		if lake:
			lobes.append([0.0, 0.0, rng.randf_range(9.0, 13.0), rng.randf_range(6.5, 8.5)])
			for i in rng.randi_range(1, 3):
				lobes.append([rng.randf_range(-10, 10), rng.randf_range(-5, 5), rng.randf_range(4.5, 7.5), rng.randf_range(3.5, 5.0)])
		else:
			lobes.append([0.0, 0.0, rng.randf_range(4.8, 7.8), rng.randf_range(3.5, 5.6)])
		for l: Array in lobes:
			reach = maxf(reach, maxf(absf(l[0]) + l[2], absf(l[1]) + l[3]))
		var free := WATER_CELL / 2.0 - reach - 8.0
		var at := (middle + Vector2(rng.randf_range(-free, free), rng.randf_range(-free, free))).round()
		var far := reach + 12.0
		var box := Rect2(at - Vector2(far, far), Vector2(far, far) * 2.0)
		var dry := Rect2(RECT).encloses(box) and not box.intersects(Rect2(CORE)) and _road_at(at) > reach + 4.0 and RiverMap.middle_near(at, reach + 24.0) == Vector2.INF
		if dry:
			found = {"at": at, "lobes": lobes, "lake": lake, "reach": reach,
				"name": "%s %s" % [NAMES_A[rng.randi() % NAMES_A.size()], "LAKE" if lake else NAMES_B[rng.randi() % NAMES_B.size()]]}
	_waters[square] = found
	return found


## Every pond and lake out here.
func all_waters() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for y in range(floori(float(RECT.position.y) / WATER_CELL), ceili(float(RECT.end.y) / WATER_CELL)):
		for x in range(floori(float(RECT.position.x) / WATER_CELL), ceili(float(RECT.end.x) / WATER_CELL)):
			var w := water_in(Vector2i(x, y))
			if not w.is_empty():
				out.append(w)
	return out


## Tiles from the waterline at a tile corner: negative in the water, INF far from any.
func shore(at: Vector2) -> float:
	return minf(_pond_shore(at), RiverMap.bank(at))


func _pond_shore(at: Vector2) -> float:
	var w := water_in(Vector2i((at / WATER_CELL).floor()))
	if w.is_empty():
		return INF
	var p := at - (w["at"] as Vector2)
	if maxf(absf(p.x), absf(p.y)) > float(w["reach"]) + 6.0:
		return INF
	var best := INF
	for l: Array in w["lobes"]:
		var q := p - Vector2(l[0], l[1])
		var a := q.angle()
		var r := float(l[2]) * float(l[3]) / sqrt(pow(float(l[3]) * cos(a), 2.0) + pow(float(l[2]) * sin(a), 2.0))
		best = minf(best, q.length() - r)
	return best + _bank.get_noise_2dv(at) * 1.4


# ---------------------------------------------------------------- ground

## Tiles from the middle of the nearest road.
func _road_at(at: Vector2) -> float:
	var best := INF
	for road: Array in ROADS:
		for i in road.size() - 1:
			best = minf(best, at.distance_to(Geometry2D.get_closest_point_to_segment(at, road[i], road[i + 1])))
	return best


## A road runs over this spot (it wanders a little)?
func road(at: Vector2) -> float:
	return _road_at(at + Vector2(sin(at.y * 0.11) * 2.2, sin(at.x * 0.09) * 2.2)) - 0.3 * sin(at.x * 1.7 + at.y * 0.9)


## Bare dirt at a tile corner? (roads: those near, or null to look)
func is_dirt(corner: Vector2, near_road: bool = true) -> bool:
	return (_dirt.get_noise_2dv(corner) > 0.22 and not _kept(corner)) or _pond_shore(corner) < 2.2 or RiverMap.is_bare(corner, RiverMap.bank(corner)) or (near_road and road(corner) < ROAD_HALF) or OldGraveyard.trodden(corner) or GoblinCamp.trodden(corner)


## The graveyard's own ground: only its paths are bare.
func _kept(corner: Vector2) -> bool:
	return Rect2(OldGraveyard.AT).has_point(corner)


## The ground tile at a cell outside the old map.
func atlas(cell: Vector2i) -> Vector2i:
	var bits := 0
	for i in 4:
		if not is_dirt(Vector2(cell + Vector2i(i & 1, i >> 1))):
			bits |= 1 << i
	return _wang[bits]


## A chunk of the land: {"tiles": [[cell, atlas, alternative]], "props": [[name, position, flipped]], "lilies": [...], "solid": {}}.
## Only what lies outside the old map.
func chunk(key: Vector2i) -> Dictionary:
	var work := begin(key)
	while not step(work):
		pass
	return work["out"]


## The same a piece at a time (LandWorker): begin, then step until it says it is done; it is in "out" then.
func begin(key: Vector2i) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([SEED, "chunk", key])
	var side := CHUNK + 1
	var bank := PackedFloat32Array()
	bank.resize(side * side)
	var way := PackedFloat32Array()
	way.resize(side * side)
	return {"key": key, "rng": rng, "stage": 0, "row": 0, "near_road": _road_at(Vector2(key * CHUNK) + Vector2(12, 12)) < 26.0,
		"bank": bank, "way": way, "trees": [], "round": [], "dirt": [], "cells": [] as Array[Vector2i], "taken": {}, "ring": {},
		"out": {"tiles": [], "props": [], "lilies": [], "solid": {}}}


func step(work: Dictionary) -> bool:
	var key: Vector2i = work["key"]
	var rng: RandomNumberGenerator = work["rng"]
	var from := key * CHUNK
	var side := CHUNK + 1
	if work["stage"] == 0: # the corners, five rows at a time
		var near_road: bool = work["near_road"]
		var dirt: Array = work["dirt"]
		for y in range(work["row"], work["row"] + 5):
			for x in side:
				var at := Vector2(from + Vector2i(x, y))
				var i := y * side + x
				var b := shore(at)
				var w := road(at) if near_road else INF
				work["bank"][i] = b
				work["way"][i] = w
				dirt.append((b < 2.2 and _pond_shore(at) < 2.2) or (b < 3.0 and RiverMap.is_bare(at, RiverMap.bank(at))) or w < ROAD_HALF or (_dirt.get_noise_2dv(at) > 0.22 and not _kept(at)) or OldGraveyard.trodden(at) or GoblinCamp.trodden(at))
		work["row"] += 5
		if work["row"] >= side:
			work["stage"] = 1
		return false
	var bank: PackedFloat32Array = work["bank"]
	var way: PackedFloat32Array = work["way"]
	var cells: Array[Vector2i] = work["cells"]
	var props: Array = work["out"]["props"]
	var lilies: Array = work["out"]["lilies"]
	var solid: Dictionary = work["out"]["solid"]
	var ring: Dictionary = work["ring"]
	var taken: Dictionary = work["taken"]
	var here := cells.size() / 2560.0 # the numbers below are for 2560 tiles
	match int(work["stage"]):
		1:
			var dirt: Array = work["dirt"]
			var tiles: Array = work["out"]["tiles"]
			for y in CHUNK:
				for x in CHUNK:
					var cell := from + Vector2i(x, y)
					var alt := rng.randi_range(0, 7)
					if CORE.has_point(cell) or not RECT.has_point(cell):
						continue
					var i := y * side + x
					var bits := (0 if dirt[i] else 1) | (0 if dirt[i + 1] else 2) | (0 if dirt[i + side] else 4) | (0 if dirt[i + side + 1] else 8)
					tiles.append([cell, _wang[bits], alt if bits == 0 or bits == 15 else 0])
					if not OldGraveyard.holds(cell) and not GoblinCamp.holds(cell): # (nothing grows there by chance)
						cells.append(Vector2i(x, y))
			_graves(from, props, solid, ring, taken, rng)
		2: # what stands there
			_shuffle(cells, rng)
			for c in cells: # trees, thick here and thin there
				var at := _base(from + c)
				var i := c.y * side + c.x
				var wood := _broad.get_noise_2dv(Vector2(from + c))
				var deep := Lairland.wild(Vector2(from + c))
				var chance := clampf(((_thick.get_noise_2dv(at) + 1.0) * 0.5 - 0.55 + wood * 0.13 + deep * 0.05) * 1.25, 0.0, 0.5)
				if rng.randf() < chance and bank[i] > 3.4 and way[i] > ROAD_HALF + 1.4:
					var his := Lairland.tree(Vector2(from + c), rng)
					if his == "":
						his = _pick(DEEP_TREES if rng.randf() < deep * 1.1 - 0.1 else TREES, rng)
						if his in ["tree_young", "birch", "birch_pair"] and rng.randf() < deep * 1.3: # (blossoms and birches are for the edge of the forest)
							his = "oak_large" if rng.randf() < 0.5 else "tree_tall"
					if his.begins_with("land_"):
						if _crowded(Vector2(c), work["trees"], rng):
							continue
						for k in 3: # (never two alike side by side)
							if not (work["trees"] as Array).any(func(t: Array) -> bool: return t[1] == his and (t[0] as Vector2).distance_to(Vector2(c)) < 9.0):
								break
							var else_ := Lairland.tree(Vector2(from + c), rng) if not his.begins_with("land_deep") else _pick(DEEP_TREES, rng)
							his = else_ if else_ != "" else his
					if _solid(his, c, from, props, solid, ring, taken, rng):
						work["trees"].append([Vector2(c), his])
						work["round"].append([c, his])
		3:
			var rocky := _rock.get_noise_2dv(Vector2(from) + Vector2(12, 12)) > 0.42
			_shuffle(cells, rng)
			for n in mini(roundi((45.0 + (60.0 if rocky else 0.0)) * here), cells.size()):
				var c := cells[n]
				var i := c.y * side + c.x
				if bank[i] > 3.0 and way[i] > ROAD_HALF + 1.2:
					var his := Lairland.thing(Vector2(from + c), rng)
					var what := his if his != "" else _pick(ROCKY if rocky and rng.randf() < 0.75 else LARGE, rng)
					if _any(what, c, from, props, solid, ring, taken, rng) and (_feet[what] as Vector2).x > 0.0:
						work["round"].append([c, what])
			_warn(cells, from, bank, way, props, solid, ring, taken, work["round"], rng)
		4:
			_traces(cells, from, bank, way, props, solid, ring, taken, rng)
			_shuffle(cells, rng)
			var left := roundi(170.0 * here)
			for c in cells:
				if left <= 0:
					break
				var i := c.y * side + c.x
				if bank[i] > 2.6 and way[i] > ROAD_HALF + 0.6:
					var his := Lairland.thing(Vector2(from + c), rng) if rng.randf() < 0.55 else ""
					if his == "" and Lairland.bare(Vector2(from + c)):
						left -= 1
					elif _any(his if his != "" else _pick(SMALL, rng), c, from, props, solid, ring, taken, rng):
						left -= 1
			_undergrowth(work["round"], from, bank, way, props, lilies, solid, rng)
			for n in roundi(450.0 * here):
				var c := cells[rng.randi() % cells.size()]
				var i := c.y * side + c.x
				if solid.has(c) or bank[i] <= 2.4 or way[i] <= ROAD_HALF:
					continue
				var who := Lairland.growth(Vector2(from + c), rng)
				if who != "" and rng.randf() < 0.42: # (each land has low plants of its own)
					var spot := Vector2((from + c) * 16) + Vector2(rng.randi_range(2, 14), rng.randi_range(6, 15))
					if rng.randf() < 0.24:
						lilies.append(["land_%s_flat_%d" % [who, _flat(rng)], spot, rng.randf() < 0.5])
					else:
						props.append(["land_%s_low_%d" % [who, rng.randi_range(1, Lairland.LOWS)], spot, rng.randf() < 0.5])
				elif not Lairland.bare(Vector2(from + c)):
					props.append(["grass_clump_%d" % rng.randi_range(1, 8), Vector2((from + c) * 16) + Vector2(rng.randi_range(2, 14), rng.randi_range(6, 15)), rng.randf() < 0.5])
		_: # the banks: reeds, sedge, marshwort, stones; lilies on the water near them
			for c in cells:
				var i := c.y * side + c.x
				var b := bank[i]
				if b > 3.0 or b < -3.2 or taken.has(c):
					continue
				var wet := (1 if b < 0.0 else 0) + (1 if bank[i + 1] < 0.0 else 0) + (1 if bank[i + side] < 0.0 else 0) + (1 if bank[i + side + 1] < 0.0 else 0)
				var mid := Vector2((from + c) * 16) + Vector2(8, 8)
				if RiverMap.bank(Vector2(from + c)) < 6.0: # running water: no lilies, few reeds
					var edge := Rivers.dress(from + c, rng)
					if not edge.is_empty() and way[i] > ROAD_HALF + 2.0:
						props.append(edge)
					continue
				var roll := rng.randf()
				if wet == 4:
					if roll < 0.16 and (c.x + c.y) % 2 == 0:
						lilies.append(["lily_flower_%d" % rng.randi_range(1, 2) if rng.randf() < 0.22 else "lily_pad_%d" % rng.randi_range(1, 5),
							mid + Vector2(rng.randi_range(-3, 3), rng.randi_range(3, 6)), rng.randf() < 0.5])
				elif wet >= 1:
					if roll < 0.48:
						props.append([REEDS[rng.randi() % REEDS.size()], mid + Vector2(rng.randi_range(-3, 3), rng.randi_range(2, 6)), rng.randf() < 0.5])
				elif b < 2.0 and roll < 0.4:
					props.append([("marshwort_%d" % rng.randi_range(1, 3)) if roll < 0.08 else ("pond_stone_%d" % rng.randi_range(1, 2) if roll < 0.14 else "sedge_%d" % rng.randi_range(1, 2)),
						mid + Vector2(rng.randi_range(-3, 3), 4), rng.randf() < 0.5])
			for n in range(props.size() - 1, -1, -1): # (a camp's patches lie flat, too)
				if String(props[n][0]).contains("_flat_"):
					lilies.append(props.pop_at(n))
			return true
	work["stage"] += 1
	return false


## Deeper in, old trees take the place of blossoms and birches.
const DEEP_TREES := {"land_deep_tree_5": 1.3, "land_deep_tree_6": 1.6, "land_deep_tree_7": 1.1, "land_deep_tree_8": 0.7, "oak_large": 0.5, "tree_tall": 0.5, "dead_tree": 0.5, "dead_trunk_broken": 0.3}
const CREEPERS := {"fern": 1.2, "mushrooms": 0.5, "grass_clump_1": 1.0, "grass_clump_3": 1.0, "grass_clump_5": 1.0, "grass_clump_7": 1.0, "sticks": 0.5, "stones": 0.35, "sapling": 0.5}


## These stand in each other's way more than the slim common ones: never a row of them one over the other.
static func _crowded(c: Vector2, trees: Array, rng: RandomNumberGenerator) -> bool:
	var room := rng.randf_range(0.75, 1.25)
	for t: Array in trees:
		var d := ((t[0] as Vector2) - c).abs()
		if d.x < 2.6 * room and d.y < 4.0 * room:
			return true
	return false


static func _flat(rng: RandomNumberGenerator) -> int:
	return rng.randi_range(1, Lairland.FLATS)


## What grows and lies round the foot of every tree and rock, as in a real wood: thick on one side, thin on the other, litter under it.
func _undergrowth(round_: Array, from: Vector2i, bank: PackedFloat32Array, way: PackedFloat32Array, props: Array, lilies: Array, solid: Dictionary, rng: RandomNumberGenerator) -> void:
	for q: Array in round_:
		var c: Vector2i = q[0]
		var foot := _base(from + c)
		var who := Lairland.growth(Vector2(from + c), rng)
		var his := String(q[1]).begins_with("land_")
		if who == "" and rng.randf() < 0.45:
			continue # (round the town it stays airy)
		var half := maxf((_feet[q[1]] as Vector2).x / 2.0, 8.0)
		var side := rng.randf() * TAU # where most of it grows
		for n in rng.randi_range(1, 3) + (1 if his else 0):
			var a := side + rng.randfn(0.0, 0.9)
			var at := foot + Vector2(cos(a) * (half + rng.randf_range(4.0, 15.0)), sin(a) * (half * 0.35 + rng.randf_range(3.0, 11.0)) - 2.0)
			var cell := Vector2i((at / 16.0).floor()) - from
			if cell.x < 0 or cell.y < 0 or cell.x >= CHUNK or cell.y >= CHUNK or solid.has(cell) and absf(at.x - foot.x) < half or bank[cell.y * (CHUNK + 1) + cell.x] < 2.2 or way[cell.y * (CHUNK + 1) + cell.x] < ROAD_HALF:
				continue
			props.append(["land_%s_low_%d" % [who, rng.randi_range(1, Lairland.LOWS)] if who != "" and rng.randf() < 0.85 else _pick(CREEPERS, rng), at.round(), rng.randf() < 0.5])
		if who != "" and rng.randf() < 0.55:
			lilies.append(["land_%s_flat_%d" % [who, _flat(rng)], (foot + Vector2(rng.randf_range(-1, 1) * (half + 10.0), rng.randf_range(0.0, 12.0))).round(), rng.randf() < 0.5])


## What warns whoever goes on: claw marks, an overturned cart, old bones, a skull on a post; more of it the deeper he is.
func _warn(cells: Array[Vector2i], from: Vector2i, bank: PackedFloat32Array, way: PackedFloat32Array, props: Array, solid: Dictionary, ring: Dictionary, taken: Dictionary, round_: Array, rng: RandomNumberGenerator) -> void:
	if cells.size() < 100 or rng.randf() > Lairland.wild(Vector2(from) + Vector2(12, 12)) * 0.75:
		return
	var what := "land_deep_edge_%d" % rng.randi_range(1, 4)
	var near := what.ends_with("2") or what.ends_with("4") # (a cart and a post are found by the road, if there is one)
	for n in 16:
		var c := cells[rng.randi() % cells.size()]
		var i := c.y * (CHUNK + 1) + c.x
		if bank[i] > 3.0 and way[i] > ROAD_HALF + 1.6 and (not near or n > 9 or way[i] < 6.0) and _solid(what, c, from, props, solid, ring, taken, rng):
			round_.append([c, what])
			return


## Whose land it is shows before anybody is seen: webs and cocoons, stones of the dead, sick mushrooms, a carcass, a totem (docs/factions.md "Traces").
const TRACES := {&"goblins": {"totem": 1.0, "cage": 0.5}, &"dead": {"wall": 2.0, "lean": 1.0, "tower": 0.7, "cage": 0.5}, &"orcs": {"totem": 1.2, "wall": 0.4, "cage": 0.4}, &"nature": {"pot": 2.2, "wall": 1.0, "lean": 1.0, "cage": 0.8},
	&"mire": {"totem": 1.0, "cage": 1.0}, &"beasts": {"pot": 1.4, "totem": 1.4, "tower": 1.0, "cage": 0.5}, &"spiders": {"tower": 2.0, "totem": 1.6, "cage": 1.4, "wall": 1.0}}
const TRACE_COUNT := {&"goblins": 0.25, &"dead": 0.9, &"orcs": 0.4, &"nature": 1.8, &"mire": 0.6, &"beasts": 0.8, &"spiders": 2.2} ## a chunk


func _traces(cells: Array[Vector2i], from: Vector2i, bank: PackedFloat32Array, way: PackedFloat32Array, props: Array, solid: Dictionary, ring: Dictionary, taken: Dictionary, rng: RandomNumberGenerator) -> void:
	if cells.size() < 60:
		return
	var mid := Vector2(from) + Vector2(12, 12)
	var zone := Territory.zone(mid)
	if zone == 0:
		return
	var who := Territory.people(mid)
	var left := float(TRACE_COUNT[who]) * (0.6 if zone == 1 else 1.0)
	while left > 0.0:
		if left < 1.0 and rng.randf() > left:
			return
		left -= 1.0
		var piece := String(GoblinCamp.PREFIX[who]) + "_" + _pick(TRACES[who], rng)
		for n in 12:
			var c := cells[rng.randi() % cells.size()]
			var i := c.y * (CHUNK + 1) + c.x
			if bank[i] > 2.6 and way[i] > ROAD_HALF + 2.0 and _any(piece, c, from, props, solid, ring, taken, rng):
				break


## What of the old graveyard lies in this chunk, and the grass between the stones.
func _graves(from: Vector2i, props: Array, solid: Dictionary, ring: Dictionary, taken: Dictionary, rng: RandomNumberGenerator) -> void:
	var here := Rect2i(from, Vector2i(CHUNK, CHUNK))
	for corner: Vector2i in [from, from + Vector2i(CHUNK, 0), from + Vector2i(0, CHUNK), from + Vector2i(CHUNK, CHUNK)]: # (a chunk is smaller than a camp)
		var camp := GoblinCamp.near(Vector2(corner))
		if not camp.is_empty():
			_stamp(GoblinCamp.things_of(camp), from, props, solid, ring, taken)
			break
	if not here.grow(6).intersects(OldGraveyard.AT):
		return
	_stamp(OldGraveyard.things(), from, props, solid, ring, taken)
	for y in CHUNK:
		for x in CHUNK:
			var cell := from + Vector2i(x, y)
			if not OldGraveyard.holds(cell) or taken.has(Vector2i(x, y)) or OldGraveyard.trodden(Vector2(cell) + Vector2(0.5, 0.5)):
				continue
			var roll := rng.randf()
			var spot := Vector2(cell * 16) + Vector2(rng.randi_range(3, 13), rng.randi_range(7, 15))
			if roll < 0.3:
				props.append(["grass_clump_%d" % rng.randi_range(1, 8), spot, rng.randf() < 0.5])
			elif roll < 0.4:
				props.append([["grass_tuft", "fern", "dead_bush", "mushrooms"][rng.randi() % 4], spot, rng.randf() < 0.5])


## Puts a landmark's things into this chunk: [prop, foot, turned round, tile].
func _stamp(things: Array, from: Vector2i, props: Array, solid: Dictionary, ring: Dictionary, taken: Dictionary) -> void:
	for t: Array in things:
		var foot: Vector2 = _feet[t[0]]
		var at: Vector2 = t[1]
		if foot.x <= 0.0 and String(t[0]).begins_with("land_"): # (low growth, litter)
			if Rect2i(from, Vector2i(CHUNK, CHUNK)).has_point(t[3]):
				props.append([t[0], at, t[2]])
			continue
		var under := Rect2i(t[3], Vector2i.ONE)
		if foot.x > 0.0:
			var a := Vector2i(((at + Vector2(-foot.x / 2.0 + 2.0, -foot.y + 2.0)) / 16.0).floor())
			under = Rect2i(a, Vector2i(((at + Vector2(foot.x / 2.0 - 2.0, 0)) / 16.0).floor()) - a + Vector2i.ONE)
		for y in range(under.position.y, under.end.y):
			for x in range(under.position.x, under.end.x):
				var c := Vector2i(x, y) - from
				if c.x >= 0 and c.y >= 0 and c.x < CHUNK and c.y < CHUNK:
					taken[c] = true
					solid[c] = true
					for k in 9:
						ring[c + Vector2i(k % 3 - 1, k / 3 - 1)] = true
		if Rect2i(from, Vector2i(CHUNK, CHUNK)).has_point(t[3]):
			props.append([t[0], at, t[2]])


static func _base(cell: Vector2i) -> Vector2:
	return Vector2(cell.x * 16 + 8, cell.y * 16 + 13)


## Solid things keep a free tile round them, and off the first row and column of their chunk (so they do that
## toward the next chunk's too).
func _solid(prop: String, c: Vector2i, from: Vector2i, props: Array, solid: Dictionary, ring: Dictionary, taken: Dictionary, rng: RandomNumberGenerator) -> bool:
	var foot: Vector2 = _feet[prop]
	var base := _base(c)
	var x0 := mini(floori((base.x - foot.x / 2.0 + 3.0) / 16.0), c.x)
	var x1 := maxi(floori((base.x + foot.x / 2.0 - 3.0) / 16.0), c.x)
	var y0 := mini(floori((base.y - foot.y + 3.0) / 16.0), c.y)
	if x0 < 1 or y0 < 1 or x1 >= CHUNK:
		return false
	for y in range(y0, c.y + 1):
		for x in range(x0, x1 + 1):
			var t := Vector2i(x, y)
			if solid.has(t) or ring.has(t) or taken.has(t) or CORE.grow(1).has_point(from + t) or not RECT.grow(-1).has_point(from + t):
				return false
	for y in range(y0, c.y + 1):
		for x in range(x0, x1 + 1):
			solid[Vector2i(x, y)] = true
			taken[Vector2i(x, y)] = true
			for k in 9:
				ring[Vector2i(x + k % 3 - 1, y + k / 3 - 1)] = true
	props.append([prop, _base(from + c), rng.randf() < 0.5])
	return true


func _any(prop: String, c: Vector2i, from: Vector2i, props: Array, solid: Dictionary, ring: Dictionary, taken: Dictionary, rng: RandomNumberGenerator) -> bool:
	if (_feet[prop] as Vector2).x > 0.0:
		return _solid(prop, c, from, props, solid, ring, taken, rng)
	if taken.has(c) or solid.has(c):
		return false
	taken[c] = true
	props.append([prop, _base(from + c) + Vector2(rng.randi_range(-3, 3), rng.randi_range(-2, 1)), rng.randf() < 0.5])
	return true


static func _pick(pool: Dictionary, rng: RandomNumberGenerator) -> String:
	return pool.keys()[rng.rand_weighted(PackedFloat32Array(pool.values()))]


static func _shuffle(cells: Array[Vector2i], rng: RandomNumberGenerator) -> void:
	for i in range(cells.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t := cells[i]
		cells[i] = cells[j]
		cells[j] = t
