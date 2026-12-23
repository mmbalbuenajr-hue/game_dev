class_name FishBehavior
extends Resource
## How one kind of fish fights the reeling minigame (data/fishing/behaviors/, designer-editable):
## its timing phases (FishTimingPhase: needle speed and changes, zones, surprises), how much each
## good reel brings it in, how hard it strains the line, and how it reacts to a miss.
## Read by FishingEncounter (game/fishing/fishing_encounter.gd).

## The ring's behaviour, by catch progress (the last one whose from_progress is reached applies).
@export var phases: Array[FishTimingPhase] = []
## x catch progress per reel (1 = the rules' values; 0.5 = it takes about twice as many reels).
@export_range(0.1, 2.0) var progress_scale: float = 1.0
## Line tension it adds per second by pulling (before the line's strength and recovery).
@export_range(0.0, 0.5) var strain: float = 0.02
## After a miss it struggles: the needle runs this much faster for the rules' struggle_time.
@export_range(1.0, 2.5) var struggle_speed: float = 1.3
## x the tension a miss adds (big fish yank harder).
@export_range(0.5, 2.5) var miss_power: float = 1.0
## Chance per second to break the surface (splash) while hooked, and to leap after a miss.
@export_range(0.0, 1.0) var splash_chance: float = 0.15
@export_range(0.0, 1.0) var leap_chance: float = 0.0


## The phase in force at this progress.
func phase_at(progress: float) -> FishTimingPhase:
	var best: FishTimingPhase = null
	for p in phases:
		if p and progress >= p.from_progress and (best == null or p.from_progress >= best.from_progress):
			best = p
	if best == null:
		best = FishTimingPhase.new()
	return best
