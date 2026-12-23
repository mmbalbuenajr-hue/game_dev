class_name FishingAutoPlayer
extends RefCounted
## A pretend angler for the reeling minigame: aims each click at a zone's middle, off by a timing
## error drawn per attempt and fooled for a moment by sudden changes (its skill). Used by the debug panel (simulate good or bad play)
## and by the balance check, which plays every species many times (tests/fishing_balance.gd).

enum Skill { PERFECT, SKILLED, CLUMSY, WRONG, IDLE }
const SKILL_NAMES := ["Perfect", "Skilled", "Clumsy", "Wrong", "Idle"]

var skill: Skill = Skill.SKILLED
## Spread of its timing error, seconds (one standard deviation).
var timing_error: float = 0.03
## Seconds it takes to take in a change of the needle's speed or direction (0: sees it at once).
var perception: float = 0.3
var _seen: float = 0.0 ## the needle's speed as it judges it
var _click_at: float = INF ## when it will click (committed)
var _clock: float = 0.0
var _rng := RandomNumberGenerator.new()


func _init(how: Skill = Skill.SKILLED, seed_value: int = 0) -> void:
	skill = how
	timing_error = [0.0, 0.035, 0.07, 0.0, 0.0][how]
	perception = [0.02, 0.3, 0.45, 0.3, 0.3][how]
	if seed_value != 0:
		_rng.seed = seed_value
	else:
		_rng.randomize()


## Whether it clicks this step. Like a person, it judges the needle's speed from what it has been
## seeing (seen_speed eases toward the real one over `perception` seconds), commits to a click
## time when the needle is ~0.35 s from a zone's middle, and clicks then, off by its timing error.
## So a sudden speed-up, reversal or pause after it has committed can make it miss.
func decide(enc: FishingEncounter, delta: float) -> bool:
	_clock += delta
	var omega := enc.angular_velocity()
	_seen += (omega - _seen) * clampf(delta / perception, 0.0, 1.0)
	if skill == Skill.IDLE or enc.zones.is_empty():
		return false
	if skill == Skill.WRONG:
		if enc.cooldown > 0.0 or absf(omega) < 1.0:
			return false
		var z: Dictionary = enc.zones[0]
		return absf(FishingEncounter.diff(enc.angle, float(z["center"]) + 180.0)) < absf(omega) / 60.0 + 2.0
	if _click_at != INF:
		if _clock >= _click_at:
			_click_at = INF
			return enc.cooldown <= 0.0
		return false
	if enc.cooldown > 0.0 or absf(_seen) < 20.0:
		return false
	var sign := signf(_seen)
	for z in enc.zones:
		var ahead := FishingEncounter.diff(enc.angle, float(z["center"])) * sign # degrees still to go
		if ahead < -float(z["width"]) * 0.25:
			continue
		var arrive := ahead / absf(_seen)
		if arrive <= 0.35:
			var err := _rng.randfn(0.0, timing_error) if timing_error > 0.0 else 0.0
			_click_at = _clock + maxf(arrive + err, 0.0)
			return false
	return false
