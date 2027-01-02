class_name Armoury
extends Control
## The armoury (F4, `armoury`, or the button over the bag; docs/elements.md): every suit of armor in the game with its sword and shield, apart from his
## bag, to look at and put on freely. For now, for testing: the gear here never runs out and costs nothing; what belongs to a set (data/sets/ with
## an `order`) goes back here when he takes it off, anything else he had on goes to his bag. Left the sets with their elements, in the middle how the
## suit looks on him (click: he turns), right its eight weapons (one for each weapon class), the shield and the suit, what the element is good against and what the set gives. Doesn't pause. Groups: armoury, esc_closes.

const PLATE := Rect2(0, 13, 520, 276)
const ROWS := Vector2(147, 21)
const SHOWS := 12 ## of the sets at once (the wheel moves on)
const STAGE := Rect2(166, 25, 142, 150)
const SIDE := 318.0
const BIG := 4.0
const TURNS: Array[String] = ["south", "south_east", "east", "north_east", "north", "north_west", "west", "south_west"]
const TITLE := InventoryScreen.TITLE
const TEXT := InventoryScreen.TEXT
const DIM := InventoryScreen.DIM
const GOOD := InventoryScreen.GOOD

static var _best: Dictionary = {} ## element -> names (best_against)

var selected: int = 0
var kind: int = 0 ## the weapon class chosen, by its place in `arms`
var first: int = 0 ## the topmost set in the list
var said: String = ""
var _said_left: float = 0.0
var _turn: int = 0
var _time: float = 0.0
var _player: Player
var _mouse := Vector2(-1000, -1000)
var _rig: CharacterRig
var _plate := StyleBoxTexture.new()
var _tab := StyleBoxTexture.new()
var _slot: Texture2D
var _slot_lit: Texture2D
var _cape: Texture2D
var _sound: AudioStreamPlayer


func _ready() -> void:
	name = "Armoury"
	add_to_group(&"armoury")
	add_to_group(&"esc_closes")
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = TEXTURE_FILTER_NEAREST
	size = PLATE.end
	z_index = 5 # over the season buttons
	_plate.texture = load(InventoryScreen.ART + "station_panel.png")
	_plate.set_texture_margin_all(8.0)
	_tab.texture = load(InventoryScreen.ART + "station_tab.png")
	_tab.set_texture_margin_all(6.0)
	_tab.texture_margin_bottom = 0.0
	_slot = load(InventoryScreen.ART + "slot.png")
	_slot_lit = load(InventoryScreen.ART + "slot_selected.png")
	_sound = AudioStreamPlayer.new()
	_sound.bus = &"SFX"
	add_child(_sound)
	visibility_changed.connect(_open_or_shut)


## The sets shown, in order.
static func sets() -> Array[ArmorSet]:
	return ArmorSet.all().filter(func(s: ArmorSet) -> bool: return s.order > 0)


## The weapons of a set, one for each weapon class (the shield goes with the sword). Kept for the set shown.
static func arms(of: ArmorSet) -> Array[ItemData]:
	if _arms_of != of:
		_arms_of = of
		_arms = of.arms()
	return _arms


static var _arms_of: ArmorSet
static var _arms: Array[ItemData] = []


## The chosen weapon (the sword: with its shield), helm, plate, greaves of a set.
static func things(of: ArmorSet, k: int = 0) -> Array[ItemData]:
	var out: Array[ItemData] = [arms(of)[clampi(k, 0, arms(of).size() - 1)]]
	if k == 0:
		out.append_array(of.weapons.filter(func(w: ItemData) -> bool: return w.slot == ItemData.Slot.SECONDARY))
	return out + of.pieces


func current() -> ArmorSet:
	return sets()[selected]


func toggle() -> void:
	visible = not visible


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"armoury"):
		toggle()
		get_viewport().set_input_as_handled()


func _open_or_shut() -> void:
	_player = get_tree().get_first_node_in_group(&"player") as Player
	if _rig:
		_rig.queue_free()
		_rig = null
	if not visible or _player == null:
		return
	said = ""
	_turn = 0
	for n: Node in get_tree().get_nodes_in_group(&"inventory_screen"):
		(n as Control).visible = false
	var chest := _player.equipment.get_item(ItemData.Slot.CHEST) # opens on what he wears
	var hand := _player.equipment.get_item(ItemData.Slot.PRIMARY)
	for i in sets().size():
		if chest and sets()[i].pieces.has(chest):
			selected = i
	if hand and ArmorSet.holding(hand):
		kind = maxi(ArmorSet.holding(hand).arms().find(hand), 0)
	_in_view()
	_rig = CharacterRig.still(_player)
	add_child(_rig)
	_show()


func _show() -> void:
	if _rig == null or not _rig.is_node_ready():
		return
	for item in current().pieces:
		_rig.worn[item.slot] = item.suit
	_rig._choose()
	_rig.show_facing = TURNS[_turn]


