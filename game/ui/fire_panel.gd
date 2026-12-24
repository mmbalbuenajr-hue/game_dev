class_name FirePanel
extends StationPanel
## A fire's fuel panel (group fire_panel) for the bonfire, a hearth, a torch, a candle or a lantern (FuelFire),
## opened by clicking it or F beside it: the two fuels on top with how many he carries, below them the fire's
## fuel slots (six in the bonfire). The first is burning (lit,
## with an ember bar for what's left of it). Mouse only, no labels:
##   charcoal / logs on top   click: puts one on the fire (dim when he has none)
##   a waiting piece          right-click: takes it back
##   the pot (bonfire only)   click: hangs his cooking pot over the fire, or opens it; right-click: takes it down
## Any fuel (burn_seconds > 0) can also be dragged onto the panel from the hotbar or bag: the whole
## stack, as much as fits.

const COLUMNS := 3

var fire: FuelFire:
	get: return anchor as FuelFire
var _drag_ok := false


func _ready() -> void:
	super()
	add_to_group(&"fire_panel")
	leave_distance = 96.0


func open_at(at: Node2D) -> void:
	var lamp := at as Lamp
	title = lamp.title if lamp else "BONFIRE"
	lift = 14.0 if lamp else 34.0
	body = Vector2(96, 48 + ceili((at as FuelFire).fuel_slots / float(COLUMNS)) * (SLOT + GAP))
	super(at)


func slot_rect(i: int) -> Rect2:
	var slots := fire.fuel_slots if fire else 6
	return row_rect(i % COLUMNS, mini(slots, COLUMNS), 39.0 + (i / COLUMNS) * (SLOT + GAP))


func choice_rect(i: int) -> Rect2:
	return row_rect(i, 3, 9.0, 27.0) if camp() else row_rect(i, 2, 9.0, 34.0)


## The bonfire (it takes a pot), or null.
func camp() -> Campfire:
	return anchor as Campfire


func pot_rect() -> Rect2:
	return choice_rect(2)


## Hangs his pot, or opens the one that hangs there.
func use_pot() -> bool:
	if camp() == null or _player == null or not (camp().pot or camp().hang_pot(_player.inventory)):
		return false
	return camp().open_panel()


func choice_item(i: int) -> ItemData:
	return load(FuelFire.CHARCOAL if i == 0 else FuelFire.LOGS) as ItemData


func slot_at(pos: Vector2) -> int:
	for i in (fire.fuel_slots if fire else 6):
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
		if camp() and pot_rect().has_point(at):
			camp().take_pot(_player.inventory)
			return
		take_back(slot_at(at))
		return
	if camp() and pot_rect().has_point(at):
		use_pot()
		return
	for i in 2:
		if choice_rect(i).has_point(at):
			add_one(choice_item(i))


func _can_drop_data(at: Vector2, data: Variant) -> bool:
	_mouse = at
	var stack := dragged_stack(data)
	if stack and camp() and not camp().pot and stack.item.resource_path == Campfire.POT:
		return true
	_drag_ok = stack != null and fire != null and FuelFire.is_fuel(stack.item) and fire.room() > 0
	return _drag_ok


func _drop_data(_at: Vector2, data: Variant) -> void:
	var stack := dragged_stack(data)
	if stack and stack.item.resource_path == Campfire.POT:
		use_pot()
		return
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
	if camp():
		var r := pot_rect()
		var pot := load(Campfire.POT) as ItemData
		var has := camp().pot or (_player and _player.inventory.count_of(pot) > 0)
		draw_slot(r, camp().pot)
		draw_item(r, pot, 1, not has)
	for i in fire.fuel_slots:
		var r := slot_rect(i)
		draw_slot(r, (i == 0 and fire.is_lit()) or (_drag_ok and i >= fire.fuel.size())) # where a drop goes
		if i < fire.fuel.size():
			draw_item(r, fire.fuel[i], 1)
	if fire.is_lit(): # the burning piece: what's left of it
		var bar := Rect2(slot_rect(0).position + Vector2(4, SLOT - 6), Vector2(SLOT - 8, 2))
		draw_rect(bar.grow(1), SHADOW)
		draw_rect(Rect2(bar.position, Vector2(maxf(1.0, roundf(bar.size.x * fire.burning_fraction())), 2)), Color("e8792a"))
