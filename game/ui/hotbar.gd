class_name Hotbar
extends Control
## The action bar at the bottom: an iron plate between two orbs, health (left, held by the skull of a horned beast) and mana (right, under a stone
## knight), and under the plate the long thin gauge of his stamina (in the saddle the animal's): green, ember red while he is winded. Its ten slots hold two things:
## - normally the first 10 inventory slots (keys 1-0, with counts). The selected one glows, its item's name shows for a moment; left-click selects,
##   right-click equips; a slot can be dragged (to the bag, to the bonfire's panel). A water carrier shows how full it is as a blue bar.
## - in combat stance his weapon's skills (WeaponClass.skills, Player.use_skill): four attacks, two to move, two that strengthen him, side by side in the first eight slots; their keys are KeyMap's (1 to 8, or what he chose); painted for the element in his sword; a
##   shadow and a number while one rests; hover for what it does. Slots without a skill are behind iron bars.
## Going from one to the other the slots turn over, one after the other, and the skull's eyes begin to glow.
## Art: assets/art/ui/hud/frame/ (tools/make_action_bar_art.py), FINE px for one of the screen's, drawn smoothly; items keep their own pixels (_items).

const SLOTS := 10
const SLOT := 24
const GAP := 2
const FRAME := Vector2(385, 101) ## the picture, in units
const FIRST := Vector2(66, 60) ## the first slot in it
const PLATE := Rect2(64, 54, 263, 36)
const RADIUS := 19.6 ## of an orb
const CENTRES := {"health": Vector2(35.1, 70.6), "mana": Vector2(356.2, 70.6)}
const GAUGE := Rect2(77.5, 91.0, 236, 9) ## the stamina gauge
const HOLLOW := Rect2(89.5, 92.9, 212, 5.2) ## what is filled of it
const EYES: Array[Vector2] = [Vector2(27.2, 37.6), Vector2(42.8, 37.6)]
const SKILL_SLOTS: Array[int] = [0, 1, 2, 3, 4, 5, 6, 7] ## the slot of each of the eight skills: the first eight, side by side
const NAME_SECONDS := 2.0
const TURN := 0.24 ## s one slot takes to turn over
const LATE := 0.035 ## s each begins after the one before
const NUMBER := Color("b9965a")
const COUNT := Color("ecd08f")
const TEXT := Color("e8dcc0")
const DIM := Color("a89a80")
const WATER := Color("6f9cc8")
const WATER_BG := Color(0.05, 0.05, 0.08, 0.9)
const ART := "res://assets/art/ui/hud/frame/"
const HAND := preload("res://assets/fonts/grenze_gotisch.woff2")
const SKILLS := preload("res://assets/art/ui/hud/frame/skills.png")
const SKILL_ROWS: Array[StringName] = [&"", &"fire", &"frost", &"lightning", &"earth", &"holy", &"dark", &"blood", &"nature", &"wind", &"bone", &"poison", &"water"]
const SKILL_COLUMNS: Array[String] = ["HHL", "HHH", "HLH", "HLL"]
const SKILLS_2 := preload("res://assets/art/ui/hud/frame/skills_2.png") ## the skills 5 to 10
const COLUMNS_2: Array[String] = ["charge", "pin", "bulwark", "execution", "guard", "rally"]
const SKILLS_3 := preload("res://assets/art/ui/hud/frame/skills_3.png") ## Phantom Step
const COLUMNS_3: Array[String] = ["step"]
## The skills of the later weapon classes, each class a sheet of its own (skills_<class>.png, tools/make_skill_pictures.py), loaded when it is first shown.
const COLUMNS_LATER := {
	"greatsword": ["titans_cleave", "earthsplitter", "rising_judgment", "colossus_breaker", "titans_advance", "recoil_step", "unyielding_stance", "focused_might"],
	"bow": ["piercing_arrow", "splinter_volley", "pinning_shot", "deadeye", "vaulting_retreat", "windstep", "hunters_focus", "trailwise"],
	"staff": ["arcane_lance", "runic_eruption", "binding_sigil", "astral_descent", "rift_step", "arcane_drift", "arcane_ward", "spellweavers_focus"],
	"gauntlet": ["hammer_fist", "rising_knuckle", "cyclone_fists", "hundred_fists", "rush_step", "slip_step", "iron_body", "fighting_rhythm"],
	"daggers": ["seven_ravens", "between_heartbeats", "razor_wheel", "last_breath", "shadow_left", "at_your_back", "night_jar", "three_of_me", "ravens_home", "trade_places"],
	"spear": ["piercing_thrust", "reaping_sweep", "impaling_line", "punishing_pike", "lancers_advance", "measured_retreat", "brace_position", "reach_discipline"],
	"battleaxe": ["hooking_hew", "rend", "reapers_arc", "headsmans_fall", "warstride", "reavers_pivot", "berserkers_resolve", "battle_temper"],
}
static var _sheets: Dictionary = {} ## class -> its sheet

