class_name Fort
extends Node
## Wooden walls, gates, towers and stairs (docs/fort.md). Group: fort. Made by Main; its pieces are drawn
## among the map's Entities.
##
## Ground plan: a piece fills one CELL (32x32 px, two tiles each way). Walls, gates and towers next to each
## other join by themselves: stakes stand only along the sides where nothing joins, so corners, crossings
## and ends come out right, and the walkway on top (HEIGHT px up) runs on over gates and through towers.
## Stairs lean on a free side of a piece and take RUN px of ground.
##
## Up there: `Player.lift` is how high he stands. His position stays the spot on the ground below him (so
## he is sorted, saved and sent over co-op like anyone), only his picture is raised. carry() moves him: it
## keeps him on the boards and lets him off at the foot of the stairs.
##
## Building: the selected item's `ItemData.structure` (wall / gate / tower / stairs) shows a ghost under the
## mouse, a click puts it down (held down: a whole row). An axe takes a piece down again in HITS strokes.
## F opens and shuts a gate.

signal changed

const TOWN_PLAN := 6 ## raise it when the camp's own walls move

const CELL := 32
const TILE := 16
const HEIGHT := 36.0
const FOOT := 4.0 ## px the stones at a wall's foot lie before it
const POINTS := 9 ## px the stakes stand over the walkway
const RUN := 48.0 ## ground length of the stairs
const REACH := 120.0 ## px from him a piece can be put down
const HITS := 3
const CABIN := 36 ## px from a tower's walkway to its eaves
const STEP_IN := 12.0 ## he steps onto stairs only up to this height (from their foot)
const LANTERN_THRIFT := 4.0 ## a piece of charcoal lasts a tower's lantern four days
const KINDS: Array[StringName] = [&"wall", &"gate", &"tower"]
const ITEMS := {&"wall": "res://data/items/wooden_wall.tres", &"gate": "res://data/items/wooden_gate.tres",
	&"tower": "res://data/items/wooden_tower.tres", &"stairs": "res://data/items/wooden_stairs.tres"}
const ART_PATH := "res://assets/art/fort/fort.png"
const ART_MAP := "res://data/world/fort_art.json"
## Sides: south, north, east, west.
enum Side { S, N, E, W }
const STEP: Array[Vector2i] = [Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0)]
const OPPOSITE: Array[int] = [Side.N, Side.S, Side.W, Side.E]
## How far his feet stay from a closed side (S, N, E, W) of the walkway, and from the sides of stairs.
const INSET: Array[float] = [4.0, 7.0, 10.0, 10.0]
const STAIR_INSET := 9.0
const LAYER_WORLD := 1
const LAYER_STAIRS := 128 ## physics layer 8 "stairs": monsters can't climb
const LAYER_INTERACT := 64
const GOOD := Color(0.75, 1.0, 0.7, 0.62)
const BAD := Color(1.0, 0.42, 0.36, 0.5)

## cell -> {"kind", "open" (gates), "hits", "nodes": {"back", "front", "roof"}, "body", "lamp"}
var pieces: Dictionary = {}
## Vector3i(cell x, cell y, side of that piece they lean on) -> {"hits", "nodes", "body"}
var stairs: Dictionary = {}
## The town's own walls, gates, towers and stairs (as the keys of `pieces` and `stairs`): his axe doesn't take them down.
var towns: Dictionary = {}
## The camp's own walls, up from the first day (the tests start without them).
static var starter: bool = true

var _inside: Dictionary = {} # tiles of land closed in by walls
var _rings_known: bool = false
var _batching: bool = false
var _to_clear: Array[Rect2] = []
var _tiles: Dictionary = {} # tile -> Vector3i: x, y, side (stairs) or -1 (a piece)
var _map: Dictionary = {}
var _art: Texture2D
var _entities: Node2D
var _ghost: Node2D
var _hint: Node2D
var _plan: Dictionary = {} # what a click would do now: {"kind", "cell", "side", "why"}
var _row: bool = false # the button is held after placing: go on along the row
var _faded: Dictionary = {} # nodes that are see-through now
var _gate_near: Vector2i = Vector2i.MAX
var _lantern_near: Lamp


func _ready() -> void:
	changed.connect(func() -> void: _rings_known = false)
	name = "Fort"
	_art = load(ART_PATH)
	add_to_group(&"fort")
	add_to_group(&"clickable")
	add_to_group(&"item_use_handler")
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ART_MAP))
	for key: String in raw:
		var r: Array = raw[key]
		_map[key] = Rect2(r[0], r[1], r[2], r[3])
	var player := _player()
	_entities = player.get_parent() as Node2D
	player.tool_used.connect(_on_tool_used)
	_ghost = WorldHint.attach(_entities, _draw_ghost)
	_ghost.modulate.a = 1.0
	_hint = WorldHint.attach(_entities, _draw_hint)
	if starter:
		_raise_starter()


func _player() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


# ---------------------------------------------------------------- the camp's walls

const CAMP := TownPlan.WALLS ## cells: the outer wall runs along the edge of this
const CAMP_TOWERS := TownPlan.TOWERS
const CAMP_GATES := TownPlan.GATES
const CAMP_STAIRS := TownPlan.STAIRS


func _raise_starter() -> void:
	var ground := Rect2(Vector2(CAMP.position * CELL), Vector2(CAMP.size * CELL))
	# Trees go from the yard, and from in front of the walls, where their crowns would hide them.
	_clear_trees(Rect2(ground.position - Vector2(40, 4), ground.size + Vector2(80, 84)))
	batch(true)
	for cell in TownPlan.wall_cells():
		_set_piece(cell, &"tower" if cell in CAMP_TOWERS else &"gate" if cell in CAMP_GATES else &"wall", true)
		_stock(cell)
		towns[cell] = pieces[cell]["kind"]
	for s in CAMP_STAIRS:
		towns[s] = &"stairs"
		clear_ground(stairs_rect(s).grow(18), false) # room to walk up
		_set_stairs(s)
	batch(false)
	# The ways in are kept free.
	for g in CAMP_GATES:
		clear_ground(Rect2(Vector2(g * CELL) - Vector2(8, 40), Vector2(CELL + 16, CELL + 80)), false)


# ---------------------------------------------------------------- asking

static func cell_at(world: Vector2) -> Vector2i:
	return Vector2i((world / CELL).floor())


static func cell_rect(cell: Vector2i) -> Rect2:
	return Rect2(Vector2(cell * CELL), Vector2(CELL, CELL))


static func cell_center(cell: Vector2i) -> Vector2:
	return cell_rect(cell).get_center()


