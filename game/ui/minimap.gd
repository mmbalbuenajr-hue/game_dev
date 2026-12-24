class_name Minimap
extends Control
## Top-right minimap, Diablo 4 style: a borderless, softly fading window on the land around the
## player. Only explored ground shows (it is revealed in a circle around him as he walks): forest
## floor dark, worn dirt paths lighter, trees and rocks as dark spots, tilled plots brown, ponds
## slate (group "world_water"). Icons for the camp (tent, bonfire, well) and an arrow for the player;
## the area's name underneath (a pond's name on its shore, group "pond").
## The world is found through groups: "world_ground" (TileMapLayer), "player", "map_icon"
## (meta map_icon = tent / fire / well / bench / boat / kiln), "farm_land". The button in its corner (or M) opens the
## full WorldMap, which draws the same explored picture. Group: minimap.

const TILE := 16
const PX := 3 # minimap pixels per tile
const VIEW := Vector2(108, 108) # minimap window, in screen pixels (36 x 36 tiles)
const REVEAL_RADIUS := 12.0 # tiles
const START_REVEAL := 15.0
const BACKDROP := Color(0.03, 0.03, 0.025, 0.4)
## By season: [mossy forest floor, bare dirt (paths and clearings), solid things, tree crowns, ponds].
const SEASON_LOOK := {
	&"": [Color("2e2c20"), Color("a8916a"), Color("12110c"), Color("1b1a13"), Color("2a3d3f")],
	&"spring": [Color("2f4a34"), Color("a08a66"), Color("12170f"), Color("1b2b1e"), Color("2a464a")],
	&"summer": [Color("36481f"), Color("b0966a"), Color("13160c"), Color("1e2a12"), Color("2a464a")],
	&"autumn": [Color("4a3a1c"), Color("a87f56"), Color("170f0a"), Color("6a3418"), Color("2a3d3f")],
	&"long_dusk": [Color("322a48"), Color("5c4c5e"), Color("0e0b14"), Color("1c1530"), Color("23283a")],
	&"winter": [Color("a9b9ca"), Color("6d7c92"), Color("2a3340"), Color("55677e"), Color("7fa0b8")],
}
const PLOT := Color("6a3f24")
const PLOT_WET := Color("3c2414")
const WATER := Color("2a3d3f") # ponds
const WATER_EDGE := Color("3a3828") # half-water bank tiles
const ARROW := Color("f2e3b8")
const ARROW_EDGE := Color("1a1206")
const NAME := Color("e8dcc0")
const SUBNAME := Color("9a8a68")
## Area names: within this many tiles of the bonfire it's the camp.
const CAMP_RADIUS := 25.0

var _player: Player
var _season: StringName = &""
var _ground: TileMapLayer
var _farm: FarmLand
var _map_size := Vector2i.ZERO
var _base: Image # whole map, PX per tile, fully drawn
var _floor: Image # the same without trees and rocks (to repaint where one is cut down)
var _shown: Image # what has been explored so far (alpha 0 elsewhere)
var _texture: ImageTexture
var _explored := PackedFloat32Array()
var _last_cell := Vector2i(-9999, -9999)
var _fire_pos := Vector2.INF
var _name_label: Label
var _sub_label: Label


func _ready() -> void:
	add_to_group(&"minimap")
	custom_minimum_size = VIEW + Vector2(0, 22)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add_maximize_button()
	var mat := ShaderMaterial.new()
	mat.shader = load("res://game/ui/minimap.gdshader")
	mat.set_shader_parameter(&"rect_size", VIEW)
	material = mat
	_name_label = _make_label(NAME, VIEW.y + 1)
	_sub_label = _make_label(SUBNAME, VIEW.y + 11)
	_bind.call_deferred()


