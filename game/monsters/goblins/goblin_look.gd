class_name GoblinLook
extends RefCounted
## What sets one goblin apart from the next of his kind, all drawn by lot from one number (`of(kind, seed)`: the same number, the same goblin, so in co-op
## everybody sees the same one): which of the three bodies, which weapon and shield, how big, what tone of skin and cloth.

const SKINS := { ## hue + (from .. to), saturation x, value x
	"grunt": Vector2(0.0, 0.10), "spear": Vector2(-0.05, 0.04), "archer": Vector2(0.0, 0.08), "shaman": Vector2(-0.04, 0.04), "brute": Vector2(-0.01, 0.10), "chief": Vector2(-0.03, 0.03)}
const LONG := {"grunt": 11.0, "spear": 21.0, "archer": 10.0, "shaman": 14.0, "brute": 28.0, "chief": 33.0} ## px from the hand to the end of what he holds

var body: String
var sort: String ## what he carries is of this column (arms.json)
var stance: String ## how he moves (GoblinMoves.clip)
var row: int
var arm: int
var shield: int = -1
var shield_sort: String = "shield"
var size: float = 1.0
var skin := Vector3(0, 1, 1)
var tone := Color.WHITE
var long: float = 10.0
var seed_: int


static func of(kind: String, number: int, d: MonsterData = null) -> GoblinLook:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([kind, number])
	var l := GoblinLook.new()
	l.seed_ = number
	l.body = kind
	l.sort = kind
	l.stance = kind
	l.row = rng.randi() % 3
	l.arm = rng.randi() % 3
	if kind == "spear":
		l.shield = rng.randi() % 3
	var stout := rng.randf()
	l.size = lerpf(0.93, 1.10, stout) if kind != "chief" else lerpf(1.06, 1.12, stout)
	if d and (d.stance != "" or d.carries != "" or not SKINS.has(kind)):
		_from_data(l, d, stout, rng)
	var skins: Vector2 = d.skins if d and (d.stance != "" or not SKINS.has(kind)) else SKINS[kind]
	l.skin = Vector3(rng.randf_range(skins.x, skins.y), rng.randf_range(0.8, 1.2), rng.randf_range(0.86, 1.12))
	var warm := rng.randf_range(-0.05, 0.05)
	var light := rng.randf_range(0.92, 1.05)
	l.tone = Color(light * (1.0 + warm), light, light * (1.0 - warm))
	l.long = (d.carries_long if d and d.carries_long > 0.0 else float(LONG.get(kind, 0.0))) * l.size
	return l


## What the other peoples' data says of him.
static func _from_data(l: GoblinLook, d: MonsterData, stout: float, rng: RandomNumberGenerator) -> void:
	l.stance = d.stance if d.stance != "" else d.body
	l.sort = d.carries if d.carries != "" else d.body
	l.size = lerpf(d.sizes.x, d.sizes.y, stout)
	if WildMoves.BODIES.has(d.body):
		return
	var many := GoblinMoves.book(d.body).looks.size()
	l.row = d.rows[l.row % d.rows.size()] if not d.rows.is_empty() else l.row % many
	if not GoblinMoves.arms(l.sort).is_empty():
		l.arm = l.arm % GoblinMoves.arms(l.sort).size() if d.arms.is_empty() else d.arms[l.arm % d.arms.size()]
	l.shield = -1
	if d.shields != "":
		l.shield_sort = d.shields
		l.shield = rng.randi() % GoblinMoves.arms(d.shields).size() if rng.randi() % 100 < d.shield_chance else -1
