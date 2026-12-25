class_name FarmAnimal
extends Node2D
## One of a herd (Livestock) on its feet: it wanders about its pen, crops the grass or eats at the rack, lies down to chew, calls
## now and then, and goes under its roof for the night. Only to look at: what it is and gives is in the herd.
## Pictures: assets/art/animals/ (tools/make_animal_art.py), clips and cells in data/animals/sheets.json.

const SHEETS := "res://data/animals/sheets.json"
const ART := "res://assets/art/animals/%s.png"
const ROWS := {"s": 0, "se": 1, "e": 2, "ne": 3, "n": 4}
const VIEWS := ["e", "se", "s", "se", "e", "ne", "n", "ne"] ## by eighths of a turn from east, clockwise on the screen
enum Do { STAND, WALK, EAT, LIE, IN }

static var _info: Dictionary = {}

var farm: Livestock
var herd: Livestock.Herd
var index: int = 0
var doing: int = Do.STAND
var _path: Array[Vector2] = []
var _left: float = 0.0
var _t: float = 0.0
var _row: int = 2
var _flip: bool = false
var _homeward: bool = false
var _tex: Texture2D
var _sheet: String = ""
var _heart: float = 0.0
var _call: float = 0.0
var _hop: float = 0.0


func setup(of: Livestock, h: Livestock.Herd, i: int) -> void:
	farm = of
	herd = h
	index = i
	if _info.is_empty():
		_info = JSON.parse_string(FileAccess.get_file_as_string(SHEETS))


func beast() -> Dictionary:
	return herd.beasts[index] if index < herd.beasts.size() else {}


func _ready() -> void:
	add_to_group(&"farm_animal")
	_t = randf() * 4.0
	_call = randf_range(6.0, 40.0)
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if farm.bedtime():
		_go_in()
	else:
		var tiles := herd.ground.keys()
		var t: Vector2i = tiles[randi() % tiles.size()] if not tiles.is_empty() else herd.door
		for tries in 8:
			if tiles.is_empty() or not _crowded(t):
				break
			t = tiles[randi() % tiles.size()]
		position = _spot(t)
	_dress()


func _spot(t: Vector2i) -> Vector2:
	return Vector2(t * 16) + Vector2(randf_range(3, 13), randf_range(8, 14))


func _go_in() -> void:
	doing = Do.IN
	visible = false
	position = Vector2(herd.door * 16) + Vector2(8, 4)
	_left = randf_range(1.0, 14.0)


## The picture of what it is now: a lamb, shorn, its colour.
func _dress() -> void:
	var b := beast()
	if b.is_empty():
		return
	var look := herd.data.looks[int(b["look"]) % herd.data.looks.size()]
	var young := not herd.is_grown(b)
	if herd.data.fleece > 0.0:
		look = "woolly" if young or float(b["wool"]) >= herd.data.fleece * 0.6 else "shorn"
	if young and herd.data.id == &"chicken":
		look = herd.data.looks[0]
	var sheet := "%s_%s%s" % [herd.data.id, look, "_young" if young else ""]
	if sheet != _sheet:
		_sheet = sheet
		_tex = load(ART % sheet)


func _process(delta: float) -> void:
	_t += delta
	_heart = maxf(_heart - delta, 0.0)
	_hop = maxf(_hop - delta * 3.0, 0.0)
	_dress()
	if beast().is_empty():
		return
	if doing == Do.IN:
		_left -= delta if not farm.bedtime() else 0.0
		if _left <= 0.0:
			visible = true
			doing = Do.STAND
			_left = 0.3
		return
	if farm.bedtime() and not _homeward:
		_homeward = true
		_left = randf_range(0.0, 7.0)
		if doing == Do.WALK:
			doing = Do.STAND
	match doing:
		Do.WALK:
			_walk(delta)
		_:
			_left -= delta
			if _left <= 0.0:
				_next()
	_call -= delta
	if _call <= 0.0:
		_call = randf_range(22.0, 75.0)
		_say()
	queue_redraw()


func _next() -> void:
	if _homeward:
		if not farm.bedtime():
			_homeward = false
		elif not _way_to(herd.door):
			_go_in()
			_homeward = false
		return
	var r := randf()
	if r < 0.42:
		var tiles := herd.ground.keys()
		var here := Vector2i((position / 16.0).floor())
		for tries in 6:
			var t: Vector2i = tiles[randi() % tiles.size()] if not tiles.is_empty() else here
			if Vector2(t - here).length() < 6.0 and t != here and not _crowded(t) and _way_to(t):
				return
		_left = 2.0
	elif r < 0.74:
		doing = Do.EAT
		_left = randf_range(4.0, 11.0)
	elif r < 0.84 and herd.data.id != &"chicken":
		doing = Do.LIE
		_left = randf_range(10.0, 26.0)
	else:
		doing = Do.STAND
		_left = randf_range(1.5, 6.0)


