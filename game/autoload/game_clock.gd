extends Node
## Global game time (autoload "GameClock"):
## - a day lasts 20 real minutes, split into 16 segments of 75 seconds;
## - each day runs Day -> Dusk -> Night; how many segments each phase gets depends on the season;
## - seasons: Spring -> Summer -> Autumn -> Winter, 14 days each (a year is 56 days, 18 h 40 min), starting in
##   Spring. From the second year on The Long Dusk comes in winter's place: no day at all, only dusk and
##   night. What a season does to the forest is in Seasons (docs/seasons.md); here is only the time;
## - segment counts are the mid-season values; near a season's start/end they shift gradually
##   toward the neighbouring season's, meeting halfway on the day the season changes.

signal segment_passed(segment: int)
signal phase_changed(phase: StringName)
signal day_passed(day: int)
signal season_changed(season: StringName)

const SEGMENT_SECONDS := 75.0
const SEGMENTS := 16
const DAY_SECONDS := SEGMENT_SECONDS * SEGMENTS
const SEASONS: Array[StringName] = [&"autumn", &"winter", &"spring", &"summer"]
const SEASON_DAYS := {&"autumn": 14, &"winter": 14, &"spring": 14, &"summer": 14, &"long_dusk": 14}
## Stands in winter's place once a whole year has gone by.
const LONG_DUSK := &"long_dusk"
## Mid-season [day, dusk, night] segments.
const SEASON_SEGMENTS := {
	&"autumn": [7, 5, 4], &"winter": [5, 4, 7], &"spring": [8, 4, 4], &"summer": [11, 2, 3],
	&"long_dusk": [0, 10, 6],
}
## Seconds the light takes to change when a phase begins.
const TRANSITION := 8.0
## How dark each phase gets (0 = full daylight, 1 = pitch black without a light source).
const PHASE_DARKNESS := Vector3(0.0, 0.5, 1.0)

## Real-time multiplier (1 = a day in 20 minutes).
@export var time_scale: float = 1.0
## Speed while the debug "time_fast" key is held.
@export var fast_forward: float = 30.0

var day: int = 1
var season: StringName = &"spring"
var day_in_season: int = 1
## Seconds since the start of the current day, 0..1200.
var elapsed: float = 0.0
## Today's [day, dusk, night] segment counts.
var segments: Vector3i = Vector3i(8, 4, 4)
var paused: bool = false
## How dark dusk is (Seasons sets it; deeper in The Long Dusk).
var dusk_darkness: float = 0.5

var _last_segment: int = -1
var _last_phase: StringName = &""


func _ready() -> void:
	segments = segments_for(season, day_in_season)
	_emit_changes()


func _process(delta: float) -> void:
	if paused:
		return
	var speed := time_scale
	if InputMap.has_action(&"time_fast") and Input.is_action_pressed(&"time_fast") and not Coop.guest():
		speed *= fast_forward
	advance(delta * speed)


## Moves time forward by real seconds (also for sleeping or tests).
func advance(seconds: float) -> void:
	elapsed += seconds
	while elapsed >= DAY_SECONDS:
		elapsed -= DAY_SECONDS
		_next_day()
	_emit_changes()


## Jumps to the start of a phase today (plus an offset in seconds). For debugging and tests.
func set_phase(phase_name: StringName, seconds_in: float = 0.0) -> void:
	elapsed = clampf(phase_start(phase_name) + seconds_in, 0.0, DAY_SECONDS - 0.001)
	_emit_changes()


## Straight to the first day of `to`, the next time it comes round, at the same hour: the days between are left
## out, so nothing grows or withers (testing, Seasons.jump_to).
func jump_to(to: StringName) -> void:
	if to in [&"winter", LONG_DUSK] and season in [&"winter", LONG_DUSK] and year() > 1:
		season = to # one stands in the other's place
	while season != to:
		_skip_season()
		if season == LONG_DUSK and to == &"winter": # (testing: a winter in a later year after all)
			season = to
	segments = segments_for(season, day_in_season)
	_emit_changes()


func _skip_season() -> void:
	day += int(SEASON_DAYS[season]) - day_in_season + 1
	day_in_season = 1
	season = _season_after(season)


## The year it is, from 1.
func year() -> int:
	return (day - 1) / 56 + 1


## What follows `this` now.
func _season_after(this: StringName) -> StringName:
	var i := SEASONS.find(&"winter" if this == LONG_DUSK else this)
	var next := SEASONS[(i + 1) % SEASONS.size()]
	return LONG_DUSK if next == &"winter" and year() > 1 else next


## To the dawn of the next season, day by day (debug: F7).
func next_season() -> void:
	var now := season
	while season == now:
		advance(DAY_SECONDS - elapsed)