## The ground a flight of stairs takes.
static func stairs_rect(key: Vector3i) -> Rect2:
	var r := cell_rect(Vector2i(key.x, key.y))
	match key.z:
		Side.S:
			return Rect2(r.position + Vector2(0, CELL), Vector2(CELL, RUN))
		Side.N:
			return Rect2(r.position - Vector2(0, RUN), Vector2(CELL, RUN))
		Side.E:
			return Rect2(r.position + Vector2(CELL, 0), Vector2(RUN, CELL))
	return Rect2(r.position - Vector2(RUN, 0), Vector2(RUN, CELL))


func kind_at(cell: Vector2i) -> StringName:
	return pieces[cell]["kind"] if pieces.has(cell) else &""


## Is the tile (16 px) under a piece or stairs?
func is_taken(tile: Vector2i) -> bool:
	return _tiles.has(tile)


## Does the walkway go on over this side of the piece (a neighbour, or stairs)?
## Land closed in by walls, gates, towers and house walls all round (whether the gates stand open or not):
## nothing comes back there that he has cleared away, and no monster turns up in it. Trees, bushes and monsters
## that were there before stay until he sees to them.
static func enclosed(tree: SceneTree, at: Vector2) -> bool:
	var fort := tree.get_first_node_in_group(&"fort") as Fort
	return fort != null and fort.is_enclosed(Vector2i((at / TILE).floor()))


func is_enclosed(tile: Vector2i) -> bool:
	if not _rings_known:
		_find_rings()
	return _inside.has(tile)


## Floods the land from outside the furthest wall; what it can't reach is enclosed.
func _find_rings() -> void:
	_rings_known = true
	_inside.clear()
	var solid := {}
	for cell: Vector2i in pieces:
		for y in 2:
			for x in 2:
				solid[cell * 2 + Vector2i(x, y)] = true
	var home := get_tree().get_first_node_in_group(&"home") as Home
	if home:
		for key: Vector3i in home.pieces:
			if key.z == Furnishing.Layer.WALL:
				solid[Vector2i(key.x, key.y)] = true
	if solid.is_empty():
		return
	var box := Rect2i(solid.keys()[0], Vector2i.ONE)
	for t: Vector2i in solid:
		box = box.expand(t).expand(t + Vector2i.ONE)
	box = box.grow(1)
	var wide := box.size.x
	var seen := PackedByteArray()
	seen.resize(box.size.x * box.size.y)
	for t: Vector2i in solid:
		seen[(t.y - box.position.y) * wide + t.x - box.position.x] = 2
	var queue := PackedInt32Array([0])
	seen[0] = 1
	while not queue.is_empty():
		var i := queue[queue.size() - 1]
		queue.resize(queue.size() - 1)
		var x := i % wide
		for n: int in [i - wide, i + wide, i - 1 if x > 0 else -1, i + 1 if x < wide - 1 else -1]:
			if n >= 0 and n < seen.size() and seen[n] == 0:
				seen[n] = 1
				queue.append(n)
	for i in seen.size():
		if seen[i] != 1:
			_inside[box.position + Vector2i(i % wide, i / wide)] = true


func is_joined(cell: Vector2i, side: int) -> bool:
	return pieces.has(cell + STEP[side]) or stairs.has(Vector3i(cell.x, cell.y, side))


## Along stairs: x = distance from their high end (0..RUN), y = across (0..CELL).
static func _along(key: Vector3i, at: Vector2) -> Vector2:
	var r := stairs_rect(key)
	match key.z:
		Side.S:
			return Vector2(at.y - r.position.y, at.x - r.position.x)
		Side.N:
			return Vector2(r.end.y - at.y, at.x - r.position.x)
		Side.E:
			return Vector2(at.x - r.position.x, at.y - r.position.y)
	return Vector2(r.end.x - at.x, at.y - r.position.y)


func _stairs_at(at: Vector2) -> Vector3i:
	var key: Vector3i = _tiles.get(Vector2i((at / TILE).floor()), Vector3i(0, 0, -2))
	return key if key.z >= 0 else Vector3i(0, 0, -2)


## How high the boards are over this spot for someone standing on them; -1 where there are none to stand on.
func height_at(at: Vector2) -> float:
	var key: Vector3i = _tiles.get(Vector2i((at / TILE).floor()), Vector3i(0, 0, -2))
	if key.z == -2:
		return -1.0
	if key.z >= 0:
		var a := _along(key, at)
		var near := STAIR_INSET if key.z <= Side.N else INSET[Side.N]
		var far := STAIR_INSET if key.z <= Side.N else INSET[Side.S]
		if a.y < near or a.y > CELL - far:
			return -1.0
		return HEIGHT * (1.0 - clampf(a.x / RUN, 0.0, 1.0))
	var cell := Vector2i(key.x, key.y)
	var r := cell_rect(cell)
	if (at.y > r.end.y - INSET[Side.S] and not is_joined(cell, Side.S)) \
			or (at.y < r.position.y + INSET[Side.N] and not is_joined(cell, Side.N)) \
			or (at.x > r.end.x - INSET[Side.E] and not is_joined(cell, Side.E)) \
			or (at.x < r.position.x + INSET[Side.W] and not is_joined(cell, Side.W)):
		return -1.0
	return HEIGHT


## Is anyone on the boards of this piece (or on these stairs)?
func _someone_on(rect: Rect2) -> bool:
	for who in Coop.players(get_tree()):
		if who.lift > 0.0 and rect.has_point(who.global_position):
			return true
	return false


## Is anyone (or any monster) standing on the ground there?
func _someone_in(rect: Rect2) -> bool:
	var room := rect.grow_individual(6, 2, 6, 6)
	for who in Coop.players(get_tree()):
		if who.lift <= 0.0 and not who.is_knocked_out() and room.has_point(who.global_position):
			return true
	for m in get_tree().get_nodes_in_group(&"monster"):
		if room.grow(4).has_point((m as Node2D).global_position):
			return true
	return false


# ---------------------------------------------------------------- walking up there

## Moves him by his velocity while he is on the boards, or takes him onto stairs he walks into. False: he
## is on the ground, and moves as usual.
func carry(who: Player, delta: float) -> bool:
	if who.lift <= 0.0 and not who.on_boards:
		return false
	var left := who.velocity * delta
	var steps := maxi(ceili(left.length() / 2.0), 1)
	for i in steps:
		var move := left / steps
		if not (_try(who, move) or _try(who, Vector2(move.x, 0)) or _try(who, Vector2(0, move.y))):
			break
		if not who.on_boards:
			break
	if who.on_boards and height_at(who.global_position) < 0.0:
		who.leave_boards() # they were taken from under him
	return true


