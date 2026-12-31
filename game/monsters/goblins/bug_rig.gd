class_name BugRig
extends GoblinRig
## A spider: a painted body and eight legs of three pieces each that really walk (worked out in 3D every time: where each foot stands, how high its knee is), on the
## goblins' stage. Pictures: tools/make_bugs.py. The Broodmother is one, too.

const SHEET := "res://assets/art/monsters/spiders/bugs.png"
const DATA := "res://data/monsters/spiders/bugs.json"
## body -> px of the world: how high its legs are joined, how far out its feet stand, how high the knees, how thick (of what is painted)
const BUILD := {"woodland": [6.0, 25.0, 17.0, 1.0], "venom": [7.0, 28.0, 20.0, 1.0], "webspinner": [9.0, 33.0, 26.0, 0.8], "armored": [7.5, 30.0, 20.0, 1.0], "brood": [30.0, 122.0, 92.0, 1.0]}
const ANGLES := [0.52, 1.12, 1.86, 2.52] ## rad from straight ahead: its four legs a side
const WIDE := [0.86, 1.30, 1.86, 2.42] ## the Broodmother: her face stays free
const HINGE := [0.7, 1.25, 1.8, 2.3]

static var _art: Dictionary = {}

var _build: Array
var _bodies: Dictionary
var _legs: Array
var _side := 1.0
var _way := Vector2.DOWN
var _z: float = 0.0
var _to := Vector2.ZERO ## on the screen, px
var _tilt: float = 0.0
var _big := Vector2.ONE
var _set: Array = [] ## each leg: [hip, knee, ankle, foot] on the screen, px of the world, and is it nearer than the body


static func _read() -> void:
	if _art.is_empty():
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DATA))
		_art = {"sheet": load(SHEET), "bodies": d["bodies"], "legs": d["legs"]}


func wear(l: GoblinLook) -> void:
	_read()
	look = l
	_build = BUILD[l.body]
	_bodies = _art["bodies"][l.body]
	_legs = _art["legs"][l.body]
	self_modulate = l.tone
	_clip = ""


