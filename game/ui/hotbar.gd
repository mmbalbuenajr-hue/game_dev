class_name Hotbar
extends Control
## Bottom bar, Diablo-style: the first 10 inventory slots (keys 1-0, with stack counts) on an iron
## plate between two orbs, health (left) and stamina (right), whose liquid level shows the
## player's vitals. The selected slot glows; its item's name shows above the bar for a moment;
## hovering an orb shows its value. Left-click selects a slot, right-click equips (gear, weapons);
## a slot can be dragged to the bonfire's fuel panel (FirePanel).
## A water carrier (the bucket) shows how full it is as a blue bar along the bottom of its slot.
## Art: assets/art/ui/hud/ (tools/make_hud_art.py).

const SLOTS := 10
const SLOT := 24
const GAP := 2
const ORB := 58 # orb frame width
const ORB_H := 66 # orb frame height (the crest sticks up)
const ORB_OVERLAP := 14 # how far each orb reaches over the plate
const BAR_PAD := 10
const BAR_H := 34
const NAME_HEIGHT := 12
const LIQUID_AT := Vector2(9, 17) # top-left of the liquid disc inside the orb frame
const NAME_SECONDS := 2.0
const NUMBER := Color("9a7638")
const COUNT := Color("ecd08f")
const TEXT := Color("e8dcc0")
const WATER := Color("6f9cc8")
const WATER_BG := Color(0.05, 0.05, 0.08, 0.9)
const SURFACE := {"health": Color("ff8a6a", 0.8), "stamina": Color("b8f0a0", 0.8)}
const ART := "res://assets/art/ui/hud/"

var _player: Player
var _name_time: float = 0.0
var _hover_orb: String = ""
var _time: float = 0.0
var _tex := {}


func _ready() -> void:
	for n in ["bar", "slot", "slot_selected", "orb_frame", "orb_empty", "orb_health", "orb_stamina", "orb_glass"]:
		_tex[n] = load(ART + n + ".png")
	var bar_w := SLOTS * SLOT + (SLOTS - 1) * GAP + BAR_PAD * 2
	custom_minimum_size = Vector2(ORB * 2 + bar_w - ORB_OVERLAP * 2, NAME_HEIGHT + ORB_H)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_to_group(&"hotbar")
	_bind.call_deferred()


func _bind() -> void:
	_player = get_tree().get_first_node_in_group(&"player") as Player
	if _player == null:
		return
	_player.inventory.slot_changed.connect(func(_i: int) -> void: queue_redraw())
	_player.inventory.selected_changed.connect(func(_i: int) -> void:
		_name_time = NAME_SECONDS
		queue_redraw())
	_player.vitals_changed.connect(queue_redraw)
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	if _name_time > 0.0:
		_name_time = maxf(_name_time - delta, 0.0)
	queue_redraw() # the orbs' liquid surfaces move


func bar_rect() -> Rect2:
	var tex: Texture2D = _tex["bar"]
	return Rect2(Vector2(ORB - ORB_OVERLAP, size.y - tex.get_height() - 6), tex.get_size())


func slot_rect(i: int) -> Rect2:
	var bar := bar_rect()
	return Rect2(bar.position + Vector2(BAR_PAD + i * (SLOT + GAP), (BAR_H - SLOT) / 2), Vector2(SLOT, SLOT))


func orb_rect(which: String) -> Rect2:
	var x := 0.0 if which == "health" else size.x - ORB
	return Rect2(Vector2(x, NAME_HEIGHT), Vector2(ORB, ORB_H))


func slot_at(pos: Vector2) -> int:
	for i in SLOTS:
		if slot_rect(i).has_point(pos):
			return i
	return -1


func _gui_input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion:
		var hover := ""
		for which: String in ["health", "stamina"]:
			if orb_rect(which).has_point(motion.position):
				hover = which
		_hover_orb = hover
		return
	var mb := event as InputEventMouseButton
	if mb == null or not mb.pressed or _player == null:
		return
	if mb.is_action(&"hotbar_next") or mb.is_action(&"hotbar_prev"): # the wheel over the bar picks a slot
		_player.inventory.select_next(1 if mb.is_action(&"hotbar_next") else -1)
		accept_event()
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


## Dragging a slot (to the bonfire's panel, FirePanel): the data names the inventory slot.
func _get_drag_data(at: Vector2) -> Variant:
	var i := slot_at(at)
	if i < 0 or _player == null:
		return null
	return drag_slot(self, _player.inventory, i)


## Starts dragging inventory slot `index` from a control: a preview of its icon follows the mouse.
## Returns {"inventory_slot": index}, or null for an empty slot.
static func drag_slot(from: Control, inv: Inventory, index: int) -> Variant:
	var stack: ItemStack = inv.slots[index]
	if stack.is_empty() or stack.item.icon == null:
		return null
	from.set_drag_preview(drag_picture(stack.item.icon))
	return {"inventory_slot": index}


## A picture that follows the mouse while something is dragged.
static func drag_picture(icon: Texture2D) -> Control:
	var preview := TextureRect.new()
	preview.texture = icon
	preview.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	preview.position = -icon.get_size() / 2.0
	var holder := Control.new()
	holder.add_child(preview)
	holder.modulate = Color(1, 1, 1, 0.85)
	return holder