func _try(who: Player, move: Vector2) -> bool:
	if move == Vector2.ZERO:
		return false
	var from := who.global_position
	var to := from + move
	var h := height_at(to)
	if h >= 0.0 and absf(h - who.lift) < 6.0:
		who.global_position = to
		who.set_lift(maxf(h, 0.5))
		return true
	# Off at the foot of the stairs.
	var key := _stairs_at(from)
	if key.z >= 0 and who.lift < 6.0 and _along(key, to).x >= RUN - 0.01:
		who.global_position = to
		who.leave_boards()
		if who.test_move(who.global_transform, Vector2.ZERO): # something stands at the foot
			who.global_position = from
			who.enter_boards(maxf(height_at(from), 0.5))
			return false
		return true
	return false


## He walked on the ground this step: has he come onto the first boards of some stairs?
func step_on(who: Player) -> void:
	if who.on_boards or who.in_boat() or who.is_riding():
		return
	var h := height_at(who.global_position)
	if h >= 0.0 and h <= STEP_IN and _stairs_at(who.global_position).z >= 0:
		who.enter_boards(maxf(h, 0.5))


# ---------------------------------------------------------------- building

## Why a piece can't go there ("" if it can). `cell` is the piece's, or for stairs the piece they lean on.
func why_not(kind: StringName, cell: Vector2i, side: int = -1) -> String:
	var rect := cell_rect(cell)
	if kind == &"stairs":
		if side < 0 or not pieces.has(cell) or is_joined(cell, side):
			return "NEEDS A WALL"
		rect = stairs_rect(Vector3i(cell.x, cell.y, side))
	elif pieces.has(cell):
		if kind_at(cell) == kind:
			return "TAKEN"
		if kind == &"gate" and not gate_fits(cell):
			return "NOT ON A CORNER"
		return "" if not _someone_in(rect) else "IN THE WAY"
	elif kind == &"gate" and not gate_fits(cell):
		return "NOT ON A CORNER"
	for tile in _tiles_of(rect):
		if _tiles.has(tile):
			return "TAKEN"
	var ground := get_tree().get_first_node_in_group(&"world_ground") as TileMapLayer
	if ground:
		var land := Rect2(Wilds.land(get_tree()).grow(-1))
		if not Rect2(land.position * TILE, land.size * TILE).encloses(rect):
			return "NO ROOM"
	var home := get_tree().get_first_node_in_group(&"home") as Home
	if home:
		for tile in _tiles_of(rect):
			if home.is_taken(tile):
				return "TAKEN"
	var farm := get_tree().get_first_node_in_group(&"farm_land") as FarmLand
	if farm:
		for tile in _tiles_of(rect):
			if farm.plots.has(tile):
				return "A PLOT"
	if _is_blocked(rect):
		return "BLOCKED"
	return "IN THE WAY" if _someone_in(rect) else ""


## A gate goes in a straight wall (or stands alone): walls on two sides that meet at a corner leave no way through.
func gate_fits(cell: Vector2i) -> bool:
	var across := pieces.has(cell + STEP[Side.E]) or pieces.has(cell + STEP[Side.W])
	var along := pieces.has(cell + STEP[Side.S]) or pieces.has(cell + STEP[Side.N]) \
		or stairs.has(Vector3i(cell.x, cell.y, Side.S)) or stairs.has(Vector3i(cell.x, cell.y, Side.N))
	if stairs.has(Vector3i(cell.x, cell.y, Side.E)) or stairs.has(Vector3i(cell.x, cell.y, Side.W)):
		across = true
	return not (across and along)


## The way through a gate runs east-west (its wall runs north-south).
func gate_sideways(cell: Vector2i) -> bool:
	return pieces.has(cell + STEP[Side.S]) or pieces.has(cell + STEP[Side.N])


static func _tiles_of(rect: Rect2) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for y in range(floori(rect.position.y / TILE), ceili(rect.end.y / TILE)):
		for x in range(floori(rect.position.x / TILE), ceili(rect.end.x / TILE)):
			out.append(Vector2i(x, y))
	return out


## Something solid (a tree, a rock, water, a camp piece) in the way. Soft plants are cleared when building.
func _is_blocked(rect: Rect2) -> bool:
	var shape := RectangleShape2D.new()
	shape.size = rect.size - Vector2(3, 3)
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.transform = Transform2D(0.0, rect.get_center())
	query.collision_mask = WaterRules.SOLID
	for hit: Dictionary in _entities.get_world_2d().direct_space_state.intersect_shape(query, 12):
		if not (hit["collider"] as Node).has_meta(&"fort"):
			return true
	return false


## Puts a piece down from `slot` of his bag. What it replaces goes back into the bag. False if it can't go there.
func build(kind: StringName, cell: Vector2i, side: int = -1) -> bool:
	if why_not(kind, cell, side) != "":
		return false
	var player := _player()
	var item := load(ITEMS[kind]) as ItemData
	if player.inventory.count_of(item) < 1:
		return false
	player.inventory.take(item, 1)
	if kind == &"stairs":
		var key := Vector3i(cell.x, cell.y, side)
		_set_stairs(key)
		Coop.tell(&"fort_stairs", [key])
	else:
		if pieces.has(cell):
			_give(kind_at(cell), cell_center(cell))
		_set_piece(cell, kind, false)
		Coop.tell(&"fort_piece", [cell, kind, false])
	_thump(cell_center(cell) if side < 0 else stairs_rect(Vector3i(cell.x, cell.y, side)).get_center())
	return true


## Takes a piece (or, with `side`, the stairs on that side) down. Stairs leaning on it come down too.
func take_down(cell: Vector2i, side: int = -1, give: bool = true) -> bool:
	if side >= 0:
		var key := Vector3i(cell.x, cell.y, side)
		if not stairs.has(key) or (give and _someone_on(stairs_rect(key))):
			return false
		if give:
			_give(&"stairs", stairs_rect(key).get_center())
			Coop.tell(&"fort_gone", [cell, side])
		_thump(stairs_rect(key).get_center())
		_erase_stairs(key)
		return true
	if not pieces.has(cell):
		return false
	if give:
		if _someone_on(cell_rect(cell)):
			return false
		for s in 4:
			if stairs.has(Vector3i(cell.x, cell.y, s)) and _someone_on(stairs_rect(Vector3i(cell.x, cell.y, s))):
				return false
	for s in 4:
		take_down(cell, s, give)
	if give:
		_give(kind_at(cell), cell_center(cell))
		Coop.tell(&"fort_gone", [cell, -1])
	_thump(cell_center(cell))
	_erase_piece(cell)
	return true


## Everything gone (loading, tests).
func clear() -> void:
	for key: Vector3i in stairs.keys():
		_erase_stairs(key)
	for cell: Vector2i in pieces.keys():
		_erase_piece(cell)