## Small "expand" button in the top-right corner: opens the full world map.
func _add_maximize_button() -> void:
	var button := Control.new()
	button.name = "Maximize"
	button.position = Vector2(VIEW.x - 13, 2)
	button.size = Vector2(11, 11)
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.tooltip_text = "World map (M)"
	button.draw.connect(func() -> void:
		var hot := button.get_global_rect().has_point(button.get_global_mouse_position())
		var c := ARROW if hot else NAME.darkened(0.25)
		button.draw_rect(Rect2(Vector2.ZERO, button.size), Color(0, 0, 0, 0.55))
		for corner: Vector2 in [Vector2(2, 2), Vector2(8, 2), Vector2(2, 8), Vector2(8, 8)]:
			var dx := 1.0 if corner.x < 5 else -1.0
			var dy := 1.0 if corner.y < 5 else -1.0
			button.draw_rect(Rect2(corner, Vector2(1, 1)), c)
			button.draw_rect(Rect2(corner + Vector2(dx, 0), Vector2(1, 1)), c)
			button.draw_rect(Rect2(corner + Vector2(0, dy), Vector2(1, 1)), c))
	button.gui_input.connect(func(event: InputEvent) -> void:
		var mb := event as InputEventMouseButton
		if mb and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			get_tree().call_group(&"world_map", &"open")
			button.accept_event())
	button.mouse_entered.connect(button.queue_redraw)
	button.mouse_exited.connect(button.queue_redraw)
	add_child(button)


# ---------------------------------------------------------------- shared with WorldMap

## The explored map picture (PX pixels per tile; unexplored ground is transparent).
func world_texture() -> Texture2D:
	return _texture


## Map size in tiles.
func map_size() -> Vector2i:
	return _map_size


func is_explored(cell: Vector2i) -> bool:
	if cell.x < 0 or cell.y < 0 or cell.x >= _map_size.x or cell.y >= _map_size.y:
		return false
	return _explored[cell.y * _map_size.x + cell.x] >= 0.5


func farm() -> FarmLand:
	return _farm


func player() -> Player:
	return _player


func camp_position() -> Vector2:
	return _fire_pos


func _make_label(color: Color, y: float) -> Label:
	var label := Label.new()
	label.position = Vector2(0, y)
	label.size = Vector2(VIEW.x, 10)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_color_override(&"font_color", color)
	label.add_theme_color_override(&"font_shadow_color", Color(0, 0, 0, 0.8))
	label.add_theme_constant_override(&"shadow_offset_x", 1)
	label.add_theme_constant_override(&"shadow_offset_y", 1)
	add_child(label)
	return label


func _bind() -> void:
	_player = get_tree().get_first_node_in_group(&"player") as Player
	_ground = get_tree().get_first_node_in_group(&"world_ground") as TileMapLayer
	_farm = get_tree().get_first_node_in_group(&"farm_land") as FarmLand
	if _player == null or _ground == null:
		return
	for node in get_tree().get_nodes_in_group(&"map_icon"):
		if node.get_meta(&"map_icon", "") == "fire":
			_fire_pos = (node as Node2D).global_position
	_build_base()
	_reveal(Vector2(_player.current_cell()), START_REVEAL)
	var harvesting := get_tree().get_first_node_in_group(&"harvesting")
	if harvesting and harvesting.has_signal(&"object_broken"):
		harvesting.connect(&"object_broken", func(at: Vector2, _tree: bool) -> void: refresh_around(at))


func _colors() -> Array:
	return SEASON_LOOK.get(_season, SEASON_LOOK[&""])


## Ponds pale under ice, the lake always open.
func _water_color(cell: Vector2i) -> Color:
	var seasons := Seasons.of(get_tree())
	if _season == &"winter" and seasons and seasons._is_lake(Vector2(cell * TILE) + Vector2(8, 8)):
		return WATER
	return _colors()[4]


## The land in the new season's colours (Seasons).
func set_season(season: StringName) -> void:
	if season == _season:
		return
	_season = season
	if _base == null:
		return
	var known := _explored.duplicate()
	_build_base()
	_explored = known
	for y in _map_size.y:
		for x in _map_size.x:
			var a := _explored[y * _map_size.x + x]
			if a > 0.0:
				var col := _base.get_pixel(x * PX, y * PX)
				col.a = a
				_shown.fill_rect(Rect2i(Vector2i(x, y) * PX, Vector2i(PX, PX)), col)
	_texture.update(_shown)


