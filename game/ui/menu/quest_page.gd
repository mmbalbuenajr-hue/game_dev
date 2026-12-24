class_name QuestPage
extends MenuPage
## Quests: there are none yet, only an empty notice board.


func title() -> String:
	return "QUESTS"


func icon() -> String:
	return "quests"


func hint() -> String:
	return "Nobody has asked for your help yet."


func _draw() -> void:
	_rows.clear()
	var board := Rect2((size.x - 190) / 2.0, 44, 190, 118).abs()
	board.position = board.position.floor()
	for x in [board.position.x + 18, board.end.x - 24]: # posts
		draw_rect(Rect2(x, board.end.y, 6, 26), Color("2e2118"))
		draw_rect(Rect2(x, board.end.y, 2, 26), Color("4a3524"))
	draw_rect(board, Color("14100c"))
	for i in 7: # planks
		var y := board.position.y + 4 + i * 16
		draw_rect(Rect2(board.position.x + 4, y, board.size.x - 8, 15), Color("3a2a1c") if i % 2 == 0 else Color("33251a"))
		draw_rect(Rect2(board.position.x + 4, y, board.size.x - 8, 1), Color("4d3826"))
	draw_rect(board.grow(-2), Color("6b4e31"), false, 2.0)
	for at: Vector2 in [Vector2(24, 26), Vector2(150, 22), Vector2(40, 84), Vector2(164, 80), Vector2(96, 18)]: # old nails
		draw_rect(Rect2(board.position + at, Vector2(2, 2)), Color("8d8a86"))
	var scrap := Rect2(board.position + Vector2(141, 24), Vector2(20, 13)) # a torn corner left on a nail
	draw_rect(scrap, Color("b59d72"))
	draw_rect(Rect2(scrap.position + Vector2(0, 11), Vector2(7, 2)), Color("33251a"))
	draw_rect(Rect2(scrap.position + Vector2(12, 12), Vector2(5, 1)), Color("33251a"))
	text_mid("NO QUESTS YET", board.get_center() + Vector2(0, 3), CREAM)
