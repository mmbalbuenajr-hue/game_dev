class_name Wilds
extends Node
## The great forest round the old map (group wilds; made by the forest's map, test_map.gd). WildsGen knows what
## grows where; this puts chunks of it into the world round every player and the camera and takes them away
## again behind him. The old map in the middle (WildsGen.CORE) always stands.
##
## A chunk is a y-sorted Node2D in group map_chunk (meta chunk_rect) under Entities, like the old map's, so
## whatever looks through those finds what grows here too. What he changes out here is kept by those who keep it
## for the old map (Harvesting, TallGrass, Fort, Home...): `chunk_loaded` tells them a chunk is back.
## While he flies none of that is put up: he sees pictures of it (FarLand), and only where he comes down
## (ready_for) does the real thing stand. What grows where is worked out beside the game (LandWorker).
## Without the wilds (a dungeon) `Wilds.of` is null.

signal chunk_loaded(key: Vector2i, chunk: Node2D)
signal chunk_unloaded(key: Vector2i)

const AHEAD := 330.0 ## px past the edge of the screen that stands already
const BEHIND := 720.0 ## px past it that is let go
const FOR_OTHERS := 700.0 ## px round the other players (the host's monsters walk there)
const FRAME_MS := 2.2
const GROUND_ART := 0 # the ground tileset's source

const LANDING := Vector2(380, 250) ## px round the place he comes down at, at the usual view

var gen: WildsGen
var far: FarLand
var wet: Dictionary = {} ## cells with water
var ground: TileMapLayer
var entities: Node2D
var decor: Node2D
var _chunks: Dictionary = {} # key -> Node2D
var _data: Dictionary = {} # key -> what WildsGen says of it (the last few, loaded or not)
var _lilies: Dictionary = {} # key -> Node2D
var _job: Dictionary = {}
var _ripe: Array = [] # [frames left, key, how many listeners know]: standing, but not yet in the physics space
var _scenes: Dictionary = {}
var _look: float = 0.0
var _worker := LandWorker.new()
var _task: int = -1
var threads: bool = not OS.has_feature("web") ## (the web build has none)
var _asked: Dictionary = {} # what the worker is at
var _asks: Array[Vector2i] = [] # chunks somebody wants to know about
var _rush: float = 0.0 # s: he wants to land here
var _dying: Array = [] # [node, chunk, row]: chunks let go, a little each frame
var _bare: Dictionary = {} # cells out here somebody built or dug on
var _bare_old: float = 0.0
var _was_flat := false
var _seen_from := Rect2()


static func of(tree: SceneTree) -> Wilds:
	return tree.get_first_node_in_group(&"wilds") as Wilds if tree else null


## The land's tiles (the old map's own where there are no wilds).
static func land(tree: SceneTree) -> Rect2i:
	if of(tree):
		return WildsGen.RECT
	var floor_layer := tree.get_first_node_in_group(&"world_ground") as TileMapLayer
	return floor_layer.get_used_rect() if floor_layer else Rect2i()


func _init() -> void:
	name = "Wilds"
	add_to_group(&"wilds")


func setup(ground_: TileMapLayer, entities_: Node2D, decor_: Node2D, water: TileMapLayer, ponds: Node) -> void:
	ground = ground_
	entities = entities_
	decor = decor_
	gen = WildsGen.new(_wang_of(ground.tile_set.get_source(GROUND_ART) as TileSetAtlasSource))
	_fill_waters(water, ponds)
	_worker.gen = WildsGen.new(_wang_of(ground.tile_set.get_source(GROUND_ART) as TileSetAtlasSource))
	_worker.wet = wet
	far = FarLand.new()
	far.setup(ground, gen)
	var plots := ground.get_parent().get_node_or_null(^"FarmLand")
	ground.get_parent().add_child(far)
	if plots:
		ground.get_parent().move_child(far, plots.get_index())
	_listen.call_deferred()


## The water lies: the worker and the grass keep off it.
func note_water(water: TileMapLayer) -> void:
	for cell in water.get_used_cells():
		wet[cell] = true


