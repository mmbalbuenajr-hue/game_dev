class_name FishingEncounter
extends RefCounted
## One hooked fish: the Timing-Based Reeling minigame as a pure simulation (no nodes, no drawing),
## stepped by FishingController every physics frame and by the tests and the balance check
## (FishingAutoPlayer) headless. Everything runs on delta time, so it plays the same at any frame
## rate, and it is deterministic for a seed (a co-op peer can rebuild it).
##
## A needle runs round a ring; one or more success zones (each with a smaller perfect zone in its
## middle) sit on it. A reel (LMB) scores where the needle is: PERFECT inside a perfect zone, GOOD in
## a success zone, MISS elsewhere. Then the zones move to a new spot ahead of the needle, and clicks
## are ignored for input_recovery seconds (no spamming).
## Catch progress: Perfect +30%, Good +20%, Miss −10% (rules; x the fish's progress_scale and the
## rod). 100% = landed. Perfect streaks add progress (2), tension relief (3) and efficiency (4+).
## Line tension: the fish strains it every second (its strain / the line's strength, less the line's
## own recovery); a Miss adds miss_tension, Good and Perfect take some off. At full tension a warning
## runs for the line's break_warning seconds, then it snaps unless a good reel eases it. Leave the
## fish alone for idle_escape seconds and it slips off the hook.
## The fish's FishBehavior phases shape the needle: speed, gradual acceleration / slowing, surprise
## speed-ups, slow-downs, reversals and pauses (each announced warning_time ahead), moving,
## shrinking and multiple zones, and a final challenge (clear every zone).

enum Result { NONE, CAUGHT, LINE_BROKE, ESCAPED }
enum Reel { PERFECT, GOOD, MISS }
enum Surprise { NONE, SPEED_UP, SLOW_DOWN, REVERSE, PAUSE }
const REEL_NAMES := ["PERFECT!", "GOOD!", "MISS!"]
const SURPRISE_NAMES := ["", "speed_up", "slow_down", "reverse", "pause"]

var fish: FishData
var behavior: FishBehavior
var rules: FishingRules
var rod: FishingRodData
var line: FishingLineData
var hook: FishingHookData

var result: Result = Result.NONE
var time: float = 0.0
var angle: float = 0.0 ## the needle, degrees clockwise from the top
var direction: float = 1.0 ## eased between 1 (clockwise) and −1 during a reversal
var zones: Array[Dictionary] = [] ## {center, origin, width, perfect, age, osc}
var progress: float = 0.0
var tension: float = 0.0
var full_time: float = 0.0 ## seconds at full tension (snaps at the line's break_warning)
var idle: float = 0.0 ## seconds since the last reel
var cooldown: float = 0.0
var streak: int = 0
var phase_index: int = 0
var phase: FishTimingPhase
var warning: Surprise = Surprise.NONE ## announced, about to happen
var warning_left: float = 0.0
var paused_left: float = 0.0
var struggle_left: float = 0.0
var last_reel: int = -1 ## Reel of the last click
var successes: int = 0
var perfects: int = 0
var misses: int = 0
var events: Array[StringName] = [] ## what happened in the last step / reel (FX, sound, HUD)
## Debug: x the needle's speed, x zone widths, x perfect widths.
var debug_speed: float = 1.0
var debug_zone: float = 1.0
var debug_perfect: float = 1.0

var _base_speed: float = 150.0
var _speed_mult: float = 1.0
var _speed_target: float = 1.0
var _change_time: float = 0.4
var _spell_left: float = 0.0 ## a speed change wears off after this
var _dir_target: float = 1.0
var _next_surprise: float = 3.0
var _rng := RandomNumberGenerator.new()
var _forced: Surprise = Surprise.NONE


