class_name GoblinRig
extends Node2D
## One goblin put together out of his pieces on his bones (GoblinMoves), on GoblinStage's picture. Goblin says what he does (`clip`, `time`, `facing`) and
## calls pose_now(). Which body, weapon and shield, how big and what skin: GoblinLook, drawn by lot for each.

const M := preload("res://game/monsters/goblins/goblin_moves.gd")
const VIEW := {"south": "south", "south_east": "south_east", "east": "east", "north_east": "north_east", "north": "north",
	"north_west": "north_east", "west": "east", "south_west": "south_east"}
const FAR := {"south_east": "l", "east": "l", "north_east": "l", "north_west": "r", "west": "r", "south_west": "r"}
const LIMBS := {"r": [M.SHOULDER_R, M.ELBOW_R, M.HAND_R, M.HIP_R, M.KNEE_R, M.FOOT_R], "l": [M.SHOULDER_L, M.ELBOW_L, M.HAND_L, M.HIP_L, M.KNEE_L, M.FOOT_L]}
const NAMES := {"r": ["upper_r", "fore_r", "thigh_r", "shin_r", "boot_r"], "l": ["upper_l", "fore_l", "thigh_l", "shin_l", "boot_l"]}
const BLEND := 0.11 ## s from one move into the next
const LAYERS := 10

var F: float = GoblinStage.FINE ## px of the stage to one of the world
var square: Rect2 ## his place on the stage, px of the world
var look: GoblinLook
var clip: String = "idle"
var time: float = 0.0
var facing: String = "south"
var lift: float = 0.0 ## (only for what hangs on him: Goblin raises his whole picture)
## Where hand and the business end of what he holds are, px from his feet on the screen (for trails, sparks, shots).
var hand := Vector2.ZERO
var tip := Vector2.ZERO

var _book: GoblinMoves.Book
var _views: Dictionary
var _clip: String = ""
var _pose := PackedVector3Array()
var _from := PackedVector3Array()
var _blend: float = 0.0
var _at := PackedVector2Array()
var _layers: Array = [] # each: [sheet, region, transform, light] ...
var _lines: Array = [] # cloth in the gaps: [a, b, c, thick, color]
var _string: Array = [] # the drawn bow


func _init() -> void:
	for i in LAYERS:
		_layers.append([])


static var _eyes: Dictionary = {} # body -> [each look: {view: [[x, y, ..], ..]}] (tools/make_eyes.py)


static func eye_spots(body: String, row: int, view: String) -> Array:
	if _eyes.is_empty():
		_eyes = JSON.parse_string(FileAccess.get_file_as_string("res://data/monsters/eyes.json"))
	var looks: Array = _eyes.get(body, [])
	return [] if looks.is_empty() else (looks[row % looks.size()] as Dictionary).get(view, [])


## Where his eyes are now, px from his feet on the screen; none when he looks away (FrenzyEyes).
func eyes() -> PackedVector2Array:
	var out := PackedVector2Array()
	if look and not _layers[7].is_empty():
		var t: Transform2D = _layers[7][-1][2]
		for e: Array in eye_spots(look.body, look.row, VIEW[facing]):
			out.append(t * Vector2(e[0], e[1]) / F)
	return out


## His feet in his square, px of the world.
func feet() -> Vector2:
	return square.size * Vector2(0.5, 0.66 if square.size.x < 200.0 else 0.70)


func wear(l: GoblinLook) -> void:
	look = l
	_book = M.book(l.body)
	_views = _book.looks[l.row]["views"]
	var skin := ShaderMaterial.new()
	skin.shader = preload("res://game/monsters/goblins/goblin_skin.gdshader")
	skin.set_shader_parameter("skin", _book.looks[l.row]["skin"])
	skin.set_shader_parameter("shift", l.skin)
	material = skin
	self_modulate = l.tone


func pose_now(delta: float) -> void:
	var c := M.clip(look.stance, clip)
	if clip != _clip:
		_from = _pose
		_blend = 1.0 if not _pose.is_empty() else 0.0
		_clip = clip
	_blend = maxf(_blend - delta / BLEND, 0.0)
	_pose = M.pose(c, time)
	if _blend > 0.0:
		var k := smoothstep(0.0, 1.0, _blend)
		for i in _pose.size():
			_pose[i] = _pose[i].lerp(_from[i], k)
	_hang()
	queue_redraw()


func _near(p: Vector3, way: Vector2) -> float:
	return M.DEEP * (p.x * way.x + p.y * way.y)