func _listen() -> void:
	var harvesting := get_tree().get_first_node_in_group(&"harvesting") as Harvesting
	if harvesting:
		harvesting.object_broken.connect(func(at: Vector2, _tree: bool) -> void: far.changed(at))


func _exit_tree() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


## Corner letters (G grass, D dirt) -> tile, read off the tileset's terrain.
static func _wang_of(source: TileSetAtlasSource) -> Dictionary:
	var out := {}
	for i in source.get_tiles_count():
		var at := source.get_tile_id(i)
		var data := source.get_tile_data(at, 0)
		var key := ""
		for side: TileSet.CellNeighbor in [TileSet.CELL_NEIGHBOR_TOP_LEFT_CORNER, TileSet.CELL_NEIGHBOR_TOP_RIGHT_CORNER,
				TileSet.CELL_NEIGHBOR_BOTTOM_LEFT_CORNER, TileSet.CELL_NEIGHBOR_BOTTOM_RIGHT_CORNER]:
			key += "G" if data.get_terrain_peering_bit(side) == 0 else "D"
		out[key] = at
	return out


## All the water is there from the start (it is little): fishing, the maps and the shores ask the Water layer.
func _fill_waters(water: TileMapLayer, ponds: Node) -> void:
	if water == null:
		return
	var tiles := _wang_of(water.tile_set.get_source(0) as TileSetAtlasSource) # here G is the water, D the bank
	var rng := RandomNumberGenerator.new()
	rng.seed = WildsGen.SEED
	for w in gen.all_waters():
		var far := ceili(float(w["reach"])) + 3
		var at := Vector2i(w["at"])
		var side := far * 2 + 1
		var wet := PackedByteArray()
		wet.resize(side * side)
		for y in side:
			for x in side:
				wet[y * side + x] = 1 if gen.shore(Vector2(at + Vector2i(x - far, y - far))) < 0.0 else 0
		for y in side - 1:
			for x in side - 1:
				var i := y * side + x
				var key := ("G" if wet[i] else "D") + ("G" if wet[i + 1] else "D") + ("G" if wet[i + side] else "D") + ("G" if wet[i + side + 1] else "D")
				if key != "DDDD":
					water.set_cell(at + Vector2i(x - far, y - far), 0, tiles[key], rng.randi_range(0, 7) if key == "GGGG" else 0)
		if ponds:
			var marker := Marker2D.new()
			marker.name = "Water_%d_%d" % [at.x, at.y]
			marker.position = Vector2(at) * 16.0
			marker.set_meta(&"pond_name", w["name"])
			marker.set_meta(&"rx", float(w["reach"]) * 16.0)
			marker.set_meta(&"ry", float(w["reach"]) * 11.0)
			marker.set_meta(&"water_area", "res://data/fishing/areas/%s.tres" % ("lake" if w["lake"] else "pond"))
			marker.add_to_group(&"pond")
			ponds.add_child(marker)


# ---------------------------------------------------------------- asking

static func key_at(world: Vector2) -> Vector2i:
	return Vector2i((world / (WildsGen.CHUNK * 16.0)).floor())


static func chunk_rect(key: Vector2i) -> Rect2:
	var side := WildsGen.CHUNK * 16.0
	return Rect2(Vector2(key) * side, Vector2(side, side))


## Out in the wilds (not on the old map)?
static func is_wild(world: Vector2) -> bool:
	return not WildsGen.CORE.has_point(Vector2i((world / 16.0).floor()))


## The ground tile's picture at a cell, whether it is on the screen or not.
func atlas(cell: Vector2i) -> Vector2i:
	if WildsGen.CORE.has_point(cell) or ground.get_cell_source_id(cell) >= 0:
		return ground.get_cell_atlas_coords(cell)
	return gen.atlas(cell) if WildsGen.RECT.has_point(cell) else Vector2i(-1, -1)


func is_loaded(world: Vector2) -> bool:
	return not is_wild(world) or _chunks.has(key_at(world))


func chunk_at(world: Vector2) -> Node2D:
	return _chunks.get(key_at(world)) if is_wild(world) else null


func chunks() -> Dictionary:
	return _chunks


## What WildsGen says of a chunk.
func data(key: Vector2i) -> Dictionary:
	if not _data.has(key):
		_keep(key, gen.chunk(key))
	return _data[key]


