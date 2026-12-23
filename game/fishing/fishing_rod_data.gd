class_name FishingRodData
extends Resource
## A fishing rod, a medieval pole with a line winder at the grip (data/fishing/rods/, carried by a rod item's ItemData.fishing_rod): cast range, how
## much each reel brings in, how wide the timing zones are, and the line and hook it comes with.

@export var id: StringName
@export_group("Cast")
## Shortest and longest cast from his feet, px. Deep water lies far from the bank: a longer rod reaches it.
@export var min_cast: float = 24.0
@export var max_cast: float = 88.0
## Seconds of holding LMB to charge a full cast (the mark sweeps out and back).
@export var charge_time: float = 1.1
@export_group("Reeling")
## x catch progress per reel.
@export_range(0.3, 3.0) var progress_multiplier: float = 1.0
## x the width of success and perfect zones.
@export_range(0.5, 2.0) var zone_size_multiplier: float = 1.0
@export_group("Rig")
@export var line: FishingLineData
@export var hook: FishingHookData
@export_group("Look")
## Length drawn in his hands, px, and how far it bows under tension.
@export var length: float = 22.0
@export_range(0.5, 2.5) var flexibility: float = 1.0
@export var wood_color: Color = Color("824b39")
@export var wood_light: Color = Color("a07368")
@export var grip_color: Color = Color("3a2516")
## Twine (or iron) bindings along the pole, and the wooden line winder at the grip.
@export var binding_color: Color = Color("573928")