## Things dragged onto a slot (from the bag, the gear or another slot): InventoryScreen's rules.
func _can_drop_data(at: Vector2, data: Variant) -> bool:
	return slot_at(at) >= 0 and InventoryScreen.can_put(_player, data, slot_at(at))


func _drop_data(at: Vector2, data: Variant) -> void:
	InventoryScreen.put(_player, data, slot_at(at))


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT:
		_hover_orb = ""


func _draw() -> void:
	if _player == null:
		return
	var font := get_theme_font(&"font", &"Label")
	var inv := _player.inventory
	draw_texture(_tex["bar"], bar_rect().position)
	for i in SLOTS:
		var r := slot_rect(i)
		draw_texture(_tex["slot_selected" if i == inv.selected else "slot"], r.position)
		draw_stack(self, r, inv.get_stack(i), font)
		draw_string(font, r.position + Vector2(4, 11), str((i + 1) % 10), HORIZONTAL_ALIGNMENT_LEFT, -1, 8,
			COUNT if i == inv.selected else NUMBER)
	_draw_orb("health", _player.health / maxf(_player.max_health, 1.0))
	_draw_orb("stamina", _breath().x / maxf(_breath().y, 1.0))
	# Text line above the bar: the hovered orb's value, else the newly selected item's name.
	var text := ""
	var alpha := 1.0
	var centre := size.x / 2.0
	if _hover_orb != "":
		var v := _player.health if _hover_orb == "health" else _breath().x
		var m := _player.max_health if _hover_orb == "health" else _breath().y
		text = "%s %d / %d" % [_hover_orb.to_upper(), ceili(v), roundi(m)]
		centre = orb_rect(_hover_orb).get_center().x
	elif inv.selected_item() and _name_time > 0.0:
		var item := inv.selected_item()
		text = item.display_name.to_upper()
		if item.water_capacity > 0:
			text += " %d/%d" % [inv.get_stack(inv.selected).water, item.water_capacity]
		alpha = clampf(_name_time / 0.5, 0.0, 1.0)
		centre = slot_rect(inv.selected).get_center().x
	if text != "":
		var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
		var x := clampf(centre - w / 2.0, 0.0, size.x - w)
		draw_string(font, Vector2(roundf(x), 8), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(TEXT, alpha))


## An orb: dark glass, the liquid up to `fill` with a gently moving surface, glass shine, frame.
func _draw_orb(which: String, fill: float) -> void:
	var frame := orb_rect(which)
	var liquid: Texture2D = _tex["orb_" + which]
	var at := frame.position + LIQUID_AT
	var h := liquid.get_height()
	var w := liquid.get_width()
	draw_texture(_tex["orb_empty"], at)
	fill = clampf(fill, 0.0, 1.0)
	if fill > 0.0:
		var wobble := sin(_time * 2.2 + (0.0 if which == "health" else 1.7)) * 0.6 if fill < 1.0 else 0.0
		var top := clampi(roundi(h * (1.0 - fill) + wobble), 0, h - 1)
		draw_texture_rect_region(liquid, Rect2(at + Vector2(0, top), Vector2(w, h - top)), Rect2(0, top, w, h - top))
		if fill < 1.0:
			# the surface: a light line across the disc at the level
			var r := w / 2.0
			var dy := top + 0.5 - r
			var half := sqrt(maxf(r * r - dy * dy, 0.0)) - 1.0
			if half > 0.0:
				draw_rect(Rect2(at + Vector2(roundf(r - half), top), Vector2(roundf(half * 2.0), 1)), SURFACE[which])
	draw_texture(_tex["orb_glass"], at)
	draw_texture(_tex["orb_frame"], frame.position)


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
		# Big stacks (test kits) read as "9K" so the number fits the slot; the bag's tooltip and the
		# crafting screen show exact counts.
		var text := str(stack.count) if stack.count < 1000 else "%dK" % (stack.count / 1000)
		var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
		canvas.draw_string(font, r.end - Vector2(w + 3, 3), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, COUNT)
	if item.light_seconds > 0.0 and stack.wear > 0.0: # how much of the torch in use is left
		var burn := Rect2(r.position + Vector2(5, 4), Vector2(r.size.x - 10, 2))
		canvas.draw_rect(burn.grow(1), WATER_BG)
		canvas.draw_rect(Rect2(burn.position, Vector2(maxf(1.0, roundf(burn.size.x * stack.left())), 2)), InventoryScreen.BURN)
	if item.water_capacity > 0:
		var bar := Rect2(r.position + Vector2(5, r.size.y - 7), Vector2(r.size.x - 10, 2))
		canvas.draw_rect(bar.grow(1), WATER_BG)
		var full := float(stack.water) / float(item.water_capacity)
		if full > 0.0:
			canvas.draw_rect(Rect2(bar.position, Vector2(maxf(1.0, roundf(bar.size.x * full)), bar.size.y)), WATER)


## His stamina and its most: in the saddle, the horse's.
func _breath() -> Vector2:
	if _player.mount:
		return Vector2(_player.mount.stamina, _player.mount.data.max_stamina)
	return Vector2(_player.stamina, _player.max_stamina)
