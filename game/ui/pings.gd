class_name Pings
extends Control
## Marks for the other hunters (docs/coop.md). A click on the wheel (or the key he chose, KeyMap): "look here"; held or pulled away: a wheel of eight. A mark
## lies on the ground, follows whom it was put on, points from the edge of the screen when it is out of view, and shows on both
## maps and in the chat. Made by Main in the HUD (under its other parts; the wheel over them). Group pings.

## Clockwise from the top: [kind, its name on the wheel, its colour, words, words with "%s" for a monster or a thing, words for a person].
const KINDS: Array = [
	[&"danger", "Danger", Color("e0503a"), "Danger here!", "Watch out for %s!", "%s is in danger!"],
	[&"attack", "Attack", Color("f0b45a"), "Attack here!", "Attack %s!", "Fight beside %s!"],
	[&"onway", "On my way", Color("5fb4e8"), "I am on my way.", "I am on my way to %s.", "I am coming to %s."],
	[&"gather", "Meet here", Color("6fbf5a"), "Let us meet here.", "Let us meet at %s.", "Let us meet at %s."],
	[&"help", "Help me", Color("f0913c"), "Help me!", "Help me with %s!", "%s needs help!"],
	[&"retreat", "Go back", Color("b79ae0"), "Go back!", "Get away from %s!", "Go back to %s!"],
	[&"question", "What is this?", Color("f2c14a"), "What is this?", "What about %s?", "Where is %s going?"],
	[&"look", "Look here", Color("e8d8b0"), "Look here.", "Look at %s.", "Look at %s."],
]
const LIFE := 7.0
const FADE := 0.6
const HOLD := 0.18 ## s until the wheel opens
const PULL := 9.0 ## px he pulls to open it at once
const INNER := 24.0
const OUTER := 60.0
const MOST := 3 ## marks of one hunter
const REFILL := 1.5
const ICON := Vector2(11, 11)
## What a prop is called, by the beginning of its name.
const PROPS := {"oak": "the oak", "tree": "the tree", "birch": "the birch", "dead_tree": "the dead tree", "dead_trunk": "the dead tree", "boulder": "the boulder",
	"iron_rock": "the iron rock", "rock": "the rock", "bramble": "the brambles", "mushrooms": "the mushrooms", "log": "the log", "stump": "the stump",
	"marshwort": "the marshwort", "stones": "the stones", "sticks": "the sticks", "reeds": "the reeds", "bush": "the bush", "fern": "the fern"}
const PLACES := {"fire": "the bonfire", "well": "the well", "bench": "the workbench", "kiln": "the kiln", "boat": "the boat", "shrine": "the shrine",
	"tent": "the tent", "horse": "the horse", "griffin": "the griffin"}

## {"kind" (index), "at" (world), "who" (peer, 0: himself), "name", "color", "what", "key", "node", "age"}
var marks: Array[Dictionary] = []
var picking: bool = false ## the button is down
var _wheel: Control
var _open: bool = false
var _held: float = 0.0
var _pressed_at := Vector2.ZERO # on the screen
var _pull := Vector2.ZERO
var _target: Dictionary = {}
var _left: float = MOST # pings he may still send


static func of(tree: SceneTree) -> Pings:
	return tree.get_first_node_in_group(&"pings") as Pings


func _ready() -> void:
	name = "Pings"
	add_to_group(&"pings")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_wheel = Control.new()
	_wheel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wheel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_wheel.z_index = 30
	_wheel.visible = false
	_wheel.draw.connect(_draw_wheel)
	add_child(_wheel)
	get_parent().move_child.call_deferred(self, 0)


static func index_of(kind: StringName) -> int:
	for i in KINDS.size():
		if KINDS[i][0] == kind:
			return i
	return -1


# ---------------------------------------------------------------- his hand

func _input(event: InputEvent) -> void:
	if not picking:
		if event.is_action_pressed(&"ping", false, true) and _may():
			_begin(get_local_mouse_position())
			_swallow(event)
		return
	var motion := event as InputEventMouseMotion
	if motion:
		if KeyMap.now(KeyMap.PING) is InputEventMouseButton and not motion.button_mask & (1 << ((KeyMap.now(KeyMap.PING) as InputEventMouseButton).button_index - 1)): # let go outside the window
			_end()
			return
		_pull = (make_input_local(motion) as InputEventMouseMotion).position - _pressed_at
		return
	if event.is_action_pressed(&"pause"):
		_end()
		get_viewport().set_input_as_handled()
		return
	var mb := event as InputEventMouseButton
	var let_go := event.is_action_released(&"ping")
	if mb == null and not let_go:
		return
	if let_go:
		_pull = get_local_mouse_position() - _pressed_at
		var i := chosen()
		var kind: StringName = KINDS[i][0] if i >= 0 else &""
		var at := _target
		_end()
		if kind == &"": # a plain click, or let go in the middle
			kind = &"attack" if at["what"] == &"monster" else &"look"
		send(kind, at["at"], at)
	elif mb and mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
		_end()
	_swallow(event)


