class_name FishingRules
extends Resource
## Rules shared by every reeling fight (data/fishing/rules.tres; all tunable in the Inspector).
## Per-fish timing lives in FishBehavior / FishTimingPhase, gear in the rod, line, hook and bait.

@export_group("Reel results")
## Catch progress per Perfect / Good reel (x the fish's progress_scale and the rod), and lost on a Miss.
@export var perfect_progress: float = 0.30
@export var good_progress: float = 0.20
@export var miss_progress: float = -0.10
## Tension added by a Miss (x the fish's miss_power, less the line's miss_resistance); taken off by
## a Good (0: holds it steady) and a Perfect.
@export var miss_tension: float = 0.25
@export var good_tension_relief: float = 0.03
@export var perfect_tension_relief: float = 0.12
## After any reel, clicks are ignored this long (no winning by spamming).
@export var input_recovery: float = 0.22

@export_group("Perfect streaks")
## 2 Perfects in a row: this much extra progress.
@export var streak2_progress: float = 0.05
## 3 in a row: this much extra tension relief.
@export var streak3_relief: float = 0.10
## 4+: reeling efficiency +this per extra Perfect, up to streak_efficiency_cap.
@export var streak_efficiency_step: float = 0.1
@export var streak_efficiency_cap: float = 0.3

@export_group("Tension and escape")
## Tension from which the HUD warns LINE TENSION HIGH!
@export_range(0.3, 0.95) var high_tension: float = 0.75
## Seconds without a reel before the fish starts slipping away, and before it is gone.
@export var idle_grace: float = 4.0
@export var idle_escape: float = 8.0
## After a miss the fish struggles this long (needle faster, fish thrashing).
@export var struggle_time: float = 0.8

@export_group("Zones")
## A new zone is placed this many degrees ahead of the needle (random in range), in its direction.
@export var zone_ahead: Vector2 = Vector2(150.0, 300.0)

@export_group("Bite")
## Nibbles before the real bite (random in range), and the gaps between them.
@export var nibbles: Vector2i = Vector2i(1, 3)
@export var nibble_gap: Vector2 = Vector2(0.7, 1.8)
## Shortest the line gets: the fish is landed this many px from the bank in front of him.
@export var land_distance: float = 10.0