## Paints the whole map once: ground brightness from each tile's picture, solid things dark.
func _build_base() -> void:
	var used := _ground.get_used_rect()
	_map_size = used.end
	_base = Image.create(_map_size.x * PX, _map_size.y * PX, false, Image.FORMAT_RGBA8)
	_shown = Image.create(_map_size.x * PX, _map_size.y * PX, false, Image.FORMAT_RGBA8)
	_explored.resize(_map_size.x * _map_size.y)
	# Ground: how "dirt-like" each tile picture is, spread over the dark..light range of this map.
	var warmth := {}
	var lo := INF
	var hi := -INF
	for y in _map_size.y:
		for x in _map_size.x:
			var key := _tile_key(Vector2i(x, y))
			if not warmth.has(key):
				warmth[key] = _tile_warmth(key)
				lo = minf(lo, warmth[key])
				hi = maxf(hi, warmth[key])
	for y in _map_size.y:
		for x in _map_size.x:
			var t := inverse_lerp(lo, hi, warmth[_tile_key(Vector2i(x, y))]) if hi > lo else 0.0
			_fill_tile(_base, Vector2i(x, y), (_colors()[0] as Color).lerp(_colors()[1], smoothstep(0.25, 0.75, t)))
	# Ponds over it (group world_water: tiles say how much of them is water).
	var water := get_tree().get_first_node_in_group(&"world_water") as TileMapLayer
	if water:
		for cell in water.get_used_cells():
			var data := water.get_cell_tile_data(cell)
			var share := float(data.get_custom_data("water")) if data else 0.0
			if share >= 0.5:
				_fill_tile(_base, cell, _water_color(cell) if share >= 0.75 else _water_color(cell).lerp(WATER_EDGE, 0.5))
	_floor = _base.duplicate() as Image
	# Trees as round dark crowns, rocks / logs / stumps (anything else solid) as dark spots.
	for node in _solid_objects(Rect2i(Vector2i.ZERO, _map_size)):
		_paint_solid(node)
	_texture = ImageTexture.create_from_image(_shown)


## Standing solid things (trees, rocks, stumps, camp pieces) whose tile is inside `area`.
func _solid_objects(area: Rect2i) -> Array[Node2D]:
	var objects: Array[Node] = []
	for node in _player.get_parent().get_children():
		if node.is_in_group(&"map_chunk"):
			var rect: Variant = node.get_meta(&"chunk_rect", null) # world pixels
			if rect is Rect2 and not (rect as Rect2).grow(TILE * 2).intersects(Rect2(area.position * TILE, area.size * TILE)):
				continue
			objects.append_array(node.get_children()) # scattered props are grouped in chunks
		else:
			objects.append(node)
	var out: Array[Node2D] = []
	for node in objects:
		if node == _player or not node is Node2D or not node.has_node("Body") or node.is_queued_for_deletion():
			continue
		if node is Harvestable and (node as Harvestable).is_breaking():
			continue
		if area.has_point(Vector2i(((node as Node2D).global_position / TILE).floor())):
			out.append(node as Node2D)
	return out


func _paint_solid(node: Node2D) -> void:
	var base := Vector2((node.global_position / TILE).floor())
	if node.has_node("Canopy") and not node.has_meta(&"map_icon"):
		_disc(base + Vector2(0.5, -1.5), 1.9, _colors()[3])
	_fill_tile(_base, Vector2i(base), _colors()[2])


## Repaints the map around `world` (a tree was felled or a rock broken there): ground first, then
## whatever still stands nearby (and the stump it left), then the explored picture.
func refresh_around(world: Vector2) -> void:
	if _base == null or _floor == null:
		return
	var cell := Vector2i((world / TILE).floor())
	var area := Rect2i(cell - Vector2i(3, 4), Vector2i(7, 7)).intersection(Rect2i(Vector2i.ZERO, _map_size))
	_base.blit_rect(_floor, Rect2i(area.position * PX, area.size * PX), area.position * PX)
	for node in _solid_objects(area.grow(3)):
		_paint_solid(node)
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			var a := _explored[y * _map_size.x + x]
			if a <= 0.0:
				continue
			var col := _base.get_pixel(x * PX, y * PX)
			col.a = a
			_shown.fill_rect(Rect2i(Vector2i(x, y) * PX, Vector2i(PX, PX)), col)
	_texture.update(_shown)


func _tile_key(cell: Vector2i) -> Vector3i:
	var a := _ground.get_cell_atlas_coords(cell)
	return Vector3i(_ground.get_cell_source_id(cell), a.x, a.y)