var _player: Player
var _name_time: float = 0.0
var _hover_orb: String = ""
var _breath: float = 1.0 ## how full the gauge looks
var _hover: int = -1
var _time: float = 0.0
var _tex := {}
var _orbs := {}
var _stir := {"health": 0.0, "mana": 0.0}
var _last := {"health": -1.0, "mana": -1.0}
var _items := Control.new() # what is drawn in the world's px, over the plate
var _glow := Node2D.new() # light: the eyes, the slots' edges as they turn
var _swap: float = 0.0 # s into turning over: 0 items, whole() skills
var _ready_flash: Array[float] = []
var _was_resting: Array[bool] = []
var _refused: float = 0.0
var _refused_slot: int = -1
var _short: bool = false ## it was mana that lacked
var _bag: Control


func _ready() -> void:
	for n in ["frame", "slot", "slot_selected", "slot_skill", "slot_sealed", "blood", "mana", "glass", "stamina", "stamina_full", "stamina_spent"]:
		_tex[n] = load(ART + n + ".png")
	custom_minimum_size = FRAME
	size = FRAME
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter = Control.MOUSE_FILTER_STOP
	for which: String in CENTRES:
		var orb := ColorRect.new()
		var look := ShaderMaterial.new()
		look.shader = preload("res://game/ui/orb_liquid.gdshader")
		look.set_shader_parameter(&"liquid", _tex["blood" if which == "health" else "mana"])
		look.set_shader_parameter(&"glass", _tex["glass"])
		look.set_shader_parameter(&"foam", Color("ff9a78") if which == "health" else Color("a6d4ff"))
		look.set_shader_parameter(&"body", Color("8a1714") if which == "health" else Color("17397e"))
		orb.material = look
		orb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		orb.show_behind_parent = true
		orb.size = Vector2.ONE * (RADIUS + 0.6) * 2.0
		orb.position = (CENTRES[which] as Vector2) - orb.size / 2.0
		add_child(orb)
		_orbs[which] = look
	_items.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_items.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_items.set_anchors_preset(Control.PRESET_FULL_RECT)
	_items.draw.connect(_draw_items)
	add_child(_items)
	var light := CanvasItemMaterial.new()
	light.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = light
	_glow.draw.connect(_draw_glow)
	add_child(_glow)
	_ready_flash.resize(SLOTS)
	_ready_flash.fill(0.0)
	_was_resting.resize(SLOTS)
	_was_resting.fill(false)
	add_to_group(&"hotbar")
	_bind.call_deferred()


func _bind() -> void:
	_player = get_tree().get_first_node_in_group(&"player") as Player
	if _player == null:
		return
	_player.inventory.selected_changed.connect(func(_i: int) -> void: _name_time = NAME_SECONDS)
	_player.skill_refused.connect(func(i: int) -> void:
		_refused_slot = slot_of(i)
		_short = _player.skill_rest(i).x <= 0.0 and _player.mana < _player.skill_mana(i)
		_refused = 0.25)
	if shows_skills():
		_swap = whole()


