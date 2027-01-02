class_name SkeletonRig
extends Node2D
## Follows the body sprite frame by frame and keeps attachment points on the character's joints:
## Head, Chest, Hips, HandR, HandL, FootR, FootL (Marker2D children). Held items sit on the hands
## (MainHand on the right hand, OffHand on the left), drawn behind the body when that hand is on
## the far side: then a copy of it is shown in the player's BehindBody node, which is drawn before the
## body (a negative z_index would sink it under the ground tiles). Paperdoll layers (worn gear) are
## kept on the same animation frame as the body.
## On tool-use animations (SkeletonFrames.held) the main-hand item swings with the hands: it is
## turned to the frame's angle, shortened when it points toward or away from the camera, and drawn
## behind the body when it is on the far side. Between uses a work tool hangs head-down at his side
## (CARRY_ANGLES), so a big blade doesn't cover his face.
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

## Screen angle (degrees, 90 = straight down) a work tool hangs at when not in use, per facing:
## head down, tipped a little toward where he faces.
const CARRY_ANGLES := {
	"east": 72.0, "south_east": 80.0, "south": 90.0, "south_west": 100.0,
	"west": 108.0, "north_west": 100.0, "north": 90.0, "north_east": 80.0,
}
## Screen angle (degrees) a held weapon points at, per facing: up and outward, away from his head
## (facing the camera his right hand is on the left of the screen, so the club leans left).
const WEAPON_ANGLES := {
	"south": -120.0, "south_east": -115.0, "south_west": -120.0, "west": -150.0,
	"east": -30.0, "north_east": -60.0, "north": -60.0, "north_west": -70.0,
}
## Which way a tool points that he only carries (x to his right, y ahead, z up): a long one level at his side, its head before him; a sickle down.
const TRAIL := Vector3(0.12, 0.95, -0.28)
const SHORT_TOOL := Vector3(0.1, 0.45, -0.88)
## How long a carried tool looks (fraction of its full length).
const CARRY_LENGTH := 0.8
## Put-away weapons (out of combat stance). The sword hangs in its scabbard at the left hip, pointing
## down and back: screen angle of its tip and how long it looks (foreshortened when it points toward
## or away from the camera), per facing.
const SHEATH_ANGLES := {
	"south": [80.0, 0.55], "south_east": [96.0, 0.6], "east": [104.0, 0.68], "north_east": [100.0, 0.6],
	"north": [100.0, 0.55], "north_west": [80.0, 0.6], "west": [76.0, 0.68], "south_west": [84.0, 0.6],
}
## Where the scabbard's grip sits, from the left hip joint (px), per facing: at the belt, the hilt
## sticking up past it.
const SHEATH_OFFSETS := {
	"south": Vector2(3, -2), "south_east": Vector2(0, -2), "east": Vector2(-1, -2), "north_east": Vector2(-1, -2),
	"north": Vector2(0, -2), "north_west": Vector2(1, -2), "west": Vector2(1, -2), "south_west": Vector2(0, -2),
}
## The shield on his back: offset from the chest marker (px) and how wide it looks (edge-on from the
## side), per facing.
const BACK_SHIELD := {
	"south": [Vector2(0, -1), 1.0], "south_east": [Vector2(-2, -1), 0.7], "east": [Vector2(-4, 0), 0.45],
	"north_east": [Vector2(-2, 0), 0.75], "north": [Vector2(0, 0), 1.0], "north_west": [Vector2(2, 0), 0.75],
	"west": [Vector2(4, 0), 0.45], "south_west": [Vector2(2, -1), 0.7],
}
## A big weapon on his back, hilt up behind his right shoulder: screen angle of its point, how long it looks, and where its middle hangs from his neck (px), per facing.
const BACK_WEAPON := {
	"south": [122.0, 1.0, Vector2(0, 2)], "south_east": [112.0, 0.95, Vector2(-3, 3)], "east": [98.0, 0.95, Vector2(-5, 3)], "north_east": [76.0, 0.95, Vector2(-3, 3)],
	"north": [58.0, 1.0, Vector2(0, 3)], "north_west": [104.0, 0.95, Vector2(3, 3)], "west": [82.0, 0.95, Vector2(5, 3)], "south_west": [68.0, 0.95, Vector2(3, 3)],
}
## Facings in which the off-hand item (the shield) is drawn behind the body.
const OFF_HAND_BEHIND: Array[StringName] = [&"north", &"north_east", &"north_west", &"east"]
## Px the off-hand shield is moved, per facing, so his face shows past it.
const OFF_HAND_NUDGE := {&"south": Vector2(4, 0), &"south_east": Vector2(4, 0), &"south_west": Vector2(3, 0)}
## How far a bucket tips when pouring (degrees).
const POUR_ANGLE := 70.0

