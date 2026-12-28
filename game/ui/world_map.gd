class_name WorldMap
extends Control
## Full world map (M, or the button on the minimap's corner), in the
## settings screen's dark medieval frame. Shows everything explored so far (the minimap's picture,
## group minimap), tilled plots, the camp icons with the camp's name, and the player's arrow;
## unexplored land stays dark. The wheel (or = / -) looks closer or shows more, up to the whole land; drag it, or
## W A S D, to look elsewhere. The game pauses while it is open. M or Esc closes it (Esc via the
## SettingsMenu, which first closes anything in group esc_closes). Group: world_map.

const RIBBON := preload("res://assets/art/ui/settings/ribbon.png")
## Pixels a tile, from the whole land to up close (at the usual 2x window 1.5 is 3 screen pixels a tile).
const SCALES: Array[float] = [0.4, 0.75, 1.5, 3.0]
const FRAME_PAD := Vector2(8, 22) # map inside the panel: left/right, top (under the banner)
const FOOTER := 14.0
const MARGIN := Vector2(14, 14) # panel to the edge of the screen
const DRAW_MS := 6.0 # a frame, for squares of the map not drawn yet
const BACKDROP := Color(0.02, 0.03, 0.04, 0.72)
const PANEL := Color("182029")
const PANEL_LIT := Color("242e3a")
const PANEL_DARK := Color("10151b")
const INK := Color("0c1014")
const CREAM := Color("caa982")
const DIM := Color("6f6455")
const UNEXPLORED := Color("0e1115")
const PLOT := Color("6a3f24")
const PLOT_WET := Color("3c2414")
const FONT_SIZE := 8

var _font: Font
var _minimap: Minimap
var _paused_by_me: bool = false
var _zoom: int = 2
var _middle := Vector2.ZERO # the spot of the land in the middle, in tiles
var _dragging := false


func _ready() -> void:
	add_to_group(&"world_map")
	add_to_group(&"esc_closes") # Esc closes it (SettingsMenu)
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	_font = get_theme_font(&"font", &"Label")
	visibility_changed.connect(_on_visibility_changed)


func open() -> void:
	if visible or (Coop.is_paused(get_tree()) and not _paused_by_me):
		return # not over the settings screen
	_minimap = get_tree().get_first_node_in_group(&"minimap") as Minimap
	if _minimap == null or _minimap.known_pages().is_empty():
		return
	_middle = _minimap.player().global_position / Minimap.TILE
	_zoom = 2
	visible = true


func close() -> void:
	visible = false


func toggle() -> void:
	if visible:
		close()
	else:
		open()


func _on_visibility_changed() -> void:
	if visible:
		_paused_by_me = not Coop.is_paused(get_tree())
		Coop.pause(get_tree(), true)
		queue_redraw()
	elif _paused_by_me:
		_paused_by_me = false
		Coop.pause(get_tree(), false)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"map"):
		toggle()
		get_viewport().set_input_as_handled()
	elif visible and (event.is_action_pressed(&"inventory") or event.is_action_pressed(&"interact")):
		get_viewport().set_input_as_handled() # nothing else while the map is up


func _gui_input(event: InputEvent) -> void:
	accept_event() # clicks on the map don't reach the game
	var mb := event as InputEventMouseButton
	if mb and mb.pressed and mb.is_action(&"ping", true) and map_rect().has_point(mb.position): # Alt + click on the map
		Pings.of(get_tree()).send(&"look", to_tile(mb.position) * Minimap.TILE)
		queue_redraw()
		return
	if mb and mb.button_index == MOUSE_BUTTON_LEFT:
		_dragging = mb.pressed
	elif mb and mb.pressed and mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		zoom(1 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else -1, mb.position)
	var motion := event as InputEventMouseMotion
	if motion and _dragging:
		look(_middle - motion.relative / tile_px())


