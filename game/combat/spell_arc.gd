class_name SpellArc
extends Node
## A blade's or a rim's way through the air, in the element's own manner (spell_arc.gdshader): flames lick along it, wind draws lines, the storm a crooked
## thread, water a crest with foam. Two halves among the fighters, the far one sorted before him, the near one after him, so it goes round him.
## Also a ring of it that runs outward (`ring`). Whoever makes one moves it (`place`, `turn`, `fade`) or lets a ring run by itself (SpellArc.wave).

const LOOK := preload("res://game/combat/spell_arc.gdshader")
const ORDER: Array[StringName] = [&"steel", &"fire", &"frost", &"lightning", &"earth", &"holy", &"dark", &"blood", &"nature", &"wind", &"bone", &"poison", &"water"]
const SQUASH := 0.62

static var _stuff: ShaderMaterial
static var _white: ImageTexture

var halves: Array[Sprite2D] = []
var outer: float
var _grows: float = 0.0 # a wave: px a second
var _life: float = 0.0
var _t: float = 0.0
var _late: float = 0.0
var most: float = 1.0 ## how much of it is seen at its best


static func white() -> ImageTexture:
	if _white == null:
		var dot := Image.create(4, 4, false, Image.FORMAT_RGBA8)
		dot.fill(Color.WHITE)
		_white = ImageTexture.create_from_image(dot)
	return _white


static func make(parent: Node, element: StringName, at: Vector2, toward: float, far: float, wide: float, up: float = 0.0, room: float = 0.0) -> SpellArc:
	if _stuff == null:
		_stuff = ShaderMaterial.new()
		_stuff.shader = LOOK
	var arc := SpellArc.new()
	arc.outer = far
	var clock := parent.get_node_or_null(^"/root/GameClock")
	var night := float(clock.call(&"darkness")) if clock else 0.0
	var size := Vector2(1.0, SQUASH) * (maxf(far, room) + 9.0)
	size = size.ceil()
	var seed_ := randf() * 40.0
	for side: float in [-1.0, 1.0]:
		var s := Sprite2D.new()
		s.texture = white()
		s.material = _stuff
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		s.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		s.scale = size * 2.0 / 4.0
		s.offset = Vector2(0, -up / s.scale.y)
		s.set_instance_shader_parameter(&"kind", float(maxi(ORDER.find(element), 0)))
		s.set_instance_shader_parameter(&"toward", toward)
		s.set_instance_shader_parameter(&"outer", far)
		s.set_instance_shader_parameter(&"thick", wide)
		s.set_instance_shader_parameter(&"half_", side)
		s.set_instance_shader_parameter(&"seed", seed_)
		s.set_instance_shader_parameter(&"dim", lerpf(1.0, 0.5, night))
		s.set_instance_shader_parameter(&"size", Vector3(size.x, size.y, side))
		s.set_instance_shader_parameter(&"head", -9.0)
		parent.add_child(s)
		arc.halves.append(s)
	parent.add_child(arc)
	arc.place(at)
	return arc


## A ring (or a part of one: `ends`, radians from `toward`) that runs outward and thins out by itself.
static func wave(parent: Node, element: StringName, at: Vector2, from: float, to: float, life: float, wide: float, toward: float = 0.0, ends: Vector2 = Vector2(-9, 9), late: float = 0.0) -> SpellArc:
	var arc := make(parent, element, at, toward, from, wide, 0.0, to)
	arc._grows = to - from
	arc._life = life
	arc._late = late
	arc.tell(&"ring", 1.0)
	arc.tell(&"ends", ends)
	arc.show_it(late <= 0.0)
	return arc


func tell(what: StringName, value: Variant) -> void:
	for s in halves:
		s.set_instance_shader_parameter(what, value)


func place(at: Vector2) -> void:
	for i in 2:
		halves[i].position = at + Vector2(0, -1.0 if i == 0 else 1.0)


func turn(head: float, way: float, tail: float) -> void:
	tell(&"head", head)
	tell(&"way", way)
	tell(&"tail", tail)


func fade(left: float) -> void:
	tell(&"left", left * most)
	show_it(left > 0.01)


func show_it(on: bool) -> void:
	for s in halves:
		s.visible = on


func _process(delta: float) -> void:
	if _life <= 0.0:
		return
	if _late > 0.0:
		_late -= delta
		show_it(_late <= 0.0)
		return
	_t += delta
	var k := _t / _life
	if k >= 1.0:
		queue_free()
		return
	tell(&"outer", outer + _grows * (1.0 - pow(1.0 - k, 2.2)))
	fade(1.0 - smoothstep(0.35, 1.0, k))


func _exit_tree() -> void:
	for s in halves:
		if is_instance_valid(s):
			s.queue_free()
