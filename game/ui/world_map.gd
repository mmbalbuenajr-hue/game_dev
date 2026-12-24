class_name WorldMap
extends Control
## Full world map (M, or the button on the minimap's corner): the whole map on one screen, in the
## settings screen's dark medieval frame. Shows everything explored so far (the minimap's picture,
## group minimap), tilled plots, the camp icons with the camp's name, and the player's arrow;
## unexplored land stays dark. The game pauses while it is open. M or Esc closes it (Esc via the
## SettingsMenu, which first closes anything in group esc_closes). Group: world_map.

const RIBBON := preload("res://assets/art/ui/settings/ribbon.png")
## Map pixels per tile (1.5 fits the 304x202 map on the 640x360 screen; 3 screen pixels per tile
## at the usual 2x window, so the minimap's 3-pixel tiles show 1:1).
const SCALE := 1.5
const FRAME_PAD := Vector2(8, 22) # map inside the panel: left/right, top (under the banner)
const FOOTER := 14.0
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
	if _minimap == null or _minimap.world_texture() == null:
		return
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


## The map's rectangle on screen (whole map, SCALE pixels per tile).
func map_rect() -> Rect2:
	if _minimap == null:
		return Rect2()
	var map_px := Vector2(_minimap.map_size()) * SCALE
	var panel := _panel_rect()
	return Rect2((panel.position + FRAME_PAD).floor(), map_px)


func _panel_rect() -> Rect2:
	var map_px := Vector2(_minimap.map_size()) * SCALE
	var panel_size := map_px + Vector2(FRAME_PAD.x * 2.0, FRAME_PAD.y + FOOTER)
	return Rect2(((size - panel_size) / 2.0).floor(), panel_size)


## Where a world position lands on the map.
func to_map(world: Vector2) -> Vector2:
	return map_rect().position + world / Minimap.TILE * SCALE


func _draw() -> void:
	if _minimap == null:
		return
	draw_rect(Rect2(Vector2.ZERO, size), BACKDROP)
	var panel := _panel_rect()
	UiFrame.panel(self, panel)
	var r := map_rect()
	draw_rect(r, UNEXPLORED)
	draw_texture_rect(_minimap.world_texture(), r, false)
	draw_rect(r.grow(1.0), INK, false, 1.0)
	# Plots, camp icons, the camp's name, the player.
	var farm := _minimap.farm()
	if farm:
		for cell: Vector2i in farm.plots:
			if _minimap.is_explored(cell):
				draw_rect(Rect2(to_map(Vector2(cell * Minimap.TILE)).floor(), Vector2(2, 2)),
					PLOT_WET if farm.is_watered(cell) else PLOT)
	var home := get_tree().get_first_node_in_group(&"home") as Home
	if home:
		var rooms := home.map_tiles()
		for tile: Vector2i in rooms:
			if _minimap.is_explored(tile):
				draw_rect(Rect2(to_map(Vector2(tile * Minimap.TILE)).floor(), Vector2(2, 2)), rooms[tile])
	var fort := get_tree().get_first_node_in_group(&"fort") as Fort
	if fort:
		for tile: Vector2i in fort.map_tiles():
			if _minimap.is_explored(tile):
				draw_rect(Rect2(to_map(Vector2(tile * Minimap.TILE)).floor(), Vector2(2, 2)), fort.map_color(tile))
	for node in get_tree().get_nodes_in_group(&"map_icon"):
		var world := (node as Node2D).global_position
		if _minimap.is_explored(Vector2i((world / Minimap.TILE).floor())):
			Minimap.draw_map_icon(self, String(node.get_meta(&"map_icon", "")), to_map(world).round())
	var camp := _minimap.camp_position()
	if camp != Vector2.INF and _minimap.is_explored(Vector2i((camp / Minimap.TILE).floor())):
		_text_centered("THE OLD CAMP", to_map(camp) + Vector2(0, -9), CREAM)
	var treasure := get_tree().get_first_node_in_group(&"treasure") as BuriedTreasure
	if treasure:
		for m in treasure.marks: # shown on unexplored ground too: that is what a treasure map is for
			Minimap.draw_treasure_x(self, to_map(m["at"]).round())
	var player := _minimap.player()
	if player:
		Minimap.draw_player_arrow(self, to_map(player.global_position).round(), Player.facing_vector(player.facing))
	if Coop.active():
		for who: Array in Coop.me.others():
			var knight := (who[3] as RemotePlayer).knight
			Minimap.draw_player_arrow(self, to_map(knight.global_position).round(), Player.facing_vector(knight.facing), who[1])
			_text_centered(who[0], to_map(knight.global_position) + Vector2(0, -7), who[1])
	# Banner and footer.
	var ribbon_pos := Vector2(panel.position.x + (panel.size.x - RIBBON.get_width()) / 2.0, panel.position.y - 7).floor()
	draw_texture(RIBBON, ribbon_pos)
	_text_centered("WHISPERWOOD", Vector2(ribbon_pos.x + RIBBON.get_width() / 2.0, ribbon_pos.y + 11), INK)
	_text_centered("M / ESC  CLOSE", Vector2(panel.get_center().x, panel.end.y - 4), DIM)


func _text_centered(t: String, center: Vector2, colour: Color) -> void:
	var w := _font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
	var at := Vector2(center.x - w / 2.0, center.y).floor()
	draw_string(_font, at + Vector2(1, 1), t, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, Color(0, 0, 0, 0.7))
	draw_string(_font, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, colour)
