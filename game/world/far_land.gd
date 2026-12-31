class_name FarLand
extends Node2D
## The great forest as it is seen from the air: every chunk one flat picture instead of hundreds of trees and bushes
## that can be felled, bumped into and walked round. Wilds makes it and tells it where the view is; LandWorker lists
## what is on a picture, and the picture is painted once, by the graphics card, in a SubViewport of its own with the
## ground's own shader. Water, plots and floors aren't painted, they show through.
## `flat`: he flies high and everything in view is painted: the real chunks are hidden (Wilds).

const PICTURES := 84 ## kept at most
const EARLY := 230.0 ## px past the edge of the screen
const LEAD := 1.6 ## s ahead of where he is going
const STAY := 20.0 ## s after landing they are let go

var flat: bool = false
var gen: WildsGen
var pics: Dictionary = {} ## prop -> {"size", "offset", "usual", "now", "stump"}
var _names: Array[String] = []
var _source: TileSetAtlasSource
var _ground: TileMapLayer
var _shown: Dictionary = {} # chunk -> {"sprite", "port", "items", "age", "textures"}
var _painting: Dictionary = {} # the list being handed to the graphics card
var _old: Dictionary = {} # chunks whose picture isn't true any more
var _season: StringName = &""
var _view := Rect2()
var _going := Vector2.ZERO
var _rest: float = 0.0


func setup(ground: TileMapLayer, gen_: WildsGen) -> void:
	name = "FarLand"
	_ground = ground
	gen = gen_
	_source = ground.tile_set.get_source(0) as TileSetAtlasSource
	for pool: Dictionary in [WildsGen.TREES, WildsGen.LARGE, WildsGen.SMALL, WildsGen.ROCKY]:
		for prop: String in pool:
			if not prop in _names:
				_names.append(prop)
	_names.append_array(WildsGen.REEDS)
	_names.append_array(OldGraveyard.PROPS)
	_names.append_array(Lairland.props())
	for prefix: String in GoblinCamp.PREFIX.values():
		for piece in GoblinCamp.PIECES:
			_names.append(prefix + "_" + piece)
	for few: Array in [["grass_clump_%d", 8], ["lily_flower_%d", 2], ["lily_pad_%d", 5], ["marshwort_%d", 3], ["pond_stone_%d", 2], ["sedge_%d", 2]]:
		for i in few[1]:
			_names.append(few[0] % (i + 1))
	for i in TallGrass.CLUMPS:
		_names.append("tall_grass_%d" % (i + 1))
	_names.append("stubble_1")
	_names.append_array(["stump_oak", "stump_birch", "stump_birches", "stump_elm", "stump_dead"])


## Looks at one more kind of thing (once each, from the start of the game on). True when it knows them all.
func ready_to_paint() -> bool:
	return _names.is_empty()


func _learn(scenes: Dictionary) -> void:
	var prop: String = _names.pop_back()
	if prop.begins_with("tall_grass") or prop.begins_with("stubble"):
		var t := load(TallGrass.ART + prop + ".png") as Texture2D
		pics[prop] = {"size": t.get_size(), "offset": Vector2(-19, -31), "usual": [t], "now": [t], "stump": ""}
	else:
		if not scenes.has(prop):
			scenes[prop] = load("res://game/world/props/%s.tscn" % prop)
		var node := (scenes[prop] as PackedScene).instantiate()
		var s := node.get_node(^"Sprite") as Sprite2D
		var stump := String(node.get(&"leaves")) if node is Harvestable else ""
		pics[prop] = {"size": s.texture.get_size(), "offset": s.offset, "usual": Seasons.kinds_of(s.texture), "now": Seasons.kinds_of(s.texture), "stump": stump}
		node.free()
	_season = &"" # look at the season's pictures again


