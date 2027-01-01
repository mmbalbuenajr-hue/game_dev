class_name Home
extends Node
## The house and everything in it (docs/home.md). Group: home. Made by Main.
##
## Pieces lie on the tile grid in five layers (Furnishing.Layer): floors, rugs, walls (with windows and
## doors), things that stand, and what hangs on walls; one of each layer per tile. Any space closed in by
## walls and doors is indoors: it has a roof nobody sees, so rain, splashes and leaves stay out and fires
## burn as if it were dry. The walls on our side are cut down while he is inside, so he always shows.
##
## Building works as with the fort: the item in hand (ItemData.furnishing) shows a ghost, a click puts it
## down, right click turns it, an axe takes it away again (a pickaxe breaks walls, windows and doors, a shovel lifts floors and rugs). Chests, crates
## and cupboards store things: F or a click opens them; what stands on a shelf is what is in it. F also sits
## him on a chair, lays him in a bed (RestPose), prepares food at the counter (KitchenPanel) and feeds a fire
## (every torch, candle and hearth is a Lamp that burns charcoal or logs). Doors open for whoever comes near.

signal changed

const TILE := 16
const CLOCK := preload("res://game/autoload/game_clock.gd")
const WALL := 44 ## px a wall stands
const LOW := 9 ## px left of the walls on our side while he is inside
const HANG := 24.0 ## px over the wall's foot a hung thing's middle is
const REACH := 110.0
const HITS := 2
const HANDS := 34.0 ## px from him a chest can be opened
const DOORWAY := 24.0 ## px clear between a door's posts, single or a pair
const DOOR := 26.0 ## px from a door it opens at
const ART_PATH := "res://assets/art/home/home.png"
const ART_MAP := "res://data/home/art.json"
const DATA := "res://data/home/%s.tres"
const ITEM := "res://data/items/home_%s.tres"
const GOOD := Color(0.75, 1.0, 0.7, 0.7)
const BAD := Color(1.0, 0.42, 0.36, 0.6)

static var starter: bool = true ## the town's house stands from the first day (tests may start without)

## Vector3i(x, y, layer) of a piece's north-west tile -> {"id", "data": Furnishing, "turn", "hits", "node",
## "body", "lamp", "store": Inventory or null, "open"}
var pieces: Dictionary = {}

var _at: Array[Dictionary] = [{}, {}, {}, {}, {}, {}] # per layer: tile -> its piece's key
var _bridges: Dictionary = {}
var _over: Node2D # decks drawn again over a boat that goes under them
var _indoor: Dictionary = {}
var _roofed: Dictionary = {}
var _front: Dictionary = {} # wall tiles between us and a room
var _dirty: bool = false
var _cut: float = 0.0 # of the house he is in: 0 its near walls and roof stand, 1 they are cut down
## Where a wall of a closed house was broken out: tile -> [its look, what it was ("wall", "door"...), which half of a door (_door_half)]. The roof stays on over such holes until more than half of the walls are gone.
var _holes: Dictionary = {}
## What stands in the town since the first day: key -> [id, turn]. Only to mend the houses of games from before a broken house kept its roof.
var towns: Dictionary = {}
var noting: bool = false ## what is put down now is the town's (HomeStarter.raise_town)
var houses: Array[Dictionary] = [] ## every closed house: {tiles, fronts: [wall tiles], roofs: [Roof], cut}
var _house_of: Dictionary = {} # tile -> its place in `houses`
var _rained: int = -1 # the house the weather was last kept out of
var _art: Texture2D
var _map: Dictionary = {}
var _fires: Dictionary = {} # picture -> where its flames stand
var _cooks: Dictionary = {} # picture -> where its pot, oven and spit are
var _entities: Node2D
var _flat: Node2D # floors and rugs, under everything standing
var _floor_parts: Dictionary = {} # 8x8-tile block -> Node2D
var _ghost: Node2D
var _hint: Node2D
var _plan: Dictionary = {}
var _turn: int = 0
var _row: bool = false
var _near_use: Vector3i = Vector3i.MAX
var _panel: StoragePanel
var _kitchen: KitchenPanel
var _lost: Array = [] # what a loaded game kept in things that hold nothing now
var _faded: Dictionary = {}
var _roof_tex: ImageTexture
var _doors: Array[Vector2i] = []
var window_light: float = 0.0 ## behind every window, 0..1
var lit_windows: PackedVector2Array = [] ## where NightVision lets them glow
var _wide: Dictionary = {} ## single doors that are two tiles' width across: tile -> true
var roof_map: Image ## one pixel a map tile, white where no rain falls
var _clips: Array[ShaderMaterial] = []
var _kinds: Dictionary = {}


func _ready() -> void:
	name = "Home"
	for g: StringName in [&"home", &"clickable", &"item_use_handler"]:
		add_to_group(g)
	_art = load(ART_PATH)
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ART_MAP))
	_fires = raw["fires"]
	_cooks = raw["cooks"]
	raw.erase("fires")
	raw.erase("cooks")
	for key: String in raw:
		var r: Array = raw[key]
		_map[key] = Rect2(r[0], r[1], r[2], r[3])
	var player := _player()
	_entities = player.get_parent() as Node2D
	_flat = Node2D.new()
	_flat.name = "HomeFloors"
	_entities.get_parent().add_child(_flat)
	_entities.get_parent().move_child(_flat, _entities.get_index())
	player.tool_used.connect(_on_tool_used)
	_ghost = WorldHint.attach(_entities, _draw_ghost)
	_hint = WorldHint.attach(_entities, _draw_hint)
	_panel = StoragePanel.new()
	_panel.home = self
	var hud := get_tree().get_first_node_in_group(&"kiln_panel")
	if hud:
		hud.get_parent().add_child.call_deferred(_panel)
		_kitchen = KitchenPanel.new()
		hud.get_parent().add_child.call_deferred(_kitchen)
	_clip_weather()
	if starter:
		var fort := get_tree().get_first_node_in_group(&"fort") as Fort
		fort.batch(true)
		HomeStarter.furnish(self)
		noting = true
		Bridge.raise_first(self)
		noting = false
		fort.batch(false)


func _player() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


func kind(id: StringName) -> Furnishing:
	if not _kinds.has(id):
		var path := DATA % id
		_kinds[id] = load(path) as Furnishing if ResourceLoader.exists(path) else null
	return _kinds[id]


# ---------------------------------------------------------------- asking

static func tile_at(world: Vector2) -> Vector2i:
	return Vector2i((world / TILE).floor())


## Out of the rain there: in a house, or in a fort's tower.
static func sheltered(tree: SceneTree, at: Vector2) -> bool:
	var home := tree.get_first_node_in_group(&"home") as Home
	if home and (home.is_roofed(tile_at(at)) or home._at[Furnishing.Layer.COVER].has(tile_at(at))):
		return true
	var fort := tree.get_first_node_in_group(&"fort") as Fort
	return fort != null and fort.kind_at(Fort.cell_at(at)) == &"tower"


func is_indoor(tile: Vector2i) -> bool:
	_settle()
	return _indoor.has(tile)


## How far the front wall at this tile is lowered (0 .. 1: he is inside).
func front_cut(tile: Vector2i) -> float:
	return house_cut(tile) if _front.has(tile) else 0.0


## How far the house on this tile stands open to our eyes.
func house_cut(tile: Vector2i) -> float:
	return float(houses[_house_of[tile]]["cut"]) if _house_of.has(tile) else 0.0


## Is that spot under a roof we can't see through?
func is_hidden(at: Vector2) -> bool:
	return _indoor.has(tile_at(at)) and house_cut(tile_at(at)) < 0.5


## Indoors, or in one of the walls round it.
func is_roofed(tile: Vector2i) -> bool:
	_settle()
	return _roofed.has(tile)


## Something of the house lies or stands on the tile (nothing grows, no puddles, no plots).
func is_taken(tile: Vector2i) -> bool:
	for layer in Furnishing.Layer.HUNG:
		if _at[layer].has(tile):
			return true
	return is_indoor(tile)


## A bridge's deck on this tile?
func is_bridge(tile: Vector2i) -> bool:
	return _bridges.has(tile)


func piece_at(tile: Vector2i, layer: int) -> Dictionary:
	return pieces[_at[layer][tile]] if _at[layer].has(tile) else {}


func wall_at(tile: Vector2i) -> StringName:
	return (piece_at(tile, Furnishing.Layer.WALL)["data"] as Furnishing).wall if _at[Furnishing.Layer.WALL].has(tile) else &""


func is_solid(tile: Vector2i) -> bool:
	if wall_at(tile) in [&"wall", &"window"]:
		return true
	var thing := piece_at(tile, Furnishing.Layer.THING)
	return not thing.is_empty() and (thing["data"] as Furnishing).solid


## Can something hang on the south face of that tile: a house wall, or a fort's log wall?
func _has_face(tile: Vector2i) -> bool:
	if wall_at(tile) == &"wall":
		return wall_at(tile + Vector2i(0, 1)) == &""
	var fort := get_tree().get_first_node_in_group(&"fort") as Fort
	if fort == null:
		return false
	var cell := Fort.cell_at(Vector2(tile * TILE) + Vector2(8, 8))
	return posmod(tile.y, 2) == 1 and fort.kind_at(cell) in [&"wall", &"tower"] and not fort.is_joined(cell, Fort.Side.S)


## Works out what is indoors: whatever the outside can't walk into.
func _settle() -> void:
	if not _dirty:
		return
	var fort_ := get_tree().get_first_node_in_group(&"fort") as Fort
	if fort_:
		fort_._rings_known = false
	_dirty = false
	_indoor.clear()
	_roofed.clear()
	_front.clear()
	var walls: Dictionary = _at[Furnishing.Layer.WALL]
	var shut := walls.duplicate() # a hole in a house counts as its wall, as long as the roof holds
	for t: Vector2i in _holes.keys():
		if walls.has(t):
			_holes.erase(t)
		else:
			shut[t] = true
	if not shut.is_empty():
		var box := Rect2i(shut.keys()[0], Vector2i.ONE)
		for t: Vector2i in shut:
			box = box.expand(t).expand(t + Vector2i.ONE)
		box = box.grow(1)
		var out := {box.position: true}
		var queue: Array[Vector2i] = [box.position]
		while not queue.is_empty():
			var t: Vector2i = queue.pop_back()
			for d: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
				var n := t + d
				if box.has_point(n) and not out.has(n) and not shut.has(n):
					out[n] = true
					queue.append(n)
		for y in range(box.position.y, box.end.y):
			for x in range(box.position.x, box.end.x):
				var t := Vector2i(x, y)
				if not out.has(t) and not shut.has(t):
					_indoor[t] = true
		for t: Vector2i in _holes.keys(): # one in the middle of a house is only more room
			if not SIDES.any(func(d: Vector2i) -> bool: return out.has(t + d)):
				_holes.erase(t)
				_indoor[t] = true
		for t: Vector2i in _indoor:
			for y in range(-1, 2):
				for x in range(-1, 2):
					_roofed[t + Vector2i(x, y)] = true
		for t: Vector2i in walls:
			var above := t + Vector2i.UP
			if _indoor.has(above) or (not _indoor.has(t + Vector2i.DOWN) and not shut.has(t + Vector2i.DOWN)
					and (_indoor.has(above + Vector2i.LEFT) or _indoor.has(above + Vector2i.RIGHT))):
				_front[t] = true
	if _too_weak():
		_dirty = true
		_settle()
		return
	_raise_roofs()
	_update_roof()
	_doors.clear()
	for t: Vector2i in _at[Furnishing.Layer.WALL]:
		if wall_at(t) == &"door":
			_doors.append(t)
	_fit_doorways()
	for key: Vector3i in pieces:
		if key.z == Furnishing.Layer.WALL or key.z == Furnishing.Layer.HUNG:
			(pieces[key]["node"] as Node2D).queue_redraw()


const SIDES: Array[Vector2i] = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]


## Does a roof come down? It does when more than half of its house's walls are broken out: then their holes are forgotten, and it is open to the sky.
func _too_weak() -> bool:
	var fell := false
	var seen := {}
	for hole: Vector2i in _holes.keys():
		if not _roofed.has(hole): # (its house is gone)
			_holes.erase(hole)
			continue
		if seen.has(hole):
			continue
		var queue: Array[Vector2i] = [hole]
		seen[hole] = true
		var gone: Array[Vector2i] = []
		var stand := 0
		var box := Rect2i(hole, Vector2i.ONE)
		while not queue.is_empty():
			var t: Vector2i = queue.pop_back()
			box = box.merge(Rect2i(t, Vector2i.ONE))
			if _holes.has(t):
				gone.append(t)
			elif _at[Furnishing.Layer.WALL].has(t):
				stand += 1
			for d in SIDES:
				if _roofed.has(t + d) and not seen.has(t + d):
					seen[t + d] = true
					queue.append(t + d)
		if gone.size() > stand:
			fell = true
			for t in gone:
				_holes.erase(t)
			_crash(Rect2(box.position * TILE, box.size * TILE))
	return fell


