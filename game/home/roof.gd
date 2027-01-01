class_name Roof
extends Node2D
## The roof over one part of a house (Home makes one for every closed house by itself; docs/home.md): a long slope towards us, or a gable
## with its front to us. Everything lies on whole art pixels: slopes are cut in columns from the swatches of assets/art/home/roofs.png
## (tools/make_house_art.py). It stands at the foot of the house's front wall, so it covers whatever is inside. Home fades it when
## someone goes in or walks behind it.

const ART := preload("res://assets/art/home/roofs.png")
const MAP := "res://data/home/roofs.json"
const LAYER := 2 ## light_mask: lamps indoors don't shine on it, those outside do
const STUFFS: Array[StringName] = [&"thatch", &"shingle", &"board", &"grey", &"red", &"slab", &"turf"]
const EAVES := 7.0 ## px the eaves hang below the wall's top
const SIDE := 6.0 ## and out to the sides
const STEEP := 0.8
const STOREY := 30.0 ## px an upper floor stands
const DARK := Color("1a110c")
const NONE := Color(0, 0, 0, 0)
## How high a row of the covering is: its ends stick out row by row.
const ROW := {&"thatch": 2, &"turf": 2, &"board": 26, &"slab": 12}

static var _map: Dictionary = {}

var tiles: Rect2i ## walls included
var stuff: StringName = &"thatch"
var look: StringName = &"log" ## the walls'
var gable: bool = false
var upper: StringName = &"" ## the look of its upper floor (Loft Stairs in the house; &"": it has none)
var glow: float = 0.0: ## light behind the upper windows (Home.window_light)
	set(v):
		glow = v
		queue_redraw()
var porches: Array[Vector2] = [] ## [middle x, half width] of the little gables over doors
var dormers: PackedFloat32Array = PackedFloat32Array() ## their middles
var hearths: Array[Lamp] = [] ## a chimney over each, smoking while it burns
var ivy: Vector2 = Vector2(-1, 0) ## [x, which] where some climbs the wall (x < 0: none)
var gaps: Array[int] = [] ## tiles of its front wall that are broken out: it is dim behind them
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
	return -tiles.size.y * 16.0 + (2.0 if gable else -12.0) - _lift()


## An upper floor lifts the whole roof.
func _lift() -> float:
	return STOREY if upper != &"" else 0.0


## Where its upper windows are (top left corners).
func upper_windows() -> PackedVector2Array:
	var out := PackedVector2Array()
	if upper == &"":
		return out
	var w := tiles.size.x * 16.0
	var n := maxi(int(w / 46.0), 2)
	for i in n:
		out.append(Vector2(roundf(w * (i + 0.5) / n) - 7.0 + (_dice(i) % 5 - 2), -Home.WALL - STOREY + 12.0))
	return out


## A number of this roof's own: always the same for the same house.
func _dice(i: int) -> int:
	return absi(hash(tiles.position * 31 + Vector2i(i, i * 7)))


## How high a gable's peak stands over its eaves.
func rise() -> float:
	return clampf(roundf((tiles.size.x * 8.0 + SIDE) * STEEP), 12.0, 60.0)


func _eave() -> float:
	return -float(Home.WALL) + EAVES - _lift()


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
	var key := str([tiles.size, stuff, look, gable, porches, dormers, at, ivy, ladder, joined_west, joined_east, snowy, upper, tiles.position])
	if not _baked.has(key):
		if _baked.size() > 60:
			_baked.clear()
		_bake(key)
	for x in gaps:
		var l := x * 16.0
		draw_polygon(PackedVector2Array([Vector2(l, -Home.WALL), Vector2(l + 16, -Home.WALL), Vector2(l + 16, 0), Vector2(l, 0)]), PackedColorArray([Color(0.03, 0.02, 0.02, 0.85), Color(0.03, 0.02, 0.02, 0.85), Color(0.03, 0.02, 0.02, 0.3), Color(0.03, 0.02, 0.02, 0.3)]))
	draw_texture(_baked[key][0], _baked[key][1])
	if glow > 0.0:
		var r := pic("upwin_lit")
		for corner in upper_windows():
			draw_texture_rect_region(ART, Rect2(corner, r.size), r, Color(1.0 + glow * 1.5, 1.0 + glow * 1.3, 1.0 + glow, glow))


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
	_corner = Vector2(-14, roundf(top() - (rise() if gable else 0.0)) - 40.0)
	_canvas = Image.create(tiles.size.x * 16 + 28, int(4.0 - _corner.y), false, Image.FORMAT_RGBA8)
	_paint_front()
	var front := _canvas
	_canvas = Image.create(front.get_width(), front.get_height(), false, Image.FORMAT_RGBA8)
	_paint()
	front.blend_rect(_canvas, Rect2i(Vector2i.ZERO, _canvas.get_size()), Vector2i.ZERO)
	_canvas = front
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