## 0..1: how far the main-hand item is tipped (pour_once() animates it).
var pour: float = 0.0:
	set(value):
		pour = value
		if main_hand:
			_place_held(main_hand, &"hand_r")
			_place_light()

## Somebody else says where the main-hand tool points (FieldHand): Vector3(angle on the screen, 1 behind him, length).
var posed: bool = false
var pose: Vector3 = Vector3.ZERO

@export var data: SkeletonFrames
@export var body_path: NodePath = ^"../Sprite"
## Drawn before the body: held items on the far side go here.
@export var behind_path: NodePath = ^"../BehindBody"
## Paperdoll layer sprites (AnimatedSprite2D) kept in step with the body.
@export var layer_paths: Array[NodePath] = []
@export var show_skeleton: bool = false:
	set(value):
		show_skeleton = value
		queue_redraw()

## The smooth skeleton of a suit made of pieces (CharacterRig), or null: his joints come from there, every drawn frame.
var source: CharacterRig
var facing: String = "south"
var current: PackedVector2Array = PackedVector2Array()

var _body: AnimatedSprite2D
var _layers: Array[AnimatedSprite2D] = []
var _index_cache: Dictionary = {}
var _behind_copies: Dictionary = {} # held Sprite2D -> its copy behind the body
var _held_light: HeldLight ## flame + glow of a carried light (the torch) in the main hand
var _light_item: ItemData

@onready var main_hand: Sprite2D = $HandR/MainHand
@onready var off_hand: Sprite2D = $HandL/OffHand
## Put-away weapons, made in _ready: the sword in its scabbard at the hip, the shield on the back.
var sheath: Sprite2D
var back_shield: Sprite2D
var _stowed_parent: Node2D


func _ready() -> void:
	_body = get_node(body_path) as AnimatedSprite2D
	for p in layer_paths:
		_layers.append(get_node(p) as AnimatedSprite2D)
	# Put-away weapons hang off the rig itself (at its origin), so their behind-copies line up the same
	# way as the hands' items.
	_stowed_parent = Node2D.new()
	_stowed_parent.name = "Stowed"
	add_child(_stowed_parent)
	move_child(_stowed_parent, 0) # under the held items when both are in front
	sheath = Sprite2D.new()
	sheath.name = "Sheath"
	back_shield = Sprite2D.new()
	back_shield.name = "BackShield"
	for s: Sprite2D in [sheath, back_shield]:
		s.centered = false
		s.visible = false
		_stowed_parent.add_child(s)
	var behind := get_node_or_null(behind_path) as Node2D
	if behind:
		for held: Sprite2D in [main_hand, off_hand, sheath, back_shield]:
			var copy := Sprite2D.new()
			copy.name = String(held.name) + "Behind"
			copy.visible = false
			behind.add_child(copy)
			_behind_copies[held] = copy
	_body.frame_changed.connect(refresh)
	_body.animation_changed.connect(refresh)
	refresh()


static func facing_of(animation: String) -> String:
	for s in FACING_SUFFIXES:
		if animation.ends_with("_" + s):
			return s
	return "south"


## A clip's name without the facing.
static func trunk_of(animation: String) -> String:
	return animation.trim_suffix("_" + facing_of(animation))