## Do the slots hold his skills now? (On guard with a weapon that has some, and the bag shut: with it open he sorts his things.)
func shows_skills() -> bool:
	if _bag == null:
		_bag = get_tree().get_first_node_in_group(&"inventory_screen") as Control
	return _player != null and _player.combat_stance and not _player.skills().is_empty() and not (_bag and _bag.is_visible_in_tree())


## The skill in slot `slot` (-1: none), and the slot of a skill.
static func skill_in(slot: int) -> int:
	return SKILL_SLOTS.find(slot)


static func slot_of(skill: int) -> int:
	return SKILL_SLOTS[skill] if skill >= 0 and skill < SKILL_SLOTS.size() else -1


## s till the last slot has turned.
func whole() -> float:
	return TURN + LATE * (SLOTS - 1)


## How far slot `i` has turned over: 0 its item, 1 its skill.
func turned(i: int) -> float:
	return clampf((_swap - LATE * i) / TURN, 0.0, 1.0)


func _process(delta: float) -> void:
	_time += delta
	_name_time = maxf(_name_time - delta, 0.0)
	_refused = maxf(_refused - delta, 0.0)
	if _player == null:
		return
	var breath := stamina_of(_player)
	_breath = lerpf(_breath, clampf(breath.x / maxf(breath.y, 1.0), 0.0, 1.0), 1.0 - exp(-delta * 14.0))
	_swap = move_toward(_swap, whole() if shows_skills() else 0.0, delta)
	var n := _player.skills().size()
	for i in SLOTS:
		_ready_flash[i] = maxf(_ready_flash[i] - delta, 0.0)
		var k := skill_in(i)
		var resting := k >= 0 and k < n and _player.skill_rest(k).x > 0.0
		if _was_resting[i] and not resting:
			_ready_flash[i] = 0.4
		_was_resting[i] = resting
	for which: String in CENTRES:
		var has := Vector2(_player.health, _player.max_health) if which == "health" else Vector2(_player.mana, _player.max_mana)
		var share := clampf(has.x / maxf(has.y, 1.0), 0.0, 1.0)
		if _last[which] >= 0.0 and absf(share - float(_last[which])) > 0.03:
			_stir[which] = 1.0
		_last[which] = share
		_stir[which] = move_toward(float(_stir[which]), 0.0, delta * 0.8)
		var look := _orbs[which] as ShaderMaterial
		look.set_shader_parameter(&"fill", share)
		look.set_shader_parameter(&"clock", _time + (0.0 if which == "health" else 40.0))
		look.set_shader_parameter(&"stir", _stir[which])
		look.set_shader_parameter(&"pulse", (0.5 + 0.5 * sin(_time * 5.0)) if which == "health" and share < 0.25 else _refused / 0.25 if which == "mana" and _short else 0.0)
	_beat -= delta
	if _beat <= 0.0 or _refused > 0.0 or (_swap > 0.0 and _swap < whole()): # 30 times a second is enough for numbers and shadows
		_beat = maxf(_beat + 1.0 / 30.0, 0.0)
		queue_redraw()
		_items.queue_redraw()
		_glow.queue_redraw()


var _beat: float = 0.0 ## s till it is drawn again


## Stamina and the most of it: his own, or in the saddle the animal's.
static func stamina_of(who: Player) -> Vector2:
	return Vector2(who.mount.stamina, who.mount.data.max_stamina) if who.mount else Vector2(who.stamina, who.max_stamina)


func is_spent() -> bool:
	return _player != null and (_player.mount.spent if _player.mount else _player.is_winded())


func gauge_rect() -> Rect2:
	return Rect2(GAUGE.position + Vector2(0, size.y - FRAME.y), GAUGE.size)


func bar_rect() -> Rect2:
	return Rect2(PLATE.position + Vector2(0, size.y - FRAME.y), PLATE.size)


func slot_rect(i: int) -> Rect2:
	return Rect2(FIRST + Vector2(i * (SLOT + GAP), size.y - FRAME.y), Vector2(SLOT, SLOT))


func orb_rect(which: String) -> Rect2:
	return Rect2((CENTRES[which] as Vector2) + Vector2(0, size.y - FRAME.y) - Vector2.ONE * 28.0, Vector2.ONE * 56.0)