## A roof falls in.
func _crash(rect: Rect2) -> void:
	_sound(&"tree_crash", rect.get_center())
	for i in clampi(int(rect.get_area() / 2600.0), 4, 14):
		var at := rect.position + Vector2(randf(), randf()) * rect.size
		_thump(Rect2(at - Vector2(22, 6), Vector2(44, 12)), i == 0, 1.5)
	for who in Coop.players(get_tree()):
		if who == _player() and rect.grow(120.0).has_point(who.global_position):
			who.shake_camera(3.0)


# ---------------------------------------------------------------- roofs

## Every closed house gets its roof, whatever its shape: cut into rectangles, each with a slope or a gable of its own.
func _raise_roofs() -> void:
	var open := {} # what he was looking into stays open
	for h in houses:
		for r: Roof in h["roofs"]:
			r.queue_free()
		for t: Vector2i in h["tiles"]: # (if it is open to the sky now, all that is in it must be seen)
			for layer: int in [Furnishing.Layer.WALL, Furnishing.Layer.THING, Furnishing.Layer.HUNG]:
				if _at[layer].has(t):
					(pieces[_at[layer][t]]["node"] as Node2D).visible = true
					if not _roofed.has(t) and layer == Furnishing.Layer.HUNG:
						(pieces[_at[layer][t]]["node"] as Node2D).modulate.a = 1.0
		if float(h["cut"]) > 0.0:
			open[(h["tiles"] as Dictionary).keys()[0]] = h["cut"]
	houses.clear()
	_house_of.clear()
	for first: Vector2i in _roofed:
		if _house_of.has(first):
			continue
		var mine := {first: true}
		var queue: Array[Vector2i] = [first]
		_house_of[first] = houses.size()
		while not queue.is_empty():
			var t: Vector2i = queue.pop_back()
			for d: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
				if _roofed.has(t + d) and not mine.has(t + d):
					mine[t + d] = true
					_house_of[t + d] = houses.size()
					queue.append(t + d)
		var fronts: Array[Vector2i] = []
		for t: Vector2i in mine:
			if _front.has(t):
				fronts.append(t)
		var h := {"tiles": mine, "fronts": fronts, "roofs": [], "cut": 0.0}
		for t: Vector2i in open:
			if mine.has(t):
				h["cut"] = open[t]
		houses.append(h)
		_cover(h)
		_show_inside(h)


## Under a closed roof nothing of the inside is drawn, only the walls towards us.
func _show_inside(h: Dictionary) -> void:
	for t: Vector2i in h["tiles"]:
		for layer: int in [Furnishing.Layer.WALL, Furnishing.Layer.THING, Furnishing.Layer.HUNG]:
			if _at[layer].has(t):
				(pieces[_at[layer][t]]["node"] as Node2D).visible = float(h["cut"]) > 0.0 or (_front.has(t) and layer != Furnishing.Layer.THING)
	for hole: Vector2i in _holes: # and what is seen through a hole in them
		if h["tiles"].has(hole):
			for up in range(1, 4):
				var t := hole + Vector2i(0, -up)
				for layer: int in [Furnishing.Layer.WALL, Furnishing.Layer.THING, Furnishing.Layer.HUNG]:
					if h["tiles"].has(t) and _at[layer].has(t):
						(pieces[_at[layer][t]]["node"] as Node2D).visible = true


## The largest rectangles that fill a house's plan, the biggest first.
static func _rects_in(plan: Dictionary) -> Array[Rect2i]:
	var left := plan.duplicate()
	var out: Array[Rect2i] = []
	while not left.is_empty() and out.size() < 8:
		var best := Rect2i()
		for t: Vector2i in left:
			if left.has(t + Vector2i.LEFT) and left.has(t + Vector2i.UP) and left.has(t + Vector2i(-1, -1)):
				continue # (it would grow further from its neighbour)
			var most := 999
			var y := 0
			while left.has(t + Vector2i(0, y)):
				var n := 0
				while n < most and left.has(t + Vector2i(n, y)):
					n += 1
				most = mini(most, n)
				y += 1
				if most * y > best.get_area():
					best = Rect2i(t, Vector2i(most, y))
		if best.get_area() < 4 and not out.is_empty():
			break
		out.append(best)
		for y in range(best.position.y, best.end.y):
			for x in range(best.position.x, best.end.x):
				left.erase(Vector2i(x, y))
	return out


var _upper: StringName = &"" # of the house being covered
var _upper_wing: bool = false # only its gabled wing has one


func _cover(h: Dictionary) -> void:
	var rects := _rects_in(h["tiles"])
	var main := rects[0]
	var plan: Dictionary = {}
	for id: StringName in TownPlan.BUILDINGS:
		if TownPlan.BUILDINGS[id]["rect"] == main:
			plan = TownPlan.BUILDINGS[id]
	if main == HomeStarter.HOUSE:
		plan = {"roof": HomeStarter.ROOF}
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(main.position)
	var look := _look_of(Vector2i(main.position.x, main.end.y - 1))
	# [what it is covered with, how it stands: "long", "gable", "west" or "east" (a gabled wing at that end), little windows in it]
	var style: Array = plan.get("roof", [])
	_upper = &""
	_upper_wing = false
	if h["tiles"].keys().any(func(t: Vector2i) -> bool: return _at[Furnishing.Layer.THING].has(t) and (piece_at(t, Furnishing.Layer.THING)["data"] as Furnishing).use == &"loft"):
		_upper = StringName(style[3]) if style.size() > 3 else look
		_upper_wing = style.size() > 4 and style[4] == "wing"
	if style.is_empty():
		var stuff := {&"stone": &"shingle", &"daub": &"thatch", &"ochre": &"thatch", &"white": &"red", &"board": &"board", &"raised": &"grey", &"ashlar": &"slab"}.get(look, [&"thatch", &"turf", &"grey"][dice.randi() % 3]) as StringName
		style = [stuff, ("west" if dice.randf() < 0.5 else "east") if main.size.x >= 14 else ("gable" if main.size.x <= main.size.y + 1 else "long"), main.size.x >= 12]
	for i in rects.size():
		var r := rects[i]
		if i > 0: # a wing towards us shows its gable, any other lies along the house
			_roof(h, r, style[0], r.end.y > main.end.y or r.size.x < r.size.y, false, false, false)
		elif style[1] in ["west", "east"]:
			var wide := clampi(r.size.x / 2 - 1, 5, 7)
			var rest := Rect2i(r.position + Vector2i(wide if style[1] == "west" else 0, 0), r.size - Vector2i(wide, 0))
			_roof(h, rest, style[0], false, style[2], style[1] == "west", style[1] == "east")
			_roof(h, Rect2i(Vector2i(r.position.x if style[1] == "west" else r.end.x - wide, r.position.y), Vector2i(wide, r.size.y)), style[0], true, false, false, false)
		else:
			_roof(h, r, style[0], style[1] == "gable", style[2], false, false)


## The look of the wall there (Furnishing.look).
func _look_of(t: Vector2i) -> StringName:
	var p := piece_at(t, Furnishing.Layer.WALL)
	return (p["data"] as Furnishing).look if not p.is_empty() else StringName(_holes[t][0]) if _holes.has(t) else &"log"


## What stands there, or stood there before it was broken out (the roof keeps its shape).
func _stood(t: Vector2i) -> StringName:
	return StringName(_holes[t][1]) if _holes.has(t) else wall_at(t)


func _half_stood(t: Vector2i) -> int:
	if _holes.has(t):
		return int(_holes[t][2])
	if _holes.has(t + Vector2i.RIGHT) and int(_holes[t + Vector2i.RIGHT][2]) == 1:
		return 0
	if _holes.has(t + Vector2i.LEFT) and int(_holes[t + Vector2i.LEFT][2]) == 0:
		return 1
	return _door_half(t)


func _roof(h: Dictionary, r: Rect2i, stuff: StringName, gable: bool, windows: bool, west: bool, east: bool) -> void:
	var roof := Roof.new()
	roof.tiles = r
	roof.stuff = stuff
	roof.gable = gable
	roof.joined_west = west
	roof.joined_east = east
	roof.upper = _upper if not _upper_wing or gable else &""
	roof.glow = window_light
	var south := r.end.y - 1
	roof.look = _look_of(Vector2i(r.position.x, south)) if wall_at(Vector2i(r.position.x, south)) != &"" or _holes.has(Vector2i(r.position.x, south)) else &""
	var doors: Array[float] = []
	var plain: Array[int] = []
	for x in range(r.position.x, r.end.x):
		var t := Vector2i(x, south)
		if _holes.has(t):
			roof.gaps.append(x - r.position.x)
		if _stood(t) == &"door" and _half_stood(t) != 1:
			doors.append((x - r.position.x) * 16.0 + (16.0 if _half_stood(t) == 0 else 8.0))
		elif _stood(t) == &"wall" and not _at[Furnishing.Layer.HUNG].has(t) and _stood(t + Vector2i.LEFT) != &"door" and _stood(t + Vector2i.RIGHT) != &"door":
			plain.append(x - r.position.x)
	var w := r.size.x * 16.0
	if not gable and r.size.y >= 6 and roof.upper == &"":
		for x in doors:
			if x > 34.0 and x < w - 34.0:
				roof.porches.append(Vector2(x, 30.0))
		if windows:
			for x: float in [w * 0.2, w * 0.5, w * 0.8]:
				if x > 24.0 and x < w - 24.0 and not roof.porches.any(func(p: Vector2) -> bool: return absf(p.x - x) < 46.0):
					roof.dormers.append(roundf(x))
	var dice := posmod(hash(r.position), 5)
	if not gable and r.size.y >= 7 and dice % 2 == 0:
		for x: float in [w * 0.34, w * 0.66, w * 0.12]:
			if not roof.porches.any(func(p: Vector2) -> bool: return absf(p.x - x) < 38.0) and not Array(roof.dormers).any(func(d: float) -> bool: return absf(d - x) < 26.0):
				roof.ladder = roundf(x)
				break
	if dice < 3 and not plain.is_empty() and roof.look != &"raised": # ivy where the wall is bare
		roof.ivy = Vector2(maxf(plain[-1 if dice == 1 else 0] * 16.0 - 9.0, 0.0), dice % 2)
		var under := Vector2(roof.ivy.x, roof.ivy.x + Roof.pic("ivy_%d" % int(roof.ivy.y)).size.x)
		for x in roof.gaps: # (it fell with its wall)
			if x * 16.0 < under.y - 4.0 and x * 16.0 + 16.0 > under.x + 4.0:
				roof.ivy.x = -1.0
	for key: Vector3i in pieces:
		if key.z == Furnishing.Layer.THING and pieces[key]["lamp"] and (pieces[key]["data"] as Furnishing).flame == &"hearth" and r.has_point(Vector2i(key.x, key.y)):
			roof.hearths.append(pieces[key]["lamp"])
	_entities.add_child(roof)
	if gable: # a wing before the long roof beside it
		roof.position.y += 0.1
	roof.modulate.a = 1.0 - float(h["cut"])
	roof.visible = roof.modulate.a > 0.0
	(h["roofs"] as Array).append(roof)


# ---------------------------------------------------------------- keeping the weather out

const MAP := WildsGen.RECT ## tiles


## Rain, splashes, falling leaves and fog get told where the roofs are.
func _clip_weather() -> void:
	var weather := get_tree().get_first_node_in_group(&"weather")
	var ambience := _entities.get_parent().find_child("Ambience", true, false)
	for parent: Node in [weather, ambience]:
		if parent == null:
			continue
		for node in parent.get_children():
			var p := node as CPUParticles2D
			if p == null:
				continue
			var m := ShaderMaterial.new()
			m.shader = preload("res://game/home/roof_clip.gdshader")
			var strip := p.material as CanvasItemMaterial
			m.set_shader_parameter(&"frames", float(strip.particles_anim_h_frames) if strip and strip.particles_animation else 1.0)
			m.set_shader_parameter(&"map_size", Vector2(MAP.size * TILE))
			m.set_shader_parameter(&"map_from", Vector2(MAP.position * TILE))
			p.material = m
			_clips.append(m)
	_update_roof()


