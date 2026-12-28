class_name Roof
extends Node2D
## The roof over one part of a house (Home makes one for every closed house by itself; docs/home.md): a long slope towards us, or a gable
## with its front to us. Everything lies on whole art pixels: slopes are cut in columns from the swatches of assets/art/home/roofs.png
## (tools/make_house_art.py). It stands at the foot of the house's front wall, so it covers whatever is inside. Home fades it when
## someone goes in or walks behind it.

const ART := preload("res://assets/art/home/roofs.png")
const MAP := "res://data/home/roofs.json"
const LAYER := 2 ## light_mask: lamps indoors don't shine on it, those outside do
const STUFFS: Array[StringName] = [&"thatch", &"shingle", &"board"]
const EAVES := 7.0 ## px the eaves hang below the wall's top
const SIDE := 6.0 ## and out to the sides
const STEEP := 0.8
const DARK := Color("140c09")

static var _map: Dictionary = {}

var tiles: Rect2i ## walls included
var stuff: StringName = &"thatch"
var look: StringName = &"log" ## the walls'
var gable: bool = false
var porches: Array[Vector2] = [] ## [middle x, half width] of the little gables over doors
var dormers: PackedFloat32Array = PackedFloat32Array() ## their middles
var hearths: Array[Lamp] = [] ## a chimney over each, smoking while it burns
var ivy: Vector2 = Vector2(-1, 0) ## [x, which] where some climbs the wall (x < 0: none)
var ladder: float = -1.0 ## where one lies on the slope (x; < 0: none)
var joined_west: bool = false ## another roof goes on there
var joined_east: bool = false
var snowy: bool = false
var _smoke: Array[CPUParticles2D] = []
var _look_left: float = 0.0


static func pic(called: String) -> Rect2:
	if _map.is_empty():
		var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(MAP))
		for n: String in raw:
			_map[n] = Rect2(raw[n][0], raw[n][1], raw[n][2], raw[n][3])
	return _map[called]


func _ready() -> void:
	light_mask = LAYER
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	position = Vector2(tiles.position.x * 16, tiles.end.y * 16 - 0.35)
	for i in hearths.size():
		var p := CPUParticles2D.new()
		p.texture = load("res://assets/art/crafting/smoke_puff.png")
		p.amount = 9
		p.lifetime = 3.4
		p.preprocess = 3.0
		p.direction = Vector2(0.3, -1)
		p.spread = 10.0
		p.gravity = Vector2(3, -3)
		p.initial_velocity_min = 7.0
		p.initial_velocity_max = 11.0
		p.scale_amount_min = 0.6
		p.scale_amount_max = 1.2
		var fade := Gradient.new()
		fade.set_color(0, Color(0.62, 0.6, 0.58, 0.5))
		fade.set_color(1, Color(0.62, 0.6, 0.58, 0.0))
		p.color_ramp = fade
		p.position = _chimney_at(i) + Vector2(10, 1)
		add_child(p)
		_smoke.append(p)


func _process(delta: float) -> void:
	_look_left -= delta
	if _look_left > 0.0:
		return
	_look_left = 0.7
	var seasons := Seasons.of(get_tree())
	var white := seasons != null and seasons.snow() > 0.45
	if white != snowy:
		snowy = white
		queue_redraw()
	for i in _smoke.size():
		_smoke[i].emitting = is_instance_valid(hearths[i]) and hearths[i].is_lit()


## What it covers on the screen, in the world.
func covers() -> Rect2:
	var up := -top() + (rise() if gable else 0.0)
	return Rect2(position.x - SIDE, position.y - up, tiles.size.x * 16.0 + 2.0 * SIDE, up)


func top() -> float:
	return -tiles.size.y * 16.0 + (2.0 if gable else -12.0)


## How high a gable's peak stands over its eaves.
func rise() -> float:
	return clampf(roundf((tiles.size.x * 8.0 + SIDE) * STEEP), 12.0, 60.0)


func _eave() -> float:
	return -float(Home.WALL) + EAVES