func _keep(key: Vector2i, what: Dictionary) -> void:
	if _data.size() > 200:
		for old: Vector2i in _data.keys().slice(0, 50):
			if not _chunks.has(old):
				_data.erase(old)
	_data[key] = what


## Is that known already? If not it is worked out beside the game; ask again in a few frames.
func knows(key: Vector2i) -> bool:
	if _data.has(key):
		return true
	if not key in _asks:
		_asks.append(key)
	return false


## The thing that grows at exactly that spot, loaded or not: [name, position, flipped], or [].
func prop_at(world: Vector2) -> Array:
	if is_wild(world):
		for p: Array in data(key_at(world))["props"]:
			if (p[1] as Vector2).distance_to(world) < 1.0:
				return p
	return []


## Free ground out here by what WildsGen says (no trees, rocks or water), loaded or not.
func is_open(world: Vector2) -> bool:
	var cell := Vector2i((world / 16.0).floor())
	if not WildsGen.RECT.grow(-2).has_point(cell):
		return false
	var key := key_at(world)
	return not (data(key)["solid"] as Dictionary).has(cell - key * WildsGen.CHUNK) and gen.shore(Vector2(cell) + Vector2(0.5, 0.5)) > 1.0


# ---------------------------------------------------------------- coming and going

func _views(margin: float) -> Array[Rect2]:
	var out: Array[Rect2] = []
	if is_high():
		var him := _him()
		if _rush > 0.0 or not him.mount.flying or him.velocity.length() < 60.0: # hovering: he may want to land
			out.append(_landing(him.global_position).grow(maxf(margin - AHEAD, 0.0)))
	else:
		out.append(_view().grow(margin))
	if Coop.hosting():
		for who in Coop.players(get_tree()):
			out.append(Rect2(who.global_position, Vector2.ZERO).grow(FOR_OTHERS + margin - AHEAD))
	return out


func _wanted(views: Array[Rect2]) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var side := WildsGen.CHUNK * 16.0
	for v in views:
		for y in range(floori(v.position.y / side), floori(v.end.y / side) + 1):
			for x in range(floori(v.position.x / side), floori(v.end.x / side) + 1):
				var key := Vector2i(x, y)
				if not key in out and _has_wild(key):
					out.append(key)
	return out


func _view() -> Rect2:
	return get_viewport().get_canvas_transform().affine_inverse() * get_viewport().get_visible_rect()


func _him() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


## He is up in the air (this player).
func is_high() -> bool:
	var him := _him()
	return him != null and him.mount != null and him.mount.air > 0.0


## The great forest is only a picture now?
static func is_flat(tree: SceneTree) -> bool:
	var wilds := of(tree)
	return wilds != null and wilds.far != null and wilds.far.flat


static func _landing(at: Vector2) -> Rect2:
	return Rect2(at - LANDING / CameraZoom.goal, LANDING * 2.0 / CameraZoom.goal)


## Does the real land stand where he wants to come down? If not it is put up at once: ask again.
func ready_for(at: Vector2) -> bool:
	_rush = 0.6
	for key in _wanted([_landing(at)]):
		if not _chunks.has(key) or _ripe.any(func(r: Array) -> bool: return r[1] == key):
			return false
	return true


static func _has_wild(key: Vector2i) -> bool:
	var r := Rect2i(key * WildsGen.CHUNK, Vector2i(WildsGen.CHUNK, WildsGen.CHUNK))
	return WildsGen.RECT.intersects(r) and not WildsGen.CORE.encloses(r)


