class_name ItemStack
extends RefCounted
## Some number of one item in an inventory slot.

var item: ItemData
var count: int = 0
## Water carriers: waterings left (0..item.water_capacity).
var water: int = 0


func _init(p_item: ItemData = null, p_count: int = 0) -> void:
	item = p_item
	count = p_count


func is_empty() -> bool:
	return item == null or count <= 0
