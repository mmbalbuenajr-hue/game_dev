class_name GoblinCamp
extends RefCounted
## Where the goblins' camps are and what stands in them, the same for everyone (docs/goblins.md "Camps"). The wilds are cut into squares; most have one camp
## somewhere dry, off the roads and well away from the town. WildsGen stamps them into the land (things, trodden, holds: asked from any thread, so `prepare`
## works everything out once before); GoblinCamps is what goes on there.

const SQUARE := 124 ## tiles
const HALF := Vector2(17.0, 10.5) ## tiles: the clearing, half as wide and as deep
const PROPS: Array[String] = ["goblin_tent", "goblin_lean", "goblin_totem", "goblin_tower", "goblin_wall", "goblin_pot", "goblin_loot", "goblin_cage"]
## What stands there: [piece, px from the middle, turned round]. The pot is where they sit, the first tent (or lean-to) the chief's.
const PLANS := {
	"large": [["tent", 4, -52, false], ["lean", -126, -46, false], ["lean", 128, -44, true], ["totem", 82, -58, false], ["loot", -74, -50, false], ["tower", -206, 14, false], ["cage", 196, 6, false], ["pot", 8, 4, false],
		["wall", -218, -62, false], ["wall", -168, -88, true], ["wall", -114, -106, false], ["wall", -60, -116, true], ["wall", -6, -120, false], ["wall", 48, -117, true], ["wall", 102, -108, false], ["wall", 154, -90, true], ["wall", 206, -64, false],
		["wall", -222, 74, false], ["wall", 222, 78, true], ["wall", -150, 118, false], ["wall", 150, 120, true]],
	"glade": [["lean", 0, -66, false], ["lean", -92, -34, true], ["lean", 96, -30, false], ["totem", 52, -60, false], ["loot", -50, -58, true], ["pot", 0, 10, false], ["cage", 150, 16, false],
		["wall", -132, -72, false], ["wall", -76, -100, true], ["wall", -20, -108, false], ["wall", 36, -104, true], ["wall", 92, -90, false], ["wall", -170, 24, true]],
	"ford": [["tent", -40, -46, true], ["lean", 78, -52, true], ["totem", 34, -44, false], ["loot", 124, -34, false], ["pot", -6, 16, false], ["tower", 176, 20, true], ["cage", -150, 0, false],
		["wall", -140, -84, false], ["wall", 60, -100, true], ["wall", 116, -92, false], ["wall", -196, 40, true], ["wall", 60, 110, false], ["wall", 4, 116, true]],
}

static var _sites: Dictionary = {} # square -> {at: Vector2i, plan, i}
static var _list: Array = []
static var _things: Dictionary = {}
static var _edge := FastNoiseLite.new()


static func prepare(gen: WildsGen) -> void:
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
			if rng.randf() > 0.86:
				continue
			for n in 18:
				var at := Vector2i(rng.randi_range(x * SQUARE + 20, (x + 1) * SQUARE - 20), rng.randi_range(y * SQUARE + 14, (y + 1) * SQUARE - 14))
				if not land.grow(-26).has_point(at) or WildsGen.CORE.grow(20).has_point(at) or Vector2(at).distance_to(OldGraveyard.AT.get_center()) < 46.0:
					continue
				var dry := gen.shore(Vector2(at)) > 13.0 and gen.road(Vector2(at)) > 13.0
				for k in 10:
					var p := Vector2(at) + Vector2.from_angle(TAU * k / 10.0) * (HALF + Vector2(1.5, 1.5))
					dry = dry and gen.shore(p) > 2.5 and gen.road(p) > 4.0
				if not dry:
					continue
				var far := Vector2(at).distance_to(town)
				var plan: String = "large" if rng.randf() < (0.25 if far < 260.0 else 0.6) else ["glade", "ford"][rng.randi() % 2]
				_sites[Vector2i(x, y)] = {"at": at, "plan": plan, "turned": rng.randf() < 0.5, "i": _list.size()}
				_list.append(_sites[Vector2i(x, y)])
				break
	for s: Dictionary in _list:
		_things[s["i"]] = _lay(s)


static func sites() -> Array:
	return _list


## The camp whose clearing this tile corner may lie in ({}: none).
static func near(corner: Vector2) -> Dictionary:
	var s: Dictionary = _sites.get(Vector2i((corner / SQUARE).floor()), {})
	if s.is_empty():
		return s
	var d := (corner - Vector2(s["at"])).abs()
	return s if d.x < HALF.x * 1.5 and d.y < HALF.y * 1.5 else {}


static func _in(corner: Vector2, s: Dictionary) -> float:
	return ((corner - Vector2(s["at"])) / HALF).length() + _edge.get_noise_2dv(corner) * 0.4


## Trodden bare at a tile corner?
static func trodden(corner: Vector2) -> bool:
	var s := near(corner)
	return not s.is_empty() and _in(corner, s) < 0.92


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
		if t[0] == "goblin_" + piece:
			return t[1]
	return Vector2.INF


static func things_of(s: Dictionary) -> Array:
	return _things[s["i"]]


static func _lay(s: Dictionary) -> Array:
	var out: Array = []
	var side := -1.0 if s["turned"] else 1.0
	for q: Array in PLANS[s["plan"]]:
		var at := middle(s) + Vector2(q[1] * side, q[2])
		out.append(["goblin_" + String(q[0]), at, bool(q[3]) != bool(s["turned"]), Vector2i((at / 16.0).floor())])
	return out
