class_name TownMare
extends Node2D
## Juniper, the stablemaster's grey mare: stands at the stable, and walks behind him when he leads her out. Only to look at (nobody rides
## her). The pictures are the hunter's horse's (assets/art/mounts/horse), greyed.

const HOME := Vector2(142.8, 118.0) ## tiles
const SPEED := 64.0
const ROPE := 25.0
const ROWS := {&"south": 0, &"south_east": 1, &"east": 2, &"north_east": 3, &"north": 4, &"north_west": 3, &"west": 2, &"south_west": 1}

var master: Stablemaster
var facing: StringName = &"west"
var _time: float = randf() * 4.0
var _walks: bool = false
var _sprite := Sprite2D.new()
var _rope := Node2D.new()
var _art := {false: preload("res://assets/art/mounts/horse/idle.png"), true: preload("res://assets/art/mounts/horse/walk.png")}


func _ready() -> void:
	name = "Juniper"
	add_to_group(&"town_mare")
	position = HOME * 16.0
	var grey := ShaderMaterial.new()
	grey.shader = preload("res://game/npc/grey_coat.gdshader")
	draw.connect(func() -> void:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.36))
		draw_circle(Vector2.ZERO, 11.0 if facing in [&"south", &"north"] else 18.0, Color(0, 0, 0, 0.28)))
	_sprite.material = grey
	_sprite.centered = false
	_sprite.region_enabled = true
	_sprite.offset = Vector2(-40, -62)
	add_child(_sprite)
	_rope.draw.connect(_draw_rope)
	add_child(_rope)
	_show()


func _process(delta: float) -> void:
	_time += delta
	var led := is_instance_valid(master) and master.leading
	var to := (master.knight.position if led else HOME * 16.0) - position
	var far := to.length() - (ROPE if led else 0.0)
	if led and far > 300.0: # (nobody saw him fetch her)
		position = master.knight.position - to.normalized() * ROPE
		far = 0.0
	if not led and far > 60.0 and not visible:
		position = HOME * 16.0
		far = 0.0
	_walks = far > (2.0 if _walks else 6.0)
	if _walks:
		position += to.normalized() * minf(SPEED * delta, far)
		facing = Player.facing_from(to)
	elif not led:
		facing = &"west"
	visible = Coop.players(get_tree()).any(func(p: Player) -> bool: return p.global_position.distance_to(position) < Townsman.FAR * CameraZoom.wide())
	if visible:
		_show()


func _show() -> void:
	_sprite.texture = _art[_walks]
	var left := facing in [&"west", &"north_west", &"south_west"]
	_sprite.flip_h = left
	_sprite.region_rect = Rect2(int(_time * (9.0 if _walks else 4.0)) % 8 * 80, int(ROWS[facing]) * 80, 80, 80)
	queue_redraw()
	_rope.queue_redraw()


func _draw_rope() -> void:
	if not is_instance_valid(master) or not master.leading or not master.knight.visible:
		return
	var head: Vector2 = {&"south": Vector2(0, -20), &"north": Vector2(0, -32), &"east": Vector2(17, -29), &"west": Vector2(-17, -29), &"south_east": Vector2(12, -24), &"south_west": Vector2(-12, -24),
		&"north_east": Vector2(12, -33), &"north_west": Vector2(-12, -33)}[facing]
	var hand := master.knight.position + Vector2(0, -11) - position
	if head.distance_to(hand) > 60.0:
		return
	var mid := (head + hand) / 2.0 + Vector2(0, 4)
	var line := PackedVector2Array()
	for i in 9:
		line.append(head.lerp(mid, i / 8.0).lerp(mid.lerp(hand, i / 8.0), i / 8.0).round())
	_rope.draw_polyline(line, Color("7a5c38"), 1.0)
