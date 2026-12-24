extends Node2D
## Keeps ambient particle emitters (falling leaves, dust) centred on the camera view.
## Particles use world coordinates, so ones already in the air don't follow the camera.

var _full: Dictionary = {} # emitter -> [amount, extents] at the usual zoom


func _ready() -> void:
	for node in get_children():
		var p := node as CPUParticles2D
		if p:
			_full[p] = [p.amount, p.emission_rect_extents]


func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_2d()
	if cam:
		global_position = cam.get_screen_center_position()
	for p: CPUParticles2D in _full:
		p.emission_rect_extents = (_full[p][1] as Vector2) * CameraZoom.wide()
		CameraZoom.fill(p, int(_full[p][0]))