## A filled circle on the base map (radius in tiles, centre in tiles).
func _disc(center: Vector2, radius: float, color: Color) -> void:
	var c := center * PX
	var r := radius * PX
	for y in range(floori(c.y - r), ceili(c.y + r) + 1):
		for x in range(floori(c.x - r), ceili(c.x + r) + 1):
			if x >= 0 and y >= 0 and x < _base.get_width() and y < _base.get_height() \
					and Vector2(x + 0.5, y + 0.5).distance_to(c) <= r:
				_base.set_pixel(x, y, color)


## How much a ground tile looks like bare dirt (redder and brighter than the mossy grass).
func _tile_warmth(key: Vector3i) -> float:
	var src := _ground.tile_set.get_source(key.x) as TileSetAtlasSource
	if src == null or src.texture == null:
		return 0.0
	var img := src.texture.get_image()
	var region := src.get_tile_texture_region(Vector2i(key.y, key.z))
	var sum := 0.0
	var reds := 0.0
	for y in range(region.position.y, region.end.y, 2):
		for x in range(region.position.x, region.end.x, 2):
			var p := img.get_pixel(x, y)
			sum += p.get_luminance()
			reds += p.r - p.g
	var n := float(region.size.x * region.size.y) / 4.0
	return reds / n * 2.0 + sum / n


func _fill_tile(img: Image, cell: Vector2i, color: Color) -> void:
	if cell.x < 0 or cell.y < 0 or cell.x >= _map_size.x or cell.y >= _map_size.y:
		return
	img.fill_rect(Rect2i(cell * PX, Vector2i(PX, PX)), color)


## Uncovers the ground within `radius` tiles (soft edge).
func _reveal(center: Vector2, radius: float) -> void:
	var r := ceili(radius)
	var changed := false
	for y in range(int(center.y) - r, int(center.y) + r + 1):
		for x in range(int(center.x) - r, int(center.x) + r + 1):
			if x < 0 or y < 0 or x >= _map_size.x or y >= _map_size.y:
				continue
			var a := clampf((radius - Vector2(x, y).distance_to(center)) / 2.0, 0.0, 1.0)
			var i := y * _map_size.x + x
			if a <= _explored[i]:
				continue
			_explored[i] = a
			var col := _base.get_pixel(x * PX, y * PX)
			col.a = a
			_shown.fill_rect(Rect2i(Vector2i(x, y) * PX, Vector2i(PX, PX)), col)
			changed = true
	if changed:
		_texture.update(_shown)


func _process(_delta: float) -> void:
	if _player == null or _texture == null:
		return
	var cell := _player.current_cell()
	if cell != _last_cell:
		_last_cell = cell
		_reveal(Vector2(cell), REVEAL_RADIUS)
		_update_name()
	queue_redraw()


func _update_name() -> void:
	var at_camp := _fire_pos != Vector2.INF and _player.global_position.distance_to(_fire_pos) < CAMP_RADIUS * TILE
	var pond := pond_near(_player.global_position)
	if at_camp:
		_name_label.text = "THE OLD CAMP"
	elif pond:
		_name_label.text = String(pond.get_meta(&"pond_name", "POND"))
	else:
		_name_label.text = "WHISPERWOOD"
	_sub_label.text = "WHISPERWOOD" if at_camp or pond else "WILDS"


## The name of the place he is at.
func place_name() -> String:
	return _name_label.text


## The pond (group pond, a marker with its name and size) whose shore he is on, or null.
func pond_near(at: Vector2) -> Node2D:
	for node in get_tree().get_nodes_in_group(&"pond"):
		var p := node as Node2D
		var r := Vector2(float(p.get_meta(&"rx", 64.0)), float(p.get_meta(&"ry", 48.0))) + Vector2(6, 6) * TILE
		if ((at - p.global_position) / r).length() <= 1.0:
			return p
	return null


## Where a world position lands in the minimap window (the player is in the middle).
func to_view(world: Vector2) -> Vector2:
	return (world - _player.global_position) / TILE * PX + VIEW / 2.0


