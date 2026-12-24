class_name CropData
extends Resource
## One kind of crop (designer-editable .tres files in data/crops/<id>.tres). Seeds name it in
## ItemData.crop. It moves to its next stage after enough days on which it was watered.

@export var id: StringName
@export var display_name: String = ""
## Pictures from just planted to ready to harvest (16x16, drawn on its tile, bottom-aligned).
@export var stages: Array[Texture2D] = []
## Watered days it takes to reach each stage: stage_days[i] for stages[i] (stage 0 = 0).
@export var stage_days: Array[int] = [0, 1, 2, 3, 4]
## Seasons it grows in (empty: all of them). In others it can't be sown and stands still.
@export var seasons: Array[StringName] = []
## It outlives the first frost; the rest withers when winter comes.
@export var hardy: bool = false
## Seeds a harvest gives back: always one, and one more with this chance.
@export var seed_item: ItemData
@export_range(0.0, 1.0) var seed_chance: float = 0.4
## What harvesting a grown one gives.
@export var harvest_item: ItemData
@export var harvest_count: int = 1


func grows_in(season: StringName) -> bool:
	return seasons.is_empty() or seasons.has(season)


## Stage for a number of watered days.
func stage_for(days: int) -> int:
	var stage := 0
	for i in mini(stage_days.size(), stages.size()):
		if days >= stage_days[i]:
			stage = i
	return stage


func is_grown(days: int) -> bool:
	return stage_for(days) >= stages.size() - 1


static func load_crop(crop_id: StringName) -> CropData:
	var path := "res://data/crops/%s.tres" % crop_id
	return load(path) as CropData if ResourceLoader.exists(path) else null
