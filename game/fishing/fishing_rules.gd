class_name FishingRules
extends Resource
## Rules shared by every fishing encounter (data/fishing/rules.tres): tension zones, counter
## tolerance, slack and progress settings. Per-fish numbers live in FishBehavior, gear in the rod,
## line, hook and bait resources.

@export_group("Tension")
## Below this the line is slack (a fish can throw the hook).
@export_range(0.0, 0.5) var low_tension: float = 0.2
## Above this it is critical: it snaps after the line's durability.
@export_range(0.6, 1.0) var critical_tension: float = 0.86
## Tension a struggling fish puts on the line when countered well: base + pull x this.
@export var counter_tension_base: float = 0.36
@export var counter_tension_per_pull: float = 0.36
## Unopposed (no input): the line pays out.
@export var free_tension_base: float = 0.24
@export var free_tension_per_pull: float = 0.3
## Wrong input (pulling with the fish or across it): jerks the line.
@export var wrong_tension_base: float = 0.5
@export var wrong_tension_per_pull: float = 0.55
## Reeling adds this while the fish fights (x the rod's reel speed), and tired_reel_tension while it is tired.
@export var reel_tension: float = 0.32
@export var tired_reel_tension: float = 0.32
## Tension rises at most this fast, per second (divided by the rod's flexibility).
@export var tension_rise: float = 1.3

@export_group("Counter")
## Degrees off the exact counter direction that still count as a full counter.
@export_range(10.0, 80.0) var counter_tolerance: float = 35.0
## Up to this many degrees more: half credit.
@export_range(0.0, 60.0) var partial_margin: float = 25.0

@export_group("Slack and progress")
## Seconds of slack line (below low_tension) before the fish throws the hook.
@export var slack_escape_time: float = 2.4
## Catch progress at the hook-set (0 = it is out at the end of the line).
@export_range(0.05, 0.6) var start_progress: float = 0.2
## Reeling while it fights (and is countered well): this share of the tired reeling rate.
@export_range(0.0, 1.0) var struggle_reel_share: float = 0.22
## Shortest the line gets: the fish is landed this many px from the bank in front of him.
@export var land_distance: float = 10.0

@export_group("Bite")
## Nibbles before the real bite (random in range).
@export var nibbles: Vector2i = Vector2i(1, 3)
## Seconds between a nibble and the next (random in range).
@export var nibble_gap: Vector2 = Vector2(0.7, 1.8)