func _process(delta: float) -> void:
	if not visible or _player == null:
		return
	_time += delta
	_said_left = maxf(_said_left - delta, 0.0)
	var view := get_viewport_rect().size
	position = Vector2((view.x - size.x) / 2.0, maxf((view.y - 60.0 - size.y) / 2.0, 2.0)).round()
	queue_redraw()


# ---------------------------------------------------------------- doing things

func is_worn(item: ItemData) -> bool:
	return _player.equipment.get_item(item.slot) == item


## Puts one thing on (or, worn already, back). False when what he wore finds no room in his bag.
func wear(item: ItemData, take_off: bool = true) -> bool:
	var gear := _player.equipment
	if is_worn(item):
		if take_off:
			gear.unequip(item.slot)
			_done("Back on its stand.")
		return true
	var old := gear.get_item(item.slot)
	if old and not _from_here(old) and _player.inventory.add(old) > 0:
		_done("Your bag is full.")
		return false
	gear.equip(item)
	_done("You put it on.")
	return true


func wear_all() -> void:
	for item in things(current(), kind):
		if not wear(item, false):
			return
	_done("You put it all on.")


func wears_all() -> bool:
	return things(current(), kind).all(is_worn)


func _from_here(item: ItemData) -> bool:
	var of := ArmorSet.holding(item)
	return of != null and of.order > 0


func _done(what: String) -> void:
	said = what
	_said_left = 2.0
	Sfx.again(_sound, Sfx.of(&"pluck"))


## The list moves so that the chosen one is seen.
func _in_view() -> void:
	first = clampi(first, maxi(selected - SHOWS + 1, 0), selected)
	first = clampi(first, 0, maxi(sets().size() - SHOWS, 0))


func _shown(i: int) -> bool:
	return i >= first and i < first + SHOWS


func _row(i: int) -> Rect2:
	return Rect2(Vector2(8, PLATE.position.y + 9 + (i - first) * ROWS.y), ROWS - Vector2(0, 1))


## The chosen weapon's line (0), the shield (1), helm, plate, greaves.
func _thing(i: int) -> Rect2:
	return Rect2(Vector2(SIDE, 48), Vector2(192, 21)) if i == 0 else Rect2(Vector2(SIDE, 44 + i * 26), Vector2(192, 25))


## Where a thing stands on the right.
static func _place(item: ItemData) -> int:
	return 0 if item.slot == ItemData.Slot.PRIMARY else 1 if item.slot == ItemData.Slot.SECONDARY else 2 if item.slot == ItemData.Slot.HEAD else 3 if item.slot == ItemData.Slot.CHEST else 4


func _arm(i: int) -> Rect2:
	return Rect2(Vector2(SIDE + i * 24, 22), Vector2(24, 24))


func _button() -> Rect2:
	return Rect2(STAGE.position + Vector2(21, STAGE.size.y + 88), Vector2(100, 17))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouse:
		_mouse = (event as InputEventMouse).position
	var mb := event as InputEventMouseButton
	if mb == null:
		return
	accept_event()
	if not mb.pressed or _player == null:
		return
	if mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		choose(clampi(selected + (1 if mb.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1), 0, sets().size() - 1))
		return
	if mb.button_index != MOUSE_BUTTON_LEFT and mb.button_index != MOUSE_BUTTON_RIGHT:
		return
	for i in sets().size():
		if _shown(i) and _row(i).has_point(mb.position):
			choose(i)
			if mb.double_click:
				wear_all()
			return
	if STAGE.has_point(mb.position):
		_turn = posmod(_turn + (1 if mb.button_index == MOUSE_BUTTON_LEFT else -1), TURNS.size())
		_show()
	elif _button().has_point(mb.position):
		wear_all()
	for i in arms(current()).size():
		if _arm(i).has_point(mb.position):
			kind = i
			wear(arms(current())[i])
			return
	for item in things(current(), kind):
		if _thing(_place(item)).has_point(mb.position):
			wear(item)


func choose(i: int) -> void:
	if i != selected:
		selected = i
		_in_view()
		_show()


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT:
		_mouse = Vector2(-1000, -1000)


# ---------------------------------------------------------------- drawing

func _draw() -> void:
	if _player == null:
		return
	draw_style_box(_plate, PLATE)
	draw_style_box(_tab, Rect2(6, 0, _width("Armoury") + 18.0, 17))
	_text("Armoury", Vector2(15, 11), TITLE)
	draw_rect(Rect2(160, 24, 1, 255), Color("3a2c1a"))
	_draw_list()
	_draw_figure()
	_draw_things()