func slot_at(pos: Vector2) -> int:
	for i in SLOTS:
		if slot_rect(i).has_point(pos):
			return i
	return -1


## Only the plate and the orbs take the mouse: past the horns he clicks on the world.
func _has_point(point: Vector2) -> bool:
	return bar_rect().has_point(point) or gauge_rect().has_point(point) or CENTRES.keys().any(func(which: String) -> bool:
		return point.distance_to(orb_rect(which).get_center()) < 28.0)


func _gui_input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion:
		_hover_orb = ""
		for which: String in CENTRES:
			if orb_rect(which).get_center().distance_to(motion.position) < 28.0:
				_hover_orb = which
		if _hover_orb == "" and gauge_rect().has_point(motion.position) and not bar_rect().has_point(motion.position):
			_hover_orb = "stamina"
		_hover = slot_at(motion.position)
		return
	var mb := event as InputEventMouseButton
	if mb == null or not mb.pressed or _player == null:
		return
	if mb.is_action(&"hotbar_next") or mb.is_action(&"hotbar_prev"): # the wheel over the bar picks a slot
		if not shows_skills():
			_player.inventory.select_next(1 if mb.is_action(&"hotbar_next") else -1)
		accept_event()
		return
	var i := slot_at(mb.position)
	if i < 0:
		return
	if shows_skills():
		if mb.button_index == MOUSE_BUTTON_LEFT: # (the mouse is down here: he strikes the way he faces)
			if skill_in(i) >= 0:
				_player.use_skill(skill_in(i), _player.global_position + Player.facing_vector(_player.facing) * 60.0)
			accept_event()
	elif mb.button_index == MOUSE_BUTTON_LEFT:
		_player.inventory.select(i)
		accept_event()
	elif mb.button_index == MOUSE_BUTTON_RIGHT:
		_player.equip_from_inventory(i)
		accept_event()


## Dragging a slot (to the bonfire's panel, FirePanel): the data names the inventory slot.
func _get_drag_data(at: Vector2) -> Variant:
	var i := slot_at(at)
	if i < 0 or _player == null or shows_skills():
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
	return slot_at(at) >= 0 and not shows_skills() and InventoryScreen.can_put(_player, data, slot_at(at))


func _drop_data(at: Vector2, data: Variant) -> void:
	InventoryScreen.put(_player, data, slot_at(at))


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT:
		_hover_orb = ""
		_hover = -1


# ------------------------------------------------------------------ drawing

## Slot `i` as it stands while it turns: how wide it looks, and whether its skill side shows.
func _side(i: int) -> Array:
	var t := turned(i)
	return [maxf(absf(cos(smoothstep(0.0, 1.0, t) * PI)), 0.04), t > 0.5]


## Draws on `on` from now on about the middle of slot `i`, as wide as it looks while it turns.
func _turn(on: CanvasItem, i: int) -> void:
	var r := slot_rect(i)
	var nudge := Vector2(sin(_refused * 60.0) * 1.5 * (_refused / 0.25), 0) if i == _refused_slot else Vector2.ZERO
	on.draw_set_transform(r.get_center() + nudge, 0.0, Vector2(_side(i)[0], 1.0))


