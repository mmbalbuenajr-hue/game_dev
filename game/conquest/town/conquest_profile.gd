class_name ConquestProfile
extends Resource
## How one of the townsfolk plays Crown & Conquest (data/conquest/folk/<id>.tres, designer-editable; ConquestClub).

enum Temper { FRIENDLY, COMPETITIVE, PROUD, RIVAL }

@export var npc_id: StringName
@export var skill: ConquestRecruiter.Skill = ConquestRecruiter.Skill.CASUAL
@export_range(0.0, 1.0) var interest: float = 0.5 ## 0: never plays
@export var temper: Temper = Temper.FRIENDLY ## how he takes winning and losing
@export var taste: Dictionary = {} ## faction, class or figurine id -> how much more he likes it (to own and to play)
@export var favourites: Array[StringName] = [] ## he always owns these, plays them gladly and hardly ever gives them away
@export_range(0.0, 1.0) var bold: float = 0.5 ## likes to attack (assassins, riders, monsters, warriors)
@export_range(0.0, 1.0) var careful: float = 0.5 ## likes to stand firm (guardians, spears, healers)
@export_range(0.0, 1.0) var risk: float = 0.5 ## likes few dear ones better than many cheap ones
@export var trades: bool = true


## All his likings as ConquestRecruiter understands them.
func likes() -> Dictionary:
	var out := {}
	for k: Variant in taste:
		out[String(k)] = float(taste[k])
	for id in favourites:
		out[String(id)] = float(out.get(String(id), 0.0)) + 2.5
	for r: String in ["assassin", "cavalry", "monster", "warrior"]:
		out[r] = float(out.get(r, 0.0)) + bold * 0.8
	for r: String in ["guardian", "spearman", "healer"]:
		out[r] = float(out.get(r, 0.0)) + careful * 0.8
	return out
