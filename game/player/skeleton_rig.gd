class_name SkeletonRig
extends Node2D
## Follows the body sprite frame by frame and keeps attachment points on the character's joints:
## Head, Chest, Hips, HandR, HandL, FootR, FootL (Marker2D children). Held items sit on the hands
## (MainHand on the right hand, OffHand on the left), drawn behind the body when that hand is on
## the far side. Paperdoll layers (worn gear) are kept on the same animation frame as the body.
## Toggle the debug skeleton with F3 (debug_skeleton).

const FACING_SUFFIXES: Array[String] = [
	"south_east", "south_west", "north_east", "north_west", "south", "north", "east", "west",
]
## Marker -> joints it sits between.
const MARKERS := {
	&"Head": [&"eye_r", &"eye_l", &"ear_r", &"ear_l"],
	&"Chest": [&"neck", &"shoulder_r", &"shoulder_l"],
	&"Hips": [&"hip_r", &"hip_l"],
	&"HandR": [&"hand_r"], &"HandL": [&"hand_l"],
	&"FootR": [&"foot_r"], &"FootL": [&"foot_l"],
}

@export var data: SkeletonFrames
@export var body_path: NodePath = ^"../Sprite"
## Paperdoll layer sprites (AnimatedSprite2D) kept in step with the body.
@export var layer_paths: Array[NodePath] = []
@export var show_skeleton: bool = false:
	set(value):
		show_skeleton = value
		queue_redraw()

var facing: String = "south"
var current: PackedVector2Array = PackedVector2Array()

var _body: AnimatedSprite2D
var _layers: Array[AnimatedSprite2D] = []
var _index_cache: Dictionary = {}

@onready var main_hand: Sprite2D = $HandR/MainHand
@onready var off_hand: Sprite2D = $HandL/OffHand


func _ready() -> void:
	_body = get_node(body_path) as AnimatedSprite2D
	for p in layer_paths:
		_layers.append(get_node(p) as AnimatedSprite2D)
	_body.frame_changed.connect(refresh)
	_body.animation_changed.connect(refresh)
	refresh()


static func facing_of(animation: String) -> String:
	for s in FACING_SUFFIXES:
		if animation.ends_with("_" + s):
			return s
	return "south"


## Position of a joint on the current frame (local to the player).
func joint(joint_name: StringName) -> Vector2:
	var i := _index(joint_name)
	return current[i] if i >= 0 and i < current.size() else Vector2.ZERO


## True when that joint is on the far side of the body for the current facing.
func is_behind(joint_name: StringName) -> bool:
	var d: PackedInt32Array = data.depth.get(facing, PackedInt32Array()) if data else PackedInt32Array()
	var i := _index(joint_name)
	return i >= 0 and i < d.size() and d[i] <= -2


func refresh() -> void:
	if data == null or _body == null:
		return
	facing = facing_of(String(_body.animation))
	current = data.joints(_body.animation, _body.frame)
	if current.is_empty():
		return
	for marker_name: StringName in MARKERS:
		var m := get_node_or_null(NodePath(marker_name)) as Node2D
		if m == null:
			continue
		var sum := Vector2.ZERO
		var joints: Array = MARKERS[marker_name]
		for j: StringName in joints:
			sum += joint(j)
		m.position = (sum / joints.size()).round()
	_place_held(main_hand, &"hand_r")
	_place_held(off_hand, &"hand_l")
	for layer in _layers:
		if layer.visible and layer.sprite_frames and layer.sprite_frames.has_animation(_body.animation):
			if layer.animation != _body.animation:
				layer.animation = _body.animation
			layer.frame = _body.frame
	queue_redraw()


## Shows an item in a hand (null clears it).
func hold(sprite: Sprite2D, item: ItemData) -> void:
	sprite.texture = (item.held_texture if item.held_texture else item.icon) if item else null
	sprite.set_meta(&"grip", item.grip if item else Vector2.ZERO)
	sprite.set_meta(&"centered", item != null and item.kind == ItemData.Kind.WEAPON
		and item.slot == ItemData.Slot.SECONDARY)
	_place_held(sprite, &"hand_r" if sprite == main_hand else &"hand_l")


func _place_held(sprite: Sprite2D, hand: StringName) -> void:
	if sprite == null or sprite.texture == null:
		return
	var flip := facing.ends_with("west")
	var size := sprite.texture.get_size()
	var grip: Vector2 = sprite.get_meta(&"grip", Vector2.ZERO)
	sprite.centered = false
	sprite.flip_h = flip
	if sprite.get_meta(&"centered", false):
		sprite.offset = (-size / 2.0).round()
	else:
		sprite.offset = Vector2(-(size.x - grip.x) if flip else -grip.x, -grip.y)
	# The far hand's item goes behind the body, the near hand's in front.
	sprite.z_index = -1 if is_behind(hand) else 1


func _index(joint_name: StringName) -> int:
	if not _index_cache.has(joint_name):
		_index_cache[joint_name] = data.joint_index(joint_name) if data else -1
	return _index_cache[joint_name]


func _draw() -> void:
	if not show_skeleton or data == null or current.is_empty():
		return
	for b in data.bones:
		if b.x < current.size() and b.y < current.size():
			draw_line(current[b.x], current[b.y], Color(0.35, 0.85, 1.0, 0.9), 1.0)
	for i in current.size():
		var hand := i == _index(&"hand_r") or i == _index(&"hand_l")
		draw_rect(Rect2(current[i] - Vector2(1, 1), Vector2(2, 2)), Color(1, 0.3, 0.3) if hand else Color(1, 0.9, 0.35))
