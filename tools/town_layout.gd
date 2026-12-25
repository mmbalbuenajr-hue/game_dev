extends SceneTree
## Lays the town of TownPlan out on the forest's map (game/world/test_map.tscn): its ground and streets, the roads
## from the gates to the old map's edge, no trees or bushes in the way, and the old map's edges as open as the wilds
## beyond. Works on the scene as it is (hand edits stay). Safe to run again.
## godot --headless --path . --script res://tools/town_layout.gd

const MAP := "res://game/world/test_map.tscn"
const KEEP := ["TentOld", "Bedroll", "LogSeat", "FirewoodPile", "StumpAxe", "Well", "Workbench", "CharcoalKiln", "Bonfire", "Player", "Boat"]
var gen: WildsGen


func _initialize() -> void:
	var root := (load(MAP) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_MAIN)
	var ground := root.get_node(^"Ground") as TileMapLayer
	var water := root.get_node(^"Water") as TileMapLayer
	var wang := Wilds._wang_of(ground.tile_set.get_source(0) as TileSetAtlasSource)
	gen = WildsGen.new(wang)
	var letters := {} # tile -> its corners
	for key: String in wang:
		letters[wang[key]] = key
	var core := WildsGen.CORE
	# the ground, corner by corner
	var changed := {}
	for y in core.size.y + 1:
		for x in core.size.x + 1:
			var at := Vector2(x, y)
			var want := TownPlan.ground(at)
			if want < 0 and gen.road(at) < WildsGen.ROAD_HALF:
				want = 0
			if want == 1 and _by_water(water, Vector2i(x, y)):
				want = 0 # the pond keeps its muddy shore
			if want >= 0:
				changed[Vector2i(x, y)] = want
	var painted := 0
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for y in core.size.y:
		for x in core.size.x:
			var cell := Vector2i(x, y)
			var was: String = letters[ground.get_cell_atlas_coords(cell)]
			var now := ""
			for i in 4:
				var c := cell + Vector2i(i & 1, i >> 1)
				now += was[i] if not changed.has(c) else ("G" if changed[c] == 1 else "D")
			if now != was and water.get_cell_source_id(cell) < 0:
				ground.set_cell(cell, 0, wang[now], rng.randi_range(0, 7) if now in ["GGGG", "DDDD"] else 0)
				painted += 1
	# what stands in the way
	var gone := 0
	var thinned := 0
	var town := Rect2(TownPlan.TOWN)
	var front := town.grow_individual(2, 0, 2, 5) # crowns there would hide the walls
	for chunk in root.get_node(^"Entities").get_children():
		if not chunk.is_in_group(&"map_chunk"):
			continue
		for node: Node2D in chunk.get_children():
			var at := node.position / 16.0
			var solid := node.has_node(^"Body")
			var tree := node.has_node(^"Canopy")
			var out := false
			if town.has_point(at):
				out = solid or tree or TownPlan.building_at(Vector2i(at.floor())) != &"" or _in_yard(at)
				for corner: Vector2 in [Vector2.ZERO, Vector2.RIGHT, Vector2.DOWN, Vector2.ONE]:
					out = out or TownPlan.ground(at.floor() + corner) == 0
			elif front.has_point(at) and tree:
				out = true
			else:
				var way := gen.road(at)
				out = way < WildsGen.ROAD_HALF + (1.6 if solid or tree else 0.2)
				if not out and tree: # the old map ended in a thicket: as open now as the land beyond it
					var edge := minf(minf(node.position.x, core.size.x * 16.0 - node.position.x), minf(node.position.y, core.size.y * 16.0 - node.position.y))
					var bias := pow(clampf(1.0 - edge / 160.0, 0.0, 1.0), 2.0) * 0.55
					var free := clampf(((gen._thick.get_noise_2dv(node.position) + 1.0) * 0.5 - 0.55) * 1.2, 0.0, 0.5)
					if bias > 0.02 and not node.has_meta(&"stays"):
						if rng.randf() > (free + 0.03) / (free + bias + 0.03):
							thinned += 1
							out = true
						else:
							node.set_meta(&"stays", true)
			if out:
				chunk.remove_child(node)
				node.free()
				gone += 1
	var packed := PackedScene.new()
	packed.pack(root)
	ResourceSaver.save(packed, MAP)
	print("painted %d tiles, took %d things away (%d at the old edges)" % [painted, gone, thinned])
	root.free()
	quit()


func _by_water(water: TileMapLayer, corner: Vector2i) -> bool:
	for y in range(-2, 2):
		for x in range(-2, 2):
			if water.get_cell_source_id(corner + Vector2i(x, y)) >= 0:
				return true
	return false


func _in_yard(at: Vector2) -> bool:
	if Rect2(TownPlan.STABLE).has_point(at) or Rect2(TownPlan.NEST).has_point(at):
		return true
	for row: Array in TownPlan.YARD:
		if Rect2(Vector2(row[1] as Vector2i) - Vector2(0.5, 0.5), Vector2(4.5, 2.5)).has_point(at):
			return true
	return false