## Position of a joint on the current frame (local to the player).
func joint(joint_name: StringName) -> Vector2:
	var i := _index(joint_name)
	return current[i] if i >= 0 and i < current.size() else Vector2.ZERO


## Tips the main-hand item forward and back (the bucket pouring).
func pour_once() -> void:
	var tween := create_tween()
	tween.tween_property(self, ^"pour", 1.0, 0.12)
	tween.tween_interval(0.18)
	tween.tween_property(self, ^"pour", 0.0, 0.15)


## True when a held item is currently drawn behind the body.
func is_held_behind(sprite: Sprite2D) -> bool:
	var copy: Sprite2D = _behind_copies.get(sprite)
	return copy != null and copy.visible


## True when that joint is on the far side of the body for the current facing.
func is_behind(joint_name: StringName) -> bool:
	var d: PackedInt32Array = data.depth.get(facing, PackedInt32Array()) if data else PackedInt32Array()
	var i := _index(joint_name)
	return i >= 0 and i < d.size() and d[i] <= -2


func refresh() -> void:
	if data == null or _body == null or not is_visible_in_tree():
		return
	facing = facing_of(String(source.shown if source and source.shown != &"" else _body.animation))
	current = source.joints if source else data.joints(_body.animation, _body.frame)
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
		var at := sum / joints.size()
		if source: # by thirds of a px, and only once it is clearly nearer to the next one: a hand that stands on the edge between two would shake
			m.position = Vector2(m.position.x if absf(at.x - m.position.x) < 0.26 else snappedf(at.x, 1.0 / 3.0), m.position.y if absf(at.y - m.position.y) < 0.26 else snappedf(at.y, 1.0 / 3.0))
		else:
			m.position = at.round()
	_place_held(main_hand, &"hand_r")
	_place_light()
	_place_held(off_hand, &"hand_l")
	_place_stowed()
	for layer in _layers:
		if layer.visible and layer.sprite_frames and layer.sprite_frames.has_animation(_body.animation):
			if layer.animation != _body.animation:
				layer.animation = _body.animation
			layer.frame = _body.frame
	queue_redraw()


## Shows an item in a hand (null clears it).
func hold(sprite: Sprite2D, item: ItemData) -> void:
	sprite.set_meta(&"item", item)
	if _string and sprite == off_hand and (item == null or not item.bow):
		_string.visible = false
		_string_behind.visible = false
	WeaponAura.dress(sprite, _behind_copies.get(sprite) as Sprite2D, item)
	sprite.texture = (item.held_texture if item.held_texture else item.icon) if item else null
	sprite.set_meta(&"grip", item.grip if item else Vector2.ZERO)
	sprite.set_meta(&"centered", item != null and item.kind == ItemData.Kind.WEAPON
		and item.slot == ItemData.Slot.SECONDARY)
	sprite.set_meta(&"carry_down", item != null and item.is_swung())
	sprite.set_meta(&"weapon_rest", item != null and item.rests_raised())
	sprite.set_meta(&"upright", item != null and item.held_upright)
	_place_held(sprite, &"hand_r" if sprite == main_hand else &"hand_l")
	if sprite == main_hand:
		if source:
			source.grip = &"" if item == null else &"raise" if item.gives_light() else &"trail" if item.is_swung() else &""
		_set_light(item)


## What that hand holds (null: nothing).
func item_in(sprite: Sprite2D) -> ItemData:
	return sprite.get_meta(&"item") as ItemData if sprite.has_meta(&"item") else null


## Shows the put-away weapons: `sword` in its scabbard at the hip, `shield` on the back (null hides
## either).
func stow(sword: ItemData, shield: ItemData) -> void:
	sheath.texture = null
	back_shield.texture = null
	if sword:
		sheath.texture = sword.stowed_texture if sword.stowed_texture else \
			(sword.held_texture if sword.held_texture else sword.icon)
		sheath.set_meta(&"grip", sword.grip)
		sheath.set_meta(&"back", sword.stow == &"back")
		if sword.bow:
			sheath.set_meta(&"grip", sheath.texture.get_size() * Vector2(0.3, 0.7))
	if shield:
		back_shield.texture = shield.held_texture if shield.held_texture else shield.icon
	_place_stowed()


