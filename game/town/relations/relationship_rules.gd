class_name RelationshipRules
extends Resource
## The numbers of the relationship system (data/town/relations/rules.tres, designer-editable; docs/relationships.md).

## From which score each level counts, lowest first: [score, id, name].
@export var levels: Array = [[-100, &"hostile", "Hostile"], [-75, &"disliked", "Disliked"], [-25, &"neutral", "Neutral"], [20, &"acquaintance", "Acquaintance"],
	[40, &"friendly", "Friendly"], [60, &"trusted", "Trusted"], [80, &"close", "Close Friend"]]
## What happened -> {"points", "per_day": how often it counts in a day (0: always), "cooldown": game seconds between two that count,
## "help": worth more in hard times, "repute": share of the points the whole town's opinion moves by}.
@export var events: Dictionary = {
	&"talk": {"points": 2.0, "per_day": 1}, &"gift_loved": {"points": 10.0}, &"gift_liked": {"points": 5.0}, &"gift_neutral": {"points": 1.5},
	&"gift_disliked": {"points": -4.0}, &"gift_hated": {"points": -9.0}, &"relief": {"points": 6.0, "per_day": 1, "help": true, "repute": 0.15},
	&"request": {"points": 8.0, "help": true, "repute": 0.2}, &"quest": {"points": 12.0, "help": true, "repute": 0.3},
	&"housing": {"points": 8.0, "per_day": 1, "help": true, "repute": 0.2}, &"protect": {"points": 6.0, "per_day": 2, "help": true, "repute": 0.2},
	&"supply": {"points": 1.0, "per_day": 3, "help": true, "repute": 0.12}, &"trade": {"points": 1.0, "per_day": 1}, &"drink": {"points": 3.0, "per_day": 1},
	&"company": {"points": 2.0, "per_day": 1}, &"feast": {"points": 4.0, "per_day": 1, "repute": 0.1}, &"hunt": {"points": 0.5, "per_day": 2, "repute": 0.1}, &"great_hunt": {"points": 5.0, "repute": 0.2},
	&"struck": {"points": -8.0, "cooldown": 3.0, "repute": 0.3}, &"theft": {"points": -12.0, "repute": 0.5}, &"crop_theft": {"points": -5.0, "cooldown": 2.0, "repute": 0.2, "like": &"theft"}, &"saw_theft": {"points": -3.0, "cooldown": 2.0, "repute": 0.1, "like": &"theft"}, &"broken_promise": {"points": -10.0, "repute": 0.2},
	&"neglect": {"points": -3.0, "per_day": 1},
	&"match": {"points": 3.0, "per_day": 2}, &"match_won": {"points": 2.0, "per_day": 2}, &"match_first": {"points": 5.0}, &"match_first_master": {"points": 8.0}, &"swap": {"points": 1.0, "per_day": 1},
}
@export var gifts_per_day: int = 1
@export var gifts_per_week: int = 3
@export var gift_repeat_days: int = 14 ## the same thing again within these days is worth half, then a quarter
@export var hard_times: float = 1.3 ## help in winter and the Long Dusk counts this much more
@export var log_size: int = 8
@export var promise_days: int = 3 ## to bring what he promised
## Trait -> {"name", "scale": {event: factor}}. A trait makes some things count more or less.
@export var traits: Dictionary = {}


func level_of(score: float) -> int:
	var at := 0
	for i in levels.size():
		if roundi(score) >= int(levels[i][0]):
			at = i
	return at