func _give(kind: StringName, at: Vector2) -> void:
	var item := load(ITEMS[kind]) as ItemData
	var player := _player()
	if player.inventory.has_room(item, 1):
		player.inventory.add(item, 1)
		return
	var pickup := ItemPickup.new()
	pickup.item = item
	pickup.position = at
	_entities.add_child(pickup)


## The gate and any gates beside it open or shut together.
func toggle_gate(cell: Vector2i) -> bool:
	if kind_at(cell) != &"gate":
		return false
	var group: Array[Vector2i] = [cell]
	for g in group:
		for s in STEP:
			if kind_at(g + s) == &"gate" and not (g + s) in group:
				group.append(g + s)
	var open := not bool(pieces[cell]["open"])
	if not open:
		for g in group:
			if _someone_in(cell_rect(g)):
				return false # not on anyone's toes
	for g in group:
		set_gate(g, open)
		Coop.tell(&"fort_gate", [g, open])
	_sound(&"trunk_knock", cell_center(cell))
	return true


func set_gate(cell: Vector2i, open: bool) -> void:
	if kind_at(cell) == &"gate":
		pieces[cell]["open"] = open
		_make_body(cell)
		_redraw(cell)


# ---------------------------------------------------------------- pieces

func _set_piece(cell: Vector2i, kind: StringName, open: bool) -> void:
	if not kind in KINDS:
		return
	if pieces.has(cell):
		_drop_nodes(pieces[cell])
	else:
		clear_ground(cell_rect(cell))
	var p := {"kind": kind, "open": open, "hits": HITS, "nodes": {}, "body": null}
	pieces[cell] = p
	for tile in _tiles_of(cell_rect(cell)):
		_tiles[tile] = Vector3i(cell.x, cell.y, -1)
	var top_left := Vector2(cell * CELL)
	_add_node(p, "back", top_left, _draw_back.bind(cell))
	_add_node(p, "front", top_left + Vector2(0, CELL - 0.5), _draw_front.bind(cell))
	if kind == &"gate":
		_add_node(p, "roof", top_left + Vector2(0, CELL - 0.4), _draw_roof.bind(cell))
	if kind == &"tower":
		_add_node(p, "roof", top_left + Vector2(0, CELL - 0.4), _draw_roof.bind(cell))
		var lamp := Lamp.new()
		lamp.position = top_left + Vector2(CELL / 2.0, CELL - HEIGHT - 26.0)
		lamp.fuel_slots = 2
		lamp.thrift = LANTERN_THRIFT
		lamp.title = "TOWER LANTERN"
		lamp.tell = func() -> void: Coop.tell(&"fort_fuel", [cell, lamp.save_state()])
		_entities.add_child(lamp)
		p["lamp"] = lamp
	_make_body(cell)
	_refresh_round(cell)


## Fuel in a tower's lantern that burned from the first day.
func _stock(cell: Vector2i) -> void:
	if kind_at(cell) == &"tower":
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(cell)
		(pieces[cell]["lamp"] as Lamp).stock(rng)


func _set_stairs(key: Vector3i) -> void:
	var cell := Vector2i(key.x, key.y)
	if stairs.has(key) or key.z < 0 or key.z > 3 or not pieces.has(cell):
		return
	var rect := stairs_rect(key)
	clear_ground(rect)
	var p := {"hits": HITS, "nodes": {}, "body": null}
	stairs[key] = p
	for tile in _tiles_of(rect):
		_tiles[tile] = key
	_add_node(p, "back", rect.position + Vector2(0, 0.6), _draw_stairs.bind(key))
	if key.z >= Side.E:
		_add_node(p, "front", Vector2(rect.position.x, rect.end.y - 0.4), _draw_stairs_near.bind(key))
	# Rails keep everyone off the sides; monsters can't climb at all (their own layer).
	var body := _new_body(LAYER_WORLD)
	var tall := key.z <= Side.N
	for i in 2:
		var rail := Rect2(rect.position + (Vector2(i * (CELL - 4), 0) if tall else Vector2(0, i * (CELL - 3))),
			Vector2(4, RUN) if tall else Vector2(RUN, 3))
		_add_shape(body, rail)
	p["body"] = body
	var whole := _new_body(LAYER_STAIRS | LAYER_INTERACT)
	_add_shape(whole, rect)
	body.add_child(whole)
	_entities.add_child(body)
	_refresh_round(cell)


func _erase_piece(cell: Vector2i) -> void:
	if not pieces.has(cell):
		return
	var p: Dictionary = pieces[cell]
	_drop_nodes(p)
	pieces.erase(cell)
	for tile in _tiles_of(cell_rect(cell)):
		_tiles.erase(tile)
	_refresh_round(cell)


func _erase_stairs(key: Vector3i) -> void:
	if not stairs.has(key):
		return
	_drop_nodes(stairs[key])
	stairs.erase(key)
	for tile in _tiles_of(stairs_rect(key)):
		_tiles.erase(tile)
	_refresh_round(Vector2i(key.x, key.y))


func _add_node(p: Dictionary, part: String, at: Vector2, draw: Callable) -> void:
	var n := Node2D.new()
	n.position = at
	n.draw.connect(func() -> void: draw.call(n))
	n.add_to_group(&"fort_picture")
	_entities.add_child(n)
	p["nodes"][part] = n


## The fort's pictures for the season (snow on it in winter; Seasons).
func set_art(sheet: Texture2D) -> void:
	if sheet == null or sheet == _art:
		return
	_art = sheet
	get_tree().call_group(&"fort_picture", &"queue_redraw")


func _drop_nodes(p: Dictionary) -> void:
	for n: Node2D in (p["nodes"] as Dictionary).values():
		_faded.erase(n)
		n.hide() # not drawn again
		n.queue_free()
	for part: String in ["body", "lamp"]:
		if is_instance_valid(p.get(part)):
			(p[part] as Node).queue_free()


func _new_body(layer: int) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.collision_layer = layer
	body.collision_mask = 0
	body.set_meta(&"fort", true)
	return body


func _add_shape(body: StaticBody2D, rect: Rect2) -> void:
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = rect.size
	shape.shape = box
	shape.position = rect.get_center()
	body.add_child(shape)


## What keeps people out on the ground: the whole cell, or an open gate's two jambs.
func _make_body(cell: Vector2i) -> void:
	var p: Dictionary = pieces[cell]
	if is_instance_valid(p["body"]):
		(p["body"] as Node).queue_free()
	var body := _new_body(LAYER_WORLD)
	var r := cell_rect(cell)
	if p["kind"] == &"gate" and bool(p["open"]):
		var sideways := gate_sideways(cell)
		for i in 2:
			var side: int = ([Side.N, Side.S] if sideways else [Side.W, Side.E])[i]
			if kind_at(cell + STEP[side]) == &"gate":
				continue # a double gate: no post in the middle
			var thick := 4.0 if sideways else 5.0
			var at := r.position + (Vector2(0, i * (CELL - thick)) if sideways else Vector2(i * (CELL - thick), 0))
			_add_shape(body, Rect2(at, Vector2(CELL, thick) if sideways else Vector2(thick, CELL)))
	else:
		_add_shape(body, r)
	p["body"] = body
	body.visible = false # (nothing to paint)
	_entities.add_child(body)