## Looks `step` closer (or further) keeping what is under `at` where it is.
func zoom(step: int, at: Vector2 = Vector2.INF) -> void:
	var was := to_tile(at) if at != Vector2.INF else _middle
	_zoom = clampi(_zoom + step, 0, SCALES.size() - 1)
	look(_middle + was - to_tile(at) if at != Vector2.INF else _middle)


## Puts that spot of the land (in tiles) in the middle, as far as the land goes.
func look(middle: Vector2) -> void:
	var land := Rect2(_minimap.land())
	var half := map_rect().size / tile_px() / 2.0
	for k in 2:
		_middle[k] = land.get_center()[k] if half[k] * 2.0 >= land.size[k] else clampf(middle[k], land.position[k] + half[k], land.end[k] - half[k])
	queue_redraw()


func tile_px() -> float:
	return SCALES[_zoom]


func _process(delta: float) -> void:
	if not visible or _minimap == null:
		return
	var way := Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	if way != Vector2.ZERO:
		look(_middle + way * 260.0 / tile_px() * delta)
	for step: Array in [[&"zoom_in", 1], [&"zoom_out", -1]]:
		if InputMap.has_action(step[0]) and Input.is_action_just_pressed(step[0]):
			zoom(step[1])
	var pings := Pings.of(get_tree())
	if pings and not pings.marks.is_empty():
		queue_redraw()
	# squares he knows that have no picture yet get one, a few a frame
	var until := Time.get_ticks_usec() + int(DRAW_MS * 1000.0)
	var seen := map_rect()
	for page: Vector2i in _minimap.known_pages():
		if _minimap.page_texture(page, false) == null and seen.intersects(_page_rect(page)):
			_minimap.page_texture(page)
			queue_redraw()
			if Time.get_ticks_usec() > until:
				return


## The map's rectangle on screen.
func map_rect() -> Rect2:
	var panel := _panel_rect()
	return Rect2((panel.position + FRAME_PAD).floor(), (panel.size - Vector2(FRAME_PAD.x * 2.0, FRAME_PAD.y + FOOTER)).floor())


func _panel_rect() -> Rect2:
	return Rect2(MARGIN, size - MARGIN * 2.0)


func _page_rect(page: Vector2i) -> Rect2:
	var side := Vector2(Minimap.PAGE, Minimap.PAGE)
	return Rect2(to_map(Vector2(page) * side * Minimap.TILE), side * tile_px())


## Where a world position lands on the map.
func to_map(world: Vector2) -> Vector2:
	return map_rect().get_center() + (world / Minimap.TILE - _middle) * tile_px()


## The spot of the land (in tiles) at a point of the screen.
func to_tile(at: Vector2) -> Vector2:
	return _middle + (at - map_rect().get_center()) / tile_px()


## A thing of the map that lies in the frame.
func _in_frame(at: Vector2) -> bool:
	return map_rect().grow(-4.0).has_point(at)


