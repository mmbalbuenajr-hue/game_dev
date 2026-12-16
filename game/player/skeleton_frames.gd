class_name SkeletonFrames
extends Resource
## The character's skeleton for every animation frame: 18 joints (PixelLab's humanoid set),
## in pixels from the sprite origin (the feet). Built by tools/build_prototype_scenes.gd from
## data/player/peasant_skeleton.json (tools/make_skeleton.py).

## Joint names in order: nose, neck, shoulder_r, elbow_r, hand_r, shoulder_l, elbow_l, hand_l,
## hip_r, knee_r, foot_r, hip_l, knee_l, foot_l, eye_r, eye_l, ear_r, ear_l (r/l = the
## character's own right/left).
@export var names: PackedStringArray = PackedStringArray()
## Pairs of joint indices to draw as bones.
@export var bones: Array[Vector2i] = []
## Per facing ("south_east"...): each joint's depth, 0 = nearest the camera, negative = behind the body.
@export var depth: Dictionary = {}
## Per animation ("walk_east"...): one PackedVector2Array of joints per frame.
@export var frames: Dictionary = {}
## Tool-use animations ("tool_chop_east"...): the held tool per frame, a PackedVector3Array of
## (screen angle in degrees from the hand toward the tool's head, 0 = right / 90 = down,
## 1 when it is behind the body else 0, how long it looks: 1 = full length).
@export var held: Dictionary = {}


func joint_index(joint_name: StringName) -> int:
	return names.find(String(joint_name))


func joints(animation: StringName, frame: int) -> PackedVector2Array:
	var seq: Array = frames.get(String(animation), [])
	if seq.is_empty():
		return PackedVector2Array()
	return seq[clampi(frame, 0, seq.size() - 1)]


## The held tool's pose on a tool-use frame; has_held_pose() first.
func held_pose(animation: StringName, frame: int) -> Vector3:
	var seq: PackedVector3Array = held.get(String(animation), PackedVector3Array())
	return seq[clampi(frame, 0, seq.size() - 1)] if not seq.is_empty() else Vector3(0, 0, 1)


func has_held_pose(animation: StringName) -> bool:
	return held.has(String(animation))
