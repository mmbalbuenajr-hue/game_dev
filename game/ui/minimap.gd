class_name Minimap
extends Control
## Top-right minimap: a round window in a painted iron ring on the land round the player, painted like an old map on parchment
## (MapLand). Only what he has seen shows (uncovered in a circle round him as he walks), the rest is dark leather. Painted signs
## (MapArt) for the bonfire, the well and so on, an arrowhead for the player; the name of the place on the plate under it.
## It also keeps what is known of the land, square by square, for both maps: page_texture() says what is where, not colours.
## The world is found through groups: "world_ground" (TileMapLayer), "player", "map_icon" (meta map_icon = a name of
## MapArt.PINS), "farm_land". The button in its corner (or M) opens the full WorldMap. Group: minimap.

const TILE := 16
const PAGE := WildsGen.CHUNK # tiles
const PX := 3 # pixels per tile in the squares
const SHOWN := 2.5 # screen px a tile
const VIEW := Vector2(73, 73) # the window in the ring, in screen pixels (29 x 29 tiles)
const EDGE := 32.0 # marks stay this near its middle
const FRAME := Vector2(84, 95) # the slim painted ring and the name plate under it (HudArt)
const AT := Vector2(42, 42) - VIEW / 2.0 # the window in it
const NAME_PLATE := Rect2(9, 79, 66, 16)
const REVEAL_RADIUS := 12.0 # tiles
const START_REVEAL := 15.0
const PIN := 18.0 # a sign's height, with the room round it
## What the squares hold: red = bare earth, green = trees (rocks: half), blue = water. Red and blue together is something built, green says what.
const FLOOR := Color(1.0, 0.1, 1.0)
const WALL := Color(1.0, 0.46, 1.0)
const DOOR := Color(1.0, 0.72, 1.0)
const FORT := Color(1.0, 1.0, 1.0)
const PLOT := Color(0.33, 0.2, 0.11, 0.8)
const PLOT_WET := Color(0.17, 0.1, 0.06, 0.85)
const NAME := Color("e8dcc0")
## Area names: within this many tiles of the bonfire it's the camp.
const CAMP_RADIUS := 25.0

var _player: Player
var _season: StringName = &""
var _ground: TileMapLayer
var _farm: FarmLand
## The land in squares of PAGE tiles: the first tile / PAGE -> how much of each tile he knows (0..255).
var _explored: Dictionary = {}
## Their pictures, made when they are first looked at: -> {"base": Image, "shown": Image, "texture": ImageTexture}
var _pages: Dictionary = {}
var _warmth: Dictionary = {} # ground tile -> how much it looks like bare dirt (0..1)
var _far_cell := Vector2i(-9999, -9999)
var _last_cell := Vector2i(-9999, -9999)
## Houses and walls, part of the pictures: tile -> colour.
var _built: Dictionary = {}
var _built_old: float = 0.0 ## > 0: something was built, looked at again when it runs out
var _stale: Dictionary = {} # pages to be drawn anew
var _job: Dictionary = {} # the page being drawn, a little each frame
var _drawn_at := Vector3i.ZERO
var _rest: float = 0.0
var _fire_pos := Vector2.INF
var _window: MapLand # the land, round
var _marks: Node2D # what is marked on it
var _ring: Node2D # the painted frame, over them
var _name_label: Label # (what place it is; the plate shows it in the medieval hand)
var _sub_label: Label


func _ready() -> void:
	add_to_group(&"minimap")
	custom_minimum_size = FRAME
	size = FRAME
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_window = MapLand.new(self, true)
	_window.position = AT
	_window.size = VIEW
	add_child(_window)
	_marks = RoundButton.painted(self, _draw_marks)
	_marks.show_behind_parent = false
	_marks.position = _window.position
	_ring = RoundButton.painted(self, _paint_ring)
	_ring.show_behind_parent = false
	_add_maximize_button()
	_name_label = _make_label(NAME, 0.0)
	_sub_label = _make_label(NAME, 0.0)
	_bind.call_deferred()


