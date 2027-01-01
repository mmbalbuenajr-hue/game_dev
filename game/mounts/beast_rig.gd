class_name BeastRig
extends Node
## A beast put together out of its painted layers on its bones (BeastGait), in a little picture of its own: FINE times as fine as the world, brought down to
## the world's px by beast_stage.gdshader. Beast shows the left half (all of it) behind the rider and the right half (head and neck) before him. docs/mounts.md

const FINE := 4.0
const CELL := Vector2i(104, 96) ## px of the world
const FEET := Vector2(52, 78)
const DEEP := 0.4
const HIGH := 0.88
const WAYS := {&"south": Vector2(0, 1), &"south_east": Vector2(0.7071, 0.7071), &"east": Vector2(1, 0), &"north_east": Vector2(0.7071, -0.7071), &"north": Vector2(0, -1)}
const BONE := {"fn": 6, "ff": 9, "hn": 12, "hf": 15}
const SKIN := preload("res://game/mounts/beast_skin.gdshader")
const STAGE := preload("res://game/mounts/beast_stage.gdshader")

static var _books: Dictionary = {} ## id -> {"sheet", "views": {view: {"all": ArrayMesh, "front": ArrayMesh, "shift", ...joints}}}

var cell := CELL ## its picture (GriffinRig: larger, for the wings)
var feet_at := FEET
var gait: BeastGait
var seat := Vector2.ZERO ## where the saddle is now, px from its feet on the screen
var ball: float = 0.0 ## rad: rolled up (the hedgehog), so far round; `balled` 0..1
var balled: float = 0.0

var _book: Dictionary
var _leap: Dictionary = {} ## the frog's other picture
var _view: Dictionary
var _way := Vector2.RIGHT
var _inner: SubViewport
var _outer: SubViewport
var _whole: Node2D
var _front: Node2D
var _skins: Array[ShaderMaterial] = []
var _bx := PackedVector3Array()
var _by := PackedVector3Array()
var _ball: Texture2D


static func book(id: StringName) -> Dictionary:
	if _books.has(id):
		return _books[id]
	var wild := WildMoves.BODIES.has(String(id).trim_suffix("_leap"))
	var d: Dictionary = (load(("res://data/monsters/wild/%s.json" if wild else "res://data/mounts/beasts/%s.json") % id) as JSON).data
	var b := {"sheet": load(("res://assets/art/monsters/wild/%s.png" if wild else "res://assets/art/mounts/beasts/%s.png") % id), "views": {}}
	for v: String in d["views"]:
		var q: Dictionary = d["views"][v]
		var o := {"legs": {}, "neck": _v(q["neck"]), "poll": _v(q["poll"]), "seat": _v(q["seat"]) / FINE, "tail": [], "shift": Vector2.ZERO}
		for l: String in q["legs"]:
			o["legs"][l] = (q["legs"][l] as Array).map(func(p: Array) -> Vector2: return _v(p))
		for p: Array in q["tail"]:
			(o["tail"] as Array).append(_v(p))
		o["all"] = _net(q["parts"], q["order"], b["sheet"])
		if q.has("front"):
			o["front"] = _net(q["parts"], ["body"], b["sheet"])
			o["shift"] = Vector2(q["front"][0], q["front"][1])
		b["views"][StringName(v)] = o
	_books[id] = b
	return b


static func _v(p: Array) -> Vector2:
	return Vector2(p[0], p[1]) * FINE


static func _net(parts: Dictionary, order: Array, sheet: Texture2D) -> ArrayMesh:
	var points := PackedVector2Array()
	var uvs := PackedVector2Array()
	var pulls := PackedColorArray()
	var tris := PackedInt32Array()
	var size := sheet.get_size()
	for name: String in order:
		var q: Dictionary = parts[name]
		var first := points.size()
		var pos: Array = q["pos"]
		var uv: Array = q["uv"]
		for i in pos.size() / 2:
			points.append(Vector2(pos[i * 2], pos[i * 2 + 1]))
			uvs.append(Vector2(uv[i * 2], uv[i * 2 + 1]) / size)
			pulls.append(Color8(int(q["a"][i]), int(q["b"][i]), int(q["w"][i])))
		for i: float in q["tri"]:
			tris.append(first + int(i))
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = points
	a[Mesh.ARRAY_TEX_UV] = uvs
	a[Mesh.ARRAY_COLOR] = pulls
	a[Mesh.ARRAY_INDEX] = tris
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


