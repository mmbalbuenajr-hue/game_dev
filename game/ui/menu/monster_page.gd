class_name MonsterPage
extends MenuPage
## The Book of Monsters: every kind he has met (Bestiary). Left, the list (unmet ones are blank); right, the
## chosen one: its picture, alive, its story, how hard each kind of damage hits it, its strength, a hunter's
## advice, and what it drops (once he has slain one).

const LIST_W := 122.0
const ROW_H := 12.0
const ROWS := 12 ## kinds the list shows at once
const ELEMENTS: Array[StringName] = [&"slash", &"blunt", &"pierce", &"fire", &"frost", &"lightning", &"earth", &"holy", &"dark", &"blood", &"nature", &"wind", &"bone", &"poison", &"water"]
const SHORT := {&"lightning": "STORM", &"holy": "LIGHT", &"dark": "SHADOW"} ## as Elements calls them
## Damage multiplier from -> how many pips (under the last: it shrugs it off).
const PIPS: Array = [[1.75, 3], [1.15, 2], [0.95, 1]]
const FACINGS: Array[StringName] = [&"south", &"east", &"north", &"west"]

var selected: int = 0
var _first: int = 0 ## the topmost kind shown
var _time: float = 0.0
var _pages: Array[MonsterData] = []
var _rig: GoblinRig
var _worn: Array = []
var _on: GoblinStage ## the stage it stands on
var _book: Bestiary


func title() -> String:
	return "BOOK OF MONSTERS"


func icon() -> String:
	return "monsters"


func hint() -> String:
	if _book == null:
		return ""
	return "Monsters are written down when you first meet them.  %d / %d found." % [_pages.filter(func(d: MonsterData) -> bool: return _book.is_known(d.id)).size(), _pages.size()]


func keys() -> Array:
	return [["W", ""], ["S", "TURN PAGE"]]


func opened() -> void:
	_book = get_tree().get_first_node_in_group(&"bestiary") as Bestiary
	_pages = _book.pages() if _book else [] as Array[MonsterData]
	selected = clampi(selected, 0, maxi(_pages.size() - 1, 0))
	_time = 0.0


func act(what: StringName) -> bool:
	if _book == null or _pages.is_empty() or (what != &"up" and what != &"down"):
		return false
	selected = posmod(selected + (1 if what == &"down" else -1), _pages.size())
	_first = clampi(_first, maxi(selected - ROWS + 1, 0), selected)
	_time = 0.0
	return true


func hover_row(row: int) -> void:
	var i := row + _first
	if i != selected:
		selected = i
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
	heading("WHISPERWOOD", Vector2(14, 20), LIST_W)
	for i in range(_first, mini(_first + ROWS, _pages.size())):
		var data := _pages[i]
		var r := Rect2(14, 27 + (i - _first) * ROW_H, LIST_W, ROW_H - 1)
		add_row(r)
		var on := i == selected
		if on:
			lit_bar(r)
		else:
			dashes(Vector2(r.position.x, r.end.y), r.size.x)
		var known := _book.is_known(data.id)
		text(data.display_name.to_upper() if known else "? ? ?", r.position + Vector2(8, 9), (LIT if on else CREAM) if known else (CREAM if on else FAINT))
	if _pages.size() > ROWS: # how far down the list is
		var track := Rect2(8, 27, 2, ROWS * ROW_H)
		draw_rect(track, LINE)
		draw_rect(Rect2(8, 27 + track.size.y * _first / _pages.size(), 2, track.size.y * ROWS / _pages.size()), GOLD)
	var data := _pages[selected]
	var page := Rect2(LIST_W + 26, 6, size.x - LIST_W - 38, size.y - 12)
	plate(page)
	if not _book.is_known(data.id):
		_portrait(data, Rect2(page.position + Vector2(page.size.x / 2.0 - 40, 50), Vector2(80, 70)), false)
		text_mid("NOT MET YET", Vector2(page.get_center().x, page.position.y + 142), DIM)
		return
	_draw_known(data, page)
	_draw_drops(data, Vector2(14, size.y - 74))


