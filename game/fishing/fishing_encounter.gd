class_name FishingEncounter
extends RefCounted
## One hooked fish on the line: the Directional Resistance minigame as a pure simulation (no nodes,
## no drawing), stepped by FishingController each physics frame and by the tests and balancing tools
## (FishingAutoPlayer) headless. Deterministic for a given seed, so a co-op peer can rebuild it.
##
## The fish swims a course (its heading = the direction it pulls) inside the water and within the
## line's reach, following its FishBehavior: STRUGGLING (pulls; counter it), EXHAUSTED (lies tired:
## reel it in), DASH_WARNING -> DASHING (a sudden powerful bolt), RECOVERING (gets its strength back)
## and FINAL_STRUGGLE (a last wild fight near the end). The angler answers with a counter direction
## (WASD: opposite to the pull) and by reeling (hold LMB).
## Three separate meters: fish stamina (tired out by good counters), line tension (pull, counters,
## reeling, gear; snaps after durability seconds above critical, throws the hook after slack time
## below low) and catch progress (reeling raises it, an unopposed fish takes it back; 1 = landed,
## 0 = it ran off with the line).

enum State { STRUGGLING, EXHAUSTED, DASH_WARNING, DASHING, RECOVERING, FINAL_STRUGGLE }
enum Result { NONE, CAUGHT, LINE_BROKE, ESCAPED }
const STATE_NAMES := ["Struggling", "Exhausted", "Dash warning", "Dashing", "Recovering", "Final struggle"]
## Compass names of the 8 pull directions, index 0 = east, clockwise on screen (y down).
const DIR_NAMES := ["east", "south-east", "south", "south-west", "west", "north-west", "north", "north-east"]

var fish: FishData
var behavior: FishBehavior
var rules: FishingRules
var rod: FishingRodData
var line: FishingLineData
var hook: FishingHookData

var state: State = State.STRUGGLING
var result: Result = Result.NONE
var time: float = 0.0 ## seconds since the hook was set
var state_left: float = 0.0 ## seconds left in a timed state
var stamina: float = 0.0
var max_stamina: float = 1.0
var tension: float = 0.3
var progress: float = 0.2
var critical_time: float = 0.0 ## seconds spent above critical (eases off below it)
var slack_time: float = 0.0
var position: Vector2 ## the fish (world)
var heading: float = 0.0 ## radians: where it swims, which is where it pulls
var origin: Vector2 ## the rod tip / his feet (world)
var start_distance: float = 60.0
var land_distance: float = 16.0
var pull_index: int = 0 ## displayed pull direction (0..7, see DIR_NAMES), with hysteresis
var input_quality: float = 0.0 ## last counter: 1 good, 0.5 close, 0 none, -0.5 / -1 wrong
var reeling: bool = false
var pull_multiplier: float = 1.0 ## debug: x the fish's pull
var stamina_multiplier: float = 1.0 ## debug: x the fish's stamina (set before start())
var final_done: bool = false
var events: Array[StringName] = [] ## what happened in the last step (FX and sound): see step()

var _target: float = 0.0 ## course it is turning toward
var _course_left: float = 0.0
var _pattern: FishBehavior.Pattern = FishBehavior.Pattern.WANDER
var _circle_dir: float = 1.0
var _zig: float = 1.0
var _dash_cooldown: float = 0.0
var _speed: float = 0.0
var _rng := RandomNumberGenerator.new()
var _is_water: Callable ## (Vector2) -> bool; anything goes when empty
var _forced_state: int = -1


## Sets up the fight. `water` tells where the fish may swim. `seed_value` 0 = random.
func start(fish_data: FishData, fishing_rules: FishingRules, rod_data: FishingRodData, at: Vector2, rod_origin: Vector2,
		water: Callable = Callable(), seed_value: int = 0, line_data: FishingLineData = null,
		hook_data: FishingHookData = null) -> void:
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
	_is_water = water
	position = at
	origin = rod_origin
	start_distance = maxf(at.distance_to(rod_origin), rules.land_distance + 8.0)
	land_distance = _land_distance()
	progress = rules.start_progress
	max_stamina = maxf(behavior.stamina * stamina_multiplier, 0.1)
	stamina = max_stamina
	tension = 0.35
	heading = (at - rod_origin).angle()
	_target = heading
	_pattern = behavior.pattern
	_circle_dir = 1.0 if _rng.randf() < 0.5 else -1.0
	_dash_cooldown = 1.2
	_set_state(State.STRUGGLING)
	_new_course()
	pull_index = _dir_index(heading)


