class_name SeasonButtons
extends Control
## For testing: five buttons under the clock, one a season (the last is The Long Dusk); a click makes it that season at once (Seasons.jump_to).
## Made by Main. Set SHOWN to false to take them out of the game. A co-op guest doesn't see them (the host's
## season counts), nor does anyone where there are no seasons.

const SHOWN := true
const SIZE := Vector2(13, 13)
const GAP := 1.0
const SLOT := preload("res://assets/art/ui/hud/frame/slot.png")
const CHOSEN := preload("res://assets/art/ui/hud/frame/slot_selected.png")

var _hover: int = -1
var _seasons: Array[SeasonData] = []


func _ready() -> void:
	name = "SeasonButtons"
	process_mode = Node.PROCESS_MODE_ALWAYS # (the map stops the game: it must see that it is open)
	for id: String in ["spring", "summer", "autumn", "winter", "long_dusk"]:
		_seasons.append(load("res://data/seasons/%s.tres" % id) as SeasonData)
	size = Vector2(5 * SIZE.x + 4 * GAP, SIZE.y)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	mouse_exited.connect(func() -> void: _hover = -1)


func button_rect(i: int) -> Rect2:
	return Rect2(Vector2(i * (SIZE.x + GAP), 0), SIZE)


func _process(_delta: float) -> void:
	var there := Seasons.of(get_tree()) != null and not Coop.guest()
	var map := get_tree().get_first_node_in_group(&"world_map") as Control
	there = there and not (map and map.visible)
	modulate.a = 1.0 if there else 0.0
	mouse_filter = Control.MOUSE_FILTER_STOP if there else Control.MOUSE_FILTER_IGNORE
	var clock := get_parent().get_node_or_null(^"TopLeft/Clock") as Control
	if clock:
		position = (clock.global_position + Vector2(42, 35)).round() # (under the clock's plate)
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouse:
		_hover = -1
		for i in _seasons.size():
			if button_rect(i).has_point((event as InputEventMouse).position):
				_hover = i
	var click := event as InputEventMouseButton
	if click and click.pressed and click.button_index == MOUSE_BUTTON_LEFT and _hover >= 0:
		accept_event()
		Seasons.of(get_tree()).jump_to(_seasons[_hover].id)


func _draw() -> void:
	var seasons := Seasons.of(get_tree())
	for i in _seasons.size():
		var r := button_rect(i)
		var on := seasons != null and seasons.season == _seasons[i].id
		draw_texture_rect(CHOSEN if on else SLOT, r, false, Color.WHITE if on or i != _hover else Color(1.4, 1.35, 1.25))
		HudArt.icon(self, _seasons[i].id, r.grow(-2.0), Color.WHITE if on or i == _hover else Color(0.72, 0.72, 0.72))
