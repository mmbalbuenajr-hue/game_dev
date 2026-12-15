extends Node
## Global game time (autoload "GameClock"). Drives day/night now; farming, NPC schedules
## and shops can listen to it later.

signal minute_passed(minute_of_day: int)
signal hour_passed(hour: int)
signal day_passed(day: int)
signal phase_changed(phase: StringName)

const MINUTES_PER_DAY := 24 * 60

## Game minutes that pass per real second (2.0 = a full day every 12 real minutes).
@export var minutes_per_second: float = 2.0
## Speed while the debug "time_fast" key is held.
@export var fast_forward: float = 40.0

var day: int = 1
## Minutes since midnight, 0..1440.
var time: float = 8.0 * 60.0
var paused: bool = false

var _last_minute: int = -1
var _last_hour: int = -1
var _last_phase: StringName = &""


func _process(delta: float) -> void:
	if paused:
		return
	var speed := minutes_per_second
	if InputMap.has_action(&"time_fast") and Input.is_action_pressed(&"time_fast"):
		speed *= fast_forward
	advance(delta * speed)


## Moves time forward by game minutes (also usable for sleeping or tests).
func advance(minutes: float) -> void:
	time += minutes
	while time >= MINUTES_PER_DAY:
		time -= MINUTES_PER_DAY
		day += 1
		day_passed.emit(day)
	_emit_changes()


func set_time(hour: int, minute: int = 0) -> void:
	time = clampf(hour * 60.0 + minute, 0.0, MINUTES_PER_DAY - 0.01)
	_emit_changes()


func hour() -> int:
	return int(time) / 60


func minute() -> int:
	return int(time) % 60


## 0..1 through the day (0 = midnight).
func day_fraction() -> float:
	return time / MINUTES_PER_DAY


func phase() -> StringName:
	var h := time / 60.0
	if h >= 5.0 and h < 7.0:
		return &"dawn"
	if h >= 7.0 and h < 18.0:
		return &"day"
	if h >= 18.0 and h < 20.0:
		return &"dusk"
	return &"night"


## 0 in full daylight, 1 at night, easing through dawn (05-07h) and dusk (18-20h).
func darkness() -> float:
	var h := time / 60.0
	if h < 5.0 or h >= 20.0:
		return 1.0
	if h < 7.0:
		return 1.0 - smoothstep(5.0, 7.0, h)
	if h < 18.0:
		return 0.0
	return smoothstep(18.0, 20.0, h)


func is_night() -> bool:
	return phase() == &"night"


func clock_text() -> String:
	return "%02d:%02d" % [hour(), minute()]


func _emit_changes() -> void:
	var m := int(time)
	if m != _last_minute:
		_last_minute = m
		minute_passed.emit(m)
	var h := hour()
	if h != _last_hour:
		_last_hour = h
		hour_passed.emit(h)
	var p := phase()
	if p != _last_phase:
		_last_phase = p
		phase_changed.emit(p)