## Every frame. `up`: he is high in the air. `view`: what is on the screen.
func watch(up: bool, view: Rect2, delta: float, scenes: Dictionary) -> void:
	if not _names.is_empty():
		_learn(scenes)
	_going = _going.lerp((view.get_center() - _view.get_center()) / maxf(delta, 0.001), 1.0 - exp(-4.0 * delta)) if _view.has_area() and view.get_center().distance_to(_view.get_center()) < 400.0 else Vector2.ZERO
	_view = view
	if not _painting.is_empty():
		_paint()
	_rest = 0.0 if up else _rest + delta
	if not up and _rest > STAY and not _shown.is_empty():
		_forget(_shown.keys()[0])


## The season's pictures; the old ones aren't true any more.
func _dress() -> void:
	var seasons := Seasons.of(get_tree())
	var now := seasons.season if seasons else &"usual"
	if now == _season:
		return
	_season = now
	for prop: String in pics:
		pics[prop]["now"] = (pics[prop]["usual"] as Array).map(func(t: Texture2D) -> Texture2D: return seasons.art(t) if seasons else t)
	for key: Vector2i in _shown:
		_old[key] = true


## Something changed at a spot (a tree fell, a wall was built).
func changed(at: Vector2) -> void:
	for corner: Vector2 in [Vector2(-70, -10), Vector2(70, -10), Vector2(-70, 120), Vector2(70, 120)]:
		var key := Wilds.key_at(at - corner)
		if _shown.has(key):
			_old[key] = true


## Is there anything of the wilds to see in a chunk (or hanging over into it)?
static func has_any(key: Vector2i) -> bool:
	for y in range(-1, 2):
		for x in range(-1, 2):
			if Wilds._has_wild(key + Vector2i(x, y)):
				return true
	return false


func _keys(r: Rect2) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var side := WildsGen.CHUNK * 16.0
	for y in range(floori(r.position.y / side), floori(r.end.y / side) + 1):
		for x in range(floori(r.position.x / side), floori(r.end.x / side) + 1):
			if has_any(Vector2i(x, y)):
				out.append(Vector2i(x, y))
	return out


## What he sees once the view has gone all the way out.
func wide() -> Rect2:
	var out := CameraZoom.now / minf(CameraZoom.now, CameraZoom.sky(get_viewport().get_stretch_transform().get_scale().x)) # the view goes far out when he rises
	return Rect2(_view.get_center() - _view.size * out / 2.0, _view.size * out)


## The next chunk that needs a picture, those in view first, then those he is coming to. Vector2i.MAX: none.
func next() -> Vector2i:
	if not _names.is_empty() or not _painting.is_empty():
		return Vector2i.MAX
	_dress()
	var early := wide().grow(EARLY)
	var ahead := early.merge(Rect2(early.position + _going * LEAD, early.size))
	var best := Vector2i.MAX
	var near := INF
	for key in _keys(ahead):
		var have := _shown.has(key)
		if have and not _old.has(key):
			continue
		var r := Wilds.chunk_rect(key)
		var d := r.get_center().distance_to(_view.get_center() + _going * 0.5) + (0.0 if _view.intersects(r) else 2000.0) + (1000.0 if have else 0.0)
		if d < near:
			near = d
			best = key
	return best


func covers(view: Rect2) -> bool:
	return _names.is_empty() and _keys(view).all(func(key: Vector2i) -> bool: return _shown.has(key) and int(_shown[key]["age"]) >= 2)


func count() -> int:
	return _shown.size()


# ---------------------------------------------------------------- painting