## A piece came or went: its neighbours' joints change.
func _refresh_round(cell: Vector2i) -> void:
	for y in range(-1, 2):
		for x in range(-1, 2):
			var c := cell + Vector2i(x, y)
			if pieces.has(c):
				_redraw(c)
				if pieces[c]["kind"] == &"gate" and absi(x) + absi(y) == 1:
					_make_body(c)
	changed.emit()


func _redraw(cell: Vector2i) -> void:
	for n: Node2D in (pieces[cell]["nodes"] as Dictionary).values():
		n.queue_redraw()


## Many pieces going down at once (the town, a loaded game): their ground is cleared in one go at the end.
func batch(on: bool) -> void:
	_batching = on
	if on or _to_clear.is_empty():
		return
	var tiles := {}
	var box := _to_clear[0]
	for rect in _to_clear:
		box = box.merge(rect)
		for tile in _tiles_of(rect):
			tiles[tile] = true
	_to_clear.clear()
	for h in _things_in(box.grow(4)):
		if tiles.has(Vector2i((h.global_position / TILE).floor())):
			_remove_thing(h)
	for node in get_tree().get_nodes_in_group(&"ground_cover"):
		if tiles.has(Vector2i(((node as Node2D).global_position / TILE).floor())):
			node.queue_free()
	var grass := get_tree().get_first_node_in_group(&"tall_grass")
	if grass:
		for tile: Vector2i in tiles:
			grass.call(&"clear_under", Rect2(Vector2(tile * TILE), Vector2(TILE, TILE)))


## Takes plants, tall grass and small things off the ground under a new piece.
func clear_ground(rect: Rect2, trees_too: bool = true) -> void:
	if _batching:
		_to_clear.append(rect)
		return
	for h in _things_in(rect.grow_individual(3, 2, 3, 4)):
		if trees_too or not h.has_node(^"Canopy"):
			_remove_thing(h)
	for node in get_tree().get_nodes_in_group(&"ground_cover"):
		if rect.grow(4).has_point((node as Node2D).global_position):
			node.queue_free()
	var grass := get_tree().get_first_node_in_group(&"tall_grass")
	if grass:
		grass.call(&"clear_under", rect.grow_individual(4, 0, 4, 8))


func _clear_trees(rect: Rect2) -> void:
	for h in _things_in(rect):
		if h.has_node(^"Canopy") and not h.has_meta(&"town"): # (the village's own stay: TownPlan.TREES)
			_remove_thing(h)


func _remove_thing(h: Harvestable) -> void:
	h.leaves = &""
	h.vanish()


func _things_in(rect: Rect2) -> Array[Harvestable]:
	var out: Array[Harvestable] = []
	for chunk in get_tree().get_nodes_in_group(&"map_chunk"):
		if not (chunk.get_meta(&"chunk_rect") as Rect2).grow(CELL).intersects(rect):
			continue
		for node in chunk.get_children():
			var h := node as Harvestable
			if h and not h.is_queued_for_deletion() and rect.has_point(h.global_position):
				out.append(h)
	return out


# ---------------------------------------------------------------- his hands

func _structure() -> StringName:
	var player := _player()
	if player == null or player.talking or player.is_knocked_out() or player.in_boat() or player.is_riding() or player.combat_stance:
		return &""
	var item := player.inventory.selected_item()
	return item.structure if item else &""


## A click with a piece in hand puts it down (group clickable: Player.click_world).
func click_at(world: Vector2) -> bool:
	var kind := _structure()
	if kind == &"":
		return false
	_plan = _plan_at(kind, world)
	if _plan["why"] == "":
		_put()
		_row = true
	else:
		_sound(&"tool_clink", world)
	return true


func _put() -> void:
	build(_plan["kind"], _plan["cell"], _plan["side"])
	_ghost.queue_redraw()


## What a click at `world` would do.
func _plan_at(kind: StringName, world: Vector2) -> Dictionary:
	var cell := cell_at(world)
	var side := -1
	var why := ""
	if kind == &"stairs":
		var best := 56.0
		var here := cell
		for y in range(-3, 4):
			for x in range(-3, 4):
				var c := here + Vector2i(x, y)
				if not pieces.has(c):
					continue
				for s in 4:
					if is_joined(c, s):
						continue
					var d := stairs_rect(Vector3i(c.x, c.y, s)).get_center().distance_to(world)
					if d < best:
						best = d
						cell = c
						side = s
		if side < 0:
			return {"kind": kind, "cell": here, "side": Side.S, "why": "NEEDS A WALL"}
	elif kind != &"wall" and not pieces.has(cell) and pieces.has(cell_at(world + Vector2(0, HEIGHT))):
		cell = cell_at(world + Vector2(0, HEIGHT)) # pointing at the top of a wall: the piece under it
	why = why_not(kind, cell, side)
	var at := cell_center(cell) if side < 0 else stairs_rect(Vector3i(cell.x, cell.y, side)).get_center()
	if why == "" and at.distance_to(_player().global_position) > REACH:
		why = "TOO FAR"
	return {"kind": kind, "cell": cell, "side": side, "why": why}


## An axe takes pieces down.
func _on_tool_used(item: ItemData, at: Vector2) -> void:
	if item.tool != &"axe":
		return
	var player := _player()
	var harvesting := get_tree().get_first_node_in_group(&"harvesting") as Harvesting
	if harvesting and player.lift <= 0.0 and harvesting.target_at(at, &"axe"):
		return # a tree stands there: that is what he means
	strike(at)


## One axe stroke at a spot on the ground. True if it hit a piece.
func strike(at: Vector2) -> bool:
	var key: Vector3i = _tiles.get(Vector2i((at / TILE).floor()), Vector3i(0, 0, -2))
	if key.z == -2:
		return false
	var p: Dictionary = stairs[key] if key.z >= 0 else pieces[Vector2i(key.x, key.y)]
	if towns.has(key if key.z >= 0 else Vector2i(key.x, key.y)):
		_sound(&"tool_clink", at)
		return true
	p["hits"] = int(p["hits"]) - 1
	_sound(&"axe_chop", at)
	for n: Node2D in (p["nodes"] as Dictionary).values():
		var x: float = n.get_meta(&"x", n.position.x)
		n.set_meta(&"x", x)
		var t := n.create_tween()
		t.tween_property(n, ^"position:x", x + 1.0, 0.04)
		t.tween_property(n, ^"position:x", x - 1.0, 0.05)
		t.tween_property(n, ^"position:x", x, 0.05)
	if int(p["hits"]) <= 0:
		p["hits"] = 1
		take_down(Vector2i(key.x, key.y), key.z)
	return true


