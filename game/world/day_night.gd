extends CanvasModulate
## Tints the whole world by the Don't Starve phase (GameClock): bright day, warm dim dusk, dark night.
## Blends over GameClock.TRANSITION seconds when a phase begins. 2D lights (the bonfire) shine through the dark.

@export var day_color: Color = Color(1, 1, 1)
@export var dusk_color: Color = Color(0.80, 0.58, 0.50)
@export var night_color: Color = Color(0.20, 0.22, 0.36)


func _process(_delta: float) -> void:
	var w := GameClock.phase_weights()
	color = day_color * w.x + dusk_color * w.y + night_color * w.z
	color.a = 1.0
