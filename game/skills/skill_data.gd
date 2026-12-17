class_name SkillData
extends Resource
## A combat skill on the skill wheel (designer-editable .tres in data/skills/), used with its key
## (E, R...). It swings what is in his hand (the selected tool or weapon, else the primary weapon)
## with its own element and shape: effective_hit = hand item's base_damage x damage_multiplier x the
## monster's multiplier for the skill's element (empty element: the hand item's own).

enum Shape { ARC, LINE }

@export var id: StringName
@export var display_name: String = ""
## Input action that uses it (&"skill_1" = E, &"skill_2" = R).
@export var action: StringName
@export var icon: Texture2D

@export_group("Hit")
## &"slash", &"pierce", &"blunt", &"fire"; empty = the element of the item in hand.
@export var element: StringName = &""
@export var damage_multiplier: float = 1.0
## ARC: everything within reach and arc degrees each side of where he aims (a wide sweep).
## LINE: everything along a straight line reach long and width wide each side (a thrust).
@export var shape: Shape = Shape.ARC
@export var reach: float = 30.0
@export var arc: float = 90.0
@export var width: float = 8.0

@export_group("Cost")
@export var stamina_cost: float = 20.0
## Seconds before it can be used again.
@export var cooldown: float = 5.0

@export_group("Look")
## Player use animation (each facing: "<animation>_<facing>"), sped up by speed_scale.
@export var animation: StringName = &"attack_strike"
@export var speed_scale: float = 1.0
## How far he steps forward on the hit (pixels).
@export var lunge: float = 0.0
## Effect drawn on the hit: a horizontal strip of frames (pointing right, centred on effect_origin).
@export var effect: Texture2D
@export var effect_frames: int = 6
@export var effect_seconds: float = 0.3
## Pixel of the effect picture that sits on him (the sweep's centre, the thrust's start).
@export var effect_origin: Vector2 = Vector2.ZERO
## Sound-effect set (assets/audio/sfx/<sound>.tres).
@export var sound: StringName = &""
