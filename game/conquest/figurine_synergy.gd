class_name FigurineSynergy
extends Resource
## A bonus for figurines that belong together (data/conquest/synergies/, designer-editable; worked out by ConquestSynergies).
## Kinds: a faction or a role with enough different figurines in the army, or a formation: how they stand when the fight begins.
## `powers`: what a step makes them do in the fight (ConquestPowers; the numbers are its), told in `step_words`. That is what a people or a
## class is about; `bonuses` only add a little. Bonuses: health, damage, speed, move (percent), armor, magic, crit, steady, energy (points), shield, regen (percent of health; regen a second),
## surround, focus, craft, leech, rise (percent: ConquestUnit).

enum Kind { FACTION, ROLE, FORMATION }

@export var id: StringName
@export var display_name: String = ""
@export var words: String = ""
@export var kind: Kind = Kind.FACTION
@export var key: StringName ## the faction's id, the role's name in small letters, or the formation (ConquestSynergies.FORMATIONS)
@export var steps: PackedInt32Array = PackedInt32Array() ## how many it takes for each step
@export var bonuses: Array[Dictionary] = [] ## a step's bonuses
@export var powers: Array[Dictionary] = [] ## a step's powers: name -> number
@export var step_words: Array[String] = [] ## in easy words, what each step does
@export var plan: String = "" ## one line: how such an army fights, and what helps against it
@export var beats: Array[StringName] = [] ## peoples: the two it is good against (docs/conquest.md "The wheel")
@export var beats_why: Array[String] = [] ## in easy words, why, for each of `beats`
@export var versus: Dictionary = {} ## people -> percent more (or less) harm this one does to it when both stand together as a people (tools/conquest_wheel.json)
@export var for_all: bool = false ## the whole army gets it, not only those who make it up


## The step reached with `n`, -1 for none.
func step_for(n: int) -> int:
	var at := -1
	for i in steps.size():
		if n >= steps[i]:
			at = i
	return at
