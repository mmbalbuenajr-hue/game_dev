class_name Harvesting
extends Node
## Sends the player's swings and F presses to the breakable world object in front of him
## (a Harvestable's HitArea on the interactables layer, at the tile he acts on): the axe chops
## trees and stumps, the pickaxe breaks rocks, any swing breaks twigs, bushes and mushrooms, and F
## picks up the small things (mushrooms, sticks, loose stones). Group: harvesting (and
## item_use_handler, for F). Emits object_broken so the minimap can drop felled trees.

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
## Where things were broken or picked up, in order (a felled tree, then its stump: the same place twice).
var _broken: Array[Vector2] = []
## Felled trees growing back.
var regrowth: TreeRegrowth


func _ready() -> void:
	add_to_group(&"harvesting")
	add_to_group(&"item_use_handler")
	regrowth = TreeRegrowth.new()
	regrowth.name = "Regrowth"
	regrowth.harvesting = self
	add_child(regrowth)
	_bind_player.call_deferred()


func _bind_player() -> void:
	_player = get_tree().get_first_node_in_group(&"player") as Player
	var wilds := Wilds.of(get_tree())
	if wilds:
		wilds.chunk_loaded.connect(_on_chunk_loaded)
	if _player:
		_player.tool_used.connect(_on_tool_used)


## What a swing of `item` counts as: its tool (&"axe", &"pickaxe", &"hoe", ...) or &"weapon".
static func tool_of(item: ItemData) -> StringName:
	if item == null:
		return &"hand"
	return item.tool if item.tool != &"" else &"weapon"


func _on_tool_used(item: ItemData, at: Vector2) -> void:
	var used := tool_of(item)
	var target := target_at(at, used)
	if target and target.can_harvest_with(used):
		hit_at(at, used)
		return
	# Nothing it can work on: if something hard is there it bounces off. Not when the swing met a monster,
	# nor for a hoe or shovel working the open tile beside it.
	if _player.last_swing_hits > 0 or (used in [&"hoe", &"shovel"] and _query(at, reach_radius).is_empty()):
		return
	if target:
		var hard := target.is_hard()
		hit_at(at, used)
		if hard:
			_player.bounce_off(item)
	elif _solid_at(at) and not _is_taken_down(at, used):
		_player.bounce_off(item, true)


## A piece of a house or a fort that this tool takes down: no bouncing off it.
func _is_taken_down(at: Vector2, used: StringName) -> bool:
	var home := get_tree().get_first_node_in_group(&"home") as Home
	var fort := get_tree().get_first_node_in_group(&"fort") as Fort
	return (home != null and home.takes(used, Home.tile_at(at))) or (fort != null and fort.takes(used, at))


## A solid thing that isn't a Harvestable (the workbench, the kiln, the well)?
func _solid_at(at: Vector2) -> bool:
	var query := PhysicsPointQueryParameters2D.new()
	query.collision_mask = WaterRules.SOLID
	for p: Vector2 in [at, _player.global_position + Player.facing_vector(_player.facing) * probe_ahead]:
		query.position = p
		for hit: Dictionary in get_viewport().get_world_2d().direct_space_state.intersect_point(query, 4):
			var body := hit["collider"] as Node
			if body is StaticBody2D and body.name != &"Bounds":
				return true
	return false


## Strikes the object at `at` with `used_tool`. Returns true when it broke.
func hit_at(at: Vector2, used_tool: StringName) -> bool:
	var target := target_at(at, used_tool)
	if target == null:
		return false
	var from := _player.global_position if _player else Vector2.INF
	var pos := target.global_position
	var broke := _strike(target, used_tool, from)
	Coop.tell(&"broke", [pos, used_tool, from, broke])
	return broke


## A giant goes through here: at most `most` trees, bushes and stones within `radius` px break before him (they leave nothing, and the trunks hurt nobody).
func trample(at: Vector2, radius: float, from: Vector2, most: int = 2) -> void:
	for h in _query(at, radius):
		if most <= 0:
			return
		if h.is_breaking() or h.tool not in [&"axe", &"pickaxe", &"any"]:
			continue
		most -= 1
		h.hits = 1
		h.loot = false
		h.crushes = false
		var pos := h.global_position
		var used: StringName = h.tool if h.tool != &"any" else &"axe"
		var broke := _strike(h, used, from)
		Coop.tell(&"broke", [pos, used, from, broke])


## Strikes it and, if it broke, remembers it (and lets a felled tree grow back).
func _strike(target: Harvestable, used_tool: StringName, from: Vector2) -> bool:
	var pos := target.global_position
	var falls := target.falls
	var prop := target.scene_file_path.get_file().get_basename()
	var wild := target.has_meta(&"forage") # (Forage keeps those)
	var picture := target.get_node_or_null(^"Sprite") as Sprite2D
	var flip := picture != null and picture.flip_h
	if not target.take_hit(used_tool, from):
		return false
	if not wild and not regrowth.broke(pos, prop, flip, falls):
		_broken.append(pos)
	object_broken.emit(pos, falls)
	return true