func _draw() -> void:
	if _player == null or _texture == null:
		return
	draw_rect(Rect2(Vector2.ZERO, VIEW), BACKDROP)
	var origin := (_player.global_position / TILE * PX - VIEW / 2.0).round()
	draw_texture_rect_region(_texture, Rect2(Vector2.ZERO, VIEW), Rect2(origin, VIEW))
	if _farm:
		for cell: Vector2i in _farm.plots:
			var p := to_view(Vector2(cell * TILE)).round()
			if Rect2(Vector2.ZERO, VIEW).has_point(p) and _explored[cell.y * _map_size.x + cell.x] > 0.5:
				draw_rect(Rect2(p, Vector2(PX, PX)), PLOT_WET if _farm.is_watered(cell) else PLOT)
	var home := get_tree().get_first_node_in_group(&"home") as Home
	if home:
		var rooms := home.map_tiles()
		for tile: Vector2i in rooms:
			var p := to_view(Vector2(tile * TILE)).round()
			if Rect2(Vector2.ZERO, VIEW).has_point(p) and is_explored(tile):
				draw_rect(Rect2(p, Vector2(PX, PX)), rooms[tile])
	var fort := get_tree().get_first_node_in_group(&"fort") as Fort
	if fort:
		for tile: Vector2i in fort.map_tiles():
			var p := to_view(Vector2(tile * TILE)).round()
			if Rect2(Vector2.ZERO, VIEW).has_point(p) and is_explored(tile):
				draw_rect(Rect2(p, Vector2(PX, PX)), fort.map_color(tile))
	for node in get_tree().get_nodes_in_group(&"map_icon"):
		var world := (node as Node2D).global_position
		var cell := Vector2i((world / TILE).floor())
		if cell.x < 0 or cell.y < 0 or cell.x >= _map_size.x or cell.y >= _map_size.y \
				or _explored[cell.y * _map_size.x + cell.x] < 0.5:
			continue
		draw_map_icon(self, String(node.get_meta(&"map_icon", "")), to_view(world).round())
	var treasure := get_tree().get_first_node_in_group(&"treasure") as BuriedTreasure
	if treasure:
		for m in treasure.marks:
			var x := to_view(m["at"]).round()
			if x.distance_to(VIEW / 2.0) < 46.0:
				draw_treasure_x(self, x)
	if Coop.active():
		for who: Array in Coop.me.others(): # the others: on the map, or an arrow at its edge toward them
			var knight := (who[3] as RemotePlayer).knight
			var at := to_view(knight.global_position)
			var off := at - VIEW / 2.0
			if off.length() > 44.0:
				at = VIEW / 2.0 + off.normalized() * 44.0
				draw_player_arrow(self, at.round(), off.normalized(), who[1])
			else:
				draw_player_arrow(self, at.round(), Player.facing_vector(knight.facing), who[1])
	draw_player_arrow(self, VIEW / 2.0, Player.facing_vector(_player.facing))


