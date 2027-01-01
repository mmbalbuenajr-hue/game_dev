class_name GoblinCamp
extends RefCounted
## Where the camps are and what stands in them, the same for everyone (docs/factions.md "Camps"): every people of the forest has its own (`of`), each with the
## same eight sorts of pieces (`PREFIX`_tent, _lean, ...). The wilds are cut into squares; most have one camp somewhere dry, off the roads and well away from
## the town; the Mireborn's stand on the banks. A few are the lair of a giant (`boss`). WildsGen stamps them into the land (things, trodden, holds: asked from any thread, so `prepare`
## works everything out once before); GoblinCamps is what goes on there.

const SQUARE := 124 ## tiles
const HALF := Vector2(17.0, 10.5) ## tiles: the clearing, half as wide and as deep
const ARENA := Vector2(30.0, 20.0) ## a giant's: there must be room to fight him
const PIECES: Array[String] = ["tent", "lean", "totem", "tower", "wall", "pot", "loot", "cage"]
const PREFIX := {&"goblins": "goblin", &"dead": "dead", &"orcs": "orc", &"nature": "grove", &"mire": "mire", &"beasts": "den", &"spiders": "web"}
## Which plans a people builds after: small, middling, large.
const BUILD := {&"goblins": ["glade", "ford", "large"], &"orcs": ["glade", "ford", "large"], &"mire": ["glade", "ford", "large"], &"dead": ["yard", "yard", "yard_large"], &"nature": ["grove", "grove", "grove_large"], &"beasts": ["den", "den", "den"], &"spiders": ["nest", "nest", "nest_large"]}
## What stands there: [piece, px from the middle, turned round]. The pot is where they sit, the first tent (or lean-to) the chief's.
const PLANS := {
	"large": [["tent", 4, -52, false], ["lean", -126, -46, false], ["lean", 128, -44, true], ["totem", 82, -58, false], ["loot", -74, -50, false], ["tower", -206, 14, false], ["cage", 196, 6, false], ["pot", 8, 4, false],
		["wall", -218, -62, false], ["wall", -168, -88, true], ["wall", -114, -106, false], ["wall", -60, -116, true], ["wall", -6, -120, false], ["wall", 48, -117, true], ["wall", 102, -108, false], ["wall", 154, -90, true], ["wall", 206, -64, false],
		["wall", -222, 74, false], ["wall", 222, 78, true], ["wall", -150, 118, false], ["wall", 150, 120, true]],
	"glade": [["lean", 0, -66, false], ["lean", -92, -34, true], ["lean", 96, -30, false], ["totem", 52, -60, false], ["loot", -50, -58, true], ["pot", 0, 10, false], ["cage", 150, 16, false],
		["wall", -132, -72, false], ["wall", -76, -100, true], ["wall", -20, -108, false], ["wall", 36, -104, true], ["wall", 92, -90, false], ["wall", -170, 24, true]],
	"ford": [["tent", -40, -46, true], ["lean", 78, -52, true], ["totem", 34, -44, false], ["loot", 124, -34, false], ["pot", -6, 16, false], ["tower", 176, 20, true], ["cage", -150, 0, false],
		["wall", -140, -84, false], ["wall", 60, -100, true], ["wall", 116, -92, false], ["wall", -196, 40, true], ["wall", 60, 110, false], ["wall", 4, 116, true]],
	"yard": [["tent", 0, -62, false], ["lean", -98, -32, false], ["lean", 104, -40, true], ["totem", 66, -72, false], ["loot", -66, -70, false], ["pot", 0, 12, false], ["tower", -156, -58, false], ["cage", 158, 22, false],
		["wall", -110, 52, false], ["wall", 98, 62, true], ["wall", -30, 104, true], ["wall", 170, -44, false]],
	"yard_large": [["tent", -6, -70, false], ["lean", -88, -26, false], ["lean", 92, -30, true], ["lean", 30, 84, false], ["totem", 74, -80, false], ["totem", -84, -84, true], ["loot", -150, -56, false], ["pot", 0, 10, false], ["tower", -208, -20, false], ["tower", 204, -36, true], ["cage", 160, 50, false],
		["wall", -128, 58, false], ["wall", 104, 92, true], ["wall", -56, 112, true], ["wall", 146, -88, false], ["wall", -216, 58, true], ["wall", 224, 34, false]],
	"grove": [["tent", 0, -60, false], ["totem", -98, -50, false], ["lean", 104, -36, false], ["loot", 70, -78, true], ["pot", -44, 26, false], ["pot", 120, 38, true], ["cage", 48, 34, false], ["cage", -128, 26, true],
		["wall", -150, -62, false], ["wall", 158, -48, true], ["wall", 0, 104, false], ["wall", -88, 92, true]],
	"grove_large": [["tent", 6, -66, false], ["totem", -92, -62, false], ["totem", 100, -70, true], ["tower", -190, -10, false], ["lean", 170, -28, false], ["lean", -64, 74, true], ["loot", 148, -78, true], ["pot", -40, 20, false], ["pot", 126, 48, true], ["pot", -138, 60, false], ["cage", 54, 30, false], ["cage", -120, 8, true], ["cage", 20, 96, false],
		["wall", -160, -72, false], ["wall", 214, 6, true], ["wall", 84, 108, false], ["wall", -196, 64, true]],
	"den": [["tent", 0, -64, false], ["lean", -118, -24, false], ["totem", 96, -52, false], ["tower", 158, -22, true], ["loot", 62, -30, false], ["pot", -52, 26, false], ["pot", 104, 50, true], ["cage", 22, 34, false], ["cage", -112, 52, true],
		["wall", -160, -60, false], ["wall", 128, -86, true], ["wall", -30, 108, false]],
	"nest": [["tent", 0, -62, false], ["totem", -96, -44, false], ["tower", 104, -44, false], ["lean", -138, 18, false], ["loot", 66, -30, true], ["pot", -46, 24, false], ["pot", 118, 34, true], ["cage", 38, 44, false], ["cage", -86, 72, true],
		["wall", -150, -66, false], ["wall", 162, -60, true], ["wall", 0, 106, false]],
	"nest_large": [["tent", 0, -68, false], ["totem", -92, -58, false], ["totem", 190, 24, true], ["tower", 100, -62, false], ["tower", -186, -14, true], ["lean", -140, 48, false], ["lean", 160, -44, true], ["loot", 58, -34, true], ["pot", -46, 18, false], ["pot", 116, 36, true], ["pot", -10, 84, false], ["pot", -110, 8, true], ["cage", 44, 40, false], ["cage", -78, 86, true], ["cage", 150, 84, false],
		["wall", -150, -80, false], ["wall", 214, -30, true], ["wall", 64, 112, false], ["wall", -210, 50, true]],
	"none": [],
}