func _draw() -> void:
	if _player == null:
		return
	var up := Vector2(0, size.y - FRAME.y)
	draw_texture_rect(_tex["frame"], Rect2(up, FRAME), false)
	_draw_gauge(up)
	var skills := _player.skills()
	var half := Vector2(SLOT, SLOT) / 2.0
	for i in SLOTS:
		_turn(self, i)
		if not _side(i)[1]:
			draw_texture_rect(_tex["slot_selected" if i == _player.inventory.selected else "slot"], Rect2(-half, half * 2.0), false)
			continue
		var box := Rect2(-half - Vector2.ONE, half * 2.0 + Vector2(2, 2))
		var k := skill_in(i)
		if k < 0 or k >= skills.size() or skills[k] == null:
			draw_texture_rect(_tex["slot_sealed"], box, false, Color(0.72, 0.7, 0.68))
			continue
		var pressed := _player.current_attack() == skills[k]
		draw_texture_rect(_tex["slot_skill"], box, false, Color(1.25, 1.15, 1.0) if pressed or i == _hover else Color.WHITE)
		var face := Rect2(-10.2, -10.2, 20.4, 20.4)
		var can := _player.can_use_skill(k)
		var rest := _player.skill_rest(k)
		var shade := Color(1.18, 1.18, 1.18) if can or rest.x > 0.0 else Color(0.4, 0.45, 0.68) if _player.mana < _player.skill_mana(k) else Color(0.5, 0.38, 0.36)
		var art := skills[k].finisher_sequence if _player.chain_left(k) > 0.0 else String(_player.weapon_class().skills[k])
		draw_texture_rect_region(sheet_of(art), face.grow(-0.6) if pressed else face, picture_of(art, Elements.of_item(_player.equipment.get_item(ItemData.Slot.PRIMARY))), shade)
		if _player.chain_left(k) > 0.0: # it goes on: a light runs round it till it is too late
			var left := clampf(_player.chain_left(k) / maxf(_player.chain_long(k), 0.1), 0.0, 1.0)
			var glow := Color(1.0, 0.86, 0.5, 0.75 + 0.25 * sin(_time * 9.0))
			for e in int(40 * left):
				var u := e / 10.0
				var side := int(u)
				var f := (u - side) * 20.4 - 10.2
				draw_rect(Rect2([Vector2(f, -10.7), Vector2(9.7, f), Vector2(-f - 2.0, 9.7), Vector2(-10.7, -f - 2.0)][side], Vector2(2.1, 1.0) if side % 2 == 0 else Vector2(1.0, 2.1)), glow)
		if rest.x > 0.0:
			_shadow(face, rest.x / maxf(rest.y, 0.01))
	draw_set_transform(Vector2.ZERO)


## The stamina gauge: its iron, the filling in the hollow, and a glint where the filling ends.
func _draw_gauge(up: Vector2) -> void:
	draw_texture_rect(_tex["stamina"], Rect2(GAUGE.position + up, GAUGE.size), false)
	var spent := is_spent()
	if _breath > 0.004:
		var full := _tex["stamina_spent" if spent else "stamina_full"] as Texture2D
		var wide := HOLLOW.size.x * _breath
		var shade := Color.WHITE
		if spent:
			shade = Color.WHITE * (1.1 + 0.3 * sin(_time * 8.0))
		elif _breath < 0.3: # little left
			shade = Color(1.5, 0.95, 0.5)
		shade.a = 1.0
		draw_texture_rect_region(full, Rect2(HOLLOW.position + up, Vector2(wide, HOLLOW.size.y)), Rect2(0, 0, full.get_width() * _breath, full.get_height()), shade)
		if _breath < 0.995:
			draw_rect(Rect2(HOLLOW.position + up + Vector2(wide - 0.8, 0.2), Vector2(0.9, HOLLOW.size.y - 0.4)), Color("ffb070") if spent else Color("dcf59a"))


## Where the picture of skill `i` is, for the element in his sword.
func skill_region(i: int) -> Rect2:
	return picture_of(_player.weapon_class().skills[i], Elements.of_item(_player.equipment.get_item(ItemData.Slot.PRIMARY)))


## The sheet that picture is on.
static func sheet_of(sequence: String) -> Texture2D:
	var later := _class_of(sequence)
	if later != "":
		if not _sheets.has(later):
			_sheets[later] = load(ART + "skills_%s.png" % later)
		return _sheets[later]
	return SKILLS_3 if sequence in COLUMNS_3 else SKILLS_2 if sequence in COLUMNS_2 else SKILLS


## The same by the skill's name (HHL, rend ...) and an element.
static func picture_of(sequence: String, element: StringName) -> Rect2:
	var later := _class_of(sequence)
	var column: int = COLUMNS_LATER[later].find(sequence) if later != "" else maxi(maxi(SKILL_COLUMNS.find(sequence), COLUMNS_2.find(sequence)), 0)
	var row := maxi(SKILL_ROWS.find(element), 0)
	return Rect2(column * 80 + 1, row * 80 + 1, 78, 78)


