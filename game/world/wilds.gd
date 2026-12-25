class_name Wilds
extends Node
## The great forest round the old map (group wilds; made by the forest's map, test_map.gd). WildsGen knows what
## grows where; this puts chunks of it into the world round every player and the camera and takes them away
## again behind him. The old map in the middle (WildsGen.CORE) always stands.
##
## A chunk is a y-sorted Node2D in group map_chunk (meta chunk_rect) under Entities, like the old map's, so
## whatever looks through those finds what grows here too. What he changes out here is kept by those who keep it
## for the old map (Harvesting, TallGrass, Fort, Home...): `chunk_loaded` tells them a chunk is back.
## Without the wilds (a dungeon) `Wilds.of` is null.

signal chunk_loaded(key: Vector2i, chunk: Node2D)
signal chunk_unloaded(key: Vector2i)

const AHEAD := 330.0 ## px past the edge of the screen that stands already
const BEHIND := 720.0 ## px past it that is let go
const FOR_OTHERS := 700.0 ## px round the other players (the host's monsters walk there)
const FRAME_MS := 2.2
const GROUND_ART := 0 # the ground tileset's source

var gen: WildsGen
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
		if _data.size() > 160:
			for old: Vector2i in _data.keys().slice(0, 40):
				if not _chunks.has(old):
					_data.erase(old)
		_data[key] = gen.chunk(key)
	return _data[key]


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
	var view := get_viewport().get_canvas_transform().affine_inverse() * get_viewport().get_visible_rect()
	out.append(view.grow(margin))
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


static func _has_wild(key: Vector2i) -> bool:
	var r := Rect2i(key * WildsGen.CHUNK, Vector2i(WildsGen.CHUNK, WildsGen.CHUNK))
	return WildsGen.RECT.intersects(r) and not WildsGen.CORE.encloses(r)


func _process(delta: float) -> void:
	if gen == null:
		return
	var until := Time.get_ticks_usec() + int(FRAME_MS * 1000.0 * clampf(delta * 60.0, 1.0, 4.0) * (1.6 if CameraZoom.aloft else 1.0)) # (more at a time on a slow PC, and in flight)
	for i in range(_ripe.size() - 1, -1, -1):
		_ripe[i][0] -= 1
		if _ripe[i][0] <= 0:
			var key: Vector2i = _ripe[i][1]
			var told := chunk_loaded.get_connections()
			var n: int = _ripe[i][2]
			if n >= told.size() or not _chunks.has(key):
				_ripe.remove_at(i)
				continue
			_ripe[i][2] = n + 1 # one listener a frame
			(told[n]["callable"] as Callable).call(key, _chunks[key])
			return
	if not _job.is_empty():
		_work(until)
		return
	_look -= delta
	if _look > 0.0:
		return
	_look = 0.12
	var middle := _views(0.0)[0].get_center()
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
		_begin(best)
		return
	var keep := _views(BEHIND)
	for key: Vector2i in _chunks.keys():
		if not keep.any(func(v: Rect2) -> bool: return v.intersects(chunk_rect(key))):
			_drop(key)
			return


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
	if prop.begins_with("grass_clump"):
		node.add_to_group(&"ground_cover")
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
	(_chunks[key] as Node2D).queue_free()
	_chunks.erase(key)
	if _lilies.has(key):
		(_lilies[key] as Node).queue_free()
		_lilies.erase(key)
	var from := key * WildsGen.CHUNK
	for y in WildsGen.CHUNK:
		for x in WildsGen.CHUNK:
			var cell := from + Vector2i(x, y)
			if not WildsGen.CORE.has_point(cell):
				ground.erase_cell(cell)
