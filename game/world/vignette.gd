extends ColorRect
## Screen-edge darkening; deeper at night.

@export var day_strength: float = 0.55
@export var night_strength: float = 0.85


func _process(_delta: float) -> void:
	var mat := material as ShaderMaterial
	if mat:
		mat.set_shader_parameter("strength", lerpf(day_strength, night_strength, GameClock.darkness()))
