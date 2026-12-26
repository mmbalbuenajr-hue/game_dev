class_name FigurineSynergy
extends Resource
## A bonus for figurines that belong together (data/conquest/synergies/, designer-editable; worked out by ConquestSynergies).
## Kinds: a faction or a role with enough different figurines in the army, or a formation: how they stand when the fight begins.
## Bonuses: health, damage, speed, move (percent), armor, magic, crit, steady, energy (points), shield, regen (percent of health; regen a second),
## surround, focus, craft, leech, rise (percent: ConquestUnit).

enum Kind { FACTION, ROLE, FORMATION }

@export var id: StringName
@export var display_name: String = ""
@export var words: String = ""
@export var kind: Kind = Kind.FACTION
@export var key: StringName ## the faction's id, the role's name in small letters, or the formation (ConquestSynergies.FORMATIONS)
@export var steps: PackedInt32Array = PackedInt32Array() ## how many it takes for each step
@export var bonuses: Array[Dictionary] = [] ## a step's bonuses
@export var for_all: bool = false ## the whole army gets it, not only those who make it up


## The step reached with `n`, -1 for none.
func step_for(n: int) -> int:
	var at := -1
	for i in steps.size():
		if n >= steps[i]:
			at = i
	return at
