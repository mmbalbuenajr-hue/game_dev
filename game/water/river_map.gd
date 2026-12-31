class_name RiverMap
extends RefCounted
## The rivers of the forest, worked out from a few points and a seed (docs/rivers.md): always the same, in every game
## and on every PC. Only sums, nothing of the scene, so the land worker's thread may ask too (prepare() comes first).
## All in tiles. Along a river runs `s` (tiles from its spring, + START), across it `t` (right of the flow is positive).
##
## WildsGen takes the banks from here (`bank`), Wilds lays the water tiles, FishingWaters caps the depth at the fords.

## Name, how wide (half, tiles) and the points it passes. Near the town they are taken as they are; out in the
## wilds the river winds round them by itself (MEANDER). It must keep clear of the town (TownPlan.TOWN), the ponds of
## the old map and the lake.
const RIVERS: Array[Dictionary] = [
	{"name": "WITHYWATER", "half": 5.3, "up": [Vector2(-34, -430), Vector2(8, -508)], "points": [Vector2(20, -362), Vector2(-20, -290), Vector2(30, -210), Vector2(-10, -130), Vector2(48, -60), Vector2(64, -18), Vector2(74, 14), Vector2(70, 42),
		Vector2(85, 70), Vector2(88.6, 93), Vector2(84, 110), Vector2(72, 124), Vector2(68, 142), Vector2(75, 163), Vector2(102, 182), Vector2(142, 192), Vector2(176, 191), Vector2(214, 178), Vector2(252, 184),
		Vector2(300, 206), Vector2(360, 250), Vector2(450, 262), Vector2(520, 330), Vector2(610, 360), Vector2(660, 450), Vector2(640, 556), Vector2(690, 630), Vector2(664, 700)]},
	{"name": "BLACKRUN", "half": 4.4, "up": [Vector2(612, -436), Vector2(570, -508)], "points": [Vector2(560, -362), Vector2(520, -280), Vector2(580, -190), Vector2(500, -100), Vector2(530, -10), Vector2(470, 80), Vector2(520, 170), Vector2(480, 240), Vector2(486, 288)]},
	{"name": "HAGSWATER", "half": 4.8, "up": [Vector2(-206, -438), Vector2(-262, -508)], "points": [Vector2(-250, -362), Vector2(-300, -270), Vector2(-210, -180), Vector2(-290, -80), Vector2(-230, 20), Vector2(-300, 110), Vector2(-220, 200), Vector2(-290, 300), Vector2(-200, 390), Vector2(-250, 556), Vector2(-204, 628), Vector2(-240, 700)]},
]
const START := 100.0
const STEP := 3.0 ## tiles between two worked-out points
const MEANDER := 11.0
const FORD_EVERY := Vector2(80, 125) ## tiles between two fords
const FORD_HALF := 5.0 ## tiles up and down the river from a ford's middle that are shallow all across
const SQUARE := 16
const REACH := 14.0 ## tiles from the middle of a river it can still be asked about
## The town's own bridges are here, so no ford is made there: [river, a tile near the middle].
const BRIDGED: Array[Vector2] = [Vector2(84, 110)]

static var _ready := false
static var _at := PackedVector2Array()
static var _along := PackedFloat32Array()
static var _wide := PackedFloat32Array()
static var _of := PackedInt32Array() # which river each point is of
static var _near: Dictionary = {} # square -> the points from which a stretch passes near it
static var fords: Array[Dictionary] = [] ## {"river", "s", "at"}
static var _bank := FastNoiseLite.new()


## Call it once before a thread asks.
static func prepare() -> void:
	if _ready:
		return
	_ready = true
	_bank.seed = 6203
	_bank.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_bank.frequency = 0.13
	var bend := FastNoiseLite.new()
	bend.seed = 88
	bend.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	bend.frequency = 0.013
	bend.fractal_octaves = 2
	var breadth := FastNoiseLite.new()
	breadth.seed = 1207
	breadth.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	breadth.frequency = 0.022
	for r in RIVERS.size():
		_lay(r, bend, breadth)
	for i in _at.size() - 1:
		if _of[i] != _of[i + 1]:
			continue
		var box := Rect2(_at[i], Vector2.ZERO).expand(_at[i + 1]).grow(REACH)
		for y in range(floori(box.position.y / SQUARE), floori(box.end.y / SQUARE) + 1):
			for x in range(floori(box.position.x / SQUARE), floori(box.end.x / SQUARE) + 1):
				var key := Vector2i(x, y)
				if not _near.has(key):
					_near[key] = []
				(_near[key] as Array).append(i)
	for key: Vector2i in _near:
		_near[key] = PackedInt32Array(_near[key])
	_find_fords()


