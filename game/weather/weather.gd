class_name Weather
extends Node2D
## Dynamic weather: Clear, Overcast, Light Rain, Heavy Rain, Thunderstorm, Fog (WeatherType
## resources in data/weather/). One spell lasts a few GameClock segments, then the forecast
## (`upcoming`, picked by season weights and what can follow what) takes over and a new forecast
## is made. Changes blend in over blend_seconds. Runs on game time (pauses with the game, speeds
## up with the debug fast-forward key).
##
## Draws, around the camera: drifting cloud shadows and fog banks (world-space shader overlays),
## slanted rain with splashes on the ground, lightning flashes (screen overlay) with thunder, and
## a rain sound. The DayNight tint is multiplied by tint(). Rain waters the farm (FarmLand asks
## is_raining()). The HUD clock shows the weather and the forecast. Group: weather.

signal weather_changed(weather: WeatherType)
signal forecast_changed(next: WeatherType)
signal lightning_struck

## Clock constants (the GameClock autoload is looked up at runtime: tests compile this script before
## autoloads exist).
const CLOCK := preload("res://game/autoload/game_clock.gd")
const OVERLAY_SHADER := preload("res://game/weather/weather_overlay.gdshader")
const RAINDROP := preload("res://assets/art/weather/raindrop.png")
const SPLASH := preload("res://assets/art/weather/splash.png")
const RAIN_LIGHT_SOUND := preload("res://assets/audio/weather/rain_light.ogg")
const RAIN_HEAVY_SOUND := preload("res://assets/audio/weather/rain_heavy.ogg")
const THUNDER_SOUNDS := [
	preload("res://assets/audio/weather/thunder_1.ogg"), preload("res://assets/audio/weather/thunder_2.ogg"),
	preload("res://assets/audio/weather/thunder_3.ogg"), preload("res://assets/audio/weather/thunder_4.ogg"),
]
## Rain level where the light rain look is complete, and where heavy rain starts to show.
const LIGHT_FULL := 0.35
const HEAVY_FROM := 0.45

@export var types: Array[WeatherType] = []
## Weather at the start of the game, and how many segments it lasts.
@export var start_weather: StringName = &"clear"
@export var start_segments: int = 6
## Random seed for the forecast; 0 = different every game.
@export var rng_seed: int = 0
## Seconds a change of weather takes to blend in.
@export var blend_seconds: float = 20.0
## Daylight colour at full dim (overcast / storm light).
@export var dim_color: Color = Color(0.7, 0.75, 0.85)
## Fog thins out around the player: none within x pixels, full from y.
@export var fog_clear_radius: Vector2 = Vector2(40.0, 110.0)
## Seconds between lightning strikes in a thunderstorm (random in this range).
@export var lightning_interval: Vector2 = Vector2(5.0, 15.0)

var current: WeatherType
var upcoming: WeatherType
## Game seconds until the upcoming weather begins.
var time_left: float = 0.0
## Current (blended) levels, 0..1.
var rain: float = 0.0
var clouds: float = 0.0
var fog: float = 0.0
var dim: float = 0.0

var _clock: Node
var _player: Node2D
var _rng := RandomNumberGenerator.new()
var _by_id: Dictionary = {}
var _clouds_rect: ColorRect
var _fog_rect: ColorRect
var _rain_light: CPUParticles2D
var _muffle: float = 1.0
var _rain_heavy: CPUParticles2D
var _splash_light: CPUParticles2D
var _splash_heavy: CPUParticles2D
var _flash_rect: ColorRect
var _sound_light: AudioStreamPlayer
var _sound_heavy: AudioStreamPlayer
var _thunder: AudioStreamPlayer
var _strike_in: float = 4.0
var _thunder_in: float = -1.0
var _flash_t: float = 99.0


func _ready() -> void:
	add_to_group(&"weather")
	_clock = get_node_or_null(^"/root/GameClock")
	if rng_seed != 0:
		_rng.seed = rng_seed
	else:
		_rng.randomize()
	for t in types:
		if t:
			_by_id[t.id] = t
	_build_visuals()
	if not types.is_empty():
		current = _by_id.get(start_weather, types[0])
		time_left = start_segments * CLOCK.SEGMENT_SECONDS
		upcoming = _pick_next(current)
		_snap_levels()


