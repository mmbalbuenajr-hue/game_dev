class_name WorldMap
extends Control
## Full world map (M, or the button on the minimap's ring) in a frame of forged iron. Everything he has seen so far, painted on old parchment
## (MapLand, the minimap's squares), dark leather where he hasn't been; painted signs (MapArt) for the bonfire, the boat, dens he heard of and, closer
## up, each house of the town by its trade; what the mouse is on is named on the lower plate. The wheel (or = / -) looks closer or shows more, up to
## the whole land; drag it, or W A S D, to look elsewhere. The game pauses while it is open. M or Esc closes it (Esc via the
## SettingsMenu, which first closes anything in group esc_closes). Group: world_map.

## Pixels a tile, from the whole land to up close (at the usual 2x window 1.5 is 3 screen pixels a tile).
const SCALES: Array[float] = [0.33, 0.75, 1.5, 3.0, 5.0]
## The hole in the frame, and its two plates (MapArt.FRAME, 640 x 360); the skull hangs in the middle of the upper one.
const HOLE := Rect2(22, 41, 596, 291)
const PLATES: Array[Rect2] = [Rect2(214, 21, 94, 25), Rect2(332, 21, 94, 25), Rect2(272, 326, 96, 19)]
const DRAW_MS := 6.0 # a frame, for squares of the map not drawn yet
const BACKDROP := Color(0.02, 0.017, 0.013, 0.93)
const BONE := Color("e2d3ae")
const DIM := Color("a08d68")
const PIN := 28.0 # a sign's height, with the room round it
const HOUSES_FROM := 2.5 ## px a tile: from here on the houses are marked
const NAMES_FROM := 4.0 ## and named

var _minimap: Minimap
var _paused_by_me: bool = false
var _zoom: int = 2
var _middle := Vector2.ZERO # the spot of the land in the middle, in tiles
var _dragging := false
var _land: MapLand
var _marks: Node2D
var _frame: Node2D
var _signs: Array = [] # [sign, where on the screen, its name], as last drawn
var _under: String = "" # what the mouse is on


func _ready() -> void:
	add_to_group(&"world_map")
	add_to_group(&"esc_closes") # Esc closes it (SettingsMenu)
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	visibility_changed.connect(_on_visibility_changed)
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	get_viewport().size_changed.connect(_settle)
	_settle()


## It is drawn for 640 x 360; on a larger view it lies in the middle.
func _settle() -> void:
	size = SettingsMenu.SCREEN
	position = ((get_viewport().get_visible_rect().size - size) / 2.0).floor()
	queue_redraw()


func open() -> void:
	if visible or (Coop.is_paused(get_tree()) and not _paused_by_me):
		return # not over the settings screen
	_minimap = get_tree().get_first_node_in_group(&"minimap") as Minimap
	if _minimap == null or _minimap.known_pages().is_empty():
		return
	if _land == null:
		_land = MapLand.new(_minimap, false)
		_land.position = HOLE.position
		_land.size = HOLE.size
		_land.clip_contents = true
		add_child(_land)
		_marks = RoundButton.painted(self, _draw_marks)
		_frame = RoundButton.painted(self, _draw_frame)
		_marks.show_behind_parent = false
		_frame.show_behind_parent = false
	_zoom = 2
	visible = true
	look(_minimap.player().global_position / Minimap.TILE)
	_name_under(to_map(_minimap.player().global_position))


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
	if mb and mb.pressed and mb.is_action(&"ping", true) and map_rect().has_point(mb.position): # a click with the wheel on the map
		Pings.of(get_tree()).send(&"look", to_tile(mb.position) * Minimap.TILE)
		_marks.queue_redraw()
		return
	if mb and mb.button_index == MOUSE_BUTTON_LEFT:
		_dragging = mb.pressed
	elif mb and mb.pressed and mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		zoom(1 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else -1, mb.position)
	var motion := event as InputEventMouseMotion
	if motion and _dragging:
		look(_middle - motion.relative / tile_px())
	elif motion:
		_name_under(motion.position)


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
	_show()