func _chimney_at(i: int) -> Vector2:
	var x := clampf(hearths[i].global_position.x - tiles.position.x * 16.0, 14.0, tiles.size.x * 16.0 - 14.0)
	if gable:
		var mid := tiles.size.x * 8.0
		if absf(x - mid) < 20.0:
			x = mid + (22.0 if x >= mid else -22.0)
		return Vector2(roundf(x - 10.0), roundf(top() - rise() * (1.0 - absf(x - mid) / (mid + SIDE)) - 8.0))
	return Vector2(roundf(x - 10.0), top() - 14.0)


# ---------------------------------------------------------------- drawing

## A roof is hundreds of strips: they are laid on one picture once, and that is drawn (one draw call). Houses of the same plan share it.
static var _baked: Dictionary = {} # what it looks like -> [texture, its corner]
static var _sheet: Image
static var _shaded: Image # the sheet in the shade: a gable's far side
static var _inks: Dictionary = {}
var _canvas: Image
var _corner: Vector2


func _draw() -> void:
	var at: Array = []
	for i in hearths.size():
		at.append(_chimney_at(i))
	var key := str([tiles.size, stuff, look, gable, porches, dormers, at, ivy, ladder, joined_west, joined_east, snowy])
	if not _baked.has(key):
		if _baked.size() > 60:
			_baked.clear()
		_bake(key)
	draw_texture(_baked[key][0], _baked[key][1])


func _bake(key: String) -> void:
	if _sheet == null:
		_sheet = ART.get_image()
		_sheet.decompress()
		_sheet.convert(Image.FORMAT_RGBA8)
		_shaded = _sheet.duplicate()
		var bytes := _shaded.get_data()
		for i in range(0, bytes.size(), 4):
			bytes[i] = int(bytes[i] * 0.7)
			bytes[i + 1] = int(bytes[i + 1] * 0.66)
			bytes[i + 2] = int(bytes[i + 2] * 0.7)
		_shaded = Image.create_from_data(_sheet.get_width(), _sheet.get_height(), false, Image.FORMAT_RGBA8, bytes)
	_corner = Vector2(-14, roundf(top() - (rise() if gable else 0.0)) - 36.0)
	_canvas = Image.create(tiles.size.x * 16 + 28, int(4.0 - _corner.y), false, Image.FORMAT_RGBA8)
	_paint()
	_baked[key] = [ImageTexture.create_from_image(_canvas), _corner]
	_canvas = null


## A piece of the sheet, as large as it is there.
func _cut(to: Rect2, from: Rect2, tint: Color = Color.WHITE, flip: bool = false) -> void:
	var sheet := _sheet if tint == Color.WHITE else _shaded
	var src := Rect2i(from.position.round(), from.size.round())
	if flip:
		sheet = sheet.get_region(src)
		sheet.flip_x()
		src.position = Vector2i.ZERO
	_canvas.blend_rect(sheet, src, Vector2i((to.position - _corner).round()))


func _fill(where: Rect2, ink: Color) -> void:
	var at := Rect2i((where.position - _corner).round(), where.size.round())
	if at.size.x <= 0 or at.size.y <= 0:
		return
	if ink.a >= 1.0:
		_canvas.fill_rect(at, ink)
		return
	if not _inks.has(ink):
		var pot := Image.create(400, 260, false, Image.FORMAT_RGBA8)
		pot.fill(ink)
		_inks[ink] = pot
	_canvas.blend_rect(_inks[ink], Rect2i(Vector2i.ZERO, at.size), at.position)

func _tex(called: String) -> Rect2:
	return pic(called + ("_snow" if snowy else ""))


func _put(called: String, at: Vector2, tint: Color = Color.WHITE) -> void:
	var r := pic(called)
	_cut(Rect2(at.round(), r.size), r, tint)


func _paint() -> void:
	var w := tiles.size.x * 16.0
	if not joined_east: # its shadow falls to the east
		for i in 12:
			_fill(Rect2(w + i, roundf(top() + 14 + i), 1, roundf(-i * 0.67) - roundf(top() + 14 + i)), Color(0.02, 0.015, 0.03, 0.26))
	if look != &"": # the corners of the house
		if not joined_west:
			_put("post_" + look, Vector2(-3, -Home.WALL))
		if not joined_east:
			var r := pic("post_" + look)
			_cut(Rect2(w + 3 - r.size.x, -Home.WALL, r.size.x, r.size.y), r, Color.WHITE, true)
	if ivy.x >= 0.0:
		var r := pic("ivy_%d" % int(ivy.y))
		_put("ivy_%d" % int(ivy.y), Vector2(ivy.x, 2.0 - r.size.y))
	if gable:
		_draw_gable(w / 2.0, w / 2.0 + SIDE, _eave(), rise(), _eave() - top(), false)
	else:
		_draw_long(-0.0 if joined_west else -SIDE, w if joined_east else w + SIDE)
	for i in hearths.size():
		_put("chimney_daub" if look == &"daub" else "chimney", _chimney_at(i))


