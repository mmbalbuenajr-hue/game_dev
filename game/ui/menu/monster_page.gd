class_name MonsterPage
extends MenuPage
## The Book of Monsters: every kind there is (Bestiary.pages). On top the emblems: all, the leaders and giants, each people, and those he has slain. Left the list (a star: a leader or a
## giant; dim: not met yet). Right the chosen one, its page turned over with F: its picture, alive, and its story; or how to fight it: how hard each kind of damage hits
## it, a hunter's advice, and what it drops (once he has slain one).

const ROW_H := 12.0
const ROWS := 17 ## kinds the list shows at once
const LIST := Rect2(14, 38, 128, ROWS * ROW_H)
const PAGE := Rect2(152, 32, 292, 218)
const EMBLEM := 22.0
## The emblems (assets/art/ui/menu/kinds.png, tools/make_stamina_art.py): name, and the people (MonsterData.faction) shown.
const KINDS: Array = [["All monsters", &""], ["Leaders and giants", &"!"], ["Goblins", &"goblins"], ["The undead", &"dead"], ["Spiders", &"spiders"],
	["The sick forest", &"nature"], ["Beasts", &"beasts"], ["Orcs", &"orcs"], ["The Mireborn", &"mire"], ["Slain by you", &"+"]]
const ELEMENTS: Array[StringName] = [&"slash", &"blunt", &"pierce", &"fire", &"frost", &"lightning", &"earth", &"holy", &"dark", &"blood", &"nature", &"wind", &"bone", &"poison", &"water"]
const SHORT := {&"lightning": "Storm", &"holy": "Light", &"dark": "Shadow"} ## as Elements calls them
## Damage multiplier from -> how many pips (under the last: it shrugs it off).
const PIPS: Array = [[1.75, 3], [1.15, 2], [0.95, 1]]
const FACINGS: Array[StringName] = [&"south", &"east", &"north", &"west"]

var selected: int = 0
var group: int = 0
var fighting: bool = false ## the page's other side
var shown: Array[MonsterData] = []
var _first: int = 0 ## the topmost kind shown
var _time: float = 0.0
var _mouse_group: int = -1
var _pages: Array[MonsterData] = []
var _rig: GoblinRig
var _worn: Array = []
var _on: GoblinStage ## the stage it stands on
var _book: Bestiary


func title() -> String:
	return "Book of Monsters"


func icon() -> String:
	return "monsters"


func hint() -> String:
	if _book == null:
		return ""
	return "%s.  You have met %d of %d." % [kind_name(), shown.filter(func(d: MonsterData) -> bool: return _book.is_known(d.id)).size(), shown.size()]


func keys() -> Array:
	return [["W", ""], ["S", "Choose"], ["A", ""], ["D", "People"], ["F", "Turn over"]]


func opened() -> void:
	_book = get_tree().get_first_node_in_group(&"bestiary") as Bestiary
	_pages = _book.pages() if _book else [] as Array[MonsterData]
	var was := selected
	show_kind(group)
	selected = clampi(was, 0, maxi(shown.size() - 1, 0))
	_first = clampi(_first, maxi(selected - ROWS + 1, 0), selected)


func kind_name() -> String:
	return KINDS[group][0]


static func leads(data: MonsterData) -> bool:
	return data.is_boss


## The great ones, higher than trees.
static func is_giant(data: MonsterData) -> bool:
	return data.is_boss and data.bulk == 2


func show_kind(which: int) -> void:
	group = posmod(which, KINDS.size())
	var people: StringName = KINDS[group][1]
	shown = _pages.filter(func(d: MonsterData) -> bool:
		return people == &"" or (leads(d) if people == &"!" else _book.slain(d.id) > 0 if people == &"+" else d.faction == people))
	if people == &"!": # the giants first
		shown = shown.filter(is_giant) + shown.filter(func(d: MonsterData) -> bool: return not is_giant(d))
	selected = 0
	_first = 0
	_time = 0.0


func act(what: StringName) -> bool:
	if _book == null:
		return false
	if what == &"left" or what == &"right":
		show_kind(group + (1 if what == &"right" else -1))
		return true
	if what == &"accept":
		fighting = not fighting
		return true
	if shown.is_empty() or (what != &"up" and what != &"down"):
		return false
	selected = posmod(selected + (1 if what == &"down" else -1), shown.size())
	_first = clampi(_first, maxi(selected - ROWS + 1, 0), selected)
	_time = 0.0
	return true


