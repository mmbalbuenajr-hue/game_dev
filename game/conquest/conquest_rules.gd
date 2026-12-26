class_name ConquestRules
extends Resource
## Every number of a Crown & Conquest match (data/conquest/rules.tres, designer-editable; docs/conquest.md).

enum TimeUp { STRENGTH, DRAW }

@export_group("Board")
@export var board: Vector2i = Vector2i(8, 8)
@export var deploy_rows: int = 3 ## each side's own rows
@export_group("Army")
@export var max_units: int = 12
@export var budget: int = 25 ## recruitment points
@export_group("Fight")
@export var ticks_per_second: int = 20 ## steps of the simulation
@export var shown_at: float = 0.75 ## how fast a fight is shown at speed x1 (the outcome is the same)
@export var time_limit: float = 75.0 ## s
@export var time_up: TimeUp = TimeUp.STRENGTH ## the stronger army left wins, or it is a draw
@export var draw_margin: float = 0.05 ## share by which the stronger must lead then
@export var crits: bool = true
@export var armor_worth: float = 5.0 ## each point of armor: damage x 100 / (100 + worth x armor); magic resistance too
@export var energy_a_second: float = 4.0 ## everybody's ability energy grows by itself
@export var energy_when_hurt: float = 60.0 ## and by this for a whole health bar lost
@export var steady: float = 2.0 ## s after a stun or freeze in which he can't be held again
@export var healing_tires: float = 40.0 ## s after which healing gets weaker (5% a second), so that no fight goes on for ever
@export var most_called: int = 6 ## helpers one summoner can call in a whole fight
@export var think_every: float = 0.4 ## s between two looks for a better target
@export var windup: float = 0.25 ## s from raising the weapon to the hit
@export var shot_speed: float = 14.0 ## tiles a second
@export var step_back_every: float = 2.2 ## s between two steps back of somebody who shoots
@export var charge_speed: float = 2.5 ## x his own, while a rider charges
