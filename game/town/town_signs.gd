class_name TownSigns
extends Node
## Name boards, so that every house can be told from the street: a plank with the building's name (TownPlan "name")
## on the front wall's top, over the door, and posts at the yards. Only to look at. A board goes when its door is
## taken down, and fades with the front wall when a player steps inside. Made by Main.

const FONT := preload("res://assets/fonts/grenze_gotisch.woff2")
const HEIGHT := 13.0
const RIM := Color("1c110b")
const WOOD := Color("4c3120")
const LIGHT := Color("6e4a30")
const SHADE := Color("382214")
const IRON := Color("8a8478")
const INK := Color("f0d69a")
## Posts at the yards: name -> tile.
const POSTS := {"Quarry": Vector2i(103, 64), "Market": Vector2i(141, 139), "Practice Ground": Vector2i(158, 154), "Stockpile": Vector2i(157, 133), "Fields": Vector2i(116, 126), "Pasture": Vector2i(147, 64)}

var boards: Dictionary = {} ## building -> its board
var _home: Home


func _ready() -> void:
	name = "TownSigns"
	_home = get_tree().get_first_node_in_group(&"home") as Home
	var entities := get_tree().get_first_node_in_group(&"player").get_parent() as Node2D
	if _home == null:
		return
	for id: StringName in TownPlan.BUILDINGS:
		var b: Dictionary = TownPlan.BUILDINGS[id]
		var doors: Array = (b["doors"] as Array).map(func(d: Vector2i) -> Vector2i: return (b["rect"] as Rect2i).position + d)
		doors.sort()
		_board(entities, id, b["name"], b["rect"], doors[0], doors.size())
	_board(entities, &"house", "Your House", HomeStarter.HOUSE, HomeStarter.DOORS[0], HomeStarter.DOORS.size())
	for called: String in POSTS:
		var post := Node2D.new()
		post.position = Vector2((POSTS[called] as Vector2i) * 16) + Vector2(8, 14)
		post.draw.connect(func() -> void:
			post.draw_rect(Rect2(-3, -1, 7, 2), Color(0, 0, 0, 0.3))
			post.draw_rect(Rect2(-2, -26, 4, 26), RIM)
			post.draw_rect(Rect2(-1, -26, 2, 25), LIGHT)
			_plank(post, called, -30.0))
		entities.add_child(post)
	_home.changed.connect(_check)
	_check()


func _board(entities: Node2D, id: StringName, called: String, rect: Rect2i, door: Vector2i, wide: int) -> void:
	var board := Node2D.new()
	board.position = Vector2(door.x * 16 + wide * 8,  rect.end.y * 16 + 0.6)
	board.set_meta(&"door", door)
	board.draw.connect(func() -> void: _plank(board, called, -Home.WALL - 13.0))
	entities.add_child(board)
	boards[id] = board


func _check() -> void:
	for id: StringName in boards:
		(boards[id] as Node2D).visible = _home.wall_at((boards[id] as Node2D).get_meta(&"door")) == &"door"


func _process(_delta: float) -> void:
	for id: StringName in boards:
		var board: Node2D = boards[id]
		board.modulate.a = 1.0 - _home.front_cut(board.get_meta(&"door"))


## A plank with a name, its top at `y`.
func _plank(ci: Node2D, called: String, y: float) -> void:
	var w := ceilf(FONT.get_string_size(called, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x) + 13.0
	var x := -floorf(w / 2.0)
	ci.draw_rect(Rect2(x, y, w, HEIGHT), RIM)
	ci.draw_rect(Rect2(x + 1, y + 1, w - 2, HEIGHT - 2), WOOD)
	ci.draw_rect(Rect2(x + 1, y + 1, w - 2, 1), LIGHT)
	ci.draw_rect(Rect2(x + 1, y + HEIGHT - 3, w - 2, 1), SHADE)
	for nail: float in [x + 3, x + w - 4]:
		ci.draw_rect(Rect2(nail, y + 6, 1, 1), IRON)
	ci.draw_string(FONT, Vector2(x + 7, y + 10.5), called, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, RIM)
	ci.draw_string(FONT, Vector2(x + 7, y + 9.5), called, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, INK)
