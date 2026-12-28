extends Node2D
## Keeps ambient particle emitters (falling leaves, dust) centred on the camera view.
## Particles use world coordinates, so ones already in the air don't follow the camera.

var _t: float = 0.0
var _full: Dictionary = {} # emitter -> [amount, extents] at the usual zoom


func _ready() -> void:
	for node in get_children():
		var p := node as CPUParticles2D
		if p:
			_full[p] = [p.amount, p.emission_rect_extents]


## What the season lets drift through the air (Seasons): how many, and their colours (none: no leaves at all).
func set_drift(amount: int, colors: PackedColorArray) -> void:
	var p := get_node(^"Leaves") as CPUParticles2D
	p.emitting = amount > 0
	p.visible = amount > 0
	if amount <= 0:
		return
	_full[p] = [amount, (_full[p] as Array)[1]]
	if not colors.is_empty():
		var g := Gradient.new()
		g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
		var at := PackedFloat32Array()
		for i in colors.size():
			at.append(float(i) / colors.size())
		g.offsets = at
		g.colors = colors
		p.color_initial_ramp = g


## The wind carries them: gently down on a still day, streaming past in a storm.
func _process(delta: float) -> void:
	var leaves := get_node(^"Leaves") as CPUParticles2D
	if leaves.visible:
		var blows := Breeze.strength_of(get_tree().get_first_node_in_group(&"weather") as Weather)
		_t += delta
		var gust := 0.75 + 0.45 * sin(_t * 1.05) + 0.2 * sin(_t * 2.3)
		leaves.gravity = Vector2(1.0 + blows * 34.0 * gust, 6.0 + 3.0 * sin(_t * 0.8))
	var cam := get_viewport().get_camera_2d()
	if cam:
		global_position = cam.get_screen_center_position()
	for p: CPUParticles2D in _full:
		if not p.visible:
			continue
		p.emission_rect_extents = (_full[p][1] as Vector2) * CameraZoom.wide()
		CameraZoom.fill(p, int(_full[p][0]))