func _emblem(i: int) -> Rect2:
	return Rect2(14 + i * (EMBLEM + 2.0), 6, EMBLEM, EMBLEM)


func _side(i: int) -> Rect2:
	return Rect2(PAGE.end.x - 126 + i * 61, PAGE.position.y + 5, 58, 15)


func hover_row(row: int) -> void:
	_mouse_group = row if row < KINDS.size() else -1


func click_row(row: int, _at: Vector2) -> void:
	if row < KINDS.size():
		show_kind(row)
	elif row < KINDS.size() + 2:
		fighting = row == KINDS.size() + 1
	else:
		selected = clampi(row - KINDS.size() - 2 + _first, 0, maxi(shown.size() - 1, 0))
		_time = 0.0


func _process(delta: float) -> void:
	if is_visible_in_tree():
		_time += delta
		queue_redraw()


## How many pips (0-3) a damage multiplier earns: 3 weak to it, 1 normal, 0 resists it.
static func pips(multiplier: float) -> int:
	for step: Array in PIPS:
		if multiplier >= float(step[0]):
			return step[1]
	return 0


func _draw() -> void:
	_rows.clear()
	if _book == null:
		return
	if row_at(get_local_mouse_position()) < 0:
		_mouse_group = -1
	var sheet := MenuArt.tex("kinds")
	for i in KINDS.size():
		var r := _emblem(i)
		add_row(r.grow(1.0))
		var on_ := i == group
		var light := Color.WHITE if on_ else Color(0.8, 0.78, 0.74) if i == _mouse_group else Color(0.62, 0.6, 0.57)
		paint(func(on: CanvasItem) -> void:
			if on_:
				on.draw_circle(r.get_center(), EMBLEM * 0.5 + 1.6, Color("d98a3a", 0.5), true, -1.0, true)
			on.draw_texture_rect_region(sheet, r.grow(1.0) if on_ else r, Rect2(i * 96, 0, 96, 96), light))
	for i in 2:
		add_row(_side(i))
	var right := "%d kinds" % shown.size() if shown.size() != 1 else "1 kind"
	text(KINDS[_mouse_group if _mouse_group >= 0 else group][0], Vector2(262, 21), LIT if _mouse_group < 0 else CREAM, 14)
	if _mouse_group < 0:
		text_right(right, Vector2(PAGE.end.x, 21), DIM)
	plate(PAGE)
	if shown.is_empty():
		text_mid("You haven't slain anything yet", PAGE.get_center(), DIM)
		return
	for i in range(_first, mini(_first + ROWS, shown.size())):
		var data := shown[i]
		var r := Rect2(LIST.position.x, LIST.position.y + (i - _first) * ROW_H, LIST.size.x, ROW_H - 1)
		add_row(r)
		var on := i == selected
		if on:
			lit_bar(r)
		else:
			dashes(Vector2(r.position.x, r.end.y), r.size.x)
		var known := _book.is_known(data.id)
		text(cut(data.display_name, r.size.x - 20), r.position + Vector2(8, 9), LIT if on else CREAM if known else FAINT.lightened(0.15))
		if leads(data):
			var big := 10.0 if is_giant(data) else 7.0
			paint(func(on_2: CanvasItem) -> void: on_2.draw_texture_rect_region(sheet, Rect2(Vector2(r.end.x - 8, r.get_center().y) - Vector2(big, big) / 2.0, Vector2(big, big)), Rect2(96, 0, 96, 96), Color.WHITE if known or on else Color(0.55, 0.53, 0.5)))
	if shown.size() > ROWS: # how far down the list is
		scroll_bar(Rect2(7, LIST.position.y, 3, LIST.size.y), float(_first) / shown.size(), float(ROWS) / shown.size())
	var data := shown[selected]
	var x := PAGE.position.x + 9
	var w := PAGE.size.x - 18
	text(data.display_name, Vector2(x, PAGE.position.y + 17), LIT, 16)
	button(_side(0), "Story", not fighting)
	button(_side(1), "Fighting", fighting)
	dashes(Vector2(x, PAGE.position.y + 24), w, Color("8a6a3c"))
	if fighting:
		_draw_fight(data, x, PAGE.position.y + 38, w)
	else:
		_draw_story(data, x, PAGE.position.y + 30, w)