func pose_now(delta: float) -> void:
	var c := GoblinMoves.clip(look.stance, clip)
	var k := clampf(time / c.long, 0.0, 1.0) if not c.loop else fposmod(time / c.long, 1.0)
	var now := Time.get_ticks_msec() / 1000.0 + float(look.seed_ % 97)
	if clip != _clip:
		_blend = 1.0
		_clip = clip
	_blend = maxf(_blend - delta / 0.14, 0.0)
	_way = M.FACINGS[facing]
	_side = -1.0 if facing.ends_with("west") else 1.0
	var s: float = look.size
	var hip: float = _build[0] * s
	var out: float = _build[1] * s
	var high: float = _build[2] * s
	_z = 0.5 * sin(now * 1.7) * s * (1.0 if hip < 20.0 else 3.0)
	_tilt = 0.0
	_big = Vector2.ONE
	var ahead := 0.0
	var front := 0.0 ## the front legs up
	var curl := 0.0
	var tuck := 0.0
	var walk := clip in ["walk", "run"]
	var spread := 1.0
	var beat := 0.0
	var belly := 1.0 + 0.012 * sin(now * 1.7)
	match clip:
		"walk", "run":
			_z += absf(sin(k * TAU * 2.0)) * hip * 0.10
		"hurt":
			ahead = -hip * 0.9 * sin(k * PI)
			front = 0.5 * sin(k * PI)
		"sit", "vigil":
			_z -= hip * 0.62
			spread = 0.86
		"dazed":
			_z -= hip * 0.55
			_tilt = 0.10 * sin(k * TAU)
			spread = 1.1
		"death", "rise":
			var d := smoothstep(0.0, 0.6, k) if clip == "death" else 1.0 - smoothstep(0.1, 0.9, k)
			_z -= hip * 0.85 * d
			curl = d
			_tilt = 0.16 * d
		"wake":
			var d := 1.0 - smoothstep(0.15, 0.5, k)
			_z -= hip * 0.62 * d
			front = smoothstep(0.52, 0.66, k) * (1.0 - smoothstep(0.88, 1.0, k))
			_z += hip * 0.35 * front
			beat = front
		"bite":
			var back := WildRig._hump(k, 0.0, 0.48)
			var snap := smoothstep(0.40, 0.50, k) * (1.0 - smoothstep(0.62, 1.0, k))
			ahead = hip * (-1.0 * back + 1.7 * snap)
			_z += hip * (0.25 * back - 0.2 * snap)
			front = 0.45 * back
		"stab", "rake", "spear":
			var hits: Array = c.hits
			for h: float in hits:
				var at := h / c.long
				front = maxf(front, smoothstep(at - 0.30, at - 0.12, k) * (1.0 - smoothstep(at - 0.03, at, k)))
				beat = maxf(beat, smoothstep(at - 0.03, at, k) * (1.0 - smoothstep(at + 0.05, at + 0.2, k)))
			_z += hip * (0.30 * front - 0.12 * beat)
			ahead = hip * (-0.35 * front + 0.5 * beat)
		"pounce", "crush":
			var a := float(c.air[0]) / c.long
			var b := float(c.air[1]) / c.long
			var crouch := smoothstep(0.0, a * 0.7, k) * (1.0 - smoothstep(a - 0.04, a, k)) + smoothstep(b, b + 0.04, k) * (1.0 - smoothstep(b + 0.12, 1.0, k))
			_z -= hip * 0.6 * crouch
			tuck = sin(clampf((k - a) / (b - a), 0.0, 1.0) * PI)
			spread = 1.0 + 0.14 * crouch
		"spit", "web", "lay", "rain":
			var up := smoothstep(0.05, 0.40, k) * (1.0 - smoothstep(0.80, 1.0, k))
			_z += hip * 0.35 * up
			_tilt = -0.16 * up
			front = 0.5 * up if clip in ["spit", "rain"] else 0.0
			belly += 0.05 * up * sin(now * 16.0)
		"howl", "shriek":
			front = smoothstep(0.1, 0.35, k) * (1.0 - smoothstep(0.8, 1.0, k))
			_z += hip * 0.3 * front
			beat = front
	_big = Vector2(belly, 2.0 - belly if belly > 1.02 else belly)
	_to = Vector2(ahead * _way.x, ahead * _way.y * M.DEEP * 1.4 - (_z + hip) * M.HIGH)
	_set.clear()
	var stance := 0.62
	for side: float in [1.0, -1.0]: # its right, its left
		for i in 4:
			var a: float = WIDE[i] if _build[0] > 20.0 else ANGLES[i]
			var own := 0.07 * sin(look.seed_ * 1.7 + i * 2.3 + side)
			var dir := Vector2(sin(a + own) * side, cos(a + own)) # right, forward
			var foot3 := Vector3(dir.x * out * spread, dir.y * out * spread, 0.0)
			if walk:
				var p := fposmod(k + (0.5 if (i + (0 if side > 0.0 else 1)) % 2 else 0.0) + i * 0.06, 1.0)
				var reach := c.carries * look.size * stance
				if p < stance:
					foot3.y += reach * (0.5 - p / stance)
				else:
					var w := (p - stance) / (1.0 - stance)
					foot3.y += reach * (smoothstep(0.0, 1.0, w) - 0.5)
					foot3.z += sin(w * PI) * high * 0.42
			else:
				foot3 += Vector3(0, 0, maxf(sin(now * 1.3 + i * 1.9 + side * 2.0) - 0.93, 0.0) * high * 2.5) # (now and then it feels about with one)
			if i == 0 and front + beat > 0.01:
				var other := 1.0 if clip not in ["stab", "rake"] or (side > 0.0) == (k < 0.5) else 0.45
				foot3 = foot3.lerp(Vector3(dir.x * out * 0.45, out * 0.85, high * 1.75), front * other)
				foot3 = foot3.lerp(Vector3(dir.x * out * 0.30, out * 1.25, 0.0 if clip not in ["shriek", "howl", "wake"] else high * (1.5 + 0.3 * sin(now * 30.0 + side))), beat * other)
			foot3 = foot3.lerp(Vector3(dir.x * out * 0.28, dir.y * out * 0.28, hip * 0.1), curl)
			foot3 = foot3.lerp(Vector3(dir.x * out * 0.62, dir.y * out * 0.62 - out * 0.2, high * 0.2), tuck)
			var h := Vector2(sin(HINGE[i]) * side, cos(HINGE[i])) * hip * (0.55 if hip < 20.0 else 0.9)
			var hip3 := Vector3(h.x, h.y + ahead, hip + _z)
			var flat := Vector2(foot3.x - hip3.x, foot3.y - hip3.y)
			var knee_z := maxf(high * (1.0 - 0.65 * curl) + _z * 0.5, foot3.z * 0.7 + high * 0.35)
			var knee3 := Vector3(hip3.x + flat.x * 0.36, hip3.y + flat.y * 0.36, knee_z)
			var ankle3 := Vector3(hip3.x + flat.x * 0.80, hip3.y + flat.y * 0.80, lerpf(knee_z, foot3.z, 0.62))
			var near := dir.y * _way.y + dir.x * _way.x
			_set.append([M.seen(hip3, _way), M.seen(knee3, _way), M.seen(ankle3, _way), M.seen(foot3, _way), near, i])
	_set.sort_custom(func(p: Array, q: Array) -> bool: return p[4] < q[4])
	hand = _to + Vector2(_way.x, _way.y * 0.6) * hip
	tip = hand + Vector2(_way.x, _way.y * 0.6) * out * 0.5
	queue_redraw()


