class_name InventoryScreen
extends Control
## The inventory (Tab / I), over the hotbar: what he can make by hand on the left, the knight with his gear
## and stats on the right, the bag below in line with the hotbar's slots. In the station panels' iron and
## brass (StationPanel's art). Doesn't pause. Groups: inventory_screen, esc_closes.
##
## Mouse: drag anything between the bag, the hotbar and the gear slots (same items stack); left click swaps a
## bag slot with the hotbar's selected one; right click puts gear on or takes it off; a click on something he
## can make makes it; the three buttons over the bag sort it (not the hotbar). Hovering shows what a thing is, and what it takes to make (have / need).
## Hand recipes: data/recipes/ with station "hand".

signal crafted(recipe: Recipe)

const COLUMNS := 10
const SLOT := 24.0
const STEP := 26.0
const TAB_H := 13.0
const GAP := 4.0
const WIDTH := 278.0
const CRAFT_COLUMNS := 3
const CRAFT := Rect2(0, TAB_H, 94, 128)
const GEAR := Rect2(98, TAB_H, 180, 128)
const BAG := Rect2(0, TAB_H + 128 + GAP + TAB_H, 278, 90)
const PORTRAIT := Rect2(52, 10, 76, 80) ## inside the gear plate
const ARMOURY := Rect2(200, 0, 72, 14) ## the button to the armoury, over the gear
const ART := "res://assets/art/ui/hud/"
const RECIPES := "res://data/recipes/"
const FONT := StationPanel.FONT
const TITLE := Color("ecd08f")
const TEXT := Color("e8dcc0")
const DIM := Color("988056")
const GOOD := Color("8fbf6a")
const BAD := Color("d0644a")
const BURN := Color("e8792a")
const STAT_COLORS := {&"precision": Color("a7c4d6"), &"defense": Color("b0abb3"), &"offense": Color("c38b80"),
	&"endurance": Color("9fb07a"), &"mobility": Color("d6b14a")}
## Gear slots inside the gear plate, and the faint picture of what goes there.
const GEAR_SLOTS := {
	ItemData.Slot.HEAD: [Vector2(16, 10), "knight_helm"], ItemData.Slot.CHEST: [Vector2(16, 38), "knight_breastplate"],
	ItemData.Slot.LEGS: [Vector2(16, 66), "knight_greaves"], ItemData.Slot.PRIMARY: [Vector2(140, 2), "knight_sword"],
	ItemData.Slot.SECONDARY: [Vector2(140, 26), "knight_shield"], ItemData.Slot.AMULET: [Vector2(140, 50), "amulet_amber"],
	ItemData.Slot.RING: [Vector2(140, 74), "ring_garnet"],
}

var _portrait: CharacterRig ## him, for the picture
var recipes: Array[Recipe] = []

var _player: Player
var _hotbar: Hotbar
var _mouse := Vector2(-1000, -1000)
var _pressed: Dictionary = {} # what the left button went down on
var _time: float = 0.0
var _made: Recipe
var _made_left: float = 0.0
var _refused_left: float = 0.0
var _plate := StyleBoxTexture.new()
var _tab := StyleBoxTexture.new()
var _slot: Texture2D
var _slot_lit: Texture2D
var _ghosts: Dictionary = {}
var _sound: AudioStreamPlayer
var sort_buttons := SortButtons.new()


func _ready() -> void:
	add_to_group(&"inventory_screen")
	add_to_group(&"esc_closes")
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	size = Vector2(WIDTH, BAG.end.y)
	sort_buttons.corner = Vector2(BAG.end.x - 6.0, BAG.position.y)
	_plate.texture = load(ART + "station_panel.png")
	_plate.set_texture_margin_all(8.0)
	_tab.texture = load(ART + "station_tab.png")
	_tab.set_texture_margin_all(6.0)
	_tab.texture_margin_bottom = 0.0
	_slot = load(ART + "slot.png")
	_slot_lit = load(ART + "slot_selected.png")
	for slot: ItemData.Slot in GEAR_SLOTS:
		_ghosts[slot] = load("res://assets/art/items/%s.png" % GEAR_SLOTS[slot][1])
	for file in ResourceLoader.list_directory(RECIPES):
		var r := load(RECIPES + file) as Recipe
		if r and r.enabled and r.station == &"hand" and r.result:
			recipes.append(r)
	recipes.sort_custom(func(a: Recipe, b: Recipe) -> bool:
		return a.id == &"hand_torch" or (b.id != &"hand_torch" and String(a.id) < String(b.id)))
	_sound = AudioStreamPlayer.new()
	_sound.stream = load("res://assets/audio/sfx/pluck.tres")
	_sound.bus = &"SFX"
	add_child(_sound)
	_bind.call_deferred()


