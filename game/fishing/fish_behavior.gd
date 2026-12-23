class_name FishBehavior
extends Resource
## How one kind of fish fights on the line (data/fishing/behaviors/, designer-editable). Rarity sets
## no numbers by itself: every profile is its own. Units: strengths are in "line units" (a plain
## line holds about 1.0 before it reaches critical tension), times in seconds, speeds in px / s.
## Read by FishingEncounter (game/fishing/fishing_encounter.gd).

## How it chooses where to swim while it struggles.
## WANDER: new headings now and then, mostly away from the angler.
## ZIGZAG: swings from side to side across the line.
## CIRCLE: keeps turning one way, then the other.
## DART: long straight runs, then a sharp new course.
## DIVE: heads straight away (toward deeper water), turning only when it has to.
enum Pattern { WANDER, ZIGZAG, CIRCLE, DART, DIVE }

@export_group("Struggle")
@export var pattern: Pattern = Pattern.WANDER
## A second pattern it switches to now and then (epic and legendary fish mix their fights).
@export var alt_pattern: Pattern = Pattern.WANDER
## Chance, each time it picks a course, to use alt_pattern for the next stretch (0 = never).
@export_range(0.0, 1.0) var alt_pattern_chance: float = 0.0
## Pull while struggling. Line tension follows it: ~0.3 a minnow, ~1.0 a monster.
@export_range(0.05, 2.0) var pull_strength: float = 0.35
## Seconds between new courses (random in this range).
@export var turn_interval: Vector2 = Vector2(2.0, 3.0)
## How fast it can turn toward a new course, degrees / s (higher = sudden direction changes).
@export_range(20.0, 720.0) var turn_rate: float = 90.0
## How far from "straight away from the angler" a new course may point, degrees (180 = anywhere).
@export_range(10.0, 180.0) var course_spread: float = 70.0
@export var swim_speed: float = 14.0

@export_group("Stamina")
## Resistance: seconds of good countering (at counter effectiveness 1) to tire it out.
@export var stamina: float = 1.5
## How long it lies tired (EXHAUSTED) once its stamina is gone.
@export var exhausted_time: float = 2.2
## After tiring it rests (RECOVERING) and gets its strength back before fighting again. Off: it
## goes straight back to struggling with refill_fraction of its stamina.
@export var recovers: bool = false
@export var recover_time: float = 1.6
## Stamina regained per second while recovering (seconds of stamina per second).
@export var recover_rate: float = 0.6
## Share of full stamina it has when it starts struggling again.
@export_range(0.0, 1.0) var refill_fraction: float = 0.45

@export_group("Landing")
## Seconds of reeling it takes to land it while it is tired (at reel speed 1).
@export var reel_resistance: float = 2.0
## Catch progress it takes back per second while it pulls unopposed.
@export var pull_away: float = 0.06

@export_group("Dash")
## Chance per course change to make a sudden dash instead (0 = never dashes).
@export_range(0.0, 1.0) var dash_chance: float = 0.0
## Warning before it bolts (the arrow flashes): the time the angler has to react.
@export var dash_warning: float = 0.55
@export var dash_time: float = 0.9
## Pull while dashing, x pull_strength.
@export var dash_power: float = 2.2
## Seconds before it may dash again.
@export var dash_cooldown: float = 3.0

@export_group("Final struggle")
## A last, wild fight once catch progress passes final_at (high-rarity fish).
@export var final_struggle: bool = false
@export_range(0.3, 0.98) var final_at: float = 0.8
@export var final_time: float = 4.0
## Pull during it, x pull_strength; it also turns faster and changes course more often.
@export var final_power: float = 1.5
## Stamina it finds for it (share of full).
@export_range(0.0, 1.0) var final_stamina: float = 0.8

@export_group("Show")
## Chance per second to break the surface (splash) while it fights hard.
@export_range(0.0, 1.0) var splash_chance: float = 0.15
## Chance per dash / final-struggle second to leap clear of the water.
@export_range(0.0, 1.0) var jump_chance: float = 0.0