func _process(delta: float) -> void:
	if gen == null:
		return
	_rush = maxf(_rush - delta, 0.0)
	var high := is_high()
	var him := _him()
	var winged := him != null and him.mount != null and him.mount.data.flies # (the first pictures are painted before he takes off)
	_serve(winged)
	_see(high, winged, delta)
	var view := _view()
	if view.position.distance_to(_seen_from.position) > 8.0 or not view.size.is_equal_approx(_seen_from.size):
		_seen_from = view
		for key: Vector2i in _chunks:
			_hide(key)
	_bury()
	var until := Time.get_ticks_usec() + int((7.0 if _rush > 0.0 else FRAME_MS) * clampf(delta * 60.0, 1.0, 4.0) * 1000.0) # (more at a time on a slow PC, and when he wants to land)
	for i in range(_ripe.size() - 1, -1, -1):
		_ripe[i][0] -= 1
	while not _ripe.is_empty() and _ripe[0][0] <= 0:
		var key: Vector2i = _ripe[0][1]
		var told := chunk_loaded.get_connections()
		var n: int = _ripe[0][2]
		if n >= told.size() or not _chunks.has(key):
			_ripe.remove_at(0)
			continue
		_ripe[0][2] = n + 1 # one listener a frame
		(told[n]["callable"] as Callable).call(key, _chunks[key])
		if _rush <= 0.0 or Time.get_ticks_usec() > until:
			return
	if not _job.is_empty():
		_work(until)
		return
	_look -= delta
	if _look > 0.0 and _rush <= 0.0:
		return
	_look = 0.12
	var middle := _view().get_center()
	var best := Vector2i.MAX
	var near := INF
	for key in _wanted(_views(AHEAD)):
		if _chunks.has(key):
			continue
		var d := chunk_rect(key).get_center().distance_squared_to(middle)
		if d < near:
			near = d
			best = key
	if best != Vector2i.MAX:
		_look = 0.0
		if knows(best):
			_begin(best)
		return
	var keep := _views(BEHIND)
	for key: Vector2i in _chunks.keys():
		if _dying.size() < 2 and not keep.any(func(v: Rect2) -> bool: return v.intersects(chunk_rect(key))):
			_drop(key)
			return


# ---------------------------------------------------------------- beside the game, and from the air

## Hands the worker its next job and takes what it has done.
func _serve(winged: bool) -> void:
	if _asked.is_empty():
		var key := far.next() if winged and not _bare_stale() else Vector2i.MAX
		if key != Vector2i.MAX:
			_asked = {"key": key, "picture": true, "gone": _gone(key), "bare": _bare, "cut": _mown(key)}
		else:
			while not _asks.is_empty() and _data.has(_asks[0]):
				_asks.pop_front()
			if _asks.is_empty():
				return
			_asked = {"key": _asks.pop_front(), "picture": false}
		if _worker.grass.is_empty():
			var grass := get_tree().get_first_node_in_group(&"tall_grass") as TallGrass
			_worker.grass = grass.meadow_rules() if grass else {"seed": 0, "frequency": 0.07, "threshold": 2.0, "accents": 0.0}
		if _asked["picture"] and _worker.pics.is_empty():
			for prop: String in far.pics:
				_worker.pics[prop] = {"size": far.pics[prop]["size"], "offset": far.pics[prop]["offset"]}
		_worker.start(_asked)
		if threads:
			_task = WorkerThreadPool.add_task(_worker.run.bind(_asked))
			return
	if threads:
		if not WorkerThreadPool.is_task_completed(_task):
			return
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
	else:
		var until := Time.get_ticks_usec() + 3000
		var done := false
		while not done and Time.get_ticks_usec() < until:
			done = _worker.step(_asked)
		if not done:
			return
	var job := _asked
	_asked = {}
	for key: Vector2i in job["data"]:
		if not _data.has(key):
			_keep(key, job["data"][key])
	if job["picture"]:
		far.take(job)


## Pictures instead of the land while he is up there.
func _see(high: bool, winged: bool, delta: float) -> void:
	var view := _view()
	far.watch(winged, view, delta, _scenes)
	var him := _him()
	var low := high and not him.mount.flying and him.mount.air < 0.35
	far.flat = high and not low and (far.flat or (him.mount.flying and far.covers(far.wide())))
	far.show_where(high, _chunks)
	if far.flat != _was_flat:
		_was_flat = far.flat
		for key: Vector2i in _chunks:
			_hide(key)
		for g: StringName in [&"puddles", &"footprints"]:
			var n := get_tree().get_first_node_in_group(g) as CanvasItem
			if n:
				n.visible = not far.flat
		_hide_creatures()
	elif far.flat and Engine.get_process_frames() % 10 == 0:
		_hide_creatures()