## How close the fish gets before it is landed: the water's edge between him and the fish.
func _land_distance() -> float:
	if not _is_water.is_valid():
		return rules.land_distance
	var dir := (position - origin).normalized()
	var d := 0.0
	while d < start_distance:
		if bool(_is_water.call(origin + dir * d)):
			return maxf(d + 4.0, rules.land_distance)
		d += 2.0
	return rules.land_distance


func is_over() -> bool:
	return result != Result.NONE


## One step. `counter`: his WASD direction (zero = none; any length), `reel`: LMB held.
## Events this step: state_<name> on entering a state, dash_warning, dash, final, exhausted,
## recovered, splash, jump, critical (entered), slack (entered), caught, line_broke, escaped.
func step(delta: float, counter: Vector2, reel: bool) -> void:
	events.clear()
	if is_over() or delta <= 0.0:
		return
	time += delta
	reeling = reel
	_update_state(delta)
	_steer(delta)
	var pull := pull_force()
	input_quality = counter_quality(counter)
	_update_tension(delta, pull, reel)
	_update_stamina(delta, reel)
	_update_progress(delta, pull, reel)
	_move(delta)
	_show(delta, pull)
	if progress >= 1.0:
		progress = 1.0
		_end(Result.CAUGHT)
	elif progress <= 0.0:
		progress = 0.0
		_end(Result.ESCAPED)
	elif critical_time >= line.durability:
		_end(Result.LINE_BROKE)
	elif slack_time >= rules.slack_escape_time * (1.0 + hook.hold):
		_end(Result.ESCAPED)


func _end(how: Result) -> void:
	result = how
	events.append([&"none", &"caught", &"line_broke", &"escaped"][how])


# ------------------------------------------------------------------ states

func _set_state(s: State) -> void:
	state = s
	events.append(StringName("state_" + String(STATE_NAMES[s]).to_snake_case()))
	match s:
		State.EXHAUSTED:
			state_left = behavior.exhausted_time
			events.append(&"exhausted")
		State.RECOVERING:
			state_left = behavior.recover_time
		State.DASH_WARNING:
			state_left = behavior.dash_warning
			events.append(&"dash_warning")
		State.DASHING:
			state_left = behavior.dash_time
			events.append(&"dash")
		State.FINAL_STRUGGLE:
			state_left = behavior.final_time
			stamina = maxf(stamina, max_stamina * behavior.final_stamina)
			events.append(&"final")
		_:
			state_left = 0.0


## Debug: holds the fish in one state (−1 releases it).
func force_state(s: int) -> void:
	_forced_state = s
	if s >= 0 and s != state:
		if s == State.DASH_WARNING:
			_target = _dash_course()
		_set_state(s as State)


func _update_state(delta: float) -> void:
	_dash_cooldown = maxf(_dash_cooldown - delta, 0.0)
	if _forced_state >= 0:
		state_left = maxf(state_left, 1.0)
		if state != _forced_state:
			_set_state(_forced_state as State)
		return
	if state_left > 0.0:
		state_left -= delta
	match state:
		State.STRUGGLING:
			if stamina <= 0.0:
				_set_state(State.EXHAUSTED)
			elif behavior.final_struggle and not final_done and progress >= behavior.final_at:
				final_done = true
				_set_state(State.FINAL_STRUGGLE)
		State.EXHAUSTED:
			if state_left <= 0.0:
				if behavior.recovers:
					_set_state(State.RECOVERING)
				else:
					stamina = max_stamina * behavior.refill_fraction
					_set_state(State.STRUGGLING)
					_new_course()
				events.append(&"recovered")
			elif behavior.final_struggle and not final_done and progress >= behavior.final_at:
				final_done = true
				_set_state(State.FINAL_STRUGGLE)
		State.RECOVERING:
			if state_left <= 0.0:
				stamina = maxf(stamina, max_stamina * behavior.refill_fraction)
				_set_state(State.STRUGGLING)
				_new_course()
		State.DASH_WARNING:
			if state_left <= 0.0:
				_set_state(State.DASHING)
		State.DASHING:
			if state_left <= 0.0:
				_dash_cooldown = behavior.dash_cooldown
				_set_state(State.STRUGGLING)
				_new_course()
		State.FINAL_STRUGGLE:
			if state_left <= 0.0 or stamina <= 0.0:
				stamina = 0.0
				_set_state(State.EXHAUSTED)


