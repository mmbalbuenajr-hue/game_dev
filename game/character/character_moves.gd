class_name CharacterMoves
extends RefCounted
## The smooth skeleton (data/player/moves.json, tools/make_moves.py): every clip as 3D poses, read at any moment between two
## of them, and seen from any of his eight sides. docs/character.md

const PATH := "res://data/player/moves.json"
## Px of the world for one of his box: across, toward the camera (down the screen), up.
const ACROSS := 30.0
const DEEP := 12.0
const HIGH := 26.5
const FEET := Vector2(-0.5, -0.8) ## where the middle of his feet is on the picture
const FACINGS := {"south": Vector2(0, 1), "south_east": Vector2(0.7071, 0.7071), "east": Vector2(1, 0), "north_east": Vector2(0.7071, -0.7071),
	"north": Vector2(0, -1), "north_west": Vector2(-0.7071, -0.7071), "west": Vector2(-1, 0), "south_west": Vector2(-0.7071, 0.7071)}
enum { PELVIS, NECK, HEAD, SHOULDER_R, ELBOW_R, HAND_R, SHOULDER_L, ELBOW_L, HAND_L, HIP_R, KNEE_R, FOOT_R, TOE_R, HIP_L, KNEE_L, FOOT_L, TOE_L, COUNT }

static var _clips: Dictionary = {} # clip -> PackedVector3Array
static var _loops: Dictionary = {}
static var _ways: Dictionary = {} # clip -> where the weapons in his right and left hand point, two Vector3 a pose (the later weapon classes)
static var _steps: int = 4


static func _load() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	_steps = int(data["steps"])
	for clip: String in data["loops"]:
		_loops[clip] = true
	for clip: String in data["clips"]:
		var flat: Array = data["clips"][clip]
		var out := PackedVector3Array()
		out.resize(flat.size() / 3)
		for i in out.size():
			out[i] = Vector3(flat[i * 3], flat[i * 3 + 1], flat[i * 3 + 2]) / 10000.0
		_clips[clip] = out
	for clip: String in data.get("ways", {}):
		var flat: Array = data["ways"][clip]
		var out := PackedVector3Array()
		out.resize(flat.size() / 3)
		for i in out.size():
			out[i] = Vector3(flat[i * 3], flat[i * 3 + 1], flat[i * 3 + 2]) / 1000.0
		_ways[clip] = out


static func has(clip: String) -> bool:
	if _clips.is_empty():
		_load()
	return _clips.has(clip)


## How many frames the clip has (as the pictures count them).
static func length(clip: String) -> float:
	return float(_clips[clip].size()) / COUNT / _steps if has(clip) else 1.0


## His pose `at` frames into the clip (2.5 = halfway from the third to the fourth).
static func pose(clip: String, at: float) -> PackedVector3Array:
	if not has(clip):
		clip = "idle"
	var all: PackedVector3Array = _clips[clip]
	var n := all.size() / COUNT
	var t := at * _steps
	var i := int(floorf(t))
	var k := t - i
	var a := posmod(i, n) if _loops.has(clip) else clampi(i, 0, n - 1)
	var b := posmod(i + 1, n) if _loops.has(clip) else clampi(i + 1, 0, n - 1)
	var out := PackedVector3Array()
	out.resize(COUNT)
	for j in COUNT:
		out[j] = all[a * COUNT + j].lerp(all[b * COUNT + j], k)
	return out


static func has_way(clip: String) -> bool:
	return has(clip) and _ways.has(clip)


## Where the weapon in his hand points `at` frames into the clip (x to his right, y ahead, z up); `left`: the one in his left hand.
static func way(clip: String, at: float, left: bool = false) -> Vector3:
	if not has_way(clip):
		return Vector3.FORWARD
	var all: PackedVector3Array = _ways[clip]
	var n := all.size() / 2
	var t := at * _steps
	var i := int(floorf(t))
	var a := posmod(i, n) if _loops.has(clip) else clampi(i, 0, n - 1)
	var b := posmod(i + 1, n) if _loops.has(clip) else clampi(i + 1, 0, n - 1)
	return all[a * 2 + int(left)].lerp(all[b * 2 + int(left)], t - i).normalized()


## Where that is on the screen, from his feet, seen from `facing`.
static func seen(p: Vector3, facing: Vector2) -> Vector2:
	return FEET + Vector2(ACROSS * (p.y * facing.x - p.x * facing.y), DEEP * (p.x * facing.x + p.y * facing.y) - HIGH * p.z)


## How near the camera (px of the ground).
static func near(p: Vector3, facing: Vector2) -> float:
	return DEEP * (p.x * facing.x + p.y * facing.y)
