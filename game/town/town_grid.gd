class_name TownGrid
extends Node
## Where the townsfolk can walk: a grid of tiles over the town and the land round it, kept up to date a few hundred
## tiles a physics frame (walls go up, trees fall). Doors and gates count as open: they open them. Child of Settlement.

const ROUND := 26 ## tiles round the town
const SCAN := 520 ## tiles a step the first time
const SCAN_ON := 110 ## and later

var region: Rect2i = TownPlan.TOWN.grow(ROUND)
var _grid := AStarGrid2D.new()
var _at: int = 0
var _dirty: bool = true
var _again: float = 0.0
var ready_once: bool = false
var _query := PhysicsShapeQueryParameters2D.new()
var _home: Home
var _fort: Fort


func _ready() -> void:
	name = "TownGrid"
	_grid.region = region
	_grid.cell_size = Vector2(16, 16)
	_grid.offset = Vector2(8, 8)
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(9, 8)
	_query.shape = shape
	_query.collision_mask = WaterRules.SOLID
	_bind.call_deferred()


func _bind() -> void:
	_home = get_tree().get_first_node_in_group(&"home") as Home
	_fort = get_tree().get_first_node_in_group(&"fort") as Fort
	for n: Node in [_home, _fort]:
		if n:
			n.connect(&"changed", func() -> void: _dirty = true)
	var harvesting := get_tree().get_first_node_in_group(&"harvesting")
	if harvesting:
		harvesting.connect(&"object_broken", func(_where: Vector2, _tree: bool) -> void: _dirty = true)


func _physics_process(delta: float) -> void:
	if Coop.guest():
		return
	_again -= delta
	if _at == 0:
		if not _dirty and _again > 0.0:
			return
		_dirty = false
		_again = 20.0
	var total := region.get_area()
	var space := get_viewport().get_world_2d().direct_space_state
	for n in (SCAN_ON if ready_once else SCAN):
		var t := region.position + Vector2i(_at % region.size.x, _at / region.size.x)
		_grid.set_point_solid(t, _blocked(t, space))
		_at += 1
		if _at >= total:
			_at = 0
			ready_once = true
			return


func _blocked(t: Vector2i, space: PhysicsDirectSpaceState2D) -> bool:
	var middle := Vector2(t * 16) + Vector2(8, 8)
	if _fort and _fort.kind_at(Fort.cell_at(middle)) == &"gate":
		return false
	if _home and _home.wall_at(t) == &"door":
		return false
	_query.transform = Transform2D(0.0, middle)
	return not space.intersect_shape(_query, 1).is_empty()


func is_free(t: Vector2i) -> bool:
	return region.has_point(t) and not _grid.is_point_solid(t)


## The way from `from` to a free tile near `at` (within `reach` px of it), or empty. `sides`: only east or west of
## it. `same_room`: not through the wall behind a piece. `taken`: where others stand or go to; he ends beside them, and rather
## goes round those who stand (`round_`).
func way(from: Vector2, at: Vector2, reach: float, sides: bool = false, taken: Array[Vector2] = [], round_: Array[Vector2] = []) -> PackedVector2Array:
	var here := Vector2i((from / 16.0).floor())
	if not is_free(here):
		here = nearest_free(here)
	var middle := Vector2i((at / 16.0).floor())
	var indoors := _home != null and _home.is_indoor(middle)
	var spots: Array = []
	for y in range(-4, 5):
		for x in range(-4, 5):
			var t := middle + Vector2i(x, y)
			var c := Vector2(t * 16) + Vector2(8, 8)
			var d := c.distance_to(at)
			if d <= reach and is_free(t) and (not indoors or _home.is_indoor(t)) and (not sides or (absf(c.y - at.y) < 12.0 and absf(c.x - at.x) > 9.0)) and not taken.any(func(o: Vector2) -> bool: return Townsman.nearness(c, o) < 1.0):
				spots.append([d + 0.05 * c.distance_to(from), t])
	spots.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var tiles: Array = round_.map(func(o: Vector2) -> Vector2i: return Vector2i((o / 16.0).floor())).filter(func(t: Vector2i) -> bool: return region.has_point(t))
	for t: Vector2i in tiles:
		_grid.set_point_weight_scale(t, 5.0)
	var path := PackedVector2Array()
	for i in mini(spots.size(), 5):
		path = _grid.get_point_path(here, spots[i][1])
		if not path.is_empty():
			break
	for t: Vector2i in tiles:
		_grid.set_point_weight_scale(t, 1.0)
	return path


## May somebody's feet be there?
func has_ground(at: Vector2) -> bool:
	return [Vector2(-4, -3), Vector2(4, -3), Vector2(-4, 3), Vector2(4, 3)].all(func(o: Vector2) -> bool: return is_free(Vector2i(((at + o) / 16.0).floor())))


func nearest_free(t: Vector2i) -> Vector2i:
	for r in range(1, 6):
		for y in range(-r, r + 1):
			for x in range(-r, r + 1):
				if maxi(absi(x), absi(y)) == r and is_free(t + Vector2i(x, y)):
					return t + Vector2i(x, y)
	return t