func _draw() -> void:
	if _minimap == null:
		return
	draw_rect(Rect2(Vector2.ZERO, size), BACKDROP)
	var panel := _panel_rect()
	UiFrame.panel(self, panel)
	var r := map_rect()
	draw_rect(r, UNEXPLORED)
	for page: Vector2i in _minimap.known_pages():
		var picture := _minimap.page_texture(page, false)
		var whole := _page_rect(page)
		if picture == null or not whole.intersects(r):
			continue
		var part := whole.intersection(r)
		var k := picture.get_width() / whole.size.x
		draw_texture_rect_region(picture, part, Rect2((part.position - whole.position) * k, part.size * k))
	draw_rect(r.grow(1.0), INK, false, 1.0)
	var dot := Vector2.ONE * maxf(ceilf(tile_px()), 1.0)
	# Plots, camp icons, the camp's name, the player.
	var farm := _minimap.farm()
	if farm:
		for cell: Vector2i in farm.plots:
			if _minimap.is_explored(cell):
				_dot(cell, dot,
					PLOT_WET if farm.is_watered(cell) else PLOT)
	var home := get_tree().get_first_node_in_group(&"home") as Home
	if home:
		var rooms := home.map_tiles()
		for tile: Vector2i in rooms:
			if _minimap.is_explored(tile):
				_dot(tile, dot, rooms[tile])
	var fort := get_tree().get_first_node_in_group(&"fort") as Fort
	if fort:
		for tile: Vector2i in fort.map_tiles():
			if _minimap.is_explored(tile):
				_dot(tile, dot, fort.map_color(tile))
	for node in get_tree().get_nodes_in_group(&"map_icon"):
		var world := (node as Node2D).global_position
		if _minimap.is_explored(Vector2i((world / Minimap.TILE).floor())) and _in_frame(to_map(world)) and tile_px() >= 0.7:
			Minimap.draw_map_icon(self, String(node.get_meta(&"map_icon", "")), to_map(world).round())
	var camp := _minimap.camp_position()
	if camp != Vector2.INF and _in_frame(to_map(camp)):
		_text_centered("THE TOWN", to_map(camp) + Vector2(0, -9), CREAM)
	var yard := OldGraveyard.AT.get_center() # once he has been there
	if get_tree().get_first_node_in_group(&"old_graveyard") and _minimap.is_explored(yard) and _in_frame(to_map(Vector2(yard * 16))):
		Minimap.draw_map_icon(self, "graves", to_map(Vector2(yard * 16)).round())
		if tile_px() >= 0.7:
			_text_centered(OldGraveyard.NAME, to_map(Vector2(yard * 16)) + Vector2(0, -7), CREAM)
	var town := get_tree().get_first_node_in_group(&"settlement") as Settlement
	if town:
		for m in town.rumours.marks: # heard of in the tavern
			if _in_frame(to_map(m["at"])):
				Minimap.draw_map_icon(self, "den", to_map(m["at"]).round())
	var treasure := get_tree().get_first_node_in_group(&"treasure") as BuriedTreasure
	if treasure:
		for m in treasure.marks: # shown on unexplored ground too: that is what a treasure map is for
			if _in_frame(to_map(m["at"])):
				Minimap.draw_treasure_x(self, to_map(m["at"]).round())
	var player := _minimap.player()
	if player and _in_frame(to_map(player.global_position)):
		Minimap.draw_player_arrow(self, to_map(player.global_position).round(), Player.facing_vector(player.facing))
	if Coop.active():
		for who: Array in Coop.me.others():
			var knight := (who[3] as RemotePlayer).knight
			if not _in_frame(to_map(knight.global_position)):
				continue
			Minimap.draw_player_arrow(self, to_map(knight.global_position).round(), Player.facing_vector(knight.facing), who[1])
			_text_centered(who[0], to_map(knight.global_position) + Vector2(0, -7), who[1])
	var pings := Pings.of(get_tree())
	for m: Dictionary in pings.marks if pings else []:
		if _in_frame(to_map(m["at"])):
			Pings.draw_dot(self, to_map(m["at"]).round(), m)
	# Banner and footer.
	var ribbon_pos := Vector2(panel.position.x + (panel.size.x - RIBBON.get_width()) / 2.0, panel.position.y - 7).floor()
	draw_texture(RIBBON, ribbon_pos)
	_text_centered("WHISPERWOOD", Vector2(ribbon_pos.x + RIBBON.get_width() / 2.0, ribbon_pos.y + 11), INK)
	_text_centered("WHEEL  ZOOM     DRAG  MOVE     M / ESC  CLOSE", Vector2(panel.get_center().x, panel.end.y - 4), DIM)


func _dot(tile: Vector2i, dot: Vector2, color: Color) -> void:
	var at := to_map(Vector2(tile * Minimap.TILE)).floor()
	if map_rect().has_point(at):
		draw_rect(Rect2(at, dot), color)


func _text_centered(t: String, center: Vector2, colour: Color) -> void:
	var w := _font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
	var at := Vector2(center.x - w / 2.0, center.y).floor()
	draw_string(_font, at + Vector2(1, 1), t, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, Color(0, 0, 0, 0.7))
	draw_string(_font, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, colour)
