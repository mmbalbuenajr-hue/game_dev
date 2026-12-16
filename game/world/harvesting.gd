class_name Harvesting
extends Node
## Sends the player's swings and E presses to the breakable world object in front of him
## (a Harvestable's HitArea on the interactables layer, at the tile he acts on): the axe chops
## trees and stumps, the pickaxe breaks rocks, any swing breaks twigs, bushes and mushrooms, and E
## picks up the small things (mushrooms, sticks, loose stones). Group: harvesting (and
## item_use_handler, for E). Emits object_broken so the minimap can drop felled trees.

## A Harvestable broke at `at` (world position). `was_tree`: it fell over.
signal object_broken(at: Vector2, was_tree: bool)

## Physics layers of what tools can hit (interactables).
@export_flags_2d_physics var target_mask: int = 1 << 6
## Radius around the tile centre that counts as hitting an object there, in pixels. Small, so a
## swing at an empty tile next to a tree doesn't hit the tree.
@export var reach_radius: float = 3.0
## Footprints are smaller than a tile, so the player can stand inside an object's tile (walking up
## to a rock from the north) and the tile in front is then past it. So a swing also reaches this
## far ahead of his feet, within probe_radius.
@export var probe_ahead: float = 10.0
@export var probe_radius: float = 6.0

var _player: Player


func _ready() -> void:
	add_to_group(&"harvesting")
	add_to_group(&"item_use_handler")
	_bind_player.call_deferred()


func _bind_player() -> void:
	_player = get_tree().get_first_node_in_group(&"player") as Player
	if _player:
		_player.tool_used.connect(_on_tool_used)


## What a swing of `item` counts as: its tool (&"axe", &"pickaxe", &"hoe", ...) or &"weapon".
static func tool_of(item: ItemData) -> StringName:
	if item == null:
		return &"hand"
	return item.tool if item.tool != &"" else &"weapon"


func _on_tool_used(item: ItemData, at: Vector2) -> void:
	hit_at(at, tool_of(item))


## Strikes the object at `at` with `used_tool`. Returns true when it broke.
func hit_at(at: Vector2, used_tool: StringName) -> bool:
	var target := target_at(at, used_tool)
	if target == null:
		return false
	var from := _player.global_position if _player else Vector2.INF
	var falls := target.falls
	var pos := target.global_position
	if target.take_hit(used_tool, from):
		object_broken.emit(pos, falls)
		return true
	return false


## E: picks up a small thing (mushrooms, sticks, a loose stone) on the tile in front.
func interact(at: Vector2) -> bool:
	var target := target_at(at, &"hand")
	if target == null or target.tool != &"hand":
		return false
	return hit_at(at, &"hand")


## The breakable object a swing at `at` hits: whatever is on that tile or just ahead of the
## player's feet; one the tool can break first, else the nearest.
func target_at(at: Vector2, used_tool: StringName) -> Harvestable:
	var found := _query(at, reach_radius)
	var probe := at
	if _player:
		probe = _player.global_position + Player.facing_vector(_player.facing) * probe_ahead
		for h: Harvestable in _query(probe, probe_radius):
			if not h in found:
				found.append(h)
	var best: Harvestable = null
	var best_score := INF
	for h in found:
		if h.is_breaking():
			continue
		var d := minf(h.global_position.distance_to(at), h.global_position.distance_to(probe))
		var score := d + (0.0 if h.can_harvest_with(used_tool) else 1000.0)
		if score < best_score:
			best_score = score
			best = h
	return best


func _query(at: Vector2, radius: float) -> Array[Harvestable]:
	var out: Array[Harvestable] = []
	var shape := CircleShape2D.new()
	shape.radius = radius
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.transform = Transform2D(0.0, at)
	query.collision_mask = target_mask
	query.collide_with_areas = true
	query.collide_with_bodies = false
	for hit: Dictionary in get_viewport().get_world_2d().direct_space_state.intersect_shape(query, 16):
		var area := hit["collider"] as Node
		var h := area.get_parent() as Harvestable if area else null
		if h and not h in out:
			out.append(h)
	return out
