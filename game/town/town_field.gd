class_name TownField
extends Node2D
## The farmer's fields (TownPlan.FIELDS): furrows, and on them what grows this season, taller by the day and cut every
## sixth. Only to look at: what he brings in is Settlement's business. Flat on the ground, made by Main.

const GROWS := {&"spring": ["cabbage", "carrot"], &"summer": ["barley", "carrot"], &"autumn": ["turnip", "barley"], &"winter": ["", "leek"], &"long_dusk": ["", ""]}
const SOIL := [Color("3a2216"), Color("2f1b12"), Color("4a2d1d")]

var _clock: Node
var _pictures: Array[Texture2D] = [] ## kept: a texture let go after drawing shows white


func _ready() -> void:
	name = "TownField"
	_clock = get_node(^"/root/GameClock")
	_clock.connect(&"day_passed", func(_d: int) -> void: queue_redraw())
	_clock.connect(&"season_changed", func(_s: StringName) -> void: queue_redraw())
	var home := get_tree().get_first_node_in_group(&"home")
	if home:
		home.connect(&"changed", queue_redraw)


func _draw() -> void:
	_pictures.clear()
	var season: StringName = _clock.get(&"season")
	var day := int(_clock.get(&"day_in_season"))
	var home := get_tree().get_first_node_in_group(&"home") as Home
	for f in TownPlan.FIELDS.size():
		var field := TownPlan.FIELDS[f]
		for y in range(field.position.y, field.end.y):
			if (y - field.position.y) % 3 == 2:
				continue # a path between the beds
			for x in range(field.position.x, field.end.x):
				if home and home.is_taken(Vector2i(x, y)):
					continue
				var at := Vector2(x, y) * 16.0
				draw_rect(Rect2(at + Vector2(0, 2), Vector2(16, 13)), SOIL[0])
				for row in 3:
					draw_rect(Rect2(at + Vector2(0, 3 + row * 4), Vector2(16, 1)), SOIL[2])
					draw_rect(Rect2(at + Vector2(0, 5 + row * 4), Vector2(16, 1)), SOIL[1])
				var crop: String = (GROWS.get(season, ["", ""]) as Array)[(f + (y - field.position.y) / 3) % 2]
				var stage := mini((day + (x + y * 3) % 2) % 6, 4)
				if crop != "" and stage > 0:
					var picture := load("res://assets/art/farming/%s_%d.png" % [crop, stage]) as Texture2D
					_pictures.append(picture)
					draw_texture(picture, at + Vector2((16 - picture.get_width()) / 2.0, 14 - picture.get_height()).round())
