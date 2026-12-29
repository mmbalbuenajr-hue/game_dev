class_name ArmorSet
extends Resource
## A matching set of armor (data/sets/<id>.tres): wearing 2, 3 or all 5 of its pieces gives bonuses
## on top of the pieces' own stats. Bonus keys: the five gear stats (precision, defense, offense,
## endurance, mobility) and max_health, max_stamina, health_regen (per second), stamina_regen
## (per second), strike_<type> (extra damage of that type on every hit).

@export var id: StringName
@export var display_name: String = ""
@export var pieces: Array[ItemData] = []
## Pieces worn -> {stat: amount}, e.g. {2: {&"defense": 2}, 3: {...}, 5: {...}}.
@export var bonuses: Dictionary = {}
## One line per tier for the crafting panel, e.g. {2: "+2 Defense"}.
@export var bonus_text: Dictionary = {}


## The bonus stats for wearing `worn` of its pieces (every tier reached adds up).
func bonus_for(worn: int) -> Dictionary:
	var total := {}
	for tier: int in bonuses:
		if worn >= tier:
			var b: Dictionary = bonuses[tier]
			for k: StringName in b:
				total[k] = float(total.get(k, 0.0)) + float(b[k])
	return total