# ------------------------------------------------------------------ swimming

## Pulling power right now (line units, before the line's strength).
func pull_force() -> float:
	var p := behavior.pull_strength * pull_multiplier
	match state:
		State.EXHAUSTED:
			return p * 0.12
		State.RECOVERING:
			return p * 0.45
		State.DASH_WARNING:
			return p * 0.7
		State.DASHING:
			return p * behavior.dash_power
		State.FINAL_STRUGGLE:
			return p * behavior.final_power
	return p


func _turn_rate() -> float:
	var r := deg_to_rad(behavior.turn_rate)
	match state:
		State.FINAL_STRUGGLE:
			return r * 1.6
		State.DASH_WARNING:
			return r * 3.0 # it swings round to bolt
		State.EXHAUSTED:
			return r * 0.3
	return r


func _steer(delta: float) -> void:
	var fighting := state == State.STRUGGLING or state == State.FINAL_STRUGGLE or state == State.RECOVERING
	if fighting:
		_course_left -= delta * (1.8 if state == State.FINAL_STRUGGLE else 1.0)
		if _course_left <= 0.0:
			if state == State.STRUGGLING and behavior.dash_chance > 0.0 and _dash_cooldown <= 0.0 \
					and _rng.randf() < behavior.dash_chance:
				_target = _dash_course()
				_set_state(State.DASH_WARNING)
			else:
				_new_course()
	elif state == State.EXHAUSTED:
		_course_left -= delta
		if _course_left <= 0.0:
			_course_left = 1.5
			_target = heading + _rng.randf_range(-0.6, 0.6)
	# Keep out of the bank: if the way ahead is dry, choose the nearest course that is open water.
	if not _water_ahead(heading, 12.0):
		_target = _open_course()
	heading = rotate_toward(heading, _target, _turn_rate() * delta)
	pull_index = _hysteresis_index(heading, pull_index)


## A new course by the fish's pattern, mostly away from the angler.
func _new_course() -> void:
	_course_left = _rng.randf_range(behavior.turn_interval.x, behavior.turn_interval.y)
	if behavior.alt_pattern_chance > 0.0 and _rng.randf() < behavior.alt_pattern_chance:
		_pattern = behavior.alt_pattern
	else:
		_pattern = behavior.pattern
	var away := (position - origin).angle()
	var spread := deg_to_rad(behavior.course_spread)
	match _pattern:
		FishBehavior.Pattern.ZIGZAG:
			_zig = -_zig
			_target = away + _zig * _rng.randf_range(0.45, 0.85) * maxf(spread, deg_to_rad(80.0))
			_course_left *= 0.7
		FishBehavior.Pattern.CIRCLE:
			if _rng.randf() < 0.25:
				_circle_dir = -_circle_dir
			_target = heading + _circle_dir * _rng.randf_range(0.8, 1.4)
		FishBehavior.Pattern.DART:
			_target = away + _rng.randf_range(-spread, spread)
			_course_left *= 1.3
		FishBehavior.Pattern.DIVE:
			_target = away + _rng.randf_range(-0.35, 0.35) * spread
			_course_left *= 1.2
		_:
			_target = away + _rng.randf_range(-spread, spread)
	if not _water_ahead(_target, 16.0):
		_target = _open_course(_target)


## Where a dash goes: hard away or across, wherever there is room.
func _dash_course() -> float:
	var away := (position - origin).angle()
	var best := away
	for i in 8:
		var a := away + _rng.randf_range(-1.6, 1.6)
		if _water_ahead(a, 28.0):
			return a
	return best


func _water_ahead(angle: float, distance: float) -> bool:
	if not _is_water.is_valid():
		return true
	var dir := Vector2.from_angle(angle)
	return bool(_is_water.call(position + dir * distance)) and bool(_is_water.call(position + dir * distance * 0.5))


## The open course nearest `want` (default: its heading).
func _open_course(want: float = INF) -> float:
	var base := heading if want == INF else want
	for k in range(1, 13):
		for s in [1.0, -1.0]:
			var a: float = base + s * k * deg_to_rad(20.0)
			if _water_ahead(a, 14.0):
				return a
	return base + PI