func _update_roof() -> void:
	var img := Image.create(MAP.size.x, MAP.size.y, false, Image.FORMAT_R8)
	_rained = -1
	for t: Vector2i in _roofed:
		if house_cut(t) <= 0.0:
			continue # (it falls on the roof)
		_rained = _house_of[t]
		for up in 4: # the walls stand nearly three tiles tall on screen
			var p := t - Vector2i(0, up)
			if MAP.has_point(p):
				img.set_pixelv(p - MAP.position, Color.WHITE)
	roof_map = img
	if _roof_tex == null:
		_roof_tex = ImageTexture.create_from_image(img)
	else:
		_roof_tex.update(img)
	for m in _clips:
		m.set_shader_parameter(&"roof", _roof_tex)
	var weather := get_tree().get_first_node_in_group(&"weather") as Weather
	if weather:
		weather.set_roof(_roof_tex, Rect2(MAP.position * TILE, MAP.size * TILE))


# ---------------------------------------------------------------- building

func tiles_of(data: Furnishing, origin: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for y in data.size.y:
		for x in data.size.x:
			out.append(origin + Vector2i(x, y))
	return out


static func _rect_of(data: Furnishing, origin: Vector2i) -> Rect2:
	return Rect2(Vector2(origin * TILE), Vector2(data.size * TILE))


## Why it can't go there ("" if it can).
func why_not(data: Furnishing, origin: Vector2i) -> String:
	var layer := data.layer
	var tiles := tiles_of(data, origin)
	for t in tiles:
		if _at[layer].has(t):
			var old: Dictionary = pieces[_at[layer][t]]
			var swap: bool = layer in [Furnishing.Layer.FLOOR, Furnishing.Layer.WALL] and old["id"] != data.id
			if not swap:
				return "TAKEN"
		match layer:
			Furnishing.Layer.HUNG:
				if not _has_face(t):
					return "NEEDS A WALL"
			Furnishing.Layer.WALL:
				if _at[Furnishing.Layer.THING].has(t):
					return "TAKEN"
				if _at[Furnishing.Layer.HUNG].has(t) and data.wall != &"wall":
					return "SOMETHING HANGS THERE"
			Furnishing.Layer.COVER:
				if t in [origin + Vector2i(0, data.size.y - 1), origin + data.size - Vector2i.ONE] and (wall_at(t) != &"" or is_solid(t)): # its posts
					return "TAKEN"
			_:
				if layer != Furnishing.Layer.FLOOR and wall_at(t) != &"":
					return "TAKEN"
	if layer in [Furnishing.Layer.HUNG, Furnishing.Layer.COVER]:
		return ""
	var rect := _rect_of(data, origin)
	var ground := get_tree().get_first_node_in_group(&"world_ground") as TileMapLayer
	if ground and not Wilds.land(get_tree()).grow(-1).encloses(Rect2i(origin, data.size)):
		return "NO ROOM"
	var fort := get_tree().get_first_node_in_group(&"fort") as Fort
	var farm := get_tree().get_first_node_in_group(&"farm_land") as FarmLand
	for t in tiles:
		if fort and fort.is_taken(t):
			return "TAKEN"
		if farm and farm.plots.has(t):
			return "A PLOT"
	if data.use == &"bridge":
		return Bridge.why_not(self, origin)
	if _is_blocked(rect):
		return "BLOCKED"
	if data.solid and layer in [Furnishing.Layer.WALL, Furnishing.Layer.THING] and data.wall != &"door" and _someone_in(rect):
		return "IN THE WAY"
	return ""


func _is_blocked(rect: Rect2) -> bool:
	var shape := RectangleShape2D.new()
	shape.size = rect.size - Vector2(3, 3)
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.transform = Transform2D(0.0, rect.get_center())
	query.collision_mask = WaterRules.SOLID
	for hit: Dictionary in _entities.get_world_2d().direct_space_state.intersect_shape(query, 12):
		if not (hit["collider"] as Node).has_meta(&"home"):
			return true
	return false


func _someone_in(rect: Rect2) -> bool:
	var room := rect.grow_individual(5, 0, 5, 5)
	for who in Coop.players(get_tree()):
		if who.lift <= 0.0 and room.has_point(who.global_position):
			return true
	for m in get_tree().get_nodes_in_group(&"monster"):
		if room.grow(3).has_point((m as Node2D).global_position):
			return true
	return false


## Puts a piece from his bag down. What it replaces (a floor, a wall) goes back into the bag.
func build(id: StringName, origin: Vector2i, turn: int = 0) -> bool:
	var data := kind(id)
	if data == null or why_not(data, origin) != "":
		return false
	var item := load(ITEM % id) as ItemData
	if _player().inventory.take(item, 1) < 1:
		return false
	var key := Vector3i(origin.x, origin.y, data.layer)
	if pieces.has(key):
		_give(pieces[key]["id"], origin)
	put(id, origin, turn)
	Coop.tell(&"home_put", [id, origin, turn])
	_thump(_rect_of(data, origin))
	return true


const YARD := 16 ## tiles
var _yards: Dictionary = {} # block of tiles -> the Node2D its pieces stand in, hidden while it is out of sight
var _sees: bool = true ## one of them is in sight
var _seen_from := Rect2()
var _due: float = 0.0


## Where a piece of that tile stands in the tree: by blocks, so that what is far away can be passed over as a whole.
func _yard(tile: Vector2i) -> Node2D:
	var key := Vector2i(floori(float(tile.x) / YARD), floori(float(tile.y) / YARD))
	if not _yards.has(key):
		var n := Node2D.new()
		n.name = "Yard_%d_%d" % [key.x, key.y]
		n.y_sort_enabled = true
		_entities.add_child(n)
		_yards[key] = n
		_seen_from = Rect2()
	return _yards[key]


func _look_over(view: Rect2) -> void:
	if view.position.distance_to(_seen_from.position) < 8.0 and view.size.is_equal_approx(_seen_from.size):
		return
	_seen_from = view
	var reach := Wilds.seen_ground(view)
	_sees = false
	for key: Vector2i in _yards:
		var on := reach.intersects(Rect2(Vector2(key * YARD * TILE), Vector2(YARD, YARD) * TILE))
		(_yards[key] as Node2D).visible = on
		_sees = _sees or on


## Sets a piece without asking (the town's house, loading, co-op).
## `fuel`: a Lamp's save_state, or null for a fire nobody has fed yet.
func put(id: StringName, origin: Vector2i, turn: int = 0, contents: Array = [], fuel: Variant = null) -> void:
	if id == &"lamp_post": # (the fire baskets of older games are hanging lanterns now)
		id = &"lantern_post"
	var data := kind(id)
	if data == null:
		return
	var layer := data.layer
	for t in tiles_of(data, origin):
		if _at[layer].has(t):
			_erase(_at[layer][t])
	var key := Vector3i(origin.x, origin.y, layer)
	var p := {"id": id, "data": data, "turn": posmod(turn, maxi(data.pics.size(), 1)), "hits": HITS, "node": null, "body": null,
		"lamp": null, "store": null, "open": false, "key": key}
	pieces[key] = p
	if noting:
		towns[key] = [id, turn]
	for t in tiles_of(data, origin):
		_at[layer][t] = key
	var rect := _rect_of(data, origin)
	if not layer in [Furnishing.Layer.HUNG, Furnishing.Layer.COVER]:
		var fort := get_tree().get_first_node_in_group(&"fort") as Fort
		if fort:
			fort.clear_ground(rect)
	var node := Node2D.new()
	p["node"] = node
	match layer:
		Furnishing.Layer.FLOOR:
			if data.use == &"bridge":
				_bridges[origin] = true
				Bridge.open(self, origin, true)
				for d in Bridge.SIDES:
					_redraw_floor(origin + d)
			node.free()
			p["node"] = null
			_redraw_floor(origin)
		Furnishing.Layer.RUG:
			node.position = rect.position
			node.draw.connect(func() -> void: _draw_flat(node, p, rect.size))
			_flat.add_child(node)
		Furnishing.Layer.WALL:
			node.position = rect.position + Vector2(0, TILE - (0.46 if data.wall == &"window" else 0.5)) # (a window's shutters lie over the wall beside it)
			node.draw.connect(func() -> void: _draw_wall(node, origin))
			_yard(origin).add_child(node)
			p["body"] = _make_body(rect)
			_dirty = true
			for t: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var beside := piece_at(origin + t, Furnishing.Layer.WALL)
				if not beside.is_empty():
					(beside["node"] as Node2D).queue_redraw()
		Furnishing.Layer.THING:
			node.position = Vector2(rect.get_center().x, rect.end.y - 1.5 if data.solid or data.use == &"pen_gate" else rect.position.y)
			node.draw.connect(func() -> void: _draw_thing(node, p, rect))
			_yard(origin).add_child(node)
			if data.use == &"scarecrow":
				var cloth := ScarecrowCloth.new()
				cloth.position = Vector2(-18, rect.end.y - node.position.y - 34.0)
				node.add_child(cloth)
			if data.use in FENCES:
				node.self_modulate = _fences.tint_now()
				_redraw_fences(origin)
			if data.use == &"fence":
				p["body"] = _make_body(rect.grow_individual(0, -5, 0, 0))
			elif data.solid:
				var pic := pic_rect(data, p["turn"])
				var w := minf(pic.size.x, rect.size.x) - 4.0
				var d := rect.size.y - 6.0
				p["body"] = _make_body(Rect2(rect.get_center().x - w / 2.0, rect.end.y - 1.0 - d, w, d))
			if data.slots > 0:
				var store := Inventory.new()
				store.size = data.slots
				store.slots.resize(data.slots)
				p["store"] = store
				_fill(store, _fitting(data, contents))
			else:
				_lost.append_array(contents.filter(func(e: Array) -> bool: return not e.is_empty()))
		Furnishing.Layer.HUNG:
			node.position = Vector2(rect.get_center().x, rect.end.y + 0.3)
			node.draw.connect(func() -> void: _draw_hung(node, p))
			_yard(origin).add_child(node)
		Furnishing.Layer.COVER:
			node.position = Vector2(rect.get_center().x, rect.end.y - 0.7)
			node.draw.connect(func() -> void: _draw_cover(node, p, rect))
			_yard(origin).add_child(node)
			var half := rect.size.x / 2.0 - 5.0
			p["body"] = _make_body(Rect2(rect.get_center() + Vector2(-half - 3, rect.size.y / 2.0 - 5), Vector2(6, 4)))
			var other := ((p["body"] as Node).get_child(0) as CollisionShape2D).duplicate() as CollisionShape2D
			other.position.x += half * 2.0
			(p["body"] as Node).add_child(other)
			_tall.append(node)
			node.set_meta(&"wide", pic_rect(data, p["turn"]).size)
			node.set_meta(&"cover", true)
	_light_up(p, origin, fuel)
	if layer == Furnishing.Layer.THING and not data.pics.is_empty() and pic_rect(data, p["turn"]).size.y >= TALL and data.use != &"lantern" and data.flame == &"":
		_tall.append(node)
		node.set_meta(&"wide", pic_rect(data, p["turn"]).size)
	if layer == Furnishing.Layer.THING and not _dirty and _indoor.has(origin) and house_cut(origin) <= 0.0:
		node.visible = false
	changed.emit()


## The piece's fire, if its picture has one.
func _light_up(p: Dictionary, origin: Vector2i, fuel: Variant) -> void:
	var data: Furnishing = p["data"]
	var spots := flames_of(data, p["turn"])
	if data.light <= 0.0 or (spots.is_empty() and data.flame != &""):
		return
	var key := Vector3i(origin.x, origin.y, data.layer)
	var rect := _rect_of(data, origin)
	var lamp: Lamp = HangingLantern.new() if data.use == &"lantern" else Lamp.new()
	lamp.radius = data.light
	lamp.fire = data.fire
	lamp.stands_at = rect.get_center() + (Vector2(0, 16) if data.layer == Furnishing.Layer.HUNG else Vector2.ZERO) # (on a wall: the ground in front of it)
	lamp.day = 0.35 if data.fire else 0.12
	lamp.rest_radius = 40.0 if data.rest else 0.0
	lamp.flame = data.flame
	lamp.fuel_slots = data.fuel_slots
	lamp.thrift = data.thrift
	lamp.title = _name_of(p["id"])
	var corner := _corner(p, rect)
	var middle := Vector2.ZERO
	for at in spots:
		middle += corner + at
	if data.use == &"lantern":
		(lamp as HangingLantern).hook = corner + HangingLantern.hook_of(pic_rect(data, p["turn"]).size.x, pic_flipped(data, p["turn"]))
		lamp.stands_at = rect.get_center()
	lamp.position = (middle / spots.size() if not spots.is_empty() else data.light_at) - Vector2(0, 3)
	for at in spots:
		lamp.flames.append(corner + at - lamp.position)
	lamp.tell = func() -> void: Coop.tell(&"home_fuel", [key, lamp.save_state()])
	if data.use == &"cook":
		var pic := pic_name(data, p["turn"])
		var from := corner - lamp.position
		lamp.glow_pic = _map[pic + "_glow"]
		lamp.glow_at = from
		var cooker := Cooker.new()
		cooker.kinds = [&"pot", &"oven", &"spit"]
		cooker.advanced = true
		cooker.fire = lamp
		cooker.pot_pic = _map[pic + "_pot"]
		cooker.roast_pic = _map[pic + "_roast"]
		cooker.pics_at = from
		for kind_: String in _cooks[pic]:
			cooker.spots[StringName(kind_)] = from + Vector2(_cooks[pic][kind_][0], _cooks[pic][kind_][1])
		cooker.tell = lamp.tell
		lamp.cooker = cooker
		lamp.add_child(cooker)
	(p["node"] as Node2D).add_child(lamp)
	p["lamp"] = lamp
	if fuel is Dictionary:
		lamp.load_state(fuel)


## Where a picture's flames stand, from its top left corner as it is turned.
func flames_of(data: Furnishing, turn: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	if data.pics.is_empty():
		return out
	for at: Array in _fires.get(pic_name(data, turn), []):
		var x := float(at[0])
		if pic_flipped(data, turn):
			x = pic_rect(data, turn).size.x - 1.0 - x
		out.append(Vector2(x + 0.5, float(at[1]) + 1.0))
	return out


## The top left corner of a standing or hanging piece's picture, from its node.
func _corner(p: Dictionary, rect: Rect2) -> Vector2:
	var size := pic_rect(p["data"], p["turn"]).size
	if (p["data"] as Furnishing).layer == Furnishing.Layer.HUNG:
		return Vector2(-size.x / 2.0, -HANG - size.y / 2.0).round()
	return Vector2(roundf(-size.x / 2.0), roundf(rect.end.y - (p["node"] as Node2D).position.y - size.y))


## Only what a shelf takes; the rest is kept aside (_find_places).
func _fitting(data: Furnishing, contents: Array) -> Array:
	var out: Array = []
	for i in contents.size():
		var e: Array = contents[i]
		var item := SaveGame.resource(String(e[0])) as ItemData if not e.is_empty() else null
		if item and (i >= data.slots or (data.shelf != &"" and item.shelf != data.shelf)):
			_lost.append(e)
			e = []
		out.append(e)
	return out


## What an older game kept in barrels, crates or among the books goes into the chests, else into his bag.
func _find_places() -> void:
	for e: Array in _lost:
		var item := SaveGame.resource(String(e[0])) as ItemData
		if item == null:
			continue
		var left := int(e[1])
		for key: Vector3i in pieces:
			if left > 0 and (pieces[key]["data"] as Furnishing).slots > 0 and (pieces[key]["data"] as Furnishing).shelf == &"" and TownPlan.owner_at(Vector2i(key.x, key.y)) == &"":
				left = (pieces[key]["store"] as Inventory).add(item, left)
		if left > 0:
			left = _player().inventory.add(item, left)
	_lost.clear()


## Takes a piece away again, into his bag. False if it holds something, or the wall has things on it.
func take_away(key: Vector3i, give: bool = true) -> bool:
	if not pieces.has(key):
		return false
	var p: Dictionary = pieces[key]
	if give:
		var store := p["store"] as Inventory
		if store and store.slots.any(func(s: ItemStack) -> bool: return not s.is_empty()):
			return false
		if p["lamp"] and (p["lamp"] as Lamp).cooker and not (p["lamp"] as Lamp).cooker.is_empty():
			return false # something is on the fire
		if (p["data"] as Furnishing).use == &"bridge" and _at[Furnishing.Layer.THING].has(Vector2i(key.x, key.y)):
			return false # something stands on it
		if key.z == Furnishing.Layer.WALL and _at[Furnishing.Layer.HUNG].has(Vector2i(key.x, key.y)):
			return false
		_give(p["id"], Vector2i(key.x, key.y))
		if p["lamp"]: # the fuel that hadn't caught yet
			for i in range(1, (p["lamp"] as Lamp).fuel.size()):
				_player().inventory.add((p["lamp"] as Lamp).fuel[i], 1)
		Coop.tell(&"home_gone", [key])
	_thump(_rect_of(p["data"], Vector2i(key.x, key.y)))
	_erase(key)
	return true


func _erase(key: Vector3i) -> void:
	var p: Dictionary = pieces[key]
	if key.z == Furnishing.Layer.WALL and _roofed.has(Vector2i(key.x, key.y)):
		var t := Vector2i(key.x, key.y)
		_holes[t] = [(p["data"] as Furnishing).look, wall_at(t), _half_stood(t) if wall_at(t) == &"door" else -1]
	pieces.erase(key)
	for t in tiles_of(p["data"], Vector2i(key.x, key.y)):
		_at[key.z].erase(t)
	if (p["data"] as Furnishing).use == &"bridge":
		_bridges.erase(Vector2i(key.x, key.y))
		Bridge.open(self, Vector2i(key.x, key.y), false)
		for d in Bridge.SIDES:
			_redraw_floor(Vector2i(key.x, key.y) + d)
	if _panel and _panel.key == key:
		_panel.close()
	if p["node"]:
		_faded.erase(p["node"])
		(p["node"] as Node2D).hide()
		(p["node"] as Node).queue_free()
	if p["body"]:
		(p["body"] as Node).queue_free()
	if p["store"]:
		(p["store"] as Node).free()
	if key.z == Furnishing.Layer.FLOOR:
		_redraw_floor(Vector2i(key.x, key.y))
	elif key.z == Furnishing.Layer.WALL:
		_dirty = true
	elif (p["data"] as Furnishing).use in FENCES:
		_redraw_fences(Vector2i(key.x, key.y))
	changed.emit()


const SCARES := 130.0 ## px a scarecrow keeps crows away
const FENCES: Array[StringName] = [&"fence", &"pen_gate"]


## Is there a scarecrow near enough to keep the crows off?
static func scared(tree: SceneTree, at: Vector2) -> bool:
	var home := tree.get_first_node_in_group(&"home") as Home
	return home != null and home.pieces.values().any(func(p: Dictionary) -> bool:
		return p["id"] == &"scarecrow" and Vector2(p["key"].x * 16 + 8, p["key"].y * 16 + 8).distance_to(at) < SCARES)


func _fence_at(t: Vector2i) -> bool:
	var p := piece_at(t, Furnishing.Layer.THING)
	return not p.is_empty() and (p["data"] as Furnishing).use in FENCES


func _redraw_fences(at: Vector2i) -> void:
	for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		for far: int in [1, 2]: # (logs reach over two tiles)
			if _fence_at(at + d * far):
				(piece_at(at + d * far, Furnishing.Layer.THING)["node"] as Node2D).queue_redraw()


## Fences and gates: FenceArt; walls of stone and wattle here.
func _draw_fence(ci: Node2D, p: Dictionary, t: Vector2i) -> void:
	if p["id"] in WOVEN:
		_draw_field_wall(ci, p["id"], t, 1.0, [_fence_at(t + Vector2i.LEFT), _fence_at(t + Vector2i.RIGHT), _fence_at(t + Vector2i.UP), _fence_at(t + Vector2i.DOWN)])
	else:
		_fences.draw(ci, p, t)


## The picture a piece has at this time of the year, if it has one of its own (an apple tree, snow on a barn).
func _in_season(pic: String) -> String:
	var now := Seasons.now(get_tree())
	if now == null:
		return pic
	var id := "winter" if now.id == &"long_dusk" and pic == "apple_tree" else String(now.id)
	return "%s_%s" % [pic, id] if _map.has("%s_%s" % [pic, id]) else pic


var _drawn_in: SeasonData


## The season's pictures, when the season has turned.
func _turn_seasons() -> void:
	var now := Seasons.now(get_tree())
	if now == _drawn_in:
		return
	_drawn_in = now
	for p: Dictionary in pieces.values():
		var data: Furnishing = p["data"]
		if data.layer == Furnishing.Layer.THING and is_instance_valid(p["node"]) and (data.use in FENCES or not data.pics.is_empty() and _map.has(pic_name(data, p["turn"]) + "_winter")):
			(p["node"] as Node2D).queue_redraw()
		elif data.wall == &"window":
			(p["node"] as Node2D).queue_redraw()


## Light behind the windows from dusk till people are in bed.
func _light_windows() -> void:
	var clock := get_node(^"/root/GameClock")
	var want := clampf(float(clock.call(&"darkness")) * 2.0 - 0.3, 0.0, 1.0)
	var split: Vector3i = clock.get(&"segments")
	var into := (float(clock.get(&"elapsed")) / CLOCK.SEGMENT_SECONDS - split.x - split.y) / maxf(float(split.z), 1.0) # how much of the night is gone
	if into > 0.35:
		want *= clampf((0.5 - into) / 0.15, 0.0, 1.0)
	want = roundf(want * 10.0) / 10.0
	if want == window_light:
		return
	window_light = want
	for h: Dictionary in houses:
		for r: Roof in h["roofs"]:
			r.glow = want
	lit_windows.clear()
	for p: Dictionary in pieces.values():
		if (p["data"] as Furnishing).wall == &"window":
			lit_windows.append((p["node"] as Node2D).global_position + Vector2(8, -20))
			(p["node"] as Node2D).queue_redraw()


const WOVEN: Array[StringName] = [&"field_wall", &"wattle"] ## fences drawn from pictures: "_0".. for a stretch across, "_up" for one that runs away from us


## A dry-stone wall or a wattle fence: what runs north first, then its face, whose pictures go on from tile to tile.
func _draw_field_wall(ci: Node2D, id: StringName, t: Vector2i, foot: float, sides: Array) -> void:
	var stone := id == &"field_wall"
	var high := (_map["%s_0" % id] as Rect2).size.y
	var up := "field_wall_up_%d" % posmod(t.y, 2) if stone else "wattle_up"
	var half := 5.0 if stone else 2.0
	if sides[2]:
		ci.draw_rect(Rect2(-half - 1, foot - 15, half * 2 + 3, 15), Color(0, 0, 0, 0.16))
		_pic(ci, _in_season(up), Vector2(-half, foot - high - 15 + (0.0 if stone else 1.0)))
	var from := -8.0 if sides[0] else -half - 1.0
	var to := 8.0 if sides[1] else half + 1.0
	if not (sides[0] or sides[1]) and sides[2] and sides[3]:
		return # (only its top shows: the next piece south stands before its face)
	ci.draw_rect(Rect2(from, foot - 1, to - from, 2), Color(0, 0, 0, 0.2))
	var n := posmod(t.x, 2) + (posmod(floori(t.x / 2.0) * 7 + t.y * 3, 2) * 2 if stone else 0)
	var r: Rect2 = _map[_in_season("%s_%d" % [id, n])]
	ci.draw_texture_rect_region(_art, Rect2(from, foot - high, to - from, high), Rect2(r.position + Vector2(from + 8.0, 0), Vector2(to - from, high)))
	for free: Array in [[sides[0], from], [sides[1], to - 1.0]]: # an end is an end, not a cut
		if not free[0]:
			ci.draw_rect(Rect2(free[1], foot - high + 1, 1, high - 1), Color("1a100a"))


func clear() -> void:
	for key: Vector3i in pieces.keys():
		_erase(key)
	_holes.clear()


func _give(id: StringName, tile: Vector2i) -> void:
	var item := load(ITEM % id) as ItemData
	if _player().inventory.has_room(item, 1):
		_player().inventory.add(item, 1)
		return
	var pickup := ItemPickup.new()
	pickup.item = item
	pickup.position = Vector2(tile * TILE) + Vector2(8, 24)
	_entities.add_child(pickup)


## Lays something on the ground.
func _drop(item: ItemData, n: int, at: Vector2) -> void:
	for i in n:
		var pickup := ItemPickup.new()
		pickup.item = item
		pickup.position = at + Vector2(i * 5, 16)
		_entities.add_child(pickup)


func _make_body(rect: Rect2) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.set_meta(&"home", true)
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = rect.size
	shape.shape = box
	shape.position = rect.get_center()
	body.add_child(shape)
	body.visible = false # (nothing to paint)
	_entities.add_child(body)
	return body


# ---------------------------------------------------------------- his hands

func _held() -> Furnishing:
	var player := _player()
	if player == null or player.talking or player.is_knocked_out() or player.in_boat() or player.is_riding() or player.combat_stance or player.on_boards:
		return null
	var item := player.inventory.selected_item()
	return item.furnishing if item else null


## A click: puts the piece in his hand down, or opens the chest he clicked (group clickable).
func click_at(world: Vector2) -> bool:
	var data := _held()
	if data:
		_plan = _plan_at(data, world)
		if _plan["why"] == "":
			build(data.id, _plan["tile"], _turn)
			_row = true
			_ghost.queue_redraw()
		else:
			_sound(&"tool_clink", world)
		return true
	var key := _use_under(world)
	if key == Vector3i.MAX:
		return false
	var item := _player().inventory.selected_item()
	var store := pieces[key]["store"] as Inventory
	if item and item.tool == &"axe" and (store == null or store.slots.all(func(s: ItemStack) -> bool: return s.is_empty())):
		return false # the axe is for taking it away
	return use(key)


## Right click turns the piece in his hand.
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"attack_heavy") and not Coop.busy:
		var data := _held()
		if data and data.pics.size() > 1:
			_turn = (_turn + 1) % data.pics.size()
			_ghost.queue_redraw()
			get_viewport().set_input_as_handled()


func _plan_at(data: Furnishing, world: Vector2) -> Dictionary:
	var t := tile_at(world)
	if data.layer == Furnishing.Layer.HUNG:
		for down in 3: # pointing at the wall's face: the wall stands below it
			if _has_face(t + Vector2i(0, down)):
				t.y += down
				break
	var origin := t - Vector2i((data.size.x - 1) / 2, data.size.y - 1 if data.layer in [Furnishing.Layer.THING, Furnishing.Layer.COVER] else (data.size.y - 1) / 2)
	var why := why_not(data, origin)
	if why == "" and _rect_of(data, origin).get_center().distance_to(_player().global_position) > REACH:
		why = "TOO FAR"
	return {"id": data.id, "tile": origin, "why": why}


func _on_tool_used(item: ItemData, at: Vector2) -> void:
	var tile := tile_at(at)
	var layers := _layers_for(item.tool, tile)
	if not layers.is_empty():
		strike(tile, layers)
	elif item.tool == &"axe" and (wall_at(tile) != &"" or takes(&"pickaxe", tile)):
		_refuse(tile, "I need a pickaxe for walls.")


## What on the tile each tool takes down: the pickaxe walls, windows and doors (the fields' stone walls, too), the shovel floors and rugs, the axe all else.
func _layers_for(tool_: StringName, tile: Vector2i) -> Array[int]:
	var out: Array[int] = []
	match tool_:
		&"axe":
			out = [Furnishing.Layer.THING, Furnishing.Layer.HUNG, Furnishing.Layer.COVER]
			if is_bridge(tile):
				out.append(Furnishing.Layer.FLOOR)
		&"pickaxe":
			out = [Furnishing.Layer.THING, Furnishing.Layer.WALL]
		&"shovel":
			out = [Furnishing.Layer.RUG, Furnishing.Layer.FLOOR]
	return out.filter(func(layer: int) -> bool: return _at[layer].has(tile) and (layer != Furnishing.Layer.THING or (pieces[_at[layer][tile]]["id"] == &"field_wall") == (tool_ == &"pickaxe")))


func takes(tool_: StringName, tile: Vector2i) -> bool:
	return not _layers_for(tool_, tile).is_empty()


var _said_at: int = -10000


## It rings and stays; he says why, now and then.
func _refuse(tile: Vector2i, why: String) -> void:
	_sound(&"tool_clink", Vector2(tile * TILE) + Vector2(8, 8))
	if Time.get_ticks_msec() - _said_at > 6000:
		_said_at = Time.get_ticks_msec()
		SpeechBubble.say(_player(), why, 60.0, 2.0)


## A stroke at a tile: the first of the layers that has something there. True if it hit.
func strike(tile: Vector2i, layers: Array) -> bool:
	for layer: int in layers:
		if not _at[layer].has(tile):
			continue
		var key: Vector3i = _at[layer][tile]
		var p: Dictionary = pieces[key]
		p["hits"] = int(p["hits"]) - 1
		var at := Vector2(tile * TILE) + Vector2(8, 8)
		var node := p["node"] as Node2D
		if node:
			var x: float = node.get_meta(&"x", node.position.x)
			node.set_meta(&"x", x)
			var t := node.create_tween()
			t.tween_property(node, ^"position:x", x + 1.0, 0.04)
			t.tween_property(node, ^"position:x", x - 1.0, 0.05)
			t.tween_property(node, ^"position:x", x, 0.05)
		var wall: bool = layer == Furnishing.Layer.WALL or p["id"] == &"field_wall"
		var hard: bool = wall and ((p["data"] as Furnishing).look in [&"stone", &"ashlar"] or p["id"] == &"field_wall")
		if wall:
			_chips(at, hard)
		if int(p["hits"]) <= 0 and wall and _at[Furnishing.Layer.HUNG].has(tile):
			take_away(_at[Furnishing.Layer.HUNG][tile]) # what hangs on it comes off first
		if int(p["hits"]) > 0:
			_sound(&"pick_hit" if hard else &"trunk_knock" if wall else &"axe_chop", at)
		elif take_away(key):
			if wall:
				_sound(&"rock_break" if hard else &"wood_break", at)
		else:
			p["hits"] = 1
			_sound(&"tool_clink", at) # it isn't empty
		return true
	return false


func interact(_at_point: Vector2) -> bool:
	var player := _player()
	if player.on_boards:
		return false
	for panel: StationPanel in [_panel, _kitchen]:
		if panel and panel.visible:
			panel.close()
			return true
	var key := _use_near(player.global_position)
	return key != Vector3i.MAX and use(key)


func handle_item_use(_slot: int, _at_point: Vector2) -> StringName:
	return &""


# ---------------------------------------------------------------- storing things

## Does F do something at that piece?
static func _is_useful(p: Dictionary) -> bool:
	return p["store"] != null or not (p["data"] as Furnishing).use in [&"", &"fence", &"pen_gate", &"scarecrow"] or p["lamp"] != null


## Not through a wall: what is in a house is for those who are in it.
func _is_with(at: Vector2, key: Vector3i) -> bool:
	var t := Vector2i(key.x, key.y)
	return not _indoor.has(t) or _house_of.get(t) == _house_of.get(tile_at(at))


func _use_near(at: Vector2) -> Vector3i:
	var best := Vector3i.MAX
	var near := HANDS
	for layer: int in [Furnishing.Layer.THING, Furnishing.Layer.HUNG]:
		for y in range(-3, 3):
			for x in range(-3, 4):
				var key: Vector3i = _at[layer].get(tile_at(at) + Vector2i(x, y), Vector3i.MAX)
				if key == Vector3i.MAX or not _is_useful(pieces[key]) or not _is_with(at, key):
					continue
				var r := _rect_of(pieces[key]["data"], Vector2i(key.x, key.y))
				var d := at.distance_to(at.clamp(r.position, r.end)) + 0.1 * at.distance_to(r.get_center())
				if layer == Furnishing.Layer.HUNG:
					d += 3.0 # what stands there comes first
				if d < near - 10.0:
					near = d + 10.0
					best = key
	return best


func _use_under(world: Vector2) -> Vector3i:
	var at := _player().global_position
	for layer: int in [Furnishing.Layer.THING, Furnishing.Layer.HUNG]:
		for y in 5:
			var key: Vector3i = _at[layer].get(tile_at(world) + Vector2i(0, y), Vector3i.MAX)
			if key == Vector3i.MAX or not _is_useful(pieces[key]) or not _is_with(at, key):
				continue
			var p: Dictionary = pieces[key]
			var r := _rect_of(p["data"], Vector2i(key.x, key.y))
			var pic := pic_rect(p["data"], p["turn"])
			var drawn := Rect2((p["node"] as Node2D).position + _corner(p, r), pic.size).grow_individual(0, 8, 0, 0)
			if drawn.has_point(world) and at.distance_to(at.clamp(r.position, r.end)) < HANDS:
				return key
	return Vector3i.MAX


## F or a click at a piece.
func use(key: Vector3i) -> bool:
	var p: Dictionary = pieces[key]
	if p["store"]:
		return open_store(key)
	match (p["data"] as Furnishing).use:
		&"sleep", &"sit":
			return _player().rest.take(key)
		&"animals", &"feed", &"water": # a house or trough of the farm animals
			return (get_tree().get_first_node_in_group(&"livestock") as Livestock).use_piece(key)
		&"conquest": # a match to watch, or his own figurines
			var club := ConquestClub.of(get_tree())
			return club != null and club.tables.use(key)
		&"prepare":
			_kitchen.open_kitchen(p["node"], null, true)
			return true
		&"cook":
			_kitchen.open_kitchen(p["node"], (p["lamp"] as Lamp).cooker, true)
			return true
		_ when (p["data"] as Furnishing).use in Deeds.USES:
			return Deeds.at(self, key, p)
	return (p["lamp"] as Lamp).open_panel(true)


# ---------------------------------------------------------------- chairs and beds (RestPose)

func seat_facing(key: Vector3i, i: int = 0) -> StringName:
	var p: Dictionary = pieces[key]
	if (p["data"] as Furnishing).use == &"conquest": # one on each side of the board
		return &"east" if i == 0 else &"west"
	var side := pic_flipped(p["data"], p["turn"])
	match pic_name(p["data"], p["turn"]):
		"chair_side":
			return &"west" if side else &"east"
		"chair_back":
			return &"north"
	return &"south"


## Where someone's feet are on place `i` of a seat or bed: just in front of it, or behind a chair whose back is
## to us, so the right one covers the other.
func place_at(key: Vector3i, i: int) -> Vector2:
	var p: Dictionary = pieces[key]
	var data: Furnishing = p["data"]
	var node := p["node"] as Node2D
	if data.use == &"sleep":
		return node.position + Vector2(data.places[i].x - pic_rect(data, p["turn"]).size.x / 2.0, -14.0)
	return node.position + Vector2(data.places[i].x, -2.0 if seat_facing(key, i) == &"north" else 1.6)


## Who sits or lies there (or null).
func sitter(key: Vector3i, i: int) -> Player:
	for who in Coop.players(get_tree()):
		if who.rest.key == key and who.rest.place == i:
			return who
	for who in get_tree().get_nodes_in_group(&"townsfolk"):
		if (who as Player).rest.key == key and (who as Player).rest.place == i:
			return who as Player
	return null


## Those in a bed: head on the pillow, eyes shut, the blanket over the rest.
func _draw_sleepers(ci: Node2D, p: Dictionary, corner: Vector2) -> void:
	var data: Furnishing = p["data"]
	var key: Vector3i = p["key"]
	var anyone := false
	for i in data.places.size():
		var who := sitter(key, i)
		if who == null:
			continue
		anyone = true
		var breath := 1.0 if sin(Time.get_ticks_msec() / 1000.0 * 1.9) > 0.35 else 0.0
		var head := corner + data.places[i]
		var above := data.places.size() > i and data.places[i].y < data.blanket - 10.0 # the upper one of two bunks: a blanket of his own, and nothing of him hangs down
		var tall := 25.0 if data.id == &"bunk_bed" else 30.0
		for tex: Texture2D in who.asleep_pictures():
			var fine := tex.get_width() / 48.0 # (a hunter's is drawn finer, his eyes shut in it)
			ci.draw_texture_rect_region(tex, Rect2(head - Vector2(24, 17), Vector2(48, tall)), Rect2(0, 0, 48 * fine, tall * fine))
		for x: int in ([-3, 0] if who.has_meta(&"abed") else []): # shut eyes
			ci.draw_rect(Rect2(head + Vector2(x, 2), Vector2(1, 1)), Color("e9d0b8"))
		if breath > 0.0:
			ci.draw_rect(Rect2(head + Vector2(-9, 9), Vector2(18, 1)), Color(1, 1, 1, 0.25))
		if above:
			var up := pic_rect(data, p["turn"])
			ci.draw_texture_rect_region(_art, Rect2(corner + Vector2(0, data.places[i].y + 1.0), Vector2(up.size.x, 9)), Rect2(up.position + Vector2(0, data.places[i].y + 1.0), Vector2(up.size.x, 9)))
	if anyone:
		var r := pic_rect(data, p["turn"])
		ci.draw_texture_rect_region(_art, Rect2(corner + Vector2(0, data.blanket), Vector2(r.size.x, r.size.y - data.blanket)),
			Rect2(r.position + Vector2(0, data.blanket), Vector2(r.size.x, r.size.y - data.blanket)))


# ---------------------------------------------------------------- chests and shelves

func open_store(key: Vector3i) -> bool:
	var p: Dictionary = pieces.get(key, {})
	if p.is_empty() or p["store"] == null:
		return false
	if bool(p.get("busy", false)): # another player has his hands in it
		_sound(&"tool_clink", _rect_of(p["data"], Vector2i(key.x, key.y)).get_center())
		return true
	_panel.open_store(key, p["node"], p["store"], _name_of(p["id"]))
	set_open(key, true)
	Coop.tell(&"home_open", [key, true])
	return true


func set_open(key: Vector3i, on: bool) -> void:
	if pieces.has(key):
		pieces[key]["open"] = on
		(pieces[key]["node"] as Node2D).queue_redraw()
		_sound(&"trunk_knock", (pieces[key]["node"] as Node2D).position)


## StoragePanel: he closed it. What is in it now is everyone's.
func store_closed(key: Vector3i) -> void:
	set_open(key, false)
	Coop.tell(&"home_open", [key, false])


func store_changed(key: Vector3i) -> void:
	if pieces.has(key):
		(pieces[key]["node"] as Node2D).queue_redraw() # a shelf shows what is on it
		Coop.tell(&"home_store", [key, _contents(pieces[key]["store"])])


func _contents(store: Inventory) -> Array:
	return store.save_state()["slots"] if store else []


func _fill(store: Inventory, contents: Array) -> void:
	for i in store.slots.size():
		if store.slots[i] == null:
			store.slots[i] = ItemStack.new()
	if not contents.is_empty():
		store.load_state({"slots": contents})


func _name_of(id: StringName) -> String:
	return (load(ITEM % id) as ItemData).display_name.to_upper()


# ---------------------------------------------------------------- every frame

func _process(delta: float) -> void:
	_cover_boats()
	_settle()
	var player := _player()
	if player == null:
		return
	var view := get_viewport().get_canvas_transform().affine_inverse() * get_viewport().get_visible_rect()
	for m in _clips:
		m.set_shader_parameter(&"view", Vector4(view.position.x, view.position.y, view.size.x, view.size.y))
	_look_over(view)
	var data := _held()
	_due += delta
	if not _sees and data == null and _due < 0.25: # no house anywhere near
		return
	delta = _due
	_due = 0.0
	var before := _plan
	if data == null or Coop.is_paused(get_tree()):
		_plan = {}
		_row = false
	else:
		if not before.is_empty() and before["id"] != data.id:
			_turn = 0
		_plan = _plan_at(data, _entities.get_global_mouse_position())
		if _row and Input.is_action_pressed(&"attack"):
			if _plan["why"] == "" and data.layer in [Furnishing.Layer.FLOOR, Furnishing.Layer.WALL]:
				build(data.id, _plan["tile"], _turn)
		else:
			_row = false
	if before != _plan:
		_ghost.queue_redraw()
	var busy := player.on_boards or player.is_riding() or data or player.is_resting() or get_tree().get_nodes_in_group(&"station_panel").any(
		func(n: Node) -> bool: return (n as Control).visible)
	var town := get_tree().get_first_node_in_group(&"settlement") as Settlement
	busy = busy or town != null and town.faced(player) != null # (F is a word with the one before him)
	var near := Vector3i.MAX if busy else _use_near(player.global_position)
	if near != _near_use:
		_near_use = near
		_hint.queue_redraw()
	_open_doors(int(Engine.get_process_frames() % 4))
	_cut_walls(player, delta)
	_fade_tall(player, delta)
	_turn_seasons()
	_light_windows()
	_fences.update(player, delta)


const TALL := 42.0 ## px: pieces of the yard as high as this turn see-through over whoever stands behind them
var _tall: Array[Node2D] = []
var _fences := FenceArt.new(self)


func _fade_tall(player: Player, delta: float) -> void:
	var at := player.global_position
	for i in range(_tall.size() - 1, -1, -1):
		var n := _tall[i]
		if not is_instance_valid(n):
			_tall.remove_at(i)
			continue
		var away := at - n.position
		var size: Vector2 = n.get_meta(&"wide")
		var hides := absf(away.x) < size.x / 2.0 - 2.0 and away.y < (-9.0 if n.has_meta(&"cover") else -2.0) and away.y > -size.y + 6.0
		var want := 0.45 if hides and not player.is_flying() else 1.0
		if n.modulate.a != want:
			n.modulate.a = move_toward(n.modulate.a, maxf(want, 0.0) if not n.has_meta(&"cover") or want == 1.0 else 0.3, delta * 3.0)


## Doors stand open while someone is by them. Every fourth of them a frame (all at once was a hitch), or all (-1).
func _open_doors(turn: int = -1) -> void:
	var n := 0
	for t: Vector2i in _doors:
		n += 1
		if turn >= 0 and n % 4 != turn or wall_at(t) != &"door":
			continue
		var p := piece_at(t, Furnishing.Layer.WALL)
		var middle := Vector2(t * TILE) + Vector2(8, 8)
		var mate := _door_half(t)
		if mate != 2:
			middle.x += 8.0 if mate == 0 else -8.0
		var open := false
		for who in Coop.players(get_tree()):
			open = open or (who.lift <= 0.0 and not who.is_flying() and who.global_position.distance_to(middle) < DOOR)
		for who in get_tree().get_nodes_in_group(&"townsfolk"):
			open = open or (who as Node2D).global_position.distance_to(middle) < DOOR
		if open != bool(p["open"]):
			p["open"] = open
			((p["body"] as Node).get_child(0) as CollisionShape2D).set_deferred(&"disabled", open)
			(p["node"] as Node2D).queue_redraw()
			_sound(&"trunk_knock", middle)


## Cuts the walls on our side down while he is indoors (or right behind them), and makes others that hide him
## see-through.
func _cut_walls(player: Player, delta: float) -> void:
	var here := tile_at(player.global_position)
	var inside: int = -1
	if not player.on_boards and not player.is_flying() and (_indoor.has(here) or _front.has(here)):
		inside = _house_of.get(here, -1)
	elif not player.on_boards and not player.is_flying() and _holes.has(here):
		inside = _house_of.get(here, -1)
	_cut = 0.0
	for i in houses.size():
		var h := houses[i]
		var cut := move_toward(h["cut"], 1.0 if i == inside else 0.0, delta * 6.0)
		_cut = maxf(_cut, cut)
		if cut != float(h["cut"]):
			if (cut > 0.0) != (float(h["cut"]) > 0.0):
				h["cut"] = cut
				_show_inside(h)
			h["cut"] = cut
			for t: Vector2i in h["fronts"]:
				var p := piece_at(t, Furnishing.Layer.WALL)
				if not p.is_empty():
					(p["node"] as Node2D).queue_redraw()
				if _at[Furnishing.Layer.HUNG].has(t):
					(pieces[_at[Furnishing.Layer.HUNG][t]]["node"] as Node2D).modulate.a = 1.0 - cut
		for r: Roof in h["roofs"]: # it lets him be seen behind it, and opens for him inside
			var behind := i != inside and not player.is_flying() and player.global_position.y < r.tiles.position.y * 16.0 + 3.0 \
				and r.covers().grow_individual(-2, -6, -2, 0).has_point(player.global_position - Vector2(0, 8.0 + player.lift))
			var want_a := 0.0 if i == inside else (0.42 if behind else 1.0)
			if r.modulate.a != want_a:
				r.modulate.a = move_toward(r.modulate.a, want_a, delta * 5.0)
				r.visible = r.modulate.a > 0.0
	if _rained != inside:
		_update_roof()
		_rained = inside
	var want := {}
	if not player.on_boards:
		var at := player.global_position
		for y in range(0, 4):
			for x in range(-1, 2):
				var t := here + Vector2i(x, y)
				var top := float(t.y * TILE)
				if at.y > top + 1.0 or at.y < top - WALL - 16.0 or _front.has(t):
					continue
				if wall_at(t) != &"":
					want[piece_at(t, Furnishing.Layer.WALL)["node"]] = true
					if _at[Furnishing.Layer.HUNG].has(t):
						want[pieces[_at[Furnishing.Layer.HUNG][t]]["node"]] = true
	for n: Node2D in _faded.keys():
		if not want.has(n):
			n.modulate.a = move_toward(n.modulate.a, 1.0, 0.08)
			if n.modulate.a >= 1.0:
				_faded.erase(n)
	for n: Node2D in want:
		n.modulate.a = move_toward(n.modulate.a, 0.4, 0.08)
		_faded[n] = true


# ---------------------------------------------------------------- drawing

func _pic(ci: CanvasItem, name_: String, at: Vector2, flip: bool = false, tint: Color = Color.WHITE) -> void:
	var r: Rect2 = _map[name_]
	ci.draw_texture_rect_region(_art, Rect2(at, Vector2(-r.size.x if flip else r.size.x, r.size.y)), r, tint)


## Only the lowest `rows` of a picture.
func _pic_foot(ci: CanvasItem, name_: String, at: Vector2, rows: float, flip: bool = false) -> void:
	var r: Rect2 = _map[name_]
	rows = minf(rows, r.size.y)
	ci.draw_texture_rect_region(_art, Rect2(at, Vector2(-r.size.x if flip else r.size.x, rows)),
		Rect2(r.position + Vector2(0, r.size.y - rows), Vector2(r.size.x, rows)))


func pic_name(data: Furnishing, turn: int) -> String:
	return data.pics[posmod(turn, data.pics.size())].get_slice(":", 0)


func pic_flipped(data: Furnishing, turn: int) -> bool:
	return data.pics.size() > 0 and data.pics[posmod(turn, data.pics.size())].ends_with(":flip")


func pic_rect(data: Furnishing, turn: int) -> Rect2:
	return _map[pic_name(data, turn)]


static func _variant(t: Vector2i) -> int:
	return posmod(t.x * 5 + t.y * 3 + (t.x * t.y) % 3, 4)


func _redraw_floor(tile: Vector2i) -> void:
	var block := Vector2i(floori(tile.x / 8.0), floori(tile.y / 8.0))
	if not _floor_parts.has(block):
		var n := Node2D.new()
		n.draw.connect(_draw_floor.bind(n, block))
		_flat.add_child(n)
		_flat.move_child(n, 0)
		_floor_parts[block] = n
	(_floor_parts[block] as Node2D).queue_redraw()


func _draw_floor(ci: Node2D, block: Vector2i) -> void:
	for y in 8:
		for x in 8:
			var t := block * 8 + Vector2i(x, y)
			var p := piece_at(t, Furnishing.Layer.FLOOR)
			if is_bridge(t):
				Bridge.draw(ci, self, t, Vector2(t * TILE))
			elif not p.is_empty():
				var whole: Rect2 = _map[(p["data"] as Furnishing).pics[0]]
				ci.draw_texture_rect_region(_art, Rect2(t * TILE, Vector2(TILE, TILE)), Rect2(whole.position + Vector2(posmod(t.x, 8), posmod(t.y, 8)) * TILE, Vector2(TILE, TILE)))


func _draw_flat(ci: Node2D, p: Dictionary, room: Vector2) -> void:
	var r := pic_rect(p["data"], p["turn"])
	_pic(ci, pic_name(p["data"], p["turn"]), ((room - r.size) / 2.0).round(), pic_flipped(p["data"], p["turn"]))


func _draw_thing(ci: Node2D, p: Dictionary, rect: Rect2) -> void:
	var data: Furnishing = p["data"]
	if data.use in FENCES:
		_draw_fence(ci, p, Vector2i(p["key"].x, p["key"].y))
		return
	if data.use == &"scarecrow":
		ci.draw_rect(Rect2(-5, rect.end.y - ci.position.y - 3.0, 10, 3), Color(0.02, 0.015, 0.01, 0.3))
		return # (ScarecrowCloth)
	var name_ := data.open_pic if bool(p["open"]) and data.open_pic != "" else pic_name(data, p["turn"])
	name_ = _in_season(name_)
	var r: Rect2 = _map[name_]
	var foot := rect.end.y - ci.position.y
	if data.solid: # a little shade under it
		var w := minf(r.size.x, rect.size.x) - 2.0
		_shade(ci, 0.0, foot, w)
	var corner := Vector2(roundf(-r.size.x / 2.0), roundf(foot - r.size.y))
	_pic(ci, name_, corner, pic_flipped(data, p["turn"]))
	if data.shelf != &"":
		var store := p["store"] as Inventory
		for i in mini(store.slots.size(), data.shelf_at.size()):
			var stack := store.slots[i]
			if not stack.is_empty():
				for n in range(mini(stack.count, 3), 0, -1): # as many as there are, up to three
					var pic := "on_%s_%d" % [stack.item.id, n]
					if _map.has(pic):
						_pic(ci, pic, corner + data.shelf_at[i])
						break
	if data.use == &"sleep":
		_draw_sleepers(ci, p, corner)


## A roof on posts: whoever is under it stands before its back posts and behind its front ones.
func _draw_cover(ci: Node2D, p: Dictionary, rect: Rect2) -> void:
	var data: Furnishing = p["data"]
	var name_ := _in_season(pic_name(data, p["turn"]))
	var r: Rect2 = _map[name_]
	var foot := rect.end.y - ci.position.y
	for x: float in [-rect.size.x / 2.0 + 5.0, rect.size.x / 2.0 - 5.0]:
		_shade(ci, x, foot - 1.0, 7.0)
	_pic(ci, name_, Vector2(roundf(-r.size.x / 2.0), roundf(foot - r.size.y)), pic_flipped(data, p["turn"]))


## The shade a thing stands in: rounded, wider toward the east, never a ruled bar.
func _shade(ci: CanvasItem, x: float, y: float, w: float) -> void:
	var ink := Color(0.02, 0.015, 0.01, 0.26)
	ci.draw_rect(Rect2(roundf(x - w / 2.0) + 1.0, y - 2.0, w, 1), ink)
	ci.draw_rect(Rect2(roundf(x - w / 2.0) - 1.0, y - 1.0, w + 4.0, 2), ink)
	ci.draw_rect(Rect2(roundf(x - w / 2.0) + 2.0, y + 1.0, w - 1.0, 1), ink)


func _draw_hung(ci: Node2D, p: Dictionary) -> void:
	var t := Vector2i(p["key"].x, p["key"].y)
	var aside := 6.0 * (float(_wide.has(t + Vector2i.LEFT)) - float(_wide.has(t + Vector2i.RIGHT))) # clear of a wide door's frame
	var r := pic_rect(p["data"], p["turn"])
	_pic(ci, pic_name(p["data"], p["turn"]), Vector2(-r.size.x / 2.0 + aside, -HANG - r.size.y / 2.0).round(), pic_flipped(p["data"], p["turn"]))


## In a row of doors every two make a pair: 0 left half, 1 right half, 2 alone.
func _door_half(t: Vector2i) -> int:
	var n := 0
	while wall_at(t + Vector2i(-n - 1, 0)) == &"door":
		n += 1
	if n % 2 == 1:
		return 1
	return 0 if wall_at(t + Vector2i.RIGHT) == &"door" else 2


## A single door in a plain wall is as wide as a pair: it takes half of the wall on either side.
func _has_room(t: Vector2i) -> bool:
	if wall_at(t) != &"door" or _door_half(t) != 2:
		return false
	return [Vector2i.LEFT, Vector2i.RIGHT].all(func(side: Vector2i) -> bool: return wall_at(t + side) == &"wall" and wall_at(t + side + Vector2i.DOWN) == &"")


## After the walls changed: which single doors are wide, and how much of the walls beside them is left to run into.
func _fit_doorways() -> void:
	var now := {}
	for t: Vector2i in _doors:
		if _has_room(t):
			now[t] = true
	var touched := {}
	for t: Vector2i in _wide.keys() + now.keys():
		for x in [-1, 0, 1]:
			touched[t + Vector2i(x, 0)] = true
	_wide = now
	for t: Vector2i in touched:
		var p := piece_at(t, Furnishing.Layer.WALL)
		if p.is_empty():
			continue
		var from := t.x * float(TILE)
		var to := from + TILE
		if _wide.has(t):
			from -= DOORWAY / 2.0 - TILE / 2.0
			to += DOORWAY / 2.0 - TILE / 2.0
		if _wide.has(t + Vector2i.LEFT):
			from += DOORWAY / 2.0 - TILE / 2.0
		if _wide.has(t + Vector2i.RIGHT):
			to -= DOORWAY / 2.0 - TILE / 2.0
		var shape := (p["body"] as Node).get_child(0) as CollisionShape2D
		(shape.shape as RectangleShape2D).size.x = to - from
		shape.position.x = (from + to) / 2.0
		(p["node"] as Node2D).queue_redraw()
		var hung := piece_at(t, Furnishing.Layer.HUNG)
		if not hung.is_empty():
			(hung["node"] as Node2D).queue_redraw()


## A door in a wall that runs north-south.
func _sideways(t: Vector2i) -> bool:
	return wall_at(t + Vector2i.LEFT) == &"" and wall_at(t + Vector2i.RIGHT) == &""


func _draw_wall(ci: Node2D, t: Vector2i) -> void:
	var p := piece_at(t, Furnishing.Layer.WALL)
	if p.is_empty():
		return
	var which := wall_at(t)
	var foot := 0.5 # the tile's south edge
	var look := String((p["data"] as Furnishing).look)
	var cut := house_cut(t)
	var high := roundf(lerpf(WALL, LOW, cut)) if _front.has(t) else float(WALL)
	var v := posmod(t.x, 8)
	var south := wall_at(t + Vector2i.DOWN)
	if which == &"door" and _sideways(t):
		if not bool(p["open"]): # a thin leaf between the two walls
			ci.draw_rect(Rect2(5, foot - TILE - high, 6, TILE), Color("452c1b"))
			ci.draw_rect(Rect2(5, foot - TILE - high, 1, TILE), Color("6b472d"))
			ci.draw_rect(Rect2(10, foot - TILE - high, 1, TILE), Color("140c08"))
			if south == &"":
				ci.draw_rect(Rect2(5, foot - high, 6, high), Color("332014"))
		return
	if which == &"door":
		if _wide.has(t):
			_draw_wide_door(ci, t, look, bool(p["open"]), high, foot)
			return
		var half := _door_half(t)
		var part: String = "door_%s_%s" % [look, ["left", "right", "one"][half]]
		var open := bool(p["open"])
		if high >= WALL - 1:
			_pic(ci, "top_%s_%d" % [look, _variant(t)], Vector2(0, foot - TILE - high))
			_edges(ci, t, foot - TILE - high, look)
		var leaf_rows := minf(high, WALL - 9.0)
		if half != 1:
			_pic_foot(ci, ("leaf_open_l" if open else _leaf("leaf_one" if half == 2 else "leaf_l", look)), Vector2(2 if half == 2 else 3, foot - leaf_rows), leaf_rows)
		if half == 1:
			_pic_foot(ci, "leaf_open_r" if open else _leaf("leaf_r", look), Vector2(9 if open else 0, foot - leaf_rows), leaf_rows)
		_pic_foot(ci, part, Vector2(0, foot - high), high)
		return
	var from := 8.0 if _wide.has(t + Vector2i.LEFT) else 0.0 # a wide door beside it takes its half
	var to := 8.0 if _wide.has(t + Vector2i.RIGHT) else float(TILE)
	if south == &"" or south == &"door" or (_front.has(t + Vector2i.DOWN) and not _front.has(t)):
		var r: Rect2 = _map["face_%s_%d" % [look, v]]
		if to > from:
			ci.draw_texture_rect_region(_art, Rect2(from, foot - high, to - from, high), Rect2(r.position + Vector2(from, r.size.y - high), Vector2(to - from, high)))
		if which == &"window" and high >= WALL - 1:
			_draw_window(ci, look, foot - high)
		if south == &"":
			ci.draw_rect(Rect2(from, foot, maxf(to - from, 0.0), 2), Color(0.02, 0.015, 0.01, 0.35))
	if high < WALL - 1 and to - from < TILE: # cut down, the way through is open to the sky
		if to > from:
			var r: Rect2 = _map["top_%s_%d" % [look, _variant(t)]]
			ci.draw_texture_rect_region(_art, Rect2(from, foot - TILE - high, to - from, r.size.y), Rect2(r.position + Vector2(from, 0), Vector2(to - from, r.size.y)))
			var post := "edge_v_" + look
			_pic(ci, post, Vector2(from if from > 0.0 else to - 3.0, foot - TILE - high), from <= 0.0)
			if wall_at(t + Vector2i.UP) == &"":
				var e: Rect2 = _map["edge_h_" + look]
				ci.draw_texture_rect_region(_art, Rect2(from, foot - TILE - high, to - from, e.size.y), Rect2(e.position, Vector2(to - from, e.size.y)))
		return
	_pic(ci, "top_%s_%d" % [look, _variant(t)], Vector2(0, foot - TILE - high))
	_edges(ci, t, foot - TILE - high, look)


## Its flower box is under snow in winter; at dusk there is light behind it, till they go to bed (`window_light`).
func _draw_window(ci: Node2D, look: String, y: float) -> void:
	var name_ := _in_season("window_" + look)
	var r: Rect2 = _map[name_]
	var at := Vector2(8.0 - floorf(r.size.x / 2.0), y)
	_pic(ci, name_, at)
	if window_light > 0.0:
		_pic(ci, "window_%s_lit" % look, at, false, Color(1.0 + window_light * 1.5, 1.0 + window_light * 1.3, 1.0 + window_light, window_light))


## Doors of some houses are painted.
func _leaf(part: String, look: String) -> String:
	return part + "_" + look if _map.has(part + "_" + look) else part


func _draw_wide_door(ci: Node2D, t: Vector2i, look: String, open: bool, high: float, foot: float) -> void:
	if high >= WALL - 1:
		_pic(ci, "top_%s_%d" % [look, _variant(t)], Vector2(0, foot - TILE - high))
		_edges(ci, t, foot - TILE - high, look)
	var rows := minf(high, WALL - 9.0)
	_pic_foot(ci, "leaf_open_l" if open else _leaf("leaf_l", look), Vector2(-5, foot - rows), rows)
	_pic_foot(ci, "leaf_open_r" if open else _leaf("leaf_r", look), Vector2(17 if open else 8, foot - rows), rows)
	_pic_foot(ci, "door_%s_left" % look, Vector2(-8, foot - high), high)
	_pic_foot(ci, "door_%s_right" % look, Vector2(8, foot - high), high)


## The light line along the open sides of a wall's top.
func _edges(ci: Node2D, t: Vector2i, y: float, look: String) -> void:
	if wall_at(t + Vector2i.UP) == &"":
		_pic(ci, "edge_h_" + look, Vector2(0, y))
	if wall_at(t + Vector2i.LEFT) == &"":
		_pic(ci, "edge_v_" + look, Vector2(0, y))
	if wall_at(t + Vector2i.RIGHT) == &"":
		_pic(ci, "edge_v_" + look, Vector2(TILE - 3, y), true)


## A boat with somebody in it goes under a bridge: the deck is drawn once more, over it.
func _cover_boats() -> void:
	var under := false
	if not _bridges.is_empty():
		for b: Boat in get_tree().get_nodes_in_group(&"boat"):
			under = under or (b.is_boarded() and range(-2, 3).any(func(i: int) -> bool: return is_bridge(tile_at(b.global_position + Vector2(i * 11, 0))) or is_bridge(tile_at(b.global_position + Vector2(0, i * 11)))))
	if _over == null and under:
		_over = Node2D.new()
		_over.z_index = 1
		_over.draw.connect(func() -> void:
			for b: Boat in get_tree().get_nodes_in_group(&"boat"):
				if b.is_boarded():
					var c := tile_at(b.global_position)
					for y in range(-3, 4):
						for x in range(-3, 4):
							if is_bridge(c + Vector2i(x, y)):
								Bridge.draw(_over, self, c + Vector2i(x, y), Vector2((c + Vector2i(x, y)) * TILE), Color(1, 1, 1, 0.8)))
		_entities.add_child(_over)
	if _over:
		_over.visible = under
		if under:
			_over.queue_redraw()


func _draw_ghost() -> void:
	if _plan.is_empty():
		return
	var data := kind(_plan["id"])
	var tint := GOOD if _plan["why"] == "" else BAD
	var rect := _rect_of(data, _plan["tile"])
	rect.position -= _entities.global_position
	_ghost.draw_rect(rect, Color(tint, 0.2))
	_ghost.draw_rect(rect.grow(-0.5), Color(tint, 0.8), false, 1.0)
	match data.layer:
		Furnishing.Layer.FLOOR when data.use == &"bridge":
			Bridge.draw(_ghost, self, _plan["tile"], rect.position, tint)
		Furnishing.Layer.FLOOR:
			_pic(_ghost, "%s_%d" % [data.pics[0], _variant(_plan["tile"])], rect.position, false, tint)
		Furnishing.Layer.RUG:
			var r := pic_rect(data, _turn)
			_pic(_ghost, pic_name(data, _turn), (rect.get_center() - r.size / 2.0).round(), pic_flipped(data, _turn), tint)
		Furnishing.Layer.WALL:
			var look := String(data.look)
			_pic(_ghost, "top_%s_0" % look, rect.position - Vector2(0, WALL), false, tint)
			var foot := Vector2(rect.position.x, rect.end.y)
			var at: Vector2i = _plan["tile"]
			if data.wall == &"door" and wall_at(at + Vector2i.LEFT) == &"wall" and wall_at(at + Vector2i.RIGHT) == &"wall":
				for half: Array in [["leaf_l", "left", -5, -8], ["leaf_r", "right", 8, 8]]:
					_pic(_ghost, half[0], foot + Vector2(half[2], 9 - WALL), false, tint)
					_pic(_ghost, "door_%s_%s" % [look, half[1]], foot + Vector2(half[3], -WALL), false, tint)
			elif data.wall == &"door":
				_pic(_ghost, "leaf_one", foot + Vector2(2, 9 - WALL), false, tint)
				_pic(_ghost, "door_%s_one" % look, foot - Vector2(0, WALL), false, tint)
			else:
				_pic(_ghost, "face_%s_0" % look, foot - Vector2(0, WALL), false, tint)
				if data.wall == &"window":
					_pic(_ghost, "window_" + look, foot - Vector2(0, WALL), false, tint)
		Furnishing.Layer.THING, Furnishing.Layer.COVER:
			var r := pic_rect(data, _turn)
			_pic(_ghost, pic_name(data, _turn), Vector2(rect.get_center().x - r.size.x / 2.0, rect.end.y - r.size.y).round(), pic_flipped(data, _turn), tint)
		_:
			var r := pic_rect(data, _turn)
			_pic(_ghost, pic_name(data, _turn), Vector2(rect.get_center().x - r.size.x / 2.0, rect.end.y - HANG - r.size.y / 2.0).round(), pic_flipped(data, _turn), tint)


func _draw_hint() -> void:
	if not pieces.has(_near_use):
		return
	var p: Dictionary = pieces[_near_use]
	var r := _rect_of(p["data"], Vector2i(_near_use.x, _near_use.y))
	var top := (p["node"] as Node2D).position.y + _corner(p, r).y
	if (p["data"] as Furnishing).flame != &"":
		top -= 8.0 # clear of the flames
	WorldHint.draw_key(_hint, Vector2(r.get_center().x, top - 2.0) - _entities.global_position)


## Everything in the room a tile lies in (walls and doors end it): {"tiles", "pieces": [keys], "doors": n}, or {}
## in the open.
func room_of(tile: Vector2i) -> Dictionary:
	if not is_indoor(tile):
		return {}
	var tiles := {tile: true}
	var queue: Array[Vector2i] = [tile]
	var keys := {}
	var doors := {}
	while not queue.is_empty() and tiles.size() < 600:
		var t: Vector2i = queue.pop_back()
		for layer: int in [Furnishing.Layer.THING, Furnishing.Layer.HUNG]:
			if _at[layer].has(t):
				keys[_at[layer][t]] = true
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n := t + d
			if tiles.has(n):
				continue
			if wall_at(n) == &"door":
				doors[n] = true
			elif wall_at(n) == &"" and is_indoor(n):
				tiles[n] = true
				queue.append(n)
	return {"tiles": tiles, "pieces": keys.keys(), "doors": doors.size()}


## On the maps: tile -> what is there (Minimap.FLOOR, WALL, DOOR).
func map_tiles() -> Dictionary:
	var out := {}
	for t: Vector2i in _at[Furnishing.Layer.FLOOR]:
		out[t] = Minimap.FLOOR
	for t: Vector2i in _at[Furnishing.Layer.WALL]:
		out[t] = Minimap.WALL if wall_at(t) != &"door" else Minimap.DOOR
	return out


func _sound(set_name: StringName, at: Vector2, pitch: float = 1.0) -> void:
	Sfx.play(self, set_name, (_entities as Node2D).to_global(at), -5.0, pitch, 420.0)


func _thump(rect: Rect2, heard: bool = true, much: float = 1.0) -> void:
	if heard:
		_sound(&"trunk_knock", rect.get_center())
	var p := CPUParticles2D.new()
	p.position = Vector2(rect.get_center().x, rect.end.y + 1)
	p.texture = preload("res://assets/art/environment/forest/fx_dust.png")
	p.one_shot = true
	p.explosiveness = 0.9
	p.amount = roundi(8 * much)
	p.lifetime = 0.5 * much
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(rect.size.x / 2.0, 2)
	p.direction = Vector2.UP
	p.spread = 80.0
	p.initial_velocity_min = 6.0
	p.initial_velocity_max = 16.0
	p.gravity = Vector2.ZERO
	p.color = Color(0.62, 0.53, 0.40, 0.5)
	p.finished.connect(p.queue_free)
	_entities.add_child(p)
	p.emitting = true


## Bits of a wall fly.
func _chips(at: Vector2, stone: bool) -> void:
	var p := CPUParticles2D.new()
	p.position = at + Vector2(0, 6)
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = 7
	p.lifetime = 0.45
	p.direction = Vector2.UP
	p.spread = 70.0
	p.initial_velocity_min = 25.0
	p.initial_velocity_max = 60.0
	p.gravity = Vector2(0, 190)
	p.scale_amount_max = 2.0
	var colors := Gradient.new()
	colors.set_color(0, Color("8b857a") if stone else Color("8a6238"))
	colors.set_color(1, Color("5d584f") if stone else Color("4c3420"))
	p.color_initial_ramp = colors
	p.finished.connect(p.queue_free)
	_entities.add_child(p)
	p.emitting = true


# ---------------------------------------------------------------- co-op and saving

## Coop: what another player did.
func remote(event: StringName, args: Array) -> void:
	match event:
		&"home_put":
			put(StringName(args[0]), args[1], int(args[2]))
			if kind(StringName(args[0])):
				_thump(_rect_of(kind(StringName(args[0])), args[1]))
		&"home_gone":
			take_away(args[0], false)
		&"home_open":
			if pieces.has(args[0]):
				pieces[args[0]]["busy"] = args[1]
				set_open(args[0], args[1])
		&"home_store":
			if pieces.has(args[0]) and pieces[args[0]]["store"]:
				_fill(pieces[args[0]]["store"], args[1])
				(pieces[args[0]]["node"] as Node2D).queue_redraw()
		&"home_picked":
			if pieces.has(args[0]):
				pieces[args[0]]["picked"] = int(args[1])
		&"home_deed":
			if pieces.has(args[0]):
				Deeds.ring(self, args[0], _rect_of(pieces[args[0]]["data"], Vector2i(args[0].x, args[0].y)).get_center())
		&"home_fuel":
			if pieces.has(args[0]) and pieces[args[0]]["lamp"]:
				(pieces[args[0]]["lamp"] as Lamp).load_state(args[1])


func save_state() -> Dictionary:
	var list: Array = []
	for key: Vector3i in pieces:
		var p: Dictionary = pieces[key]
		list.append([p["id"], Vector2i(key.x, key.y), p["turn"], _contents(p["store"]),
			(p["lamp"] as Lamp).save_state() if p["lamp"] else null, p.get("picked", -1)])
	return {"pieces": list, "town": TownPlan.VERSION, "looks": true, "doorways": true, "fields": true, "no_dead_plot": true, "rivers": true, "holes": _holes.duplicate()}


func load_state(state: Dictionary) -> void:
	clear()
	var fort := get_tree().get_first_node_in_group(&"fort") as Fort
	fort.batch(true)
	var rows: Array = state.get("pieces", [])
	var left: Array = [] # what lay in the old town's chests and stores
	if int(state.get("town", 1)) != TownPlan.VERSION:
		var had := {} # what he has built in the town besides comes back to him, too, as pieces to put up again
		rows = rows.filter(func(r: Array) -> bool:
			if HomeStarter.HOUSE.has_point(r[1]) or not TownPlan.TOWN.has_point(r[1]):
				return true
			left.append_array((r[3] as Array).filter(func(e: Array) -> bool: return not e.is_empty()))
			had[StringName(r[0])] = int(had.get(StringName(r[0]), 0)) + 1
			return false)
		HomeStarter.raise_town(self)
		for p: Dictionary in pieces.values():
			had[p["id"]] = int(had.get(p["id"], 0)) - 1
		for id: StringName in had:
			var file := "res://data/items/home_%s.tres" % id
			if int(had[id]) > 0 and ResourceLoader.exists(file):
				left.append([file, had[id], 0, 0.0])
		var fields := get_tree().get_first_node_in_group(&"farm_land") as FarmLand
		for cell: Vector2i in fields.plots.keys() if fields else []: # (nothing grows under a floor)
			if TownPlan.building_at(cell) != &"":
				fields.untill(cell)
	if not state.has("no_dead_plot"): # from when dead plants and a scarecrow stood by the well
		rows = rows.filter(func(r: Array) -> bool: return StringName(r[0]) != &"scarecrow" or r[1] != Vector2i(137, 97))
		var farm := get_tree().get_first_node_in_group(&"farm_land") as FarmLand # (it has its state by now: SaveGame.PARTS)
		if farm:
			farm.drop_withered(TownPlan.OLD_FIELD)
	if not state.has("looks"): # from before the houses differed
		rows = rows.map(func(r: Array) -> Array: return [HomeStarter.dressed(StringName(r[0]), r[1])] + r.slice(1))
	if not state.has("doorways"): # from before single doors were wide: the signs hung where the frame is now
		rows = rows.map(func(r: Array) -> Array: return [r[0], TownPlan.sign_place(r[1])] + r.slice(2) if StringName(r[0]) == &"trade_sign" else r)
	for row: Array in rows:
		put(StringName(row[0]), row[1], int(row[2]), row[3], row[4] if row.size() > 4 else null)
		var key := Vector3i(row[1].x, row[1].y, kind(StringName(row[0])).layer) if row.size() > 5 and kind(StringName(row[0])) else Vector3i.MAX
		if pieces.has(key):
			pieces[key]["picked"] = int(row[5])
		if row.size() <= 4: # a game from before fires needed fuel
			stock_fire(row[1], kind(StringName(row[0])))
	if not state.has("rivers"): # from before there was a river across the west road
		Bridge.raise_first(self)
	if not state.has("fields") and state.has("town"): # from before the fields had a fence
		HomeStarter.fence_fields(self)
	for key: Vector3i in ({} if state.has("holes") else towns): # from before a house with a hole in it kept its roof: the town's are mended
		var data := kind(towns[key][0])
		if not tiles_of(data, Vector2i(key.x, key.y)).any(func(t: Vector2i) -> bool: return _at[key.z].has(t)):
			put(towns[key][0], Vector2i(key.x, key.y), towns[key][1])
			stock_fire(Vector2i(key.x, key.y), data)
	_holes = (state.get("holes", {}) as Dictionary).duplicate()
	_find_places()
	_move_in(left)
	fort.batch(false)
	_settle()


## The town was built anew (TownPlan.VERSION): what lay in its stores goes into the new ones, the rest into his chests.
func _move_in(things: Array) -> void:
	for e: Array in things:
		var item := SaveGame.resource(e[0]) as ItemData
		var n := int(e[1])
		if item == null:
			continue
		for use: StringName in [&""] if String(item.id).begins_with("home_") else [Settlement.store_for(item.id), &""]:
			for key: Vector3i in pieces:
				if n > 0 and pieces[key]["store"] and (pieces[key]["data"] as Furnishing).use == use and (use != &"" or HomeStarter.HOUSE.has_point(Vector2i(key.x, key.y))):
					n = (pieces[key]["store"] as Inventory).add(item, n)


## Fuel in a fire that stood there from the start.
func stock_fire(origin: Vector2i, data: Furnishing) -> void:
	var p: Dictionary = pieces.get(Vector3i(origin.x, origin.y, data.layer), {}) if data else {}
	if not p.is_empty() and p["lamp"]:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(origin)
		(p["lamp"] as Lamp).stock(rng)