func _init(id: StringName) -> void:
	name = "Rig"
	_book = book(id)
	if ResourceLoader.exists("res://data/mounts/beasts/%s_leap.json" % id) or ResourceLoader.exists("res://data/monsters/wild/%s_leap.json" % id):
		_leap = book(StringName("%s_leap" % id))
	if ResourceLoader.exists("res://assets/art/mounts/beasts/%s_ball.png" % id):
		_ball = load("res://assets/art/mounts/beasts/%s_ball.png" % id)
	var legs: Dictionary = _book["views"][&"east"]["legs"]
	gait = BeastGait.new(id if BeastGait.KINDS.has(id) else &"wolf", -float(legs["fn"][0].y) / FINE if legs.has("fn") else 12.0)
	_bx.resize(18)
	_by.resize(18)


func _ready() -> void:
	_inner = _stage(cell * Vector2i(2, 1) * int(FINE))
	_outer = _stage(cell * Vector2i(2, 1))
	for i in 2:
		var skin := ShaderMaterial.new()
		skin.shader = SKIN
		_skins.append(skin)
		var n := Node2D.new()
		n.material = skin
		n.position = (feet_at + Vector2(cell.x * i, 0)) * FINE
		n.draw.connect(_draw_part.bind(n, i))
		_inner.add_child(n)
		if i == 0:
			_whole = n
		else:
			_front = n
	var down := Sprite2D.new()
	down.texture = _inner.get_texture()
	down.centered = false
	down.scale = Vector2.ONE / FINE
	down.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var look := ShaderMaterial.new()
	look.shader = STAGE
	look.set_shader_parameter("half_wide", cell.x * FINE)
	down.material = look
	_outer.add_child(down)


func _stage(size: Vector2i) -> SubViewport:
	var v := SubViewport.new()
	v.size = size
	v.transparent_bg = true
	v.disable_3d = true
	v.gui_disable_input = true
	v.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	v.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR
	v.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(v)
	return v


func picture() -> Texture2D:
	return _outer.get_texture()


static func on_screen(p: Vector3, way: Vector2) -> Vector2:
	return Vector2(p.y * way.x - p.x * way.y, DEEP * (p.x * way.x + p.y * way.y) - HIGH * p.z)


## Pose and paint it as `gait` holds it now, seen from `facing` (south .. north, the eastern ones; the west is their mirror). `leaping`: the frog in the air.
func show_now(facing: StringName, leaping: bool = false) -> void:
	_view = (_leap if leaping and not _leap.is_empty() else _book)["views"][facing]
	_way = WAYS[facing]
	_pose()
	if balled > 0.5 and _ball:
		seat = Vector2(0.0, -float(_ball.get_height()) / FINE + 2.0)
	for s in _skins:
		s.set_shader_parameter("bx", _bx)
		s.set_shader_parameter("by", _by)
	_skins[1].set_shader_parameter("shift", _view["shift"])
	_whole.queue_redraw()
	_front.queue_redraw()
	_inner.render_target_update_mode = SubViewport.UPDATE_ONCE
	_outer.render_target_update_mode = SubViewport.UPDATE_ONCE


func _draw_part(on: Node2D, i: int) -> void:
	if _view.is_empty():
		return
	if balled > 0.5 and _ball:
		on.material = null
		if i == 0:
			var r := _ball.get_height() / 2.0
			var side := absf(_way.x) > 0.3
			on.draw_set_transform(Vector2(0, -r + 3.0), ball * (1.0 if side else 0.0), Vector2.ONE)
			on.draw_texture_rect_region(_ball, Rect2(-r, -r, r * 2.0, r * 2.0), Rect2(0.0 if side else r * 2.0, 0, r * 2.0, r * 2.0))
			on.draw_set_transform(Vector2.ZERO)
		return
	on.material = _skins[i]
	if i == 0:
		on.draw_mesh(_view["all"], _sheet())
	elif _view.has("front"):
		on.draw_mesh(_view["front"], _sheet())


func _sheet() -> Texture2D:
	return (_leap if not _leap.is_empty() and _view == _leap["views"].get(_view_name(), null) else _book)["sheet"]


func _view_name() -> StringName:
	for w: StringName in WAYS:
		if WAYS[w] == _way:
			return w
	return &"east"


func _bone(i: int, t: Transform2D) -> void:
	_bx[i] = Vector3(t.x.x, t.y.x, t.origin.x)
	_by[i] = Vector3(t.x.y, t.y.y, t.origin.y)


func _seen(p: Vector3) -> Vector2:
	return on_screen(p, _way) * FINE


