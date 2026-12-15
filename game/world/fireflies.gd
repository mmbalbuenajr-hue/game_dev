extends Node2D
## Fireflies that appear as night falls. Lives on an unshaded layer above the world so the
## night tint doesn't dim them; follows the camera like the other ambience.


func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_2d()
	if cam:
		global_position = cam.get_screen_center_position()
	modulate.a = GameClock.darkness()
