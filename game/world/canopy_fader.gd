class_name CanopyFader
extends Area2D
## Fades a tall object (tree canopy, tent) see-through while the player is behind it,
## so the player is never lost under the foliage; and while a monster is (SeeThrough asks: show_through).

@export var faded_alpha: float = 0.26
const FOR_OTHERS := 0.42 ## for a monster it need not go so thin: its outline shows
@export var fade_time: float = 0.2

var _bodies: Array[Node2D] = []
var _tween: Tween
var _faded: bool = false
var _asked: float = 0.0 # s it stays thin for somebody else

@onready var _sprite: CanvasItem = get_parent().get_node("Sprite")


func _ready() -> void:
	visible = false # (nothing of it is to be painted)
	body_entered.connect(func(b: Node2D) -> void: _bodies.append(b); set_physics_process(true))
	body_exited.connect(func(b: Node2D) -> void: _bodies.erase(b))
	collision_layer = SeeThrough.CANOPY
	set_physics_process(false)


func show_through(seconds: float) -> void:
	_asked = maxf(_asked, seconds)
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	_asked = maxf(_asked - delta, 0.0)
	var behind := _asked > 0.0
	for b in _bodies:
		if is_instance_valid(b) and b.global_position.y < global_position.y:
			behind = true
	if behind != _faded:
		_faded = behind
		if _tween:
			_tween.kill()
		_tween = create_tween()
		_tween.tween_property(_sprite, "self_modulate:a", (faded_alpha if not _bodies.is_empty() else FOR_OTHERS) if behind else 1.0, fade_time)
	if _bodies.is_empty() and not _faded and _asked <= 0.0:
		set_physics_process(false)