static func _class_of(sequence: String) -> String:
	for c: String in COLUMNS_LATER:
		if sequence in COLUMNS_LATER[c]:
			return c
	return ""


var SHADE := PackedColorArray([Color(0.02, 0.015, 0.015, 0.74)])
var NO_UV := PackedVector2Array()


## The part of a skill that still rests, going round with the clock.
func _shadow(r: Rect2, left: float) -> void:
	var from := -PI / 2.0 + TAU * (1.0 - clampf(left, 0.0, 1.0))
	var points := PackedVector2Array([Vector2.ZERO])
	var steps := maxi(ceili(left * 28.0), 1)
	var half := r.size.x / 2.0
	for k in steps + 1:
		var way := Vector2.from_angle(lerpf(from, PI * 1.5, float(k) / steps))
		points.append(way * half / maxf(absf(way.x), absf(way.y)))
	if left > 0.02:
		for k in range(1, points.size() - 1): # (piece by piece: as one shape it couldn't be cut into triangles once it went right round)
			draw_primitive(PackedVector2Array([Vector2.ZERO, points[k], points[k + 1]]), SHADE, NO_UV)
		draw_line(Vector2.ZERO, points[1], Color(0.95, 0.75, 0.45, 0.7), 0.5, true)


func _draw_items() -> void:
	if _player == null:
		return
	var inv := _player.inventory
	var skills := _player.skills()
	var at := Vector2(-SLOT, -SLOT) / 2.0
	for i in SLOTS:
		_turn(_items, i)
		var chosen := i == inv.selected
		if not _side(i)[1]:
			draw_stack(_items, Rect2(at, Vector2(SLOT, SLOT)), inv.get_stack(i), get_theme_font(&"font", &"Label"))
			_word(_items, at + Vector2(3, 9), str((i + 1) % 10), 9, COUNT if chosen else NUMBER)
		elif skill_in(i) >= 0 and skill_in(i) < skills.size() and skills[skill_in(i)]:
			var k := skill_in(i)
			var rest := _player.skill_rest(k).x
			if rest > 0.0:
				var words := str(ceili(rest)) if rest >= 1.0 else "%.1f" % rest
				_word(_items, Vector2(-HAND.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x / 2.0, 5), words, 14, Color("f3e3c0"))
			var key := KeyMap.label(StringName("skill_%d" % (k + 1)))
			var big := 9 if key.length() < 3 else 7
			while big > 5 and HAND.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x > SLOT + 1.0:
				big -= 1
			_word(_items, at + Vector2(1.5, 7.5) if big == 9 else at + Vector2(0.5, 6.0), key, big, COUNT)
	_items.draw_set_transform(Vector2.ZERO)
	_draw_words()


## The light: the skull's eyes while he is on guard, the edge of a slot as it turns, a skill that is ready again, the one being struck.
func _draw_glow() -> void:
	if _player == null:
		return
	var up := Vector2(0, size.y - FRAME.y)
	var color := _color()
	var soft := LivingArmor._softness()
	var on := clampf(_swap / whole(), 0.0, 1.0)
	if on > 0.0:
		var breath := 0.75 + 0.25 * sin(_time * 1.8)
		for eye in EYES:
			_glow.draw_texture_rect(soft, Rect2(eye + up - Vector2(5, 4.4), Vector2(10, 8.8)), false, Color(color, 0.75 * on * breath))
			_glow.draw_texture_rect(soft, Rect2(eye + up - Vector2(1.8, 1.7), Vector2(3.6, 3.4)), false, Color(color.lightened(0.5), 0.9 * on))
	for i in SLOTS:
		var r := slot_rect(i)
		var t := turned(i)
		var turning := sin(t * PI)
		if turning > 0.01:
			_glow.draw_texture_rect(soft, r.grow(7.0), false, Color(color, 0.32 * turning))
		var k := skill_in(i)
		if t >= 1.0 and k >= 0 and k < _player.skills().size():
			if _ready_flash[i] > 0.0:
				_glow.draw_texture_rect(soft, r.grow(6.0), false, Color(color.lightened(0.3), _ready_flash[i] / 0.4 * 0.7))
			if _player.current_attack() == _player.skills()[k]:
				_glow.draw_texture_rect(soft, r.grow(8.0), false, Color(color, 0.2))