## F: opens or shuts the gate he stands at.
func interact(at: Vector2) -> bool:
	var player := _player()
	if player.on_boards:
		return false
	var cell := _gate_by(player, at)
	if cell != Vector2i.MAX:
		return toggle_gate(cell)
	var lamp := _lantern_by(player)
	return lamp != null and lamp.open_panel(true)


## The lantern of the tower he stands at the foot of.
func _lantern_by(player: Player) -> Lamp:
	var here := cell_at(player.global_position)
	for y in range(-1, 2):
		for x in range(-1, 2):
			var c := here + Vector2i(x, y)
			if kind_at(c) == &"tower":
				var r := cell_rect(c)
				if player.global_position.distance_to(player.global_position.clamp(r.position, r.end)) < 14.0:
					return pieces[c]["lamp"]
	return null


func _gate_by(player: Player, front: Vector2 = Vector2.INF) -> Vector2i:
	if front != Vector2.INF and kind_at(cell_at(front)) == &"gate":
		return cell_at(front)
	var best := Vector2i.MAX
	var near := 42.0
	var here := cell_at(player.global_position)
	for y in range(-1, 2):
		for x in range(-1, 2):
			var c := here + Vector2i(x, y)
			if kind_at(c) != &"gate":
				continue
			var d := cell_center(c).distance_to(player.global_position)
			if d < near:
				near = d
				best = c
	return best


func handle_item_use(_slot: int, _at: Vector2) -> StringName:
	return &""


# ---------------------------------------------------------------- every frame

func _process(_delta: float) -> void:
	var player := _player()
	if player == null:
		return
	var kind := _structure()
	var before := _plan
	if kind == &"" or Coop.is_paused(get_tree()):
		_plan = {}
		_row = false
	else:
		_plan = _plan_at(kind, _entities.get_global_mouse_position())
		if _row and Input.is_action_pressed(&"attack"):
			if _plan["why"] == "" and kind == &"wall":
				_put()
		else:
			_row = false
	if before != _plan:
		_ghost.queue_redraw()
	var gate := Vector2i.MAX if player.on_boards or player.is_flying() or player.in_boat() else _gate_by(player)
	var lantern := _lantern_by(player) if gate == Vector2i.MAX and not player.on_boards and not player.in_boat() and not player.is_riding() else null
	if gate != _gate_near or lantern != _lantern_near:
		_gate_near = gate
		_lantern_near = lantern
		_hint.queue_redraw()
	_fade_over(player)


## Pieces that hide him turn see-through: walls he stands behind, a gate he walks under, a tower's roof.
func _fade_over(player: Player) -> void:
	var want := {}
	var at := player.global_position
	var top := at.y - player.lift
	var here := cell_at(at)
	for y in range(0, 0 if player.is_flying() else 5):
		for x in range(-1, 2):
			var c := here + Vector2i(x, y)
			if not pieces.has(c):
				continue
			var r := cell_rect(c)
			if absf(r.get_center().x - at.x) > 22.0 or at.y > r.end.y - 1.0:
				continue
			var nodes: Dictionary = pieces[c]["nodes"]
			if nodes.has("roof") and top > r.end.y - 122.0:
				want[nodes["roof"]] = 0.3
			if not player.on_boards and top > r.position.y - HEIGHT - 12.0:
				want[nodes["back"]] = 0.45
				want[nodes["front"]] = 0.45
	for n: Node2D in _faded.keys():
		if not want.has(n):
			n.modulate.a = move_toward(n.modulate.a, 1.0, 0.08)
			if n.modulate.a >= 1.0:
				_faded.erase(n)
	for n: Node2D in want:
		n.modulate.a = move_toward(n.modulate.a, want[n], 0.08)
		_faded[n] = true


# ---------------------------------------------------------------- drawing

func _pic(ci: CanvasItem, piece: String, at: Vector2, flip: bool = false, tint: Color = Color.WHITE) -> void:
	var r: Rect2 = _map[piece]
	ci.draw_texture_rect_region(_art, Rect2(at, Vector2(-r.size.x if flip else r.size.x, r.size.y)), r, tint)


static func _variant(cell: Vector2i) -> int:
	return posmod(cell.x * 7 + cell.y * 3 + (cell.x * cell.y) % 5, 8)


## The walkway and the stakes round it, from the cell's north-west corner. Under an open sky gates draw it in
## front instead (someone may be passing below), unless he is up there himself.
func _deck(ci: CanvasItem, cell: Vector2i, o: Vector2) -> void:
	var v := _variant(cell)
	var up := o - Vector2(0, HEIGHT)
	_pic(ci, "top_%d" % v, up)
	if not is_joined(cell, Side.N):
		_pic(ci, "rail_n_%d" % v, up + Vector2(0, 5.0 - _map["rail_n_%d" % v].size.y))
	if not is_joined(cell, Side.W):
		_pic(ci, "rail_w_%d" % v, up + Vector2(-3, CELL - _map["rail_w_%d" % v].size.y))
	if not is_joined(cell, Side.E):
		_pic(ci, "rail_w_%d" % v, up + Vector2(CELL - 6, CELL - _map["rail_w_%d" % v].size.y), true)


func _deck_in_front(cell: Vector2i) -> bool:
	return kind_at(cell) == &"gate" and not _player().on_boards


func _draw_back(ci: Node2D, cell: Vector2i) -> void:
	var kind := kind_at(cell)
	if not pieces.has(cell + STEP[Side.S]): # its shade on the ground
		for x in range(0, CELL, 4): # (its edge wanders like the stakes that throw it)
			ci.draw_rect(Rect2(x, CELL, 4, 6 + posmod(hash(cell * 7 + Vector2i(x, 0)), 5)), Color(0.03, 0.03, 0.02, 0.26))
	if not pieces.has(cell + STEP[Side.E]):
		for y in range(0, CELL, 4):
			ci.draw_rect(Rect2(CELL, y, 9 + posmod(hash(cell * 5 + Vector2i(0, y)), 6), 4), Color(0.03, 0.03, 0.02, 0.24))
	if kind == &"tower":
		var up := Vector2(0, -HEIGHT)
		_pic(ci, "tower_floor", up)
		if not is_joined(cell, Side.N):
			_pic(ci, "railing", up + Vector2(0, -9))
		_pic(ci, "cab_post", up + Vector2(-1, 3 - CABIN))
		_pic(ci, "cab_post", up + Vector2(CELL - 4, 3 - CABIN))
		if not is_joined(cell, Side.W):
			_pic(ci, "railing_side", up + Vector2(-1, -9))
		if not is_joined(cell, Side.E):
			_pic(ci, "railing_side", up + Vector2(CELL - 3, -9), true)
	elif not _deck_in_front(cell):
		_deck(ci, cell, Vector2.ZERO)
	if kind == &"gate" and not gate_sideways(cell): # the dark way through
		ci.draw_rect(Rect2(0, 0, CELL, CELL), Color(0.05, 0.04, 0.03, 0.3))


