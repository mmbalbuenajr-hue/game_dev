class_name CritterData
extends Resource
## One kind of ambient critter (designer-editable .tres in data/critters/): how it looks, where it
## lives, when it is out and how shy it is. Critters are scenery: they can't be hurt and don't fight.
## Behaviour by `kind` (game/critters/critter.gd):
##   squirrel  - nibbles and scurries round a tree; startled, it runs to a tree and climbs out of sight
##   crow      - pecks and hops on open ground, caws; startled, the whole flock flies off
##   rabbit    - sniffs and hops about; startled, it bolts for a bush and hides
##   worm      - crawls out of wet soil (watered plots, or any ground while it rains), burrows again
##   butterfly - flutters round plants by day
##   firefly   - glows and drifts round plants at dusk and night
##   frog      - croaks among the reeds by a pond; startled, it leaps into the water with a plop
##   dragonfly - hovers and darts over pond water by day
##   duck, heron, kingfisher - birds of the water (game/critters/water_bird.gd)
##   fish      - swims under a pond's surface (glides, rests, rises with a ripple), darts off from him

@export var id: StringName
@export var display_name: String = ""
@export var kind: StringName = &"crow"
## Animations: "idle", "move" and (optional) "flee"; drawn facing east, flipped for west.
@export var frames: SpriteFrames
## Shifts the picture so the critter's feet (its lowest pixel) sit on its position.
@export var sprite_offset: Vector2 = Vector2.ZERO

@export_group("Where and when")
## &"tree" (round a tree), &"plant" (bushes, ferns, grass), &"open" (free ground), &"wet" (wet soil),
## &"pond" (among the reeds on a pond's bank), &"water" (over a pond).
@export var habitat: StringName = &"open"
## Chance each top-up (0.8 s) that a missing one comes at all: under 1 for rare guests.
@export var chance: float = 1.0
## Day phases it is out in (&"day", &"dusk", &"night").
@export var active: Array[StringName] = [&"day", &"dusk"]
## How many are around the player at once, and how many spawn together.
@export var max_near: int = 3
@export var group_size: int = 1

@export_group("Movement")
@export var move_speed: float = 30.0
@export var flee_speed: float = 100.0
## How far it wanders from where it appeared (pixels).
@export var wander_radius: float = 40.0
## Seconds it idles between moves (random within this range).
@export var idle_time: Vector2 = Vector2(1.5, 4.0)
## The player this close (pixels) startles it (sprinting or dashing doubles it).
@export var flee_radius: float = 50.0

@export_group("Look and sound")
## Random tints picked per critter (butterflies); empty = as drawn.
@export var tints: Array[Color] = []
## Glows (additive, on the unshaded night layer): fireflies.
@export var glow: bool = false
## Sound-effect sets (assets/audio/sfx/<name>.tres): now and then while idle, and when startled.
@export var idle_sound: StringName = &""
@export var flee_sound: StringName = &""
