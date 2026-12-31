class_name MountPanel
extends StationPanel
## The board at the stable: his mounts, each standing there alive, and what each is good for. A click looks at one, a second click or the button brings it
## out (Stable.choose). In the HUD, group mount_panel; made by Stable.

const HAND := preload("res://assets/fonts/grenze_gotisch.woff2")
const COLS := 4
const CELL := Vector2(56, 60)
const LEFT := Vector2(10, 22)
const RIGHT := 246.0

var stable: Stable
var looked: StringName = &"horse"
var _rigs: Dictionary = {} ## id -> BeastRig, while it is open
var _t: float = 0.0
var _late: Array[StringName] = []


static func of(tree: SceneTree) -> MountPanel:
	return tree.get_first_node_in_group(&"mount_panel") as MountPanel


func _ready() -> void:
	super()
	name = "MountPanel"
	add_to_group(&"mount_panel")
	title = "Stable"
	body = Vector2(446, 218)
	lift = 30.0
	leave_distance = 110.0
	z_index = 30
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visibility_changed.connect(func() -> void:
		if not visible:
			for r: BeastRig in _rigs.values():
				r.queue_free()
			_rigs.clear())


func open_for(s: Stable) -> void:
	if is_open_for(s):
		close()
		return
	stable = s
	looked = s.chosen
	_late.assign(Stable.CHOICE.filter(func(id: StringName) -> bool: return Stable.kind(id).beast))
	open_at(s)


func _process(delta: float) -> void:
	super(delta)
	if not visible:
		return
	_t += delta
	if not _late.is_empty(): # one a frame, so that nothing stops
		var id: StringName = _late.pop_front()
		var r := BeastRig.new(id)
		_rigs[id] = r
		add_child(r)
	for id: StringName in _rigs:
		var on := id == looked
		var r: BeastRig = _rigs[id]
		if not on and Engine.get_process_frames() % 6 != Stable.CHOICE.find(id) % 6:
			continue
		var d := Stable.kind(id)
		var speed := d.trot_speed if on else 0.0
		r.gait.hold(_t + hash(id) % 20, _t * float(r.gait.kind["pace"]) * 1.7, speed, d.trot_speed, d.gallop_speed, &"", 0.0)
		r.show_now(&"south_east")


func cell(i: int) -> Rect2:
	return Rect2(LEFT + Vector2(i % COLS, i / COLS) * (CELL + Vector2(2, 3)), CELL)


func _button() -> Rect2:
	return Rect2(RIGHT, body.y + TAB_H - 32.0, 188, 20)


func _clicked(at: Vector2, _right: bool) -> void:
	for i in Stable.CHOICE.size():
		if cell(i).has_point(at):
			if looked == Stable.CHOICE[i]:
				_bring()
			looked = Stable.CHOICE[i]
			_player.play_sound(&"pluck")
			return
	if _button().has_point(at):
		_bring()


func _bring() -> void:
	if stable.choose(looked):
		_player.play_sound(Stable.kind(looked).call_sound)
		close()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed(&"ui_accept"):
		_bring()
		get_viewport().set_input_as_handled()


func _write(at: Vector2, text: String, big: int, c: Color) -> void:
	draw_string_outline(HAND, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, big, 3, Color("0a0908"))
	draw_string(HAND, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, big, c)


func _lines(at: Vector2, text: String, big: int, c: Color, wide: float) -> float:
	var line := ""
	var y := at.y
	for w in text.split(" "):
		var more := w if line == "" else line + " " + w
		if HAND.get_string_size(more, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x > wide:
			_write(Vector2(at.x, y), line, big, c)
			y += big * 0.98
			line = w
		else:
			line = more
	_write(Vector2(at.x, y), line, big, c)
	return y + big * 0.98


func _draw_body() -> void:
	for i in Stable.CHOICE.size():
		var id := Stable.CHOICE[i]
		var r := cell(i)
		var on := id == looked
		draw_rect(r, Color(0.07, 0.06, 0.055, 0.92) if not on else Color(0.20, 0.145, 0.085, 0.95))
		draw_rect(r, Color("c89a4a") if on else (Color("6e5a34") if r.has_point(_mouse) else Color("2c251d")), false, 1.0)
		var foot := (r.position + Vector2(r.size.x / 2.0, r.size.y - 11.0)).round()
		draw_set_transform(foot, 0.0, Vector2(1.0, 0.36))
		draw_circle(Vector2.ZERO, 15.0, Color(0, 0, 0, 0.4))
		draw_set_transform(Vector2.ZERO)
		if _rigs.has(id):
			var part := Rect2(BeastRig.FEET.x - 27.0, BeastRig.FEET.y - 48.0, 54, 57)
			draw_texture_rect_region((_rigs[id] as BeastRig).picture(), Rect2(foot - Vector2(27, 48), part.size), part)
		elif id == &"horse":
			draw_texture_rect_region(load("res://assets/art/mounts/horse/idle.png"), Rect2(foot - Vector2(27, 44), Vector2(54, 52)), Rect2(80 * (int(_t * 4.0) % 2) + 13, 80 + 16, 54, 52))
		if id == stable.chosen:
			draw_rect(Rect2(r.end - Vector2(8, 8), Vector2(4, 4)), Color("e8b341"))
	var d := Stable.kind(looked)
	var y := 38.0
	_write(Vector2(RIGHT, y), d.display_name, 22, Color("f0cf7a"))
	y += 15.0
	_write(Vector2(RIGHT, y), d.role, 13, Color("b9a888"))
	y = _lines(Vector2(RIGHT, y + 17.0), d.about, 12, Color("d8cbb0"), 188.0) + 6.0
	if d.skill_name != "":
		_write(Vector2(RIGHT, y), d.skill_name, 15, Color("e8a86a"))
		var w := HAND.get_string_size(d.skill_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		_write(Vector2(RIGHT + w + 7.0, y), "Space", 11, Color("8f8168"))
		y = _lines(Vector2(RIGHT, y + 13.0), d.skill_text, 12, Color("d8cbb0"), 188.0) + 6.0
		_write(Vector2(RIGHT, y), "Always", 15, Color("9cc07a"))
		y = _lines(Vector2(RIGHT, y + 13.0), d.trait_text, 12, Color("d8cbb0"), 188.0) + 4.0
	for i in 2: # how fast, walking and running
		var share: float = [d.trot_speed / 140.0, d.gallop_speed / 240.0][i]
		var by := _button().position.y - 17.0 + i * 7.0
		_write(Vector2(RIGHT, by + 4.0), ["Trot", "Gallop"][i], 10, Color("8f8168"))
		draw_rect(Rect2(RIGHT + 34.0, by, 120, 3), Color("14100d"))
		draw_rect(Rect2(RIGHT + 34.0, by, 120.0 * clampf(share, 0.0, 1.0), 3), Color("b8793a"))
	var b := _button()
	var there := looked == stable.chosen
	draw_rect(b, Color("1a1612") if there else (Color("6b4522") if b.has_point(_mouse) else Color("4a301a")))
	draw_rect(b, Color("4a3c26") if there else Color("c89a4a"), false, 1.0)
	var word := "Stands outside" if there else "Bring it out"
	var ww := HAND.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	_write(b.get_center() + Vector2(-ww / 2.0, 4.0), word, 14, Color("8f8168") if there else Color("fbeccb"))