## What of the house shows under the roof: its shadow, corners, ivy and the upper floor.
func _paint_front() -> void:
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
	if upper == &"":
		return
	var face := pic("upper_" + upper) # it juts out a little over the wall below
	var y := -Home.WALL - STOREY + 2.0
	var x := -2.0
	while x < w + 2.0:
		var n := minf(face.size.x, w + 2.0 - x)
		_cut(Rect2(x, y, n, face.size.y), Rect2(face.position, Vector2(n, face.size.y)))
		x += n
	_fill(Rect2(-2, y, 1, STOREY), DARK)
	_fill(Rect2(w + 1, y, 1, STOREY), DARK)
	_fill(Rect2(-3, y + STOREY - 1, w + 6, 5), DARK) # the beam under it, and the joists' ends
	_fill(Rect2(-3, y + STOREY, w + 6, 3), Color("6f5238"))
	_fill(Rect2(-3, y + STOREY, w + 6, 1), Color("9a7650"))
	_fill(Rect2(0, y + STOREY + 4, w, 4), Color(0.02, 0.015, 0.01, 0.4))
	for i in int(w / 13.0):
		var at := Vector2(5.0 + i * 13.0 + _dice(i) % 3, y + STOREY + 2)
		_fill(Rect2(at, Vector2(4, 5)), DARK)
		_fill(Rect2(at + Vector2(1, 1), Vector2(2, 3)), Color("8a6844"))
	for at in upper_windows():
		_put("upwin", at)


func _paint() -> void:
	var w := tiles.size.x * 16.0
	if gable:
		_draw_gable(w / 2.0, w / 2.0 + SIDE, _eave(), rise(), _eave() - top(), false)
		for i in hearths.size():
			_put("chimney_daub" if look in [&"daub", &"ochre"] else "chimney", _chimney_at(i))
	else:
		_draw_long(-0.0 if joined_west else -SIDE, w if joined_east else w + SIDE)


## How far the ridge has sunk at `x`: old rafters give, most in the middle, and never evenly.
func _sag(x: float) -> int:
	var w := tiles.size.x * 16.0
	var u := clampf(x / w, 0.0, 1.0)
	var deep := clampf(w / 46.0, 1.6, 4.6)
	var own := float(_dice(3) % 100) * 0.063
	return maxi(roundi(deep * sin(u * PI) + 0.9 * sin(x * 0.071 + own) + 0.6 * sin(x * 0.19 + own * 2.0)), 0)


## Everything between the ridge and the eaves sinks with it, less and less on the way down.
func _sink(x0: float, x1: float, up: float, eave: float) -> void:
	var from := _canvas.duplicate() as Image
	var a := int(up - _corner.y) - 12
	var b := int(eave - _corner.y) - 6
	for x in range(int(x0 - _corner.x) - 5, mini(int(x1 - _corner.x) + 5, _canvas.get_width())):
		var s := _sag(x + _corner.x)
		if s <= 0 or x < 0:
			continue
		_canvas.fill_rect(Rect2i(x, a, 1, b - a), NONE)
		var h := float(b - a - s) / (s + 1)
		var into := a + s
		var out := a
		for k in s + 1:
			var n := int(roundf((k + 1) * h)) - int(roundf(k * h))
			_canvas.blit_rect(from, Rect2i(x, out, 1, n), Vector2i(x, into))
			into += n
			out += n + 1 # (a row goes missing where it gives)