## A camp icon (fire / tent / well) centred on `at`, drawn on any canvas item (minimap, world map).
static func draw_map_icon(ci: CanvasItem, kind: String, at: Vector2) -> void:
	match kind:
		"fire":
			ci.draw_rect(Rect2(at + Vector2(-2, -2), Vector2(5, 5)), Color(0, 0, 0, 0.7))
			ci.draw_rect(Rect2(at + Vector2(-1, -1), Vector2(3, 3)), Color("e0702a"))
			ci.draw_rect(Rect2(at + Vector2(0, -2), Vector2(1, 2)), Color("ffd26a"))
		"tent":
			ci.draw_colored_polygon(PackedVector2Array([at + Vector2(-4, 1), at + Vector2(0, -4), at + Vector2(4, 1)]),
				Color("c2a873"))
			ci.draw_polyline(PackedVector2Array([at + Vector2(-4, 1), at + Vector2(0, -4), at + Vector2(4, 1),
				at + Vector2(-4, 1)]), Color(0, 0, 0, 0.8), 1.0)
		"well":
			ci.draw_rect(Rect2(at + Vector2(-3, -4), Vector2(6, 5)), Color(0, 0, 0, 0.75))
			ci.draw_rect(Rect2(at + Vector2(-2, -3), Vector2(4, 3)), Color("6f9cc8"))
		"kiln": # the charcoal kiln: a grey dome with a chimney
			ci.draw_rect(Rect2(at + Vector2(-3, -3), Vector2(7, 6)), Color(0, 0, 0, 0.75))
			ci.draw_rect(Rect2(at + Vector2(-2, -2), Vector2(5, 4)), Color("8b878e"))
			ci.draw_rect(Rect2(at + Vector2(1, -5), Vector2(2, 3)), Color("79747a"))
			ci.draw_rect(Rect2(at + Vector2(-1, 1), Vector2(3, 1)), Color("e8792a"))
		"boat": # the rowboat: a small brown hull
			ci.draw_rect(Rect2(at + Vector2(-4, -2), Vector2(9, 4)), Color(0, 0, 0, 0.75))
			ci.draw_rect(Rect2(at + Vector2(-3, -1), Vector2(7, 2)), Color("8a5a36"))
			ci.draw_rect(Rect2(at + Vector2(4, -1), Vector2(1, 1)), Color("8a5a36"))
		"shrine": # an old shrine: a standing stone
			ci.draw_rect(Rect2(at + Vector2(-2, -5), Vector2(5, 8)), Color(0, 0, 0, 0.8))
			ci.draw_rect(Rect2(at + Vector2(-1, -4), Vector2(3, 6)), Color("9a7ad8"))
			ci.draw_rect(Rect2(at + Vector2(0, -3), Vector2(1, 2)), Color("e8d8ff"))
		"bench": # the workbench: a plank on two legs
			ci.draw_rect(Rect2(at + Vector2(-4, -3), Vector2(9, 6)), Color(0, 0, 0, 0.75))
			ci.draw_rect(Rect2(at + Vector2(-3, -2), Vector2(7, 2)), Color("b08a5a"))
			ci.draw_rect(Rect2(at + Vector2(-3, 0), Vector2(1, 2)), Color("7a5a3a"))
			ci.draw_rect(Rect2(at + Vector2(3, 0), Vector2(1, 2)), Color("7a5a3a"))


## The player's arrow at `at`, pointing along `dir`.
## The X of a buried chest.
static func draw_treasure_x(ci: CanvasItem, at: Vector2) -> void:
	for pass_no in 2:
		for i in range(-2, 3):
			for s: int in [1, -1]:
				if pass_no == 0:
					ci.draw_rect(Rect2(at + Vector2(i - 1, i * s - 1), Vector2(3, 3)), Color("141210"))
				else:
					ci.draw_rect(Rect2(at + Vector2(i, i * s), Vector2.ONE), Color("e0604a"))


static func draw_player_arrow(ci: CanvasItem, at: Vector2, dir: Vector2, color: Color = ARROW) -> void:
	var side := Vector2(-dir.y, dir.x)
	var tip := at + dir * 5.0
	var points := PackedVector2Array([tip, at - dir * 3.0 + side * 3.5, at - dir * 1.0, at - dir * 3.0 - side * 3.5])
	ci.draw_colored_polygon(points, color)
	points.append(tip)
	ci.draw_polyline(points, ARROW_EDGE, 1.0)


# ---------------------------------------------------------------- saving (SaveGame)


## Which tiles have been explored (a byte a tile, packed).
func save_state() -> Dictionary:
	var bytes := PackedByteArray()
	bytes.resize(_explored.size())
	for i in _explored.size():
		bytes[i] = roundi(_explored[i] * 255.0)
	return {"size": bytes.size(), "explored": bytes.compress(FileAccess.COMPRESSION_DEFLATE)}


func load_state(state: Dictionary) -> void:
	if _base == null or int(state.get("size", 0)) != _explored.size():
		return
	var bytes := (state["explored"] as PackedByteArray).decompress(_explored.size(), FileAccess.COMPRESSION_DEFLATE)
	if bytes.size() != _explored.size():
		return
	_shown.fill(Color.TRANSPARENT)
	for i in bytes.size():
		_explored[i] = bytes[i] / 255.0
		if bytes[i] > 0:
			var cell := Vector2i(i % _map_size.x, i / _map_size.x) * PX
			var col := _base.get_pixelv(cell)
			col.a = _explored[i]
			_shown.fill_rect(Rect2i(cell, Vector2i(PX, PX)), col)
	_texture.update(_shown)
	_last_cell = Vector2i(-9999, -9999)