func _bind() -> void:
	_player = get_tree().get_first_node_in_group(&"player") as Player
	_hotbar = get_tree().get_first_node_in_group(&"hotbar") as Hotbar


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"inventory") and _player:
		visible = not visible
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not visible or _player == null:
		return
	_time += delta
	_made_left = maxf(_made_left - delta, 0.0)
	_refused_left = maxf(_refused_left - delta, 0.0)
	_place()
	queue_redraw()


## Its columns stand over the hotbar's slots.
func _place() -> void:
	if _hotbar:
		var bar := _hotbar.get_global_transform() * _hotbar.slot_rect(0).position
		var plate := _hotbar.get_global_transform() * _hotbar.bar_rect().position
		position = Vector2(bar.x - 10.0, plate.y - size.y - 2.0).round()


## Only the plates take the mouse, not the gaps between them.
func _has_point(at: Vector2) -> bool:
	return sort_buttons.at(at) >= 0 or ARMOURY.has_point(at) or CRAFT.grow(3).has_point(at) or GEAR.grow(3).has_point(at) or BAG.grow(3).has_point(at)


# ---------------------------------------------------------------- where things are

func bag_count() -> int:
	return _player.inventory.size - Inventory.HOTBAR_SIZE if _player else 0


## Rect of inventory slot `index` (from HOTBAR_SIZE on).
func bag_rect(index: int) -> Rect2:
	var i := index - Inventory.HOTBAR_SIZE
	return Rect2(BAG.position + Vector2(10 + (i % COLUMNS) * STEP, 7 + (i / COLUMNS) * STEP), Vector2(SLOT, SLOT))


func gear_rect(slot: ItemData.Slot) -> Rect2:
	return Rect2(GEAR.position + (GEAR_SLOTS[slot][0] as Vector2), Vector2(SLOT, SLOT))


func recipe_rect(i: int) -> Rect2:
	return Rect2(CRAFT.position + Vector2(9 + (i % CRAFT_COLUMNS) * STEP, 10 + (i / CRAFT_COLUMNS) * STEP), Vector2(SLOT, SLOT))


## What is at a point: {"bag": index}, {"gear": slot}, {"recipe": i}, {"sort": by}, {"armoury": true} or {}.
func thing_at(at: Vector2) -> Dictionary:
	if sort_buttons.at(at) >= 0:
		return {"sort": sort_buttons.at(at)}
	if ARMOURY.has_point(at):
		return {"armoury": true}
	for i in bag_count():
		if bag_rect(Inventory.HOTBAR_SIZE + i).has_point(at):
			return {"bag": Inventory.HOTBAR_SIZE + i}
	for slot: ItemData.Slot in GEAR_SLOTS:
		if gear_rect(slot).has_point(at):
			return {"gear": slot}
	for i in recipes.size():
		if recipe_rect(i).has_point(at):
			return {"recipe": i}
	return {}


# ---------------------------------------------------------------- doing things

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouse:
		_mouse = (event as InputEventMouse).position
	var mb := event as InputEventMouseButton
	if mb == null or _player == null:
		return
	accept_event()
	if mb.button_index == MOUSE_BUTTON_LEFT:
		var under := thing_at(mb.position)
		if mb.pressed:
			_pressed = under
		elif not _pressed.is_empty() and under == _pressed: # let go where it was pressed: a click, not a drag
			_pressed = {}
			_clicked(under)
	elif mb.pressed and mb.button_index == MOUSE_BUTTON_RIGHT:
		var thing := thing_at(mb.position)
		if thing.has("bag"):
			_player.equip_from_inventory(thing["bag"])
		elif thing.has("gear"):
			_player.unequip_to_inventory(thing["gear"])


