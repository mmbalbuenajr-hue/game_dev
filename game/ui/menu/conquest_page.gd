class_name ConquestPage
extends MenuPage
## Crown & Conquest in the menu: the book lies there, shut; a click or F opens it (ConquestBookScreen).

func title() -> String:
	return "CROWN & CONQUEST"


func icon() -> String:
	return "conquest"


func hint() -> String:
	return "Your figurines, your armies, and how to play."


func keys() -> Array:
	return [["F", "OPEN THE BOOK"]]


func act(what: StringName) -> bool:
	if what == &"accept":
		open_book()
	return true


func click_row(i: int, _at: Vector2) -> void:
	open_book(i - 1 if i > 0 else 0)


func hover_row(_i: int) -> void:
	pass


func open_book(section: int = 0) -> void:
	menu.close()
	ConquestBookScreen.of(get_tree()).open(section)


func _draw() -> void:
	_rows.clear()
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null:
		return
	var box := player.figurines
	draw_rect(Rect2(28, 26, 154, 200), Color(0, 0, 0, 0.45))
	draw_texture(FigurineArt.tex("book_shut"), Vector2(24, 20))
	FigurineArt.write_mid(self, "Crown &", Vector2(103, 142), 24, Color("f0cf86"))
	FigurineArt.write_mid(self, "Conquest", Vector2(103, 164), 24, Color("f0cf86"))
	add_row(Rect2(24, 20, 150, 196))
	var all := box.progress()
	heading("COLLECTED", Vector2(206, 34), 226)
	text("%d / %d" % [all.x, all.y], Vector2(206, 50), LIT)
	text_right("%d%%" % roundi(100.0 * all.x / all.y), Vector2(432, 50), GOLD)
	draw_rect(Rect2(206, 55, 226, 6), Color("0a0908"))
	draw_rect(Rect2(207, 56, roundf(224.0 * all.x / all.y), 4), Color("c8963a"))
	for k in 6:
		var has := box.progress(func(d: FigurineData) -> bool: return d.rarity == k)
		var at := Vector2(206 + (k % 2) * 116, 76 + (k / 2) * 13)
		FigurineArt.gem(self, at + Vector2(4, -3), k)
		text(FigurineData.RARITY_NAMES[k].to_upper(), at + Vector2(13, 0), CREAM)
		text_right("%d/%d" % [has.x, has.y], at + Vector2(108, 0), DIM)
	heading("IN THE BOOK", Vector2(206, 126), 226)
	for i in ConquestBookScreen.SECTIONS.size():
		var r := Rect2(206, 132 + i * 14, 226, 13)
		if r.has_point(get_local_mouse_position()):
			lit_bar(r, 0.6)
		text(ConquestBookScreen.SECTIONS[i].to_upper(), r.position + Vector2(8, 9), LIT)
		add_row(r)
	var y := 226.0
	for s: Dictionary in box.story.slice(0, 5):
		if s["how"] != &"starter":
			FigurineArt.carved(self, s["id"], Vector2(200 + (y - 226.0), 206))
			y += 44.0


func _process(_delta: float) -> void:
	if visible:
		queue_redraw()