func _draw_front(ci: Node2D, cell: Vector2i) -> void:
	var kind := kind_at(cell)
	var foot := Vector2(0, 0.5) # the cell's south edge
	var south := pieces.has(cell + STEP[Side.S])
	if _deck_in_front(cell):
		_deck(ci, cell, foot - Vector2(0, CELL))
	if kind == &"tower":
		if not south:
			_pic(ci, "tower_front", foot + Vector2(-3, -HEIGHT))
		if not is_joined(cell, Side.S):
			_pic(ci, "railing", foot + Vector2(0, -HEIGHT - 11))
		return
	if kind == &"gate":
		_draw_doors(ci, cell, foot)
	if south:
		return
	var v := _variant(cell)
	if kind == &"gate" and not gate_sideways(cell):
		_pic(ci, _gate_part(cell), foot + Vector2(0, FOOT - _map[_gate_part(cell)].size.y))
	elif stairs.has(Vector3i(cell.x, cell.y, Side.S)):
		var r: Rect2 = _map["front_%d" % v] # no points where the stairs come up
		ci.draw_texture_rect_region(_art, Rect2(foot - Vector2(0, HEIGHT), Vector2(CELL, HEIGHT + FOOT)),
			Rect2(r.position + Vector2(0, r.size.y - HEIGHT - FOOT), Vector2(CELL, HEIGHT + FOOT)))
	else:
		_pic(ci, "front_%d" % v, foot + Vector2(0, FOOT - _map["front_%d" % v].size.y))


## A single gate, or the half of a double one.
func _gate_part(cell: Vector2i) -> String:
	if kind_at(cell + STEP[Side.E]) == &"gate" and _half(cell) == 0:
		return "gate_left"
	return "gate_right" if _half(cell) == 1 else "gate_one"


## In a row of gates every two make a pair: 0 left half, 1 right half, 2 alone.
func _half(cell: Vector2i) -> int:
	var n := 0
	while kind_at(cell + STEP[Side.W] * (n + 1)) == &"gate":
		n += 1
	if n % 2 == 1:
		return 1
	return 0 if kind_at(cell + STEP[Side.E]) == &"gate" else 2


func _draw_doors(ci: CanvasItem, cell: Vector2i, foot: Vector2) -> void:
	var open := bool(pieces[cell]["open"])
	if gate_sideways(cell): # leaves swung out over the path, east and west
		for part in 2:
			var y := foot.y - (CELL + 2 if part == 0 else 3) + (6 if part == 0 else 0)
			if open:
				_pic(ci, "door_out", Vector2(-13, y - 26), true)
				_pic(ci, "door_out", Vector2(CELL - 3, y - 26))
		for x: float in [-1.0, CELL - 5.0]: # the gate's posts stand taller than the stakes
			_pic(ci, "inner_post", Vector2(x, foot.y - CELL - HEIGHT - 13))
			_pic(ci, "inner_post", Vector2(x, foot.y - HEIGHT - 13))
		return
	var y := foot.y - 29.0
	match _gate_part(cell):
		"gate_one":
			_pic(ci, "leaf_open_l" if open else "leaf_l", Vector2(5, y))
			_pic(ci, "leaf_open_r" if open else "leaf_r", Vector2(22 if open else 16, y))
		"gate_left":
			_pic(ci, "leaf_open_l" if open else "leaf_wide_l", Vector2(8, y))
		"gate_right":
			_pic(ci, "leaf_open_r" if open else "leaf_wide_r", Vector2(19 if open else 0, y))


func _draw_roof(ci: Node2D, cell: Vector2i) -> void:
	if kind_at(cell) == &"gate": # a little roof over a gate that faces us
		var part := _gate_part(cell)
		if not gate_sideways(cell) and part != "gate_right" and not pieces.has(cell + STEP[Side.S]):
			var name_ := "gate_roof" if part == "gate_left" else "gate_roof_one"
			var r: Rect2 = _map[name_]
			_pic(ci, name_, Vector2((float(CELL) if part == "gate_left" else CELL / 2.0) - r.size.x / 2.0, 8.0 - HEIGHT - POINTS - r.size.y))
		return
	var up := Vector2(0, 0.4 - HEIGHT)
	_pic(ci, "cab_post", up + Vector2(-1, 1 - CABIN))
	_pic(ci, "cab_post", up + Vector2(CELL - 4, 1 - CABIN))
	_pic(ci, "lantern", up + Vector2(CELL / 2.0 - 3, 3 - CABIN))
	_pic(ci, "beam", up + Vector2(-2, -1 - CABIN))
	var hat: Rect2 = _map["roof"]
	_pic(ci, "roof", up + Vector2((CELL - hat.size.x) / 2.0, 5.0 - CABIN - hat.size.y))


func _draw_stairs(ci: Node2D, key: Vector3i) -> void:
	_stairs_pic(ci, key.z, Vector2(0, -0.6), Color.WHITE)


func _stairs_pic(ci: CanvasItem, side: int, o: Vector2, tint: Color) -> void:
	match side:
		Side.S:
			_pic(ci, "stairs_s", o - Vector2(0, HEIGHT + POINTS), false, tint)
		Side.N:
			_pic(ci, "stairs_n", o - Vector2(0, POINTS + 4), false, tint)
		_:
			_pic(ci, "stairs_e", o - Vector2(0, HEIGHT + POINTS), side == Side.W, tint)


func _draw_stairs_near(ci: Node2D, key: Vector3i) -> void:
	_pic(ci, "stairs_e_near", Vector2(0, 0.4 - HEIGHT - POINTS), key.z == Side.W)