## The map's own tree stands at `at` again: it was never broken.
func forget(at: Vector2) -> void:
	_broken = _broken.filter(func(p: Vector2) -> bool: return p.distance_to(at) > 1.0)


## The map chunk `at` lies in (its parent for things put there), or Entities.
func chunk_for(at: Vector2) -> Node:
	var entities := get_tree().get_first_node_in_group(&"player").get_parent()
	var wilds := Wilds.of(get_tree())
	if wilds and wilds.chunk_at(at):
		return wilds.chunk_at(at)
	for node in entities.get_children():
		if node.is_in_group(&"map_chunk") and not node.has_meta(&"wild") and (node.get_meta(&"chunk_rect") as Rect2).has_point(at):
			return node
	return entities


## The breakable thing standing exactly at `at`, or null.
func thing_at(at: Vector2) -> Harvestable:
	for node in get_tree().get_first_node_in_group(&"player").get_parent().get_children():
		var chunk := node.is_in_group(&"map_chunk")
		if chunk and not (node.get_meta(&"chunk_rect") as Rect2).grow(64.0).has_point(at):
			continue
		for thing: Node in (node.get_children() if chunk else [node]):
			var h := thing as Harvestable
			if h and not h.is_breaking() and not h.is_queued_for_deletion() and h.global_position.distance_to(at) < 1.0:
				return h
	return null


## Another player's blow (co-op): the same thing is struck here; what it drops is his.
func remote_hit(pos: Vector2, used_tool: StringName, from: Vector2, broke: bool) -> void:
	var target := thing_at(pos)
	if target == null:
		_broke_unseen(pos, broke)
		return
	target.loot = false
	if target.can_harvest_with(used_tool):
		target.hits = 1 if broke else maxi(target.hits, 2)
	if not _strike(target, used_tool, from) and is_instance_valid(target):
		target.loot = true


## It stands in a part of the wilds that isn't up here: only written down.
func _broke_unseen(pos: Vector2, broke: bool) -> void:
	var wilds := Wilds.of(get_tree())
	if not broke or wilds == null or wilds.is_loaded(pos):
		return
	var prop := wilds.prop_at(pos)
	if not prop.is_empty() and not regrowth.broke(pos, prop[0], prop[2], WildsGen.is_tree(prop[0])):
		_broken.append(pos)


## A piece of the wilds is back: what he broke there is gone again, and what grows back is as far as it is.
func _on_chunk_loaded(key: Vector2i, chunk: Node2D) -> void:
	var r := Wilds.chunk_rect(key)
	var standing := {}
	for at in _broken:
		if not r.has_point(at) or not Wilds.is_wild(at):
			continue
		if standing.is_empty():
			for thing in chunk.get_children():
				if thing is Harvestable:
					standing[Vector2i((thing as Harvestable).global_position.round())] = thing
		_take_away(at, standing)
	regrowth.restore(r)


func _take_away(at: Vector2, standing: Dictionary) -> void:
	var key := Vector2i(at.round())
	var thing := standing.get(key) as Harvestable
	if thing == null:
		return
	var left := thing.vanish() as Harvestable
	if left:
		standing[key] = left
	else:
		standing.erase(key)
	object_broken.emit(at, thing.falls)


## The woodcutter's blow at `target`. Returns the logs in it when it falls, 0 while it stands.
func townsman_hit(target: Harvestable, from: Vector2) -> int:
	var pos := target.global_position
	var logs := int(target.roll_drops().get(&"logs", 0))
	target.loot = false # he shoulders it himself
	var broke := _strike(target, &"axe", from)
	if not broke:
		target.loot = true
	Coop.tell(&"broke", [pos, &"axe", from, broke])
	return logs if broke else 0


## F: picks up a small thing (mushrooms, sticks, a loose stone) on the tile in front.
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


# ---------------------------------------------------------------- saving (SaveGame)


func save_state() -> Dictionary:
	return {"broken": PackedVector2Array(_broken), "regrow": regrowth.save_state()}


## Takes away everything that had been broken (on a freshly loaded map), leaving the stumps.
func load_state(state: Dictionary) -> void:
	var standing := {} # rounded position -> Harvestable
	var entities := _player.get_parent() if _player else get_tree().get_first_node_in_group(&"player").get_parent()
	for node in entities.get_children():
		for thing: Node in (node.get_children() if node.is_in_group(&"map_chunk") else [node]):
			if thing is Harvestable and not thing.is_queued_for_deletion():
				standing[Vector2i((thing as Harvestable).global_position.round())] = thing
	_broken.clear()
	for at: Vector2 in state.get("broken", PackedVector2Array()):
		_broken.append(at)
		_take_away(at, standing)
	regrowth.load_state(state.get("regrow", []))
