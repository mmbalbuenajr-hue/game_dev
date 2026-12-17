class_name Workbench
extends Node2D
## The wooden workbench at the camp: press F at it to open the crafting panel (group crafting_panel),
## where monster materials are made into armor (Recipes with station = workbench). Shows a hint
## above it when the player is close. Groups: workbench, item_use_handler (the player's F),
## map_icon ("bench").

const FONT := preload("res://assets/fonts/silkscreen.woff2")
## The player can use it from this close (pixels, from its base).
@export var reach: float = 30.0
@export var station: StringName = &"workbench"

var _player: Player
var _near: bool = false
var _hint: Node2D


func _ready() -> void:
	add_to_group(&"workbench")
	add_to_group(&"item_use_handler")
	_hint = Node2D.new()
	_hint.name = "Hint"
	_hint.z_index = 25 # above trees and the player
	_hint.draw.connect(_draw_hint)
	add_child(_hint)


func _process(_delta: float) -> void:
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(&"player") as Player
	var near := _player != null and _player.global_position.distance_to(global_position) <= reach
	if near != _near:
		_near = near
		_hint.queue_redraw()


## F: opens the crafting panel if the player is at the bench.
func interact(_at: Vector2) -> bool:
	if _player == null or _player.global_position.distance_to(global_position) > reach:
		return false
	get_tree().call_group(&"crafting_panel", &"open", self)
	return true


func handle_item_use(_slot: int, _at: Vector2) -> StringName:
	return &""


func _draw_hint() -> void:
	if not _near:
		return
	var text := "F  CRAFT"
	var w := FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
	var at := Vector2(-w / 2.0, -34).floor()
	_hint.draw_rect(Rect2(at + Vector2(-3, -8), Vector2(w + 6, 11)), Color(0.05, 0.06, 0.08, 0.75))
	_hint.draw_string(FONT, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("e8dcc0"))
