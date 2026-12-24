class_name SeasonData
extends Resource
## One season of the forest (data/seasons/<id>.tres, designer-editable): what hunts, swims, grows and stirs
## in it (docs/seasons.md). How long it lasts and how its days are split is in GameClock; its weather is in
## each WeatherType's season_weights. Used by Seasons, which stands only in the forest's world.

@export var id: StringName
@export var display_name: String = ""
## The line under the name when it comes.
@export var omen: String = ""
@export var mark: Texture2D
@export var color: Color = Color.WHITE

@export_group("Monsters")
## What lives in the forest now, how many of each, and how many go together. Seasonal kinds are listed only
## in their season: when it is over they leave.
@export var monsters: Array[MonsterData] = []
@export var monster_counts: PackedInt32Array = PackedInt32Array()
@export var monster_packs: PackedInt32Array = PackedInt32Array()

@export_group("Animals and fish")
## Critter kind -> how many there are compared with usual (0 = none now, missing = 1).
@export var critters: Dictionary = {}
## Fish id -> how readily it bites compared with usual (0 = not at all, missing = 1).
@export var fish: Dictionary = {}

@export_group("Plants")
## Wild things to gather (F), and how many lie about the forest at a time.
@export var forage: Array[ItemData] = []
@export var forage_counts: PackedInt32Array = PackedInt32Array()
## Days a watered crop grows in a day.
@export var growth: float = 1.0
## Seeds that turn up now and then in cut tall grass.
@export var wild_seeds: Array[ItemData] = []

@export_group("Weather")
## Chance that a day begins in fog.
@export_range(0.0, 1.0) var morning_fog: float = 0.0

## The first morning of it withers every crop that isn't hardy.
@export var kills_crops: bool = false

@export_group("The dark")
## How dark dusk is (0.5 as usual), and the light's colours at dusk and at night (clear: as usual).
@export var dusk_darkness: float = 0.5
@export var dusk_light: Color = Color(0, 0, 0, 0)
@export var night_light: Color = Color(0, 0, 0, 0)
## Out of any light he gets his breath back only half as fast.
@export var dread: bool = false
## Old shrines that stand in the forest while it lasts (Shrines).
@export var shrines: int = 0
## Townsfolk go no further than this many tiles from the walls (0: as usual).
@export var stay_near: int = 0

@export_group("Look")
## What drifts through the air: how many, and their colours.
@export var drift: int = 22
@export var drift_colors: PackedColorArray = PackedColorArray()

@export_group("Townsfolk")
## What Wat says now.
@export var wat_lines: PackedStringArray = PackedStringArray()


func critter_share(kind: StringName) -> float:
	return float(critters.get(kind, 1.0))
