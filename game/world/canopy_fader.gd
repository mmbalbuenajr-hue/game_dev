extends Area2D
## Fades a tall object (tree canopy, tent) see-through while the player is behind it,
## so the player is never lost under the foliage.

@export var faded_alpha: float = 0.26
@export var fade_time: float = 0.2

var _bodies: Array[Node2D] = []
var _tween: Tween
var _faded: bool = false

@onready var _sprite: CanvasItem = get_parent().get_node("Sprite")


func _ready() -> void:
	body_entered.connect(func(b: Node2D) -> void: _bodies.append(b); set_physics_process(true))
	body_exited.connect(func(b: Node2D) -> void: _bodies.erase(b))
	set_physics_process(false)


func _physics_process(_delta: float) -> void:
	var behind := false
	for b in _bodies:
		if is_instance_valid(b) and b.global_position.y < global_position.y:
			behind = true
	if behind != _faded:
		_faded = behind
		if _tween:
			_tween.kill()
		_tween = create_tween()
		_tween.tween_property(_sprite, "self_modulate:a", faded_alpha if behind else 1.0, fade_time)
	if _bodies.is_empty() and not _faded:
		set_physics_process(false)
