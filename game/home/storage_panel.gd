class_name StoragePanel
extends StationPanel
## An open chest, crate or cupboard (Home): its slots on top, his bag and hotbar below. A click moves a
## whole stack across, a right click one piece. The three buttons over each part sort it (not the hotbar). Made by Home; closes with Esc, F or walking away.

const COLUMNS := 10
const STEP := SLOT + GAP
const SPLIT := 19.0 ## px between the chest and the bag

var home: Home
var key := Vector3i.MAX
var store: Inventory
var sort_store := SortButtons.new()
var sort_bag := SortButtons.new()


func _ready() -> void:
	super()
	add_to_group(&"storage_panel")
	leave_distance = 64.0
	visibility_changed.connect(func() -> void:
		if not visible and key != Vector3i.MAX:
			var was := key
			key = Vector3i.MAX
			store = null
			if home:
				home.store_closed(was))


func open_store(at: Vector3i, node: Node2D, slots: Inventory, name_: String) -> void:
	if visible:
		close()
	key = at
	store = slots
	title = name_
	var rows := ceili(store.slots.size() / float(COLUMNS))
	body = Vector2(COLUMNS * STEP + 18.0, (rows + 4) * STEP + SPLIT + 16.0)
	lift = 40.0
	sort_store.corner = Vector2(body.x - 6.0, TAB_H)
	sort_bag.corner = Vector2(body.x - 6.0, slot_rect(COLUMNS, true).position.y - 2.0)
	open_at(node)


func slot_rect(i: int, bag: bool) -> Rect2:
	var rows := ceili(store.slots.size() / float(COLUMNS))
	var row := i / COLUMNS
	if bag: # the hotbar's ten at the bottom, as on the screen
		row = 3 if i < COLUMNS else row - 1
	var y := 9.0 + row * STEP + (rows * STEP + SPLIT if bag else 0.0)
	return Rect2(Vector2(10.0 + (i % COLUMNS) * STEP, TAB_H + y), Vector2(SLOT, SLOT))


## A bookshelf takes books, a dresser tableware, a chest anything.
func fits(item: ItemData) -> bool:
	var data: Furnishing = home.pieces[key]["data"] if home and home.pieces.has(key) else null
	return data == null or data.shelf == &"" or item.shelf == data.shelf


## Moves up to `count` of a slot's stack to the other side. Returns how many went.
func move(from: Inventory, i: int, to: Inventory, count: int) -> int:
	var s := from.slots[i]
	if s.is_empty() or (to == store and not fits(s.item)):
		return 0
	var moved := 0
	var what := s.item
	count = mini(count, s.count)
	if s.wear <= 0.0:
		for j in to.slots.size():
			var t := to.slots[j]
			if count > 0 and t.item == s.item and t.wear <= 0.0 and t.count < s.item.max_stack and s.item.water_capacity == 0:
				var n := mini(count, s.item.max_stack - t.count)
				t.count += n
				count -= n
				moved += n
				to.slot_changed.emit(j)
	for step in 2: # into the bag before the hotbar
		for j in to.slots.size():
			if count <= 0 or not to.slots[j].is_empty() or (to.size > COLUMNS * 2 and step == 0 and j < COLUMNS):
				continue
			var t := to.slots[j]
			t.item = s.item
			t.count = count
			t.water = s.water
			t.wear = s.wear
			moved += count
			count = 0
			to.slot_changed.emit(j)
	if moved > 0:
		from.remove(i, moved)
		if home:
			home.store_changed(key)
			var relations := Relations.of(get_tree())
			if relations: # is it his own chest, somebody's, or the town's?
				relations.moved(key, what, moved if to == store else -moved)
	return moved


## Puts the chest, or the bag, in order.
func sort(which: Inventory, by: ItemGroups.By) -> void:
	which.sort(by, 0 if which == store else Inventory.HOTBAR_SIZE)
	if home:
		home._sound(&"pluck", anchor.global_position)
		if which == store:
			home.store_changed(key)


func _clicked(at: Vector2, right: bool) -> void:
	if store == null:
		return
	if sort_store.at(at) >= 0:
		sort(store, sort_store.at(at) as ItemGroups.By)
		return
	if sort_bag.at(at) >= 0:
		sort(_player.inventory, sort_bag.at(at) as ItemGroups.By)
		return
	for i in store.slots.size():
		if slot_rect(i, false).has_point(at):
			move(store, i, _player.inventory, 1 if right else 9999)
			return
	for i in _player.inventory.slots.size():
		if slot_rect(i, true).has_point(at):
			move(_player.inventory, i, store, 1 if right else 9999)
			return


func _draw_body() -> void:
	if store == null:
		return
	var over: ItemData = null
	for bag: bool in [false, true]:
		var from := _player.inventory if bag else store
		for i in from.slots.size():
			var r := slot_rect(i, bag)
			var s := from.slots[i]
			draw_slot(r)
			if not s.is_empty():
				draw_item(r, s.item, s.count, bag and not fits(s.item))
				if r.has_point(_mouse):
					over = s.item
	var line := slot_rect(COLUMNS, true).position.y - 9.0
	draw_rect(Rect2(10, line, body.x - 20 - SortButtons.WIDTH, 1), Color(0, 0, 0, 0.5))
	sort_store.draw(self, _mouse)
	sort_bag.draw(self, _mouse)
	var by := maxi(sort_store.at(_mouse), sort_bag.at(_mouse))
	if over or by >= 0: # its name, where the pointer is
		var text: String = over.display_name.to_upper() if over else SortButtons.NAMES[by]
		var w := FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
		var at := Vector2(clampf(_mouse.x - w / 2.0, 4, size.x - w - 6), maxf(_mouse.y - 12.0, 12.0) if over else _mouse.y + 22.0).round()
		draw_rect(Rect2(at + Vector2(-3, -8), Vector2(w + 6, 11)), SHADOW)
		draw_string(FONT, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, TITLE)
