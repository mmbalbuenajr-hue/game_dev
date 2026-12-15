class_name Player
extends CharacterBody2D
## Top-down player: 8-way movement with acceleration/friction and 8-direction animations.

## Animation suffixes, indexed by direction: 0 = east, then clockwise in 45° steps (Godot's +y is down).
const FACINGS: Array[StringName] = [
	&"east", &"south_east", &"south", &"south_west",
	&"west", &"north_west", &"north", &"north_east",
]

@export var max_speed: float = 90.0
@export var acceleration: float = 900.0
@export var friction: float = 1100.0

var facing: StringName = &"south"

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var camera: Camera2D = $Camera2D


func _physics_process(delta: float) -> void:
	var input := Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	var moving := input != Vector2.ZERO

	if moving:
		velocity = velocity.move_toward(input * max_speed, acceleration * delta)
		facing = facing_from(input)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, friction * delta)

	move_and_slide()
	_update_animation(moving)


func set_camera_limits(world_rect: Rect2) -> void:
	camera.limit_left = int(world_rect.position.x)
	camera.limit_top = int(world_rect.position.y)
	camera.limit_right = int(world_rect.end.x)
	camera.limit_bottom = int(world_rect.end.y)
	camera.reset_smoothing()


static func facing_from(dir: Vector2) -> StringName:
	var index := wrapi(roundi(dir.angle() / (PI / 4.0)), 0, 8)
	return FACINGS[index]


func _update_animation(moving: bool) -> void:
	var anim := StringName(("walk_" if moving else "idle_") + facing)
	if sprite.animation == anim:
		return
	# Keep the walk cycle in step when only the direction changes.
	var keep_phase := moving and String(sprite.animation).begins_with("walk_")
	var frame := sprite.frame
	var progress := sprite.frame_progress
	sprite.play(anim)
	if keep_phase:
		sprite.set_frame_and_progress(frame, progress)
