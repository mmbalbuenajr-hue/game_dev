class_name FishingLineData
extends Resource
## A fishing line (data/fishing/lines/): how much pull it takes, how fast it eases off, and how long
## it survives at critical tension before it snaps.

@export var id: StringName
@export var display_name: String = ""
## Tension it holds: a fish's pull is divided by it (1.0 = plain linen line).
@export_range(0.3, 3.0) var strength: float = 1.0
## How fast tension falls back when the pull eases, per second.
@export_range(0.1, 3.0) var tension_recovery: float = 0.9
## Seconds it survives above critical tension before it breaks.
@export_range(0.2, 5.0) var durability: float = 0.9
@export var color: Color = Color(0.82, 0.8, 0.76, 0.7)
