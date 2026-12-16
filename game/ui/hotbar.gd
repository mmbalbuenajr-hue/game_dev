class_name Hotbar
extends Control
## Bottom-of-screen hotbar: the first 10 inventory slots, numbered 1-0, with stack counts. The
## selected slot is highlighted and its item's name shows above it for a moment.
## Left-click selects, right-click equips (gear, weapons) into the matching equipment slot.
## A water carrier (the bucket) shows how full it is as a blue bar along the bottom of its slot.

const SLOTS := 10
const SLOT := 26
const GAP := 2
const NAME_HEIGHT := 12
const BG := Color(0.08, 0.07, 0.06, 0.8)
const BORDER := Color("554c38")
const BORDER_SELECTED := Color("e8dcc0")
const NUMBER := Color("988056")
const COUNT := Color("e8dcc0")
const NAME_SECONDS := 2.0
const WATER := Color("6f9cc8")
const WATER_BG := Color(0.05, 0.05, 0.08, 0.9)

var _player: Player
var _name_time: float = 0.0


func _ready() -> void:
	custom_minimum_size = Vector2(SLOTS * SLOT + (SLOTS - 1) * GAP, SLOT + NAME_HEIGHT)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_STOP
	_bind.call_deferred()


func _bind() -> void:
	_player = get_tree().get_first_node_in_group(&"player") as Player
	if _player == null:
		return
	_player.inventory.slot_changed.connect(func(_i: int) -> void: queue_redraw())
	_player.inventory.selected_changed.connect(func(_i: int) -> void:
		_name_time = NAME_SECONDS
		queue_redraw())
	queue_redraw()


func _process(delta: float) -> void:
	if _name_time > 0.0:
		_name_time = maxf(_name_time - delta, 0.0)
		queue_redraw()


func slot_rect(i: int) -> Rect2:
	return Rect2(i * (SLOT + GAP), NAME_HEIGHT, SLOT, SLOT)


func slot_at(pos: Vector2) -> int:
	for i in SLOTS:
		if slot_rect(i).has_point(pos):
			return i
	return -1


func _gui_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb == null or not mb.pressed or _player == null:
		return
	var i := slot_at(mb.position)
	if i < 0:
		return
	if mb.button_index == MOUSE_BUTTON_LEFT:
		_player.inventory.select(i)
		accept_event()
	elif mb.button_index == MOUSE_BUTTON_RIGHT:
		_player.equip_from_inventory(i)
		accept_event()


func _draw() -> void:
	if _player == null:
		return
	var font := get_theme_font(&"font", &"Label")
	var inv := _player.inventory
	for i in SLOTS:
		var r := slot_rect(i)
		var selected := i == inv.selected
		draw_rect(r, BG)
		draw_rect(r.grow(-0.5), BORDER_SELECTED if selected else BORDER, false, 1.0)
		if selected:
			draw_rect(r.grow(-1.5), Color(BORDER_SELECTED, 0.35), false, 1.0)
		draw_stack(self, r, inv.get_stack(i), font)
		draw_string(font, r.position + Vector2(2, 8), str((i + 1) % 10), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, NUMBER)
	var item := inv.selected_item()
	if item and _name_time > 0.0:
		var text := item.display_name.to_upper()
		if item.water_capacity > 0:
			text += " %d/%d" % [inv.get_stack(inv.selected).water, item.water_capacity]
		var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
		var x := clampf(slot_rect(inv.selected).get_center().x - w / 2.0, 0.0, size.x - w)
		draw_string(font, Vector2(roundf(x), 8), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8,
			Color(COUNT, clampf(_name_time / 0.5, 0.0, 1.0)))


## Draws a stack in a slot rect: its icon (the empty icon for an empty water carrier), its count,
## and a water carrier's water bar. Shared with the bag panel.
static func draw_stack(canvas: CanvasItem, r: Rect2, stack: ItemStack, font: Font) -> void:
	if stack.is_empty():
		return
	var item := stack.item
	var tex := item.icon
	if item.water_capacity > 0 and stack.water <= 0 and item.icon_empty:
		tex = item.icon_empty
	if tex:
		canvas.draw_texture(tex, (r.position + (r.size - tex.get_size()) / 2.0).floor())
	if stack.count > 1:
		var text := str(stack.count)
		var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
		canvas.draw_string(font, r.end - Vector2(w + 1, 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, COUNT)
	if item.water_capacity > 0:
		var bar := Rect2(r.position + Vector2(3, r.size.y - 4), Vector2(r.size.x - 6, 2))
		canvas.draw_rect(bar.grow(1), WATER_BG)
		var full := float(stack.water) / float(item.water_capacity)
		if full > 0.0:
			canvas.draw_rect(Rect2(bar.position, Vector2(maxf(1.0, roundf(bar.size.x * full)), bar.size.y)), WATER)