## The piece in his hand, where it would go: pale green if it can, red if not.
func _draw_ghost() -> void:
	if _plan.is_empty():
		return
	var o := -_entities.global_position
	var tint := GOOD if _plan["why"] == "" else BAD
	var cell: Vector2i = _plan["cell"]
	var at := o + Vector2(cell * CELL)
	var v := _variant(cell)
	var foot := at + Vector2(0, CELL)
	var rect := cell_rect(cell)
	if _plan["kind"] == &"stairs":
		rect = stairs_rect(Vector3i(cell.x, cell.y, _plan["side"]))
	rect.position += o
	_ghost.draw_rect(rect, Color(tint, 0.22))
	_ghost.draw_rect(rect.grow(-0.5), Color(tint, 0.8), false, 1.0)
	match _plan["kind"]:
		&"stairs":
			_stairs_pic(_ghost, _plan["side"], rect.position, tint)
			if int(_plan["side"]) >= Side.E:
				_pic(_ghost, "stairs_e_near", rect.position + Vector2(0, CELL - HEIGHT - POINTS), _plan["side"] == Side.W, tint)
		&"tower":
			_pic(_ghost, "tower_floor", at - Vector2(0, HEIGHT), false, tint)
			_pic(_ghost, "tower_front", foot + Vector2(-3, -HEIGHT), false, tint)
			_pic(_ghost, "railing", foot + Vector2(0, -HEIGHT - 11), false, tint)
			_pic(_ghost, "cab_post", foot + Vector2(-1, 1 - HEIGHT - CABIN), false, tint)
			_pic(_ghost, "cab_post", foot + Vector2(CELL - 4, 1 - HEIGHT - CABIN), false, tint)
			_pic(_ghost, "roof", foot + Vector2(-10, -HEIGHT - CABIN - 31), false, tint)
		&"gate":
			_pic(_ghost, "top_%d" % v, at - Vector2(0, HEIGHT), false, tint)
			_pic(_ghost, "leaf_l", foot + Vector2(5, -29), false, tint)
			_pic(_ghost, "leaf_r", foot + Vector2(16, -29), false, tint)
			_pic(_ghost, "gate_one", foot + Vector2(0, FOOT - _map["gate_one"].size.y), false, tint)
		_:
			_pic(_ghost, "top_%d" % v, at - Vector2(0, HEIGHT), false, tint)
			_pic(_ghost, "front_%d" % v, foot + Vector2(0, FOOT - _map["front_%d" % v].size.y), false, tint)


func _draw_hint() -> void:
	if _gate_near != Vector2i.MAX:
		var at := cell_center(_gate_near) - _entities.global_position
		if _half(_gate_near) == 0 and not gate_sideways(_gate_near):
			at.x += CELL / 2.0
		elif _half(_gate_near) == 1 and not gate_sideways(_gate_near):
			at.x -= CELL / 2.0
		WorldHint.draw_key(_hint, at + Vector2(0, -HEIGHT - 6))
	elif _lantern_near and is_instance_valid(_lantern_near):
		WorldHint.draw_key(_hint, _lantern_near.global_position - _entities.global_position + Vector2(0, -12))


## He went up or came down: gates draw their walkway under or over him.
func climbed() -> void:
	for cell: Vector2i in pieces:
		if pieces[cell]["kind"] == &"gate":
			_redraw(cell)


## On the maps (Minimap.FORT, DOOR): every built tile.
func map_tiles() -> Dictionary:
	return _tiles


func map_color(tile: Vector2i) -> Color:
	var key: Vector3i = _tiles[tile]
	return Minimap.DOOR if key.z < 0 and kind_at(Vector2i(key.x, key.y)) == &"gate" else Minimap.FORT


func _sound(set_name: StringName, at: Vector2) -> void:
	Sfx.play(self, set_name, (_entities as Node2D).to_global(at), 0.0, 1.0, 420.0)


## Heavy timber set down or falling: a knock and a ring of dust.
func _thump(at: Vector2) -> void:
	_sound(&"trunk_knock", at)
	var p := CPUParticles2D.new()
	p.position = at + Vector2(0, CELL / 2.0 + 1)
	p.texture = preload("res://assets/art/environment/forest/fx_dust.png")
	p.one_shot = true
	p.explosiveness = 0.9
	p.amount = 14
	p.lifetime = 0.6
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(16, 2)
	p.direction = Vector2(0, -1)
	p.spread = 80.0
	p.initial_velocity_min = 8.0
	p.initial_velocity_max = 22.0
	p.gravity = Vector2(0, -4)
	p.color = Color(0.62, 0.53, 0.40, 0.6)
	var fade := Gradient.new()
	fade.set_color(0, Color.WHITE)
	fade.set_color(1, Color(1, 1, 1, 0))
	p.color_ramp = fade
	p.finished.connect(p.queue_free)
	_entities.add_child(p)
	p.emitting = true


# ---------------------------------------------------------------- co-op and saving

## Coop: another player built, opened or took something down.
func remote(kind: StringName, args: Array) -> void:
	match kind:
		&"fort_piece":
			_set_piece(args[0], args[1], args[2])
			_thump(cell_center(args[0]))
		&"fort_stairs":
			_set_stairs(args[0])
			_thump(stairs_rect(args[0]).get_center())
		&"fort_gone":
			take_down(args[0], args[1], false)
		&"fort_gate":
			set_gate(args[0], args[1])
			_sound(&"trunk_knock", cell_center(args[0]))
		&"fort_fuel":
			if kind_at(args[0]) == &"tower":
				(pieces[args[0]]["lamp"] as Lamp).load_state(args[1])


func save_state() -> Dictionary:
	var list: Array = []
	for cell: Vector2i in pieces:
		var lamp: Lamp = pieces[cell].get("lamp")
		list.append([cell, pieces[cell]["kind"], pieces[cell]["open"], lamp.save_state() if lamp else null])
	return {"town": TOWN_PLAN, "pieces": list, "stairs": stairs.keys()}


func load_state(state: Dictionary) -> void:
	if int(state.get("town", 1)) == TOWN_PLAN:
		clear()
	else: # the camp's walls stand elsewhere now: keep the new ones, add what he built himself outside
		var old := Rect2i(71, 46, 13, 13)
		var room := CAMP.grow(1)
		state = {"pieces": (state.get("pieces", []) as Array).filter(func(r: Array) -> bool: return not old.has_point(r[0]) and not room.has_point(r[0])),
			"stairs": (state.get("stairs", []) as Array).filter(func(k: Vector3i) -> bool: return not room.has_point(Vector2i(k.x, k.y)))}
	batch(true)
	for row: Array in state.get("pieces", []):
		_set_piece(row[0], StringName(row[1]), bool(row[2]))
		if row.size() > 3 and row[3] is Dictionary:
			(pieces[row[0]]["lamp"] as Lamp).load_state(row[3])
		elif row.size() <= 3: # a game from before lanterns needed fuel
			_stock(row[0])
	for key: Vector3i in state.get("stairs", []):
		_set_stairs(key)
	for key: Variant in towns: # what was cut out of the town's wall in an older game
		if key is Vector2i and not pieces.has(key):
			_set_piece(key, towns[key], true)
			_stock(key)
	for key: Variant in towns:
		if key is Vector3i and not stairs.has(key):
			_set_stairs(key)
	batch(false)
