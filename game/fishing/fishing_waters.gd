class_name FishingWaters
extends Node
## Fishing waters (group "fishing_waters", node Waters in test_map.tscn): reads the Water
## TileMapLayer once and works out, per tile, which body of water it belongs to and how far it lies
## from the bank (its depth: shallow / medium / deep by the body's WaterAreaData). Each body's area
## comes from its marker (group "pond": the ponds and the lake, meta water_area = a WaterAreaData
## path). It feeds a depth map to the water shader (deeper water drawn a little darker), keeps the
## fish stock of every body and depth (thinned by catches, regrown each day), and answers the
## fishing's questions: is this water, how deep, which area, where is the bank.
## Built for more kinds of water later (rivers, swamps, underground lakes, the sea): each is a body
## with its own WaterAreaData.

signal stock_changed(body: int, depth: int)

## Area for water with no marker.
@export var default_area: WaterAreaData

var _water: TileMapLayer
var _rect: Rect2i
var _frac: PackedFloat32Array ## share of each tile that is water (0..1)
var _dist: PackedFloat32Array ## tiles from the bank (0 on the bank / dry land)
var _body: PackedInt32Array ## body index of each tile, -1 when dry
var _bodies: Array[Dictionary] = [] ## {area, name, marker, tiles, centre}
var _stock: Dictionary = {} ## Vector2i(body, depth) -> fish left
var depth_texture: ImageTexture


func _ready() -> void:
	add_to_group(&"fishing_waters")
	_build.call_deferred()
	var clock := get_node_or_null(^"/root/GameClock")
	if clock:
		clock.connect(&"day_passed", _on_day_passed)


func is_ready() -> bool:
	return not _bodies.is_empty() or (_water != null and _frac.size() > 0)


## Works out bodies, depths and stock (once; called deferred so the map is complete). Safe to call again.
func _build() -> void:
	_water = get_tree().get_first_node_in_group(&"world_water") as TileMapLayer
	if _water == null:
		return
	_rect = _water.get_used_rect()
	var w := _rect.size.x
	var h := _rect.size.y
	var n := w * h
	_frac.resize(n)
	_dist.resize(n)
	_body.resize(n)
	for y in h:
		for x in w:
			var data := _water.get_cell_tile_data(_rect.position + Vector2i(x, y))
			_frac[y * w + x] = float(data.get_custom_data("water")) if data else 0.0
			_body[y * w + x] = -1
	_measure_depth(w, h)
	_find_bodies(w, h)
	_make_depth_map(w, h)


## Chamfer distance (3-4) from every tile that isn't wholly water: tiles from the bank.
func _measure_depth(w: int, h: int) -> void:
	var big := 1.0e9
	for i in w * h:
		_dist[i] = big if _frac[i] >= 1.0 else 0.0
	for y in h:
		for x in w:
			var i := y * w + x
			if _dist[i] == 0.0:
				continue
			var d := _dist[i]
			if x > 0: d = minf(d, _dist[i - 1] + 3.0)
			if y > 0:
				d = minf(d, _dist[i - w] + 3.0)
				if x > 0: d = minf(d, _dist[i - w - 1] + 4.0)
				if x < w - 1: d = minf(d, _dist[i - w + 1] + 4.0)
			_dist[i] = d
	for y in range(h - 1, -1, -1):
		for x in range(w - 1, -1, -1):
			var i := y * w + x
			if _dist[i] == 0.0:
				continue
			var d := _dist[i]
			if x < w - 1: d = minf(d, _dist[i + 1] + 3.0)
			if y < h - 1:
				d = minf(d, _dist[i + w] + 3.0)
				if x < w - 1: d = minf(d, _dist[i + w + 1] + 4.0)
				if x > 0: d = minf(d, _dist[i + w - 1] + 4.0)
			_dist[i] = d
	for i in w * h:
		_dist[i] = _dist[i] / 3.0 if _dist[i] < big else 0.0