func _process(delta: float) -> void:
	var speed: float = _clock.time_scale if _clock else 1.0
	if _clock and InputMap.has_action(&"time_fast") and Input.is_action_pressed(&"time_fast") and not Coop.guest():
		speed *= float(_clock.fast_forward)
	advance(delta * speed)
	_update_visuals(delta)


## Moves weather time forward by game seconds (blending, spells ending, lightning).
func advance(seconds: float) -> void:
	if current == null:
		return
	time_left -= seconds
	while time_left <= 0.0 and not Coop.guest(): # (co-op: the host picks the weather)
		_begin(upcoming, time_left)
	var step := seconds / maxf(blend_seconds, 0.01)
	rain = move_toward(rain, current.rain, step)
	clouds = move_toward(clouds, current.clouds, step)
	fog = move_toward(fog, current.fog, step)
	dim = move_toward(dim, current.dim, step)
	if current.lightning and rain > 0.6:
		_strike_in -= seconds
		if _strike_in <= 0.0:
			strike()
	if _thunder_in >= 0.0:
		_thunder_in -= seconds
		if _thunder_in < 0.0:
			_thunder.play()


## Starts a weather now (by id), lasting `segments` (or its usual random length). With instant,
## its look and sound are there at once instead of blending in.
func set_weather(id: StringName, instant: bool = false, segments: int = -1) -> void:
	if not _by_id.has(id):
		push_warning("Weather: no weather '%s'" % id)
		return
	_begin(_by_id[id], 0.0)
	if segments > 0:
		time_left = segments * CLOCK.SEGMENT_SECONDS
	if instant:
		_snap_levels()


## The forecast as the host has it (co-op).
func foretell(next: StringName, seconds: float) -> void:
	upcoming = _by_id.get(next, upcoming)
	time_left = seconds
	forecast_changed.emit(upcoming)


## The light of a lightning stroke now, 0..1: a hard flash, a second flicker, gone in under a second.
## It lights up the night (DayNight, NightVision).
func flash() -> float:
	if _flash_t > 1.2:
		return 0.0
	var f := exp(-_flash_t * 9.0)
	if _flash_t > 0.12:
		f = maxf(f, 0.85 * exp(-(_flash_t - 0.12) * 5.0))
	return f


## Daylight multiplier for DayNight (grey-blue under clouds and rain).
func tint() -> Color:
	return Color.WHITE.lerp(dim_color, dim)


## True while the current weather waters crops (rain).
func is_raining() -> bool:
	return current != null and current.waters_crops


## A lightning flash; thunder follows a moment later.
func strike() -> void:
	_flash_t = 0.0
	_strike_in = _rng.randf_range(lightning_interval.x, lightning_interval.y)
	_thunder_in = _rng.randf_range(0.3, 2.2)
	lightning_struck.emit()


func _begin(next: WeatherType, carry: float) -> void:
	current = next if next else current
	time_left = carry + _rng.randi_range(current.min_segments, maxi(current.min_segments, current.max_segments)) * CLOCK.SEGMENT_SECONDS
	upcoming = _pick_next(current)
	_strike_in = _rng.randf_range(2.0, lightning_interval.x)
	weather_changed.emit(current)
	forecast_changed.emit(upcoming)


## The next weather: anything that can follow this one, by this season's weights (never the same).
func _pick_next(prev: WeatherType) -> WeatherType:
	var total := 0.0
	var pool: Array[WeatherType] = []
	for t in types:
		if t == null or t == prev or not t.can_follow(prev):
			continue
		var w := t.weight_in(_season())
		if w > 0.0:
			pool.append(t)
			total += w
	if pool.is_empty():
		return _by_id.get(&"clear", prev)
	var roll := _rng.randf() * total
	for t in pool:
		roll -= t.weight_in(_season())
		if roll <= 0.0:
			return t
	return pool.back()


func _season() -> StringName:
	return _clock.season if _clock else &"autumn"


func _snap_levels() -> void:
	rain = current.rain
	clouds = current.clouds
	fog = current.fog
	dim = current.dim


# ---------------------------------------------------------------- visuals