static var _big: Array = [] # the giants' own, whose clearings reach over the squares' edges
static var _sites: Dictionary = {} # square -> {at: Vector2i, plan, i}
static var _list: Array = []
static var _things: Dictionary = {}
static var _edge := FastNoiseLite.new()


static func prepare(gen: WildsGen) -> void:
	_gen = gen
	Territory.prepare(gen)
	if not _list.is_empty():
		return
	_edge.seed = 77
	_edge.frequency = 0.09
	var town := Rect2(TownPlan.TOWN).get_center()
	var land := WildsGen.RECT
	for y in range(floori(float(land.position.y) / SQUARE), ceili(float(land.end.y) / SQUARE)):
		for x in range(floori(float(land.position.x) / SQUARE), ceili(float(land.end.x) / SQUARE)):
			var rng := RandomNumberGenerator.new()
			rng.seed = hash([WildsGen.SEED, "goblins", x, y])
			if rng.randf() > 0.9:
				continue
			var by_water := rng.randf() < 0.3
			for n in 96:
				var at := Vector2i(rng.randi_range(x * SQUARE + 20, (x + 1) * SQUARE - 20), rng.randi_range(y * SQUARE + 14, (y + 1) * SQUARE - 14))
				if not land.grow(-26).has_point(at) or WildsGen.CORE.grow(20).has_point(at) or TownPlan.TOWN.grow(60).has_point(at) or Vector2(at).distance_to(OldGraveyard.AT.get_center()) < 46.0:
					continue
				var bank := INF # tiles from the clearing's edge to the water
				for k in 16:
					bank = minf(bank, gen.shore(Vector2(at) + Vector2.from_angle(TAU * k / 16.0) * (HALF + Vector2(3.5, 3.5))))
				if by_water and n < 70 and bank > 5.0: # (first of all somewhere on a bank, if there is one)
					continue
				var dry := gen.shore(Vector2(at)) > 13.0 and gen.road(Vector2(at)) > 13.0
				for k in 10:
					var p := Vector2(at) + Vector2.from_angle(TAU * k / 10.0) * (HALF + Vector2(1.5, 1.5))
					dry = dry and gen.shore(p) > (0.9 if by_water else 2.5) and gen.road(p) > 4.0
				if not dry:
					continue
				var zone := maxi(Territory.zone(Vector2(at)), 1)
				var who := &"mire" if by_water and bank < 5.0 else Territory.dry_people(Vector2(at))
				var size := 2 if rng.randf() < [0.0, 0.1, 0.3, 0.55, 0.75][zone] else rng.randi() % 2
				_sites[Vector2i(x, y)] = {"at": at, "plan": BUILD[who][size], "turned": rng.randf() < 0.5, "i": _list.size(), "of": who, "zone": zone, "size": size,
					"tier": clampi(zone + size - 1, 1, 5), "bank": bank}
				_list.append(_sites[Vector2i(x, y)])
				break
	_give_lairs(town, gen)
	_list.append({"at": Vector2i(-42, 92), "plan": "none", "turned": false, "i": _list.size(), "of": &"dead", "zone": 3, "size": 2, "tier": 5, "bank": 99.0, "boss": &"forgotten_knight"}) # (he stands in the old graveyard: nothing of his own there)
	Lairland.prepare(_list)
	for s: Dictionary in _list: # whoever camps in a giant's land is of his people (the Mireborn only by the water)
		var here := Lairland.at(Vector2(s["at"]))
		if s.has("boss") or here[1] < 0.12:
			continue
		var who := Territory.people(Vector2(s["at"]))
		if who != &"mire" and s["of"] != &"mire":
			s["of"] = who
			s["plan"] = BUILD[who][s["size"]]
	for s: Dictionary in _list:
		_things[s["i"]] = _lay(s)


