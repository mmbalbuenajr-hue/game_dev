class_name StationPanel
extends Control
## Base of the small panels that open over a camp station (KilnPanel, FirePanel): an iron plate with a
## brass edge and a title tab, item pictures in the hotbar's slots, counts, and hardly any words. In the
## HUD; groups station_panel (one open at a time) and esc_closes; doesn't pause. It floats over its
## `anchor` in the world and closes with Esc, F again, or when he walks away.
##
## A subclass sets `title`, `body` (plate size) and `lift` (px from the anchor's base to the panel's
## bottom), draws in _draw_body() and answers clicks and drops. Positions are inside the control, whose
## top TAB_H px are the tab. Art: assets/art/ui/hud/station_*.png (tools/make_hud_art.py).

const TAB_H := 13.0
const PAD := 10.0
const SLOT := 24.0
const GAP := 2.0
const ART := "res://assets/art/ui/hud/"
const FONT := preload("res://assets/fonts/silkscreen.woff2")
const TITLE := Color("ecd08f")
const COUNT := Color("ecd08f")
const SHADOW := Color("0a0908")
const BRACKET := Color("ecd08f")
const HUD_CLEAR := 82.0 ## px kept free at the screen's bottom (the hotbar)

var anchor: Node2D
var title := ""
var body := Vector2(94, 74)
var lift := 40.0
var aside := 0.0 ## px it stands to the right of its anchor (a wide station stays in view)
var leave_distance := 80.0 ## px from the anchor at which it closes by itself

var _player: Player
var _mouse := Vector2(-1, -1)
var _plate := StyleBoxTexture.new()
var _tab := StyleBoxTexture.new()
var _slot_tex: Texture2D
var _slot_lit: Texture2D


func _ready() -> void:
	add_to_group(&"station_panel")
	add_to_group(&"esc_closes")
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	_plate.texture = load(ART + "station_panel.png") as Texture2D
	_plate.set_texture_margin_all(8.0)
	_tab.texture = load(ART + "station_tab.png") as Texture2D
	_tab.set_texture_margin_all(6.0)
	_tab.texture_margin_bottom = 0.0
	_slot_tex = load(ART + "slot.png") as Texture2D
	_slot_lit = load(ART + "slot_selected.png") as Texture2D


func open_at(at: Node2D) -> void:
	for other: Node in get_tree().get_nodes_in_group(&"station_panel"):
		if other != self:
			(other as Control).visible = false
	anchor = at
	_player = get_tree().get_first_node_in_group(&"player") as Player
	_mouse = Vector2(-1, -1)
	_place()
	visible = true
	queue_redraw()


func close() -> void:
	visible = false


func is_open_for(at: Node2D) -> bool:
	return visible and anchor == at


## Is any station panel open on this node? (Its F hint hides then.)
static func open_on(at: Node2D) -> bool:
	for n: Node in at.get_tree().get_nodes_in_group(&"station_panel"):
		if (n as StationPanel).is_open_for(at):
			return true
	return false


## Over the anchor on screen, kept inside the screen and off the hotbar.
func _place() -> void:
	size = Vector2(body.x, body.y + TAB_H)
	var view := get_viewport_rect().size
	var at := anchor.get_global_transform_with_canvas().origin
	var want := Vector2(at.x + aside * CameraZoom.now - size.x / 2.0, at.y - lift * CameraZoom.now - size.y)
	position = want.clamp(Vector2(4, 4), Vector2(view.x - size.x - 4, view.y - HUD_CLEAR - size.y)).round()


func _process(_delta: float) -> void:
	if not visible:
		return
	if anchor == null or not is_instance_valid(anchor) or _player == null or _player.is_knocked_out() \
			or _player.global_position.distance_to(anchor.global_position) > leave_distance:
		close()
		return
	_place()
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion:
		_mouse = motion.position
		return
	var mb := event as InputEventMouseButton
	if mb == null:
		return
	accept_event()
	if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		_clicked(mb.position, false)
	elif mb.pressed and mb.button_index == MOUSE_BUTTON_RIGHT:
		_clicked(mb.position, true)


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT or what == NOTIFICATION_DRAG_END:
		_mouse = Vector2(-1, -1)


## The dragged inventory stack, or null when the drag isn't one.
func dragged_stack(data: Variant) -> ItemStack:
	if _player == null or not (data is Dictionary) or not (data as Dictionary).has("inventory_slot"):
		return null
	var stack: ItemStack = _player.inventory.slots[int(data["inventory_slot"])]
	return null if stack.is_empty() else stack


# ---------------------------------------------------------------- for the subclasses

func _clicked(_at: Vector2, _right: bool) -> void:
	pass


func _draw_body() -> void:
	pass


## Slot rects: `count` in a row, centred, `y` px under the plate's top edge.
func row_rect(i: int, count: int, y: float, step: float = SLOT + GAP) -> Rect2:
	var w := (count - 1) * step + SLOT
	return Rect2(Vector2(roundf((body.x - w) / 2.0) + i * step, TAB_H + y), Vector2(SLOT, SLOT))


func _draw() -> void:
	var w := FONT.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
	var tab_w := w + 18.0
	draw_style_box(_plate, Rect2(Vector2(0, TAB_H), body))
	draw_style_box(_tab, Rect2(Vector2(roundf((body.x - tab_w) / 2.0), 0), Vector2(tab_w, TAB_H + 4)))
	var at := Vector2(roundf((body.x - w) / 2.0), 11)
	draw_string(FONT, at + Vector2(0, 1), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, SHADOW)
	draw_string(FONT, at, title, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, TITLE)
	_draw_body()


func draw_slot(r: Rect2, lit: bool = false) -> void:
	draw_texture(_slot_lit if lit or r.has_point(_mouse) else _slot_tex, r.position)


## An item's picture in a slot: a ghost shows what belongs there while it's empty.
func draw_item(r: Rect2, item: ItemData, count: int, ghost: bool = false) -> void:
	if item == null or item.icon == null:
		return
	var tint := Color(0.45, 0.42, 0.4, 0.4) if ghost else Color.WHITE
	draw_texture(item.icon, (r.position + (r.size - item.icon.get_size()) / 2.0).floor(), tint)
	if count > 1 and not ghost:
		var text := str(count) if count < 1000 else "%dK" % (count / 1000)
		var w := FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
		var at := r.end - Vector2(w + 3, 3)
		draw_rect(Rect2(at + Vector2(-1, -6), Vector2(w + 1, 7)), Color(SHADOW, 0.85))
		draw_string(FONT, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, COUNT)


## Corner brackets round a choice.
func draw_brackets(r: Rect2) -> void:
	for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
		var p := r.position + c * (r.size - Vector2.ONE)
		var d := Vector2.ONE - c * 2.0
		for k in 5:
			draw_rect(Rect2(p + Vector2(d.x * k, 0), Vector2.ONE), BRACKET)
			draw_rect(Rect2(p + Vector2(0, d.y * k), Vector2.ONE), BRACKET)