## Its picture, how strong it is, and what people tell about it.
func _draw_story(data: MonsterData, x: float, y: float, w: float) -> void:
	const PIC := Vector2(116, 86)
	_portrait(data, Rect2(Vector2(x, y), PIC), true)
	var rank := "Giant" if is_giant(data) else "Leader" if leads(data) else ""
	var beside := x + PIC.x + 11
	text(data.kind if rank == "" else "%s, %s" % [rank, data.kind], Vector2(beside, y + 9), GOLD)
	var end := paragraph(data.lore, Vector2(beside, y + 23), w - PIC.x - 11)
	assert(end < PAGE.end.y + 6.0, "%s: its story is too long for the page" % data.id)
	y += PIC.y + 13
	text("Lives in", Vector2(x, y), DIM)
	y = paragraph(data.habitat, Vector2(x + 6, y + 11), PIC.x - 6) + 2.0
	for fact: Array in [["Health", str(roundi(data.max_health))], ["Attack", str(roundi(data.damage))], ["Armor", str(roundi(data.armor)) if data.armor > 0.0 else "-"], ["Speed", _speed(data.chase_speed)]]:
		text(fact[0], Vector2(x, y), DIM)
		text_right(fact[1], Vector2(x + PIC.x, y), CREAM)
		y += 11.0
	text("Slain" if _book.is_known(data.id) else "Not met yet", Vector2(x, y), DIM)
	if _book.is_known(data.id):
		text_right(str(_book.slain(data.id)), Vector2(x + PIC.x, y), LIT)


## What hurts it, what to do, and what it leaves behind.
func _draw_fight(data: MonsterData, x: float, y: float, w: float) -> void:
	heading("Weakness", Vector2(x, y), w)
	y += 5
	var cell := w / 5.0
	for i in ELEMENTS.size():
		var at := Vector2(x + (i % 5) * cell, y + (i / 5) * 19)
		var n := pips(float(data.multipliers.get(ELEMENTS[i], 1.0)))
		plate(Rect2(at, Vector2(cell - 3, 18)), Color(0.12, 0.1, 0.08, 0.8), GOLD if n == 3 else LINE)
		sign_of(ELEMENTS[i], Rect2(at + Vector2(1.5, 2), Vector2(14, 14)))
		text(SHORT.get(ELEMENTS[i], String(ELEMENTS[i]).capitalize()), at + Vector2(17, 9.5), CREAM if n > 0 else DIM, 11)
		if n == 0:
			text("Resist", at + Vector2(18, 16.5), RED, 10)
		for p in 3 if n > 0 else 0:
			var c := at + Vector2(21 + p * 8, 13.5)
			var fill := (GOLD if n < 3 else Color("ff9a3c")) if p < n else Color("2b2824")
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -3), c + Vector2(3, 0), c + Vector2(0, 3), c + Vector2(-3, 0)]), fill)
	y += 73
	heading("Hunter's advice", Vector2(x, y), w)
	y = paragraph(data.advice, Vector2(x, y + 12), w) + 6
	heading("Drops", Vector2(x, y), w)
	if _book.slain(data.id) == 0:
		text("Slay one to learn", Vector2(x, y + 14), FAINT)
		return
	y += 4
	var n := 0
	for i in data.drop_items.size():
		var item := data.drop_items[i]
		if item == null:
			continue
		var at := Vector2(x + (n % 3) * (w / 3.0), y + (n / 3) * 17).floor()
		n += 1
		draw_texture(item.icon, at)
		var odds := "%d%%" % roundi(data.drop_chances[i] * 100.0)
		text(cut(item.display_name, w / 3.0 - 24 - wide(odds, 11), 11), at + Vector2(18, 11), CREAM, 11)
		text_right(odds, at + Vector2(w / 3.0 - 5, 11), LIT, 11)


static func _speed(px: float) -> String:
	return "Fast" if px >= 55.0 else ("Steady" if px >= 35.0 else "Slow")


