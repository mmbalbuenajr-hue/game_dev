class_name HudClock
extends PanelContainer
## The clock in the upper left, painted (OpenArt, HudArt): a slim iron ring round three painted skies: gold for the day, red for
## dusk, dark and starry for the night, each where its hours are today (GameClock.segments); a brass hand goes round once a day, clockwise from the top, the
## day's number in its middle; a bright dot on the rim shows when the next weather comes. On the iron plate beside it: the season and its day, the phase,
## the weather and a little picture of what comes next (amber when it is close). Kept small: he wants to see the game. The labels in `Row` hold the same words, for whoever asks; they aren't shown.

const SIZE := Vector2(126.75, 44)
const MIDDLE := Vector2(22, 22) ## of the ring
const RADIUS := 15.8
const PLATE := Rect2(45, 13, 64, 18) ## where the words are
const DAY_COLOR := Color("c9a24a")
const DUSK_COLOR := Color("a8443a")
const NIGHT_COLOR := Color("2c3550")
const WEATHER_COLOR := Color("b0abb3")
const FORECAST_COLOR := Color("8b878e")
## The forecast turns this colour in its last segment, so the change doesn't come unannounced.
const FORECAST_SOON := Color("e8b050")
const WORDS := Color("e8dcc0")
const SEASON_COLORS := {
	&"autumn": Color("d98d4a"), &"winter": Color("a9c4d8"),
	&"long_dusk": Color("b08fe0"), &"spring": Color("9cc070"), &"summer": Color("e2bf58"),
}

@export var sun: Texture2D
@export var moon: Texture2D
@export var horizon: Texture2D

@onready var day_label: Label = $Row/Dial/DayNumber
@onready var season_label: Label = $Row/Info/Season
@onready var icon: TextureRect = $Row/Info/PhaseRow/Icon
@onready var phase_label: Label = $Row/Info/PhaseRow/Phase
@onready var weather_icon: TextureRect = $Row/Info/WeatherRow/Icon
@onready var weather_label: Label = $Row/Info/WeatherRow/Name
@onready var next_label: Label = $Row/Info/ForecastRow/Next
@onready var next_icon: TextureRect = $Row/Info/ForecastRow/Icon
@onready var next_name: Label = $Row/Info/ForecastRow/Name

var dial := ColorRect.new() ## the skies
var _season_shown: StringName = &""
var _weather: Weather
var _layer: Node2D
var _drawn: String = ""


func _ready() -> void:
	add_theme_stylebox_override(&"panel", StyleBoxEmpty.new())
	custom_minimum_size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	($Row as Control).visible = false
	var sky := Node2D.new() # (not a child the container lays out)
	sky.show_behind_parent = true
	add_child(sky)
	var look := ShaderMaterial.new()
	look.shader = preload("res://game/ui/sky_dial.gdshader")
	look.set_shader_parameter(&"skies", HudArt.tex("sky"))
	dial.material = look
	dial.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dial.size = Vector2.ONE * RADIUS * 2.0
	dial.position = MIDDLE - dial.size / 2.0
	sky.add_child(dial)
	_layer = RoundButton.painted(self, _paint)
	_layer.show_behind_parent = false
	GameClock.phase_changed.connect(func(_p: StringName) -> void: _refresh_labels())
	GameClock.day_passed.connect(func(_d: int) -> void: _refresh_labels())
	GameClock.season_changed.connect(func(_s: StringName) -> void: _refresh_labels())
	_refresh_labels()
	_bind_weather.call_deferred()


func _bind_weather() -> void:
	_weather = get_tree().get_first_node_in_group(&"weather") as Weather
	if _weather == null:
		return
	_weather.weather_changed.connect(func(_w: WeatherType) -> void: _refresh_weather())
	_weather.forecast_changed.connect(func(_w: WeatherType) -> void: _refresh_weather())
	_refresh_weather()