func _draw_list() -> void:
	var many := sets().size()
	if many > SHOWS: # how far down the list he is
		var whole := ROWS.y * SHOWS
		draw_rect(Rect2(156, PLATE.position.y + 9, 2, whole), Color("0a0908"))
		draw_rect(Rect2(156, PLATE.position.y + 9 + whole * first / many, 2, whole * SHOWS / many), Color("8a6a38"))
	for i in many:
		if not _shown(i):
			continue
		var s := sets()[i]
		var r := _row(i)
		if i == selected:
			draw_rect(r, Color("4a3a24"))
			draw_rect(Rect2(r.position, Vector2(2, r.size.y)), TITLE)
		elif r.has_point(_mouse):
			draw_rect(r, Color("33291c"))
		var helm := s.pieces[0].icon
		draw_texture(helm, (r.position + Vector2(13, 10) - helm.get_size() / 2.0).floor())
		_text(s.display_name, r.position + Vector2(25, 13), TITLE if i == selected else TEXT)
		var icon := Elements.icon(s.element)
		if icon:
			draw_texture(icon, r.position + Vector2(r.size.x - 15, 4))
		var on := (s.pieces + s.weapons).filter(is_worn).size() + int(_holds_more(s))
		for k in on: # a brass stud for each thing of it he wears
			draw_rect(Rect2(r.position + Vector2(25 + k * 4, 16), Vector2(2, 2)), GOOD)


## Does he hold one of its later weapons?
func _holds_more(s: ArmorSet) -> bool:
	var hand := _player.equipment.get_item(ItemData.Slot.PRIMARY)
	return hand != null and s.more_weapons.has(String(hand.id))


func _draw_figure() -> void:
	var s := current()
	draw_rect(STAGE, Color("0a0908"))
	draw_rect(STAGE.grow(-1), Color("1f1910"))
	draw_rect(Rect2(STAGE.position + Vector2(1, STAGE.size.y - 37), Vector2(STAGE.size.x - 2, 36)), Color("2c2416"))
	var feet := Vector2(STAGE.get_center().x, STAGE.end.y - 22.0).round()
	draw_rect(Rect2(feet + Vector2(-34, -4), Vector2(68, 8)), Color(0, 0, 0, 0.35))
	if _rig and _rig.is_node_ready():
		var away := TURNS[_turn].begins_with("north")
		var pictures := _rig.pictures()
		if not away:
			_draw_back(feet)
		draw_texture_rect(pictures[0], Rect2(feet - CharacterRig.ORIGIN * BIG, Vector2.ONE * CharacterRig.FRAME * BIG), false)
		if away:
			_draw_back(feet)
		draw_texture_rect(pictures[1], Rect2(feet - CharacterRig.ORIGIN * BIG, Vector2.ONE * CharacterRig.FRAME * BIG), false)
	if STAGE.has_point(_mouse):
		_text("Click to turn", STAGE.position + Vector2(5, 11), DIM)
	var x := STAGE.position.x
	var y := STAGE.end.y + 14.0
	var icon := Elements.icon(s.element)
	if icon:
		draw_texture_rect(icon, Rect2(Vector2(x, y - 11), icon.get_size() * 2.0), false)
		_text("Element: " + Elements.title(s.element), Vector2(x + 28, y), Elements.color(s.element))
		var line := 0
		for l in _wrap(Elements.about(s.element), STAGE.size.x - 28):
			_text(l, Vector2(x + 28, y + 11 + line * 10), TEXT)
			line += 1
	else:
		_text("No element: plain steel.", Vector2(x, y), DIM)
	y += 47.0
	var row := 0
	for l in _wrap(s.about, STAGE.size.x):
		_text(l, Vector2(x, y + row * 10), DIM)
		row += 1
	var b := _button()
	var all := wears_all()
	draw_rect(b, Color("0a0908"))
	draw_rect(b.grow(-1), Color("8a6a38") if not b.has_point(_mouse) or all else TITLE)
	draw_rect(b.grow(-2), Color("2b241b") if all or not b.has_point(_mouse) else Color("4a3a24"))
	var label := "You wear it all" if all else "Wear it all"
	if _said_left > 0.0:
		label = said
	_text(label, Vector2(b.get_center().x - _width(label) / 2.0, b.position.y + 12), DIM if all else TITLE)


## The cape and the like (RigCape), standing still.
func _draw_back(feet: Vector2) -> void:
	var cape: Dictionary = _rig._book(_rig.worn[ItemData.Slot.CHEST]).get("cape", {})
	if cape.is_empty():
		return
	var cell := Vector2(cape["cell"][0], cape["cell"][1])
	var flip := TURNS[_turn].ends_with("west")
	var at := Vector2(cape["at"][0], cape["at"][1])
	draw_set_transform(feet + Vector2(-0.5, -13.4) * BIG, 0.0, Vector2(-BIG if flip else BIG, BIG))
	_cape = load(cape["picture"])
	draw_texture_rect_region(_cape, Rect2(-at, cell), Rect2(Vector2(cell.x * int(RigCape.SIDES[TURNS[_turn]]), 0), cell))
	draw_set_transform(Vector2.ZERO)


