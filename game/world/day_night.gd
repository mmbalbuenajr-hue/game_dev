extends CanvasModulate
## Tints the whole world by the Don't Starve phase (GameClock): bright day, warm dim dusk, dark night.
## The Weather (group weather) dims it further under clouds and rain.
## Blends over GameClock.TRANSITION seconds when a phase begins. 2D lights (the bonfire) shine through the dark.

@export var day_color: Color = Color(1, 1, 1)
@export var dusk_color: Color = Color(0.80, 0.58, 0.50)
@export var night_color: Color = Color(0.27, 0.30, 0.45)
@export var lightning_color: Color = Color(0.92, 0.96, 1.12)

var _weather: Weather


func _process(_delta: float) -> void:
	var w := GameClock.phase_weights()
	color = day_color * w.x + dusk_color * w.y + night_color * w.z
	if _weather == null or not is_instance_valid(_weather):
		_weather = get_tree().get_first_node_in_group(&"weather") as Weather
	if _weather:
		color *= _weather.tint() # dimmer, bluer light under clouds and rain
		color = color.lerp(lightning_color, _weather.flash() * GameClock.darkness()) # a stroke lights the night
	color.a = 1.0