func start(fish_data: FishData, fishing_rules: FishingRules, rod_data: FishingRodData, seed_value: int = 0,
		line_data: FishingLineData = null, hook_data: FishingHookData = null) -> void:
	fish = fish_data
	behavior = fish.behavior if fish.behavior else FishBehavior.new()
	rules = fishing_rules if fishing_rules else FishingRules.new()
	rod = rod_data if rod_data else FishingRodData.new()
	line = line_data if line_data else (rod.line if rod.line else FishingLineData.new())
	hook = hook_data if hook_data else (rod.hook if rod.hook else FishingHookData.new())
	if seed_value != 0:
		_rng.seed = seed_value
	else:
		_rng.randomize()
	angle = _rng.randf() * 360.0
	_enter_phase(_phase_index_at(0.0), false)


func is_over() -> bool:
	return result != Result.NONE


# ------------------------------------------------------------------ phases

func _phase_index_at(p: float) -> int:
	var best := -1
	for i in behavior.phases.size():
		var ph := behavior.phases[i]
		if ph and p >= ph.from_progress and (best < 0 or ph.from_progress >= behavior.phases[best].from_progress):
			best = i
	return best


func _enter_phase(index: int, announce: bool = true) -> void:
	phase_index = index
	phase = behavior.phases[index] if index >= 0 and index < behavior.phases.size() else FishTimingPhase.new()
	_base_speed = phase.speed
	_speed_target = 1.0
	_spell_left = 0.0
	warning = Surprise.NONE
	_next_surprise = _rng.randf_range(phase.event_interval.x, phase.event_interval.y)
	_place_zones()
	if announce:
		events.append(&"phase")


## The needle's angular speed right now (degrees / s, with its direction; 0 while paused).
func angular_velocity() -> float:
	if paused_left > 0.0:
		return 0.0
	var s := clampf(_base_speed, phase.min_speed, phase.max_speed) * _speed_mult * debug_speed
	if struggle_left > 0.0:
		s *= behavior.struggle_speed
	return s * direction


# ------------------------------------------------------------------ zones

func _place_zones() -> void:
	zones.clear()
	var n := phase.zone_count
	var first := angle + _dir_sign() * _rng.randf_range(rules.zone_ahead.x, rules.zone_ahead.y)
	for i in n:
		var c := fposmod(first + i * 360.0 / (n + 0.6) * _dir_sign(), 360.0)
		zones.append({"center": c, "origin": c, "age": 0.0, "osc": _rng.randf() * TAU, "width": 0.0, "perfect": 0.0})
	_size_zones()


func _dir_sign() -> float:
	return 1.0 if _dir_target >= 0.0 else -1.0


func _size_zones() -> void:
	for z in zones:
		var shrink := maxf(1.0 - phase.zone_shrink * float(z["age"]), phase.zone_min_scale) if phase.zone_shrink > 0.0 else 1.0
		var w := phase.zone_width * rod.zone_size_multiplier * debug_zone * shrink
		z["width"] = clampf(w, 4.0, 300.0)
		z["perfect"] = minf(phase.perfect_width * rod.zone_size_multiplier * debug_perfect * shrink, float(z["width"]))


## Signed degrees from a to b, −180..180.
static func diff(a: float, b: float) -> float:
	return fposmod(b - a + 180.0, 360.0) - 180.0


# ------------------------------------------------------------------ step

