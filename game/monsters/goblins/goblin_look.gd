class_name GoblinLook
extends RefCounted
## What sets one goblin apart from the next of his kind, all drawn by lot from one number (`of(kind, seed)`: the same number, the same goblin, so in co-op
## everybody sees the same one): which of the three bodies, which weapon and shield, how big, what tone of skin and cloth.

const SKINS := { ## hue + (from .. to), saturation x, value x
	"grunt": Vector2(0.0, 0.10), "spear": Vector2(-0.05, 0.04), "archer": Vector2(0.0, 0.08), "shaman": Vector2(-0.04, 0.04), "brute": Vector2(-0.01, 0.10), "chief": Vector2(-0.03, 0.03)}
const LONG := {"grunt": 11.0, "spear": 21.0, "archer": 10.0, "shaman": 14.0, "brute": 28.0, "chief": 33.0} ## px from the hand to the end of what he holds

var body: String
var sort: String ## what he carries is of this column (arms.json)
var row: int
var arm: int
var shield: int = -1
var size: float = 1.0
var skin := Vector3(0, 1, 1)
var tone := Color.WHITE
var long: float = 10.0
var seed_: int


static func of(kind: String, number: int) -> GoblinLook:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([kind, number])
	var l := GoblinLook.new()
	l.seed_ = number
	l.body = kind
	l.sort = kind
	l.row = rng.randi() % 3
	l.arm = rng.randi() % 3
	if kind == "spear":
		l.shield = rng.randi() % 3
	var stout := rng.randf()
	l.size = lerpf(0.93, 1.10, stout) if kind != "chief" else lerpf(1.06, 1.12, stout)
	l.skin = Vector3(rng.randf_range((SKINS[kind] as Vector2).x, (SKINS[kind] as Vector2).y), rng.randf_range(0.8, 1.2), rng.randf_range(0.86, 1.12))
	var warm := rng.randf_range(-0.05, 0.05)
	var light := rng.randf_range(0.92, 1.05)
	l.tone = Color(light * (1.0 + warm), light, light * (1.0 - warm))
	l.long = float(LONG[kind]) * l.size
	return l