func _draw_long(x0: float, x1: float) -> void:
	var eave := _eave()
	var up := top()
	_fill(Rect2(0, eave, tiles.size.x * 16.0, 5), Color(0.02, 0.015, 0.01, 0.42)) # the eaves' shade on the wall
	var src := _tex(stuff)
	var y1 := eave
	while y1 > up:
		var h := minf(src.size.y, y1 - up)
		var x := x0
		while x < x1:
			var n := minf(src.size.x, x1 - x)
			_cut(Rect2(x, y1 - h, n, h), Rect2(src.position + Vector2(0, src.size.y - h), Vector2(n, h)))
			x += n
		y1 -= h
	_fill(Rect2(x0, up, x1 - x0, 14), Color(1, 0.95, 0.8, 0.07))
	_fill(Rect2(x0, eave - 22, x1 - x0, 20), Color(0.05, 0.02, 0.02, 0.12))
	var edge := _tex(String(stuff) + "_eave")
	var x := x0
	while x < x1:
		var n := minf(edge.size.x, x1 - x)
		_cut(Rect2(x, eave - 4, n, edge.size.y), Rect2(edge.position, Vector2(n, edge.size.y)))
		x += n
	for side: float in ([x0] if not joined_west else []) + ([x1 - 4.0] if not joined_east else []): # the boards along its ends
		_fill(Rect2(side - 1, up - 1, 6, eave - up + 5), DARK)
		_fill(Rect2(side, up, 4, eave - up + 3), Color("5c4a3c"))
		_fill(Rect2(side, up, 1, eave - up + 3), Color("86705c"))
		_fill(Rect2(side + 3, up, 1, eave - up + 3), Color("332820"))
		if snowy:
			_fill(Rect2(side, up, 2, eave - up), Color("dfe6ec"))
	_ridge_pole(x0 - (0.0 if joined_west else 3.0), x1 + (0.0 if joined_east else 3.0), up - 3.0)
	if ladder >= 0.0: # left there since somebody mended it
		_put("ladder", Vector2(ladder, eave - 47.0))
	for d in dormers:
		var foot := roundf(lerpf(up, eave, 0.62))
		var named := "dormer_%s%s" % [stuff, "_snow" if snowy else ""]
		var r := pic(named)
		for i in 9: # its shade on the slope, and where it meets it
			_fill(Rect2(d + r.size.x / 2.0 - 3.0, foot - 3.0 - i, 9.0 - i, 1), Color(0.02, 0.01, 0.02, 0.35))
		_fill(Rect2(d - r.size.x / 2.0 + 2.0, foot - 1.0, r.size.x - 4.0, 3), Color(0.02, 0.01, 0.02, 0.45))
		_put(named, Vector2(d - r.size.x / 2.0, foot - r.size.y))
	for p in porches:
		_draw_gable(p.x, p.y, eave + 1.0, roundf(p.y * STEEP), minf(p.y * 0.9, eave - up - p.y * STEEP - 4.0), true)


func _ridge_pole(x0: float, x1: float, y: float) -> void:
	var r := pic("ridge")
	var x := x0
	while x < x1:
		var n := minf(r.size.x, x1 - x)
		_cut(Rect2(x, y, n, r.size.y), Rect2(r.position, Vector2(n, r.size.y)))
		x += n
	if snowy:
		_fill(Rect2(x0, y - 1, x1 - x0, 3), Color("f3f6f8"))