func _swim_speed() -> float:
	var s := behavior.swim_speed
	match state:
		State.EXHAUSTED:
			return s * 0.2
		State.RECOVERING:
			return s * 0.45
		State.DASH_WARNING:
			return s * 0.5
		State.DASHING:
			return s * 2.4
		State.FINAL_STRUGGLE:
			return s * 1.4
	return s


## Leash: the most line out at this progress (start distance at the hook-set, more as it pulls away).
func line_length() -> float:
	var span := maxf(start_distance - land_distance, 4.0)
	return land_distance + span * (1.0 - progress) / maxf(1.0 - rules.start_progress, 0.05)


func _move(delta: float) -> void:
	_speed = move_toward(_speed, _swim_speed(), 60.0 * delta)
	var next := position + Vector2.from_angle(heading) * _speed * delta
	var to := next - origin
	var leash := line_length()
	if to.length() > leash:
		next = origin + to.normalized() * leash # held by the line (or pulled in by the reel)
	if _is_water.is_valid() and not bool(_is_water.call(next)):
		# Dry there: slide along the bank, or come in along the line to the nearest water.
		var slide := position + (next - position).project(Vector2.from_angle(heading).orthogonal())
		if bool(_is_water.call(slide)) and (slide - origin).length() <= leash + 0.5:
			next = slide
		else:
			next = _nearest_water_on_line(next)
	position = next


func _nearest_water_on_line(want: Vector2) -> Vector2:
	var dir := (want - origin).normalized()
	var d := (want - origin).length()
	var step := 2.0
	while d < start_distance * 3.0:
		var at := origin + dir * d
		if bool(_is_water.call(at)):
			return at
		d += step
	return position


# ------------------------------------------------------------------ meters

## His counter, scored against the displayed pull direction's opposite: 1 within the tolerance,
## 0.5 a little off, −0.5 across it, −1 with the fish; 0 with no input.
func counter_quality(counter: Vector2) -> float:
	if counter.length() < 0.2:
		return 0.0
	var want := Vector2.from_angle(heading + PI)
	var off := rad_to_deg(absf(counter.angle_to(want)))
	var tol := rules.counter_tolerance + rod.tolerance_bonus
	if off <= tol:
		return 1.0
	if off <= tol + rules.partial_margin:
		return 0.5
	if off < 110.0:
		return -0.5
	return -1.0


## Whether the fish fights the line in this state (counters matter, pulling away costs progress).
func is_fighting() -> bool:
	return state == State.STRUGGLING or state == State.DASHING or state == State.FINAL_STRUGGLE \
		or state == State.DASH_WARNING


func tension_zone() -> int: ## 0 slack, 1 optimal, 2 high, 3 critical
	if tension < rules.low_tension:
		return 0
	if tension >= rules.critical_tension:
		return 3
	if tension >= lerpf(rules.low_tension, rules.critical_tension, 0.82):
		return 2
	return 1


func _update_tension(delta: float, pull: float, reel: bool) -> void:
	var p := pull / maxf(line.strength, 0.1)
	var q := input_quality
	var target: float
	var good := rules.counter_tension_base + rules.counter_tension_per_pull * p
	var free := rules.free_tension_base + rules.free_tension_per_pull * p
	var wrong := rules.wrong_tension_base + rules.wrong_tension_per_pull * p
	if not is_fighting():
		# Tired or resting: the line hangs slack unless he reels.
		target = 0.08 + 0.25 * p + (rules.tired_reel_tension * rod.reel_speed if reel else 0.0)
		if q < 0.0:
			target += 0.1
	else:
		if q >= 1.0:
			target = good
		elif q > 0.0:
			target = lerpf(free, good, q)
		elif q == 0.0:
			target = free
		else:
			target = lerpf(free, wrong, -q)
		if reel:
			target += rules.reel_tension * rod.reel_speed * (1.0 + 0.4 * p)
	# A fish running out against a short line pulls it tight too.
	if (position - origin).length() >= line_length() - 1.0 and is_fighting():
		target += 0.06
	target += _rng.randf_range(-0.02, 0.02)
	var rise := rules.tension_rise / maxf(rod.flexibility, 0.3)
	if target > tension:
		tension = minf(tension + rise * delta, target)
	else:
		tension = maxf(tension - line.tension_recovery * delta, target)
	tension = clampf(tension, 0.0, 1.2)
	var zone := tension_zone()
	if zone == 3:
		if critical_time == 0.0:
			events.append(&"critical")
		critical_time += delta
	else:
		critical_time = maxf(critical_time - delta * 1.5, 0.0)
	if zone == 0:
		if slack_time == 0.0:
			events.append(&"slack")
		slack_time += delta * (0.5 if state == State.EXHAUSTED else 1.0)
	else:
		slack_time = maxf(slack_time - delta * 2.0, 0.0)


