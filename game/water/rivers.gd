class_name Rivers
extends Node2D
## The rivers in the forest's map (docs/rivers.md; group rivers; made by test_map.gd, right over the water and its
## reflections). RiverMap says where they run; this lays their water into the land (the old map's too: what stood there
## goes), knows the current of every tile (`flow_at`) and gives the water shader its map of it, and keeps what lives on a
## river: leaves drifting down, and its sound. `Rivers.of(tree)` is null where there are none (a dungeon).

const LEAF := preload("res://assets/art/water/leaves.png") # 5x5 frames
const LEAVES := 6
const TWIG := preload("res://assets/art/water/twigs.png") # 11x9 frames: two bits of wood, four ways round each
const BANK_ZERO := 128.0
const BANK_STEP := 32.0 ## of the byte for a tile
const NOISES := "res://assets/audio/water/%s.ogg"

static var rules: WaterRules = preload("res://data/water/rules.tres")

var tiles: Dictionary = {} ## cell with river water -> {"s", "t", "half", "flow", "river", "bank"}
var _corners: Dictionary = {}
var _ponds: Dictionary = {}
var _banks := PackedByteArray() # a byte a tile corner: tiles to the waterline (BANK_ZERO: on it)
var _bank_rect := Rect2i() # the corners it holds
var _shore: TileMapLayer # the wet earth beside the water: the same shader, no water
var _water: TileMapLayer
var _mat: ShaderMaterial
var things: RiverThings ## rocks, logs, wakes and rings
static var _stands: FastNoiseLite # where the reeds stand thick
var _leaves: Array = [] # [place, picture, age, sway]
var _view := Rect2()
var _sound: AudioStreamPlayer2D
var _rapids: AudioStreamPlayer2D # where it breaks on stones near him
var _look: float = 0.0
var _rain: float = -1.0
var _rng := RandomNumberGenerator.new()


static func of(tree: SceneTree) -> Rivers:
	return tree.get_first_node_in_group(&"rivers") as Rivers if tree else null


func _init() -> void:
	name = "Rivers"
	add_to_group(&"rivers")
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _ready() -> void:
	_sound = _noise("river")
	_rapids = _noise("rapids")


func _noise(what: String) -> AudioStreamPlayer2D:
	var p := AudioStreamPlayer2D.new()
	p.stream = load(NOISES % what)
	p.bus = &"SFX"
	p.max_distance = rules.hear * 1.6
	p.attenuation = 1.4
	p.panning_strength = 1.6 # one hears which side it is on
	p.volume_db = -60.0
	p.finished.connect(p.play)
	add_child(p)
	return p


# ---------------------------------------------------------------- laying them

## Puts the water down, all of it at once (it is little), and makes room for it in the old map.
func lay(water: TileMapLayer, ground: TileMapLayer, wilds: Wilds, entities: Node2D) -> void:
	_water = water
	_mat = water.material as ShaderMaterial
	_corners = RiverMap.corners()
	var pictures := Wilds._wang_of(water.tile_set.get_source(0) as TileSetAtlasSource) # G is water, D the bank
	var wang: Array[Vector2i] = []
	for bits in 16:
		wang.append(pictures[("G" if bits & 1 else "D") + ("G" if bits & 2 else "D") + ("G" if bits & 4 else "D") + ("G" if bits & 8 else "D")])
	for c: Vector2i in _corners:
		var is_: Variant = _corners[c]
		if is_ == null or not WildsGen.RECT.has_point(c):
			continue
		var bits := 0
		for i in 4:
			var other: Variant = _corners.get(c + Vector2i(i & 1, i >> 1))
			if other != null and float(other["bank"]) < 0.0:
				bits |= 1 << i
		if bits == 0 or water.get_cell_source_id(c) >= 0:
			continue
		water.set_cell(c, 0, wang[bits], (c.x * 7 + c.y * 13) & 7 if bits == 15 else 0)
		tiles[c] = is_
	# the shader draws the waterline as a curve, and wet earth a little beyond it: that may lie on tiles without water
	_shore = TileMapLayer.new()
	_shore.name = "RiverShore"
	_shore.tile_set = water.tile_set
	_shore.material = water.material.duplicate() # (the same but for this; what the seasons and the rain change is passed on in _process)
	(_shore.material as ShaderMaterial).set_shader_parameter(&"shore_only", true)
	_shore.collision_enabled = false
	_shore.rendering_quadrant_size = water.rendering_quadrant_size
	water.add_sibling(_shore)
	for c: Vector2i in water.get_used_cells(): # (ponds and the lake too)
		for i in 9:
			var by := c + Vector2i(i % 3 - 1, i / 3 - 1)
			if water.get_cell_source_id(by) < 0 and _shore.get_cell_source_id(by) < 0:
				_shore.set_cell(by, 0, pictures["GGGG"], 0)
	_carve(ground, wilds, entities)
	_find_ponds(wilds, pictures)
	things = RiverThings.new()
	things.rivers = self
	things.lay(entities)
	add_child(things)


