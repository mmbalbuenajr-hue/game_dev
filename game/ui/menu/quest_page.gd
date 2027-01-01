class_name QuestPage
extends MenuPage
## Quests: what the townsfolk asked and the player gave his word for (Relations), pinned to the notice board.


func title() -> String:
	return "Quests"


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
	var board := MenuArt.tex("board")
	var wide_ := 418.0
	var at := Vector2((size.x - wide_) / 2.0, 12.0)
	paint(func(on: CanvasItem) -> void: on.draw_texture_rect(board, Rect2(at, Vector2(wide_, wide_ * board.get_height() / board.get_width())), false))
	var planks := Rect2(at + Vector2(57, 59), Vector2(307, 134)) # where notes can hang
	var notes := _asked()
	if notes.is_empty(): # one old scrap nobody took down
		var r := Rect2(planks.get_center() - Vector2(62, 42), Vector2(124, 84))
		paint(func(on: CanvasItem) -> void: on.draw_texture_rect(MenuArt.tex("note_2"), r, false))
		_ink("No quests yet", r.get_center() + Vector2(0, 0), 16, true)
		_ink("Talk to the townsfolk", r.get_center() + Vector2(0, 15), 12, true)
	for i in mini(notes.size(), 6): # a scrap of parchment each
		var m: Townsman = notes[i][0]
		var ask: Dictionary = notes[i][1]
		var r := Rect2(planks.position + Vector2(5 + (i % 3) * 101 + [0, 2, -2][(i * 2 + i / 3) % 3], (i / 3) * 66 + [1, -1, 2][i % 3]), Vector2(96, 65))
		paint(func(on: CanvasItem) -> void:
			on.draw_texture_rect(MenuArt.tex("note_%d" % (i % 3 + 1)), Rect2(r.position + Vector2(1, 2), r.size), false, Color(0, 0, 0, 0.45))
			on.draw_texture_rect(MenuArt.tex("note_%d" % (i % 3 + 1)), r, false)
			on.draw_texture_rect(MenuArt.tex("seal"), Rect2(r.end - Vector2(20, 21), Vector2(13, 13)), false))
		_ink(m.data.display_name, r.position + Vector2(10, 19), 14)
		draw_texture(Settlement.item(ask["item"]).icon, (r.position + Vector2(8, 24)).floor())
		var words := SpeechBubble.fold(ask["short"], 62.0)
		for k in mini(words.size(), 2):
			_ink(words[k], r.position + Vector2(27, 31 + k * 9), 11)
		_ink(String(ask["state"]).trim_suffix(" left"), r.position + Vector2(10, 55), 12)


## Written with a quill: dark, no edge.
func _ink(t: String, at: Vector2, big: int, mid: bool = false) -> void:
	draw_string(HudArt.HAND, at - Vector2(wide(t, big) / 2.0 if mid else 0.0, 0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, big, Color("3a2415"))