## Eats at a roof's straight side, row by row, and draws its dark line again. `way` 1: the west side, -1: the east side.
func _fray(edge: float, from: float, to: float, way: int) -> void:
	var tall: int = ROW.get(stuff, 13)
	var soft := stuff in [&"thatch", &"turf"]
	var y := from
	var i := 0
	var deep := 1
	while y < to:
		var n := minf(tall if soft else tall + _dice(i) % 3 - 1, to - y)
		deep = clampi(deep + _dice(i + 90) % 3 - 1, 0, 4) if soft else _dice(i + 40) % (3 if stuff == &"board" else 5)
		for k in (2 if not soft else 1): # a shingle's lower corner is worn
			var h := n - 2.0 if k == 0 and not soft else (2.0 if not soft else n)
			var d := deep + k
			_clear(Rect2(edge if way > 0 else edge - d, y, d, h))
			_fill(Rect2(edge + d if way > 0 else edge - d - 1, y, 1, h), DARK)
			if way < 0:
				_fill(Rect2(edge - d - 4, y, 3, h), Color(0.05, 0.02, 0.02, 0.22))
			y += h
		i += 1


func _clear(where: Rect2) -> void:
	var at := Rect2i((where.position - _corner).round(), where.size.round())
	if at.size.x > 0 and at.size.y > 0:
		_canvas.fill_rect(at, NONE)


## The covering's topmost row where no pole lies on it: stones, or grass.
func _crest(x0: float, x1: float, up: float) -> void:
	var x := x0
	var i := 0
	while x < x1:
		var n := minf(2 + _dice(i) % 2 if stuff == &"turf" else 7 + _dice(i) % 8, x1 - x)
		var h := float(_dice(i + 20) % 4)
		_clear(Rect2(x, up - 1, n, 1 + h))
		_fill(Rect2(x, up + h - 1, n, 1), DARK)
		if stuff != &"turf":
			_fill(Rect2(x, up + h, n - 1, 1), Color(1, 0.97, 0.88, 0.45))
			_fill(Rect2(x + n - 1, up + h, 1, 5), Color(0.05, 0.03, 0.02, 0.6))
		x += n
		i += 1