## Small "expand" button in the top-right corner: opens the full world map.
func _add_maximize_button() -> void:
	var button := Control.new()
	button.name = "Maximize"
	button.position = Vector2(66, 62)
	button.size = Vector2(16, 16)
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.tooltip_text = "World map (M)"
	button.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	button.draw.connect(func() -> void:
		var hot := button.get_global_rect().has_point(button.get_global_mouse_position())
		button.draw_texture_rect(HudArt.tex("socket"), Rect2(Vector2.ZERO, button.size), false)
		HudArt.icon(button, &"map", Rect2(3, 3, 10, 10), Color(1.6, 1.5, 1.35) if hot else Color(1.15, 1.1, 1.0)))
	button.gui_input.connect(func(event: InputEvent) -> void:
		var mb := event as InputEventMouseButton
		if mb and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			get_tree().call_group(&"world_map", &"open")
			button.accept_event())
	button.mouse_entered.connect(button.queue_redraw)
	button.mouse_exited.connect(button.queue_redraw)
	add_child(button)


# ---------------------------------------------------------------- shared with WorldMap

## The land's tiles.
func land() -> Rect2i:
	return Wilds.land(get_tree())


## The squares of the land he has seen something of.
func known_pages() -> Array:
	return _explored.keys()


## What is where in a square (PX pixels a tile, see FLOOR; what he doesn't know is transparent). With `make` false: null if it
## hasn't been drawn yet.
func page_texture(page: Vector2i, make: bool = true) -> Texture2D:
	if make and _explored.has(page) and (not _pages.has(page) or _stale.has(page)):
		_make_page(page)
	return _pages[page]["texture"] if _pages.has(page) else null


func known(cell: Vector2i) -> float:
	var page := _page_of(cell)
	if not _explored.has(page):
		return 0.0
	var at := cell - page * PAGE
	return (_explored[page] as PackedByteArray)[at.y * PAGE + at.x] / 255.0


func is_explored(cell: Vector2i) -> bool:
	return known(cell) >= 0.5


static func _page_of(cell: Vector2i) -> Vector2i:
	return Vector2i((Vector2(cell) / PAGE).floor())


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
	label.visible = false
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
	_measure_ground()
	for g: StringName in [&"home", &"fort"]:
		var n := get_tree().get_first_node_in_group(g)
		if n:
			n.connect(&"changed", func() -> void: _built_old = 0.25 if _built_old <= 0.0 else _built_old)
	_look_at_built()
	_reveal(Vector2(_player.current_cell()), START_REVEAL)
	_update_name()
	var harvesting := get_tree().get_first_node_in_group(&"harvesting")
	if harvesting and harvesting.has_signal(&"object_broken"):
		harvesting.connect(&"object_broken", func(at: Vector2, _tree: bool) -> void: refresh_around(at))


func season() -> StringName:
	return _season


## The land in the new season's colours (Seasons).
func set_season(season_: StringName) -> void:
	_season = season_
	_rest = 0.0


## How much each ground tile's picture looks like bare dirt, spread over the darkest to the lightest.
func _measure_ground() -> void:
	var src := _ground.tile_set.get_source(0) as TileSetAtlasSource
	var lo := INF
	var hi := -INF
	for i in src.get_tiles_count():
		var at := src.get_tile_id(i)
		_warmth[at] = _tile_warmth(Vector3i(0, at.x, at.y))
		lo = minf(lo, _warmth[at])
		hi = maxf(hi, _warmth[at])
	for at: Vector2i in _warmth:
		_warmth[at] = smoothstep(0.25, 0.75, inverse_lerp(lo, hi, _warmth[at])) if hi > lo else 0.0


## Draws a square of the land: ground, water, what stands on it, then as much of it as he knows.
func _make_page(page: Vector2i) -> void:
	var job := _new_job(page)
	while not _work_on(job):
		pass
	if _job.get("page") == page:
		_job = {}


