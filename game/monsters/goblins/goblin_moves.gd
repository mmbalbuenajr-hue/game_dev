class_name GoblinMoves
extends RefCounted
## What is known of the bodies of the goblins and of the other peoples (docs/factions.md): the pieces of every kind and look (data/monsters/goblins/<kind>.json, tools/make_goblins.py), what they carry
## (arms.json), and their moves as 3D poses (moves.json, tools/make_goblin_moves.py), read at any moment between two of them. docs/goblins.md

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
	var whole_head: bool = false ## (a giant's: it nods like any other piece)
	var fine: float = 4.0
	var looks: Array = [] ## each {"views": view -> piece -> [Rect2, a, b], "cloth": [Color, Color], "skin": hue}


static var _books: Dictionary = {} # body -> Book
static var _arms: Dictionary = {} # sort -> [[Rect2, grip, sheet]]
static var _clips: Dictionary = {} # stance -> clip -> Clip
static var _homes: Dictionary = {} # body or sort -> its family's folder
static var _rate: float = 30.0

## The peoples, and whose pieces and moves are in whose folder (data/monsters/<family>, assets/art/monsters/<family>).
const FAMILIES := {
	"goblins": ["grunt", "spear", "archer", "shaman", "brute", "chief", "special"],
	"dead": ["skeleton", "corpse", "dknight", "necro", "wraith", "forgotten"],
	"orcs": ["orc", "orcspecial", "ogre", "troll", "overlord"],
	"nature": ["rootling", "bramble", "treant", "ancient"],
	"mire": ["mireman", "mirebrute", "drowned"],
}


## Everything of theirs that is quick to read, once, while the game loads. Their pictures come when they are first needed (`fetch`), the goblins' at once.
static func prepare() -> void:
	if not _clips.is_empty():
		return
	for family: String in FAMILIES:
		var folder := "res://data/monsters/%s/" % family
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(folder + "moves.json"))
		var all := FileAccess.get_file_as_bytes(folder + "moves.poses").to_vector3_array()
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
				c.count = int(from["poses"])
				c.poses = all.slice(int(from["from"]), int(from["from"]) + c.count * COUNT)
				_clips[kind][id] = c
		for kind: String in FAMILIES[family]:
			_homes[kind] = family
		var arms_: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(folder + "arms.json"))["arms"] if FileAccess.file_exists(folder + "arms.json") else {}
		for sort: String in arms_:
			_homes[sort] = family
			_arms[sort] = (arms_[sort] as Array).map(func(a: Dictionary) -> Array: return [_rect(a["at"]), Vector2(a["a"][0], a["a"][1])])
	for body: String in WildMoves.BODIES: # those that go on four, eight or no legs
		_clips[body] = WildMoves.clips(body)
	for kind: String in FAMILIES["goblins"]:
		book(kind)
	arms_sheet("grunt")


## The pictures a monster of this kind needs are read now (one picture a call, true: all there), so that nothing stops when it comes into sight.
static func fetch(d: MonsterData) -> bool:
	if d.body == "":
		return true
	prepare()
	if WildMoves.BODIES.has(d.body):
		match WildMoves.BODIES[d.body][0]:
			&"bug":
				if BugRig._art.is_empty():
					BugRig._read()
					return false
			&"plant", &"worm", &"egg":
				pass
			_:
				if not BeastRig._books.has(StringName(d.body)):
					BeastRig.book(StringName(d.body))
					return false
		return true
	if not _books.has(d.body):
		book(d.body)
		return false
	for sort: String in [d.carries if d.carries != "" else d.body, d.shields]:
		if _homes.has(sort) and not _sheets.has(_homes[sort]):
			arms_sheet(sort)
			return false
	return true


static var _sheets: Dictionary = {} # family -> what they carry


static func book(kind: String) -> Book:
	if not _books.has(kind):
		var from: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/monsters/%s/%s.json" % [_homes[kind], kind]))
		var b := Book.new()
		b.sheet = load("res://assets/art/monsters/%s/%s.png" % [_homes[kind], kind])
		b.whole_head = from.get("whole_head", false)
		b.fine = from.get("fine", 4.0)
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


static func arms_sheet(sort: String) -> Texture2D:
	var family: String = _homes.get(sort, "goblins")
	if not _sheets.has(family):
		_sheets[family] = load("res://assets/art/monsters/%s/arms.png" % family)
	return _sheets[family]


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