## The corners in and by the ponds and the lake: corner -> tiles to the waterline.
func _find_ponds(wilds: Wilds, pictures: Dictionary) -> void:
	var keys := {}
	for key: String in pictures:
		keys[pictures[key]] = key
	var wet := {}
	for c in _water.get_used_cells():
		if tiles.has(c):
			continue
		var key: String = keys.get(_water.get_cell_atlas_coords(c), "DDDD")
		for i in 4:
			var corner := c + Vector2i(i & 1, i >> 1)
			wet[corner] = bool(wet.get(corner, false)) or key[i] == "G"
	for corner: Vector2i in wet.keys():
		for y in range(-1, 2):
			for x in range(-1, 2):
				var at := corner + Vector2i(x, y)
				if not wet.has(at):
					wet[at] = false
	for corner: Vector2i in wet:
		var far := INF if WildsGen.CORE.grow(1).has_point(corner) else wilds.gen._pond_shore(Vector2(corner))
		if far == INF: # the old map's: they are only known by their tiles
			var same := 0
			for i in 9:
				same += 1 if bool(wet.get(corner + Vector2i(i % 3 - 1, i / 3 - 1), false)) == wet[corner] else 0
			far = (0.5 + (same - 5) * 0.2) * (-1.0 if wet[corner] else 1.0)
		elif (far < 0.0) != bool(wet[corner]):
			far = -0.1 if wet[corner] else 0.1
		_ponds[corner] = far


## The old map was made before there was a river: its banks are bare earth, and nothing grows in the water.
func _carve(ground: TileMapLayer, wilds: Wilds, entities: Node2D) -> void:
	var kinds := {} # tile picture -> which of its corners are grass
	for bits in 16:
		kinds[wilds.gen._wang[bits]] = bits
	for c: Vector2i in _corners:
		if not WildsGen.CORE.has_point(c):
			continue
		var was: int = kinds.get(ground.get_cell_atlas_coords(c), 0)
		var now := was
		for i in 4:
			var corner: Variant = _corners.get(c + Vector2i(i & 1, i >> 1))
			if corner != null and RiverMap.is_bare(Vector2(c + Vector2i(i & 1, i >> 1)), float(corner["bank"])):
				now &= ~(1 << i)
		if now != was:
			ground.set_cell(c, 0, wilds.gen._wang[now], 0)
	var rng := RandomNumberGenerator.new()
	rng.seed = WildsGen.SEED + 5
	for chunk in entities.get_children():
		if not chunk.is_in_group(&"map_chunk"):
			continue
		var r: Rect2 = chunk.get_meta(&"chunk_rect")
		if RiverMap.middle_near(r.get_center() / 16.0, 34.0) == Vector2.INF:
			continue
		for thing: Node in chunk.get_children():
			if thing is Node2D and RiverMap.bank((thing as Node2D).position / 16.0) < (2.6 if thing.has_node(^"Body") else 1.2):
				thing.free()
		var from := Vector2i((r.position / 16.0).floor())
		for y in WildsGen.CHUNK:
			for x in WildsGen.CHUNK:
				var p: Array = dress(from + Vector2i(x, y), rng)
				if not p.is_empty():
					chunk.add_child(wilds._make(p))


