extends Area2D
## Makes a plant react to the player: grass, bushes and ferns bend away while the player walks
## through and spring back; trees (solid) shudder when the player bumps their trunk.
## Works by skewing the sibling "Sprite" around its base (the scene origin), so the base stays
## planted while the top moves. Sleeps (no processing) while at rest.

## Lean (skew, radians) while the player stands in the plant. 0 for trees: they only shudder.
@export var bend: float = 0.3
## Kick given on contact, as skew speed (radians/second).
@export var kick: float = 2.5
@export var stiffness: float = 90.0
@export var damping: float = 9.0
## Optional one-shot particles (falling leaves) to play on contact.
@export var burst_path: NodePath

var _skew: float = 0.0
var _vel: float = 0.0
var _bodies: Array[Node2D] = []

@onready var _sprite: Node2D = get_parent().get_node("Sprite")


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	set_physics_process(false)


func _on_body_entered(body: Node2D) -> void:
	_bodies.append(body)
	var away := signf(global_position.x - body.global_position.x)
	if away == 0.0:
		away = 1.0 if randf() < 0.5 else -1.0
	_vel += away * kick
	if not burst_path.is_empty():
		var burst := get_node_or_null(burst_path) as CPUParticles2D
		if burst:
			burst.restart()
	set_physics_process(true)


func _on_body_exited(body: Node2D) -> void:
	_bodies.erase(body)


func _physics_process(delta: float) -> void:
	var target := 0.0
	for b in _bodies:
		if is_instance_valid(b):
			target += signf(global_position.x - b.global_position.x) * bend
	target = clampf(target, -bend, bend)
	_vel += (-(_skew - target) * stiffness - _vel * damping) * delta
	_skew += _vel * delta
	_sprite.skew = _skew
	if _bodies.is_empty() and absf(_skew) < 0.002 and absf(_vel) < 0.01:
		_skew = 0.0
		_vel = 0.0
		_sprite.skew = 0.0
		set_physics_process(false)
