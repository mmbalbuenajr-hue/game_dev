class_name Lairland
extends RefCounted
## The land round a giant's lair is his (docs/factions.md "Lairlands"): from 130 tiles away on the forest turns, a little at first, all of it at the end.
## Trees get stranger (four stages a land, `tree`), other things lie about, the ground (ground.gdshader), the air and the sounds change (LairAir), his people go
## there. `at(tile)` says how far it has turned: worked out from the seed, asked from any thread once WildsGen is ready. Pictures: tools/make_lair_art.py.

const FAR := 128.0 ## tiles, about (the border wanders)
const HEART := 40.0 ## from here on all of it is his
const MAP := "res://data/world/lairlands.res" ## an Image, CELL tiles to a pixel: which land (R, x 30), how much (G), in what clumps things turn (B). tools/lair_map_builder.gd
const CELL := 2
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
const REACH := {&"forgotten_knight": Vector2(62.0, 18.0)} ## tiles, where it isn't FAR and HEART (the graveyard lies near the town)
const TREES := 8
const THINGS := 8
const LOWS := 6 ## low growth and small things (land_<id>_low_*), EDGES: what closes off a clearing, FLATS: patches on the ground (land_<id>_flat_*)
const EDGES := 4
const FLATS := 6
## At which stage (1 a little his .. 4 wholly) each of the eight trees is at home.
const STAGES := {"web": [1.0, 2.0, 3.2, 4.0, 3.8, 2.8, 4.0, 1.4], "grove": [1.0, 2.0, 3.0, 4.0, 2.4, 3.4, 4.0, 2.6], "bear": [1.0, 1.6, 2.8, 3.8, 2.6, 1.4, 3.0, 3.8], "moss": [1.0, 1.8, 2.8, 3.8, 2.4, 2.6, 3.8, 1.2],
	"drowned": [1.0, 2.0, 3.0, 4.0, 1.8, 2.8, 3.8, 3.6], "ash": [1.0, 2.0, 3.0, 4.0, 3.6, 2.8, 1.8, 3.6], "silent": [1.0, 1.8, 2.8, 4.0, 2.2, 1.4, 3.4, 3.8]}
## Trees one remembers: seen once in a while, never two near each other.
const RARE := {"land_drowned_tree_8": 0.16, "land_bear_tree_8": 0.3, "land_silent_tree_7": 0.3, "land_silent_tree_4": 0.4, "land_web_tree_7": 0.7, "land_grove_tree_8": 0.6, "land_ash_tree_7": 0.6, "land_ash_tree_4": 0.6, "land_moss_tree_7": 0.6}
## Which of its flat patches are wet (bubbles rise, LandLife), which of its things hold carrion or eggs.
const WET := ["land_moss_flat_1", "land_drowned_flat_1", "land_grove_flat_2"]

static var _lairs: Array = [] # [middle, giant, far, heart]
static var _map := PackedByteArray()
static var _wide: int = 0
static var _high: int = 0


## Once, when the lairs have their places (GoblinCamp.prepare).
static func prepare(sites: Array) -> void:
	if not _lairs.is_empty():
		return
	var out: Array = []
	for s: Dictionary in sites:
		if s.has("boss"):
			var how: Vector2 = REACH.get(s["boss"], Vector2(FAR, HEART))
			out.append([Vector2(s["at"]), s["boss"], how.x, how.y])
	if ResourceLoader.exists(MAP):
		var image := load(MAP) as Image
		_wide = image.get_width()
		_high = image.get_height()
		_step = 4 if image.get_format() == Image.FORMAT_RGBA8 else 3
		_map = image.get_data()
	_lairs = out


static var _step: int = 3 ## bytes a pixel


static func _g(x: int, y: int) -> float:
	return _map[(clampi(y, 0, _high - 1) * _wide + clampi(x, 0, _wide - 1)) * _step + 1] / 255.0


## How deep in the old forest a tile is, 0 (round the town, on roads) .. 1: older trees, fewer flowers, darker ground, signs of danger.
static func wild(tile: Vector2) -> float:
	if _wide == 0 or _step < 4:
		return 0.0
	var p := ((tile - Vector2(WildsGen.RECT.position)) / CELL).floor()
	return _map[(clampi(int(p.y), 0, _high - 1) * _wide + clampi(int(p.x), 0, _wide - 1)) * 4 + 3] / 255.0


## [giant, 0..1 how much of it is his] at a tile; [&"", 0.0] in the common forest.
static func at(tile: Vector2) -> Array:
	if _wide == 0:
		return NOBODY
	var p := (tile - Vector2(WildsGen.RECT.position)) / CELL
	var x := floori(p.x)
	var y := floori(p.y)
	if x < 0 or y < 0 or x >= _wide or y >= _high:
		return NOBODY
	var who := _map[(y * _wide + x) * _step] / 30 - 1
	if who < 0:
		return NOBODY
	var fx := p.x - 0.5 - floorf(p.x - 0.5)
	var fy := p.y - 0.5 - floorf(p.y - 0.5)
	x = floori(p.x - 0.5)
	y = floori(p.y - 0.5)
	return [LANDS.keys()[who], lerpf(lerpf(_g(x, y), _g(x + 1, y), fx), lerpf(_g(x, y + 1), _g(x + 1, y + 1), fx), fy)]


