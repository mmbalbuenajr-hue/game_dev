extends SceneTree
## Lays the town of TownPlan out on the forest's map (game/world/test_map.tscn): its ground and streets, the roads
## from the gates to the old map's edge, no trees or bushes in the way, and the old map's edges as open as the wilds
## beyond; then the village's own trees (TownPlan.TREES), small rocks, weeds and shrubs. Works on the scene as it is (hand edits stay). Safe to run again.
## godot --headless --path . --script res://tools/town_layout.gd

const MAP := "res://game/world/test_map.tscn"
const OLD := ["TentOld", "Bedroll"] ## of the first camp: nobody needs a tent in a town
const KEEP := ["LogSeat", "FirewoodPile", "StumpAxe", "Well", "Workbench", "CharcoalKiln", "Bonfire", "Player", "Boat"]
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
	for n: String in OLD:
		var node := root.get_node_or_null("Entities/" + n)
		if node:
			node.get_parent().remove_child(node)
			node.free()
	var front := town.grow_individual(2, 0, 2, 5) # crowns there would hide the walls
	for chunk in root.get_node(^"Entities").get_children():
		if not chunk.is_in_group(&"map_chunk"):
			continue
		for node: Node2D in chunk.get_children():
			var at := node.position / 16.0
			var solid := node.has_node(^"Body")
			var tree := node.has_node(^"Canopy")
			var out := node.has_meta(&"town") # what an earlier run planted
			if out:
				pass
			elif town.has_point(at):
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
	print("planted %d things in the town" % _plant(root, ground, water, letters))
	var packed := PackedScene.new()
	packed.pack(root)
	ResourceSaver.save(packed, MAP)
	print("painted %d tiles, took %d things away (%d at the old edges)" % [painted, gone, thinned])
	root.free()
	quit()