func _place_stowed() -> void:
	if sheath == null or current.is_empty():
		return
	var flip := facing.ends_with("west")
	if sheath.texture:
		var size := sheath.texture.get_size()
		var grip: Vector2 = sheath.get_meta(&"grip", Vector2(3, 12))
		sheath.flip_h = flip
		sheath.offset = Vector2(-(size.x - grip.x) if flip else -grip.x, -grip.y)
		if sheath.get_meta(&"back", false):
			var how: Array = BACK_WEAPON[facing]
			var neck := source.neck().round() if source else (get_node(^"Chest") as Node2D).position
			var way := Vector2.from_angle(deg_to_rad(how[0]))
			var long := Vector2(size.x - grip.x, grip.y).length()
			sheath.transform = Transform2D(0.0, (neck + (how[2] as Vector2) - way * long * 0.36).round()) * swing_transform(how[0], how[1], flip)
			_set_behind(sheath, not facing.begins_with("north"))
		else:
			_place_at_hip(flip)
	else:
		_set_behind(sheath, false)
		sheath.visible = false
	_place_back_shield()


func _place_at_hip(flip: bool) -> void:
	var a: Array = SHEATH_ANGLES.get(facing, [90.0, 0.8])
	sheath.transform = Transform2D(0.0, ((source.hip(facing) if source else joint(&"hip_l")) + SHEATH_OFFSETS.get(facing, Vector2.ZERO)).round()) \
		* swing_transform(float(a[0]), float(a[1]), flip)
	# The left hip is on the far side facing east (and north-east, south-east): behind the body.
	_set_behind(sheath, is_behind(&"hip_l") or facing in ["east", "north_east", "south_east"])


func _place_back_shield() -> void:
	if back_shield.texture:
		var size := back_shield.texture.get_size()
		var b: Array = BACK_SHIELD.get(facing, [Vector2.ZERO, 1.0])
		var chest := source.neck().round() if source else (get_node(^"Chest") as Node2D).position # (as his torso goes: by whole px, or it shakes on his back)
		back_shield.flip_h = false
		back_shield.offset = (-size / 2.0).round()
		back_shield.transform = Transform2D(Vector2(float(b[1]), 0), Vector2(0, 1), chest + (b[0] as Vector2))
		# Seen from behind it is in front of him; from the front and the sides it is behind him.
		_set_behind(back_shield, not facing.begins_with("north"))
	else:
		_set_behind(back_shield, false)
		back_shield.visible = false


## A light-giving item (the torch) in the main hand gets a HeldLight at its flame; anything else
## removes it.
func _set_light(item: ItemData) -> void:
	var wanted := item if item and item.gives_light() else null
	if wanted == _light_item and (_held_light != null) == (wanted != null):
		_place_light()
		return
	if _held_light:
		_held_light.queue_free()
		_held_light = null
	_light_item = wanted
	if wanted:
		_held_light = HeldLight.make(wanted)
		add_child(_held_light) # after the hands: drawn in front of the body
		_place_light()


## Keeps the flame on the held item's light_point as the hand moves and turns.
func held_light() -> HeldLight:
	return _held_light


func _place_light() -> void:
	if _held_light == null or main_hand == null or main_hand.texture == null:
		return
	var p := _light_item.light_point
	if main_hand.flip_h:
		p.x = main_hand.texture.get_width() - 1 - p.x
	var local := main_hand.offset + p + Vector2(0.5, 0.5)
	_held_light.position = (main_hand.get_parent() as Node2D).position + main_hand.transform * local


