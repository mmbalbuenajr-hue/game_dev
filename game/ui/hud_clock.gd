extends PanelContainer
## Top-left Don't Starve-style clock: a round dial of 16 segments (yellow day, red dusk, blue night,
## split by today's season), a hand sweeping clockwise from the top over the day, the day number
## in the middle, and the season and current phase beside it. Below them the weather (Weather,
## group weather) and the forecast; a pip on the dial's rim marks when the forecast weather arrives.
## Drawn pixel by pixel into a small texture so it stays crisp at any window scale.

const SIZE := 39
const DAY_COLOR := Color("c9a24a")
const DUSK_COLOR := Color("a8443a")
const NIGHT_COLOR := Color("2c3550")
const RIM_COLOR := Color("554c38")
const OUTLINE_COLOR := Color("17130d")
const HUB_COLOR := Color("1d1912")
const HAND_COLOR := Color("efe4c6")
const HAND_SHADE := Color("6d6248")
const WEATHER_COLOR := Color("b0abb3")
const FORECAST_COLOR := Color("8b878e")
## The forecast turns this colour in its last segment, so the change doesn't come unannounced.
const FORECAST_SOON := Color("e8b050")
const PIP_COLOR := Color("efe4c6")
const SEASON_COLORS := {
	&"autumn": Color("c07a3c"), &"winter": Color("9fb7c9"),
	&"long_dusk": Color("a07fd0"), &"spring": Color("7fa35a"), &"summer": Color("d6b14a"),
}

@export var sun: Texture2D
@export var moon: Texture2D
@export var horizon: Texture2D

@onready var dial: TextureRect = $Row/Dial
@onready var day_label: Label = $Row/Dial/DayNumber
@onready var season_label: Label = $Row/Info/Season
@onready var icon: TextureRect = $Row/Info/PhaseRow/Icon
@onready var phase_label: Label = $Row/Info/PhaseRow/Phase
@onready var weather_icon: TextureRect = $Row/Info/WeatherRow/Icon
@onready var weather_label: Label = $Row/Info/WeatherRow/Name
@onready var next_label: Label = $Row/Info/ForecastRow/Next
@onready var next_icon: TextureRect = $Row/Info/ForecastRow/Icon
@onready var next_name: Label = $Row/Info/ForecastRow/Name

var _face: Image ## the dial without the hand, rebuilt when today's split changes
var _face_segments: Vector3i = Vector3i(-1, -1, -1)
var _image: Image
var _texture: ImageTexture
var _hand_step: int = -1
var _season_shown: StringName = &""
var _weather: Weather
var _pip_angle: float = -1.0 ## degrees clockwise from the top where the forecast weather arrives


func _ready() -> void:
	_image = Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	_texture = ImageTexture.create_from_image(_image)
	dial.texture = _texture
	GameClock.phase_changed.connect(func(_p: StringName) -> void: _refresh_labels())
	GameClock.day_passed.connect(func(_d: int) -> void: _refresh_labels())
	GameClock.season_changed.connect(func(_s: StringName) -> void: _refresh_labels())
	_refresh_labels()
	_redraw(true)
	_bind_weather.call_deferred()


func _bind_weather() -> void:
	_weather = get_tree().get_first_node_in_group(&"weather") as Weather
	if _weather == null:
		for n: Node in [weather_icon, weather_label, next_label, next_icon, next_name]:
			(n as CanvasItem).visible = false
		return
	_weather.weather_changed.connect(func(_w: WeatherType) -> void: _refresh_weather())
	_weather.forecast_changed.connect(func(_w: WeatherType) -> void: _refresh_weather())
	weather_label.add_theme_color_override("font_color", WEATHER_COLOR)
	next_name.add_theme_color_override("font_color", FORECAST_COLOR)
	_refresh_weather()


func _process(_delta: float) -> void:
	if GameClock.season != _season_shown:
		_season_shown = GameClock.season
		_refresh_labels()
	if _weather and _weather.current:
		var soon := _weather.time_left < GameClock.SEGMENT_SECONDS
		next_label.add_theme_color_override("font_color", FORECAST_SOON if soon else FORECAST_COLOR)
		var pip := fposmod((GameClock.elapsed + _weather.time_left) / GameClock.DAY_SECONDS * 360.0, 360.0)
		if absf(pip - _pip_angle) > 0.4:
			_pip_angle = pip
			_hand_step = -1 # redraw with the pip moved
	_redraw(false)


