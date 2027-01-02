class_name CrowdControlRules
extends Resource
## Diminishing returns for crowd control (data/combat/crowd_control.tres): repeated stuns, staggers,
## knockbacks, slows, roots or freezes within a recovery window last shorter and shorter, then the
## target is briefly immune, so no mix of attacks (or of weapon classes) can lock an enemy forever.
## Each category keeps its own count; health and poise damage are never reduced by this.
##
## rules[category] = {
##   "steps": [1.0, 0.6, 0.3],  duration multiplier for the 1st, 2nd, 3rd... application in the window
##   "window": 8.0,             seconds after the last application before the count resets
##   "immunity": 6.0,           seconds of immunity once the steps run out (0 = keep the last step)
## }
## Hunters in a duel have a tracker too (Player.control), so all weapons share one count on everybody.
## Categories not listed apply at full strength every time.

@export var rules: Dictionary = {
	&"stun": {"steps": [1.0, 0.6, 0.3], "window": 8.0, "immunity": 6.0},
	&"stagger": {"steps": [1.0, 0.6, 0.3], "window": 3.0, "immunity": 2.0},
	&"throw": {"steps": [1.0, 0.7, 0.45, 0.3], "window": 3.0, "immunity": 0.0},
	&"knockback": {"steps": [1.0, 0.75, 0.5, 0.3], "window": 2.5, "immunity": 0.0},
	&"pull": {"steps": [1.0, 0.7, 0.4, 0.2], "window": 4.0, "immunity": 0.0},
	&"launch": {"steps": [1.0, 0.5], "window": 6.0, "immunity": 5.0},
	&"slow": {"steps": [1.0, 0.75, 0.5], "window": 8.0, "immunity": 0.0},
	&"root": {"steps": [1.0, 0.5], "window": 10.0, "immunity": 8.0},
	&"freeze": {"steps": [1.0, 0.5], "window": 12.0, "immunity": 10.0},
}


## Tracks one target's recent crowd control. Call apply() with the full duration (or strength); it
## returns what is actually applied (0 while immune).
class Tracker:
	extends RefCounted
	var rules: CrowdControlRules
	## category -> {"count": int, "last": float, "immune_until": float}
	var state: Dictionary = {}

	func _init(r: CrowdControlRules) -> void:
		rules = r

	func apply(category: StringName, amount: float, now: float, resistance: float = 0.0) -> float:
		amount *= clampf(1.0 - resistance, 0.0, 1.0)
		var rule: Dictionary = rules.rules.get(category, {}) if rules else {}
		if rule.is_empty() or amount <= 0.0:
			return maxf(amount, 0.0)
		var s: Dictionary = state.get(category, {"count": 0, "last": -INF, "immune_until": -INF})
		if now < float(s["immune_until"]):
			return 0.0
		if now - float(s["last"]) > float(rule.get("window", 8.0)):
			s["count"] = 0
		var steps: Array = rule.get("steps", [1.0])
		var i := int(s["count"])
		if i >= steps.size():
			if float(rule.get("immunity", 0.0)) > 0.0:
				s["immune_until"] = now + float(rule["immunity"])
				s["count"] = 0
				state[category] = s
				return 0.0
			i = steps.size() - 1
		s["count"] = int(s["count"]) + 1
		s["last"] = now
		state[category] = s
		return amount * float(steps[i])

	func is_immune(category: StringName, now: float) -> bool:
		return now < float(state.get(category, {}).get("immune_until", -INF))
