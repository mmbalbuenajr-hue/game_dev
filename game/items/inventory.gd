class_name Inventory
extends Node
## The player's item slots. The first HOTBAR_SIZE slots are the hotbar; one of them is selected
## (keys 1-0, mouse wheel).

signal slot_changed(index: int)
signal selected_changed(index: int)

const HOTBAR_SIZE := 10

@export var size: int = 40

var slots: Array[ItemStack] = []
var selected: int = 0


func _init() -> void:
	_resize()


func _ready() -> void:
	_resize()


func _resize() -> void:
	while slots.size() < size:
		slots.append(ItemStack.new())


func get_stack(index: int) -> ItemStack:
	return slots[index]


func selected_item() -> ItemData:
	return slots[selected].item if not slots[selected].is_empty() else null


func select(index: int) -> void:
	index = wrapi(index, 0, HOTBAR_SIZE)
	if index != selected:
		selected = index
		selected_changed.emit(index)


func select_next(step: int) -> void:
	select(selected + step)


## Adds items, filling matching stacks first, then empty slots (hotbar first). Returns what didn't fit.
func add(item: ItemData, count: int = 1) -> int:
	for i in slots.size():
		var s := slots[i]
		if count > 0 and s.item == item and s.count < item.max_stack:
			var n := mini(count, item.max_stack - s.count)
			s.count += n
			count -= n
			slot_changed.emit(i)
	for i in slots.size():
		var s := slots[i]
		if count > 0 and s.is_empty():
			var n := mini(count, item.max_stack)
			s.item = item
			s.count = n
			s.wear = 0.0
			s.water = item.water_capacity # water carriers come full
			count -= n
			slot_changed.emit(i)
	return count


## Puts items into one slot (it must be empty or hold the same item). Returns what didn't fit.
func put(index: int, item: ItemData, count: int = 1) -> int:
	var s := slots[index]
	if not s.is_empty() and s.item != item:
		return count
	var n := mini(count, item.max_stack - (s.count if not s.is_empty() else 0))
	if s.is_empty():
		s.water = item.water_capacity
		s.wear = 0.0
	s.item = item
	s.count = (s.count if s.count > 0 else 0) + n
	slot_changed.emit(index)
	return count - n


## Swaps two slots (moving items between the hotbar and the bag).
func swap(a: int, b: int) -> void:
	if a == b:
		return
	var t := slots[a]
	slots[a] = slots[b]
	slots[b] = t
	slot_changed.emit(a)
	slot_changed.emit(b)


## Changes the water in a slot's water carrier (clamped to its capacity). Returns the new amount.
func set_water(index: int, amount: int) -> int:
	var s := slots[index]
	if s.is_empty() or s.item.water_capacity <= 0:
		return 0
	s.water = clampi(amount, 0, s.item.water_capacity)
	slot_changed.emit(index)
	return s.water


## Room for `count` of an item?
func has_room(item: ItemData, count: int = 1) -> bool:
	for s in slots:
		if s.is_empty():
			count -= item.max_stack
		elif s.item == item:
			count -= item.max_stack - s.count
	return count <= 0


## Moves slot `from` onto slot `to`: fills up the same item's stack, else the two change places.
func move(from: int, to: int) -> void:
	var a := slots[from]
	var b := slots[to]
	if from == to or a.is_empty():
		return
	if b.item != a.item or b.is_empty() or b.count >= a.item.max_stack or a.wear > 0.0 or b.wear > 0.0:
		swap(from, to)
		return
	var n := mini(a.count, a.item.max_stack - b.count)
	b.count += n
	remove(from, n)
	slot_changed.emit(to)


## Puts the slots from `from` on in order (ItemGroups.By), filling up stacks of the same thing first. The
## hotbar is left alone with `from` = HOTBAR_SIZE.
func sort(by: ItemGroups.By, from: int = 0) -> void:
	var stacks: Array[ItemStack] = []
	for i in range(from, slots.size()):
		var s := slots[i]
		if s.is_empty():
			continue
		if s.wear <= 0.0 and s.item.water_capacity == 0: # worn and filled ones stay as they are
			for t in stacks:
				if t.item == s.item and t.wear <= 0.0 and s.count > 0:
					var n := mini(s.count, s.item.max_stack - t.count)
					t.count += n
					s.count -= n
			if s.count <= 0:
				continue
		stacks.append(s)
	stacks.sort_custom(ItemGroups.stack_before.bind(by))
	for i in range(from, slots.size()):
		slots[i] = stacks[i - from] if i - from < stacks.size() else ItemStack.new()
		slot_changed.emit(i)


func remove(index: int, count: int = 1) -> ItemData:
	var s := slots[index]
	if s.is_empty():
		return null
	var item := s.item
	s.count -= count
	if s.count <= 0:
		s.item = null
		s.count = 0
	slot_changed.emit(index)
	return item


func count_of(item: ItemData) -> int:
	var n := 0
	for s in slots:
		if s.item == item:
			n += s.count
	return n


## Removes `count` of an item from wherever it is (bag first, then the hotbar). Returns how many
## were taken (less than count if there weren't enough).
func take(item: ItemData, count: int = 1) -> int:
	var taken := 0
	for i in range(slots.size() - 1, -1, -1):
		if taken >= count:
			break
		var s := slots[i]
		if s.item == item:
			var n := mini(count - taken, s.count)
			remove(i, n)
			taken += n
	return taken


# ---------------------------------------------------------------- saving (SaveGame)


func save_state() -> Dictionary:
	var out: Array = []
	for s in slots:
		out.append([] if s.is_empty() else [s.item.resource_path, s.count, s.water, s.wear])
	return {"slots": out, "selected": selected}


func load_state(state: Dictionary) -> void:
	var saved: Array = state.get("slots", [])
	for i in slots.size():
		var s := slots[i]
		var entry: Array = saved[i] if i < saved.size() else []
		s.item = SaveGame.resource(String(entry[0])) as ItemData if entry.size() >= 3 else null
		s.count = int(entry[1]) if s.item else 0
		s.water = int(entry[2]) if s.item else 0
		s.wear = float(entry[3]) if s.item and entry.size() >= 4 else 0.0
		slot_changed.emit(i)
	select(int(state.get("selected", 0)))