## The giants get the places that suit them best: of their own people, about as far out as they should be, away from each other.
static func _give_lairs(town: Vector2, gen: WildsGen) -> void:
	var wanted := Territory.lairs()
	var land := Rect2(WildsGen.RECT)
	var given: Array = [OldGraveyard.AT.get_center()]
	for boss: String in wanted:
		var q: Array = wanted[boss]
		var best := -INF
		var got := {}
		for s: Dictionary in _list:
			if s.has("boss") or (q[0] == "mire") != (s["of"] == &"mire"):
				continue
			var at := Vector2(s["at"])
			var fits := -_wet_or_road(gen, at) * 26.0 - absf(at.distance_to(town) - float(q[2])) - (0.0 if String(s["of"]) == q[0] else 130.0) - maxf(float(q[1]) - float(s["zone"]), 0.0) * 160.0
			for k: float in [at.x - land.position.x, land.end.x - at.x, at.y - land.position.y, land.end.y - at.y]: # (his land shouldn't be cut off by the end of the world)
				fits -= maxf(120.0 - k, 0.0) * 1.5
			for g: Vector2 in given:
				fits -= maxf(285.0 - g.distance_to(at), 0.0) * 2.0
			if fits > best:
				best = fits
				got = s
		if not got.is_empty():
			got["of"] = StringName(String(q[0]))
			got["boss"] = StringName(boss)
			got["plan"] = "lair" if boss != "orc_overlord" else "warcamp"
			got["half"] = ARENA
			_big.append(got)
			got["tier"] = 5
			got["size"] = 2
			given.append(Vector2(got["at"]))


## How much of a giant's clearing would be under water or road there, 0..40.
static func _wet_or_road(gen: WildsGen, at: Vector2) -> float:
	var out := 0.0
	for k in 40:
		var p := at + Vector2.from_angle(TAU * k / 20.0) * (ARENA + Vector2(1, 1)) * (0.62 if k >= 20 else 1.0)
		out += 1.0 if gen.shore(p) < 1.5 or gen.road(p) < 3.0 or not WildsGen.RECT.grow(-20).has_point(Vector2i(p)) or WildsGen.CORE.grow(12).has_point(Vector2i(p)) else 0.0
	return out


static var _gen: WildsGen
const GROWN := {&"nature": "grove", &"beasts": "bear", &"spiders": "web"} ## they build no fences: what grows and lies in their land closes them in


## Is a spot dry and off the road?
static func _dry(px: Vector2) -> bool:
	var tile := px / 16.0
	return _gen == null or (_gen.shore(tile) > 2.0 and _gen.road(tile) > 2.5)