func _draw_known(data: MonsterData, page: Rect2) -> void:
	var x := page.position.x + 10
	var w := page.size.x - 20
	var y := page.position.y + 15
	text(data.display_name.to_upper(), Vector2(x, y), LIT)
	text_right(data.kind, Vector2(x + w, y), GOLD)
	draw_rect(Rect2(x, y + 4, w, 1), LINE)
	_portrait(data, Rect2(x, y + 9, 80, 63), true)
	paragraph(data.lore, Vector2(x + 88, y + 17), w - 88)
	y += 84
	# weaknesses
	heading("WEAKNESS", Vector2(x, y), w)
	y += 5
	var cell := w / 5.0
	for i in ELEMENTS.size():
		var at := Vector2(x + (i % 5) * cell, y + (i / 5) * 19)
		var n := pips(float(data.multipliers.get(ELEMENTS[i], 1.0)))
		plate(Rect2(at, Vector2(cell - 3, 18)), Color(0.12, 0.1, 0.08, 0.8), GOLD if n == 3 else LINE)
		draw_texture(art("icon_" + String(ELEMENTS[i])), at + Vector2(2, 3))
		text(SHORT.get(ELEMENTS[i], String(ELEMENTS[i]).to_upper()), at + Vector2(15, 8), CREAM if n > 0 else DIM)
		if n == 0:
			text("RESIST", at + Vector2(15, 17), RED)
		for p in 3 if n > 0 else 0:
			var c := at + Vector2(18 + p * 8, 14)
			var fill := (GOLD if n < 3 else Color("ff9a3c")) if p < n else Color("2b2824")
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -3), c + Vector2(3, 0), c + Vector2(0, 3), c + Vector2(-3, 0)]), fill)
	y += 67
	# strength
	var facts: Array = [["HEALTH", str(roundi(data.max_health))], ["ATTACK", str(roundi(data.damage))],
		["ARMOR", str(roundi(data.armor)) if data.armor > 0.0 else "-"], ["SPEED", _speed(data.chase_speed)],
		["STAGGER AT", str(roundi(data.max_poise))], ["SLAIN", str(_book.slain(data.id))]]
	for i in facts.size():
		var at := Vector2(x + (i % 3) * (w / 3.0), y + floorf(i / 3.0) * 12.0)
		text(facts[i][0], at, DIM)
		text_right(facts[i][1], at + Vector2(w / 3.0 - 10, 0), LIT)
	y += 24
	text("LIVES IN", Vector2(x, y), DIM)
	text(data.habitat, Vector2(x + 50, y), CREAM)
	y += 13
	heading("HUNTER'S ADVICE", Vector2(x, y), w)
	paragraph(data.advice, Vector2(x, y + 12), w)


## What it leaves behind, under the list: known once he has slain one.
func _draw_drops(data: MonsterData, at: Vector2) -> void:
	heading("DROPS", at, LIST_W)
	if _book.slain(data.id) == 0:
		text("SLAY ONE TO LEARN", at + Vector2(0, 16), FAINT)
		return
	var y := at.y + 5
	for i in data.drop_items.size():
		var item := data.drop_items[i]
		if item == null:
			continue
		draw_texture(item.icon, Vector2(at.x, y))
		text(item.display_name.to_upper(), Vector2(at.x + 20, y + 11), CREAM)
		text_right("%d%%" % roundi(data.drop_chances[i] * 100.0), Vector2(at.x + LIST_W, y + 11), LIT)
		y += 16


static func _speed(px: float) -> String:
	return "FAST" if px >= 55.0 else ("STEADY" if px >= 35.0 else "SLOW")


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
	var k := maxf(ceilf(maxf(data.bar_height * 1.12 / half.y, data.shadow_width * 0.62 / half.x) * 4.0) / 4.0, 1.0) # (a giant has to fit)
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