## The ground whose things may show in a view: trees stand up into it from below, little hangs in from the sides, nothing from above.
static func seen_ground(view: Rect2) -> Rect2:
	var tree := Engine.get_main_loop() as SceneTree
	var more := Graphics.margin(tree.root) / CameraZoom.now
	return view.grow_individual(80.0 + more.x, 24.0 + more.y, 80.0 + more.x, 175.0 + more.y)


func _hide(key: Vector2i) -> void:
	(_chunks[key] as Node2D).visible = not far.flat and seen_ground(_view()).intersects(chunk_rect(key))
	if _lilies.has(key):
		(_lilies[key] as Node2D).visible = not far.flat


## What runs about between the trees isn't seen from up there (it would stand on the treetops).
func _hide_creatures() -> void:
	for g: StringName in [&"critter", &"pickup"]:
		for n: Node2D in get_tree().get_nodes_in_group(g):
			if is_wild(n.global_position):
				n.visible = not far.flat


## What stands no more at its place round a chunk, or something else does: place -> prop ("" nothing).
func _gone(key: Vector2i) -> Dictionary:
	var out := {}
	var harvesting := get_tree().get_first_node_in_group(&"harvesting") as Harvesting
	if harvesting == null:
		return out
	var r := chunk_rect(key).grow(140.0)
	for at in harvesting._broken:
		if r.has_point(at) and is_wild(at):
			var place := Vector2i(at.round())
			var was: Array = [out[place]] if out.has(place) else prop_at(at)
			out[place] = "" if was.is_empty() or was[0] == "" else far.pics.get(was[0], {}).get("stump", "")
	for place: Vector2i in harvesting.regrowth.trees:
		var stage := int(harvesting.regrowth.trees[place]["stage"])
		if stage != TreeRegrowth.Stage.STUMP and r.has_point(Vector2(place)):
			out[place] = TreeRegrowth.STAGE_PROP.get(stage, harvesting.regrowth.trees[place]["prop"])
	return out


func _mown(key: Vector2i) -> Dictionary:
	var out := {}
	var grass := get_tree().get_first_node_in_group(&"tall_grass") as TallGrass
	var r := chunk_rect(key).grow(40.0)
	if grass:
		for cell: Vector2i in grass._cut:
			if r.has_point(Vector2(cell * 16)):
				out[cell] = true
	return out


## What is built or dug out here, looked at when he takes off and now and then.
func _bare_stale() -> bool:
	var now := Time.get_ticks_msec() / 1000.0
	if now < _bare_old:
		return false
	_bare_old = now + 8.0
	var next := {}
	var home := get_tree().get_first_node_in_group(&"home") as Home
	var fort := get_tree().get_first_node_in_group(&"fort") as Fort
	var farm := get_tree().get_first_node_in_group(&"farm_land") as FarmLand
	for tiles: Dictionary in ([home.map_tiles()] if home else []) + ([fort.map_tiles()] if fort else []) + ([farm.plots] if farm else []):
		for cell: Vector2i in tiles:
			if not WildsGen.CORE.has_point(cell):
				next[cell] = true
	for cell: Vector2i in next.keys() + _bare.keys():
		if next.has(cell) != _bare.has(cell):
			far.changed(Vector2(cell * 16))
	_bare = next # (a new one: the worker may still read the old)
	return true


## Chunks let go are taken apart a little each frame.
func _bury() -> void:
	if _dying.is_empty():
		return
	var d: Array = _dying[0]
	var node := d[0] as Node2D
	for i in 30:
		if node.get_child_count() == 0:
			break
		node.get_child(node.get_child_count() - 1).free()
	if d[2] < WildsGen.CHUNK:
		for y in range(d[2], mini(d[2] + 4, WildsGen.CHUNK)):
			for x in WildsGen.CHUNK:
				var cell := (d[1] as Vector2i) * WildsGen.CHUNK + Vector2i(x, y)
				if not WildsGen.CORE.has_point(cell) and not _chunks.has(d[1]) and _job.get("key") != d[1]:
					ground.erase_cell(cell)
		d[2] += 4
	elif node.get_child_count() == 0:
		node.queue_free()
		_dying.pop_front()