func _refresh_weather() -> void:
	if _weather == null or _weather.current == null:
		return
	weather_icon.texture = _weather.current.icon
	weather_label.text = _weather.current.display_name.to_upper()
	if _weather.upcoming:
		next_icon.texture = _weather.upcoming.icon
		next_name.text = _weather.upcoming.display_name.to_upper()
	_hand_step = -1


## Hand angle in degrees, clockwise from 12 o'clock.
func hand_angle() -> float:
	return GameClock.day_fraction() * 360.0


func _refresh_labels() -> void:
	day_label.text = str(GameClock.day)
	season_label.text = "%s %d" % [String(GameClock.season).replace("_", " ").to_upper(), GameClock.day_in_season]
	season_label.add_theme_color_override("font_color", SEASON_COLORS.get(GameClock.season, Color.WHITE))
	var p := GameClock.phase()
	phase_label.text = String(p).to_upper()
	match p:
		&"day":
			icon.texture = sun
			phase_label.add_theme_color_override("font_color", DAY_COLOR.lightened(0.25))
		&"dusk":
			icon.texture = horizon
			phase_label.add_theme_color_override("font_color", DUSK_COLOR.lightened(0.3))
		_:
			icon.texture = moon
			phase_label.add_theme_color_override("font_color", NIGHT_COLOR.lightened(0.45))


func _redraw(force: bool) -> void:
	if GameClock.segments != _face_segments:
		_build_face(GameClock.segments)
		force = true
	var step := int(hand_angle() * 2.0) # redraw every half degree of travel
	if step == _hand_step and not force:
		return
	_hand_step = step
	_image.copy_from(_face)
	if _pip_angle >= 0.0:
		_draw_pip(deg_to_rad(_pip_angle))
	_draw_hand(deg_to_rad(hand_angle()))
	_texture.update(_image)


func _build_face(segs: Vector3i) -> void:
	_face_segments = segs
	_face = Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	var c := (SIZE - 1) / 2.0
	var r_out := c + 0.5
	for y in SIZE:
		for x in SIZE:
			var d := Vector2(x - c, y - c)
			var r := d.length()
			if r > r_out:
				continue
			var col: Color
			if r > r_out - 1.0:
				col = OUTLINE_COLOR
			elif r > r_out - 2.0:
				col = RIM_COLOR
			elif r < 8.5:
				col = OUTLINE_COLOR if r > 7.5 else HUB_COLOR
			else:
				var ang := fposmod(rad_to_deg(atan2(d.x, -d.y)), 360.0) # clockwise from the top
				var seg := int(ang / (360.0 / GameClock.SEGMENTS))
				col = _segment_color(seg, segs)
				if seg % 2 == 1:
					col = col.darkened(0.12) # alternate shades so single segments read
				if _on_boundary(ang, r):
					col = col.darkened(0.45)
			_face.set_pixel(x, y, col)


func _segment_color(seg: int, segs: Vector3i) -> Color:
	if seg < segs.x:
		return DAY_COLOR
	if seg < segs.x + segs.y:
		return DUSK_COLOR
	return NIGHT_COLOR


## True on the thin dark line between two segments (measured in pixels along the arc).
func _on_boundary(ang: float, r: float) -> bool:
	var seg_deg := 360.0 / GameClock.SEGMENTS
	var off := fposmod(ang, seg_deg)
	var arc_px := deg_to_rad(minf(off, seg_deg - off)) * r
	return arc_px < 0.5


func _draw_hand(a: float) -> void:
	var c := (SIZE - 1) / 2.0
	var dir := Vector2(sin(a), -cos(a))
	var side := Vector2(-dir.y, dir.x)
	# shadowed shaft from the hub to the rim, with a wider tip
	for i in range(0, 34):
		var t := 7.0 + i * 0.35
		var p := Vector2(c, c) + dir * t
		_plot(p + side * 0.6, HAND_SHADE)
		_plot(p, HAND_COLOR)
		if t > 13.0:
			_plot(p - side * 0.8, HAND_COLOR)


## Forecast marker: a small bright notch on the rim at the time the next weather arrives.
func _draw_pip(a: float) -> void:
	var c := (SIZE - 1) / 2.0
	var dir := Vector2(sin(a), -cos(a))
	for t in [c - 1.5, c - 2.5, c - 3.5]:
		_plot(Vector2(c, c) + dir * t, PIP_COLOR)
	_plot(Vector2(c, c) + dir * (c - 4.5), OUTLINE_COLOR)


func _plot(p: Vector2, col: Color) -> void:
	var x := roundi(p.x)
	var y := roundi(p.y)
	if x >= 0 and y >= 0 and x < SIZE and y < SIZE:
		_image.set_pixel(x, y, col)
