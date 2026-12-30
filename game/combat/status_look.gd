class_name StatusLook
extends CPUParticles2D
## A monster burns, freezes, bleeds, is cursed ...: a few specks of that element on it while it lasts (StatusEffectData.look). StatusLook.put(monster, element, seconds).

## element -> [how many, pull, how fast they start]
const HOW := {&"fire": [12, -46.0, 8.0], &"frost": [7, 10.0, 3.0], &"lightning": [6, 0.0, 16.0], &"earth": [6, 90.0, 10.0], &"holy": [7, -14.0, 4.0], &"dark": [9, -18.0, 5.0],
	&"blood": [6, 150.0, 2.0], &"nature": [6, 26.0, 5.0], &"wind": [9, -10.0, 22.0], &"bone": [6, 120.0, 10.0], &"poison": [9, -20.0, 4.0], &"water": [9, 130.0, 5.0]}

var left: float = 0.0


static func put(on: Monster, element: StringName, seconds: float) -> void:
	if not HOW.has(element):
		return
	var it := on.get_node_or_null("Look_" + element) as StatusLook
	if it == null:
		it = StatusLook.new()
		it.name = "Look_" + element
		it._dress(on, element)
		on.add_child(it)
	it.left = maxf(it.left, seconds)
	it.emitting = true


func _dress(on: Monster, element: StringName) -> void:
	var box := on.hurt_box()
	var c := Elements.color(element)
	z_index = 1
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	position = box.get_center() - on.global_position
	local_coords = false
	amount = HOW[element][0]
	lifetime = 0.8
	lifetime_randomness = 0.5
	emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	emission_rect_extents = box.size * 0.42
	gravity = Vector2(0, HOW[element][1])
	spread = 180.0
	initial_velocity_max = HOW[element][2]
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
	g.colors = PackedColorArray([Color(c.lightened(0.5), 0.0), Color(c.lightened(0.2), 0.95), Color(c.darkened(0.4), 0.0)])
	color_ramp = g


func _process(delta: float) -> void:
	left -= delta
	var m := get_parent() as Monster
	if left <= 0.0 or m == null or m.state == Monster.State.DEAD:
		emitting = false
		if left < -1.5:
			queue_free()
