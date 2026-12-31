class_name MountData
extends Resource
## An animal to ride (data/mounts/, designer-editable; docs/mounts.md). Another kind of mount is another of these
## with its own sheets (tools/make_horse_art.py shows how they are laid out).

@export var id: StringName = &"horse"
@export var display_name: String = "Bay Horse"
@export_group("Riding")
@export var trot_speed: float = 118.0 ## px/s (he walks 90, sprints 144)
@export var gallop_speed: float = 214.0
@export var shoved: float = 0.25 ## share of a blow's push that moves it (1: as a man on foot)
@export var acceleration: float = 290.0 ## px/s²: how soon it is at speed, and how wide it turns at a gallop
@export var braking: float = 340.0
@export var in_grass: float = 0.85 ## of its speed in tall grass (on foot: 0.55)
@export var max_stamina: float = 100.0
@export var gallop_cost: float = 8.0 ## stamina a second
@export var recovery: float = 14.0
@export var fresh_again: float = 30.0 ## a spent horse gallops again from here
@export_group("Rider")
@export var thrown_by: float = 0.14 ## a blow that takes this share of his health throws him off
@export var reach: float = 28.0 ## px he can mount from
@export_group("Calling")
@export var hears: float = 640.0 ## px: from further off it comes in from just out of sight
@export_group("Flight")
@export var flies: bool = false
@export var flight_speed: float = 270.0 ## px/s
@export var dive_speed: float = 430.0 ## with Shift, on its stamina
@export var flight_turn: float = 420.0 ## px/s²: how fast it comes about
@export var rise_time: float = 0.9 ## s from the ground to its height, and down again
@export var altitude: float = 34.0 ## px on the screen (as on the ground) that it hangs over its shadow
@export_group("Beast")
@export var beast: bool = false ## painted layers on a skeleton (Beast, BeastRig), with a skill of its own
@export var role: String = "" ## what it is good for, in two words
@export var about: String = ""
@export var trait_text: String = "" ## what it is always like
@export var skill: StringName ## what Space does (Beast.use_skill)
@export var skill_name: String = ""
@export var skill_text: String = ""
@export var skill_time: float = 1.0
@export var skill_rest: float = 6.0 ## s until it can do it again
@export var skill_speed: float = 0.0 ## px/s while it lasts
@export var blow: AttackData ## what it does to whoever is in the way of it
@export var in_mud: float = 1.0 ## of its speed on soaked ground and in shallow water
@export var swims: bool = false ## in water that is not too deep
@export var warm: bool = false ## the cold does nothing to who sits on it
@export var harm: float = 1.0 ## share of a blow that reaches the rider
@export var bags: int = 0 ## slots in its saddlebags
@export_group("Look")
@export var glow: Color = Color("ffc46a") ## the light it comes out of when he calls it (MountCall)
@export var hooves: bool = true ## leaves hoof prints
@export_dir var art: String = "res://assets/art/mounts/horse" ## idle, walk, gallop .png and _front.png
@export_file("*.json") var sheet: String = "res://data/mounts/horse_sheet.json" ## the saddle in every frame
@export var hoof_sound: StringName = &"hoof_step"
@export var call_sound: StringName = &"horse_neigh"
@export var rest_sound: StringName = &"horse_snort"
