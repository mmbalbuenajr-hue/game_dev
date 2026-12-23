class_name FishingRodData
extends Resource
## A fishing rod (data/fishing/rods/, carried by a rod item's ItemData.fishing_rod): cast range,
## reeling, how well it fights a fish, and the line and hook it comes rigged with.

@export var id: StringName
@export_group("Cast")
## Shortest and longest cast from his feet, px. Deep water lies far from the bank: a longer rod reaches it.
@export var min_cast: float = 24.0
@export var max_cast: float = 88.0
## Seconds of holding LMB to charge a full cast (the mark sweeps out and back).
@export var charge_time: float = 1.1
@export_group("Fight")
## Catch progress per second of reeling, x.
@export_range(0.3, 3.0) var reel_speed: float = 1.0
## Stamina taken from the fish by a good counter, x.
@export_range(0.3, 3.0) var counter_effectiveness: float = 1.0
## Flex: softens tension spikes (slower rise) and bends more. 1 = plain.
@export_range(0.5, 2.5) var flexibility: float = 1.0
## Extra counter tolerance, degrees (added to the fishing rules' base tolerance).
@export var tolerance_bonus: float = 0.0
@export_group("Rig")
@export var line: FishingLineData
@export var hook: FishingHookData
@export_group("Look")
## Length drawn in his hands, px.
@export var length: float = 22.0
@export var wood_color: Color = Color("824b39")
@export var wood_light: Color = Color("a07368")
@export var grip_color: Color = Color("3a2516")
