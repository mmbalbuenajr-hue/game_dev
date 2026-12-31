class_name MountWheel
extends Control
## H held: all his mounts in a wheel (docs/mounts.md "Calling"). He pulls the mouse to one (or turns the mouse wheel) and lets go of H, or clicks: it comes
## (MountCall), in the saddle too. H tapped: the last one, or home with the one under him. Esc or a right click: nothing. He can go on walking meanwhile.
## In the HUD, group mount_wheel; made by Main. The pictures: tools/mount_wheel_pictures.gd.

const HAND := preload("res://assets/fonts/grenze_gotisch.woff2")
const PICTURES := preload("res://assets/art/mounts/wheel.png")
const PIC := 60.0
const HOLD := 0.2
const INNER := 50.0
const OUTER := 122.0

var held: float = -1.0 ## s that H is down, -1: it isn't
var open: bool = false
var on: int = -1
var _at := Vector2.ZERO
var _mouse := Vector2.ZERO
var _grown: float = 0.0


static func of(tree: SceneTree) -> MountWheel:
	return tree.get_first_node_in_group(&"mount_wheel") as MountWheel


## All there are, clockwise from the top.
static func all() -> Array[StringName]:
	var out: Array[StringName] = Stable.CHOICE.duplicate()
	out.append(&"griffin")
	return out


func _ready() -> void:
	name = "MountWheel"
	add_to_group(&"mount_wheel")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 31


func _him() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


func _may() -> bool:
	var p := _him()
	return is_visible_in_tree() and p != null and not p.is_deaf() and not p.is_knocked_out() and Stable.of(get_tree()) != null


## H goes down (Player).
func press() -> void:
	if _may() and held < 0.0:
		held = 0.0


func _show_it() -> void:
	open = true
	_grown = 0.0
	on = -1
	_mouse = get_local_mouse_position()
	var edge := Vector2(OUTER + 6, OUTER + 6)
	_at = _mouse.clamp(edge, size - edge).round() if size.x > edge.x * 2.0 and size.y > edge.y * 2.0 else (size / 2.0).round()


func close() -> void:
	held = -1.0
	open = false
	queue_redraw()


func _process(delta: float) -> void:
	if held < 0.0:
		return
	if not _may():
		close()
		return
	held += delta
	if not Input.is_action_pressed(&"whistle"):
		_let_go()
		return
	if not open and held > HOLD:
		_show_it()
	if open:
		_grown = minf(_grown + delta / 0.1, 1.0)
		queue_redraw()


func _let_go() -> void:
	var was := open
	var which := on
	close()
	if not was:
		MountCall.go(_him())
	elif which >= 0:
		take(all()[which])


func take(id: StringName) -> void:
	close()
	MountCall.go(_him(), id)


func _input(event: InputEvent) -> void:
	if not open:
		return
	var motion := event as InputEventMouseMotion
	if motion:
		_mouse = (make_input_local(motion) as InputEventMouseMotion).position
		on = slice_at(_mouse)
		return
	if event.is_action_pressed(&"pause"):
		close()
		get_viewport().set_input_as_handled()
		return
	var mb := event as InputEventMouseButton
	if mb == null:
		return
	if mb.pressed:
		match mb.button_index:
			MOUSE_BUTTON_LEFT:
				var i := slice_at((make_input_local(mb) as InputEventMouseButton).position)
				if i < 0:
					i = on
				if i >= 0:
					take(all()[i])
				else:
					close()
			MOUSE_BUTTON_RIGHT:
				close()
			MOUSE_BUTTON_WHEEL_UP:
				on = posmod(on - 1, all().size()) if on >= 0 else 0
			MOUSE_BUTTON_WHEEL_DOWN:
				on = posmod(on + 1, all().size())
	for action: StringName in [&"attack", &"attack_heavy"]:
		if event.is_action(action):
			Input.action_release(action)
	get_viewport().set_input_as_handled()


func slice_at(at: Vector2) -> int:
	var pull := at - _at
	if pull.length() < INNER * 0.4:
		return -1
	return posmod(roundi((pull.angle() + PI / 2.0) / (TAU / all().size())), all().size())


func middle(i: int) -> Vector2:
	return _at + Vector2.from_angle(i * TAU / all().size() - PI / 2.0) * (INNER + OUTER) / 2.0


func _draw() -> void:
	if not open:
		return
	var g := 0.82 + 0.18 * (1.0 - pow(1.0 - _grown, 3.0))
	var ids := all()
	var step := TAU / ids.size()
	var stable := Stable.of(get_tree())
	draw_circle(_at, (OUTER + 4) * g, Color(0.04, 0.03, 0.025, 0.86))
	for i in ids.size():
		var from := i * step - PI / 2.0 - step / 2.0
		var slice := PackedVector2Array()
		for k in 9:
			slice.append(_at + Vector2.from_angle(from + step * k / 8.0) * OUTER * g)
		for k in 9:
			slice.append(_at + Vector2.from_angle(from + step * (8 - k) / 8.0) * INNER * g)
		var iron := Color("231d1a") if i % 2 == 0 else Color("1c1715")
		draw_colored_polygon(slice, Color(iron.lerp(Stable.kind(ids[i]).glow, 0.34) if i == on else iron, 0.95))
	for i in ids.size():
		var line := Vector2.from_angle(i * step - PI / 2.0 - step / 2.0)
		draw_line(_at + line * INNER * g, _at + line * OUTER * g, Color("5e4a2c"), 1.0)
	for i in ids.size():
		var mid := (_at + Vector2.from_angle(i * step - PI / 2.0) * (INNER + OUTER) / 2.0 * g).round()
		var lit := Color.WHITE if i == on else (Color(0.86, 0.84, 0.82) if on < 0 else Color(0.78, 0.76, 0.74))
		draw_texture_rect_region(PICTURES, Rect2(mid - Vector2(PIC / 2.0, PIC / 2.0 + (2.0 if i == on else 0.0)), Vector2(PIC, PIC)), Rect2(PIC * i, 0, PIC, PIC), lit)
		if ids[i] == stable.called: # the one H brings
			var dot := (_at + Vector2.from_angle(i * step - PI / 2.0) * (OUTER - 6.0) * g).round()
			draw_rect(Rect2(dot - Vector2(2, 2), Vector2(4, 4)), Color("e8b341"))
	draw_arc(_at, OUTER * g, 0.0, TAU, 72, Color("9a7a44"), 1.5)
	draw_arc(_at, (OUTER + 4) * g, 0.0, TAU, 72, Color("3c2e1c"), 1.0)
	draw_circle(_at, INNER * g, Color("120e0b"))
	draw_arc(_at, INNER * g, 0.0, TAU, 48, Color("c8a058"), 1.5)
	if on < 0:
		_word("Choose", 0.0, 15, Color("b9a888"))
		return
	var d := Stable.kind(ids[on])
	var parts := d.display_name.split(" ")
	var y := -13.0 if parts.size() > 1 else -7.0
	for w in parts:
		_word(w, y, 17, Color("f0cf7a"))
		y += 14.0
	_word(d.skill_name if d.skill_name != "" else ("Flies" if d.flies else "Swift"), y + 1.0, 11, Color("cbbd9f"))


func _word(text: String, y: float, big: int, c: Color) -> void:
	var w := HAND.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x
	var to := (_at + Vector2(-w / 2.0, y + big * 0.32)).round()
	draw_string_outline(HAND, to, text, HORIZONTAL_ALIGNMENT_LEFT, -1, big, 3, Color("0a0908"))
	draw_string(HAND, to, text, HORIZONTAL_ALIGNMENT_LEFT, -1, big, c)
