class_name ItemStack
extends RefCounted
## Some number of one item in an inventory slot.

var item: ItemData
var count: int = 0
## Water carriers: waterings left (0..item.water_capacity).
var water: int = 0
## Things that burn down in use (the torch): game seconds the one in use has burnt.
var wear: float = 0.0


func _init(p_item: ItemData = null, p_count: int = 0) -> void:
	item = p_item
	count = p_count


## How much of the one in use is left, 0..1 (1 for things that don't wear).
func left() -> float:
	return clampf(1.0 - wear / item.light_seconds, 0.0, 1.0) if item and item.light_seconds > 0.0 else 1.0


func is_empty() -> bool:
	return item == null or count <= 0
