class_name FishingAutoPlayer
extends RefCounted
## A pretend angler for the fishing minigame: plays a FishingEncounter by itself at a chosen skill.
## Used by the debug panel (simulate good or bad input) and by the balancing check, which plays every
## species many times to measure how long fights last (tests/fishing_balance.gd).

enum Skill { PERFECT, SKILLED, CLUMSY, WRONG, IDLE }
const SKILL_NAMES := ["Perfect", "Skilled", "Clumsy", "Wrong", "Idle"]

var skill: Skill = Skill.SKILLED
## Seconds it takes to notice a new pull direction.
var reaction: float = 0.25
var _seen: int = -1
var _seen_for: float = 0.0
var _answer: Vector2 = Vector2.ZERO
var _rng := RandomNumberGenerator.new()
var _fumble: float = 0.0


func _init(how: Skill = Skill.SKILLED, seed_value: int = 0) -> void:
	skill = how
	reaction = [0.0, 0.25, 0.5, 0.0, 0.0][how]
	if seed_value != 0:
		_rng.seed = seed_value
	else:
		_rng.randomize()


## Its input for this step: {"counter": Vector2, "reel": bool}.
func decide(enc: FishingEncounter, delta: float) -> Dictionary:
	if skill == Skill.IDLE:
		return {"counter": Vector2.ZERO, "reel": false}
	if skill == Skill.WRONG:
		return {"counter": enc.pull_vector(), "reel": true}
	if enc.pull_index != _seen:
		_seen = enc.pull_index
		_seen_for = 0.0
	_seen_for += delta
	if _seen_for >= reaction:
		_answer = enc.counter_vector()
	var counter := _answer
	if skill == Skill.CLUMSY:
		_fumble -= delta
		if _fumble <= 0.0 and _rng.randf() < 0.6 * delta:
			_fumble = 0.4 # a moment of pressing the wrong way
		if _fumble > 0.0:
			counter = counter.rotated(PI * 0.5)
	var reel := false
	var zone := enc.tension_zone()
	match enc.state:
		FishingEncounter.State.EXHAUSTED, FishingEncounter.State.RECOVERING:
			reel = zone < 3
			counter = Vector2.ZERO if skill != Skill.CLUMSY else counter
		FishingEncounter.State.STRUGGLING, FishingEncounter.State.FINAL_STRUGGLE:
			var limit := 0.62 if skill == Skill.PERFECT else (0.55 if skill == Skill.SKILLED else 0.75)
			reel = enc.tension < limit and enc.input_quality >= 1.0
		_:
			reel = false # never reel into a dash
	return {"counter": counter, "reel": reel}
