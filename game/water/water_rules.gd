class_name WaterRules
extends Resource
## How water carries and hinders (data/water/rules.tres, designer-editable; docs/rivers.md). How deep it is comes from
## each water's WaterAreaData (shallow_max, medium_max: tiles from the bank).

## What blocks somebody who can't swim: the world and the water (physics layers 1 and 9).
const LAYER := 1 << 8
const SOLID := 1 | LAYER

@export_group("Wading")
@export var wade_speed: float = 0.72 ## x his walk in shallow water
@export var wade_sprint: bool = true ## may he run in it (x wade_speed too)
@export_group("Swimming")
@export var swim_speed: float = 0.56 ## x his walk
@export var swim_stamina: float = 0.0 ## a second, while he swims (0: only running takes stamina, Manny)
@export var deep_speed: float = 0.6 ## x the swimming speed over the deep: cold, and the current pulls
@export var deep_stamina: float = 1.4 ## x the strength it costs there
@export var float_stamina: float = 0.0 ## a second, while he only keeps afloat
@export var tired_speed: float = 0.45 ## x the swimming speed with no strength left
@export var drown_after: float = 4.0 ## s without strength before the water gets the better of him
@export var drown_damage: float = 5.0 ## health a second then
@export var swim_acceleration: float = 170.0
@export_group("Getting wet")
@export var drying: float = 0.033 ## a second, of 1 dripping wet: half a minute; faster on the move or by a fire (Soaking)
@export var rain_soaks: float = 26.0 ## s of pouring rain till he is soaked through
@export var soaked_speed: float = 0.9 ## x his speed on foot when he is
@export_group("Current")
@export var current: float = 15.0 ## px/s in the middle of a river; less toward the banks
@export var ford_current: float = 0.35 ## x that at a ford
@export var wade_push: float = 0.2 ## share of the current that moves a wader
@export var swim_push: float = 0.9
@export var boat_push: float = 0.7
@export_group("Boats")
@export var boat_shallows: float = 0.6 ## x a boat's speed over shallow water (its keel scrapes)
@export_group("Life on the river")
@export var leaves: int = 14 ## that drift by at once
@export var fish_leap: Vector2 = Vector2(9, 24) ## s between two leaps
@export var hear: float = 190.0 ## px a river is heard from
