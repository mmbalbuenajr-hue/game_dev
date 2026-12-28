extends RefCounted
## Puts one new clip of the knight into the game without the big build script: its sheets (paperdoll/<layer>_<clip>.png)
## into the SpriteFrames of the body and every layer, its hands and held angles into the skeleton. Used by the finishers'
## builders (tools/crushing_slash_builder.gd, tools/rising_rampart_builder.gd).

const ROWS := ["south", "south_east", "east", "north_east", "north", "north_west", "west", "south_west"]
const ART := "res://assets/art/characters/peasant/paperdoll/%s_%s.png"
const LAYERS := {"body": "res://game/player/peasant_frames.tres", "helmless": "res://data/player/paperdoll/helmless_frames.tres",
	"knight_chest": "res://data/player/paperdoll/knight_chest_frames.tres", "knight_legs": "res://data/player/paperdoll/knight_legs_frames.tres",
	"knight_helm": "res://data/player/paperdoll/knight_helm_frames.tres"}
const SKELETON := "res://data/player/peasant_skeleton"


## `timing`: how long each frame lasts (1 = one frame at `fps`).
static func put(clip: String, fps: float, timing: Array) -> void:
	for part: String in LAYERS:
		_clip(clip, LAYERS[part], load(ART % [part, clip]) as Texture2D, fps, timing)
	_skeleton(clip)


static func _clip(clip: String, path: String, sheet: Texture2D, fps: float, timing: Array) -> void:
	var frames := load(path) as SpriteFrames
	for row in ROWS.size():
		var anim := StringName("%s_%s" % [clip, ROWS[row]])
		if frames.has_animation(anim):
			frames.remove_animation(anim)
		frames.add_animation(anim)
		frames.set_animation_speed(anim, fps)
		frames.set_animation_loop(anim, false)
		for col in timing.size():
			var at := AtlasTexture.new()
			at.atlas = sheet
			at.region = Rect2(col * 48, row * 48, 48, 48)
			frames.add_frame(anim, at, float(timing[col]))
	save(frames, path)


static func _skeleton(clip: String) -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SKELETON + ".json"))
	var skel := load(SKELETON + ".tres") as SkeletonFrames
	for facing: String in ROWS:
		var seq: Array[PackedVector2Array] = []
		for f: Array in data["anims"][clip][facing]:
			var pts := PackedVector2Array()
			for p: Array in f:
				pts.append(Vector2(p[0], p[1]))
			seq.append(pts)
		skel.frames["%s_%s" % [clip, facing]] = seq
		var poses := PackedVector3Array()
		for h: Array in data["held"][clip][facing]:
			poses.append(Vector3(h[0], h[1], h[2]))
		skel.held["%s_%s" % [clip, facing]] = poses
	save(skel, SKELETON + ".tres")


static func save(r: Resource, path: String) -> void:
	var err := ResourceSaver.save(r, path)
	if err != OK:
		push_error("%s: %s" % [path, error_string(err)])
