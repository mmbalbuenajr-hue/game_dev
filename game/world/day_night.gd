extends CanvasModulate
## Tints the whole world by the Don't Starve phase (GameClock): bright day, warm dim dusk, dark night.
## The Weather (group weather) dims it further under clouds and rain.
## Blends over GameClock.TRANSITION seconds when a phase begins. 2D lights (the bonfire) shine through the dark.

@export var day_color: Color = Color(1, 1, 1)
@export var dusk_color: Color = Color(0.80, 0.58, 0.50)
@export var night_color: Color = Color(0.27, 0.30, 0.45)
@export var lightning_color: Color = Color(0.92, 0.96, 1.12)

var _weather: Weather
var _dusk: Color
var _night: Color
var _set: bool = false


func _process(_delta: float) -> void:
	var w := GameClock.phase_weights()
	var season := Seasons.now(get_tree())
	var dusk := season.dusk_light if season and season.dusk_light.a > 0.0 else dusk_color
	var night := season.night_light if season and season.night_light.a > 0.0 else night_color
	_dusk = _dusk.lerp(dusk, 0.02) if _set else dusk # (eases over when a season turns)
	_night = _night.lerp(night, 0.02) if _set else night
	_set = true
	color = day_color * w.x + _dusk * w.y + _night * w.z
	if _weather == null or not is_instance_valid(_weather):
		_weather = get_tree().get_first_node_in_group(&"weather") as Weather
	if _weather:
		color *= _weather.tint() # dimmer, bluer light under clouds and rain
		color = color.lerp(lightning_color, _weather.flash() * GameClock.darkness()) # a stroke lights the night
	var air := LairAir.of(get_tree())
	if air:
		color *= air.tint() # near a giant's lair
	color *= LandLife.tint(get_tree()) # under the old trees
	color.a = 1.0