## Is what grows on a page and round it worked out (Wilds does that beside the game)?
func _known(page: Vector2i) -> bool:
	var wilds := Wilds.of(get_tree())
	var all := true
	if wilds:
		for y in range(-1, 2):
			for x in range(-1, 2):
				if Wilds._has_wild(page + Vector2i(x, y)) and not wilds.knows(page + Vector2i(x, y)):
					all = false
	return all


func _new_job(page: Vector2i) -> Dictionary:
	_stale.erase(page)
	return {"page": page, "base": Image.create(PAGE * PX, PAGE * PX, false, Image.FORMAT_RGBA8), "row": 0}


## One step of it: a neighbour's plan, a row of ground, what stands there, or the last look. True when it is done.
func _work_on(job: Dictionary) -> bool:
	var page: Vector2i = job["page"]
	var base: Image = job["base"]
	var from := page * PAGE
	var row: int = job["row"]
	job["row"] = row + 1
	var wilds := Wilds.of(get_tree())
	if row < 9:
		var near := page + Vector2i(row % 3 - 1, row / 3 - 1)
		if wilds and Wilds._has_wild(near) and not WildsGen.CORE.encloses(Rect2i(from, Vector2i(PAGE, PAGE)).grow(3)):
			wilds.data(near)
		return false
	row -= 9
	if row < PAGE:
		var water := get_tree().get_first_node_in_group(&"world_water") as TileMapLayer
		for x in PAGE:
			var cell := from + Vector2i(x, row)
			var picture := wilds.atlas(cell) if wilds else _ground.get_cell_atlas_coords(cell)
			if picture.x < 0:
				continue
			var color := Color(float(_warmth.get(picture, 0.0)), 0.0, 0.0)
			var data := water.get_cell_tile_data(cell) if water else null
			var share := float(data.get_custom_data("water")) if data else 0.0
			if share > 0.0:
				color = Color(color.r * (1.0 - share) if share < 0.5 else 0.0, 0.0, share)
			base.fill_rect(Rect2i(Vector2i(x, row) * PX, Vector2i(PX, PX)), color)
		return false
	if row == PAGE:
		job["solids"] = _solids(Rect2i(from, Vector2i(PAGE, PAGE)).grow(3))
		return false
	var solids: Array = job["solids"]
	if not solids.is_empty(): # Trees as round crowns, rocks / logs / stumps (anything else solid) as spots.
		for thing: Array in solids.slice(0, 12):
			var foot := Vector2((thing[0] / TILE).floor()) - Vector2(from)
			if thing[1]:
				_disc(base, foot + Vector2(0.5, -1.5), 1.9)
			if Rect2(0, 0, PAGE, PAGE).has_point(foot):
				_disc(base, foot + Vector2(0.5, 0.5), 0.6, 0.75)
		job["solids"] = solids.slice(12)
		return false
	var shown := base.duplicate() as Image
	var seen: PackedByteArray = _explored[page]
	for y in PAGE:
		for x in PAGE:
			_show_tile(page, base, shown, x, y, seen[y * PAGE + x])
	_pages[page] = {"base": base, "shown": shown, "texture": ImageTexture.create_from_image(shown)}
	_rest = 0.0
	return true


func _show_tile(page: Vector2i, base: Image, shown: Image, x: int, y: int, seen: int) -> void:
	var at := Vector2i(x, y)
	var built: Variant = _built.get(page * PAGE + at)
	if built != null and seen >= 128:
		shown.fill_rect(Rect2i(at * PX, Vector2i(PX, PX)), built)
	elif seen == 255:
		shown.blit_rect(base, Rect2i(at * PX, Vector2i(PX, PX)), at * PX)
	else:
		var col := base.get_pixel(x * PX, y * PX)
		col.a = seen / 255.0
		shown.fill_rect(Rect2i(at * PX, Vector2i(PX, PX)), col)


