class_name TownsmanData
extends Resource
## One of the town's people (data/town/<id>.tres, designer-editable): who he is, where he lives and works, what his
## trade needs and makes, and how he shares it out. Settlement runs the trade, Townsman walks about.

@export var id: StringName
@export var display_name: String = ""
@export var trade: String = "" ## "Farmer"
@export var epithet: String = "" ## "The gentle provider"
@export var age: int = 0 ## 0: nobody knows
@export var woman: bool = false
@export var order: int = 0
@export_group("Place")
@export var home: StringName ## his building in TownPlan (his bed is in it)
@export var workplace: StringName ## the building or yard he works in
@export var works_at: Array[StringName] = [] ## pieces there he goes to (Furnishing ids)
@export var spots: PackedVector2Array = PackedVector2Array() ## tiles he goes to instead: the shore, the hunting ground
@export var outdoors: bool = false ## a storm keeps him from it
@export var needs_pieces: Array[StringName] = [] ## his workplace must have all of these
@export_group("Trade")
## What he makes: {"item": id, "count": a work hour, "needs": {id: count}, "seasons": [..] (empty: always),
## "chance": 0..1}. One line after another, those he has the makings for.
@export var makes: Array[Dictionary] = []
## Kept back so he can go on working, before anything is shared: id -> how many.
@export var keeps: Dictionary = {}
## Of the rest: this share goes to the granary and the stockpile, the other he sells.
@export_range(0.0, 1.0) var commons_share: float = 0.4
## How much his trade gives by season (1 when missing).
@export var season_yield: Dictionary = {}
## Things he wants to buy when he has the gold (luxuries), by id.
@export var likes: Array[StringName] = []
@export var starts_with: Dictionary = {} ## goods, id -> count
@export var gold: int = 20
@export_range(0.0, 1.0) var outgoing: float = 0.5 ## 0: keeps to himself, 1: in the tavern every night
@export var evenings: Dictionary = {} ## season -> {where: how much more often he goes there of an evening} (Settlement.evening_odds)
@export_group("Look")
@export var portrait: Texture2D ## his face, 44 x 44, for the talk screen and the menu (tools/make_townsfolk_art.py)
@export var still: Texture2D ## himself, standing, 48 x 48, for screens. In the world he is made of pieces: assets/art/rig/town_<id> (tools/make_rig_townsfolk.py)
@export var abed: Texture2D ## asleep, without his hat
@export var clothes: Array[ItemData] = []
@export var chest_tint: Color = Color.WHITE
@export var legs_tint: Color = Color.WHITE
@export var hood_tint: Color = Color.WHITE
@export var hair_dark: Color = Color(0.30, 0.17, 0.10)
@export var hair_light: Color = Color(0.36, 0.21, 0.13)
@export var tool: ItemData ## in his hand at work
@export var work_clip: String = "" ## &"tool_chop", &"tool_dig" or &"attack_strike"; empty: he stands at it
@export_group("Talk")
@export var lines: PackedStringArray = PackedStringArray()


## "he" or "she", as the words want it: say("He makes") -> "She makes". Every He, he, him, his, HIS, HIM and himself of a line.
func say(line: String) -> String:
	if not woman:
		return line
	var out := PackedStringArray()
	for word in line.split(" "):
		var bare := word.rstrip(".,!?:;")
		out.append({"he": "she", "He": "She", "him": "her", "his": "her", "His": "Her", "HIS": "HER", "HIM": "HER", "himself": "herself"}.get(bare, bare) + word.substr(bare.length()))
	return " ".join(out)