func _update_stamina(delta: float, reel: bool) -> void:
	match state:
		State.STRUGGLING, State.DASHING, State.FINAL_STRUGGLE, State.DASH_WARNING:
			if input_quality > 0.0:
				var zone_mult := [0.5, 1.0, 1.15, 0.6][tension_zone()] as float
				stamina -= input_quality * rod.counter_effectiveness * zone_mult * delta
			if reel and input_quality > 0.0:
				stamina -= 0.2 * delta # hauling on it tires it a little more
			stamina = maxf(stamina, 0.0)
		State.RECOVERING:
			stamina = minf(stamina + behavior.recover_rate * delta, max_stamina)


func _update_progress(delta: float, pull: float, reel: bool) -> void:
	var rate := rod.reel_speed / maxf(behavior.reel_resistance, 0.2)
	if reel:
		var share := 0.0
		match state:
			State.EXHAUSTED:
				share = 1.0
			State.RECOVERING:
				share = 0.55
			State.STRUGGLING, State.FINAL_STRUGGLE:
				share = rules.struggle_reel_share if input_quality >= 1.0 else 0.0
		if tension_zone() == 3:
			share *= 0.5
		progress += rate * share * delta
	if is_fighting() or state == State.RECOVERING:
		var away := behavior.pull_away * (pull / maxf(behavior.pull_strength * pull_multiplier, 0.01))
		if input_quality >= 1.0:
			away = 0.0
		elif input_quality > 0.0:
			away *= 0.5
		elif input_quality < 0.0:
			away *= 1.3
		if state == State.RECOVERING:
			away *= 0.3
		progress -= away * (1.0 - hook.hold * 0.5) * delta


func _show(delta: float, pull: float) -> void:
	var hard := state == State.DASHING or state == State.FINAL_STRUGGLE
	if (is_fighting() or hard) and _rng.randf() < behavior.splash_chance * delta * (2.0 if hard else 1.0) * (pull / maxf(behavior.pull_strength, 0.05)):
		events.append(&"splash")
	if hard and behavior.jump_chance > 0.0 and _rng.randf() < behavior.jump_chance * delta * 0.6:
		events.append(&"jump")


# ------------------------------------------------------------------ directions

static func _dir_index(angle: float) -> int:
	return posmod(int(round(angle / (PI / 4.0))), 8)


## Pull direction for display: changes only once the heading is well into the next sector.
static func _hysteresis_index(angle: float, current: int) -> int:
	var centre := current * PI / 4.0
	if absf(angle_difference(angle, centre)) <= PI / 8.0 + deg_to_rad(6.0):
		return current
	return _dir_index(angle)


## The displayed pull as a unit vector (one of 8 directions).
func pull_vector() -> Vector2:
	return Vector2.from_angle(pull_index * PI / 4.0)


## The counter he should press (opposite the pull), as a unit vector.
func counter_vector() -> Vector2:
	return -pull_vector()


## Keys for a direction: "S+A" etc. (W up, S down, A left, D right).
static func keys_for(dir: Vector2) -> String:
	var parts: Array[String] = []
	if dir.y < -0.3:
		parts.append("W")
	elif dir.y > 0.3:
		parts.append("S")
	if dir.x < -0.3:
		parts.append("A")
	elif dir.x > 0.3:
		parts.append("D")
	return "+".join(parts)


## "LEFT", "UP-LEFT"... for a direction.
static func words_for(dir: Vector2) -> String:
	var parts: Array[String] = []
	if dir.y < -0.3:
		parts.append("UP")
	elif dir.y > 0.3:
		parts.append("DOWN")
	if dir.x < -0.3:
		parts.append("LEFT")
	elif dir.x > 0.3:
		parts.append("RIGHT")
	return "-".join(parts)


## A snapshot of what others need to draw this fight (co-op: sent to the other players).
func visual_state() -> Dictionary:
	return {"state": state, "position": position, "heading": heading, "tension": tension, "progress": progress,
		"stamina": stamina / max_stamina, "pull": pull_index, "result": result}