## Houses and log walls as they stand now; what differs from before is painted over.
func _look_at_built() -> void:
	var now := {}
	var home := get_tree().get_first_node_in_group(&"home") as Home
	if home:
		now = home.map_tiles()
	var fort := get_tree().get_first_node_in_group(&"fort") as Fort
	if fort:
		for tile: Vector2i in fort.map_tiles():
			now[tile] = fort.map_color(tile)
	var differs: Array = now.keys().filter(func(t: Vector2i) -> bool: return _built.get(t) != now[t])
	differs.append_array(_built.keys().filter(func(t: Vector2i) -> bool: return not now.has(t)))
	_built = now
	var changed := {}
	for t: Vector2i in differs:
		var page := _page_of(t)
		if _pages.has(page):
			var at := t - page * PAGE
			_show_tile(page, _pages[page]["base"], _pages[page]["shown"], at.x, at.y, (_explored[page] as PackedByteArray)[at.y * PAGE + at.x])
			changed[page] = true
	_upload(changed)


func _upload(changed: Dictionary) -> void:
	for page: Vector2i in changed:
		(_pages[page]["texture"] as ImageTexture).update(_pages[page]["shown"])
	if not changed.is_empty():
		_rest = 0.0


## What stands in an area: [its foot, is it a tree]. In the wilds by what grows there (it may not be up).
func _solids(area: Rect2i) -> Array:
	var out: Array = []
	for node in _solid_objects(area):
		if WildsGen.CORE.has_point(Vector2i((node.global_position / TILE).floor())) or Wilds.of(get_tree()) == null:
			out.append([node.global_position, node.has_node("Canopy") and not node.has_meta(&"map_icon")])
	var wilds := Wilds.of(get_tree())
	if wilds == null or WildsGen.CORE.encloses(area):
		return out
	var gone := {}
	var harvesting := get_tree().get_first_node_in_group(&"harvesting") as Harvesting
	if harvesting:
		for at in harvesting._broken:
			gone[Vector2i(at.round())] = true
	for y in range(floori(float(area.position.y) / PAGE), floori(float(area.end.y - 1) / PAGE) + 1):
		for x in range(floori(float(area.position.x) / PAGE), floori(float(area.end.x - 1) / PAGE) + 1):
			if not Wilds._has_wild(Vector2i(x, y)):
				continue
			for p: Array in wilds.data(Vector2i(x, y))["props"]:
				if area.has_point(Vector2i(((p[1] as Vector2) / TILE).floor())) and not gone.has(Vector2i((p[1] as Vector2).round())) \
						and (wilds.gen._feet[p[0]] as Vector2).x > 0.0:
					out.append([p[1], WildsGen.is_tree(p[0])])
	return out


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
		if node == _player or not node is Node2D or not area.has_point(Vector2i(((node as Node2D).global_position / TILE).floor())):
			continue
		if not node.has_node("Body") or node.is_queued_for_deletion() or (node is Harvestable and (node as Harvestable).is_breaking()):
			continue
		out.append(node as Node2D)
	return out


## The land around `world` has changed (a tree was felled, a rock broken there): drawn anew.
func refresh_around(world: Vector2) -> void:
	var cell := Vector2i((world / TILE).floor())
	for corner: Vector2i in [Vector2i(-3, -4), Vector2i(3, -4), Vector2i(-3, 2), Vector2i(3, 2)]:
		_stale[_page_of(cell + corner)] = true


## Something that stands there, round (radius in tiles, centre in tiles).
func _disc(img: Image, center: Vector2, radius: float, much: float = 1.0) -> void:
	var c := center * PX
	var r := radius * PX
	for y in range(floori(c.y - r), ceili(c.y + r) + 1):
		for x in range(floori(c.x - r), ceili(c.x + r) + 1):
			if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height() \
					and Vector2(x + 0.5, y + 0.5).distance_to(c) <= r:
				var was := img.get_pixel(x, y)
				img.set_pixel(x, y, Color(was.r, maxf(was.g, much), was.b))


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