func _build_visuals() -> void:
	var noise := NoiseTexture2D.new()
	noise.width = 256
	noise.height = 256
	noise.seamless = true
	var fast := FastNoiseLite.new()
	fast.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	fast.frequency = 0.012
	fast.fractal_octaves = 3
	noise.noise = fast
	# Splashes on the ground (under everything standing), rain and overlays above.
	_splash_light = _make_splash(45)
	_splash_heavy = _make_splash(130)
	# Kept light so objects stay readable: faint cloud shadows; fog only in drifting patches, with a
	# clear pocket around the player (fog_clear_radius).
	_clouds_rect = _make_overlay("CloudShadows", noise, Color(0.03, 0.04, 0.08, 0.26), 0.0016, Vector2(14, 4), 0.5, 0.18, 30)
	_fog_rect = _make_overlay("Fog", noise, Color(0.70, 0.73, 0.78, 0.42), 0.003, Vector2(6, 1.5), 0.36, 0.22, 32)
	(_fog_rect.material as ShaderMaterial).set_shader_parameter(&"clear_radius", fog_clear_radius)
	_rain_light = _make_rain("RainLight", 220, 1.0)
	_rain_heavy = _make_rain("RainHeavy", 400, 1.2)
	# Lightning: a flash over the whole screen (above the world tint, below the HUD).
	var layer := CanvasLayer.new()
	layer.name = "Lightning"
	layer.layer = 9
	add_child(layer)
	_flash_rect = ColorRect.new()
	_flash_rect.color = Color(0.86, 0.9, 1.0, 0.0)
	_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_flash_rect)
	# Sound: two rain loops mixed by the rain level, and thunder.
	_sound_light = _make_loop("RainLightSound", RAIN_LIGHT_SOUND)
	_sound_heavy = _make_loop("RainHeavySound", RAIN_HEAVY_SOUND)
	var thunder := AudioStreamRandomizer.new()
	thunder.playback_mode = AudioStreamRandomizer.PLAYBACK_RANDOM_NO_REPEATS
	thunder.random_pitch = 1.12
	for s: AudioStream in THUNDER_SOUNDS:
		thunder.add_stream(-1, s)
	_thunder = AudioStreamPlayer.new()
	_thunder.name = "Thunder"
	_thunder.stream = thunder
	_thunder.bus = &"SFX"
	add_child(_thunder)


func _make_overlay(node_name: String, noise: Texture2D, color: Color, noise_scale: float, wind: Vector2,
		coverage: float, softness: float, z: int) -> ColorRect:
	var rect := ColorRect.new()
	rect.name = node_name
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.z_index = z
	rect.visible = false
	var mat := ShaderMaterial.new()
	mat.shader = OVERLAY_SHADER
	mat.set_shader_parameter(&"noise", noise)
	mat.set_shader_parameter(&"tint", color)
	mat.set_shader_parameter(&"scale", noise_scale)
	mat.set_shader_parameter(&"wind", wind)
	mat.set_shader_parameter(&"coverage", coverage)
	mat.set_shader_parameter(&"softness", softness)
	rect.material = mat
	add_child(rect)
	return rect


func _make_rain(node_name: String, amount: int, size: float) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.name = node_name
	p.z_index = 34
	p.amount = amount
	p.set_meta(&"amount", amount)
	p.lifetime = 0.55
	p.preprocess = 0.55
	p.local_coords = false
	p.emitting = false
	p.texture = RAINDROP
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.direction = Vector2(0.22, 1.0)
	p.spread = 2.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = 430.0
	p.initial_velocity_max = 540.0
	p.particle_flag_align_y = true
	p.scale_amount_min = size
	p.scale_amount_max = size * 1.3
	p.color = Color(1, 1, 1, 0.5)
	add_child(p)
	return p


func _make_splash(amount: int) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.name = "Splashes%d" % amount
	p.amount = amount
	p.set_meta(&"amount", amount)
	p.lifetime = 0.32
	p.local_coords = false
	p.emitting = false
	p.texture = SPLASH
	var mat := CanvasItemMaterial.new()
	mat.particles_animation = true
	mat.particles_anim_h_frames = 3
	mat.particles_anim_v_frames = 1
	mat.particles_anim_loop = false
	p.material = mat
	p.anim_speed_min = 1.0
	p.anim_speed_max = 1.0
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.direction = Vector2.UP
	p.spread = 0.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = 0.0
	p.initial_velocity_max = 0.0
	p.color = Color(1, 1, 1, 0.8)
	add_child(p)
	return p


