class_name Stable
extends Node2D
## The town's stable, south of the square: a thatched lean-to with hay, a trough and straw on the ground (group
## `stable`). Each player's mount has its place in front of it. Made by Main, which also gives the player his horse.

const TILE := Vector2i(145, 115) ## the north-west corner of its wall: 6 tiles wide, 1 deep
const PLACES: Array[Vector2] = [Vector2(30, 34), Vector2(66, 40), Vector2(20, 50), Vector2(84, 54)] ## from that corner
const HORSE := preload("res://data/mounts/horse.tres")


## Puts it up in the map and brings the player's horse to it.
static func found(tree: SceneTree) -> void:
	var player := tree.get_first_node_in_group(&"player") as Player
	var stable := Stable.new()
	stable.name = "Stable"
	stable.position = Vector2(TILE * 16) + Vector2(48, 16)
	player.get_parent().add_child(stable)
	player.get_parent().add_child(Mount.make(HORSE, player, place(0)))


## Where the horse of the nth player stands.
static func place(n: int) -> Vector2:
	return Vector2(TILE * 16) + PLACES[n % PLACES.size()]


func _ready() -> void:
	add_to_group(&"stable")
	y_sort_enabled = true
	_picture("straw", Vector2(0, -20), Vector2(-52, 16))
	_picture("stable", Vector2.ZERO, Vector2(-48, -62))
	_picture("trough", Vector2(28, 13), Vector2(-15, -14))
	_solid(Rect2(-48, -14, 96, 13))
	_solid(Rect2(15, 5, 26, 7))


func _picture(called: String, at: Vector2, offset: Vector2) -> void:
	var s := Sprite2D.new()
	s.name = called.capitalize()
	s.texture = load("res://assets/art/mounts/%s.png" % called)
	s.centered = false
	s.position = at
	s.offset = offset
	add_child(s)


func _solid(rect: Rect2) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = rect.size
	shape.shape = box
	shape.position = rect.get_center()
	body.add_child(shape)
	add_child(body)


## Whoever goes behind it can still be seen.
func _process(_delta: float) -> void:
	var hidden_one := false
	for p in Coop.players(get_tree()):
		var at := p.global_position - position
		hidden_one = hidden_one or (absf(at.x) < 52.0 and at.y < -8.0 and at.y > -64.0)
	var s := get_node(^"Stable") as Sprite2D
	s.modulate.a = move_toward(s.modulate.a, 0.45 if hidden_one else 1.0, _delta * 4.0)
