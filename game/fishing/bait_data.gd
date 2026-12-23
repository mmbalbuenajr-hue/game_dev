class_name BaitData
extends Resource
## Bait (data/fishing/baits/, carried by a bait item's ItemData.bait): faster bites, fish it draws
## and rarer catches. One is used up each time a fish is hooked. Fishing without bait works, slowly.

@export var id: StringName
@export var display_name: String = ""
## Waiting time before a bite, x (0.6 = bites come 40% sooner).
@export_range(0.1, 2.0) var wait_multiplier: float = 0.65
## Species it draws: fish id -> weight multiplier in the fish tables.
@export var species: Dictionary = {}
## Weight multiplier per rarity (Common .. Legendary).
@export var rarity_multipliers: PackedFloat32Array = PackedFloat32Array([1.0, 1.0, 1.0, 1.0, 1.0])


func weight_for(fish: FishData) -> float:
	var w := float(species.get(fish.id, 1.0))
	if fish.rarity < rarity_multipliers.size():
		w *= rarity_multipliers[fish.rarity]
	return w