func _clicked(thing: Dictionary) -> void:
	if thing.has("bag"):
		_player.inventory.swap(thing["bag"], _player.inventory.selected)
	elif thing.has("recipe"):
		craft(recipes[thing["recipe"]])
	elif thing.has("armoury"):
		(get_tree().get_first_node_in_group(&"armoury") as Armoury).toggle()
	elif thing.has("sort"):
		_player.inventory.sort(thing["sort"], Inventory.HOTBAR_SIZE)
		_sound.play()


## Makes something by hand. False without the materials or the room.
func craft(recipe: Recipe) -> bool:
	if not recipe.craft(_player.inventory):
		_refused_left = 0.4
		return false
	_made = recipe
	_made_left = 0.5
	_sound.play()
	crafted.emit(recipe)
	return true


func _get_drag_data(at: Vector2) -> Variant:
	_pressed = {}
	var thing := thing_at(at)
	if thing.has("bag"):
		return Hotbar.drag_slot(self, _player.inventory, thing["bag"])
	if thing.has("gear"):
		var item := _player.equipment.get_item(thing["gear"])
		if item and item.icon:
			set_drag_preview(Hotbar.drag_picture(item.icon))
			return {"equipment_slot": thing["gear"]}
	return null


func _can_drop_data(at: Vector2, data: Variant) -> bool:
	_mouse = at
	var thing := thing_at(at)
	if thing.has("bag"):
		return can_put(_player, data, thing["bag"])
	if thing.has("gear") and data is Dictionary and (data as Dictionary).has("inventory_slot"):
		var stack := _player.inventory.get_stack(int(data["inventory_slot"]))
		return not stack.is_empty() and stack.item.slot == thing["gear"]
	return false


func _drop_data(at: Vector2, data: Variant) -> void:
	var thing := thing_at(at)
	if thing.has("bag"):
		put(_player, data, thing["bag"])
	elif thing.has("gear"):
		_player.equip_from_inventory(int(data["inventory_slot"]))


## Can a dragged thing (an inventory slot or worn gear) go into inventory slot `to`? (Hotbar too.)
static func can_put(player: Player, data: Variant, to: int) -> bool:
	if player == null or not data is Dictionary:
		return false
	if (data as Dictionary).has("inventory_slot"):
		return true
	if (data as Dictionary).has("equipment_slot"): # onto nothing, or onto gear for the same place (they swap)
		var there := player.inventory.get_stack(to)
		return there.is_empty() or there.item.slot == data["equipment_slot"]
	return false


static func put(player: Player, data: Variant, to: int) -> void:
	if (data as Dictionary).has("inventory_slot"):
		player.inventory.move(int(data["inventory_slot"]), to)
		return
	if not player.inventory.get_stack(to).is_empty():
		player.equip_from_inventory(to)
		return
	var slot: ItemData.Slot = data["equipment_slot"]
	var item := player.equipment.get_item(slot)
	if item and player.inventory.put(to, item) == 0:
		player.equipment.unequip(slot)


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT or what == NOTIFICATION_DRAG_END:
		_mouse = Vector2(-1000, -1000)


# ---------------------------------------------------------------- drawing

func _draw() -> void:
	if _player == null:
		return
	_draw_plate(CRAFT, "CRAFT")
	_draw_plate(GEAR, "KNIGHT")
	_draw_plate(BAG, "BAG")
	sort_buttons.draw(self, _mouse)
	var lit := ARMOURY.has_point(_mouse)
	draw_rect(ARMOURY, SortButtons.DARK)
	draw_rect(ARMOURY.grow(-1), SortButtons.EDGE_LIT if lit else SortButtons.EDGE)
	draw_rect(ARMOURY.grow(-2), SortButtons.FACE_LIT if lit else SortButtons.FACE)
	_text("ARMOURY", ARMOURY.position + Vector2((ARMOURY.size.x - _width("ARMOURY")) / 2.0, 10), TITLE if lit else TEXT)
	_draw_recipes()
	_draw_gear()
	for i in bag_count():
		var index := Inventory.HOTBAR_SIZE + i
		var r := bag_rect(index)
		draw_texture(_slot_lit if r.has_point(_mouse) else _slot, r.position)
		Hotbar.draw_stack(self, r, _player.inventory.get_stack(index), FONT)
	if not get_viewport().gui_is_dragging():
		_draw_tooltip()


