class_name RelationshipProfile
extends Resource
## Who one of the townsfolk is to a player (data/town/relations/<npc_id>.tres, designer-editable; docs/relationships.md).
## Item lists hold item ids (data/items/). Anything not named is a neutral gift.

@export var npc_id: StringName ## never change it: saves know him by it
@export_range(-100, 100) var starts_at: int = 0
@export_range(0.25, 3.0) var pace: float = 1.0 ## how fast he warms to anyone (gains only)
## On the Folk page and by the bag when the player gives: who he is, and hints (never the item's name) at gifts.
@export_multiline var about: String = ""
@export_multiline var wants: String = ""
@export var avoids: String = ""
@export_group("Personality")
@export var traits: Array[StringName] = [] ## RelationshipRules.traits
@export var interests: Array[StringName] = [] ## trait ids he gets on with in a neighbour
@export var hobby: String = ""
@export var fear: String = ""
@export var food: StringName ## his favourite dish: loved, and eaten at once
@export_group("Gifts")
@export var loved: Array[StringName] = []
@export var liked: Array[StringName] = []
@export var disliked: Array[StringName] = []
@export var hated: Array[StringName] = []
@export_group("Talk")
@export var stories: PackedStringArray = PackedStringArray() ## of his life, one for each level from Acquaintance up
@export var lines: Dictionary = {} ## level id -> PackedStringArray: words of his own at that level
@export_group("Favours")
## Told one after another: {"at": score, "item", "n", "words", "thanks", "reward": item id, "reward_n", "points"}.
@export var quests: Array[Dictionary] = []
## {"at": score, "kind", ...}: "discount" {"share"}, "present", "secret" (a rumour a week), "rare" {"item", "n"} (once),
## "recipe" {"recipe": id}, "aid" (help when the hunter falls).
@export var benefits: Array[Dictionary] = []


## "loved", "liked", "neutral", "disliked" or "hated".
func taste(id: StringName) -> String:
	if id in loved or id == food:
		return "loved"
	return "liked" if id in liked else ("disliked" if id in disliked else ("hated" if id in hated else "neutral"))