## What LandWorker has listed for a chunk.
func take(job: Dictionary) -> void:
	_painting = job
	job["at"] = 0
	var key: Vector2i = job["key"]
	_old.erase(key)
	var port := SubViewport.new()
	port.size = Vector2i.ONE * WildsGen.CHUNK * 16
	port.transparent_bg = true
	port.disable_3d = true
	port.gui_disable_input = true
	port.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	port.render_target_update_mode = SubViewport.UPDATE_DISABLED
	port.world_2d = World2D.new()
	add_child(port)
	port.canvas_transform = Transform2D(0.0, -Wilds.chunk_rect(key).position) # in the world's own places, so the ground's flowers lie where they do
	var items: Array[RID] = []
	for i in 2: # the ground, what stands on it
		var item := RenderingServer.canvas_item_create()
		RenderingServer.canvas_item_set_parent(item, port.world_2d.canvas)
		RenderingServer.canvas_item_set_default_texture_filter(item, RenderingServer.CANVAS_ITEM_TEXTURE_FILTER_NEAREST)
		items.append(item)
	if _ground.material:
		RenderingServer.canvas_item_set_material(items[0], _ground.material.get_rid())
	job["port"] = port
	job["items"] = items


## Hands over a part of the list each frame, then has it painted, once.
func _paint() -> void:
	var job := _painting
	var ground: Array = job["ground"]
	var things: Array = job["things"]
	var items: Array[RID] = job["items"]
	var at: int = job["at"]
	var upto := mini(at + 420, ground.size() + things.size())
	var tiles := _source.get_runtime_texture().get_rid()
	for i in range(at, upto):
		if i < ground.size():
			var t: Array = ground[i]
			RenderingServer.canvas_item_add_texture_rect_region(items[0], Rect2((t[0] as Vector2i) * 16, Vector2(16, 16)), tiles, _source.get_runtime_tile_texture_region(t[1], 0))
		else:
			var p: Array = things[i - ground.size()]
			var pic: Dictionary = pics[p[0]]
			var size: Vector2 = pic["size"]
			var offset: Vector2 = pic["offset"]
			if p[2]:
				offset.x = -(size.x + offset.x)
			RenderingServer.canvas_item_add_texture_rect_region(items[1], Rect2((p[1] as Vector2) + offset, Vector2(-size.x if p[2] else size.x, size.y)),
				((pic["now"] as Array)[Seasons.which(p[1], (pic["now"] as Array).size())] as Texture2D).get_rid(), Rect2(Vector2.ZERO, size))
	job["at"] = upto
	if upto < ground.size() + things.size():
		return
	_painting = {}
	var key: Vector2i = job["key"]
	var port: SubViewport = job["port"]
	port.render_target_update_mode = SubViewport.UPDATE_ONCE
	if _shown.has(key):
		_forget(key)
	var sprite := Sprite2D.new()
	sprite.centered = false
	sprite.position = Wilds.chunk_rect(key).position
	sprite.texture = port.get_texture()
	sprite.visible = false
	add_child(sprite)
	_shown[key] = {"sprite": sprite, "port": port, "items": items, "age": 0}
	if _shown.size() > PICTURES:
		var far: Vector2i = key
		for k: Vector2i in _shown:
			if Wilds.chunk_rect(k).get_center().distance_squared_to(_view.get_center()) > Wilds.chunk_rect(far).get_center().distance_squared_to(_view.get_center()):
				far = k
		_forget(far)


## Shows the pictures: all of them from the air, else only where the real land isn't up yet.
func show_where(up: bool, chunks: Dictionary) -> void:
	for key: Vector2i in _shown:
		var it: Dictionary = _shown[key]
		it["age"] += 1
		if it["age"] == 3: # painted: the lists aren't needed any more
			for item: RID in it["items"]:
				RenderingServer.free_rid(item)
			it["items"] = [] as Array[RID]
		(it["sprite"] as Sprite2D).visible = it["age"] >= 2 and (flat or (up and not chunks.has(key)))


func _forget(key: Vector2i) -> void:
	var it: Dictionary = _shown[key]
	for item: RID in it["items"]:
		RenderingServer.free_rid(item)
	(it["sprite"] as Node).queue_free()
	(it["port"] as Node).queue_free()
	_shown.erase(key)
	_old.erase(key)


func _exit_tree() -> void:
	for key: Vector2i in _shown.keys():
		_forget(key)
	if _painting.has("items"):
		for item: RID in _painting["items"]:
			RenderingServer.free_rid(item)