## Paints it anew.
func _show() -> void:
	_land.look(_middle, tile_px())
	_marks.queue_redraw()
	_frame.queue_redraw()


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
		_marks.queue_redraw()
	# squares he knows that have no picture yet get one, a few a frame
	var until := Time.get_ticks_usec() + int(DRAW_MS * 1000.0)
	var seen := map_rect()
	for page: Vector2i in _minimap.known_pages():
		if _minimap.page_texture(page, false) == null and seen.intersects(_page_rect(page)):
			_minimap.page_texture(page)
			_show()
			if Time.get_ticks_usec() > until:
				return


## The map's rectangle on screen.
func map_rect() -> Rect2:
	return HOLE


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
	draw_rect(Rect2(-position, get_viewport().get_visible_rect().size + Vector2(2, 2)), BACKDROP)


func _draw_marks(on: Node2D) -> void:
	if _minimap == null:
		return
	var px := tile_px()
	var tile := Vector2.ONE * maxf(px, 1.0)
	var farm := _minimap.farm()
	if farm:
		for cell: Vector2i in farm.plots:
			var at := to_map(Vector2(cell * Minimap.TILE))
			if _minimap.is_explored(cell) and _in_frame(at):
				on.draw_rect(Rect2(at, tile), Minimap.PLOT_WET if farm.is_watered(cell) else Minimap.PLOT)
	_find_signs()
	for mark: Array in _signs:
		MapArt.pin(on, mark[0], mark[1], mark[3])
	# names on the land itself
	var camp := _minimap.camp_position()
	if camp != Vector2.INF and _in_frame(to_map(camp)) and px < NAMES_FROM:
		var gate := to_map(Vector2(TownPlan.TOWN.get_center().x, TownPlan.TOWN.position.y) * Minimap.TILE)
		_words(on, "The Town", gate + Vector2(0, -4), 14 if px >= 0.7 else 11, BONE)
	if px >= 0.7:
		for mark: Array in _signs:
			if mark[4]:
				_words(on, mark[2], mark[1] + Vector2(0, 9), 9, BONE)
	var player := _minimap.player()
	if Coop.active():
		for who: Array in Coop.me.others():
			var knight := (who[3] as RemotePlayer).knight
			var at := to_map(knight.global_position)
			if _in_frame(at):
				MapArt.arrow(on, at, Player.facing_vector(knight.facing), 17.0, who[1])
				_words(on, who[0], at + Vector2(0, -9), 10, who[1])
	if player and _in_frame(to_map(player.global_position)):
		MapArt.arrow(on, to_map(player.global_position), Player.facing_vector(player.facing), 26.0, Color(1.25, 1.1, 0.8))
	var pings := Pings.of(get_tree())
	for m: Dictionary in pings.marks if pings else []:
		if _in_frame(to_map(m["at"])):
			Pings.draw_dot(on, to_map(m["at"]).round(), m)


