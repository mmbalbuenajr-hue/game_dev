class_name RigBench
extends Control
## The fitting bench (F10, `debug_rig`; group esc_closes; docs/character.md): him in large on the shared skeleton (CharacterRig), standing,
## walking, running or fighting, from any side. Pick a piece, drag it or use the buttons (move, turn, size) and see it at once while he moves.
## Save keeps it in data/rig/<set>_fit.json (from an exported game: user://rig/); the pictures aren't touched. It works on what he wears.

const BIG := 6.0 ## screen px of the picture for one of the world
const CLIPS: Array[String] = ["idle", "walk", "sprint", "dash", "combat_idle", "combat_walk", "sword_heavy_1", "sword_heavy_2", "crushing_slash",
	"shield_bash", "shield_swipe", "shield_slam", "block_hold", "block_walk", "tool_chop", "tool_dig", "hit_react"]
const FACES: Array[String] = ["south", "south_east", "east", "north_east", "north", "north_west", "west", "south_west"]
const TEXT := Color("caa982")
const LIT := Color("f3dfae")
const FIELDS := [["x", "Right", 0.25], ["y", "Down", 0.25], ["turn", "Turn", 3.0], ["size", "Size", 0.03]]

var piece: String = "helm"
var clip: int = 1
var face: int = 0
var speed: float = 1.0
var both: bool = true
var _spots: Array = [] # [Rect2, Callable, text, lit]
var _said: String = ""
var _drag := false


func _ready() -> void:
	name = "RigBench"
	visible = false
	mouse_filter = MOUSE_FILTER_STOP
	texture_filter = TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	z_index = 60
	add_to_group(&"esc_closes")
	visibility_changed.connect(_open_or_shut)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"debug_rig"):
		visible = not visible
		get_viewport().set_input_as_handled()


func _rig() -> CharacterRig:
	for p: Player in get_tree().get_nodes_in_group(&"player"):
		if CharacterRig.of(p):
			return CharacterRig.of(p)
	return null


func _open_or_shut() -> void:
	var r := _rig()
	if r:
		r.show_clip = CLIPS[clip] if visible else ""
		r.show_facing = FACES[face]
		r.show_speed = speed
	_said = ""


func _process(_delta: float) -> void:
	if visible:
		_open_or_shut_kept()
		queue_redraw()


func _open_or_shut_kept() -> void:
	var r := _rig()
	if r:
		r.show_clip = CLIPS[clip]
		r.show_facing = FACES[face]
		r.show_speed = speed


func _box() -> Rect2:
	return Rect2(((size - Vector2(560, 320)) / 2.0).floor(), Vector2(560, 320))


## The picture's corner on the screen.
func _stage() -> Rect2:
	var b := _box()
	return Rect2(b.position + Vector2(118, 24), Vector2(290, 272))


func _figure() -> Vector2:
	return _stage().position + Vector2(145, 232) - CharacterRig.ORIGIN * BIG


func _view() -> String:
	return CharacterRig.VIEW[FACES[face]]


## The piece's own name in the pictures (a mirrored side shows the other one's).
func _drawn(of: String) -> String:
	if FACES[face].ends_with("west") and of[-2] == "_":
		return of.left(-1) + ("l" if of[-1] == "r" else "r")
	return of


func change(field: String, by: float) -> void:
	var r := _rig()
	if r == null or not r._of.has(piece):
		return
	var fits: Dictionary = r._fits[r._of[piece]]
	var names: Array[String] = [_drawn(piece)]
	if both and piece[-2] == "_":
		names.append(names[0].left(-1) + ("l" if names[0][-1] == "r" else "r"))
	for i in names.size():
		var v: Dictionary = fits.get_or_add(_view(), {}).get_or_add(names[i], {})
		var sign_ := -1.0 if i == 1 and _view() in ["south", "north"] and field in ["x", "turn"] else 1.0
		v[field] = snappedf(float(v.get(field, 1.0 if field == "size" else 0.0)) + by * sign_, 0.01)
	_said = "Not saved yet"


func clear_piece() -> void:
	var r := _rig()
	if r and r._of.has(piece):
		var fits: Dictionary = r._fits[r._of[piece]]
		(fits.get(_view(), {}) as Dictionary).erase(_drawn(piece))
		_said = "Not saved yet"


func save() -> void:
	var r := _rig()
	if r == null:
		return
	var done: Array[String] = []
	for set_: String in r._fits:
		var path := CharacterRig.fit_path(set_, true)
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
		var f := FileAccess.open(path, FileAccess.WRITE)
		if f:
			f.store_string(JSON.stringify(r._fits[set_], " ") + "\n")
			done.append(path.get_file())
	_said = "Saved: " + ", ".join(done) if not done.is_empty() else "Could not save"


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click and click.button_index == MOUSE_BUTTON_LEFT:
		_drag = click.pressed and _stage().has_point(click.position)
		if click.pressed:
			for s: Array in _spots:
				if (s[0] as Rect2).has_point(click.position):
					(s[1] as Callable).call()
					break
	elif click and click.pressed and click.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		change("turn" if click.shift_pressed else "size", (1.0 if click.button_index == MOUSE_BUTTON_WHEEL_UP else -1.0) * (3.0 if click.shift_pressed else 0.03))
	var move := event as InputEventMouseMotion
	if move and _drag:
		var side := -1.0 if FACES[face].ends_with("west") else 1.0
		change("x", move.relative.x / BIG * side)
		change("y", move.relative.y / BIG)
	accept_event()