func _process(_delta: float) -> void:
	if GameClock.season != _season_shown:
		_season_shown = GameClock.season
		_refresh_labels()
	var look := dial.material as ShaderMaterial
	look.set_shader_parameter(&"parts", Vector3(GameClock.segments))
	look.set_shader_parameter(&"now", GameClock.day_fraction())
	look.set_shader_parameter(&"pip", fposmod((GameClock.elapsed + _weather.time_left) / GameClock.DAY_SECONDS, 1.0) if _weather and _weather.upcoming else -1.0)
	var now := "%d %s %s %s %s %s" % [int(hand_angle() * 4.0), day_label.text, season_label.text, phase_label.text, weather_label.text, next_name.text + str(_soon())]
	if now != _drawn:
		_drawn = now
		_layer.queue_redraw()


func _soon() -> bool:
	return _weather != null and _weather.time_left < GameClock.SEGMENT_SECONDS


func _paint(on: Node2D) -> void:
	on.draw_texture_rect(HudArt.tex("clock"), Rect2(Vector2.ZERO, SIZE), false)
	# the hand, and the day's number on the hub
	on.draw_set_transform(MIDDLE, deg_to_rad(hand_angle()))
	on.draw_texture_rect(HudArt.tex("hand"), Rect2(-2.2 + 0.4, -15.4 + 0.4, 4.4, 17.4), false, Color(0, 0, 0, 0.55)) # its shadow
	on.draw_texture_rect(HudArt.tex("hand"), Rect2(-2.2, -15.4, 4.4, 17.4), false, Color(1.9, 1.75, 1.5))
	on.draw_set_transform(Vector2.ZERO)
	on.draw_texture_rect(HudArt.tex("socket"), Rect2(MIDDLE - Vector2(6.5, 6.5), Vector2(13, 13)), false)
	HudArt.words(on, MIDDLE + Vector2(-HudArt.width(day_label.text, 9) / 2.0, 3.0), day_label.text, 9, WORDS)
	# the plate
	var x := PLATE.position.x
	var y := PLATE.position.y + 7.5
	HudArt.icon(on, GameClock.season, Rect2(x, y - 7.5, 9, 9))
	var w := HudArt.words(on, Vector2(x + 11, y), HudArt.plain(season_label.text), 9, SEASON_COLORS.get(GameClock.season, WORDS))
	var phase := HudArt.plain(phase_label.text)
	var room := PLATE.end.x - HudArt.width(phase, 9)
	if x + 11 + w + 3.0 < room:
		HudArt.words(on, Vector2(room, y), phase, 9, {&"day": Color("e3c677"), &"dusk": Color("d97a68")}.get(GameClock.phase(), Color("8fa0cc")))
	if _weather == null or _weather.current == null:
		return
	y += 9.0
	HudArt.icon(on, _weather.current.id, Rect2(x - 1, y - 8.0, 11, 11), Color(1.5, 1.5, 1.55))
	HudArt.words(on, Vector2(x + 11, y), _weather.current.display_name, 9, WORDS)
	if _weather.upcoming:
		var color := FORECAST_SOON if _soon() else Color("a39c8c")
		var then := HudArt.width("then", 8)
		if x + 11 + HudArt.width(_weather.current.display_name, 9) + 2.0 < PLATE.end.x - 11.0 - then:
			HudArt.words(on, Vector2(PLATE.end.x - 11.0 - then, y), "then", 8, color, 2)
		HudArt.icon(on, _weather.upcoming.id, Rect2(PLATE.end.x - 10.0, y - 8.0, 11, 11), Color(1.7, 1.45, 1.0) if _soon() else Color(1.35, 1.35, 1.4))


func _refresh_weather() -> void:
	if _weather == null or _weather.current == null:
		return
	weather_icon.texture = _weather.current.icon
	weather_label.text = _weather.current.display_name.to_upper()
	if _weather.upcoming:
		next_icon.texture = _weather.upcoming.icon
		next_name.text = _weather.upcoming.display_name.to_upper()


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
