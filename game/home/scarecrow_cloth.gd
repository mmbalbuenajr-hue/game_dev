class_name ScarecrowCloth
extends Sprite2D
## The scarecrow of a field (Home, the piece `scarecrow`): its old tunic flaps in the wind, lazily on a still day, wildly in a storm. Pictures: tools/make_farm_art.py.

const PICTURES := preload("res://assets/art/farming/scarecrow_wind.png")
const FRAMES := 12

var _t: float = randf() * FRAMES
var _weather: Weather


func _ready() -> void:
	texture = PICTURES
	hframes = FRAMES
	vframes = 2
	centered = false
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_weather = get_tree().get_first_node_in_group(&"weather") as Weather


func _process(delta: float) -> void:
	_t += delta * (3.0 + 26.0 * maxf(HangingLantern.wind_at(_weather, global_position.x, Time.get_ticks_msec() / 1000.0), 0.0))
	var now := Seasons.now(get_tree())
	var next := posmod(int(_t), FRAMES) + (FRAMES if now and now.id == &"winter" else 0)
	if next != frame:
		frame = next