## Uncovers the ground within `radius` tiles (soft edge).
func _reveal(center: Vector2, radius: float) -> void:
	var r := ceili(radius)
	var all := land()
	var changed := {}
	for y in range(int(center.y) - r, int(center.y) + r + 1):
		for x in range(int(center.x) - r, int(center.x) + r + 1):
			var cell := Vector2i(x, y)
			var a := roundi(clampf((radius - Vector2(cell).distance_to(center)) / 2.0, 0.0, 1.0) * 255.0)
			if a <= 0 or not all.has_point(cell):
				continue
			var page := _page_of(cell)
			if not _explored.has(page):
				var blank := PackedByteArray()
				blank.resize(PAGE * PAGE)
				_explored[page] = blank
			var at := cell - page * PAGE
			var i := at.y * PAGE + at.x
			if a <= int(_explored[page][i]):
				continue
			_explored[page][i] = a # (a cast here would write to a copy)
			if _pages.has(page):
				_show_tile(page, _pages[page]["base"], _pages[page]["shown"], at.x, at.y, a)
				changed[page] = true
	_upload(changed)


const BUDGET_US := 900 ## of a frame for drawing the land


func _process(delta: float) -> void:
	if _player == null or _ground == null:
		return
	var cell := _player.current_cell()
	if cell != _last_cell:
		_last_cell = cell
		if _player.is_flying(): # from up there he sees twice as far (looked at every few tiles: he is fast)
			if _far_cell.distance_squared_to(cell) >= 16:
				_far_cell = cell
				_reveal(Vector2(cell), REVEAL_RADIUS * 2.0)
		else:
			_reveal(Vector2(cell), REVEAL_RADIUS)
		_update_name()
	if _built_old > 0.0:
		_built_old -= delta
		if _built_old <= 0.0:
			_look_at_built()
	var until := Time.get_ticks_usec() + BUDGET_US
	if _job.is_empty():
		for page in _window.pages():
			if _explored.has(page) and (not _pages.has(page) or _stale.has(page)):
				_job = _new_job(page)
				break
	var known := _job.is_empty() or _known(_job["page"])
	while known and not _job.is_empty() and Time.get_ticks_usec() < until:
		if _work_on(_job):
			_job = {}
	# redrawn when the picture would move by half a pixel, else a few times a second
	_rest -= delta
	var at := (_player.global_position / TILE * SHOWN * 2.0).round()
	var where := Vector3i(int(at.x), int(at.y), hash(_player.facing))
	if where != _drawn_at or _rest <= 0.0:
		_drawn_at = where
		_rest = 0.25
		_window.look(at / SHOWN / 2.0, SHOWN)
		_marks.queue_redraw()


func _update_name() -> void:
	var at_camp := TownPlan.TOWN.has_point(_player.current_cell())
	var pond := pond_near(_player.global_position)
	var river := Rivers.name_near(_player.global_position) if Rivers.of(get_tree()) else ""
	var in_yard := OldGraveyard.holds(_player.current_cell())
	var region := WildsGen.region_name(_player.current_cell())
	if Lairland.strength(Vector2(_player.current_cell())) > 0.12:
		region = Lairland.name_at(Vector2(_player.current_cell()))
	if at_camp:
		var house := TownPlan.building_at(_player.current_cell())
		_name_label.text = String(TownPlan.BUILDINGS[house]["name"]) if house != &"" else "THE TOWN"
	elif pond and (river == "" or not Rivers.of(get_tree()).is_river(_player.global_position)):
		_name_label.text = String(pond.get_meta(&"pond_name", "POND"))
	elif in_yard:
		_name_label.text = OldGraveyard.NAME
	elif not GoblinCamp.near(Vector2(_player.current_cell())).is_empty():
		_name_label.text = GoblinCamps.title_of(GoblinCamp.near(Vector2(_player.current_cell())))
	else:
		_name_label.text = river if river != "" else region
	_sub_label.text = region if at_camp or pond or in_yard or river != "" else Lairland.name_at(Vector2(_player.current_cell())) if Territory.zone(Vector2(_player.current_cell())) > 0 else "WILDS"
	_ring.queue_redraw()