func _make_loop(node_name: String, stream: AudioStream) -> AudioStreamPlayer:
	var ogg := stream as AudioStreamOggVorbis
	if ogg:
		ogg.loop = true
	var player := AudioStreamPlayer.new()
	player.name = node_name
	player.stream = stream
	player.bus = &"SFX"
	player.volume_db = -80.0
	add_child(player)
	return player


func _update_visuals(delta: float) -> void:
	var vp := get_viewport()
	var view := vp.get_canvas_transform().affine_inverse() * vp.get_visible_rect()
	var cover := view.grow(32.0)
	for rect: ColorRect in [_clouds_rect, _fog_rect]:
		rect.position = cover.position.floor()
		rect.size = cover.size.ceil()
	_set_overlay(_clouds_rect, clouds)
	_set_overlay(_fog_rect, fog)
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(&"player") as Node2D
	if _player:
		(_fog_rect.material as ShaderMaterial).set_shader_parameter(&"clear_center", _player.global_position + Vector2(0, -12))

	var light := clampf(rain / LIGHT_FULL, 0.0, 1.0)
	var heavy := clampf((rain - HEAVY_FROM) / (1.0 - HEAVY_FROM), 0.0, 1.0)
	# Rain falls slanted to the right: spawn a little up and left of the view so it is covered.
	for p: CPUParticles2D in [_rain_light, _rain_heavy]:
		p.global_position = view.get_center() + Vector2(-40.0, -90.0)
		p.emission_rect_extents = view.size / 2.0 + Vector2(60.0, 40.0)
	for p: CPUParticles2D in [_splash_light, _splash_heavy]:
		p.global_position = view.get_center()
		p.emission_rect_extents = view.size / 2.0
	for p: CPUParticles2D in [_rain_light, _rain_heavy, _splash_light, _splash_heavy]: # as thick at every zoom
		CameraZoom.fill(p, int(p.get_meta(&"amount")), true)
	_set_particles(_rain_light, light * (1.0 - heavy * 0.5))
	_set_particles(_rain_heavy, heavy)
	_set_particles(_splash_light, light)
	_set_particles(_splash_heavy, heavy)
	var inside := _player != null and Home.sheltered(get_tree(), _player.global_position)
	_muffle = move_toward(_muffle, 0.3 if inside else 1.0, delta * 2.0) # the rain on the roof
	light *= _muffle
	heavy *= _muffle
	_sound_light.volume_db = linear_to_db(maxf(light * (1.0 - heavy * 0.8) * 0.8, 0.0001))
	_sound_heavy.volume_db = linear_to_db(maxf(heavy * 0.9, 0.0001))
	for s: AudioStreamPlayer in [_sound_light, _sound_heavy]:
		var audible := s.volume_db > -60.0
		if audible and not s.playing:
			s.play()
		elif not audible and s.playing:
			s.stop()

	_flash_t += delta
	# A soft flicker, not a white-out: the world stays visible through it.
	var flash := 0.3 * exp(-_flash_t * 12.0)
	if _flash_t > 0.12:
		flash += 0.2 * exp(-(_flash_t - 0.12) * 8.0) # the second, longer flicker
	_flash_rect.color.a = flash if _flash_t < 1.5 else 0.0


## Home: where the roofs are (one texel a map tile), so fog and cloud shadows stay out of the rooms.
func set_roof(roof: Texture2D, map_px: Vector2) -> void:
	for rect: ColorRect in [_clouds_rect, _fog_rect]:
		if rect:
			(rect.material as ShaderMaterial).set_shader_parameter(&"roof", roof)
			(rect.material as ShaderMaterial).set_shader_parameter(&"map_size", map_px)


func _set_overlay(rect: ColorRect, amount: float) -> void:
	rect.visible = amount > 0.005
	(rect.material as ShaderMaterial).set_shader_parameter(&"amount", amount)


func _set_particles(p: CPUParticles2D, alpha: float) -> void:
	p.emitting = alpha > 0.01
	p.modulate.a = alpha


# ---------------------------------------------------------------- saving (SaveGame)


func save_state() -> Dictionary:
	return {"current": current.id if current else &"clear", "upcoming": upcoming.id if upcoming else &"overcast",
		"time_left": time_left}


func load_state(state: Dictionary) -> void:
	set_weather(state.get("current", &"clear"), true)
	time_left = float(state.get("time_left", time_left))
	upcoming = _by_id.get(state.get("upcoming", &""), upcoming)
	forecast_changed.emit(upcoming)
