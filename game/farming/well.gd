class_name Well
extends Node2D
## A well: use a bucket while facing it to fill the bucket up (FarmLand checks group
## "water_source"). Origin at the base of the well; its stone ring is solid (Body).

## Size of the solid ring at the base, centred on the origin and extending up from it.
@export var footprint := Vector2(30, 14)
## How far beyond the ring a bucket still reaches the water.
@export var reach: float = 14.0


func _ready() -> void:
	add_to_group(&"water_source")


func reaches(point: Vector2) -> bool:
	var ring := Rect2(global_position - Vector2(footprint.x / 2.0, footprint.y), footprint)
	return ring.grow(reach).has_point(point)