## Nobody else hears this click, not even those who ask Input.
func _swallow(event: InputEvent) -> void:
	for action: StringName in [&"attack", &"attack_heavy"]:
		if event.is_action(action):
			Input.action_release(action)
	get_viewport().set_input_as_handled()


func _may() -> bool:
	var p := get_tree().get_first_node_in_group(&"player") as Player
	return is_visible_in_tree() and p != null and not p.is_deaf() and not p.is_knocked_out() and get_viewport().gui_get_hovered_control() == null


func _begin(at: Vector2) -> void:
	picking = true
	_open = false
	_held = 0.0
	_pull = Vector2.ZERO
	_pressed_at = at
	_target = what_is_at(_to_world(at))


func _end() -> void:
	picking = false
	_open = false
	_wheel.visible = false


## The slice he pulls towards (-1: the middle, or the wheel isn't open).
func chosen() -> int:
	if not _open and _pull.length() < PULL or _pull.length() < INNER * 0.55:
		return -1
	return posmod(roundi((_pull.angle() + PI / 2.0) / (TAU / KINDS.size())), KINDS.size())


func _to_world(at: Vector2) -> Vector2:
	return get_viewport().get_canvas_transform().affine_inverse() * (get_global_transform_with_canvas() * at)


func _to_screen(world: Vector2) -> Vector2:
	return get_global_transform_with_canvas().affine_inverse() * (get_viewport().get_canvas_transform() * world)


# ---------------------------------------------------------------- what is there

## {"at", "what", "key", "name", "node"}
func what_is_at(at: Vector2) -> Dictionary:
	var out := {"at": at, "what": &"", "key": 0, "name": "", "node": null}
	var near := INF
	for n in get_tree().get_nodes_in_group(&"monster"):
		var m := n as Monster
		if m and m.is_visible_in_tree() and m.state != Monster.State.DEAD and m.hurt_box().grow(5.0).has_point(at) and m.global_position.distance_to(at) < near:
			near = m.global_position.distance_to(at)
			out.merge({"at": m.global_position, "what": &"monster", "key": m.net_id, "name": _the(m.data.display_name), "node": m}, true)
	if near < INF:
		return out
	if Coop.active():
		for who: Array in Coop.me.others():
			var body := who[3] as RemotePlayer
			if _on_him(body.knight, at):
				out.merge({"at": body.knight.global_position, "what": &"hunter", "key": body.peer, "name": String(who[0]).capitalize(), "node": body.knight}, true)
				return out
	var town := get_tree().get_first_node_in_group(&"settlement") as Settlement
	for id: StringName in town.folk if town else {}:
		var man := town.man(id)
		if man and _on_him(man.knight, at):
			out.merge({"at": man.knight.global_position, "what": &"folk", "key": id, "name": town.minds.called(id), "node": man.knight}, true)
			return out
	var thing := _thing_at(at)
	if thing != "":
		out.merge({"what": &"thing", "name": thing}, true)
	return out


func _on_him(knight: Player, at: Vector2) -> bool:
	if not knight.is_visible_in_tree() or knight.modulate.a < 0.3:
		return false
	return Rect2(knight.body_position() + Vector2(-10, -32 - knight.flight_height()), Vector2(20, 35)).has_point(at)


func _thing_at(at: Vector2) -> String:
	for n in get_tree().get_nodes_in_group(&"map_icon"):
		var kind := String(n.get_meta(&"map_icon", ""))
		if PLACES.has(kind) and (n as CanvasItem).is_visible_in_tree() and Rect2((n as Node2D).global_position + Vector2(-16, -34), Vector2(32, 40)).has_point(at):
			return PLACES[kind]
	var query := PhysicsPointQueryParameters2D.new()
	query.position = at
	query.collision_mask = 1 << 6 # interactables
	query.collide_with_areas = true
	query.collide_with_bodies = false
	var p := get_tree().get_first_node_in_group(&"player") as Player
	for hit in p.get_world_2d().direct_space_state.intersect_point(query, 8):
		var prop := (hit["collider"] as Node).get_parent() as Harvestable
		if prop:
			var file := prop.scene_file_path.get_file()
			for start: String in PROPS:
				if file.begins_with(start):
					return PROPS[start]
	return ""