## What grows at a river's edge on this tile, [] for nothing. (Also WildsGen's banks.)
static func dress(cell: Vector2i, rng: RandomNumberGenerator) -> Array:
	var b := RiverMap.bank(Vector2(cell) + Vector2(0.5, 0.5))
	if b > 2.2 or b < -0.95:
		return []
	var roll := rng.randf()
	if RiverMap.BRIDGED.any(func(t: Vector2) -> bool: return absf(cell.y - t.y) < 5.0 and absf(cell.x - t.x) < 14.0):
		return []
	for f in RiverMap.fords: # the way to a ford stays open
		if (f["at"] as Vector2).distance_squared_to(cell) < 130.0:
			roll += 0.12
			break
	var at := Vector2(cell * 16) + Vector2(8 + rng.randi_range(-3, 3), 12)
	var thick := stand_at(Vector2(cell)) # reeds and cattails: whole beds of them here, none there
	if b < 1.1:
		return [WildsGen.REEDS[rng.randi() % WildsGen.REEDS.size()], at, rng.randf() < 0.5] if roll < (0.62 if thick > 0.22 else (0.22 if thick > 0.05 else 0.03)) else []
	if roll < 0.05:
		return ["marshwort_%d" % rng.randi_range(1, 3), at, rng.randf() < 0.5]
	if roll < 0.13:
		return ["pond_stone_%d" % rng.randi_range(1, 2), at, rng.randf() < 0.5]
	return ["sedge_%d" % rng.randi_range(1, 2), at, rng.randf() < 0.5] if roll < 0.27 else []


static func stand_at(p: Vector2) -> float:
	if _stands == null:
		var n := FastNoiseLite.new()
		n.seed = WildsGen.SEED + 77
		n.frequency = 0.07
		_stands = n
	return _stands.get_noise_2dv(p)


## Hands the shader the lie of the rivers: a texel a tile corner, (s, t) in px (s 0: no river there) and its pace.
func give_map(rect: Rect2i) -> void:
	var side := Vector2i(rect.size.x + 1, rect.size.y + 1)
	var raw := PackedFloat32Array()
	raw.resize(side.x * side.y * 3)
	for c: Vector2i in _corners:
		var is_: Variant = _corners[c]
		var p := c - rect.position
		if is_ != null and p.x >= 0 and p.y >= 0 and p.x < side.x and p.y < side.y:
			var i := (p.y * side.x + p.x) * 3
			raw[i] = float(is_["s"]) * 16.0
			raw[i + 1] = float(is_["t"]) * 16.0
			raw[i + 2] = RiverMap.pace(is_["river"], is_["s"], is_["half"])
	_bank_rect = Rect2i(rect.position, side)
	_banks.resize(side.x * side.y)
	_banks.fill(255)
	for c: Vector2i in _corners:
		if _corners[c] != null and _bank_rect.has_point(c):
			_banks[(c.y - rect.position.y) * side.x + c.x - rect.position.x] = clampi(roundi(BANK_ZERO + float(_corners[c]["bank"]) * BANK_STEP), 0, 255)
	for c: Vector2i in _ponds:
		if _bank_rect.has_point(c):
			var i := (c.y - rect.position.y) * side.x + c.x - rect.position.x
			_banks[i] = mini(_banks[i], clampi(roundi(BANK_ZERO + float(_ponds[c]) * BANK_STEP), 0, 254))
	_ponds = {}
	_mat.set_shader_parameter(&"bank_map", ImageTexture.create_from_image(Image.create_from_data(side.x, side.y, false, Image.FORMAT_R8, _banks)))
	var img := Image.create_from_data(side.x, side.y, false, Image.FORMAT_RGBF, raw.to_byte_array())
	_mat.set_shader_parameter(&"river_map", ImageTexture.create_from_image(img))
	_mat.set_shader_parameter(&"river_from", Vector2(rect.position * 16))
	_mat.set_shader_parameter(&"river_size", Vector2(side))
	_mat.set_shader_parameter(&"river_on", true)
	for what: StringName in [&"river_map", &"river_from", &"river_size", &"river_on", &"bank_map"]:
		(_shore.material as ShaderMaterial).set_shader_parameter(what, _mat.get_shader_parameter(what))
	things.give_map(_mat)
	_corners = {}