static func _lay(r: int, bend: FastNoiseLite, breadth: FastNoiseLite) -> void:
	var points: Array = RIVERS[r]["points"]
	var line := PackedVector2Array()
	for i in points.size() - 1:
		var a: Vector2 = points[maxi(i - 1, 0)]
		var b: Vector2 = points[i]
		var c: Vector2 = points[i + 1]
		var d: Vector2 = points[mini(i + 2, points.size() - 1)]
		var n := maxi(ceili(b.distance_to(c) / STEP), 1)
		for k in n:
			line.append(b.cubic_interpolate(c, a, d, float(k) / n))
	line.append(points[-1])
	_lay_head(r, points, bend, breadth)
	var s := START
	for i in line.size():
		var on := (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized()
		var wild := clampf((_outside(line[i]) - 8.0) / 40.0, 0.0, 1.0)
		var last := clampf((line.size() - 1 - i) / 12.0, 0.0, 1.0) if r == 1 else 1.0 # (it ends in the other river)
		var at := line[i] + on.orthogonal() * bend.get_noise_2d(s, r * 500.0) * MEANDER * 2.0 * wild * last
		if i > 0:
			s += at.distance_to(_at[-1])
		_at.append(at)
		_along.append(s)
		_wide.append(float(RIVERS[r]["half"]) + breadth.get_noise_2d(s, r * 900.0) * 3.2)
		_of.append(r)


## The river above the first of its points ("up", from there outward): measured backward from START, so that nothing below it moves.
static func _lay_head(r: int, points: Array, bend: FastNoiseLite, breadth: FastNoiseLite) -> void:
	var up: Array = [points[1], points[0]] + (RIVERS[r].get("up", []) as Array)
	var line := PackedVector2Array()
	for i in range(1, up.size() - 1):
		var d: Vector2 = up[mini(i + 2, up.size() - 1)]
		var n := maxi(ceili((up[i] as Vector2).distance_to(up[i + 1]) / STEP), 1)
		for k in n:
			line.append((up[i] as Vector2).cubic_interpolate(up[i + 1], up[i - 1], d, float(k) / n))
	if line.is_empty():
		return
	line.append(up[-1])
	var at := PackedVector2Array()
	var along := PackedFloat32Array()
	var s := START
	for i in line.size():
		var on := (line[maxi(i - 1, 0)] - line[mini(i + 1, line.size() - 1)]).normalized() # (the way it flows)
		var p := line[i] + on.orthogonal() * bend.get_noise_2d(s, r * 500.0) * MEANDER * 2.0
		if i > 0:
			s -= p.distance_to(at[-1])
		at.append(p)
		along.append(s)
	for i in range(at.size() - 1, 0, -1): # (the last of them is the river's old first point)
		_at.append(at[i])
		_along.append(along[i])
		_wide.append(float(RIVERS[r]["half"]) + breadth.get_noise_2d(along[i], r * 900.0) * 3.2)
		_of.append(r)


## Tiles out of the old map.
static func _outside(p: Vector2) -> float:
	var core := Rect2(WildsGen.CORE)
	return p.distance_to(p.clamp(core.position, core.end))


## A ford wherever a road meets a river (but for the bridges), and others in between.
static func _find_fords() -> void:
	for r in RIVERS.size():
		var from := _of.find(r)
		var to := _of.rfind(r)
		var taken := PackedFloat32Array() # where nothing more goes
		for i in range(from, to):
			for road: Array in WildsGen.ROADS:
				for k in road.size() - 1:
					var hit: Variant = Geometry2D.segment_intersects_segment(_at[i], _at[i + 1], road[k], road[k + 1])
					if hit == null:
						continue
					var s := _along[i] + _at[i].distance_to(hit)
					taken.append(s)
					if not BRIDGED.any(func(b: Vector2) -> bool: return b.distance_to(hit) < 12.0):
						fords.append({"river": r, "s": s, "at": hit})
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([WildsGen.SEED, "fords", r])
		var next := START + rng.randf_range(20.0, 50.0)
		for i in range(from, to):
			if _along[i] < next:
				continue
			if Array(taken).any(func(t: float) -> bool: return absf(t - _along[i]) < 34.0):
				next = _along[i] + 12.0
				continue
			fords.append({"river": r, "s": _along[i], "at": _at[i]})
			next = _along[i] + rng.randf_range(FORD_EVERY.x, FORD_EVERY.y)


## The nearest river at a point: {} if none is near, else "bank" (tiles to the waterline, negative in the water),
## "s", "t", "half", "flow" (which way it runs) and "river".
static func at(p: Vector2) -> Dictionary:
	var near: Variant = _near.get(Vector2i((p / SQUARE).floor()))
	if near == null:
		return {}
	var best := INF
	var which := -1
	var share := 0.0
	for i: int in near:
		var a := _at[i]
		var ab := _at[i + 1] - a
		var k := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		var d := p.distance_to(a + ab * k) - lerpf(_wide[i], _wide[i + 1], k)
		if d < best:
			best = d
			which = i
			share = k
	if which < 0 or best > REACH:
		return {}
	var on := (_at[which + 1] - _at[which]).normalized()
	var foot := _at[which].lerp(_at[which + 1], share)
	return {"bank": best + _bank.get_noise_2dv(p) * 1.7, "s": lerpf(_along[which], _along[which + 1], share),
		"t": (p - foot).dot(on.orthogonal()) * -1.0, "half": lerpf(_wide[which], _wide[which + 1], share), "flow": on, "river": _of[which]}


## How quick the water is on that stretch (1: as usual): narrow places race, wide ones idle, and it changes along the way.
static func pace(river: int, s: float, half: float) -> float:
	var usual := float(RIVERS[river]["half"])
	return clampf(clampf(pow(usual / maxf(half, 1.0), 1.4), 0.55, 1.6) * (1.0 + 0.55 * _bank.get_noise_2d(s * 0.28, river * 300.0 + 90.0)), 0.45, 1.75)


## Tiles to the waterline, negative in the water, INF far from any river.
static func bank(p: Vector2) -> float:
	var near: Variant = _near.get(Vector2i((p / SQUARE).floor()))
	if near == null:
		return INF
	var best := INF
	for i: int in near:
		var a := _at[i]
		var ab := _at[i + 1] - a
		var k := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		best = minf(best, p.distance_to(a + ab * k) - lerpf(_wide[i], _wide[i + 1], k))
	return best + _bank.get_noise_2dv(p) * 1.7


## Is the bank bare earth at this tile corner? In places the grass comes right down to the water.
static func is_bare(p: Vector2, bank_: float) -> bool:
	return bank_ < 0.9 + clampf(_bank.get_noise_2dv(p * 0.45 + Vector2(900, 0)) * 3.2, -0.9, 1.6)


## How deep (in tiles from the bank) it may be at `p` at most: little at a ford (a sandbank with a ragged edge), INF elsewhere.
static func depth_cap(river: int, s: float, p: Vector2) -> float:
	var off := INF
	for f in fords:
		if f["river"] == river:
			off = minf(off, absf(float(f["s"]) - s))
	if off >= 34.0:
		return INF
	# ragged, but the very middle can always be crossed
	off += (_bank.get_noise_2dv(p * 0.9 + Vector2(0, 700)) * 6.0 + _bank.get_noise_2dv(p * 0.35 + Vector2(0, 1500)) * 9.0) * smoothstep(1.0, 9.0, off)
	return 1.15 + _bank.get_noise_2dv(p * 1.3 + Vector2(400, 0)) * 0.25 + maxf(off - FORD_HALF, 0.0) * 0.28


## Every tile corner in or by the water of all rivers: corner -> what `at` says of it.
static func corners() -> Dictionary:
	var out := {}
	for i in _at.size() - 1:
		if _of[i] != _of[i + 1]:
			continue
		var r := ceili(maxf(_wide[i], _wide[i + 1])) + 3
		var a := Vector2i(_at[i].round())
		var b := Vector2i(_at[i + 1].round())
		var box := Rect2i(a, Vector2i.ZERO).expand(b).grow(r)
		for y in range(box.position.y, box.end.y + 1):
			for x in range(box.position.x, box.end.x + 1):
				var c := Vector2i(x, y)
				if not out.has(c):
					out[c] = null
	for c: Vector2i in out:
		var is_: Dictionary = at(Vector2(c))
		out[c] = is_ if not is_.is_empty() and float(is_["bank"]) < 2.4 else null
	return out


static func river_name(river: int) -> String:
	return RIVERS[river]["name"]


## The middle of a river nearest to a place (tiles), INF if it is further than `reach`.
static func middle_near(p: Vector2, reach: float) -> Vector2:
	var best := Vector2.INF
	var d := reach
	for i in _at.size():
		if _at[i].distance_to(p) < d:
			d = _at[i].distance_to(p)
			best = _at[i]
	return best
