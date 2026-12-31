class_name Territory
extends RefCounted
## Who lives where, and how dangerous it is there: worked out from the seed, the same on every PC, asked from any thread (`prepare` once before). Numbers:
## data/world/territories.json. A zone is not a ring: its border wanders, follows roads a little (they are safer) and waters (they are not). docs/factions.md

const NAMES := {&"goblins": "Goblin land", &"dead": "Land of the dead", &"orcs": "Orc land", &"nature": "The sick forest", &"mire": "Mireborn water", &"beasts": "Beast land", &"spiders": "Spider wood"}
const ZONES := ["The town", "The outskirts", "The wilderness", "The deep forest", "The deadly forest"]

static var _book: Dictionary = {}
static var _bend := FastNoiseLite.new()
static var _gen: WildsGen
static var _town := Vector2.ZERO
static var _cells: Dictionary = {} # cell -> [its middle, whose]


static func prepare(gen: WildsGen) -> void:
	_gen = gen
	_town = Rect2(TownPlan.TOWN).get_center()
	if not _book.is_empty():
		return
	var book: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world/territories.json"))
	_bend.seed = WildsGen.SEED + 5
	_bend.frequency = 0.006
	_book = book
	var c := float(_book["cell"])
	var land := WildsGen.RECT
	for y in range(floori(land.position.y / c) - 1, ceili(land.end.y / c) + 1):
		for x in range(floori(land.position.x / c) - 1, ceili(land.end.x / c) + 1):
			var rng := RandomNumberGenerator.new()
			rng.seed = hash([WildsGen.SEED, "lands", x, y])
			var at := Vector2((x + rng.randf_range(0.12, 0.88)) * c, (y + rng.randf_range(0.12, 0.88)) * c)
			var who: Dictionary = _book["who"][str(clampi(zone(at), 1, 4))]
			var one := StringName(String(who.keys()[rng.rand_weighted(PackedFloat32Array(who.values()))]))
			if at.distance_to(OldGraveyard.AT.get_center()) < c * 0.8:
				one = &"dead"
			_cells[Vector2i(x, y)] = [at, one]


## How dangerous it is at a tile: 0 the town .. 4.
static func zone(at: Vector2) -> int:
	if _book.is_empty():
		return 1
	var d := (at - _town) * Vector2(1.0, 1.25)
	var far := d.length() * (1.0 + _bend.get_noise_2dv(at) * float(_book["bend"]))
	if _gen:
		var way := _gen._road_at(at)
		if way < 14.0:
			far *= 0.88 + 0.12 * way / 14.0
	var z := 0
	for edge: float in _book["zones"]:
		if far >= edge:
			z += 1
	return z


## Whose land a tile is.
static func people(at: Vector2) -> StringName:
	if _book.is_empty() or _gen == null:
		return &"goblins"
	var here := Lairland.at(at)
	if here[1] > 0.22: # a giant's land
		return StringName(String(_book["lairs"].get(String(here[0]), ["dead"])[0]))
	if zone(at) >= int(_book["water"]["zone"]) and wet(at):
		return &"mire"
	return dry_people(at)


static func dry_people(at: Vector2) -> StringName:
	var c := float(_book["cell"])
	var crooked := at + Vector2(_bend.get_noise_2d(at.x * 5.0, at.y * 5.0), _bend.get_noise_2d(at.y * 5.0 + 900.0, at.x * 5.0)) * 26.0
	var here := Vector2i((crooked / c).floor())
	var best := INF
	var who := &"goblins"
	for y in range(here.y - 1, here.y + 2):
		for x in range(here.x - 1, here.x + 2):
			var q: Array = _cells.get(Vector2i(x, y), [])
			if not q.is_empty() and crooked.distance_squared_to(q[0]) < best:
				best = crooked.distance_squared_to(q[0])
				who = q[1]
	return who


## On a bank that the Mireborn hold.
static func wet(at: Vector2) -> bool:
	if _gen.shore(at) > float(_book["water"]["banks"]):
		return false
	return _bend.get_noise_2dv(at * 1.7 + Vector2(4000, 0)) * 0.5 + 0.5 < 0.22 + 0.5 * float(_book["water"]["share"])


static func hates(a: StringName, b: StringName) -> bool:
	return a != b and _book.has("hates") and (String(b) in _book["hates"].get(String(a), []) or String(a) in _book["hates"].get(String(b), []))


static func lairs() -> Dictionary:
	return _book.get("lairs", {})