## The deepest a tile may count as, in tiles from the bank (FishingWaters): its fords.
func cap(cell: Vector2i) -> float:
	var is_: Variant = tiles.get(cell)
	if is_ == null:
		return INF
	return RiverMap.depth_cap(is_["river"], is_["s"], Vector2(cell))


# ---------------------------------------------------------------- asking

static func cell_at(world: Vector2) -> Vector2i:
	return Vector2i((world / 16.0).floor())


## Tiles to the waterline as it is drawn (but for its fine frays), negative in the water; 4 far from any water.
func bank_at(world: Vector2) -> float:
	var q := world / 16.0 - Vector2(_bank_rect.position)
	var x := floori(q.x)
	var y := floori(q.y)
	if x < 0 or y < 0 or x >= _bank_rect.size.x - 1 or y >= _bank_rect.size.y - 1 or _banks.is_empty():
		return 4.0
	var i := y * _bank_rect.size.x + x
	var fx := q.x - x
	var fy := q.y - y
	return (lerpf(lerpf(_banks[i], _banks[i + 1], fx), lerpf(_banks[i + _bank_rect.size.x], _banks[i + _bank_rect.size.x + 1], fx), fy) - BANK_ZERO) / BANK_STEP


func is_river(world: Vector2) -> bool:
	return tiles.has(cell_at(world))


## The current there, px/s (zero where there is none): strongest in the middle and in the narrows, weak by the banks and at the fords.
func flow_at(world: Vector2) -> Vector2:
	var is_: Variant = tiles.get(cell_at(world))
	if is_ == null:
		return Vector2.ZERO
	var side := absf(float(is_["t"])) / maxf(float(is_["half"]), 1.0)
	var c := cap(cell_at(world))
	return (is_["flow"] as Vector2) * rules.current * RiverMap.pace(is_["river"], is_["s"], is_["half"]) * clampf(1.1 - side * side, 0.15, 1.0) * (clampf(remap(c, 1.3, 4.0, rules.ford_current, 1.0), rules.ford_current, 1.0))


## Its name, for whoever stands within a few tiles of it ("" none).
static func name_near(world: Vector2) -> String:
	var is_ := RiverMap.at(world / 16.0)
	return RiverMap.river_name(is_["river"]) if not is_.is_empty() and float(is_["bank"]) < 3.0 else ""


## The nearest river water within `reach` px, INF if none.
func nearest(world: Vector2, reach: float) -> Vector2:
	var c := cell_at(world)
	for r in range(0, ceili(reach / 16.0) + 1):
		var best := Vector2.INF
		for i in range(-r, r + 1):
			for o: Vector2i in [Vector2i(i, -r), Vector2i(i, r), Vector2i(-r, i), Vector2i(r, i)]:
				if tiles.has(c + o):
					var at := Vector2((c + o) * 16) + Vector2(8, 8)
					if best == Vector2.INF or at.distance_squared_to(world) < best.distance_squared_to(world):
						best = at
		if best != Vector2.INF:
			return best
	return Vector2.INF


# ---------------------------------------------------------------- what lives on it

func leaf_count() -> int:
	return _leaves.size()


func _process(delta: float) -> void:
	if tiles.is_empty():
		return
	var view := get_viewport().get_canvas_transform().affine_inverse() * get_viewport().get_visible_rect()
	_look -= delta
	if _look <= 0.0:
		_look = 0.3
		_listen()
		(_shore.material as ShaderMaterial).set_shader_parameter(&"snow", _mat.get_shader_parameter(&"snow"))
		_fall(view.grow(20.0))
		var weather := get_tree().get_first_node_in_group(&"weather") as Weather
		if weather and absf(weather.rain - _rain) > 0.02:
			_rain = weather.rain
			_mat.set_shader_parameter(&"rain", _rain)
	if _leaves.is_empty():
		return
	var keep := view.grow(40.0)
	for i in range(_leaves.size() - 1, -1, -1):
		var l: Array = _leaves[i]
		l[2] += delta
		var flow := things.round_them(l[0], flow_at(l[0]))
		var next: Vector2 = l[0] + (flow + flow.orthogonal() * 0.35 * sin(float(l[2]) * 0.9 + float(l[3]))) * delta
		if tiles.has(cell_at(next)) and float(tiles[cell_at(next)]["bank"]) < -0.4:
			l[0] = next
		else:
			l[2] += delta * 6.0 # caught by the bank: it goes under
		if not keep.has_point(l[0]) or float(l[2]) > 60.0:
			_leaves.remove_at(i)
	queue_redraw()