func step(delta: float) -> void:
	events.clear()
	if is_over() or delta <= 0.0:
		return
	time += delta
	cooldown = maxf(cooldown - delta, 0.0)
	idle += delta
	struggle_left = maxf(struggle_left - delta, 0.0)
	paused_left = maxf(paused_left - delta, 0.0)
	var want := _phase_index_at(progress)
	if want != phase_index:
		_enter_phase(want)
	_base_speed = clampf(_base_speed + phase.acceleration * delta, phase.min_speed, phase.max_speed)
	_surprises(delta)
	_speed_mult += (_speed_target - _speed_mult) * clampf(delta / maxf(_change_time, 0.05) * 3.0, 0.0, 1.0)
	direction = move_toward(direction, _dir_target, delta * 8.0) # a reversal swings through in 0.25 s
	angle = fposmod(angle + angular_velocity() * delta, 360.0)
	for z in zones:
		z["age"] = float(z["age"]) + delta
		if phase.zone_move_range > 0.0 and phase.zone_move_speed > 0.0:
			var w := deg_to_rad(phase.zone_move_speed / phase.zone_move_range)
			z["center"] = fposmod(float(z["origin"]) + phase.zone_move_range * sin(float(z["osc"]) + float(z["age"]) * w), 360.0)
	_size_zones()
	_update_tension(delta)
	if _rng.randf() < behavior.splash_chance * delta * (2.0 if struggle_left > 0.0 else 1.0):
		events.append(&"splash")
	if idle >= rules.idle_escape * (1.0 + hook.escape_resistance):
		_end(Result.ESCAPED)


func _surprises(delta: float) -> void:
	if warning != Surprise.NONE:
		warning_left -= delta
		if warning_left <= 0.0:
			_apply(warning)
			warning = Surprise.NONE
		return
	if _spell_left > 0.0:
		_spell_left -= delta
		if _spell_left <= 0.0:
			_speed_target = 1.0
	if not phase.has_surprises() and _forced == Surprise.NONE:
		return
	_next_surprise -= delta
	if _next_surprise > 0.0 and _forced == Surprise.NONE:
		return
	_next_surprise = _rng.randf_range(phase.event_interval.x, phase.event_interval.y)
	var kind := _forced if _forced != Surprise.NONE else _pick_surprise()
	_forced = Surprise.NONE
	if kind == Surprise.NONE:
		return
	warning = kind
	warning_left = phase.warning_time
	events.append(StringName("warn_" + SURPRISE_NAMES[kind]))


func _pick_surprise() -> Surprise:
	var weights := [phase.speed_up_weight, phase.slow_down_weight, phase.reverse_weight, phase.pause_weight]
	var total := 0.0
	for w: float in weights:
		total += w
	var roll := _rng.randf() * total
	for i in weights.size():
		roll -= weights[i]
		if roll <= 0.0 and weights[i] > 0.0:
			return (i + 1) as Surprise
	return Surprise.NONE


func _apply(kind: Surprise) -> void:
	events.append(StringName(SURPRISE_NAMES[kind]))
	_change_time = phase.change_time
	match kind:
		Surprise.SPEED_UP:
			_speed_target = _rng.randf_range(phase.speed_change.x, phase.speed_change.y)
			_spell_left = _rng.randf_range(1.5, 3.0)
		Surprise.SLOW_DOWN:
			_speed_target = 1.0 / _rng.randf_range(phase.speed_change.x, phase.speed_change.y)
			_spell_left = _rng.randf_range(1.5, 3.0)
		Surprise.REVERSE:
			_dir_target = -_dir_target
		Surprise.PAUSE:
			paused_left = _rng.randf_range(phase.pause_time.x, phase.pause_time.y)


## Debug: this surprise next (announced as usual).
func force_surprise(kind: Surprise) -> void:
	_forced = kind


func _update_tension(delta: float) -> void:
	var drift := behavior.strain / maxf(line.strength, 0.1) - line.tension_recovery
	if struggle_left > 0.0:
		drift += behavior.strain
	tension = clampf(tension + drift * delta, 0.0, 1.0)
	if tension >= 1.0:
		if full_time == 0.0:
			events.append(&"max_tension")
		full_time += delta
		if full_time >= line.break_warning:
			_end(Result.LINE_BROKE)
	else:
		full_time = 0.0


func _end(how: Result) -> void:
	if result != Result.NONE:
		return
	result = how
	events.append([&"none", &"caught", &"line_broke", &"escaped"][how])


# ------------------------------------------------------------------ reeling

