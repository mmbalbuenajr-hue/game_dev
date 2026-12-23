class_name FirePanel
extends Control
## The bonfire's fuel panel (in the HUD, just above the hotbar; groups fire_panel, esc_closes). Opened
## by clicking the bonfire or F beside it (Campfire.open_panel); it doesn't pause the game.
##
## Shows the fire's six fuel slots (the burning one first, with a bar for what's left of it), what
## each piece is and how long it burns, and when the fire will go out. "+ CHARCOAL" / "+ LOG" put one
## from his bag on the fire; any fuel item (burn_seconds > 0) can also be dragged here from the hotbar
## or the bag (the whole stack, as much as fits). Right-click a waiting piece (not the burning one) to
## take it back. Closes with Esc, its X, or when he walks away from the fire.

const W := 176.0
const H := 86.0
const SLOT := 24.0
const GAP := 3.0
const ABOVE_BOTTOM := 96.0 ## px from the screen's bottom edge to the panel's (over the hotbar)
const HOUR := 20.0 ## game seconds in an hour (a 480 s day)
const SLOT_ART := "res://assets/art/ui/hud/slot.png"
const SLOT_LIT_ART := "res://assets/art/ui/hud/slot_selected.png"

var fire: Campfire
var _player: Player
var _drag_ok := false
var _hover_slot := -1
var _hover_button := -1
var _note := ""
var _note_left := 0.0
var _slot_tex: Texture2D
var _slot_lit: Texture2D


func _ready() -> void:
	add_to_group(&"fire_panel")
	add_to_group(&"esc_closes")
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	size = Vector2(W, H)
	_slot_tex = load(SLOT_ART) as Texture2D
	_slot_lit = load(SLOT_LIT_ART) as Texture2D
	visibility_changed.connect(func() -> void:
		if not visible:
			fire = null)


func open(at: Campfire) -> void:
	fire = at
	_player = get_tree().get_first_node_in_group(&"player") as Player
	_place()
	visible = true
	queue_redraw()


func close() -> void:
	visible = false


func _place() -> void:
	var view := get_viewport_rect().size
	position = Vector2(roundf((view.x - W) / 2.0), roundf(view.y - ABOVE_BOTTOM - H))
	size = Vector2(W, H)


func _process(delta: float) -> void:
	if not visible:
		return
	if fire == null or not is_instance_valid(fire) or _player == null \
			or _player.global_position.distance_to(fire.global_position) > fire.click_reach + 24.0:
		close()
		return
	_place()
	if _note_left > 0.0:
		_note_left -= delta
	queue_redraw() # the burning bar and the time left move


# ---------------------------------------------------------------- layout

func slot_rect(i: int) -> Rect2:
	var row := 6.0 * SLOT + 5.0 * GAP
	return Rect2(Vector2(roundf((W - row) / 2.0) + i * (SLOT + GAP), 14.0), Vector2(SLOT, SLOT))


func button_rect(i: int) -> Rect2:
	return Rect2(Vector2(8.0 + i * 82.0, 50.0), Vector2(78.0, 13.0))


func close_rect() -> Rect2:
	return Rect2(Vector2(W - 13.0, 3.0), Vector2(10.0, 10.0))


func slot_at(pos: Vector2) -> int:
	for i in 6:
		if slot_rect(i).has_point(pos):
			return i
	return -1


func button_item(i: int) -> ItemData:
	return load(Campfire.CHARCOAL if i == 0 else Campfire.LOGS) as ItemData


# ---------------------------------------------------------------- actions

## Puts one of an item from his bag on the fire. True if one went on.
func add_one(item: ItemData) -> bool:
	if fire == null or _player == null or item == null:
		return false
	if _player.inventory.count_of(item) <= 0:
		_say("NO %s" % item.display_name.to_upper())
		return false
	if fire.room() <= 0:
		_say("THE FIRE IS FULL")
		return false
	if fire.add_fuel(item, 1) == 1:
		_player.inventory.take(item, 1)
		return true
	return false


## Puts what an inventory slot holds on the fire (as much as fits). Returns how many went on.
func add_from_slot(index: int) -> int:
	if fire == null or _player == null:
		return 0
	var stack: ItemStack = _player.inventory.slots[index]
	if stack.is_empty() or not Campfire.is_fuel(stack.item):
		_say("THAT WON'T BURN")
		return 0
	var n := fire.add_fuel(stack.item, stack.count)
	if n > 0:
		_player.inventory.remove(index, n)
	else:
		_say("THE FIRE IS FULL")
	return n


## Takes a waiting piece back into his bag.
func take_back(slot: int) -> bool:
	if fire == null or _player == null or slot <= 0 or slot >= fire.fuel.size():
		return false
	var item: ItemData = fire.fuel[slot]
	if _player.inventory.add(item, 1) > 0:
		_say("BAG FULL")
		return false
	fire.take_fuel(slot)
	return true