## New leaves come down upstream, anywhere in view.
func _fall(view: Rect2) -> void:
	if _leaves.size() >= rules.leaves or Wilds.is_flat(get_tree()):
		return
	for n in 6:
		var at := view.position + Vector2(_rng.randf(), _rng.randf()) * view.size
		var is_: Variant = tiles.get(cell_at(at))
		if is_ != null and float(is_["bank"]) < -1.0:
			_leaves.append([at, _rng.randi() % LEAVES if _rng.randf() < 0.7 else LEAVES + _rng.randi() % 8, 0.0, _rng.randf() * TAU])
			return


func _draw() -> void:
	for l: Array in _leaves:
		var a := clampf(float(l[2]) * 1.5, 0.0, 1.0) * clampf((60.0 - float(l[2])) / 6.0, 0.0, 1.0)
		var at := ((l[0] as Vector2) - Vector2(2, 2)).round()
		if int(l[1]) >= LEAVES: # a twig: it turns slowly as it goes
			var kind := int(l[1]) - LEAVES
			var frame := kind / 4 * 4 + posmod(kind + int(float(l[2]) * 0.35), 4)
			draw_texture_rect_region(TWIG, Rect2(at + Vector2(-2, -1), Vector2(11, 9)), Rect2(frame * 11, 0, 11, 9), Color(0, 0, 0, 0.25 * a))
			draw_texture_rect_region(TWIG, Rect2(at + Vector2(-3, -2), Vector2(11, 9)), Rect2(frame * 11, 0, 11, 9), Color(1, 1, 1, a))
			continue
		draw_texture_rect_region(LEAF, Rect2(at + Vector2(1, 1), Vector2(5, 5)), Rect2(int(l[1]) * 5, 0, 5, 5), Color(0, 0, 0, 0.25 * a))
		draw_texture_rect_region(LEAF, Rect2(at, Vector2(5, 5)), Rect2(int(l[1]) * 5, 0, 5, 5), Color(1, 1, 1, a))


## Heard from the nearest water.
func _listen() -> void:
	var him := get_tree().get_first_node_in_group(&"player") as Player
	if him == null:
		return
	_hear_rapids(him)
	var at := nearest(him.global_position, rules.hear) if not him.is_flying() else Vector2.INF
	if at == Vector2.INF:
		if _sound.playing:
			_sound.stop()
		return
	_sound.global_position = at
	var shallow := cap(cell_at(at)) < 2.5 # louder at a ford
	_sound.volume_db = lerpf(-9.0 if shallow else -13.0, -34.0, clampf(at.distance_to(him.global_position) / rules.hear, 0.0, 1.0))
	if not _sound.playing:
		_sound.play(_rng.randf() * 4.0)


## Water breaking on stones, from the nearest that stand in a good current.
func _hear_rapids(him: Player) -> void:
	var best := 0.0
	var at := Vector2.INF
	if not him.is_flying():
		for t in things.near(him.global_position, 150.0):
			var loud := clampf(flow_at(t["at"]).length() / 16.0, 0.15, 1.2) * clampf(float(t["r"]) / 14.0, 0.5, 1.5) * (1.0 - (t["at"] as Vector2).distance_to(him.global_position) / 150.0)
			if loud > best:
				best = loud
				at = t["at"]
	if at == Vector2.INF:
		_rapids.volume_db = move_toward(_rapids.volume_db, -60.0, 6.0)
		if _rapids.playing and _rapids.volume_db <= -50.0:
			_rapids.stop()
		return
	_rapids.global_position = at
	_rapids.volume_db = move_toward(_rapids.volume_db if _rapids.playing else -40.0, lerpf(-32.0, -10.0, clampf(best, 0.0, 1.0)), 5.0)
	if not _rapids.playing:
		_rapids.play(_rng.randf() * 4.0)