## Connected water (any tile with water in it) -> bodies; each takes the area of the marker on it.
func _find_bodies(w: int, h: int) -> void:
	_bodies.clear()
	for start in w * h:
		if _frac[start] <= 0.0 or _body[start] >= 0:
			continue
		var id := _bodies.size()
		var stack: Array[int] = [start]
		_body[start] = id
		var count := 0
		var sum := Vector2.ZERO
		while not stack.is_empty():
			var i: int = stack.pop_back()
			count += 1
			sum += Vector2(i % w, i / w)
			for o: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var x := i % w + o.x
				var y := i / w + o.y
				if x < 0 or y < 0 or x >= w or y >= h:
					continue
				var j := y * w + x
				if _frac[j] > 0.0 and _body[j] < 0:
					_body[j] = id
					stack.append(j)
		var centre := _tile_world(Vector2i(sum / count) + _rect.position)
		_bodies.append({"area": default_area, "name": "", "marker": null, "tiles": count, "centre": centre})
	for marker: Node in get_tree().get_nodes_in_group(&"pond"):
		var m := marker as Node2D
		var b := _nearest_body(m.global_position)
		if b < 0:
			continue
		var path := String(m.get_meta(&"water_area", ""))
		if path != "" and ResourceLoader.exists(path):
			_bodies[b]["area"] = load(path)
		_bodies[b]["name"] = String(m.get_meta(&"pond_name", ""))
		_bodies[b]["marker"] = m
	for b in _bodies.size():
		for d in 3:
			var table := _table(b, d)
			_stock[Vector2i(b, d)] = table.population if table else 0


func _nearest_body(at: Vector2) -> int:
	var b := body_at(at)
	if b >= 0:
		return b
	var best := -1
	var best_d := 160.0
	for i in _bodies.size():
		var d := (_bodies[i]["centre"] as Vector2).distance_to(at)
		if d < best_d:
			best_d = d
			best = i
	return best


## One pixel per tile, filtered smooth between tiles -> the shader: 0 at the bank, rising through
## the shallows to 1/3 at the area's shallow_max, 2/3 at medium_max, and 1 three tiles into the deep.
## So the colour bands follow the fishing depths.
func _make_depth_map(w: int, h: int) -> void:
	var img := Image.create(w, h, false, Image.FORMAT_L8)
	for y in h:
		for x in w:
			var i := y * w + x
			var v := 0.0
			if _body[i] >= 0 and _frac[i] >= 1.0:
				var area := _bodies[_body[i]]["area"] as WaterAreaData
				if area:
					v = depth_shade(_dist[i], area)
			img.set_pixel(x, y, Color(v, v, v))
	depth_texture = ImageTexture.create_from_image(img)
	var mat := _water.material as ShaderMaterial
	if mat:
		mat.set_shader_parameter(&"depth_map", depth_texture)
		mat.set_shader_parameter(&"depth_origin", _tile_world(_rect.position) - Vector2(8, 8))
		mat.set_shader_parameter(&"depth_size", Vector2(_rect.size) * 16.0)


const MIDDLE_RAMP := 2.5

## How dark the water is drawn at that many tiles from the bank (0 bank .. 1 deep).
static func depth_shade(tiles: float, area: WaterAreaData) -> float:
	if tiles <= area.shallow_max:
		return tiles / maxf(area.shallow_max, 0.1) / 3.0
	if tiles <= area.medium_max:
		# the middle colour is reached at most MIDDLE_RAMP tiles past the shallows (a pond has no deep)
		var ramp := maxf(minf(area.medium_max - area.shallow_max, MIDDLE_RAMP), 0.1)
		return 1.0 / 3.0 + minf((tiles - area.shallow_max) / ramp, 1.0) / 3.0
	return 2.0 / 3.0 + minf((tiles - area.medium_max) / 3.0, 1.0) / 3.0


func _index(at: Vector2) -> int:
	if _water == null or _frac.is_empty():
		return -1
	var c := _water.local_to_map(_water.to_local(at)) - _rect.position
	if c.x < 0 or c.y < 0 or c.x >= _rect.size.x or c.y >= _rect.size.y:
		return -1
	return c.y * _rect.size.x + c.x


func _tile_world(cell: Vector2i) -> Vector2:
	return _water.to_global(_water.map_to_local(cell))


## Mostly water (what fish swim in): 3 of the tile's 4 quarters or more.
func is_water(at: Vector2) -> bool:
	var i := _index(at)
	return i >= 0 and _frac[i] >= 0.75


## Open water a float can sit on: a whole water tile, or the water part of a bank tile.
func can_float(at: Vector2) -> bool:
	var i := _index(at)
	if i < 0 or _frac[i] <= 0.0:
		return false
	if _frac[i] >= 1.0:
		return true
	var query := PhysicsPointQueryParameters2D.new()
	query.position = at
	query.collision_mask = 1
	for hit: Dictionary in _water.get_world_2d().direct_space_state.intersect_point(query, 8):
		if hit.get("collider") == _water:
			return true
	return false


