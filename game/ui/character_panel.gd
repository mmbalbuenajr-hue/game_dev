class_name CharacterPanel
extends Control
## Equipment panel (Tab / I): the five slots, each with its role, the worn item and its main stat,
## then the stat totals. Right-click a slot to take that piece off (back into the inventory);
## right-click gear in the hotbar to put it on.

const WIDTH := 168
const ROW := 22
const PAD := 5
const BG := Color(0.08, 0.07, 0.06, 0.86)
const BORDER := Color("554c38")
const TITLE := Color("e8dcc0")
const DIM := Color("988056")
const TEXT := Color("e8dcc0")
const STAT_COLORS := {
	&"precision": Color("a7c4d6"), &"defense": Color("b0abb3"), &"offense": Color("c38b80"),
	&"endurance": Color("9fb07a"), &"mobility": Color("d6b14a"),
}

var _player: Player


func _ready() -> void:
	visible = false
	add_to_group(&"esc_closes") # Esc closes it (SettingsMenu) before opening the settings
	size = Vector2(WIDTH, _height())
	custom_minimum_size = size
	mouse_filter = Control.MOUSE_FILTER_STOP
	_bind.call_deferred()


func _bind() -> void:
	_player = get_tree().get_first_node_in_group(&"player") as Player
	if _player:
		_player.equipment.changed.connect(func(_s: ItemData.Slot, _i: ItemData) -> void: queue_redraw())


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"inventory"):
		visible = not visible
		get_viewport().set_input_as_handled()


func _height() -> int:
	return 16 + Equipment.SLOTS.size() * ROW + 8 + ItemData.STATS.size() * 10 + PAD


func row_rect(i: int) -> Rect2:
	return Rect2(PAD, 16 + i * ROW, WIDTH - PAD * 2, ROW - 2)


func _gui_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb == null or not mb.pressed or mb.button_index != MOUSE_BUTTON_RIGHT or _player == null:
		return
	for i in Equipment.SLOTS.size():
		if row_rect(i).has_point(mb.position):
			_player.unequip_to_inventory(Equipment.SLOTS[i])
			accept_event()
			return


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), BG)
	draw_rect(Rect2(Vector2.ZERO, size).grow(-0.5), BORDER, false, 1.0)
	if _player == null:
		return
	var font := get_theme_font(&"font", &"Label")
	draw_string(font, Vector2(PAD, 11), "EQUIPMENT", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, TITLE)
	for i in Equipment.SLOTS.size():
		var slot: ItemData.Slot = Equipment.SLOTS[i]
		var r := row_rect(i)
		var box := Rect2(r.position, Vector2(r.size.y, r.size.y))
		draw_rect(box, Color(0, 0, 0, 0.35))
		draw_rect(box.grow(-0.5), BORDER, false, 1.0)
		var item := _player.equipment.get_item(slot)
		var label: String = ItemData.SLOT_NAMES[slot]
		var role := _role(slot)
		draw_string(font, r.position + Vector2(box.size.x + 4, 8), label.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, DIM)
		if role != "":
			var w := font.get_string_size(role, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
			draw_string(font, Vector2(r.end.x - w, r.position.y + 8), role, HORIZONTAL_ALIGNMENT_LEFT, -1, 8,
				STAT_COLORS.get((ItemData.SLOT_STATS.get(slot, [&""]) as Array)[0], DIM))
		if item:
			if item.icon:
				var tex := item.icon
				var s := tex.get_size()
				var scale := minf(1.0, (box.size.x - 2) / maxf(s.x, s.y))
				var drawn := (s * scale).floor()
				draw_texture_rect(tex, Rect2((box.position + (box.size - drawn) / 2.0).floor(), drawn), false)
			draw_string(font, r.position + Vector2(box.size.x + 4, 17), _item_line(item), HORIZONTAL_ALIGNMENT_LEFT,
				-1, 8, TEXT)
		else:
			draw_string(font, r.position + Vector2(box.size.x + 4, 17), "-", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, BORDER)
	var y := 16 + Equipment.SLOTS.size() * ROW + 8
	draw_line(Vector2(PAD, y - 5), Vector2(WIDTH - PAD, y - 5), BORDER)
	var totals := _player.equipment.total_stats()
	for s: StringName in ItemData.STATS:
		var name := String(s).to_upper()
		draw_string(font, Vector2(PAD, y + 7), name, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, STAT_COLORS[s])
		var v := str(totals[s])
		var w := font.get_string_size(v, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
		draw_string(font, Vector2(WIDTH - PAD - w, y + 7), v, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, TEXT)
		y += 10


## The stat a slot is for, shown at the right of its row.
func _role(slot: ItemData.Slot) -> String:
	var parts: Array[String] = []
	for s: StringName in ItemData.SLOT_STATS.get(slot, []):
		parts.append(String(s).substr(0, 3).to_upper())
	return "/".join(parts)


func _item_line(item: ItemData) -> String:
	var text := item.display_name.to_upper()
	if item.base_damage > 0.0:
		text += "  DMG %d" % int(item.base_damage)
	elif ItemData.SLOT_STATS.has(item.slot):
		var total := 0
		for s: StringName in ItemData.SLOT_STATS[item.slot]:
			total += item.stat(s)
		text += "  +%d" % total
	elif item.defense > 0:
		text += "  DEF +%d" % item.defense
	return text
