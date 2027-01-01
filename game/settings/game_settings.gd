class_name GameSettings
extends RefCounted
## Player settings kept between sessions in user://settings.cfg. Volumes are steps from 0 (muted)
## to VOLUME_STEPS (the mix as authored, 0 dB) per audio bus.

const PATH := "user://settings.cfg"
const VOLUME_STEPS := 10
const VOLUME_BUSES: Array[StringName] = [&"Music", &"SFX", &"Voices"]


## Reads the saved settings and applies them to the audio buses.
static func load_and_apply() -> void:
	var cfg := ConfigFile.new()
	cfg.load(PATH) # a missing file just leaves the defaults
	for bus in VOLUME_BUSES:
		_apply_volume(bus, int(cfg.get_value("audio", String(bus), VOLUME_STEPS)))
	ScreenMode.apply()
	FrameRate.apply()
	KeyMap.load_and_apply()


static func volume(bus: StringName) -> int:
	var i := AudioServer.get_bus_index(bus)
	if i < 0:
		return VOLUME_STEPS
	if AudioServer.is_bus_mute(i):
		return 0
	return clampi(roundi(db_to_linear(AudioServer.get_bus_volume_db(i)) * VOLUME_STEPS), 0, VOLUME_STEPS)


## Sets a bus volume (0..VOLUME_STEPS) and saves it.
static func set_volume(bus: StringName, steps: int) -> void:
	steps = clampi(steps, 0, VOLUME_STEPS)
	_apply_volume(bus, steps)
	var cfg := ConfigFile.new()
	cfg.load(PATH)
	cfg.set_value("audio", String(bus), steps)
	cfg.save(PATH)


static func _apply_volume(bus: StringName, steps: int) -> void:
	var i := AudioServer.get_bus_index(bus)
	if i < 0:
		return
	steps = clampi(steps, 0, VOLUME_STEPS)
	AudioServer.set_bus_mute(i, steps == 0)
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(float(steps) / VOLUME_STEPS, 0.0001)))


# ---------------------------------------------------------------- display

## How close the view was last time (CameraZoom).
static func zoom() -> float:
	var cfg := ConfigFile.new()
	cfg.load(PATH)
	return float(cfg.get_value("display", "zoom", 1.0))


static func set_zoom(to: float) -> void:
	var cfg := ConfigFile.new()
	cfg.load(PATH)
	cfg.set_value("display", "zoom", to)
	cfg.save(PATH)


static var _tired_vignette: int = -1 # not read yet


## A soft white round the screen's edges while he is out of stamina (Exhaustion).
static func tired_vignette() -> bool:
	if _tired_vignette < 0:
		var cfg := ConfigFile.new()
		cfg.load(PATH)
		_tired_vignette = int(bool(cfg.get_value("display", "tired_vignette", true)))
	return _tired_vignette == 1


static func set_tired_vignette(on: bool) -> void:
	_tired_vignette = int(on)
	var cfg := ConfigFile.new()
	cfg.load(PATH)
	cfg.set_value("display", "tired_vignette", on)
	cfg.save(PATH)


static var _frame_rate: int = -1 # not read yet
static var _shows_rate: int = -1


## Pictures a second (FrameRate).
static func frame_rate() -> int:
	if _frame_rate < 0:
		var cfg := ConfigFile.new()
		cfg.load(PATH)
		_frame_rate = int(cfg.get_value("display", "frame_rate", FrameRate.USUAL))
		if not _frame_rate in FrameRate.CHOICES:
			_frame_rate = FrameRate.USUAL
	return _frame_rate


static func set_frame_rate(to: int) -> void:
	_frame_rate = to
	_keep("frame_rate", to)


## Does a small number in the corner say how many there really are (RateCounter)?
static func shows_rate() -> bool:
	if _shows_rate < 0:
		var cfg := ConfigFile.new()
		cfg.load(PATH)
		_shows_rate = int(bool(cfg.get_value("display", "show_rate", false)))
	return _shows_rate == 1


static func set_shows_rate(on: bool) -> void:
	_shows_rate = int(on)
	_keep("show_rate", on)


## One of the graphics' settings (Graphics).
static func graphics(what: String, usual: int) -> int:
	var cfg := ConfigFile.new()
	cfg.load(PATH)
	return int(cfg.get_value("graphics", what, usual))


static func keep_graphics(all: Dictionary) -> void:
	var cfg := ConfigFile.new()
	cfg.load(PATH)
	for what: String in all:
		cfg.set_value("graphics", what, int(all[what]))
	cfg.save(PATH)


## Any other setting of the screen (ScreenMode).
static func display(what: String, usual: Variant) -> Variant:
	var cfg := ConfigFile.new()
	cfg.load(PATH)
	return cfg.get_value("display", what, usual)


static func _keep(what: String, value: Variant) -> void:
	var cfg := ConfigFile.new()
	cfg.load(PATH)
	cfg.set_value("display", what, value)
	cfg.save(PATH)
