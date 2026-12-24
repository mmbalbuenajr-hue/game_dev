class_name TreasureData
extends Resource
## What buried chests hold (data/world/treasure.tres, designer-editable): `rolls` picks, each one of
## `items` by its weight, between lows[i] and highs[i] of it.

@export var rolls: int = 4
@export var items: Array[ItemData] = []
@export var weights: PackedFloat32Array = PackedFloat32Array()
@export var lows: PackedInt32Array = PackedInt32Array()
@export var highs: PackedInt32Array = PackedInt32Array()


## item -> how many.
func roll(rng: RandomNumberGenerator) -> Dictionary:
	var out := {}
	if items.is_empty():
		return out
	for k in rolls:
		var i := rng.rand_weighted(weights)
		out[items[i]] = int(out.get(items[i], 0)) + rng.randi_range(lows[i], highs[i])
	return out