func _hang() -> void:
	for l: Array in _layers:
		l.clear()
	_lines.clear()
	_string.clear()
	var way: Vector2 = M.FACINGS[facing]
	var view: String = VIEW[facing]
	var mirror := facing.ends_with("west")
	var pieces: Dictionary = _views[view]
	var size := look.size
	var at := PackedVector2Array()
	at.resize(M.WEAPON)
	for i in M.WEAPON:
		at[i] = M.seen(_pose[i], way) * size
	# neck and hips go by whole px, so that what is painted on him keeps its px while he breathes
	var up := at[M.NECK].round() - at[M.NECK]
	var low := at[M.PELVIS].round() - at[M.PELVIS]
	for i in range(M.NECK, M.HIP_R):
		at[i] += up
	at[M.PELVIS] += low
	at[M.HIP_R] += low
	at[M.HIP_L] += low
	_at = at
	var far: String = FAR.get(facing, "")
	var middle := _near((_pose[M.PELVIS] + _pose[M.NECK]) / 2.0, way)
	var cloth: Array = _book.looks[look.row]["cloth"]
	for s: String in LIMBS:
		var l: Array = LIMBS[s]
		var n: Array = NAMES["l" if s == "r" else "r"] if mirror else NAMES[s]
		var light := 1.0 if s != far else (0.68 if view == "east" else 0.86)
		if not _book.robe:
			var ahead := _near(_pose[l[4]] + _pose[l[5]], way) >= _near(_pose[LIMBS["l" if s == "r" else "r"][4]] + _pose[LIMBS["l" if s == "r" else "r"][5]], way)
			var leg := 3 if ahead else 2
			_put(leg, pieces, n[4], mirror, at[l[5]], Vector2(0, 1.5).rotated(-deg_to_rad(_pose[M.MORE].x if s == "r" else _pose[M.MORE].y) * 10.0 * way.x * 0.9), light)
			_put(leg, pieces, n[3], mirror, at[l[4]], at[l[5]] - at[l[4]], light)
			_put(leg, pieces, n[2], mirror, at[l[3]], at[l[4]] - at[l[3]], light)
			_lines.append([at[l[3]], at[l[4]], at[l[5]], float(_book.thick[2]) * 1.25 * size, Color(cloth[1], 1.0) * Color(light, light, light)])
		var arm := _near((_pose[l[1]] + _pose[l[2]]) / 2.0, way) - middle
		var before := arm > -0.4 if s != far else arm > 1.6
		if view == "east" and s != far:
			before = true
		var layer := 6 if before else 1
		if before and at[l[2]].y < at[l[0]].y - 2.0: # a raised arm goes before the head
			layer = 9
		_put(layer, pieces, n[0], mirror, at[l[0]], at[l[1]] - at[l[0]], light)
		_put(layer, pieces, n[1], mirror, at[l[1]], at[l[2]] - at[l[1]], light)
		if layer != 1:
			_lines.append([at[l[0]], at[l[1]], at[l[1]], float(_book.thick[0]) * 1.2 * size, Color(cloth[0], 1.0) * Color(light, light, light)])
	_put(4, pieces, "torso", mirror, at[M.NECK], at[M.PELVIS] - at[M.NECK], 1.0)
	var knees := (at[M.KNEE_R] + at[M.KNEE_L]) / 2.0 - at[M.PELVIS]
	if _book.robe:
		var hem := (at[M.FOOT_R] + at[M.FOOT_L]) / 2.0 - at[M.PELVIS]
		_put(3, pieces, "skirt", mirror, at[M.PELVIS], Vector2(hem.x * 0.7, maxf(hem.y, 1.0)), 1.0)
	else:
		_put(4, pieces, "skirt", mirror, at[M.PELVIS], Vector2(knees.x * (0.5 if not _book.whole_head else 0.32), 4.0 + absf(knees.y) * 0.12), 1.0)
	_held(way, view, mirror, at, middle, size)
	_seat(pieces, mirror, at)


## One piece: from `a` along `line`, a little shorter or longer to fit the bone.
func _put(layer: int, pieces: Dictionary, piece: String, mirror: bool, a: Vector2, line: Vector2, light: float) -> void:
	var cut: Array = pieces.get(piece, [])
	if cut.is_empty():
		if piece[-1] != "l": # (from the side only one of each is painted)
			return
		cut = pieces.get(piece.left(-1) + "r", [])
		if cut.is_empty():
			return
	var bone: Vector2 = cut[2]
	var along := look.size
	if piece[0] != "b" and piece not in ["skirt", "head"] or _book.robe and piece == "skirt":
		along = clampf(line.length() * F / maxf(bone.length(), 0.1), look.size * 0.45, look.size * 1.25)
	if line.length() < 1.0:
		line = line + Vector2(0, 1.0)
	var side := -1.0 if mirror else 1.0
	bone.x *= side
	_layers[layer].append([_book.sheet, cut[0], Transform2D(line.angle(), a * F) * Transform2D().scaled(Vector2(along, look.size))
		* Transform2D(-bone.angle(), Vector2.ZERO) * Transform2D().scaled(Vector2(side, 1.0)) * Transform2D(0.0, -(cut[1] as Vector2)), light])


