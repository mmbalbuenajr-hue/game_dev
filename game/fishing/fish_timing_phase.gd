class_name FishTimingPhase
extends Resource
## One phase of a fish's reeling fight (FishBehavior.phases): how the timing ring behaves from
## `from_progress` on. A fish with one phase fights the same way throughout; rarer fish change phase
## as they come in, and a legendary fish ends on a final challenge (clear_all_zones).
## Angles are in degrees round the ring, speeds in degrees per second.

## Catch progress (0..1) at which this phase takes over.
@export_range(0.0, 1.0) var from_progress: float = 0.0
## Shown on the ring when the phase begins ("IT DIVES DEEP!"); empty: nothing shown.
@export var callout: String = ""

@export_group("Needle")
## Rotation speed of the needle.
@export_range(30.0, 720.0) var speed: float = 150.0
## Gradual change, degrees / s per second (+ accelerates, − slows), kept within min_speed..max_speed.
@export var acceleration: float = 0.0
@export var min_speed: float = 60.0
@export var max_speed: float = 420.0

@export_group("Zones")
## Width of the success zone (degrees) and the perfect zone inside it.
@export_range(8.0, 180.0) var zone_width: float = 80.0
@export_range(2.0, 60.0) var perfect_width: float = 22.0
## Success zones on the ring at once (hitting any one counts).
@export_range(1, 3) var zone_count: int = 1
## Moving zones: they swing back and forth this many degrees either side, at zone_move_speed.
@export var zone_move_range: float = 0.0
@export var zone_move_speed: float = 0.0
## Shrinking zones: share of their width lost per second after appearing, down to zone_min_scale.
@export_range(0.0, 1.0) var zone_shrink: float = 0.0
@export_range(0.2, 1.0) var zone_min_scale: float = 0.5
## Final challenge: zone_count narrow zones at once; hit every one (in any order) to land the fish.
## A miss brings them all back.
@export var clear_all_zones: bool = false

@export_group("Surprises")
## Seconds between surprises (random in range). Each is announced warning_time before it happens.
@export var event_interval: Vector2 = Vector2(3.0, 5.0)
@export_range(0.2, 1.5) var warning_time: float = 0.6
## Weights of the surprises (0 = never): sudden speed-up, slow-down, reversal, a pause.
@export var speed_up_weight: float = 0.0
@export var slow_down_weight: float = 0.0
@export var reverse_weight: float = 0.0
@export var pause_weight: float = 0.0
## Speed-up / slow-down: x speed, eased in over change_time.
@export var speed_change: Vector2 = Vector2(1.35, 1.6)
@export var change_time: float = 0.4
## Pause: the needle stops this long.
@export var pause_time: Vector2 = Vector2(0.4, 0.7)


func has_surprises() -> bool:
	return speed_up_weight + slow_down_weight + reverse_weight + pause_weight > 0.0
