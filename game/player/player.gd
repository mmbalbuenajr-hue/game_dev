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
## Seconds of standing still before an idle fidget (random within this range).
@export var fidget_interval: Vector2 = Vector2(6.0, 12.0)
## Idle fidget animations; each needs "<name>_<facing>" in the SpriteFrames.
@export var fidgets: Array[StringName] = [&"fidget_scratch"]

var facing: StringName = &"south"
var _idle_time: float = 0.0
var _next_fidget: float = 0.0
var _fidgeting: bool = false

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var camera: Camera2D = $Camera2D


func _ready() -> void:
	sprite.animation_finished.connect(_on_animation_finished)
	reset_idle_timer()


func _physics_process(delta: float) -> void:
	var input := Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	var moving := input != Vector2.ZERO

	if moving:
		velocity = velocity.move_toward(input * max_speed, acceleration * delta)
		facing = facing_from(input)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, friction * delta)

	move_and_slide()
	_update_animation(moving, delta)


func set_camera_limits(world_rect: Rect2) -> void:
	camera.limit_left = int(world_rect.position.x)
	camera.limit_top = int(world_rect.position.y)
	camera.limit_right = int(world_rect.end.x)
	camera.limit_bottom = int(world_rect.end.y)
	camera.reset_smoothing()


static func facing_from(dir: Vector2) -> StringName:
	var index := wrapi(roundi(dir.angle() / (PI / 4.0)), 0, 8)
	return FACINGS[index]


## Restart the countdown to the next idle fidget.
func reset_idle_timer() -> void:
	_idle_time = 0.0
	_next_fidget = randf_range(fidget_interval.x, fidget_interval.y)


func _update_animation(moving: bool, delta: float) -> void:
	if moving:
		_fidgeting = false
		reset_idle_timer()
	else:
		if _fidgeting:
			return # let the fidget finish; _on_animation_finished returns to idle
		_idle_time += delta
		if _idle_time >= _next_fidget and _start_fidget():
			return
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


func _start_fidget() -> bool:
	reset_idle_timer()
	if fidgets.is_empty():
		return false
	var anim := StringName("%s_%s" % [fidgets.pick_random(), facing])
	if not sprite.sprite_frames.has_animation(anim):
		return false
	_fidgeting = true
	sprite.play(anim)
	return true


func _on_animation_finished() -> void:
	if _fidgeting:
		_fidgeting = false
		sprite.play(StringName("idle_" + facing))
