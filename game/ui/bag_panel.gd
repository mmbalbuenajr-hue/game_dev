class_name BagPanel
extends Control
## The bag (opens with the equipment panel, Tab / I): inventory slots past the hotbar, in a grid.
## Left-click a bag slot to swap it with the selected hotbar slot; right-click to equip gear.
## Hovering a slot shows the item's name.

const COLUMNS := 5
const SLOT := 24
const GAP := 2
const PAD := 5
const TOP := 16
const BOTTOM := 14
const BG := Color(0.08, 0.07, 0.06, 0.86)
const BORDER := Color("554c38")
const TITLE := Color("e8dcc0")
const DIM := Color("988056")

## The panel it opens and closes with.
@export var follow_path: NodePath = ^"../../Left/CharacterPanel"

var _player: Player
var _hover: int = -1
var _slot_tex: Texture2D = preload("res://assets/art/ui/hud/slot.png")
var _slot_hover_tex: Texture2D = preload("res://assets/art/ui/hud/slot_selected.png")


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	_bind.call_deferred()


func _bind() -> void:
	_player = get_tree().get_first_node_in_group(&"player") as Player
	if _player == null:
		return
	var rows := ceili(float(slot_count()) / COLUMNS)
	size = Vector2(PAD * 2 + COLUMNS * SLOT + (COLUMNS - 1) * GAP, TOP + rows * SLOT + (rows - 1) * GAP + BOTTOM)
	custom_minimum_size = size
	_player.inventory.slot_changed.connect(func(_i: int) -> void: queue_redraw())
	_player.inventory.selected_changed.connect(func(_i: int) -> void: queue_redraw())
	var follow := get_node_or_null(follow_path) as Control
	if follow:
		follow.visibility_changed.connect(func() -> void: visible = follow.visible)
	queue_redraw()


## Bag slots: everything past the hotbar.
func slot_count() -> int:
	return (_player.inventory.size - Inventory.HOTBAR_SIZE) if _player else 0


## Inventory index of bag slot i.
func index_of(i: int) -> int:
	return Inventory.HOTBAR_SIZE + i


func slot_rect(i: int) -> Rect2:
	return Rect2(PAD + (i % COLUMNS) * (SLOT + GAP), TOP + (i / COLUMNS) * (SLOT + GAP), SLOT, SLOT)


func slot_at(pos: Vector2) -> int:
	for i in slot_count():
		if slot_rect(i).has_point(pos):
			return i
	return -1


func _gui_input(event: InputEvent) -> void:
	if _player == null:
		return
	var motion := event as InputEventMouseMotion
	if motion:
		var h := slot_at(motion.position)
		if h != _hover:
			_hover = h
			queue_redraw()
		return
	var mb := event as InputEventMouseButton
	if mb == null or not mb.pressed:
		return
	var i := slot_at(mb.position)
	if i < 0:
		return
	if mb.button_index == MOUSE_BUTTON_LEFT:
		_player.inventory.swap(index_of(i), _player.inventory.selected)
		accept_event()
	elif mb.button_index == MOUSE_BUTTON_RIGHT:
		_player.equip_from_inventory(index_of(i))
		accept_event()


## Dragging a bag slot (to the bonfire's panel, FirePanel).
func _get_drag_data(at: Vector2) -> Variant:
	var i := slot_at(at)
	if i < 0 or _player == null:
		return null
	return Hotbar.drag_slot(self, _player.inventory, index_of(i))


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT and _hover != -1:
		_hover = -1
		queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), BG)
	draw_rect(Rect2(Vector2.ZERO, size).grow(-0.5), BORDER, false, 1.0)
	if _player == null:
		return
	var font := get_theme_font(&"font", &"Label")
	draw_string(font, Vector2(PAD, 11), "BAG", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, TITLE)
	for i in slot_count():
		var r := slot_rect(i)
		draw_texture(_slot_hover_tex if i == _hover else _slot_tex, r.position)
		Hotbar.draw_stack(self, r, _player.inventory.get_stack(index_of(i)), font)
	# Bottom line: the hovered item's name, otherwise how to use the bag.
	var stack := _player.inventory.get_stack(index_of(_hover)) if _hover >= 0 else null
	if stack and not stack.is_empty():
		draw_string(font, Vector2(PAD, size.y - 4), stack.item.display_name.to_upper(),
			HORIZONTAL_ALIGNMENT_LEFT, -1, 8, TITLE)
	else:
		draw_string(font, Vector2(PAD, size.y - 4), "CLICK: SWAP WITH SLOT %d" % ((_player.inventory.selected + 1) % 10),
			HORIZONTAL_ALIGNMENT_LEFT, -1, 8, DIM)