func _button(r: Rect2, says: String, does: Callable, lit: bool = false) -> void:
	var over := r.has_point(get_local_mouse_position())
	draw_rect(r, Color("3a2c1e") if lit else Color("241c16") if over else Color("17130f"))
	draw_rect(r, Color("b08d4e") if lit or over else Color("4d3b26"), false, 1.0)
	UiFrame.text_centered(self, says, r.get_center() + Vector2(0, 3), LIT if lit or over else TEXT)
	_spots.append([r, does, says, lit])


func _draw() -> void:
	_spots.clear()
	var b := _box()
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.55))
	UiFrame.gilded(self, b)
	var r := _rig()
	if r == null:
		UiFrame.text_centered(self, "Wear armor made of pieces first (the Storm Sovereign)", b.get_center(), TEXT)
		return
	# the pieces he wears
	var y := b.position.y + 14
	for slot: ItemData.Slot in CharacterRig.SLOTS:
		for p: String in CharacterRig.SLOTS[slot]:
			if r._of.has(p):
				_button(Rect2(b.position.x + 12, y, 96, 13), p.replace("_r", " right").replace("_l", " left").replace("fore", "forearm").replace("upper", "upper arm"),
					func() -> void: piece = p, p == piece)
				y += 14.5
	_button(Rect2(b.position.x + 12, b.end.y - 26, 96, 14), "Both sides alike", func() -> void: both = not both, both)
	# him
	var stage := _stage()
	draw_rect(stage, Color("3c4630"))
	draw_rect(stage, Color("5c4526"), false, 1.0)
	var at := _figure()
	draw_line(Vector2(stage.position.x, at.y + CharacterRig.ORIGIN.y * BIG), Vector2(stage.end.x, at.y + CharacterRig.ORIGIN.y * BIG), Color(0, 0, 0, 0.25))
	for f: SpriteFrames in r._frames:
		draw_texture_rect(f.get_frame_texture(&"idle_south", 0), Rect2(at, Vector2.ONE * CharacterRig.FRAME * BIG), false)
	var s: Sprite2D = r._pieces.get(piece)
	if s and s.visible and s.texture: # round the chosen piece
		var c := s.texture.get_size()
		var points := PackedVector2Array()
		for q: Vector2 in [Vector2.ZERO, Vector2(c.x, 0), c, Vector2(0, c.y), Vector2.ZERO]:
			var o := s.transform * q
			if o.y > CharacterRig.FRAME * CharacterRig.INNER and s.z_index >= 40:
				o.y -= CharacterRig.FRAME * CharacterRig.INNER
			points.append(at + o / CharacterRig.INNER * BIG)
		draw_polyline(points, Color(1, 0.85, 0.4, 0.8), 1.0)
	_button(Rect2(stage.position + Vector2(4, 4), Vector2(18, 13)), "<", func() -> void: face = posmod(face - 1, 8))
	UiFrame.text_centered(self, FACES[face].replace("_", " "), stage.position + Vector2(62, 13), LIT)
	_button(Rect2(stage.position + Vector2(102, 4), Vector2(18, 13)), ">", func() -> void: face = posmod(face + 1, 8))
	_button(Rect2(Vector2(stage.end.x - 122, stage.position.y + 4), Vector2(36, 13)), "Slow", func() -> void: speed = 0.25 if speed == 1.0 else 1.0, speed < 1.0 and speed > 0.0)
	_button(Rect2(Vector2(stage.end.x - 82, stage.position.y + 4), Vector2(36, 13)), "Hold", func() -> void: speed = 0.0 if speed > 0.0 else 1.0, speed == 0.0)
	# the moves
	var x := stage.end.x + 10
	y = b.position.y + 14
	for i in CLIPS.size():
		_button(Rect2(x + (i % 2) * 66, y + (i / 2) * 14.5, 64, 13), CLIPS[i].replace("combat_", "guard ").replace("_", " ").replace("heavy ", "").trim_suffix(" slash"), func() -> void: clip = i, i == clip)
	# the piece's fit
	y += 146
	var mine: Dictionary = (r._fits[r._of[piece]] as Dictionary).get(_view(), {}).get(_drawn(piece), {}) if r._of.has(piece) else {}
	for f: Array in FIELDS:
		UiFrame.text(self, f[1], Vector2(x, y + 9), TEXT)
		_button(Rect2(x + 38, y, 16, 13), "-", change.bind(f[0], -f[2]))
		UiFrame.text_centered(self, "%.2f" % float(mine.get(f[0], 1.0 if f[0] == "size" else 0.0)), Vector2(x + 76, y + 9), LIT)
		_button(Rect2(x + 98, y, 16, 13), "+", change.bind(f[0], f[2]))
		y += 16
	_button(Rect2(x, y + 4, 62, 14), "As drawn", clear_piece)
	_button(Rect2(x + 66, y + 4, 62, 14), "Save", save)
	UiFrame.text(self, _said, Vector2(x, y + 32), TEXT)
	UiFrame.text(self, "Drag: move   Wheel: size   Shift + wheel: turn   F10: close", Vector2(stage.position.x, stage.end.y + 12), TEXT)