## What is marked in the part he looks at: [sign, where, its name, how big, is its name written].
func _find_signs() -> void:
	_signs.clear()
	var px := tile_px()
	var big := PIN if px >= 1.0 else PIN * 0.8
	var add := func(sign_: StringName, world: Vector2, name_: String, size_: float, told := false) -> void:
		var at := to_map(world)
		if _in_frame(at) and _in_frame(at - Vector2(0, size_ * 0.5)):
			_signs.append([sign_, at, name_, size_, told])
	if px >= 0.7:
		for node in get_tree().get_nodes_in_group(&"map_icon"):
			if node is GoblinFire:
				continue # (camps are shown below, near or far)
			var world := (node as Node2D).global_position
			if _minimap.is_explored(Vector2i((world / Minimap.TILE).floor())):
				var kind := String(node.get_meta(&"map_icon", ""))
				var name_ := String(Pings.PLACES.get(kind, kind)).trim_prefix("the ")
				add.call(StringName(kind), world, name_.left(1).to_upper() + name_.substr(1), big * (0.8 if px < 2.0 else 1.0))
	if px >= HOUSES_FROM:
		for house: StringName in TownPlan.BUILDINGS:
			var rect: Rect2i = TownPlan.BUILDINGS[house]["rect"]
			var middle := Vector2(rect.position) + Vector2(rect.size) / 2.0
			if _minimap.is_explored(Vector2i(middle)):
				add.call(house, middle * Minimap.TILE, String(TownPlan.BUILDINGS[house]["name"]), big * 0.9, px >= NAMES_FROM)
		var own := Rect2(HomeStarter.HOUSE).get_center()
		if get_tree().get_first_node_in_group(&"home") and _minimap.is_explored(Vector2i(own)):
			add.call(&"home", own * Minimap.TILE, "Your House", big, px >= NAMES_FROM)
	var yard := OldGraveyard.AT.get_center() # once he has been there
	if get_tree().get_first_node_in_group(&"old_graveyard") and _minimap.is_explored(yard):
		add.call(&"graves", Vector2(yard * Minimap.TILE), HudArt.plain(OldGraveyard.NAME), big, true)
	var camps := GoblinCamps.of(get_tree())
	if camps:
		for s: Dictionary in GoblinCamp.sites(): # those he has seen
			if _minimap.is_explored(s["at"]) or camps.heard_of.has(s["i"]):
				add.call(&"den" if s["plan"] != "none" else &"graves", GoblinCamp.middle(s), GoblinCamps.title_of(s) + (", empty now" if camps.has_fallen(s["i"]) else ""), big * (0.75 if camps.has_fallen(s["i"]) else 1.3 if s.has("boss") else 1.0))
	var town := get_tree().get_first_node_in_group(&"settlement") as Settlement
	if town:
		for m in town.rumours.marks: # heard of in the tavern
			add.call(&"den", m["at"], "A den of beasts", big)
	var treasure := get_tree().get_first_node_in_group(&"treasure") as BuriedTreasure
	if treasure:
		for m in treasure.marks: # shown on unexplored ground too: that is what a treasure map is for
			add.call(&"treasure", m["at"], "Buried treasure", big * 0.75)
	_signs.sort_custom(func(a: Array, b: Array) -> bool: return a[1].y < b[1].y)


## The name of the sign under the mouse, else of that part of the land.
func _name_under(at: Vector2) -> void:
	var now := ""
	for mark: Array in _signs:
		var middle: Vector2 = mark[1] - (Vector2(0, mark[3] * 0.4) if mark[0] != &"treasure" else Vector2.ZERO)
		if at.distance_to(middle) < mark[3] * 0.42:
			now = mark[2]
	if now == "" and map_rect().has_point(at):
		var tile := Vector2i(to_tile(at).floor())
		if _minimap.is_explored(tile):
			now = "The Town" if TownPlan.TOWN.has_point(tile) else HudArt.plain(WildsGen.region_name(tile))
	if now != _under:
		_under = now
		_frame.queue_redraw()


func _draw_frame(on: Node2D) -> void:
	on.draw_texture_rect(MapArt.FRAME, Rect2(Vector2.ZERO, size), false)
	MapArt.pin(on, &"rose", HOLE.end - Vector2(34, 32), 48.0, Color(1, 1, 1, 0.92))
	_words(on, "Whisperwood", PLATES[0].get_center() + Vector2(0, 5), 15, BONE)
	var clock := get_node(^"/root/GameClock") # (by its path: tests load this script before the autoloads are there)
	_words(on, "%s, day %d" % [HudArt.plain(String(clock.get(&"season")).replace("_", " ")), int(clock.get(&"day_in_season"))], PLATES[1].get_center() + Vector2(0, 5), 15, BONE)
	_words(on, _under if _under != "" else "Unknown land", PLATES[2].get_center() + Vector2(0, 4), 12, BONE if _under != "" else DIM)
	_words(on, "Wheel: closer     Drag: move", Vector2(150, 351), 9, DIM)
	_words(on, "M or Esc: close", Vector2(490, 351), 9, DIM)


func _words(on: Node2D, text: String, middle: Vector2, big: int, color: Color) -> void:
	HudArt.words(on, middle - Vector2(HudArt.width(text, big) / 2.0, 0), text, big, color)