## Seconds into the day at which a phase begins.
func phase_start(phase_name: StringName) -> float:
	match phase_name:
		&"dusk":
			return segments.x * SEGMENT_SECONDS
		&"night":
			return (segments.x + segments.y) * SEGMENT_SECONDS
	return 0.0


func segment() -> int:
	return int(elapsed / SEGMENT_SECONDS)


## 0..1 through the day (0 = dawn, the start of the Day phase).
func day_fraction() -> float:
	return elapsed / DAY_SECONDS


func phase() -> StringName:
	var s := segment()
	if s < segments.x:
		return &"day"
	if s < segments.x + segments.y:
		return &"dusk"
	return &"night"


func is_night() -> bool:
	return phase() == &"night"


## How much of each phase's light is showing right now (x = day, y = dusk, z = night),
## easing over TRANSITION seconds after each phase begins. Sums to 1.
func phase_weights() -> Vector3:
	if _weighed_at == elapsed and _weighed_by == segments: # (everything that shines asks, many times a frame)
		return _weights
	_weighed_at = elapsed
	_weighed_by = segments
	_weights = _weigh()
	return _weights


var _weighed_at: float = -1.0
var _weighed_by := Vector3i.ZERO
var _weights := Vector3.ZERO


func _weigh() -> Vector3:
	var cur := phase()
	var prev: StringName = {&"day": &"night", &"dusk": &"day" if segments.x > 0 else &"night", &"night": &"dusk"}[cur]
	var t := smoothstep(0.0, TRANSITION, elapsed - phase_start(cur))
	return _onehot(prev).lerp(_onehot(cur), t)


## 0 in daylight, about 0.5 at dusk, 1 at night.
func darkness() -> float:
	return phase_weights().dot(Vector3(PHASE_DARKNESS.x, dusk_darkness, PHASE_DARKNESS.z))


## [day, dusk, night] segments for a day of a season, blended toward the neighbouring seasons
## near the season's edges (halfway at the change-over, pure mid-season values in the middle).
static func segments_for(season_name: StringName, day_of_season: int) -> Vector3i:
	if season_name == LONG_DUSK: # it comes at once and goes at once
		var d: Array = SEASON_SEGMENTS[LONG_DUSK]
		return Vector3i(d[0], d[1], d[2])
	var i := SEASONS.find(season_name)
	var length: float = SEASON_DAYS[season_name]
	var cur := _segs(season_name)
	var pos := (day_of_season - 0.5) / length # 0..1 through the season
	var other: Vector3
	var t: float
	if pos < 0.5:
		other = _segs(SEASONS[(i - 1 + SEASONS.size()) % SEASONS.size()])
		t = 0.5 * (1.0 - pos / 0.5)
	else:
		other = _segs(SEASONS[(i + 1) % SEASONS.size()])
		t = 0.5 * ((pos - 0.5) / 0.5)
	var mixed := cur.lerp(other, t)
	var d := clampi(roundi(mixed.x), 1, SEGMENTS - 2)
	var n := clampi(roundi(mixed.z), 1, SEGMENTS - d - 1)
	return Vector3i(d, SEGMENTS - d - n, n)


static func _segs(season_name: StringName) -> Vector3:
	var s: Array = SEASON_SEGMENTS[season_name]
	return Vector3(s[0], s[1], s[2])


static func _onehot(phase_name: StringName) -> Vector3:
	match phase_name:
		&"dusk":
			return Vector3(0, 1, 0)
		&"night":
			return Vector3(0, 0, 1)
	return Vector3(1, 0, 0)


func _next_day() -> void:
	day += 1
	day_in_season += 1
	if day_in_season > SEASON_DAYS[season]:
		day_in_season = 1
		season = _season_after(season)
		season_changed.emit(season)
	segments = segments_for(season, day_in_season)
	day_passed.emit(day)


func _emit_changes() -> void:
	var s := segment()
	if s != _last_segment:
		_last_segment = s
		segment_passed.emit(s)
	var p := phase()
	if p != _last_phase:
		_last_phase = p
		phase_changed.emit(p)


# ---------------------------------------------------------------- saving (SaveGame)


func save_state() -> Dictionary:
	return {"day": day, "season": season, "day_in_season": day_in_season, "elapsed": elapsed,
		"day_seconds": DAY_SECONDS}


func load_state(state: Dictionary) -> void:
	day = int(state.get("day", 1))
	season = state.get("season", &"spring")
	day_in_season = clampi(int(state.get("day_in_season", 1)), 1, int(SEASON_DAYS[season])) # (seasons were longer once)
	var was_day := float(state.get("day_seconds", 480.0)) # days were 8 minutes before
	elapsed = clampf(float(state.get("elapsed", 0.0)) * DAY_SECONDS / was_day, 0.0, DAY_SECONDS - 0.001)
	segments = segments_for(season, day_in_season)
	_last_segment = -1
	_last_phase = &""
	_emit_changes()


## A new game: dawn of the first day.
func restart() -> void:
	load_state({})