func _draw_things() -> void:
	var s := current()
	for i in arms(s).size(): # the eight weapons
		var w := arms(s)[i]
		var box := _arm(i)
		if i == kind or box.has_point(_mouse):
			draw_rect(box.grow(0.5), TITLE if i == kind else Color("8a6a38"))
		draw_texture(_slot_lit if is_worn(w) else _slot, box.position)
		draw_texture(w.icon, (box.position + (Vector2(24, 24) - w.icon.get_size()) / 2.0).floor())
	for item in things(s, kind):
		var i := _place(item)
		var r := _thing(i)
		var on := is_worn(item)
		if r.has_point(_mouse):
			draw_rect(r, Color("33291c"))
		var x := 2.0 if i == 0 else 29.0 # (its picture is in the row above)
		if i > 0:
			draw_texture(_slot_lit if on else _slot, r.position)
			draw_texture(item.icon, (r.position + (Vector2(24, 24) - item.icon.get_size()) / 2.0).floor())
		_text(item.display_name if i > 0 else "%s (%s)" % [item.display_name, item.weapon_class.display_name], r.position + Vector2(x, 9 + signi(i)), TITLE if on else TEXT)
		var stats: PackedStringArray = item.damage_lines() if i == 0 else PackedStringArray()
		for k: StringName in ItemData.STATS:
			if item.stat(k) != 0:
				stats.append("%+d %s" % [item.stat(k), k])
		if _width("  ".join(stats)) > r.size.x - x: # too much for the line: in short
			for q in stats.size():
				stats[q] = stats[q].left(6)
		_text("  ".join(stats), r.position + Vector2(x, 19 + signi(i)), GOOD if on else DIM)
		if on:
			_text("On", Vector2(r.end.x - _width("On") - 2, r.position.y + 10), GOOD)
	if kind > 0: # no shield: what the weapon is good for
		var row := 0
		for l in _wrap(arms(s)[kind].weapon_class.identity, 188.0).slice(0, 2):
			_text(l, Vector2(SIDE + 2, 80 + row * 10), DIM)
			row += 1
	var y := 185.0
	var worn := int(_player.equipment.set_counts().get(s.id, 0))
	if not s.bonus_text.is_empty():
		_text("Helm, plate and greaves together", Vector2(SIDE, y), TITLE)
		y += 12.0
		var tiers := s.bonus_text.keys()
		tiers.sort()
		for tier: int in tiers:
			_text("%d:" % tier, Vector2(SIDE, y), GOOD if worn >= tier else DIM)
			for l in _wrap(String(s.bonus_text[tier]), 176.0):
				_text(l, Vector2(SIDE + 14, y), GOOD if worn >= tier else DIM)
				y += 10.0
			y += 2.0
	if s.element == &"":
		return
	y += 4.0
	_text("Who it hurts most", Vector2(SIDE, y), TITLE)
	y += 12.0
	var who := best_against(s.element)
	var lines := _wrap(", ".join(who) if not who.is_empty() else "Everyone about the same.", 190.0)
	for i in mini(lines.size(), 4):
		_text(lines[i].trim_suffix(",") if i == 3 else lines[i], Vector2(SIDE, y), TEXT)
		y += 10.0


## The monsters an element hurts most, worst off first.
static func best_against(element: StringName) -> PackedStringArray:
	if _best.has(element):
		return _best[element]
	var all: Array[MonsterData] = []
	for folder: String in ["", "dead/", "goblins/", "mire/", "nature/", "orcs/", "spiders/", "wild/"]:
		for file in ResourceLoader.list_directory("res://data/monsters/" + folder):
			if not file.ends_with(".tres"):
				continue
			var m := load("res://data/monsters/" + folder + file) as MonsterData
			if m and not m.gone and float(m.multipliers.get(element, 1.0)) > 1.05:
				all.append(m)
	all.sort_custom(func(a: MonsterData, b: MonsterData) -> bool: return float(a.multipliers[element]) > float(b.multipliers[element]))
	var out: PackedStringArray = []
	for m in all:
		if out.size() >= 8 and float(m.multipliers[element]) < 1.45: # (the rest are hurt only a little more)
			break
		if not out.has(m.display_name):
			out.append(m.display_name)
	_best[element] = out
	return out


func _wrap(text: String, width: float) -> PackedStringArray:
	var out := PackedStringArray()
	var line := ""
	for word in text.split(" ", false):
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
	return StationPanel.FONT.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x


func _text(t: String, at: Vector2, c: Color) -> void:
	draw_string(StationPanel.FONT, at.round() + Vector2(0, 1), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("0a0908"))
	draw_string(StationPanel.FONT, at.round(), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, c)