static func _the(display_name: String) -> String:
	return "the " + (display_name.substr(4) if display_name.begins_with("The ") else display_name)


# ---------------------------------------------------------------- telling and hearing

## Marks a spot, or what `target` (what_is_at) stands there. False if he has just done it too often.
func send(kind: StringName, at: Vector2, target: Dictionary = {}) -> bool:
	if _left < 1.0 or index_of(kind) < 0:
		return false
	_left -= 1.0
	var node: Node2D = target.get("node") if is_instance_valid(target.get("node")) else null
	if node:
		at = node.global_position
	var args: Array = [kind, at, target.get("what", &""), target.get("key", 0), target.get("name", "")]
	Coop.tell(&"ping", args)
	_mark(0, args, node)
	return true


func hear(peer: int, args: Array) -> void:
	if args.size() != 5 or not args[0] is StringName or not args[1] is Vector2 or not args[2] is StringName or not args[4] is String \
			or not (args[3] is int or args[3] is StringName) or not (args[1] as Vector2).is_finite() or index_of(args[0]) < 0 or not Coop.me.roster.has(peer):
		return
	var node: Node2D = null
	match args[2]:
		&"monster":
			for n in get_tree().get_nodes_in_group(&"monster"):
				if args[3] is int and args[3] != 0 and (n as Monster).net_id == args[3]:
					node = n as Node2D
		&"hunter":
			if args[3] is int and args[3] == multiplayer.get_unique_id():
				node = get_tree().get_first_node_in_group(&"player") as Node2D
			elif args[3] is int and is_instance_valid(Coop.me.body(args[3])):
				node = Coop.me.body(args[3]).knight
		&"folk":
			var town := get_tree().get_first_node_in_group(&"settlement") as Settlement
			var man := town.man(args[3]) if town and args[3] is StringName else null
			node = man.knight if man else null
	_mark(peer, args, node)


func _mark(peer: int, args: Array, node: Node2D) -> void:
	var who: Dictionary = {"name": Coop.me.my_name, "color": 0}
	if Coop.active():
		who = Coop.me.roster.get(peer if peer != 0 else multiplayer.get_unique_id(), who)
	var kind := index_of(args[0])
	var his := marks.filter(func(m: Dictionary) -> bool: return m["who"] == peer)
	if his.size() >= MOST:
		marks.erase(his[0])
	var color: Color = Coop.COLORS[int(who["color"]) % Coop.COLORS.size()]
	marks.append({"kind": kind, "at": args[1], "who": peer, "name": String(who["name"]).capitalize(), "color": color, "what": args[2], "node": node, "age": 0.0})
	var me := get_tree().get_first_node_in_group(&"player") as Player
	var chat := ChatBox.of(get_tree())
	if chat:
		chat._note(String(who["name"]).capitalize(), color, words(kind, args[2], "you" if node and node == me else ChatBox.clean(args[4]).left(28)), "p_" + String(args[0]))
	if me:
		me.play_sound(&"line_warning" if args[0] in [&"danger", &"retreat", &"help"] else &"reel_good")


## What the chat says.
static func words(kind: int, what: StringName, whom: String) -> String:
	var k: Array = KINDS[kind]
	if whom == "" or what == &"" or (what == &"thing" and k[0] in [&"danger", &"attack", &"retreat"]):
		return k[3]
	var line: String = String(k[5] if what in [&"hunter", &"folk"] else k[4]) % whom
	for fix: Array in [["you is", "you are"], ["you needs", "you need"], ["is you", "are you"]]:
		line = line.replace(fix[0], fix[1])
	return line.left(1).to_upper() + line.substr(1)


# ---------------------------------------------------------------- on the screen

func _process(delta: float) -> void:
	_left = minf(_left + delta / REFILL, MOST)
	if picking:
		_held += delta
		if not _may_go_on():
			_end()
		elif not _open and (_held > HOLD or _pull.length() > PULL):
			_open = true
			_wheel.visible = true
		if _open:
			_wheel.queue_redraw()
	for m in marks:
		m["age"] += delta
		var on: Variant = m["node"]
		if is_instance_valid(on):
			if (on as Node2D).is_visible_in_tree() and not (on is Monster and (on as Monster).state == Monster.State.DEAD):
				m["at"] = (on as Node2D).global_position
			elif on is Monster: # it is dead: that is done
				m["age"] = maxf(m["age"], LIFE - FADE)
				m["node"] = null
		else:
			m["node"] = null
	marks = marks.filter(func(m: Dictionary) -> bool: return m["age"] < LIFE)
	queue_redraw()