## The way that lays the line a-b on the line to-on, longer or shorter along it, as thick as before.
static func _along(a: Vector2, b: Vector2, to: Vector2, on: Vector2) -> Transform2D:
	var was := b - a
	var now := on - to
	if was.length() < 0.5 or now.length() < 0.5:
		return Transform2D(0.0, to - a)
	return Transform2D(now.angle(), to) * Transform2D().scaled(Vector2(clampf(now.length() / was.length(), 0.35, 1.5), 1.0)) * Transform2D(-was.angle(), Vector2.ZERO) * Transform2D(0.0, -a)


func _pose() -> void:
	var g := gait
	var rump := _seen(g.rump)
	var chest := _seen(g.chest)
	_bone(0, Transform2D(0.0, rump))
	_bone(1, Transform2D(0.0, chest))
	seat = (_view["seat"] as Vector2) + (rump + chest) / 2.0 / FINE
	# neck and head: turned in the plane it stands in
	var east: Dictionary = _book["views"][&"east"]
	var nb: Vector2 = _view["neck"]
	var hd: Vector2 = _view["poll"]
	var long: Vector2 = east["poll"] - east["neck"]
	var solid := Vector3(0, long.x, -long.y / HIGH) / FINE
	var c := cos(g.neck)
	var s := sin(g.neck)
	var held := Vector3(g.turn, solid.y * c - solid.z * s, solid.z * c + solid.y * s)
	var poll := hd + chest + _seen(held - solid)
	_bone(2, _along(nb, hd, nb + chest, poll) if nb.distance_to(hd) > 40.0 else Transform2D(0.0, (chest + poll - hd) / 2.0))
	_bone(3, Transform2D(g.head * _way.x, poll + Vector2(0, g.head * 7.0 * absf(_way.y))) * Transform2D(0.0, -hd))
	# the tail
	var tail: Array = _view["tail"]
	if tail.is_empty():
		_bone(4, Transform2D(0.0, rump))
		_bone(5, Transform2D(0.0, rump))
	else:
		var r: Vector2 = tail[0]
		var t: Vector2 = tail[1]
		var m := (r + t) / 2.0
		var off := _seen(g.tail)
		_bone(4, _along(r, m, r + rump, m + rump + off * 0.36))
		_bone(5, _along(m, t, m + rump + off * 0.36, t + rump + off))
	if not _view["legs"].has("hn"): # (what stands on the ground)
		_bone(12, Transform2D.IDENTITY)
	for l: String in _view["legs"]:
		_leg(l, _view["legs"][l], chest if l[0] == "f" else rump)


func _leg(l: String, p: Array, body: Vector2) -> void:
	var i: int = BONE[l]
	var hip: Vector2 = p[0] + body
	var ankle: Vector2 = p[2] + _seen(gait.feet[l])
	var a := (p[1] as Vector2).distance_to(p[0])
	var b := (p[2] as Vector2).distance_to(p[1])
	var line: Vector2 = ankle - hip
	if line.length() > (a + b) * 1.08: # no longer than a leg is
		ankle = hip + line.limit_length((a + b) * 1.08)
		line = ankle - hip
	# where the knee is: as it was painted, only turned and shortened (seen from before and behind) ..
	var was: Vector2 = p[2] - p[0]
	var k := line.length() / maxf(was.length(), 1.0)
	var knee: Vector2 = hip + ((p[1] as Vector2) - p[0]).rotated(was.angle_to(line)) * k
	# .. and bent like a leg (seen from the side)
	var side := absf(_way.x)
	if side > 0.1:
		var d := clampf(line.length(), absf(a - b) + 0.5, a + b - 0.05)
		var cut := (a * a - b * b + d * d) / (2.0 * d)
		var off := sqrt(maxf(a * a - cut * cut, 0.0))
		var way := line.normalized()
		var bent := was.cross((p[1] as Vector2) - p[0])
		var to := 1.0 if (l[0] == "f") else -1.0 # a front knee goes forward, a hock back
		if absf(bent) > 0.06 * was.length_squared():
			to = -signf(bent)
		knee = knee.lerp(hip + way * cut + Vector2(way.y, -way.x) * off * to, minf(side * 1.2, 1.0))
	var hang: float = gait.bend[l] * _way.x
	var toe: Vector2 = ankle + ((p[3] as Vector2) - p[2]).rotated(hang) * (1.0 - 0.3 * gait.bend[l] * absf(_way.y))
	_bone(i, _along(p[0], p[1], hip, knee))
	_bone(i + 1, _along(p[1], p[2], knee, ankle))
	_bone(i + 2, _along(p[2], p[3], ankle, toe))