## Tiles from the bank (0 on the bank; a little in on a bank tile).
func depth_tiles(at: Vector2) -> float:
	var i := _index(at)
	if i < 0 or _frac[i] <= 0.0:
		return 0.0
	return maxf(_dist[i], 0.5)


func area_at(at: Vector2) -> WaterAreaData:
	var b := body_at(at)
	return _bodies[b]["area"] as WaterAreaData if b >= 0 else null


func depth_at(at: Vector2) -> WaterAreaData.Depth:
	var area := area_at(at)
	return area.depth_for(depth_tiles(at)) if area else WaterAreaData.Depth.SHALLOW


func body_at(at: Vector2) -> int:
	var i := _index(at)
	return _body[i] if i >= 0 else -1


func body_count() -> int:
	return _bodies.size()


func body_name(body: int) -> String:
	return String(_bodies[body]["name"]) if body >= 0 and body < _bodies.size() else ""


func body_tiles(body: int) -> int:
	return int(_bodies[body]["tiles"]) if body >= 0 and body < _bodies.size() else 0


## Full water tiles of a body (its open surface), and how many of them are at each depth.
func body_depth_counts(body: int) -> PackedInt32Array:
	var counts := PackedInt32Array([0, 0, 0])
	if body < 0 or body >= _bodies.size():
		return counts
	var area := _bodies[body]["area"] as WaterAreaData
	for i in _body.size():
		if _body[i] == body and _frac[i] >= 1.0 and area:
			counts[area.depth_for(_dist[i])] += 1
	return counts


func body_by_name(body_name_text: String) -> int:
	for i in _bodies.size():
		if String(_bodies[i]["name"]) == body_name_text:
			return i
	return -1


## The marker of a body (its Marker2D in group "pond"), or null.
func body_marker(body: int) -> Node2D:
	return _bodies[body]["marker"] as Node2D if body >= 0 and body < _bodies.size() else null


## A point of open water in `body` at `depth` (−1 = any), near `near` if given; INF if none.
func water_spot(body: int, depth: int = -1, near: Vector2 = Vector2.INF, rng: RandomNumberGenerator = null) -> Vector2:
	var best := Vector2.INF
	var best_d := INF
	var area := _bodies[body]["area"] as WaterAreaData if body >= 0 and body < _bodies.size() else null
	for i in _body.size():
		if _body[i] != body or _frac[i] < 1.0:
			continue
		if depth >= 0 and area and int(area.depth_for(_dist[i])) != depth:
			continue
		var at := _tile_world(Vector2i(i % _rect.size.x, i / _rect.size.x) + _rect.position)
		var d := at.distance_to(near) if near != Vector2.INF else (rng.randf() if rng else 0.0)
		if d < best_d:
			best_d = d
			best = at
	return best


## The first point of water (that fish can swim in) going from `from` toward `toward`, INF if none.
func first_water(from: Vector2, toward: Vector2, step: float = 2.0) -> Vector2:
	var length := from.distance_to(toward)
	var dir := (toward - from).normalized()
	var d := 0.0
	while d <= length:
		var at := from + dir * d
		if is_water(at):
			return at
		d += step
	return Vector2.INF


func _table(body: int, depth: int) -> FishTable:
	var area := _bodies[body]["area"] as WaterAreaData if body >= 0 and body < _bodies.size() else null
	return area.table(depth as WaterAreaData.Depth) if area else null


## Fish left in that body and depth (−1: endless).
func stock(body: int, depth: int) -> int:
	var table := _table(body, depth)
	if table == null:
		return 0
	if table.population <= 0:
		return -1
	return int(_stock.get(Vector2i(body, depth), 0))


## A catch takes one fish out of it.
func take_fish(body: int, depth: int) -> void:
	var key := Vector2i(body, depth)
	if _stock.has(key) and stock(body, depth) > 0:
		_stock[key] = int(_stock[key]) - 1
		stock_changed.emit(body, depth)


func set_stock(body: int, depth: int, count: int) -> void:
	_stock[Vector2i(body, depth)] = count
	stock_changed.emit(body, depth)


## Every body and depth back to its full population.
func refill_all() -> void:
	for key: Vector2i in _stock:
		var table := _table(key.x, key.y)
		if table:
			_stock[key] = table.population
			stock_changed.emit(key.x, key.y)


func _on_day_passed(_day: int = 0) -> void:
	for key: Vector2i in _stock:
		var table := _table(key.x, key.y)
		if table and table.population > 0:
			_stock[key] = mini(int(_stock[key]) + table.regrow_per_day, table.population)
