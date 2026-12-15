extends CanvasModulate
## Tints the whole world by time of day (GameClock). 2D lights (the bonfire) shine through the dark.

## Colour over the day: offset 0 = midnight, 0.5 = noon, 1 = midnight.
@export var tint: Gradient


func _process(_delta: float) -> void:
	if tint:
		color = tint.sample(GameClock.day_fraction())
