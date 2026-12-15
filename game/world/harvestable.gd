class_name Harvestable
extends Node2D
## A world object the player will later be able to collect (chop, mine or pick up).
## Data comes from game/world/props_catalog.json via tools/build_prototype_scenes.gd.
##
## Scene layout (origin = where the object meets the ground):
##   Sprite   — the art, base-anchored
##   Body     — StaticBody2D on the "world" layer, the solid footprint (only on solid objects)
##   HitArea  — Area2D on the "interactables" layer, what tools/cursor target
##
## Not wired to player input yet: harvesting arrives with the tools milestone.

signal hit_taken(remaining: int)
signal harvested(drop: StringName, amount: int)

## Tool needed: &"hand", &"axe", &"pickaxe" (or &"" for decoration that can't be collected).
@export var tool: StringName = &"hand"
## Item id this object drops when collected.
@export var drop: StringName = &""
@export var drop_amount: int = 1
## Hits with the right tool before it is collected.
@export var hits: int = 1

@onready var sprite: Sprite2D = $Sprite


func can_harvest_with(used_tool: StringName) -> bool:
	return tool != &"" and (tool == &"hand" or used_tool == tool)


## Call when the player strikes this object. Returns true when it was collected.
func take_hit(used_tool: StringName) -> bool:
	if not can_harvest_with(used_tool):
		_shake(1.0)
		return false
	hits -= 1
	hit_taken.emit(hits)
	if hits > 0:
		_shake(2.0)
		return false
	harvested.emit(drop, drop_amount)
	queue_free()
	return true


func _shake(pixels: float) -> void:
	var t := create_tween()
	t.tween_property(sprite, "position:x", pixels, 0.05)
	t.tween_property(sprite, "position:x", -pixels, 0.08)
	t.tween_property(sprite, "position:x", 0.0, 0.05)
