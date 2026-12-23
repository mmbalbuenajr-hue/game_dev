class_name FirePanel
extends StationPanel
## The bonfire's fuel panel (group fire_panel), opened by clicking the bonfire or F beside it: the two
## fuels on top with how many he carries, below them the fire's six fuel slots. The first is burning (lit,
## with an ember bar for what's left of it). Mouse only, no labels:
##   charcoal / logs on top   click: puts one on the fire (dim when he has none)
##   a waiting piece          right-click: takes it back
## Any fuel (burn_seconds > 0) can also be dragged onto the panel from the hotbar or bag: the whole
## stack, as much as fits.

const COLUMNS := 3

var fire: Campfire:
	get: return anchor as Campfire
var _drag_ok := false


func _ready() -> void:
	super()
	add_to_group(&"fire_panel")
	title = "BONFIRE"
	body = Vector2(96, 100)
	lift = 34.0
	leave_distance = 96.0


func slot_rect(i: int) -> Rect2:
	return row_rect(i % COLUMNS, COLUMNS, 39.0 + (i / COLUMNS) * (SLOT + GAP))


func choice_rect(i: int) -> Rect2:
	return row_rect(i, 2, 9.0, 34.0)


func choice_item(i: int) -> ItemData:
	return load(Campfire.CHARCOAL if i == 0 else Campfire.LOGS) as ItemData


func slot_at(pos: Vector2) -> int:
	for i in 6:
		if slot_rect(i).has_point(pos):
			return i
	return -1


## Puts one of an item from his bag on the fire. True if one went on.
func add_one(item: ItemData) -> bool:
	if fire == null or _player == null or item == null or _player.inventory.count_of(item) <= 0:
		return false
	if fire.add_fuel(item, 1) != 1:
		return false
	_player.inventory.take(item, 1)
	return true


## Puts what an inventory slot holds on the fire (as much as fits). Returns how many went on.
func add_from_slot(index: int) -> int:
	if fire == null or _player == null:
		return 0
	var stack: ItemStack = _player.inventory.slots[index]
	if stack.is_empty():
		return 0
	var n := fire.add_fuel(stack.item, stack.count)
	if n > 0:
		_player.inventory.remove(index, n)
	return n


## Takes a waiting piece back into his bag.
func take_back(slot: int) -> bool:
	if fire == null or _player == null or slot <= 0 or slot >= fire.fuel.size():
		return false
	if _player.inventory.add(fire.fuel[slot], 1) > 0:
		return false # no room in the bag
	fire.take_fuel(slot)
	return true


func _clicked(at: Vector2, right: bool) -> void:
	if right:
		take_back(slot_at(at))
		return
	for i in 2:
		if choice_rect(i).has_point(at):
			add_one(choice_item(i))


func _can_drop_data(at: Vector2, data: Variant) -> bool:
	_mouse = at
	var stack := dragged_stack(data)
	_drag_ok = stack != null and fire != null and Campfire.is_fuel(stack.item) and fire.room() > 0
	return _drag_ok


func _drop_data(_at: Vector2, data: Variant) -> void:
	add_from_slot(int(data["inventory_slot"]))


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_END or what == NOTIFICATION_MOUSE_EXIT:
		_drag_ok = false


func _draw_body() -> void:
	if fire == null:
		return
	for i in 2:
		var r := choice_rect(i)
		var have := _player.inventory.count_of(choice_item(i)) if _player else 0
		draw_item(r, choice_item(i), have, have == 0)
		if r.has_point(_mouse) and have > 0:
			draw_brackets(r)
	for i in fire.fuel_slots:
		var r := slot_rect(i)
		draw_slot(r, (i == 0 and fire.is_lit()) or (_drag_ok and i >= fire.fuel.size())) # where a drop goes
		if i < fire.fuel.size():
			draw_item(r, fire.fuel[i], 1)
	if fire.is_lit(): # the burning piece: what's left of it
		var bar := Rect2(slot_rect(0).position + Vector2(4, SLOT - 6), Vector2(SLOT - 8, 2))
		draw_rect(bar.grow(1), SHADOW)
		draw_rect(Rect2(bar.position, Vector2(maxf(1.0, roundf(bar.size.x * fire.burning_fraction())), 2)), Color("e8792a"))