func _place_held(sprite: Sprite2D, hand: StringName) -> void:
	if sprite == null:
		return
	var item := item_in(sprite)
	if item and item.held_side and sprite == off_hand:
		sprite.texture = item.held_back if facing.begins_with("north") else item.held_side if facing in ["east", "west"] else item.held_texture
	if sprite.texture == null:
		_set_behind(sprite, false)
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
	if sprite == main_hand and posed:
		sprite.transform = swing_transform(pose.x, pose.z, flip, sprite.get_meta(&"upright", false))
		_set_behind(sprite, pose.y > 0.5)
		return
	if item and item.on_fists and source:
		var how := source.fist(facing, sprite == off_hand)
		sprite.transform = swing_transform(how.x, how.z, flip)
		_set_behind(sprite, how.y > 0.5)
		return
	if item and item.bow and source and source.has_way():
		_place_bow(sprite, grip)
		return
	if source and source.has_way() and item and item.kind == ItemData.Kind.WEAPON and not sprite.get_meta(&"centered", false):
		var how := source.wielded(facing, sprite == off_hand, Vector2(size.x - grip.x, grip.y).length())
		sprite.transform = swing_transform(how.x, how.z, flip)
		_set_behind(sprite, how.y > 0.5)
		return
	if sprite == main_hand and data and data.has_held_pose(_body.animation):
		var held := source.held(data, source.shown if data.has_held_pose(source.shown) else _body.animation) if source else data.held_pose(_body.animation, _body.frame)
		sprite.transform = swing_transform(held.x, held.z, flip, sprite.get_meta(&"upright", false))
		_set_behind(sprite, held.y > 0.5)
		return
	if sprite.get_meta(&"carry_down", false) and source:
		var short := size.x < 12.0
		var how := source.points(facing, SHORT_TOOL if short else TRAIL)
		if not short: # held in the middle (on his far side nearer its end: its head shows before him; seen from before or behind the rest of the shaft is hidden by him)
			var up := roundf((size.x - grip.x) * (0.26 if how.y > 0.5 else 0.2 if facing in ["south", "north"] else 0.34 if facing.contains("_") else 0.42))
			sprite.offset += Vector2(up if flip else -up, up)
		sprite.transform = swing_transform(how.x, how.z, flip)
		_set_behind(sprite, how.y > 0.5)
		return
	if sprite.get_meta(&"carry_down", false):
		sprite.transform = swing_transform(CARRY_ANGLES.get(facing, 90.0), CARRY_LENGTH, flip)
	elif sprite.get_meta(&"weapon_rest", false):
		sprite.transform = swing_transform(WEAPON_ANGLES.get(facing, -60.0), 1.0, flip, sprite.get_meta(&"upright", false))
	elif sprite == main_hand and pour > 0.0:
		# Tipping a carried item (the bucket) forward, about the hand.
		var away := facing.ends_with("west") or facing == &"north"
		sprite.transform = Transform2D(deg_to_rad(POUR_ANGLE) * pour * (-1.0 if away else 1.0), Vector2.ZERO)
	else:
		sprite.transform = Transform2D.IDENTITY
	if hand == &"hand_l":
		# The off hand's shield is held out in front of his chest: it shows whenever he faces the camera
		# (south, south-east, south-west, and west, where that arm is the near one), and is behind him
		# only when he faces away (north-ish) or side-on east (that arm on the far side).
		# With the shield raised (block clips) it is out in front of him, so side-on east shows it too.
		# Raised (block clips) or driven out in a shield attack, it is out in front of him.
		var anim_name := String(_body.animation)
		var raised := anim_name.begins_with("block") or anim_name.begins_with("shield_")
		# Facing the camera the shield sits off to his left (screen right) so it doesn't hide his face.
		sprite.transform.origin += OFF_HAND_NUDGE.get(facing, Vector2.ZERO) * (1.0 - source.reached() if (anim_name.begins_with("shield_sweep") or anim_name.begins_with("shield_whirl")) and source else 1.0)
		if (anim_name.begins_with("shield_sweep") or anim_name.begins_with("shield_whirl")) and source:
			_turn_shield(sprite, item, size)
			return
		_set_behind(sprite, facing in OFF_HAND_BEHIND and not (raised and facing == &"east"))
		return
	# The far hand's item goes behind the body, the near hand's in front; turned away to the left the sword is before him too (Manny: it must be seen).
	_set_behind(sprite, is_behind(hand) and facing != "north_west")


