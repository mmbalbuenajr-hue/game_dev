class_name DisplayPage
extends MenuPage
## What the screen shows (GameSettings): the white edges when he is worn out.

const ROW := Rect2(16, 34, 424, 24)


func title() -> String:
	return "DISPLAY"


func icon() -> String:
	return "display"


func hint() -> String:
	return "White closes in round the screen when your stamina runs out."


func keys() -> Array:
	return [["A", ""], ["D", "CHANGE"]]


func act(what: StringName) -> bool:
	if not what in [&"left", &"right", &"accept"]:
		return false
	GameSettings.set_tired_vignette(not GameSettings.tired_vignette())
	queue_redraw()
	return true


func click_row(_i: int, _at: Vector2) -> void:
	act(&"accept")


func _draw() -> void:
	_rows.clear()
	heading("EFFECTS", Vector2(16, 20), size.x - 32)
	add_row(ROW)
	lit_bar(ROW)
	text("TIRED EDGES", ROW.position + Vector2(10, 15), LIT)
	text_right("ON" if GameSettings.tired_vignette() else "OFF", Vector2(ROW.end.x - 12, ROW.position.y + 15), LIT)
