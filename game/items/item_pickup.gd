class_name ItemPickup
extends Node2D
## An item lying on the ground (a monster's drop): its icon bobbing over a small shadow. It pops out
## in a little arc, then floats to the player when he comes near and goes into his inventory
## (it stays on the ground if the inventory is full). Group: pickup.

const MAGNET_RADIUS := 34.0
const COLLECT_RADIUS := 6.0
const MAGNET_SPEED := 150.0
const SETTLE_TIME := 0.45

@export var item: ItemData

var _age: float = 0.0
var _pop_from: Vector2
var _pop_to: Vector2
var _popping: bool = false
var _player: Player


func _ready() -> void:
	add_to_group(&"pickup")
	z_index = 0


## Flies out by `offset` in a short arc from where it was dropped.
func pop(offset: Vector2) -> void:
	_pop_from = position
	_pop_to = position + offset
	_popping = true


func _process(delta: float) -> void:
	_age += delta
	if _popping:
		var t := clampf(_age / SETTLE_TIME, 0.0, 1.0)
		position = _pop_from.lerp(_pop_to, t)
		if t >= 1.0:
			_popping = false
	elif _age > SETTLE_TIME:
		if _player == null or not is_instance_valid(_player):
			_player = get_tree().get_first_node_in_group(&"player") as Player
		if _player and _player.health > 0.0:
			var to := _player.global_position - global_position
			if to.length() <= COLLECT_RADIUS:
				_collect()
				return
			if to.length() <= MAGNET_RADIUS:
				global_position += to.normalized() * minf(MAGNET_SPEED * delta, to.length())
	queue_redraw()


func _collect() -> void:
	if _player.inventory.add(item, 1) == 0:
		_player.item_picked_up.emit(item)
		queue_free()
	else:
		_age = 0.0 # full: try again in a moment


func _draw() -> void:
	if item == null or item.icon == null:
		return
	var lift := 0.0
	if _popping:
		var t := clampf(_age / SETTLE_TIME, 0.0, 1.0)
		lift = sin(t * PI) * 10.0
	else:
		lift = 2.0 + sin(_age * 3.0) * 1.5
	draw_rect(Rect2(-4, -1, 8, 2), Color(0, 0, 0, 0.3))
	var size := item.icon.get_size()
	draw_texture_rect(item.icon, Rect2(Vector2(-size.x / 2.0, -size.y - lift), size), false)