## Does another stand there, or mean to?
func _crowded(t: Vector2i) -> bool:
	var at := Vector2(t * 16) + Vector2(8, 10)
	var room := herd.data.height * 1.1 + 4.0
	return herd.shown.any(func(o: FarmAnimal) -> bool: return o != self and o.visible and (o.position if o._path.is_empty() else o._path[-1]).distance_to(at) < room)


## A way over the pen's free tiles. False when there is none, or it is there already.
func _way_to(to: Vector2i) -> bool:
	var here := Vector2i((position / 16.0).floor())
	if here == to or not herd.ground.has(to):
		return false
	var came := {to: to}
	var next: Array[Vector2i] = [to]
	while not next.is_empty() and not came.has(here):
		var t: Vector2i = next.pop_front()
		for d: Vector2i in [Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP]:
			if not came.has(t + d) and (herd.ground.has(t + d) or t + d == here):
				came[t + d] = t
				next.append(t + d)
	if not came.has(here):
		return false
	_path.clear()
	var t := here
	while t != to:
		t = came[t]
		_path.append(_spot(t))
	doing = Do.WALK
	return true


func _walk(delta: float) -> void:
	if _path.is_empty():
		if _homeward and Vector2i((position / 16.0).floor()) == herd.door:
			_go_in()
			_homeward = false
			return
		doing = Do.STAND
		_left = randf_range(0.4, 2.5)
		return
	var to := _path[0] - position
	if to.length() < 1.0:
		_path.remove_at(0)
		return
	var young := not herd.is_grown(beast())
	position += to.normalized() * minf(herd.data.speed * (1.25 if young else 1.0) * (1.5 if _homeward else 1.0) * delta, to.length())
	_turn(to)


func _turn(to: Vector2) -> void:
	var eighth := posmod(roundi(to.angle() / (PI / 4.0)), 8)
	_row = ROWS[VIEWS[eighth]]
	_flip = eighth in [3, 4, 5]


## A hand on its neck: it looks up, and is glad.
func pat(by: Node2D) -> void:
	if doing != Do.LIE:
		doing = Do.STAND
		_path.clear()
		_turn(by.global_position - position)
	_left = maxf(_left, 2.2)
	_heart = 1.6
	_hop = 1.0
	_say()


func _say() -> void:
	var path := "res://assets/audio/sfx/%s.tres" % herd.data.call_sound
	if not visible or herd.data.call_sound == &"" or not ResourceLoader.exists(path):
		return
	var p := AudioStreamPlayer2D.new()
	p.stream = load(path)
	p.bus = &"SFX"
	p.max_distance = 340.0
	p.volume_db = -9.0
	p.pitch_scale = randf_range(0.94, 1.06) * (1.0 if herd.is_grown(beast()) else 1.5)
	p.finished.connect(p.queue_free)
	add_child(p)
	p.play()


func _draw() -> void:
	if _tex == null:
		return
	var kind: Dictionary = _info["kinds"][String(herd.data.id)]
	var cell := float(kind["cell"])
	var foot := Vector2(kind["foot"][0], kind["foot"][1])
	var clip: Array = _info["clips"][{Do.WALK: "walk", Do.EAT: "eat", Do.LIE: "lie"}.get(doing, "stand")]
	var pace := {Do.WALK: herd.data.speed * (0.62 if herd.data.id != &"chicken" else 0.7), Do.EAT: 2.6}.get(doing, 0.9) as float
	var frame := int(clip[0]) + int(_t * pace) % int(clip[1])
	var small := 1.0 if herd.is_grown(beast()) else 0.6
	var w := cell * 0.2 * small + 2.0
	draw_rect(Rect2(-w - 1, -2, w * 2 + 2, 3), Color(0, 0, 0, 0.16))
	draw_rect(Rect2(-w + 1, -3, w * 2 - 2, 5), Color(0, 0, 0, 0.16))
	var up := roundf(sin(_hop * PI) * 3.0)
	draw_set_transform(Vector2(0, -up), 0.0, Vector2(-1.0 if _flip else 1.0, 1.0))
	draw_texture_rect_region(_tex, Rect2(-foot, Vector2(cell, cell)), Rect2(frame * cell, _row * cell, cell, cell))
	draw_set_transform(Vector2.ZERO)
	if _heart > 0.0:
		heart(self, Vector2(-3, -herd.data.height * small - 9.0 - (1.6 - _heart) * 6.0).round(), minf(_heart * 2.0, 1.0))


static func heart(ci: CanvasItem, at: Vector2, alpha: float = 1.0, tint: Color = Color("d0443a")) -> void:
	for row: Array in [[0, 1, 2], [0, 4, 2], [1, 0, 7], [2, 0, 7], [3, 1, 5], [4, 2, 3], [5, 3, 1]]:
		ci.draw_rect(Rect2(at + Vector2(row[1], row[0]), Vector2(row[2], 1)), Color(tint, alpha))
	ci.draw_rect(Rect2(at + Vector2(1, 1), Vector2(2, 1)), Color(1, 0.75, 0.7, alpha))