## Everything round the camera stands now (after a jump: a loaded game, the tests).
func settle() -> void:
	if gen == null:
		return
	for key in _wanted(_views(AHEAD * 0.5)):
		if not _chunks.has(key):
			if not _job.is_empty():
				_work(-1)
			if not _chunks.has(key):
				_begin(key)
				_work(-1)


func _begin(key: Vector2i) -> void:
	var node := Node2D.new()
	node.name = "Wild_%d_%d" % [key.x, key.y]
	node.y_sort_enabled = true
	node.set_meta(&"chunk_rect", chunk_rect(key))
	node.set_meta(&"wild", key)
	_job = {"key": key, "node": node, "i": 0, "data": data(key), "tiles": false}


func _work(until: int) -> void:
	var key: Vector2i = _job["key"]
	var node: Node2D = _job["node"]
	var what: Dictionary = _job["data"]
	if not _job["tiles"]:
		var ground_tiles: Array = what["tiles"]
		var laid: int = _job.get("laid", 0)
		var upto := ground_tiles.size() if until < 0 else mini(laid + 150, ground_tiles.size())
		for n in range(laid, upto):
			var t: Array = ground_tiles[n]
			ground.set_cell(t[0], GROUND_ART, t[1], t[2])
		_job["laid"] = upto
		if upto < ground_tiles.size():
			return
		_job["tiles"] = true
		if not (what["lilies"] as Array).is_empty():
			var pads := Node2D.new()
			for p: Array in what["lilies"]:
				pads.add_child(_make(p))
			decor.add_child(pads)
			_dress(pads)
			_lilies[key] = pads
		entities.add_child(node)
		node.add_to_group(&"map_chunk")
		if until > 0:
			return
	var props: Array = what["props"]
	var i: int = _job["i"]
	while i < props.size():
		if until > 0 and Time.get_ticks_usec() > until:
			_job["i"] = i
			return
		if not _built_on(props[i][1]):
			node.add_child(_make(props[i]))
		i += 1
	_dress(node)
	_chunks[key] = node
	_hide(key)
	_ripe.append([3, key, 0])
	_job = {}


## His walls, floors and plots keep what grew there from coming back.
func _built_on(at: Vector2) -> bool:
	var tile := Vector2i((at / 16.0).floor())
	for g: StringName in [&"fort", &"home"]:
		var n := get_tree().get_first_node_in_group(g)
		if n and bool(n.call(&"is_taken", tile)):
			return true
	var farm := get_tree().get_first_node_in_group(&"farm_land") as FarmLand
	return farm != null and farm.plots.has(tile)


func _make(p: Array) -> Node2D:
	var prop: String = p[0]
	if not _scenes.has(prop):
		_scenes[prop] = load("res://game/world/props/%s.tscn" % prop)
	var node := (_scenes[prop] as PackedScene).instantiate() as Node2D
	node.position = p[1]
	if p[2]:
		var sprite := node.get_node(^"Sprite") as Sprite2D
		sprite.flip_h = true
		sprite.offset.x = -(sprite.texture.get_width() + sprite.offset.x)
	if WildsGen.is_plant(prop):
		var light := Lairland.tinted((p[1] as Vector2) / 16.0)
		if light != Color.WHITE:
			(node.get_node(^"Sprite") as Sprite2D).self_modulate = light
	if prop.begins_with("grass_clump"):
		node.add_to_group(&"ground_cover")
		Graphics.thin(node)
	return node


## Things without a script of their own get the season's colours here.
func _dress(holder: Node2D) -> void:
	var seasons := Seasons.of(get_tree())
	if seasons == null or not seasons.is_node_ready():
		return
	for n in holder.get_children():
		if not n is Harvestable:
			seasons.dress(n.get_node_or_null(^"Sprite") as Sprite2D)


func _drop(key: Vector2i) -> void:
	chunk_unloaded.emit(key)
	var node := _chunks[key] as Node2D
	node.visible = false
	node.process_mode = Node.PROCESS_MODE_DISABLED
	node.remove_from_group(&"map_chunk")
	_dying.append([node, key, 0])
	_chunks.erase(key)
	if _lilies.has(key):
		(_lilies[key] as Node).queue_free()
		_lilies.erase(key)