func _may_go_on() -> bool:
	var p := get_tree().get_first_node_in_group(&"player") as Player
	return is_visible_in_tree() and p != null and not p.is_deaf() and not p.is_knocked_out()


static func _shown(m: Dictionary) -> float:
	return clampf((LIFE - float(m["age"])) / FADE, 0.0, 1.0)


func _draw() -> void:
	var room := Rect2(Vector2(20, 26), size - Vector2(40, 90)) # clear of the bar below
	for m in marks:
		var a := _shown(m)
		var color: Color = KINDS[m["kind"]][2]
		var ground := _to_screen(m["at"])
		if room.grow(12.0).has_point(ground):
			_draw_mark(m, ground.round(), color, a)
		else:
			_draw_at_edge(m, ground, room, color, a)


## Rings on the ground, and the picture over it on a small plate with a tip.
func _draw_mark(m: Dictionary, at: Vector2, color: Color, a: float) -> void:
	var age: float = m["age"]
	var zoom := get_viewport().get_canvas_transform().get_scale().y / maxf(get_global_transform_with_canvas().get_scale().y, 0.01)
	for k in 2: # they spread twice when it is new, then slowly
		var t := fposmod(age * (1.6 if age < 1.4 else 0.55) - k * 0.5, 1.0)
		if age * 1.6 > k * 0.5:
			_ring(at, (4.0 + 18.0 * t) * maxf(zoom, 0.6), Color(color, a * (1.0 - t)))
	_ring(at, 5.0 * maxf(zoom, 0.6), Color(color, a * 0.9))
	var high := (38.0 if m["node"] != null else 16.0) * zoom
	var drop := maxf(0.0, 1.0 - age / 0.18) * -14.0 # it falls into place
	var foot := at + Vector2(0, -high + drop + roundf(sin(age * 4.0) * 1.0))
	if m["node"] is Player and is_instance_valid(m["node"]):
		var h := m["node"] as Player
		foot.y -= h.head_over() * zoom
	_plate(foot - Vector2(0, 13), m, color, a)
	for i in 4: # the tip
		draw_rect(Rect2((foot + Vector2(-3 + i, -4 + i)).round(), Vector2(7 - 2 * i, 1)), Color(color, a))
	_name(m, at + Vector2(0, 14.0 * maxf(zoom, 0.6)), a)


func _draw_at_edge(m: Dictionary, ground: Vector2, room: Rect2, color: Color, a: float) -> void:
	var mid := room.get_center()
	var way := ground - mid
	var k := minf((room.size.x / 2.0) / maxf(absf(way.x), 0.01), (room.size.y / 2.0) / maxf(absf(way.y), 0.01))
	var at := (mid + way * k).round()
	var dir := way.normalized()
	var beat := roundf(sin(float(m["age"]) * 6.0))
	_plate(at, m, color, a)
	var tip := at + dir * (16.0 + beat)
	var side := dir.orthogonal() * 4.0
	draw_colored_polygon(PackedVector2Array([tip, tip - dir * 6.0 + side, tip - dir * 6.0 - side]), Color(color, a))
	_name(m, at + Vector2(0, 19), a)


## The picture on a dark plate with an edge of its colour; `at` its middle.
func _plate(at: Vector2, m: Dictionary, color: Color, a: float) -> void:
	var r := Rect2((at - Vector2(9, 9)).round(), Vector2(18, 18))
	draw_rect(r.grow(-1), Color(0.08, 0.065, 0.05, 0.92 * a))
	draw_rect(Rect2(r.position + Vector2(1, 0), Vector2(16, 1)), Color(color, a))
	draw_rect(Rect2(r.position + Vector2(1, 17), Vector2(16, 1)), Color(color, a))
	draw_rect(Rect2(r.position + Vector2(0, 1), Vector2(1, 16)), Color(color, a))
	draw_rect(Rect2(r.position + Vector2(17, 1), Vector2(1, 16)), Color(color, a))
	SpeechBubble.picture(self, "p_" + String(KINDS[m["kind"]][0]), r.position + Vector2(4, 4), a)


