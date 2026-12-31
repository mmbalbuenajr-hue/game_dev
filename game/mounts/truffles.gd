class_name Truffles
extends Node
## Truffles in the ground (docs/mounts.md): nobody sees them; the pig smells where one lies (`near`) and digs it up when it stands on it. They come to be when it
## sniffs, a few at a time, somewhere free in the wild. Each PC has its own. Made when first asked for.

const ITEM := "res://data/items/truffle.tres"
const MOST := 3
const PICKUP := preload("res://game/items/item_pickup.gd")

var spots: Array[Vector2] = []


static func of(tree: SceneTree) -> Truffles:
	var t := tree.get_first_node_in_group(&"truffles") as Truffles
	if t == null:
		t = Truffles.new()
		t.name = "Truffles"
		t.add_to_group(&"truffles")
		tree.current_scene.add_child(t)
	return t


## The nearest to `at`, a new one if there is none close by; INF: not here.
func near(at: Vector2) -> Vector2:
	var best := Vector2.INF
	for s in spots:
		if s.distance_to(at) < 420.0 and s.distance_to(at) < best.distance_to(at):
			best = s
	return best if best != Vector2.INF else _grow(at)


func at(place: Vector2, reach: float) -> bool:
	return spots.any(func(s: Vector2) -> bool: return s.distance_to(place) < reach)


func _grow(round_: Vector2) -> Vector2:
	var spawner := get_tree().get_first_node_in_group(&"monster_spawner") as MonsterSpawner
	if spawner == null:
		return Vector2.INF
	for attempt in 40:
		var to := (round_ + Vector2.from_angle(randf() * TAU) * randf_range(110.0, 280.0)).round()
		var tile := Home.tile_at(to)
		if TownPlan.TOWN.grow(3).has_point(tile) or Fort.enclosed(get_tree(), to):
			continue
		if [Vector2.ZERO, Vector2(9, 0), Vector2(-9, 0), Vector2(0, 8), Vector2(0, -8)].all(func(o: Vector2) -> bool: return spawner.is_free(to + o)):
			spots.append(to)
			if spots.size() > MOST:
				spots.pop_front()
			return to
	return Vector2.INF


func dig_up(place: Vector2, him: Player) -> void:
	for s: Vector2 in spots.duplicate():
		if s.distance_to(place) < 18.0:
			spots.erase(s)
			for i in 1 + int(randf() < 0.3):
				var p := Node2D.new()
				p.set_script(PICKUP)
				p.set(&"item", load(ITEM))
				p.position = s + Vector2(0, -3)
				him.get_parent().add_child(p)
				p.call(&"pop", Vector2(randf_range(-18, 18), randf_range(8, 18)))
			him.play_sound(&"pig_grunt")
			return
