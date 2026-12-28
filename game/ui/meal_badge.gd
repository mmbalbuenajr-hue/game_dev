class_name MealBadge
extends Control
## The good meal he has in him (Player.meal) and over it the bard's song (Player.song), left of the health potion: its picture in a small slot, darkening
## from the top as it wears off. Hidden when there is none. Hover for what it gives.

const FONT := preload("res://assets/fonts/silkscreen.woff2")

var _player: Player
var _hover: bool = false


func _ready() -> void:
	name = "MealBadge"
	size = Vector2(20, 42)
	anchor_left = 0.5
	anchor_right = 0.5
	anchor_top = 1.0
	anchor_bottom = 1.0
	offset_left = -244.0
	offset_right = -224.0
	offset_top = -88.0
	offset_bottom = -46.0
	mouse_entered.connect(func() -> void: _hover = true)
	mouse_exited.connect(func() -> void: _hover = false)


func _process(_delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group(&"player") as Player
	var on := _player != null and (_player.meal != null or _player.song != &"")
	mouse_filter = Control.MOUSE_FILTER_STOP if on else Control.MOUSE_FILTER_IGNORE
	queue_redraw()


func _draw() -> void:
	if _player == null:
		return
	if _player.song != &"":
		_draw_song()
	if _player.meal == null:
		return
	draw_set_transform(Vector2(0, 22))
	draw_rect(Rect2(0, 0, 20, 20), Color("0a0908"))
	draw_rect(Rect2(1, 1, 18, 18), Color("c9a35e"), false, 1.0)
	draw_rect(Rect2(2, 2, 16, 16), Color("2a211a"))
	draw_texture(_player.meal.icon, Vector2(2, 2))
	var gone := 1.0 - _player.meal_left / maxf(_player.meal.meal_seconds, 0.01)
	draw_rect(Rect2(2, 2, 16, roundf(16.0 * gone)), Color(0, 0, 0, 0.6))
	if _hover and get_local_mouse_position().y >= 21.0:
		var text := "%s  %d:%02d" % [_player.meal.meal_text(), int(_player.meal_left) / 60, int(_player.meal_left) % 60]
		var w := FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
		draw_rect(Rect2(-2, -14, w + 6, 11), Color("0a0908"))
		draw_string(FONT, Vector2(1, -6), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("e8b341"))


## The bard's song still in his ears, over the meal.
func _draw_song() -> void:
	draw_rect(Rect2(0, 0, 20, 20), Color("0a0908"))
	draw_rect(Rect2(1, 1, 18, 18), Color("c9a35e"), false, 1.0)
	draw_rect(Rect2(2, 2, 16, 16), Color("2a211a"))
	PeoplePage.draw_sign(self, "note", Vector2(6, 6))
	draw_rect(Rect2(2, 2, 16, roundf(16.0 * (1.0 - _player.song_left / Songs.SECONDS))), Color(0, 0, 0, 0.6))
	if _hover and get_local_mouse_position().y < 21.0:
		var text := "%s  %d:%02d" % [Songs.title(_player.song).to_upper(), int(_player.song_left) / 60, int(_player.song_left) % 60]
		var w := FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
		draw_rect(Rect2(-2, -14, w + 6, 11), Color("0a0908"))
		draw_string(FONT, Vector2(1, -6), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("e8b341"))
