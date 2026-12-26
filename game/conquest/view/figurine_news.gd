class_name FigurineNews
extends Control
## "You have a new figurine": its picture, name and rarity, whether the book has a new entry, and how many he has now. One after the
## other, at the top of the screen, over every other screen; listens to the player's box, however he came by them (HUD, by Main).

const SHOWN := 3.6

var _line: Array[Dictionary] = []
var _t: float = 0.0


func _ready() -> void:
	name = "FigurineNews"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 50
	_listen.call_deferred()


func _listen() -> void:
	var p := get_tree().get_first_node_in_group(&"player") as Player
	if p:
		p.figurines.gained.connect(func(id: StringName, n: int, how: StringName, is_new: bool) -> void:
			if _line.size() < 12:
				_line.append({"id": id, "n": n, "how": how, "new": is_new, "has": p.figurines.count(id)})
			if _line.size() == 1:
				_t = 0.0
				p.play_sound(&"reel_perfect" if is_new else &"pluck"))


func _process(delta: float) -> void:
	if _line.is_empty():
		return
	_t += delta
	if _t > (SHOWN if _line.size() == 1 else SHOWN * 0.6):
		_line.pop_front()
		_t = 0.0
	queue_redraw()


func _draw() -> void:
	if _line.is_empty():
		return
	var e: Dictionary = _line[0]
	var d := ConquestBook.unit(e["id"])
	var down := roundf(-52.0 * (1.0 - minf(_t * 5.0, 1.0)) - 52.0 * clampf((_t - SHOWN + 0.3) / 0.3, 0.0, 1.0))
	var book := ConquestBookScreen.of(get_tree())
	var trade := FigurineTradeScreen.of(get_tree())
	var low := (book and book.visible) or (trade and trade.visible) # (there the top is needed)
	var r := Rect2((size.x - 214.0) / 2.0, size.y - 60.0 - down if low else 6.0 + down, 214, 54)
	r.position = r.position.floor()
	UiFrame.gilded(self, r)
	draw_rect(r.grow(-6), Color("0d0c0e"))
	var c := FigurineArt.RARITY[d.rarity]
	draw_circle(r.position + Vector2(33, 28), 18.0 + sin(_t * 5.0), Color(c, 0.22))
	FigurineArt.carved(self, d.id, r.position + Vector2(6, 6))
	FigurineArt.write(self, d.display_name, r.position + Vector2(64, 32 if e["new"] else 27), 17, Color("fbeccb"))
	FigurineArt.gem(self, r.position + Vector2(69, 42), d.rarity)
	UiFrame.text(self, FigurineData.RARITY_NAMES[d.rarity].to_upper(), r.position + Vector2(77, 45), c)
	var has := "YOU HAVE %d" % e["has"]
	UiFrame.text(self, has, r.position + Vector2(204 - UiFrame.width(has), 45), UiFrame.CREAM)
	if e["new"]:
		UiFrame.text(self, "NEW IN YOUR BOOK!", r.position + Vector2(64, 16), Color("a6dc84"))
