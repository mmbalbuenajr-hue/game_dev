extends Node2D
## Keeps ambient particle emitters (falling leaves, dust) centred on the camera view.
## Particles use world coordinates, so ones already in the air don't follow the camera.


func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_2d()
	if cam:
		global_position = cam.get_screen_center_position()