func _draw_plate(r: Rect2, title: String) -> void:
	var w := _width(title) + 18.0
	draw_style_box(_plate, r)
	draw_style_box(_tab, Rect2(Vector2(r.position.x + 6.0, r.position.y - TAB_H), Vector2(w, TAB_H + 4)))
	_text(title, r.position + Vector2(15.0, -2.0), TITLE)


func _draw_recipes() -> void:
	for i in CRAFT_COLUMNS * 4:
		var r := recipe_rect(i)
		if i >= recipes.size():
			draw_texture(_slot, r.position, Color(1, 1, 1, 0.45))
			continue
		var recipe := recipes[i]
		var ok := recipe.can_craft(_player.inventory)
		draw_texture(_slot_lit if r.has_point(_mouse) else _slot, r.position)
		var at := (r.position + (r.size - recipe.result.icon.get_size()) / 2.0).floor()
		if recipe == _made and _made_left > 0.0:
			at.y -= roundf(sin(_made_left / 0.5 * PI) * 5.0)
		draw_texture(recipe.result.icon, at, Color.WHITE if ok else Color(0.4, 0.38, 0.36, 0.75))
		if recipe.result_count > 1:
			var n := str(recipe.result_count)
			_text(n, r.end - Vector2(_width(n) + 3, 3), TITLE if ok else DIM)


func _draw_gear() -> void:
	var box := Rect2(GEAR.position + PORTRAIT.position, PORTRAIT.size)
	draw_rect(box, Color("0a0908"))
	draw_rect(box.grow(-1), Color("1f1910"))
	draw_rect(Rect2(box.position + Vector2(1, box.size.y - 19), Vector2(box.size.x - 2, 18)), Color("2c2416"))
	var element := Elements.of_player(_player) # what he is dressed in
	if element != &"":
		draw_texture(Elements.icon(element), box.position + Vector2(4, 4))
	draw_rect(Rect2(box.get_center() + Vector2(-17, 26), Vector2(34, 4)), Color(0, 0, 0, 0.35))
	_draw_knight(box)
	for slot: ItemData.Slot in GEAR_SLOTS:
		var r := gear_rect(slot)
		draw_texture(_slot_lit if r.has_point(_mouse) else _slot, r.position)
		var item := _player.equipment.get_item(slot)
		var tex: Texture2D = item.icon if item and item.icon else _ghosts[slot]
		draw_texture(tex, (r.position + (r.size - tex.get_size()) / 2.0).floor(), Color.WHITE if item else Color(0.35, 0.32, 0.3, 0.4))
	var totals := _player.equipment.total_stats()
	var x := GEAR.position.x + 12.0
	for s: StringName in ItemData.STATS:
		_text(String(s).left(3).to_upper(), Vector2(x, GEAR.position.y + 104), STAT_COLORS[s])
		_text(str(totals[s]), Vector2(x, GEAR.position.y + 115), TEXT)
		x += 33.0


## Him as he is dressed now, breathing, twice his size (a CharacterRig of its own: he himself may be running).
func _draw_knight(box: Rect2) -> void:
	if _portrait == null or _portrait.player != _player:
		if _portrait:
			_portrait.queue_free()
		_portrait = CharacterRig.still(_player)
		add_child(_portrait)
		return
	if _portrait.worn.hash() != CharacterRig.sets_of(_player).hash():
		_portrait.worn = CharacterRig.sets_of(_player)
		_portrait._choose()
	var feet := Vector2(box.get_center().x, box.end.y - 12.0).round()
	var living := LivingArmor.of(_player)
	var cape := RigCape.of(_player)
	if living:
		living.portrait(self, feet, 2.0, _time, false)
	if cape:
		cape.portrait(self, feet + Vector2(-0.5, -13.4) * 2.0, 2.0)
	for picture: Texture2D in _portrait.pictures():
		draw_texture_rect(picture, Rect2(feet - CharacterRig.ORIGIN * 2.0, Vector2.ONE * CharacterRig.FRAME * 2.0), false)
	if living:
		living.portrait(self, feet, 2.0, _time, true)