## The monster in a dark frame, walking on the spot and now and then attacking, turning round; unmet, only
## its shadow.
func _portrait(data: MonsterData, r: Rect2, known: bool) -> void:
	draw_rect(r, Color("15130f"))
	draw_rect(Rect2(r.position + Vector2(0, r.size.y * 0.66), Vector2(r.size.x, r.size.y * 0.34)), Color("2a2419"))
	draw_rect(r, GOLD if known else LINE, false, 1.0)
	if data.body != "":
		_goblin(data, r, known)
		return
	var frames := data.frames
	if frames == null:
		return
	var turn := int(_time / 3.0) % FACINGS.size() if known else 1
	var facing := FACINGS[turn]
	var flip := facing == &"west"
	var t := fmod(_time, 3.0) if known else 0.0
	var anim := _anim(frames, &"walk", facing)
	var frame := int(t * frames.get_animation_speed(anim)) % frames.get_frame_count(anim)
	var attack := _anim(frames, &"attack", facing)
	var attack_time := frames.get_frame_count(attack) / frames.get_animation_speed(attack)
	if known and t > 3.0 - attack_time: # it ends each turn with an attack
		anim = attack
		frame = mini(int((t - 3.0 + attack_time) * frames.get_animation_speed(attack)), frames.get_frame_count(attack) - 1)
	var texture := frames.get_frame_texture(anim, frame)
	var feet := Vector2(r.get_center().x, r.position.y + r.size.y * 0.84)
	var scaled := 0.5 if data.shadow_width > 40.0 else 1.0 # a boss is too big for the frame
	var at := (feet + (data.sprite_offset - texture.get_size() / 2.0) * scaled).round()
	draw_set_transform(feet, 0.0, Vector2(1.0, 0.3))
	draw_circle(Vector2.ZERO, data.shadow_width * 0.6 * scaled, Color(0, 0, 0, 0.45))
	draw_set_transform(Vector2.ZERO)
	var box := Rect2(at, texture.get_size() * scaled)
	if flip:
		box.size.x = -box.size.x
	draw_texture_rect(texture, box, false, Color.WHITE if known else Color(0.02, 0.02, 0.02))


## One made of pieces: another of his kind each time he turns round, and each shows another thing he can do.
func _goblin(data: MonsterData, r: Rect2, known: bool) -> void:
	if not GoblinMoves.fetch(data):
		return # (its pictures are on their way)
	var stage := GoblinStage.fitting(get_tree(), data.bulk)
	if _worn.size() == 2 and _worn[0] != data.id:
		_let_rig_go() # (another kind may have another rig)
	if _rig == null or not is_instance_valid(_rig):
		_rig = stage.claim(data.bulk < 2, data.body)
		_on = stage
		if _rig == null:
			return
	var turn := int(_time / 3.4)
	if _worn != [data.id, turn]:
		_worn = [data.id, turn]
		_rig.wear(GoblinLook.of(data.body, turn * 7 + 3 if known else 3, data))
	var t := fmod(_time, 3.4)
	var move: MonsterMove = data.moves[turn % data.moves.size()]
	var clip := GoblinMoves.clip(data.stance if data.stance != "" else data.body, move.clip)
	var from := maxf(3.4 - clip.long, 0.8)
	_rig.clip = "walk" if t < from or not known else move.clip
	_rig.time = t * 0.9 if _rig.clip == "walk" else t - from
	_rig.facing = ["south_east", "south", "south_west", "east", "west"][turn % 5] if known else "south"
	_rig.pose_now(get_process_delta_time())
	stage.touch()
	var feet := Vector2(r.get_center().x, r.position.y + r.size.y * 0.86).round()
	draw_set_transform(feet, 0.0, Vector2(1.0, 0.3))
	draw_circle(Vector2.ZERO, data.shadow_width * 0.55, Color(0, 0, 0, 0.45))
	draw_set_transform(Vector2.ZERO)
	var half := Vector2(r.size.x / 2.0 - 1.0, r.size.y * 0.86 - 1.0)
	var k := ceilf(maxf(data.bar_height * 1.12 / half.y, data.shadow_width * 0.62 / half.x) * 4.0) / 4.0 # (a giant has to fit)
	k = maxf(k, 1.0) if k > 0.5 else 0.5 # (and a small one is shown twice as big)
	var part := Rect2(_rig.feet() - half * k, Vector2(half.x * 2.0, r.size.y - 2.0) * k).intersection(Rect2(Vector2.ZERO, _rig.square.size))
	var there := Rect2(feet + (part.position - _rig.feet()) / k, part.size / k)
	part.position += _rig.square.position
	draw_texture_rect_region(stage.picture(_rig).atlas, there, part, Color.WHITE if known else Color(0.02, 0.02, 0.02))


func _exit_tree() -> void:
	_let_rig_go()


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		_let_rig_go()


func _let_rig_go() -> void:
	if _rig and is_instance_valid(_rig):
		if is_instance_valid(_on):
			_on.leave(_rig)
	_rig = null
	_worn = []


func _anim(frames: SpriteFrames, base: StringName, facing: StringName) -> StringName:
	var side := &"east" if facing == &"west" else facing
	var named := StringName("%s_%s" % [base, side])
	return named if frames.has_animation(named) else base
