class_name HangingLantern
extends Lamp
## The lantern of a post with an arm (Home, the piece `lantern_post`): it hangs on its chain and swings, a little always, wide and
## uneven when the wind is up; someone who brushes past sets it going. Its light swings with it. Lit from dusk on, while
## it has fuel. The pictures (assets/art/farming/lantern.png, tools/make_farm_art.py) show it at every angle.

const PICTURES := preload("res://assets/art/farming/lantern.png")
const CELL := Vector2(32, 24)
const ANGLES := 13
const STEP := 4.0 ## degrees from picture to picture
const LONG := 15.0 ## px from the hook to the flame

var hook := Vector2.ZERO ## where it hangs, from the piece's node
var angle: float = 0.0 ## degrees; > 0: to the east
var _turning: float = 0.0
var _weather: Weather
var _shown: int = -1
var _wick: bool = false


## The hook of the post's picture, from its top left corner.
static func hook_of(wide: float, flipped: bool) -> Vector2:
	return Vector2(wide - 38.0 if flipped else 38.0, 7.0)


func _ready() -> void:
	super()
	position = hook + Vector2(0, LONG)
	_weather = get_tree().get_first_node_in_group(&"weather") as Weather
	angle = randf_range(-4.0, 4.0)


## The wind here and now: 0.12 on a still day to 1 in a storm, in gusts that travel over the land from west to east.
static func wind_at(weather: Weather, x: float, t: float) -> float:
	var blows := 0.12 + (maxf(weather.wind, weather.rain * 0.5) * 0.88 if weather else 0.0)
	return blows * (0.55 + 0.45 * sin(t * 0.9 - x * 0.006) + 0.3 * sin(t * 2.3 - x * 0.013))


func _process(delta: float) -> void:
	super(delta)
	if not _seen:
		return
	var dt := minf(delta, 0.05)
	var push := wind_at(_weather, global_position.x, _t) * 150.0
	_turning += (push - angle * 19.0 - _turning * 0.75) * dt
	angle = clampf(angle + _turning * dt, -24.0, 24.0)
	var a := deg_to_rad(angle)
	_light.position = hook + Vector2(sin(a), cos(a)) * LONG - position
	var n := clampi(roundi(angle / STEP) + ANGLES / 2, 0, ANGLES - 1)
	var wick := is_lit() and _dark > 0.12
	_light.enabled = _light.enabled and wick
	if n != _shown or wick != _wick:
		_shown = n
		_wick = wick
		queue_redraw()


## Somebody brushed against it, or the ground shook.
func knock(way: float) -> void:
	_turning += way


func _draw() -> void:
	if _shown < 0:
		return
	# (the pictures run from one that hangs to the west to one that hangs to the east)
	draw_texture_rect_region(PICTURES, Rect2((hook - position - Vector2(CELL.x / 2.0, 0)).round(), CELL), Rect2(Vector2(_shown * CELL.x, CELL.y if _wick else 0.0), CELL))
