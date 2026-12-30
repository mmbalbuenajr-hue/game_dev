class_name GoblinBand
extends Resource
## Who goes together: a horde that roams the forest, or the garrison of a camp (data/monsters/goblins/bands/*.tres). kinds[i]: least[i] .. most[i] of them.

@export var id: StringName
@export var kinds: Array[MonsterData] = []
@export var least: PackedInt32Array = PackedInt32Array()
@export var most: PackedInt32Array = PackedInt32Array()
## How often it is met, and only so many tiles from the town and further.
@export var weight: float = 1.0
@export var from_town: float = 0.0
## A camp's.
@export var camp: bool = false


func roll(rng: RandomNumberGenerator) -> Array[MonsterData]:
	var out: Array[MonsterData] = []
	for i in kinds.size():
		for n in rng.randi_range(least[i], most[i]):
			out.append(kinds[i])
	return out