## What stands round a giant. Nobody built it: the wood closes in by itself, old trunks, rocks, thickets of his land, each of another size, here two together,
## there a gap one looks through; trees crowd behind them; plants and litter reach in from the rim and thin out toward the middle, where he has trodden all
## down. Only the orcs have put up a palisade, and that only to the north, crooked and with holes. [prop, where, turned round]
static func _ring(s: Dictionary) -> Array:
	var war: bool = s["plan"] == "warcamp"
	var id: String = Lairland.LANDS[s["boss"]]["id"]
	var own: String = PREFIX[s["of"]]
	var mid := middle(s)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([WildsGen.SEED, "arena", s["at"]])
	var out: Array = []
	var feet: Array = [] # [where, how wide] of what is solid
	var put := func(prop: String, at: Vector2, wide: float) -> bool:
		if not _dry(mid + at):
			return false
		for f: Array in feet:
			var d := (at - (f[0] as Vector2)).abs()
			if d.x < (wide + float(f[1])) * 0.5 and d.y < 15.0:
				return false
		feet.append([at, wide])
		out.append([prop, at.round(), rng.randf() < 0.5])
		return true
	# what is his own, each somewhere else every time
	var things: Array = [["totem", -148.0, 250.0], ["totem", -32.0, 262.0], ["tower", -162.0, 352.0], ["tower", -17.0, 356.0], ["loot", -112.0, 236.0], ["cage", 12.0, 356.0], ["lean", 168.0, 350.0]]
	if war:
		things.append_array([["tent", -90.0, 196.0], ["lean", -132.0, 252.0], ["lean", -46.0, 254.0], ["pot", 178.0, 226.0]])
	for t: Array in things:
		var a := deg_to_rad(float(t[1]) + rng.randf_range(-9.0, 9.0))
		var r := float(t[2]) * rng.randf_range(0.93, 1.07)
		for n in 5:
			if put.call(own + "_" + String(t[0]), Vector2(cos(a) * r, sin(a) * r * 0.78), 96.0 if t[0] == "tent" else 56.0):
				break
			a += 0.16
	# the rim
	var wide := [86.0, 92.0, 66.0, 70.0] if not war else [106.0, 42.0, 74.0, 78.0]
	var open := [PI * 0.5 + rng.randf_range(-0.2, 0.2), rng.randf_range(-0.5, 0.35), PI - rng.randf_range(-0.5, 0.35)] # ways in: from the south, and two small ones
	var a := rng.randf() * TAU
	var from := a
	while a < from + TAU:
		var north := sin(a) < -0.45
		var odds := [1.0, 1.0, 1.1, 0.9] if not war else ([2.4, 1.6, 0.5, 0.2] if north else [0.0, 0.25, 1.3, 1.2])
		var i := rng.rand_weighted(PackedFloat32Array(odds))
		var r := rng.randf_range(0.97, 1.13) if not (war and north) else rng.randf_range(1.0, 1.035)
		var at := Vector2(cos(a) * 436.0, sin(a) * 288.0) * r
		var gap := false
		for k in 3:
			gap = gap or absf(angle_difference(a, open[k])) < (0.34 if k == 0 else 0.13)
		if not gap and rng.randf() < 0.86:
			put.call("land_%s_edge_%d" % [id, i + 1], at, wide[i] * 0.86)
			if rng.randf() < 0.3: # a smaller thing leans against it
				put.call("land_%s_%d" % [id, rng.randi_range(1, Lairland.THINGS)], at * rng.randf_range(0.93, 1.08) + Vector2(rng.randf_range(-0.6, 0.6) * wide[i], rng.randf_range(12.0, 26.0)), 34.0)
		# along the sides they stand one behind the other, so there must be more room between them
		a += (float(wide[i]) * rng.randf_range(0.8, 1.25)) / (Vector2(sin(a) * 436.0, cos(a) * 288.0).length() + 90.0)
	# trees crowd behind it
	for n in 46:
		var b := rng.randf() * TAU
		var at := Vector2(cos(b) * 436.0, sin(b) * 288.0) * rng.randf_range(1.17, 1.42)
		if absf(angle_difference(b, open[0])) < 0.3:
			continue
		var one := Lairland.tree_of(id, rng.randf_range(2.6, 4.0), rng)
		for k in 4: # (never two alike side by side)
			if not out.any(func(q: Array) -> bool: return q[0] == one and (q[1] as Vector2).distance_to(at) < 190.0):
				break
			one = Lairland.tree_of(id, rng.randf_range(1.6, 4.0), rng)
		put.call(one, at, 54.0)
	# low growth and litter, thick at the rim, thin toward the middle
	for n in 190:
		var b := rng.randf() * TAU
		var k := 1.16 - pow(rng.randf(), 1.7) * 0.74
		var at := Vector2(cos(b) * 436.0, sin(b) * 288.0) * k + Vector2(rng.randf_range(-12, 12), rng.randf_range(-9, 9))
		if not _dry(mid + at):
			continue
		if n % 3 == 0 or k < 0.62:
			out.append(["land_%s_flat_%d" % [id, rng.randi_range(1, Lairland.FLATS)], at.round(), rng.randf() < 0.5])
		elif k > 0.66:
			for m in rng.randi_range(1, 3): # they grow in little groups
				out.append(["land_%s_low_%d" % [id, rng.randi_range(1, Lairland.LOWS)], (at + Vector2(rng.randf_range(-15, 15), rng.randf_range(-10, 10))).round(), rng.randf() < 0.5])
	return out