const NOBODY := [&"", 0.0]


## 0..1: where it is low, things turn first. Whole clumps turn together, and with them the ground under them.
static func clump(tile: Vector2) -> float:
	var p := ((tile - Vector2(WildsGen.RECT.position)) / CELL).floor()
	return _map[(clampi(int(p.y), 0, _high - 1) * _wide + clampi(int(p.x), 0, _wide - 1)) * _step + 2] / 255.0 if _wide > 0 else 0.5


## How deep in a giant's land, 0..3: the deeper, the more there are of his people and the stronger (GoblinHordes, Elites).
static func depth(tile: Vector2) -> int:
	var s := strength(tile)
	return 0 if s < 0.2 else 1 if s < 0.5 else 2 if s < 0.82 else 3


## What the land is called there.
static func name_at(tile: Vector2) -> String:
	var here := at(tile)
	return LANDS[here[0]]["name"] if here[1] > 0.12 else Territory.NAMES[Territory.people(tile)]


static func strength(tile: Vector2) -> float:
	return at(tile)[1]


static var _picture: ImageTexture


## The map for ground.gdshader.
static func picture() -> Texture2D:
	if _picture == null:
		_picture = ImageTexture.create_from_image(load(MAP) as Image)
	return _picture


## What each land does to the green things in it, for ground.gdshader, in the order of LANDS.
static func withers() -> PackedColorArray:
	var out := PackedColorArray()
	for l: StringName in LANDS:
		out.append(LANDS[l]["grass"])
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


## Is this spot turned? The same clumps as on the ground, with a little chance at their edges.
static func _turned(tile: Vector2, s: float, rng: RandomNumberGenerator) -> bool:
	return s * 1.25 + rng.randf_range(-0.13, 0.13) > clump(tile) * 0.85 + 0.1


## The tree that stands there instead of a common one ("": the common one stays).
static func tree(tile: Vector2, rng: RandomNumberGenerator) -> String:
	var here := at(tile)
	var s: float = here[1]
	if s <= 0.0 or not _turned(tile, s, rng):
		return ""
	var id: String = LANDS[here[0]]["id"]
	return tree_of(id, clampf((s + (0.5 - clump(tile)) * 0.3) * 4.0 + 0.3, 1.0, 4.0), rng)


## One of the land's trees, at home about at that stage (1..4).
static func tree_of(id: String, want: float, rng: RandomNumberGenerator) -> String:
	var odds := PackedFloat32Array()
	for i in TREES:
		odds.append(exp(-pow(float(STAGES[id][i]) - want, 2.0) * 1.3) * float(RARE.get("land_%s_tree_%d" % [id, i + 1], 1.0)))
	return "land_%s_tree_%d" % [id, rng.rand_weighted(odds) + 1]


## And what lies there.
static func thing(tile: Vector2, rng: RandomNumberGenerator) -> String:
	var here := at(tile)
	var s: float = here[1]
	if s <= 0.03 or rng.randf() > 0.1 + s * 0.75 or not _turned(tile, s, rng):
		return ""
	if s > 0.35 and rng.randf() < 0.22:
		return "land_%s_edge_%d" % [LANDS[here[0]]["id"], rng.randi_range(1 if here[0] != &"orc_overlord" else 3, EDGES)] # (palisades only where they camp)
	return "land_%s_%d" % [LANDS[here[0]]["id"], rng.randi_range(1, THINGS)]


## The low growth of a spot: whose it is there ("deep" in the old forest); "" where the common plants grow.
static func growth(tile: Vector2, rng: RandomNumberGenerator) -> String:
	var here := at(tile)
	var s: float = here[1]
	if s > 0.0 and _turned(tile, s, rng):
		return LANDS[here[0]]["id"]
	return "deep" if rng.randf() < wild(tile) * 0.9 else ""


static func props() -> Array[String]:
	var out: Array[String] = []
	for l: StringName in LANDS:
		for i in TREES:
			out.append("land_%s_tree_%d" % [LANDS[l]["id"], i + 1])
		for i in THINGS:
			out.append("land_%s_%d" % [LANDS[l]["id"], i + 1])
	var ids: Array = LANDS.values().map(func(l: Dictionary) -> String: return l["id"])
	ids.append("deep")
	for i in 4:
		out.append("land_deep_tree_%d" % (i + 5))
	for id: String in ids:
		for what: Array in [["edge", EDGES], ["low", LOWS], ["flat", FLATS]]:
			for i in int(what[1]):
				out.append("land_%s_%s_%d" % [id, what[0], i + 1])
	return out


## The common things there take on a little of its color.
static func tinted(tile: Vector2) -> Color:
	var here := at(tile)
	return Color.WHITE if here[1] <= 0.0 else Color.WHITE.lerp(LANDS[here[0]]["grass"], minf(float(here[1]) * 1.3, 1.0))
