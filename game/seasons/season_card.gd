class_name SeasonCard
extends CanvasLayer
## A new season's name across the upper part of the screen for a few seconds: its mark, the name between two
## gold lines, and one line on what it brings.

const FONT := preload("res://assets/fonts/silkscreen.woff2")
const HAND := preload("res://assets/fonts/grenze_gotisch.woff2")
const HOLD := 4.2

var title: String = ""
var line: String = ""
var tone: Color = Color.WHITE
var mark: Texture2D
var plain: bool = false ## in the hand people write here, and never all capitals
var _time: float = 0.0
var _view: Control


static func show_for(tree: SceneTree, season: SeasonData) -> void:
	announce(tree, season.display_name, season.omen, season.color, season.mark)


## Any great news in the same way.
static func announce(tree: SceneTree, what: String, about: String, color: Color, sign_: Texture2D = null, plain: bool = false) -> void:
	for old in tree.get_nodes_in_group(&"season_card"):
		old.queue_free()
	var card := SeasonCard.new()
	card.title = what
	card.line = about
	card.tone = color
	card.mark = sign_
	card.plain = plain
	tree.root.add_child(card)


func _ready() -> void:
	add_to_group(&"season_card")
	layer = 6
	_view = Control.new()
	_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.draw.connect(_draw_card)
	add_child(_view)


func _process(delta: float) -> void:
	_time += delta
	if _time > HOLD + 1.6:
		queue_free()
		return
	_view.queue_redraw()


func _draw_plain() -> void:
	var a := smoothstep(0.0, 0.5, _time) * (1.0 - smoothstep(2.6, 3.6, _time))
	var mid := roundf(_view.size.x / 2.0)
	for i in 5:
		_view.draw_rect(Rect2(mid - 130 + i * 14, 38 + i, 260 - i * 28, 44 - i * 2), Color(0.03, 0.02, 0.02, 0.07 * a))
	for q: Array in [[title, 60.0, 24, Color(tone.lightened(0.15), a)], [line, 76.0, 13, Color(0.91, 0.86, 0.75, a)]]:
		var w := HAND.get_string_size(q[0], HORIZONTAL_ALIGNMENT_LEFT, -1, q[2]).x
		var at := Vector2(roundf(mid - w / 2.0), q[1])
		_view.draw_string_outline(HAND, at, q[0], HORIZONTAL_ALIGNMENT_LEFT, -1, q[2], 5, Color(0.07, 0.04, 0.03, a))
		_view.draw_string(HAND, at, q[0], HORIZONTAL_ALIGNMENT_LEFT, -1, q[2], q[3])


func _draw_card() -> void:
	if plain:
		_draw_plain()
		return
	var a := smoothstep(0.0, 0.8, _time) * (1.0 - smoothstep(HOLD, HOLD + 1.6, _time))
	var w := _view.size.x
	var mid := roundf(w / 2.0)
	var y := 92.0
	var name_ := title.to_upper()
	var width := FONT.get_string_size(name_, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
	var gold := Color(0.80, 0.66, 0.36, a)
	for i in 5: # a soft dark band behind it
		_view.draw_rect(Rect2(mid - 150 + i * 14, y - 24 + i, 300 - i * 28, 56 - i * 2), Color(0.03, 0.03, 0.02, 0.11 * a))
	if mark:
		_view.draw_texture(mark, Vector2(mid - mark.get_width() / 2.0, y - 34).round(), Color(1, 1, 1, a))
	var reach := (width / 2.0 + 44.0) * smoothstep(0.2, 1.2, _time)
	for side: float in [-1.0, 1.0]:
		var from := mid + side * (width / 2.0 + 8.0)
		var to := mid + side * reach
		if (to - from) * side > 0.0:
			_view.draw_line(Vector2(from, y - 4), Vector2(to, y - 4), gold, 1.0)
	var at := Vector2(mid - width / 2.0, y + 4).round()
	_view.draw_string_outline(FONT, at, name_, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, 4, Color(0.08, 0.06, 0.04, a))
	_view.draw_string(FONT, at, name_, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(tone.lightened(0.2), a))
	var below := line.to_upper()
	var lw := FONT.get_string_size(below, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
	var under := Vector2(mid - lw / 2.0, y + 20).round()
	_view.draw_string_outline(FONT, under, below, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, 2, Color(0.08, 0.06, 0.04, a))
	_view.draw_string(FONT, under, below, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(0.91, 0.86, 0.75, a))