## The frame, and the name of the place on its plate.
func _paint_ring(on: Node2D) -> void:
	on.draw_texture_rect(HudArt.tex("map"), Rect2(Vector2.ZERO, FRAME), false)
	var middle := NAME_PLATE.get_center()
	var name_ := HudArt.plain(_name_label.text)
	var big := 10
	while big > 7 and HudArt.width(name_, big) > NAME_PLATE.size.x - 8.0:
		big -= 1
	HudArt.words(on, Vector2(middle.x - HudArt.width(name_, big) / 2.0, middle.y + 3.0), name_, big, NAME)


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
	return _window.to_view(world)


func _draw_marks(on: Node2D) -> void:
	if _player == null or _ground == null:
		return
	if _farm:
		for cell: Vector2i in _farm.plots:
			var p := to_view(Vector2(cell * TILE))
			if p.distance_to(VIEW / 2.0) < EDGE + 2.0 and is_explored(cell):
				on.draw_rect(Rect2(p, Vector2(SHOWN, SHOWN)), PLOT_WET if _farm.is_watered(cell) else PLOT)
	var signs: Array = [] # [kind, where on it], those further down over the others
	for node in get_tree().get_nodes_in_group(&"map_icon"):
		var world := (node as Node2D).global_position
		if is_explored(Vector2i((world / TILE).floor())):
			signs.append([StringName(node.get_meta(&"map_icon", "")), to_view(world)])
	var town := get_tree().get_first_node_in_group(&"settlement") as Settlement
	if town:
		for m in town.rumours.marks:
			signs.append([&"den", to_view(m["at"])])
	signs.sort_custom(func(a: Array, b: Array) -> bool: return a[1].y < b[1].y)
	for mark: Array in signs:
		if (mark[1] - Vector2(0, PIN * 0.4)).distance_to(VIEW / 2.0) < EDGE:
			MapArt.pin(on, mark[0], mark[1], PIN)
	var treasure := get_tree().get_first_node_in_group(&"treasure") as BuriedTreasure
	if treasure:
		for m in treasure.marks:
			if to_view(m["at"]).distance_to(VIEW / 2.0) < EDGE:
				MapArt.pin(on, &"treasure", to_view(m["at"]), 13.0)
	if Coop.active():
		for who: Array in Coop.me.others(): # the others: on the map, or an arrow at its edge toward them
			var knight := (who[3] as RemotePlayer).knight
			var at := to_view(knight.global_position)
			var off := at - VIEW / 2.0
			if off.length() > EDGE:
				MapArt.arrow(on, VIEW / 2.0 + off.normalized() * EDGE, off.normalized(), 13.0, who[1])
			else:
				MapArt.arrow(on, at, Player.facing_vector(knight.facing), 14.0, who[1])
	MapArt.arrow(on, VIEW / 2.0, Player.facing_vector(_player.facing), 19.0, Color(1.25, 1.1, 0.8))
	var pings := Pings.of(get_tree())
	for m: Dictionary in pings.marks if pings else []: # out of the window: at its edge
		var off := to_view(m["at"]) - VIEW / 2.0
		Pings.draw_dot(on, (VIEW / 2.0 + off.limit_length(EDGE)).round(), m)


# ---------------------------------------------------------------- saving (SaveGame)


## How much he knows of each square of the land (a byte a tile, packed).
func save_state() -> Dictionary:
	var out := {}
	for page: Vector2i in _explored:
		out[page] = (_explored[page] as PackedByteArray).compress(FileAccess.COMPRESSION_DEFLATE)
	return {"pages": out}


func load_state(state: Dictionary) -> void:
	_explored.clear()
	_pages.clear()
	var saved: Dictionary = state.get("pages", {})
	for page: Vector2i in saved:
		var bytes := (saved[page] as PackedByteArray).decompress(PAGE * PAGE, FileAccess.COMPRESSION_DEFLATE)
		if bytes.size() == PAGE * PAGE:
			_explored[page] = bytes
	_last_cell = Vector2i(-9999, -9999)