func _say(text: String) -> void:
	_note = text
	_note_left = 1.6


func _gui_input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion:
		_hover_slot = slot_at(motion.position)
		_hover_button = -1
		for i in 2:
			if button_rect(i).has_point(motion.position):
				_hover_button = i
		return
	var mb := event as InputEventMouseButton
	if mb == null or not mb.pressed:
		return
	accept_event()
	if mb.button_index == MOUSE_BUTTON_LEFT:
		if close_rect().has_point(mb.position):
			close()
			return
		for i in 2:
			if button_rect(i).has_point(mb.position):
				add_one(button_item(i))
	elif mb.button_index == MOUSE_BUTTON_RIGHT:
		take_back(slot_at(mb.position))


func _can_drop_data(_at: Vector2, data: Variant) -> bool:
	_drag_ok = false
	if fire == null or _player == null or not (data is Dictionary) or not (data as Dictionary).has("inventory_slot"):
		return false
	var stack: ItemStack = _player.inventory.slots[int(data["inventory_slot"])]
	_drag_ok = not stack.is_empty() and Campfire.is_fuel(stack.item) and fire.room() > 0
	return _drag_ok


func _drop_data(_at: Vector2, data: Variant) -> void:
	_drag_ok = false
	add_from_slot(int(data["inventory_slot"]))


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_END or what == NOTIFICATION_MOUSE_EXIT:
		_drag_ok = false
		_hover_slot = -1
		_hover_button = -1


# ---------------------------------------------------------------- drawing

static func duration(seconds: float) -> String:
	var hours := int(ceil(seconds / HOUR))
	if hours >= 24:
		return "%dD %dH" % [hours / 24, hours % 24]
	return "%dH" % hours


func _draw() -> void:
	if fire == null:
		return
	var r := Rect2(Vector2.ZERO, Vector2(W, H))
	UiFrame.panel(self, r)
	UiFrame.banner(self, r, "BONFIRE")
	UiFrame.text(self, "X", close_rect().position + Vector2(2, 8), UiFrame.CREAM)
	for i in 6:
		var s := slot_rect(i)
		var lit := (i == 0 and fire.is_lit()) or (_drag_ok and i >= fire.fuel.size()) # where a drop goes
		draw_texture(_slot_lit if lit else _slot_tex, s.position)
		if i < fire.fuel.size():
			var item: ItemData = fire.fuel[i]
			if item.icon:
				draw_texture(item.icon, (s.position + (s.size - item.icon.get_size()) / 2.0).floor())
		if i == 0:
			var bar := Rect2(s.position + Vector2(2, SLOT + 2), Vector2(SLOT - 4, 2))
			draw_rect(bar.grow(1), Color(0.05, 0.05, 0.06))
			if fire.is_lit():
				draw_rect(Rect2(bar.position, Vector2(roundf(bar.size.x * fire.burning_fraction()), 2)),
					Campfire.pip_color(fire.fuel[0]))
	# what's under the mouse, or when it goes out
	var line := ""
	var colour := UiFrame.CREAM
	if _note_left > 0.0:
		line = _note
		colour = Color("e8792a")
	elif _drag_ok:
		line = "DROP TO BURN IT"
	elif _hover_slot >= 0 and _hover_slot < fire.fuel.size():
		var item: ItemData = fire.fuel[_hover_slot]
		line = "%s  %s" % [item.display_name.to_upper(), ("BURNING" if _hover_slot == 0 else
			"%s  RMB: TAKE BACK" % duration(item.burn_seconds))]
	elif _hover_button >= 0:
		var item := button_item(_hover_button)
		line = "%s BURNS %s" % [item.display_name.to_upper(), duration(item.burn_seconds)]
	elif fire.is_lit():
		line = "GOES OUT IN %s" % duration(fire.time_left())
	else:
		line = "THE FIRE IS OUT"
		colour = Color("c38b80")
	UiFrame.text_centered(self, line, Vector2(W / 2.0, 46.0), colour)
	for i in 2:
		var b := button_rect(i)
		var item := button_item(i)
		var have := _player.inventory.count_of(item) if _player else 0
		var ok := have > 0 and fire.room() > 0
		draw_rect(b, Color("2a3440") if _hover_button == i and ok else Color("1d252e"))
		draw_rect(b, UiFrame.CREAM if ok else UiFrame.DIM, false, 1.0)
		var label := "+ %s  %d" % ["CHARCOAL" if i == 0 else "LOG", have]
		UiFrame.text_centered(self, label, b.position + Vector2(b.size.x / 2.0, 10), UiFrame.CREAM_LIT if ok else UiFrame.DIM)
	UiFrame.text_centered(self, "OR DRAG FUEL HERE", Vector2(W / 2.0, 77.0), UiFrame.DIM, false)