## Trees where the plan has them; then, on whatever is free, weeds by the walls, stones by the lanes, a bush or a fern.
func _plant(root: Node, ground: TileMapLayer, water: TileMapLayer, letters: Dictionary) -> int:
	var entities := root.get_node(^"Entities")
	var chunks: Array[Node] = entities.get_children().filter(func(n: Node) -> bool: return n.is_in_group(&"map_chunk"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 1342
	var there: Array[Vector2] = [] # what stands already, tiles
	for chunk in chunks:
		for n: Node2D in chunk.get_children():
			if Rect2(TownPlan.TOWN).has_point(n.position / 16.0):
				there.append(n.position / 16.0)
	var camp: Array[Rect2] = []
	for n: String in KEEP:
		var node := entities.get_node_or_null(n) as Node2D
		if node and node.has_node(^"Sprite") and node.name != &"Player":
			var s := node.get_node(^"Sprite")
			var r := (s as Sprite2D).get_rect() if s is Sprite2D else Rect2(-24, -40, 48, 48)
			camp.append(Rect2((r.position + node.position) / 16.0, r.size / 16.0).grow_individual(0.8, 0.4, 0.8, 1.6))
	var n_planted := 0
	for row: Array in TownPlan.TREES:
		_put(root, chunks, row[0], row[1])
		n_planted += 1
	var pens: Array = TownPlan.PENS.values().map(func(p: Dictionary) -> Rect2i: return p["rect"])
	var bare: Array[Rect2i] = [TownPlan.STABLE, TownPlan.NEST]
	for plot: Dictionary in TownPlan.PLOTS.values(): # (TownField sows its own weeds and flowers there)
		bare.append((plot["rect"] as Rect2i).grow(1))
	var houses: Array[Rect2i] = [HomeStarter.HOUSE]
	var doors: Array[Vector2i] = HomeStarter.DOORS.duplicate()
	for b: Dictionary in TownPlan.BUILDINGS.values():
		houses.append(b["rect"])
		for d: Vector2i in b["doors"]:
			doors.append((b["rect"] as Rect2i).position + d)
	var spots: Array[Vector2] = [] # where the townsfolk work and stand (routine.json, TownsmanData.spots): no rock there
	var found := RegEx.create_from_string("\\[\\s*(\\d+),\\s*(\\d+)\\s*\\]")
	for m in found.search_all(FileAccess.get_file_as_string("res://data/town/routine.json")):
		spots.append(Vector2(int(m.get_string(1)) + 0.5, int(m.get_string(2)) + 0.5))
	for file in DirAccess.get_files_at("res://data/town"):
		if file.ends_with(".tres"):
			var man := load("res://data/town/" + file) as TownsmanData
			if man:
				for spot in man.spots:
					spots.append(spot + Vector2(0.5, 0.5))
	var inner := TownPlan.TOWN.grow(-2)
	for y in range(inner.position.y + 2, inner.end.y):
		for x in range(inner.position.x, inner.end.x):
			var cell := Vector2i(x, y)
			if houses.any(func(r: Rect2i) -> bool: return r.has_point(cell)) or bare.any(func(r: Rect2i) -> bool: return r.has_point(cell)) or _by_water(water, cell):
				continue
			if doors.any(func(d: Vector2i) -> bool: return absi(d.x - x) <= 1 and y > d.y and y < d.y + 5):
				continue
			var at := Vector2(cell) + Vector2(rng.randf_range(0.15, 0.85), rng.randf_range(0.45, 0.95))
			var roll := rng.randf()
			var tree := INF
			for row: Array in TownPlan.TREES:
				tree = minf(tree, at.distance_to(row[1]))
			if tree < 1.3 or camp.any(func(r: Rect2) -> bool: return r.has_point(at)) or there.any(func(o: Vector2) -> bool: return o.distance_to(at) < 0.7):
				continue
			var grass := (letters[ground.get_cell_atlas_coords(cell)] as String).count("G")
			var foot := houses.any(func(r: Rect2i) -> bool: return (y == r.end.y and x >= r.position.x and x < r.end.x) or (x in [r.position.x - 1, r.end.x] and y > r.end.y - 5 and y <= r.end.y))
			var close := TownPlan.YARD.any(func(q: Array) -> bool: return Rect2(Vector2(q[1] as Vector2i) - Vector2(1, 1), Vector2(5, 3)).has_point(at))
			var chances: Array = []
			if pens.any(func(r: Rect2i) -> bool: return r.has_point(cell)):
				chances = [["clump", 0.14]]
			elif foot:
				chances = [["clump", 0.42], ["fern", 0.07], ["grass_tuft", 0.1], ["stones", 0.05]]
			elif grass == 4:
				chances = [["clump", 0.24], ["grass_tuft", 0.05], ["fern", 0.025], ["stones", 0.022], ["rock_small", 0.02], ["shrub_leafy", 0.014], ["bush_round", 0.012], ["sapling", 0.006]]
				if tree < 4.0:
					chances.append_array([["mushrooms", 0.05], ["fern", 0.06], ["sticks", 0.03]])
			elif grass > 0:
				chances = [["clump", 0.3], ["rock_small", 0.035], ["stones", 0.05], ["grass_tuft", 0.04]]
			else:
				chances = [["stones", 0.014]]
			for c: Array in chances:
				roll -= c[1]
				if roll < 0.0:
					var prop: String = "grass_clump_%d" % rng.randi_range(1, 8) if c[0] == "clump" else c[0]
					if c[0] != "clump" and (close or spots.any(func(o: Vector2) -> bool: return o.distance_to(at) < 1.6)):
						break
					_put(root, chunks, prop, at)
					there.append(at)
					n_planted += 1
					break
	return n_planted


func _put(root: Node, chunks: Array[Node], prop: String, at: Vector2) -> void:
	var node := (load("res://game/world/props/%s.tscn" % prop) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE) as Node2D
	node.position = (at * 16.0).round()
	node.set_meta(&"town", true)
	if prop.begins_with("grass_clump"):
		node.add_to_group(&"ground_cover", true)
	for chunk in chunks:
		if (chunk.get_meta(&"chunk_rect") as Rect2).has_point(node.position):
			chunk.add_child(node, true)
			node.owner = root
			return
	push_error("no chunk at %s" % at)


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