func _bit(cut: Array, a: Vector2, b: Vector2, thick: float, light: float) -> void:
	var r := Rect2(cut[0], cut[1], cut[2], cut[3])
	var line := b - a
	var along := line.length() / maxf(r.size.x, 1.0) * 1.06
	draw_set_transform_matrix(Transform2D(line.angle(), a) * Transform2D().scaled(Vector2(along, thick * (-1.0 if line.x < 0.0 else 1.0))) * Transform2D(0.0, Vector2(-r.size.x * 0.03, -r.size.y / 2.0)))
	draw_texture_rect_region(_art["sheet"], Rect2(Vector2.ZERO, r.size), r, Color(light, light, light))


func _leg(l: Array) -> void:
	var thick: float = look.size * float(_build[3])
	var light := clampf(0.92 + 0.10 * float(l[4]), 0.72, 1.0)
	_bit(_legs[2]["at"], l[2] * F, l[3] * F, thick, light)
	_bit(_legs[1]["at"], l[1] * F, l[2] * F, thick, light)
	_bit(_legs[0]["at"], l[0] * F, l[1] * F, thick, light)


func eyes() -> PackedVector2Array:
	var out := PackedVector2Array()
	if look == null or _set.is_empty() or VIEW[facing].begins_with("north"):
		return out
	var from: Array = _bodies[VIEW[facing]]["a"]
	var t := Transform2D(_tilt * _side, _to * F) * Transform2D().scaled(Vector2(_side, 1.0) * look.size * _big) * Transform2D(0.0, -Vector2(from[0], from[1]))
	for e: Array in eye_spots(look.body, 0, VIEW[facing]):
		out.append(t * Vector2(e[0], e[1]) / F)
	return out


func _draw() -> void:
	if look == null or _set.is_empty():
		return
	for l: Array in _set:
		if float(l[4]) < 0.12:
			_leg(l)
	var cut: Dictionary = _bodies[VIEW[facing]]
	var at: Array = cut["at"]
	var r := Rect2(at[0], at[1], at[2], at[3])
	draw_set_transform_matrix(Transform2D(_tilt * _side, _to * F) * Transform2D().scaled(Vector2(_side, 1.0) * look.size * _big) * Transform2D(0.0, -Vector2(cut["a"][0], cut["a"][1])))
	draw_texture_rect_region(_art["sheet"], Rect2(Vector2.ZERO, r.size), r)
	for l: Array in _set:
		if float(l[4]) >= 0.12:
			_leg(l)
	draw_set_transform_matrix(Transform2D.IDENTITY)
