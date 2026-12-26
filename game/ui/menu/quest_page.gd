class_name QuestPage
extends MenuPage
## Quests: what the townsfolk asked and the player gave his word for (Relations), pinned to the notice board.


func title() -> String:
	return "QUESTS"


func icon() -> String:
	return "quests"


func hint() -> String:
	return "Bring it to the one who asked, talk (F) and click it there." if not _asked().is_empty() else "You have promised nothing to anybody. Talk to the townsfolk: some of them need help."


func _asked() -> Array:
	var town := get_tree().get_first_node_in_group(&"settlement") as Settlement
	var rel := Relations.of(get_tree())
	var out: Array = []
	for m in town.men() if town and rel else ([] as Array[Townsman]):
		for ask in PeoplePage.asked(town, rel, m.data.id):
			if ask["given"]:
				out.append([m, ask])
	return out


func _draw() -> void:
	_rows.clear()
	var board := Rect2((size.x - (190 if _asked().is_empty() else 286)) / 2.0, 44, 190 if _asked().is_empty() else 286, 118 if _asked().is_empty() else 144).abs()
	board.position = board.position.floor()
	for x in [board.position.x + 18, board.end.x - 24]: # posts
		draw_rect(Rect2(x, board.end.y, 6, 26), Color("2e2118"))
		draw_rect(Rect2(x, board.end.y, 2, 26), Color("4a3524"))
	draw_rect(board, Color("14100c"))
	for i in 7 if _asked().is_empty() else 8: # planks
		var y := board.position.y + 4 + i * 17
		draw_rect(Rect2(board.position.x + 4, y, board.size.x - 8, 15), Color("3a2a1c") if i % 2 == 0 else Color("33251a"))
		draw_rect(Rect2(board.position.x + 4, y, board.size.x - 8, 1), Color("4d3826"))
	draw_rect(board.grow(-2), Color("6b4e31"), false, 2.0)
	for at: Vector2 in [Vector2(24, 26), Vector2(150, 22), Vector2(40, 84), Vector2(164, 80), Vector2(96, 18)]: # old nails
		draw_rect(Rect2(board.position + at, Vector2(2, 2)), Color("8d8a86"))
	var scrap := Rect2(board.position + Vector2(141, 24), Vector2(20, 13)) # a torn corner left on a nail
	draw_rect(scrap, Color("b59d72"))
	draw_rect(Rect2(scrap.position + Vector2(0, 11), Vector2(7, 2)), Color("33251a"))
	draw_rect(Rect2(scrap.position + Vector2(12, 12), Vector2(5, 1)), Color("33251a"))
	var notes := _asked()
	if notes.is_empty():
		text_mid("NO QUESTS YET", board.get_center() + Vector2(0, 3), CREAM)
	for i in mini(notes.size(), 6): # a scrap of parchment each
		var m: Townsman = notes[i][0]
		var ask: Dictionary = notes[i][1]
		var r := Rect2(board.position + Vector2(9 + (i % 3) * 92, 9 + (i / 3) * 66), Vector2(86, 60))
		draw_rect(Rect2(r.position + Vector2(1, 2), r.size), Color(0, 0, 0, 0.4))
		draw_rect(r, Color("e6d5ac") if i % 2 == 0 else Color("dccb9f"))
		draw_rect(Rect2(r.position + Vector2(41, 2), Vector2(3, 3)), Color("8d3a2c"))
		var it := Settlement.item(ask["item"])
		draw_texture(it.icon, r.position + Vector2(6, 22))
		text(String(ask["state"]).trim_suffix(" LEFT"), r.position + Vector2(6, 55), Color("8a2a14"))
		draw_string(PeoplePage.HAND, r.position + Vector2(6, 15), m.data.display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("3a2415"))
		var words := SpeechBubble.fold(ask["short"], 54.0)
		for k in mini(words.size(), 3):
			draw_string(PeoplePage.HAND, r.position + Vector2(26, 27 + k * 9), words[k], HORIZONTAL_ALIGNMENT_LEFT, 60, 11, Color("5a3a24"))