func _draw_long(x0: float, x1: float) -> void:
	var eave := _eave()
	var up := top()
	_fill(Rect2(0, eave + 2, tiles.size.x * 16.0, 6), Color(0.02, 0.015, 0.01, 0.42)) # the eaves' shade on the wall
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
	var plain := stuff in [&"slab", &"turf"]
	if plain:
		_crest(x0, x1, up)
	if not joined_west:
		_fray(x0, up - 2, eave + 8, 1)
	if not joined_east:
		_fray(x1, up - 2, eave + 8, -1)
	if not plain or snowy:
		_ridge_pole(x0 - (0.0 if joined_west else 3.0), x1 + (0.0 if joined_east else 3.0), up - 3.0)
	_sink(x0, x1, up, eave)
	if ladder >= 0.0: # left there since somebody mended it
		_put("ladder", Vector2(ladder, eave - 47.0 + _sag(ladder) * 0.4))
	for d in dormers:
		var foot := roundf(lerpf(up, eave, 0.62)) + roundf(_sag(d) * 0.4)
		var named := "dormer_%s%s" % [stuff, "_snow" if snowy else ""]
		var r := pic(named)
		for i in 9: # its shade on the slope, and where it meets it
			_fill(Rect2(d + r.size.x / 2.0 - 3.0, foot - 3.0 - i, 9.0 - i, 1), Color(0.02, 0.01, 0.02, 0.35))
		_fill(Rect2(d - r.size.x / 2.0 + 2.0, foot - 1.0, r.size.x - 4.0, 3), Color(0.02, 0.01, 0.02, 0.45))
		_put(named, Vector2(d - r.size.x / 2.0, foot - r.size.y))
	for p in porches:
		_draw_gable(p.x, p.y, eave + 1.0, roundf(p.y * STEEP), minf(p.y * 0.9, eave - up - p.y * STEEP - 4.0), true)
	for i in hearths.size():
		var at := _chimney_at(i)
		_put("chimney_daub" if look in [&"daub", &"ochre"] else "chimney", at + Vector2(0, _sag(at.x + 10.0)))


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
	var boards := pic(("gable_ochre" if &"ochre" in [look, upper] else "gable_daub") if (look in [&"daub", &"ochre"] or upper in [&"daub", &"ochre"]) and not dies else "gable")
	var src := _tex(String(stuff) + "_side")
	var wall_foot := eave + (7.0 if not dies or half > 18.0 else 3.0)
	for i in range(int(-half) + 4, int(half) - 4): # the boarded front
		var y := eave - roundf(high * (1.0 - absf(i + 0.5) / half)) + _bend(i, dies)
		var n := wall_foot - y
		if n > 0.0:
			_cut(Rect2(middle + i, y, 1, n), Rect2(boards.position + Vector2(posmod(i, 224), 0), Vector2(1, n)))
			_fill(Rect2(middle + i, y + 4, 1, minf(5, n)), Color(0.02, 0.01, 0.01, 0.45))
	if not dies or half > 18.0: # the beam it stands on
		_fill(Rect2(middle - half + 5, wall_foot - 1, half * 2 - 10, 5), DARK)
		_fill(Rect2(middle - half + 5, wall_foot, half * 2 - 10, 3), Color("6f5238"))
		_fill(Rect2(middle - half + 5, wall_foot, half * 2 - 10, 1), Color("a27c54"))
	if high > 44.0:
		_put("dormer", Vector2(middle - 8, eave - roundf(high * 0.5) - 8))
	elif high > 20.0:
		_put("vent", Vector2(middle - 5, eave - high * 0.42 - 3))
	var warm := stuff in [&"thatch", &"turf"]
	for i in range(int(-half), int(half)):
		var far := absf(i + 0.5)
		var y := eave - roundf(high * (1.0 - far / half)) + _bend(i, dies)
		var n := roundf(depth * (1.0 - far / half) if dies else depth - float(_dice(floori(i / (2.0 if warm else 5.0))) % 4))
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
			var hang := 5.0 + float(_dice(i + 300) % 4) - 1.0
			_fill(Rect2(middle + i, y, 1, hang), Color("9a6f38" if stuff == &"thatch" else "5c5a2c") * tint)
			_fill(Rect2(middle + i, y, 1, 1), (Color("f3f6f8") if snowy else Color("dcae66" if stuff == &"thatch" else "8f9048")) * tint)
			_fill(Rect2(middle + i, y + hang - 1.0, 1, 2), Color("2a1a0c"))
		else:
			_fill(Rect2(middle + i, y - 1, 1, 6), DARK)
			_fill(Rect2(middle + i, y, 1, 4), Color("6f5238") * tint)
			_fill(Rect2(middle + i, y, 1, 1), (Color("f3f6f8") if snowy else Color("a27c54")) * tint)
	if not dies:
		_fray(middle - half, eave - depth - 2, eave + 9, 1)
		_fray(middle + half, eave - depth - 2, eave + 9, -1)
	# the ridge
	var pole := pic("ridge_up")
	var back := eave - high - depth
	var y := back - 3.0
	var end := eave - high + 5.0
	var wide := 7.0 if half > 20.0 else 3.0
	while y < end: # no pole is quite straight
		var n := minf(5.0, end - y)
		var lean := 0.0 if dies else roundf(1.3 * sin(y * 0.055 + float(_dice(5) % 7)))
		_cut(Rect2(middle - floorf(wide / 2.0) + lean, y, wide, n), Rect2(pole.position + Vector2(0, fposmod(y, 58.0)), Vector2(wide, n)))
		if snowy and half > 20.0:
			_fill(Rect2(middle - 2 + lean, y, 4, n), Color("f3f6f8"))
		y += n
	if half > 20.0:
		if stuff == &"thatch" and not dies:
			var c := back + 10.0
			while c < end - 14.0:
				_put("crossed", Vector2(middle - 8, c))
				c += 24.0
		_put("log_end", Vector2(middle - 4, end - 5))


## A gable's slope isn't ruled: it waves, and steps where a shingle lies higher than the next.
func _bend(i: int, small: bool) -> float:
	if small:
		return float(_dice(floori(i / 4.0) + 60) % 2)
	var own := float(_dice(8) % 60) * 0.1
	return roundf(1.4 * sin(i * 0.13 + own) + 0.8 * sin(i * 0.31 + own)) + float(_dice(floori(i / 5.0) + 60) % 2)