var _string: BowString
var _string_behind: BowString


## The bow stands upright before him, or is seen from its edge; string and arrow are drawn (BowString).
func _place_bow(sprite: Sprite2D, grip: Vector2) -> void:
	var how := source.bow_way(facing)
	sprite.flip_h = false
	sprite.offset = -grip
	sprite.transform = Transform2D(how[0], how[1], Vector2.ZERO)
	_set_behind(sprite, how[2])
	if _string == null:
		_string = BowString.new()
		add_child(_string)
		_string_behind = BowString.new()
		(get_node(behind_path) as Node2D).add_child(_string_behind)
	var item := item_in(sprite)
	var at := (sprite.get_parent() as Node2D).position
	var ends := [at + sprite.transform * (Vector2(item.string_at.x, item.string_at.y) - grip), at + sprite.transform * (Vector2(item.string_at.z, item.string_at.w) - grip)]
	for s: BowString in [_string, _string_behind]:
		s.show_it((s == _string_behind) == bool(how[2]), ends[0], ends[1], (get_node(^"HandR") as Node2D).position, float(how[3]), at, item)
	_string_behind.position = position - (get_node(behind_path) as Node2D).position


## The Shield Sweep: the shield goes round him, so it shows its face, its edge or its back by where the arm points, and passes before and behind him.
func _turn_shield(sprite: Sprite2D, item: ItemData, size: Vector2) -> void:
	var way := source.reaching()
	var edge := absf(way.x)
	var thin := 1.0
	if item and item.held_side:
		sprite.texture = item.held_side if edge > 0.72 else item.held_back if way.y < 0.0 else item.held_texture
		sprite.flip_h = way.x < 0.0
	else:
		thin = lerpf(1.0, 0.5, smoothstep(0.45, 1.0, edge))
	sprite.offset = (-size / 2.0).round() if sprite.get_meta(&"centered", false) else sprite.offset
	sprite.transform = Transform2D(Vector2(thin, 0), Vector2(0, 1), sprite.transform.origin + way * Vector2(3.5, 2.5) * source.reached())
	_set_behind(sprite, way.y < -0.2)


## Shows a held item in front of the body (the sprite itself, drawn after the body) or behind it
## (its copy in BehindBody, drawn before the body).
func _set_behind(sprite: Sprite2D, behind: bool) -> void:
	var copy: Sprite2D = _behind_copies.get(sprite)
	if copy == null:
		sprite.visible = true
		return
	behind = behind and sprite.texture != null
	sprite.visible = not behind
	copy.visible = behind
	if behind:
		copy.texture = sprite.texture
		copy.centered = sprite.centered
		copy.flip_h = sprite.flip_h
		copy.offset = sprite.offset
		copy.transform = Transform2D(0.0, position - (copy.get_parent() as Node2D).position + (sprite.get_parent() as Node2D).position) * sprite.transform


## Turns a held item (handle drawn diagonally up-right from the grip, the icons' layout; up-left when
## flipped; straight up when upright, like the torch) to point at angle_deg, squashed to `length`
## along the handle.
static func swing_transform(angle_deg: float, length: float, flip: bool, upright: bool = false) -> Transform2D:
	var handle := Vector2(-1, -1).normalized() if flip else Vector2(1, -1).normalized()
	if upright:
		handle = Vector2.UP
	var squash := Transform2D(Vector2(1, 0) + (length - 1.0) * handle.x * handle,
		Vector2(0, 1) + (length - 1.0) * handle.y * handle, Vector2.ZERO)
	return Transform2D(deg_to_rad(angle_deg) - handle.angle(), Vector2.ZERO) * squash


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