## LMB: scores the needle at `ahead_seconds` past the last step (the time since it, so the click is
## judged where the player saw the needle). Returns the Reel, or −1 while recovering from the last.
func reel(ahead_seconds: float = 0.0) -> int:
	if is_over() or cooldown > 0.0:
		return -1
	events.clear()
	var at := angle_at(ahead_seconds)
	cooldown = rules.input_recovery
	idle = 0.0
	var hit := -1
	var best := INF
	for i in zones.size():
		var d := absf(diff(at, float(zones[i]["center"])))
		if d <= float(zones[i]["width"]) * 0.5 and d < best:
			best = d
			hit = i
	var outcome: Reel
	if hit < 0:
		outcome = Reel.MISS
	elif best <= float(zones[hit]["perfect"]) * 0.5:
		outcome = Reel.PERFECT
	else:
		outcome = Reel.GOOD
	_score(outcome, hit)
	return outcome


## Debug / tests: score a reel as if it landed this way.
func force_reel(outcome: Reel) -> void:
	if is_over():
		return
	events.clear()
	cooldown = rules.input_recovery
	idle = 0.0
	_score(outcome, 0 if outcome != Reel.MISS and not zones.is_empty() else -1)


func _score(outcome: Reel, zone: int) -> void:
	last_reel = outcome
	var gain := 0.0
	var relief := 0.0
	var scale := behavior.progress_scale * rod.progress_multiplier
	match outcome:
		Reel.PERFECT:
			streak += 1
			perfects += 1
			successes += 1
			gain = rules.perfect_progress
			relief = rules.perfect_tension_relief
			if streak == 2:
				gain += rules.streak2_progress
				events.append(&"streak2")
			if streak >= 3:
				relief += rules.streak3_relief
				events.append(&"streak3")
			if streak >= 4:
				gain *= 1.0 + minf(rules.streak_efficiency_step * (streak - 3), rules.streak_efficiency_cap)
			events.append(&"perfect")
		Reel.GOOD:
			streak = 0
			successes += 1
			gain = rules.good_progress
			relief = rules.good_tension_relief
			events.append(&"good")
		Reel.MISS:
			streak = 0
			misses += 1
			progress = maxf(progress + rules.miss_progress * (1.0 - hook.escape_resistance), 0.0)
			tension = minf(tension + rules.miss_tension * behavior.miss_power * (1.0 - line.miss_resistance), 1.0)
			struggle_left = rules.struggle_time
			events.append(&"miss")
			if _rng.randf() < behavior.leap_chance:
				events.append(&"leap")
	if outcome != Reel.MISS:
		tension = maxf(tension - relief, 0.0)
		if tension < 1.0:
			full_time = 0.0
	if phase.clear_all_zones:
		# The final challenge: every zone must be hit; a miss brings them all back.
		if outcome == Reel.MISS:
			_place_zones()
		elif zone >= 0 and zone < zones.size():
			zones.remove_at(zone)
			events.append(&"zone_cleared")
			if zones.is_empty():
				progress = 1.0
				_end(Result.CAUGHT)
		return
	progress = minf(progress + gain * scale, 1.0)
	if progress >= 1.0:
		_end(Result.CAUGHT)
		return
	_place_zones()


# ------------------------------------------------------------------ helpers for the HUD

## The needle where it is drawn: `ahead_seconds` past the last step.
func angle_at(ahead_seconds: float) -> float:
	return fposmod(angle + angular_velocity() * clampf(ahead_seconds, 0.0, 0.05), 360.0)


func is_struggling() -> bool:
	return struggle_left > 0.0


func is_slipping() -> bool:
	return idle >= rules.idle_grace


func escape_left() -> float:
	return maxf(rules.idle_escape * (1.0 + hook.escape_resistance) - idle, 0.0)


## A snapshot of what others need to draw this fight (co-op: sent to the other players).
func visual_state() -> Dictionary:
	return {"angle": angle, "direction": direction, "zones": zones.duplicate(true), "progress": progress,
		"tension": tension, "streak": streak, "warning": warning, "result": result}