func _name(m: Dictionary, at: Vector2, a: float) -> void:
	if not Coop.active():
		return
	var w := ChatBox.FONT.get_string_size(m["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
	var to := (at - Vector2(w / 2.0, 0)).round()
	draw_string_outline(ChatBox.FONT, to, m["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, 10, 3, Color(0, 0, 0, 0.8 * a))
	draw_string(ChatBox.FONT, to, m["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(m["color"] as Color, a))


## Flat on the ground.
func _ring(at: Vector2, radius: float, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 25:
		points.append(at + Vector2(cos(TAU * i / 24.0), sin(TAU * i / 24.0) * 0.5) * radius)
	draw_polyline(points, Color(0, 0, 0, color.a * 0.5), 3.0)
	draw_polyline(points, color, 1.5)


## On the minimap and the world map.
static func draw_dot(ci: CanvasItem, at: Vector2, m: Dictionary) -> void:
	var a := _shown(m)
	var color: Color = KINDS[m["kind"]][2]
	var t := fposmod(float(m["age"]) * 1.2, 1.0)
	ci.draw_arc(at, 3.0 + 7.0 * t, 0.0, TAU, 20, Color(color, a * (1.0 - t)), 1.0)
	ci.draw_rect(Rect2(at - Vector2(3, 3), Vector2(6, 6)), Color(0, 0, 0, 0.8 * a))
	ci.draw_rect(Rect2(at - Vector2(2, 2), Vector2(4, 4)), Color(color, a))


# ---------------------------------------------------------------- the wheel

func _draw_wheel() -> void:
	var grown := clampf((_held - HOLD) / 0.08 + 0.6, 0.6, 1.0) if _pull.length() < PULL else 1.0
	var at := _pressed_at.clamp(Vector2(OUTER + 4, OUTER + 4), size - Vector2(OUTER + 4, OUTER + 4)).round()
	var on := chosen()
	var step := TAU / KINDS.size()
	_wheel.draw_circle(at, (OUTER + 3) * grown, Color(0.05, 0.035, 0.025, 0.9))
	for i in KINDS.size():
		var from := i * step - PI / 2.0 - step / 2.0
		var slice := PackedVector2Array()
		for k in 9:
			slice.append(at + Vector2.from_angle(from + step * k / 8.0) * OUTER * grown)
		for k in 9:
			slice.append(at + Vector2.from_angle(from + step * (8 - k) / 8.0) * INNER * grown)
		var wood := Color("3a281a") if i % 2 == 0 else Color("30211a")
		_wheel.draw_colored_polygon(slice, Color(wood.lerp(KINDS[i][2], 0.38) if i == on else wood, 0.96))
	for i in KINDS.size():
		var line := Vector2.from_angle(i * step - PI / 2.0 - step / 2.0)
		_wheel.draw_line(at + line * INNER * grown, at + line * OUTER * grown, Color("8a6a38"), 1.0)
		var mid := at + Vector2.from_angle(i * step - PI / 2.0) * (INNER + OUTER) / 2.0 * grown * (1.05 if i == on else 1.0)
		SpeechBubble.picture(_wheel, "p_" + String(KINDS[i][0]), (mid - ICON / 2.0).round(), 1.0 if i == on or on < 0 else 0.85)
	_wheel.draw_arc(at, OUTER * grown, 0.0, TAU, 64, Color("b08d4e"), 1.5)
	_wheel.draw_arc(at, (OUTER + 3) * grown, 0.0, TAU, 64, Color("5c4526"), 1.0)
	_wheel.draw_circle(at, INNER * grown, Color("14100c"))
	_wheel.draw_arc(at, INNER * grown, 0.0, TAU, 40, Color("d9b566"), 1.5)
	# in the middle: what he would say
	var kind := on if on >= 0 else index_of(&"attack" if _target["what"] == &"monster" else &"look")
	var label: String = KINDS[kind][1]
	var parts := label.split(" ")
	var rows: Array[String] = [label]
	if parts.size() > 1 and ChatBox.FONT.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x > INNER * 1.6:
		rows = [" ".join(parts.slice(0, -1)), parts[-1]]
	for i in rows.size():
		var w := ChatBox.FONT.get_string_size(rows[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		_wheel.draw_string(ChatBox.FONT, at + Vector2(-w / 2.0, 4 + (i - (rows.size() - 1) / 2.0) * 10.0).round(), rows[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, KINDS[kind][2])
	var name_: String = _target["name"]
	if name_ != "": # whom it is about
		var say := words(kind, _target["what"], name_)
		var wide := ChatBox.FONT.get_string_size(say, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		var y := at.y + OUTER + 18.0 if at.y + OUTER + 22.0 < size.y else at.y - OUTER - 10.0
		_wheel.draw_rect(Rect2(at.x - wide / 2.0 - 5, y - 11, wide + 10, 15), Color(0.05, 0.035, 0.025, 0.9))
		_wheel.draw_string(ChatBox.FONT, Vector2(at.x - wide / 2.0, y).round(), say, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, UiFrame.CREAM_LIT)
