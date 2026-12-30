class_name GoblinMoves
extends RefCounted
## What is known of the goblins' bodies: the pieces of every kind and look (data/monsters/goblins/<kind>.json, tools/make_goblins.py), what they carry
## (arms.json), and their moves as 3D poses (moves.json, tools/make_goblin_moves.py), read at any moment between two of them. docs/goblins.md

const FOLDER := "res://data/monsters/goblins/"
const ART := "res://assets/art/monsters/goblins/"
const DEEP := 0.4 ## how much of depth is seen from up here (tools/make_goblins.py)
const HIGH := 0.88 ## and of height
const FACINGS := {"south": Vector2(0, 1), "south_east": Vector2(0.7071, 0.7071), "east": Vector2(1, 0), "north_east": Vector2(0.7071, -0.7071),
	"north": Vector2(0, -1), "north_west": Vector2(-0.7071, -0.7071), "west": Vector2(-1, 0), "south_west": Vector2(-0.7071, 0.7071)}
enum { PELVIS, NECK, HEAD, SHOULDER_R, ELBOW_R, HAND_R, SHOULDER_L, ELBOW_L, HAND_L, HIP_R, KNEE_R, FOOT_R, HIP_L, KNEE_L, FOOT_L, WEAPON, MORE, COUNT }


class Clip:
	var long: float
	var loop: bool
	var hits: Array = [] ## seconds at which it strikes
	var air: Array = [] ## [off the ground, down again]
	var carries: float = 0.0 ## px one round of a gait covers
	var poses := PackedVector3Array()
	var count: int


class Book:
	var sheet: Texture2D
	var thick: Array
	var robe: bool
	var looks: Array = [] ## each {"views": view -> piece -> [Rect2, a, b], "cloth": [Color, Color], "skin": hue}


static var _books: Dictionary = {} # kind -> Book
static var _arms: Dictionary = {} # sort -> [[Rect2, grip]]
static var _arms_sheet: Texture2D
static var _clips: Dictionary = {} # kind -> clip -> Clip
static var _rate: float = 30.0


## Everything read once (while the game loads, not when the first goblin comes round a tree).
static func prepare() -> void:
	if not _clips.is_empty():
		return
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FOLDER + "moves.json"))
	_rate = float(data["rate"])
	for kind: String in data["clips"]:
		_clips[kind] = {}
		for id: String in data["clips"][kind]:
			var from: Dictionary = data["clips"][kind][id]
			var c := Clip.new()
			c.long = from["long"]
			c.loop = from["loop"]
			c.hits = from.get("hit", [])
			c.air = from.get("air", [])
			c.carries = from.get("carries", 0.0)
			var flat: Array = from["poses"]
			c.poses.resize(flat.size() / 3)
			for i in c.poses.size():
				c.poses[i] = Vector3(flat[i * 3], flat[i * 3 + 1], flat[i * 3 + 2]) / 10.0
			c.count = c.poses.size() / COUNT
			_clips[kind][id] = c
		book(kind)
	_arms_sheet = load(ART + "arms.png")
	var arms: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FOLDER + "arms.json"))["arms"]
	for sort: String in arms:
		_arms[sort] = (arms[sort] as Array).map(func(a: Dictionary) -> Array: return [_rect(a["at"]), Vector2(a["a"][0], a["a"][1])])


static func book(kind: String) -> Book:
	if not _books.has(kind):
		var from: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FOLDER + kind + ".json"))
		var b := Book.new()
		b.sheet = load(ART + kind + ".png")
		b.thick = from["thick"]
		b.robe = from["robe"]
		for l: Dictionary in from["looks"]:
			var views := {}
			for view: String in l["views"]:
				views[view] = {}
				for piece: String in l["views"][view]:
					var p: Dictionary = l["views"][view][piece]
					var a := Vector2(p["a"][0], p["a"][1])
					views[view][piece] = [_rect(p["at"]), a, Vector2(p["b"][0], p["b"][1]) - a if p.has("b") else Vector2.DOWN]
			b.looks.append({"views": views, "cloth": [Color(String(l["cloth"][0])), Color(String(l["cloth"][1]))], "skin": float(l["skin"])})
		_books[kind] = b
	return _books[kind]


static func _rect(a: Array) -> Rect2:
	return Rect2(a[0], a[1], a[2], a[3])


static func arms(sort: String) -> Array:
	prepare()
	return _arms.get(sort, [])


static func arms_sheet() -> Texture2D:
	return _arms_sheet


static func has(kind: String, id: String) -> bool:
	prepare()
	return _clips[kind].has(id)


static func clip(kind: String, id: String) -> Clip:
	prepare()
	return _clips[kind].get(id, _clips[kind]["idle"])


## Its pose `t` seconds into the clip.
static func pose(c: Clip, t: float) -> PackedVector3Array:
	var at := t / c.long * c.count if c.loop else t * _rate
	var i := floori(at)
	var k := at - i
	var a := (posmod(i, c.count) if c.loop else clampi(i, 0, c.count - 1)) * COUNT
	var b := (posmod(i + 1, c.count) if c.loop else clampi(i + 1, 0, c.count - 1)) * COUNT
	var out := PackedVector3Array()
	out.resize(COUNT)
	for j in COUNT:
		out[j] = c.poses[a + j].lerp(c.poses[b + j], k)
	return out


## Where that is on the screen, px from its feet, seen from `look`.
static func seen(p: Vector3, look: Vector2) -> Vector2:
	return Vector2(p.y * look.x - p.x * look.y, DEEP * (p.x * look.x + p.y * look.y) - HIGH * p.z)


## The nearest of the eight sides; it keeps the one it has unless it has turned well past it.
static func side(way: Vector2, now: String = "") -> String:
	if now != "" and FACINGS.has(now) and absf(rad_to_deg((FACINGS[now] as Vector2).angle_to(way))) < 30.0:
		return now
	return ["east", "south_east", "south", "south_west", "west", "north_west", "north", "north_east"][posmod(roundi(way.angle() / (PI / 4.0)), 8)]
