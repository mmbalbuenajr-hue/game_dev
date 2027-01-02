class_name WeaponMoves
extends RefCounted
## The clips of the later weapon classes (docs/weapons.md "Movements"). They have no pictures: CharacterRig draws them out of the poses in moves.json. The sprite only
## has to know how long each frame lasts, and that is in data/player/weapon_clips.json (tools/make_moves.py); `teach` tells it, once.

const PATH := "res://data/player/weapon_clips.json"

static var _clips: Dictionary = {}
static var _fps: float = 14.0
static var _taught: Dictionary = {}


static func _all() -> Dictionary:
	if _clips.is_empty():
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		_fps = float(data["fps"])
		_clips = data["clips"]
	return _clips


static func knows(clip: String) -> bool:
	return _all().has(clip)


## [from frame, to frame, which way] if he turns once right round in it.
static func spin(clip: String) -> Array:
	return _all().get(clip, {}).get("spin", []) if _all().has(clip) else []


static func turns(clip: String) -> bool:
	return _all().has(clip) and _all()[clip].has("turns")


## Does he only stand and breathe in it?
static func stands(clip: String) -> bool:
	return _all().has(clip) and (clip.ends_with("_idle") or clip.ends_with("_hold"))


static func teach(frames: SpriteFrames) -> void:
	if _taught.has(frames):
		return
	_taught[frames] = true
	var blank := frames.get_frame_texture(&"combat_idle_south", 0)
	for clip: String in _all():
		var of: Dictionary = _clips[clip]
		for facing in Player.FACINGS:
			var anim := StringName("%s_%s" % [clip, facing])
			if frames.has_animation(anim):
				continue
			frames.add_animation(anim)
			frames.set_animation_speed(anim, _fps)
			frames.set_animation_loop(anim, of["loop"])
			for t: float in of["times"]:
				frames.add_frame(anim, blank, t)