func _draw_tooltip() -> void:
	var thing := thing_at(_mouse)
	if thing.has("sort"):
		_box([[SortButtons.NAMES[thing["sort"]], TITLE]], null)
		return
	if thing.has("armoury"):
		_box([["EVERY ARMOR IN THE GAME", TITLE]], null)
		return
	var item: ItemData = null
	var recipe: Recipe = null
	var stack: ItemStack = null
	if thing.has("bag"):
		stack = _player.inventory.get_stack(thing["bag"])
		item = stack.item if not stack.is_empty() else null
	elif thing.has("gear"):
		item = _player.equipment.get_item(thing["gear"])
		if item == null:
			_box([[String(ItemData.SLOT_NAMES[thing["gear"]]).to_upper(), DIM]], null)
			return
	elif thing.has("recipe"):
		recipe = recipes[thing["recipe"]]
		item = recipe.result
	if item == null:
		return
	var lines: Array = [[item.display_name.to_upper() + (" x%d" % stack.count if stack and stack.count > 1 else ""), TITLE]]
	for line in _wrap(item.description, 150.0):
		lines.append([line, DIM])
	var stats: Array[String] = []
	for line in item.damage_lines():
		stats.append(line.to_upper())
	for s: StringName in ItemData.STATS:
		if item.stat(s) != 0:
			stats.append("%+d %s" % [item.stat(s), String(s).left(3).to_upper()])
	if not stats.is_empty():
		lines.append(["   ".join(stats), GOOD])
	var element := Elements.of_item(item)
	if element != &"":
		lines.append(["ELEMENT: " + Elements.title(element).to_upper(), Elements.color(element)])
	for power in item.charm_lines():
		lines.append([power.to_upper(), TITLE])
	if item.eat_health > 0.0 or item.eat_stamina > 0.0:
		lines.append(["+%d HEALTH   +%d STAMINA" % [int(item.eat_health), int(item.eat_stamina)], GOOD])
	if not item.meal.is_empty():
		lines.append(["%s, %d MIN" % [item.meal_text(), int(item.meal_seconds / 60.0)], TITLE])
	_box(lines, recipe)


## A small plate by the mouse, kept on the screen: lines of text, then what a recipe takes.
func _box(lines: Array, recipe: Recipe) -> void:
	var w := 40.0
	for line: Array in lines:
		w = maxf(w, _width(line[0]))
	var h := lines.size() * 10.0
	if recipe:
		w = maxf(w, recipe.ingredients.size() * 48.0)
		h += 22.0
	var r := Rect2(_mouse + Vector2(12, 8), Vector2(w + 16, h + 11))
	var view := get_viewport_rect().size
	r.position = (r.position + position).clamp(Vector2(4, 4), view - r.size - Vector2(4, 4)) - position
	r.position = r.position.round()
	draw_style_box(_plate, r)
	var y := r.position.y + 13.0
	for line: Array in lines:
		_text(line[0], Vector2(r.position.x + 8, y), line[1])
		y += 10.0
	if recipe:
		for i in recipe.ingredients.size():
			var have := _player.inventory.count_of(recipe.ingredients[i])
			var need := recipe.amount(i)
			var at := Vector2(r.position.x + 8 + i * 48, y - 5)
			draw_texture(recipe.ingredients[i].icon, at)
			var short := have < need
			_text("%s/%d" % [str(have) if have < 100 else "99", need], at + Vector2(18, 12),
				(BAD.lightened(0.4) if _refused_left > 0.0 else BAD) if short else GOOD)


func _wrap(text: String, width: float) -> PackedStringArray:
	var out := PackedStringArray()
	var line := ""
	for word in text.to_upper().split(" ", false):
		var longer := word if line == "" else line + " " + word
		if line != "" and _width(longer) > width:
			out.append(line)
			line = word
		else:
			line = longer
	if line != "":
		out.append(line)
	return out


func _width(t: String) -> float:
	return FONT.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x


func _text(t: String, at: Vector2, c: Color) -> void:
	draw_string(FONT, at.round() + Vector2(0, 1), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("0a0908"))
	draw_string(FONT, at.round(), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, c)