## The head is in the world's px: it goes by whole ones, and when he lies it lies too, a quarter round.
func _seat(pieces: Dictionary, mirror: bool, at: PackedVector2Array) -> void:
	var cut: Array = pieces.get("head", [])
	if cut.is_empty():
		return
	if _book.whole_head:
		var neck := at[M.NECK]
		var line := at[M.HEAD] - neck
		_put(7, pieces, "head", mirror, neck + line * 0.6, Vector2(line.x * 0.8 + 0.01, minf(line.y, 0.0) - 12.0), 1.0)
		return
	var spine := at[M.NECK] - at[M.PELVIS]
	var over := 0.0
	if absf(spine.angle_to(Vector2.UP)) > deg_to_rad(58.0):
		over = signf(spine.x) * PI / 2.0
	var to := at[M.HEAD].round()
	var side := -1.0 if mirror else 1.0
	_layers[7].append([_book.sheet, cut[0], Transform2D(over, to * F) * Transform2D().scaled(Vector2(side, 1.0)) * Transform2D(0.0, -(cut[1] as Vector2)), 1.0])


## What he holds. It is painted standing up: it turns to where its end points, shorter the more it points at us.
func _held(way: Vector2, view: String, mirror: bool, at: PackedVector2Array, middle: float, size: float) -> void:
	var sort: Array = M.arms(look.sort)
	var bow := look.sort in ["archer", "old_bow"]
	var by := M.HAND_L if bow else M.HAND_R
	hand = at[by]
	var points := M.seen(_pose[M.WEAPON], way) / 10.0
	tip = hand + points * float(look.long) * size
	if not sort.is_empty():
		var cut: Array = sort[look.arm]
		var side := -1.0 if way.x < -0.1 or (absf(way.x) <= 0.1 and points.x < 0.0) else 1.0
		var wide := size
		if bow: # its belly is toward what he aims at
			wide *= maxf(absf(way.x), 0.45)
		var turn := points.angle() + PI / 2.0 if points.length() > 0.05 else 0.0
		var t := Transform2D(turn, hand * F) * Transform2D().scaled(Vector2(wide * side, size * clampf(points.length(), 0.42, 1.0))) * Transform2D(0.0, -(cut[1] as Vector2))
		var ahead := _near(_pose[by] + _pose[M.WEAPON] * 0.4, way) - middle
		var layer := 5 if ahead > -0.6 else 0
		if layer == 5 and minf(hand.y, tip.y) < at[M.NECK].y - 1.0:
			layer = 8
		if view == "east" and bow:
			layer = 5
		_layers[layer].append([M.arms_sheet(look.sort), cut[0], t, 1.0])
		var pull := _pose[M.MORE].z * 10.0
		if bow and pull > 0.04:
			_string = [hand + points * 10.0 * size, hand - points * 10.0 * size, at[M.HAND_R], hand + (hand - at[M.HAND_R]).normalized() * 5.0]
	if look.shield >= 0:
		var cut: Array = M.arms(look.shield_sort)[look.shield]
		var on := at[M.HAND_L]
		var ahead := _near(_pose[M.HAND_L], way) - middle
		var face := maxf(absf(way.y), 0.42) if view != "south_east" and view != "north_east" else 0.86
		_layers[6 if ahead > -0.4 else 0].append([M.arms_sheet(look.shield_sort), cut[0], Transform2D(0.0, on * F) * Transform2D().scaled(Vector2(size * face * (-1.0 if mirror else 1.0), size))
			* Transform2D(0.0, -(cut[1] as Vector2)), 1.0 if not view.begins_with("north") else 0.62])


func _draw() -> void:
	if look == null:
		return
	for i in LAYERS:
		if i == 2: # cloth and skin under the pieces, so that no gap shows at a joint
			for l: Array in _lines:
				draw_polyline(PackedVector2Array([l[0] * F, l[1] * F, l[2] * F]), l[4], float(l[3]) * F * 0.8)
		for p: Array in _layers[i]:
			draw_set_transform_matrix(p[2])
			var r: Rect2 = p[1]
			draw_texture_rect_region(p[0], Rect2(Vector2.ZERO, r.size), r, Color(p[3], p[3], p[3]))
		draw_set_transform_matrix(Transform2D.IDENTITY)
	if not _string.is_empty():
		draw_line(_string[0] * F, _string[2] * F, Color("c8bfa4"), 2.0)
		draw_line(_string[1] * F, _string[2] * F, Color("c8bfa4"), 2.0)
		draw_line(_string[2] * F, _string[3] * F, Color("9a7a4c"), 4.0)
		draw_circle(_string[3] * F, 3.5, Color("cfd6da"))