static func sites() -> Array:
	return _list


## The camp whose clearing this tile corner may lie in ({}: none).
static func near(corner: Vector2) -> Dictionary:
	for b: Dictionary in _big:
		var off := (corner - Vector2(b["at"])).abs()
		if off.x < ARENA.x * 1.5 and off.y < ARENA.y * 1.5:
			return b
	var s: Dictionary = _sites.get(Vector2i((corner / SQUARE).floor()), {})
	if s.is_empty() or s.has("half"):
		return {}
	var d := (corner - Vector2(s["at"])).abs()
	return s if d.x < HALF.x * 1.5 and d.y < HALF.y * 1.5 else {}


static func _in(corner: Vector2, s: Dictionary) -> float:
	return ((corner - Vector2(s["at"])) / (s.get("half", HALF) as Vector2)).length() + _edge.get_noise_2dv(corner) * 0.4


## Trodden bare at a tile corner?
static func trodden(corner: Vector2) -> bool:
	var s := near(corner)
	return not s.is_empty() and _in(corner, s) < (0.92 if not s.has("half") else 0.60) # (a giant's is trodden only in the middle; his own ground round that)


## Nothing grows there by chance?
static func holds(cell: Vector2i) -> bool:
	var s := near(Vector2(cell))
	return not s.is_empty() and _in(Vector2(cell), s) < 1.08


## A camp's middle in the world, px.
static func middle(s: Dictionary) -> Vector2:
	return Vector2(s["at"] as Vector2i) * 16.0


## Where a piece of it stands (the first of its sort); INF: it has none.
static func spot(s: Dictionary, piece: String) -> Vector2:
	for t: Array in _things[s["i"]]:
		if t[0] == PREFIX[s["of"]] + "_" + piece:
			return t[1]
	return Vector2.INF


static func things_of(s: Dictionary) -> Array:
	return _things[s["i"]]


static func _lay(s: Dictionary) -> Array:
	var out: Array = []
	if s["plan"] in ["lair", "warcamp"]:
		for q: Array in _ring(s):
			var at := middle(s) + (q[1] as Vector2)
			out.append([q[0], at, q[2], Vector2i((at / 16.0).floor())])
		return out
	# a plan is only how they mean to build: nothing stands quite where it should, some of the fence has fallen, things lie about
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([WildsGen.SEED, "camp", s["at"]])
	var side := -1.0 if s["turned"] else 1.0
	for q: Array in PLANS[s["plan"]]:
		var wall: bool = q[0] == "wall"
		if wall and rng.randf() < 0.2:
			continue
		var at := middle(s) + Vector2(q[1] * side, q[2]) + (Vector2(rng.randf_range(-13, 13), rng.randf_range(-11, 11)) if wall else Vector2(rng.randf_range(-6, 6), rng.randf_range(-4, 4))).round()
		if not _dry(at):
			continue
		if wall and GROWN.has(s["of"]) and rng.randf() < 0.8:
			out.append(["land_%s_edge_%d" % [GROWN[s["of"]], rng.randi_range(1, Lairland.EDGES)], at, rng.randf() < 0.5, Vector2i((at / 16.0).floor())])
			continue
		out.append([PREFIX[s["of"]] + "_" + String(q[0]), at, bool(q[3]) != bool(s["turned"]) if not wall else rng.randf() < 0.5, Vector2i((at / 16.0).floor())])
	if PLANS[s["plan"]].is_empty():
		return out
	for n in 44: # what grows and lies at its rim
		var b := rng.randf() * TAU
		var k := rng.randf_range(0.62, 1.12)
		var at := (middle(s) + Vector2(cos(b) * HALF.x, sin(b) * HALF.y) * 16.0 * k).round()
		if _dry(at):
			out.append(["land_deep_%s_%d" % (["flat", rng.randi_range(1, Lairland.FLATS)] if n % 3 == 0 else ["low", rng.randi_range(1, Lairland.LOWS)]), at, rng.randf() < 0.5, Vector2i((at / 16.0).floor())])
	return out
