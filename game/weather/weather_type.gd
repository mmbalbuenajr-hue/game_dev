class_name WeatherType
extends Resource
## One kind of weather (data/weather/<id>.tres, designer-editable): how it looks and sounds, how
## long it lasts and how likely it is per season. Weather picks the next one from these.

@export var id: StringName
@export var display_name: String = ""
@export var icon: Texture2D

@export_group("Look")
## Rain amount, 0..1 (0.35 drizzle, 1 downpour). Also drives the rain sound and splashes.
@export_range(0.0, 1.0) var rain: float = 0.0
## Snowfall, 0..1 (0.45 quiet flakes, 1 a blizzard).
@export_range(0.0, 1.0) var snow: float = 0.0
## Wind, 0..1: drives the snow sideways and howls.
@export_range(0.0, 1.0) var wind: float = 0.0
## Drifting cloud shadows over the ground, 0..1.
@export_range(0.0, 1.0) var clouds: float = 0.0
## Fog banks, 0..1.
@export_range(0.0, 1.0) var fog: float = 0.0
## The fog's colour, and how close it stands (0 drifting patches .. 1 nearly everywhere).
@export var fog_color: Color = Color(0.70, 0.73, 0.78, 0.42)
@export_range(0.0, 1.0) var thick: float = 0.0
## How much the daylight dims (blue-grey), 0..1.
@export_range(0.0, 1.0) var dim: float = 0.0
## Lightning flashes with thunder.
@export var lightning: bool = false

@export_group("Timing and chance")
## How long it lasts, in GameClock segments (75 s each), picked at random in this range.
@export var min_segments: int = 4
@export var max_segments: int = 10
## How likely it is to come next in autumn, winter, spring, summer, The Long Dusk (relative weights).
@export var season_weights: PackedFloat32Array = PackedFloat32Array([1.0, 1.0, 1.0, 1.0])
## Weather it can follow (ids). Empty: it can follow anything. Thunderstorms build out of rain.
@export var follows: Array[StringName] = []

@export_group("Effects")
## Rain waters every farm plot while it lasts.
@export var waters_crops: bool = false


func weight_in(season: StringName) -> float:
	var i: int = [&"autumn", &"winter", &"spring", &"summer"].find(season)
	if season == &"long_dusk":
		return season_weights[4] if season_weights.size() > 4 else 0.0
	if i < 0 or i >= season_weights.size():
		return 1.0
	return season_weights[i]


func can_follow(previous: WeatherType) -> bool:
	return previous == null or follows.is_empty() or follows.has(previous.id)