## A gable that shows us its front: `depth` px of roof behind it; `dies`: it runs into a slope behind (over doors, dormers).
func _draw_gable(middle: float, half: float, eave: float, high: float, depth: float, dies: bool) -> void:
	middle = roundf(middle)
	half = roundf(half)
	var boards := pic("gable_daub" if look == &"daub" and not dies else "gable")
	var src := _tex(String(stuff) + "_side")
	var wall_foot := eave + (7.0 if not dies or half > 18.0 else 3.0)
	for i in range(int(-half) + 4, int(half) - 4): # the boarded front
		var y := eave - roundf(high * (1.0 - absf(i + 0.5) / half))
		var n := wall_foot - y
		if n > 0.0:
			_cut(Rect2(middle + i, y, 1, n), Rect2(boards.position + Vector2(posmod(i, 224), 0), Vector2(1, n)))
			_fill(Rect2(middle + i, y + 4, 1, minf(5, n)), Color(0.02, 0.01, 0.01, 0.45))
	if not dies or half > 18.0: # the beam it stands on
		_fill(Rect2(middle - half + 5, wall_foot - 1, half * 2 - 10, 5), DARK)
		_fill(Rect2(middle - half + 5, wall_foot, half * 2 - 10, 3), Color("6b5544"))
		_fill(Rect2(middle - half + 5, wall_foot, half * 2 - 10, 1), Color("927a62"))
	if high > 44.0:
		_put("dormer", Vector2(middle - 8, eave - roundf(high * 0.5) - 8))
	elif high > 20.0:
		_put("vent", Vector2(middle - 5, eave - high * 0.42 - 3))
	var warm := stuff == &"thatch"
	for i in range(int(-half), int(half)):
		var far := absf(i + 0.5)
		var y := eave - roundf(high * (1.0 - far / half))
		var n := roundf(depth * (1.0 - far / half) if dies else depth)
		var tint := Color.WHITE if i < 0 else Color(0.7, 0.66, 0.7)
		if n > 0.0:
			var u := fposmod(floorf(far * 1.25), src.size.x)
			var v := maxf(src.size.y - n, 0.0)
			_cut(Rect2(middle + i, y - n, 1, n), Rect2(src.position + Vector2(u, v), Vector2(1, minf(n, src.size.y))), tint)
			if dies:
				_fill(Rect2(middle + i, y - n - 2, 1, 4), Color(0.03, 0.015, 0.01, 0.62)) # the valley
				if i < 0:
					_fill(Rect2(middle + i, y - n + 2, 1, maxf(n - 2, 0)), Color(1, 0.9, 0.7, 0.1))
			else:
				_fill(Rect2(middle + i, y - n - 1, 1, 1), DARK)
		if warm: # the thatch's cut edge
			_fill(Rect2(middle + i, y, 1, 5 - (i % 3 & 1)), Color("8a6231") * tint)
			_fill(Rect2(middle + i, y, 1, 1), (Color("f3f6f8") if snowy else Color("cfa25c")) * tint)
			_fill(Rect2(middle + i, y + 4 - (i % 3 & 1), 1, 2), Color("2a1a0c"))
		else:
			_fill(Rect2(middle + i, y - 1, 1, 6), DARK)
			_fill(Rect2(middle + i, y, 1, 4), Color("5c4a3c") * tint)
			_fill(Rect2(middle + i, y, 1, 1), (Color("f3f6f8") if snowy else Color("927a62")) * tint)
	if not dies:
		for side: float in [-half - 1.0, half]:
			_fill(Rect2(middle + side, eave - depth, 1, depth + 4), DARK)
	# the ridge
	var pole := pic("ridge_up")
	var back := eave - high - depth
	var y := back - 3.0
	var end := eave - high + 5.0
	var wide := 7.0 if half > 20.0 else 3.0
	while y < end:
		var n := minf(pole.size.y, end - y)
		_cut(Rect2(middle - floorf(wide / 2.0), y, wide, n), Rect2(pole.position, Vector2(wide, n)))
		y += n
	if half > 20.0:
		if snowy:
			_fill(Rect2(middle - 2, back - 3, 4, end - back - 2), Color("f3f6f8"))
		if warm and not dies:
			var c := back + 10.0
			while c < end - 14.0:
				_put("crossed", Vector2(middle - 8, c))
				c += 24.0
		_put("log_end", Vector2(middle - 4, end - 5))
