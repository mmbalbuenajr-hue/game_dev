class_name FishingLineData
extends Resource
## A fishing line (data/fishing/lines/): how much strain it takes, how fast tension eases, how well it
## shrugs off a missed reel, and how long it holds at full tension before snapping.

@export var id: StringName
@export var display_name: String = ""
## Maximum tension resistance: a fish's strain is divided by it (1.0 = plain linen line).
@export_range(0.3, 3.0) var strength: float = 1.0
## Tension it sheds per second on its own.
@export_range(0.0, 0.5) var tension_recovery: float = 0.03
## Share of a miss's tension it absorbs (0.3 = a miss adds 30% less).
@export_range(0.0, 0.9) var miss_resistance: float = 0.0
## Seconds at full tension (the warning) before it snaps; a good reel in time saves it.
@export_range(0.3, 5.0) var break_warning: float = 1.4
@export var color: Color = Color(0.82, 0.8, 0.76, 0.7)