func _color() -> Color:
	var element := Elements.of_item(_player.equipment.get_item(ItemData.Slot.PRIMARY))
	return Color("ff6a2c") if element == &"" else Elements.color(element)


## Over the plate: the hovered orb's value, what the hovered skill does, or the newly chosen item's name.
func _draw_words() -> void:
	var top := bar_rect().position.y - 3.0
	if _hover_orb == "stamina":
		var left := stamina_of(_player)
		_middle(Vector2(gauge_rect().get_center().x, top), "Stamina  %d / %d" % [ceili(left.x), roundi(left.y)], 12, TEXT)
		return
	if _hover_orb != "":
		var has := Vector2(_player.health, _player.max_health) if _hover_orb == "health" else Vector2(_player.mana, _player.max_mana)
		_middle(Vector2(orb_rect(_hover_orb).get_center().x, orb_rect(_hover_orb).get_center().y + 4), "%d / %d" % [ceili(has.x), roundi(has.y)], 11, TEXT)
		return
	if shows_skills():
		if skill_in(_hover) >= 0:
			_skill_words(skill_in(_hover), top)
		return
	var item := _player.inventory.selected_item()
	if item and _name_time > 0.0:
		var words := item.display_name
		if item.water_capacity > 0:
			words += " %d/%d" % [_player.inventory.get_stack(_player.inventory.selected).water, item.water_capacity]
		_middle(Vector2(slot_rect(_player.inventory.selected).get_center().x, top), words, 12, Color(TEXT, clampf(_name_time / 0.5, 0.0, 1.0)))


func _skill_words(i: int, bottom: float) -> void:
	var skills := _player.skills()
	if i >= skills.size() or skills[i] == null:
		_middle(Vector2(slot_rect(slot_of(i)).get_center().x, bottom), "Not learned yet", 11, DIM)
		return
	var w := 176.0
	var words := HAND.get_multiline_string_size(skills[i].description, HORIZONTAL_ALIGNMENT_LEFT, w - 14, 10)
	var cost := "%d mana, rests %d seconds" % [roundi(_player.skill_mana(i)), roundi(_player.skill_rest(i).y)] if _player.chain_left(i) <= 0.0 else "Press it again"
	var wide_cost := HAND.get_string_size(cost, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x
	var below := 11.0 if HAND.get_string_size(skills[i].display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + wide_cost > w - 20.0 else 0.0 # (a long name: what it costs stands under it)
	var h := words.y + 23.0 + below
	var x := clampf(slot_rect(slot_of(i)).get_center().x - w / 2.0, 60.0, size.x - w - 60.0)
	var r := Rect2(x, bottom - h - 2.0, w, h)
	_items.draw_rect(r, Color("0c0a09", 0.95))
	_items.draw_rect(r.grow(-1.5), Color("7a5f34"), false, 0.5)
	_word(_items, r.position + Vector2(7, 13), skills[i].display_name, 13, COUNT)
	_word(_items, Vector2(r.end.x - 7 - wide_cost, r.position.y + 12) if below == 0.0 else r.position + Vector2(7, 24), cost, 9, DIM)
	_items.draw_multiline_string(HAND, r.position + Vector2(7, 25 + below), skills[i].description, HORIZONTAL_ALIGNMENT_LEFT, w - 14, 10, -1, TEXT)


func _middle(at: Vector2, words: String, big: int, color: Color) -> void:
	var w := HAND.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x
	_word(_items, Vector2(clampf(at.x - w / 2.0, 0.0, size.x - w), at.y), words, big, color)


static func _word(on: CanvasItem, at: Vector2, words: String, big: int, color: Color) -> void:
	on.draw_string_outline(HAND, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, big, 3, Color(0.03, 0.02, 0.02, 0.9 * color.a))
	on.draw_string(HAND, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, big, color)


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
