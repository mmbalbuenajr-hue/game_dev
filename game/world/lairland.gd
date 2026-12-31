class_name Lairland
extends RefCounted
## The land round a giant's lair is his (docs/factions.md "Lairlands"): from `far` tiles away on the forest turns, a little at first, all of it at the end.
## Trees get stranger (four stages a land, `tree`), other things lie about, the ground (ground.gdshader), the air and the sounds change (LairAir), his people go
## there. `at(tile)` says how far it has turned: worked out from the seed, asked from any thread once WildsGen is ready. Pictures: tools/make_lair_art.py.

const FAR := 68.0 ## tiles
const HEART := 13.0 ## from here on all of it is his
## giant -> which land: id (its pictures are land_<id>_*), which of the grounds (0..), its name, what is said of it, the color of its light and of the common plants in it, what is in the air, what is heard
const LANDS := {
	&"spider_broodmother": {"id": "web", "grass": Color(1.02, 0.80, 0.86), "ground": 0, "name": "The White Wood", "words": "Something has been spinning here", "tint": Color(0.94, 0.93, 0.90), "air": &"thread", "voice": &"spider_snarl", "deep": &"brood_snarl"},
	&"ancient_treant": {"id": "grove", "grass": Color(0.92, 0.62, 0.90), "ground": 1, "name": "The Weeping Grove", "words": "The trees are sick here", "tint": Color(0.98, 0.88, 1.0), "air": &"spore", "voice": &"root_snarl", "deep": &"treant_snarl"},
	&"ancient_grizzly": {"id": "bear", "grass": Color(1.02, 0.92, 0.78), "ground": 2, "name": "The Old Valley", "words": "Very big claws, very high up", "tint": Color(1.0, 0.96, 0.87), "air": &"needle", "voice": &"twig_snap", "deep": &"bear_snarl"},
	&"ancient_shellback": {"id": "moss", "grass": Color(0.94, 1.0, 0.78), "ground": 3, "name": "The Mossback Fen", "words": "Moss grows on everything here", "tint": Color(0.91, 1.0, 0.88), "air": &"midge", "voice": &"frog_croak", "deep": &"shell_snarl"},
	&"drowned_king": {"id": "drowned", "grass": Color(0.86, 0.80, 0.80), "ground": 4, "name": "The Drowned Shore", "words": "The river was here, and it will come back", "tint": Color(0.90, 1.0, 1.0), "air": &"mist", "voice": &"water_plop", "deep": &"drowned_snarl"},
	&"orc_overlord": {"id": "ash", "grass": Color(1.02, 0.64, 0.48), "ground": 5, "name": "The Black Field", "words": "An army has burnt this forest", "tint": Color(1.0, 0.93, 0.87), "air": &"ash", "voice": &"war_drum", "deep": &"war_drum"},
	&"forgotten_knight": {"id": "silent", "grass": Color(0.84, 0.88, 1.12), "ground": 6, "name": "The Silent Rows", "words": "Somebody still stands guard here", "tint": Color(0.90, 0.94, 1.0), "air": &"wisp", "voice": &"crow_caw", "deep": &"bell_toll"},
}
const REACH := {&"forgotten_knight": 42.0} ## tiles, where it isn't FAR (the graveyard lies near the town)
const TREES := 4
const THINGS := 8

static var _lairs: Array = [] # [middle, giant, far]
static var _edge := FastNoiseLite.new()


## Once, when the lairs have their places (GoblinCamp.prepare).
static func prepare(sites: Array) -> void:
	if not _lairs.is_empty():
		return
	_edge.seed = WildsGen.SEED + 31
	_edge.frequency = 0.045
	var out: Array = []
	for s: Dictionary in sites:
		if s.has("boss"):
			out.append([Vector2(s["at"]), s["boss"], float(REACH.get(s["boss"], FAR))])
	_lairs = out


## [giant, 0..1 how much of it is his] at a tile; [&"", 0.0] in the common forest.
static func at(tile: Vector2) -> Array:
	for l: Array in _lairs:
		var d := tile.distance_to(l[0])
		if d < float(l[2]) * 1.2:
			var s := clampf(1.0 - (d - HEART) / (float(l[2]) - HEART), 0.0, 1.0)
			if s < 1.0:
				s = clampf(s + _edge.get_noise_2dv(tile) * 0.22 * minf(1.0, s * 6.0), 0.0, 1.0)
			return [l[1], s]
	return [&"", 0.0]


## What the land is called there.
static func name_at(tile: Vector2) -> String:
	var here := at(tile)
	return LANDS[here[0]]["name"] if here[1] > 0.12 else Territory.NAMES[Territory.people(tile)]


static func strength(tile: Vector2) -> float:
	return at(tile)[1]


## For ground.gdshader: middle x, y, how far (px), which ground.
static func for_shader() -> PackedVector4Array:
	var out := PackedVector4Array()
	for l: Array in _lairs:
		out.append(Vector4(l[0].x * 16.0, l[0].y * 16.0, float(l[2]) * 16.0, LANDS[l[1]]["ground"]))
	while out.size() < 7:
		out.append(Vector4(1e7, 1e7, 1.0, 0.0))
	return out


## Does the common grass still grow there? In the burnt, the spun and the drowned land less and less.
static func bare(tile: Vector2) -> bool:
	var here := at(tile)
	return here[1] > 0.0 and here[0] != &"ancient_shellback" and absi(hash(Vector2i(tile)) >> 3) % 100 < float(here[1]) * (60.0 if here[0] == &"ancient_grizzly" or here[0] == &"forgotten_knight" else 125.0)


## The nearest lair to a tile: [middle, giant, far] ([] if there is none).
static func nearest(tile: Vector2) -> Array:
	var best: Array = []
	for l: Array in _lairs:
		if best.is_empty() or tile.distance_squared_to(l[0]) < tile.distance_squared_to(best[0]):
			best = l
	return best


## The tree that stands there instead of a common one ("": the common one stays).
static func tree(here: Array, rng: RandomNumberGenerator) -> String:
	var s: float = here[1]
	if s <= 0.0 or rng.randf() > s * 1.7:
		return ""
	return "land_%s_tree_%d" % [LANDS[here[0]]["id"], clampi(ceili(s * 3.7 + rng.randf_range(-0.8, 0.45)), 1, TREES)]


## And what lies there.
static func thing(here: Array, rng: RandomNumberGenerator) -> String:
	var s: float = here[1]
	if s <= 0.04 or rng.randf() > 0.08 + s * 0.8:
		return ""
	return "land_%s_%d" % [LANDS[here[0]]["id"], rng.randi_range(1, THINGS)]


static func props() -> Array[String]:
	var out: Array[String] = []
	for l: StringName in LANDS:
		for i in TREES:
			out.append("land_%s_tree_%d" % [LANDS[l]["id"], i + 1])
		for i in THINGS:
			out.append("land_%s_%d" % [LANDS[l]["id"], i + 1])
	return out


## The common things there take on a little of its color.
static func tinted(tile: Vector2) -> Color:
	var here := at(tile)
	return Color.WHITE if here[1] <= 0.0 else Color.WHITE.lerp(LANDS[here[0]]["grass"], minf(float(here[1]) * 1.3, 1.0))
