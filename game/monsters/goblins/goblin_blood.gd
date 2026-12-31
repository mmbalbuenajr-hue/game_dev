class_name GoblinBlood
extends Node2D
## A monster falls: it bursts (Manny: "more, and longer"). Three spurts one after the other the way the blow went, a fine mist, some heavy gobs; what comes down
## makes splashes with streaks, and a pool spreads under the body. The marks stay on the ground for `STAYS` seconds, darken as they dry, and go sooner in rain.
## Only small crisp pixels, all gone from the air within a second, so that nobody is hidden. This node is what flies; the marks are a `Stain`, one picture
## each, flat on the ground under everybody.

const STAYS := 60.0
const FADES := 10.0
const RAIN := 3.0 ## how much faster they go in the heaviest rain
const TONES: Array[Color] = [Color("8f1a17"), Color("6e1210"), Color("b02a22"), Color("4c0c0c")]
## What others have in them instead: bones have splinters, spiders something pale green, trees sap, ghosts nothing but light.
const KINDS := {&"blood": TONES, &"bone": [Color("e2d6b4"), Color("c2b48e"), Color("8f8262"), Color("5a5040")], &"rot": [Color("5a5a34"), Color("40452a"), Color("6a4a40"), Color("2c2a20")],
	&"ichor": [Color("b8c85a"), Color("8a9a3c"), Color("d8e08a"), Color("4c5a24")], &"sap": [Color("c88a30"), Color("8a5a24"), Color("6a7a34"), Color("3c2a18")],
	&"light": [Color("d8f0ff"), Color("9cd0f0"), Color("6aa0d0"), Color("a8e0ff")], &"troll": [Color("5a7a34"), Color("3c5a28"), Color("7a9a44"), Color("243818")], &"murk": [Color("3a5a50"), Color("274038"), Color("5a7a5c"), Color("8f2a22")]}
const DRY: Array[StringName] = [&"bone", &"light"] ## these leave no pool
const MOST := 40 ## marks at a time
const FULL := 14 ## so many bursts in the air: any more are smaller
const SPURTS: Array[float] = [0.0, 0.07, 0.16]

static var _all: Array[Stain] = []
static var _air: int = 0

var _drops: Array[Array] = [] # [where, speed, height, its speed, size, color, landed, wait]
var _mist: Array[Array] = [] # [where, speed, size, color, life]
var _t: float = 0.0
var _stain: Stain


## How many marks lie about.
static func marks() -> int:
	_all = _all.filter(func(o: Variant) -> bool: return is_instance_valid(o))
	return _all.size()


static func spill(world: Node, at: Vector2, way: Vector2, much: float = 1.0, kind: StringName = &"blood") -> void:
	if world == null or not world.is_inside_tree():
		return
	var b := GoblinBlood.new()
	b.position = at + Vector2(0, -1) # (under the feet of whoever stands there)
	b.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var dice := RandomNumberGenerator.new() # (its own: looks must not touch the game's dice)
	dice.randomize()
	var tones: Array = KINDS.get(kind, TONES)
	var big := clampf(much, 0.5, 2.2)
	for i in int((120 if _air < FULL else 40) * big):
		var wait := SPURTS[i % SPURTS.size()]
		var gob := i % 7 == 0
		var to := way.rotated(dice.randfn(0.0, 0.5)) * dice.randf_range(18.0, 140.0) if i % 4 else Vector2.from_angle(dice.randf() * TAU) * dice.randf_range(14.0, 82.0)
		if gob:
			to *= 0.6
		b._drops.append([Vector2(dice.randf_range(-4, 4), dice.randf_range(-1.5, 1.5)), to * Vector2(1.0, 0.65), dice.randf_range(8.0, 17.0) * big, dice.randf_range(24.0, 118.0),
			3 if gob else 2 if dice.randf() < 0.55 else 1, tones[dice.randi() % tones.size()], false, wait + dice.randf() * 0.04])
	for i in int(18 * big):
		b._mist.append([Vector2(dice.randf_range(-4, 4), dice.randf_range(-16, -7) * big), (way * dice.randf_range(4.0, 46.0) + Vector2.from_angle(dice.randf() * TAU) * 14.0) * Vector2(1.0, 0.7),
			dice.randi_range(2, 3), tones[dice.randi() % tones.size()], dice.randf_range(0.22, 0.5)])
	world.add_child(b)
	_air += 1
	var marks_ := Stain.new()
	marks_.lay(tones, 0.0 if kind in DRY else big, way, dice.randi())
	marks_.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var ground := world.get_tree().get_first_node_in_group(&"footprints") # (flat, under everybody's feet)
	(ground if ground else world).add_child(marks_)
	marks_.global_position = b.global_position.round()
	b._stain = marks_
	marks()
	_all.append(marks_)
	if _all.size() > MOST:
		(_all.pop_front() as Stain).hurry()


func _exit_tree() -> void:
	_air = maxi(_air - 1, 0)


func _process(delta: float) -> void:
	_t += delta
	var flying := false
	for d in _drops:
		if d[6]:
			continue
		flying = true
		d[7] = float(d[7]) - delta
		if float(d[7]) > 0.0:
			continue
		d[3] = float(d[3]) - 260.0 * delta
		d[2] = float(d[2]) + float(d[3]) * delta
		d[0] = (d[0] as Vector2) + (d[1] as Vector2) * delta
		if float(d[2]) <= 0.0:
			d[6] = true
			if is_instance_valid(_stain):
				_stain.splash(d[0], d[1], int(d[4]), d[5])
	for m in _mist:
		m[0] = (m[0] as Vector2) + (m[1] as Vector2) * delta
		m[1] = (m[1] as Vector2) * maxf(1.0 - 4.0 * delta, 0.0)
		flying = flying or _t < float(m[4])
	if not flying:
		queue_free()
	queue_redraw()


func _draw() -> void:
	for m in _mist:
		var left := 1.0 - _t / float(m[4])
		if left > 0.0:
			var wide := float(m[2])
			draw_rect(Rect2((m[0] as Vector2).round(), Vector2(wide, wide)), Color(m[3] as Color, 0.42 * left))
	for d in _drops:
		if d[6] or float(d[7]) > 0.0:
			continue
		var at := d[0] as Vector2
		var big := float(d[4])
		var c := d[5] as Color
		var p := (at - Vector2(0, float(d[2]))).round()
		draw_rect(Rect2(p, Vector2(big, big)), c)
		if big > 2.0:
			draw_rect(Rect2(p, Vector2.ONE), c.lightened(0.25)) # wet
		for k in (2 if big > 1.0 else 1):
			var ago := 0.025 * (k + 1)
			var tail := ((at - (d[1] as Vector2) * ago) - Vector2(0, float(d[2]) - float(d[3]) * ago)).round()
			if tail != p:
				draw_rect(Rect2(tail, Vector2.ONE), Color(c, 0.7 - 0.25 * k))


## What lies on the ground after it: one small picture, painted pixel by pixel while drops land and the pool spreads, then left alone.
class Stain extends Node2D:
	const SIZE := Vector2i(320, 200)
	const SPREAD := 2.6 ## s until the pool has its size
	const EVERY := 0.06

	var spread: float = 0.0 ## 0..1
	const RINGS := 24 ## it spreads ring by ring
	var _rings: Array[Array] = [] # of [pixel, color]
	var _done: int = 0 # rings
	var _noise: FastNoiseLite # as long as the pool is being worked out
	var _reach: Vector2
	var _off: Vector2
	var _row: int = 0
	var _tones: Array
	var _image: Image
	var _texture: ImageTexture
	var _t: float = 0.0
	var _wait: float = 0.0
	var _fresh: bool = false
	var _seen: Dictionary = {} # pixels of the pool

	func lay(tones: Array, big: float, way: Vector2, from: int) -> void:
		_image = Image.create(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)
		_texture = ImageTexture.create_from_image(_image)
		if big <= 0.0:
			_done = RINGS
			return
		for i in RINGS:
			_rings.append([])
		_noise = FastNoiseLite.new()
		_noise.seed = from
		_noise.frequency = 0.11
		_reach = Vector2(20.0, 10.0) * sqrt(big)
		_off = way * Vector2(4.0, 2.0)
		_tones = tones
		_row = -ceili(_reach.y * 1.6)

	## Works the pool out a few rows at a time (all at once would be felt in the browser).
	func _plan() -> void:
		var dark := (_tones[3] as Color).lerp(_tones[1], 0.7)
		var wide := ceili(_reach.x * 1.6)
		for y in range(_row, _row + 3):
			for x in range(-wide, wide + 1):
				var far := (Vector2(x, y) / _reach).length()
				if far > 1.6:
					continue
				var d := maxf(far + _noise.get_noise_2d(x, y * 1.7) * 0.75, 0.0)
				if d >= 1.0:
					continue
				var c := dark.lerp(_tones[3], clampf(d * 1.1 - 0.45, 0.0, 1.0)) # darker toward its rim
				if d < 0.72 and _noise.get_noise_2d(x * 1.5 + 90.0, y * 4.0) > 0.38:
					c = (_tones[0] as Color).lerp(_tones[2], 0.35) # a wet gleam
				_rings[int(d * RINGS)].append([SIZE / 2 + Vector2i(Vector2(x, y) + _off), Color(c, 0.88 if d < 0.86 else 0.62)])
		_row += 3
		if _row > ceili(_reach.y * 1.6):
			_noise = null

	## A drop comes down: a splash drawn out the way it flew, with a speck or two ahead of it.
	func splash(at: Vector2, speed: Vector2, big: int, c: Color) -> void:
		var on := speed.normalized()
		var long := roundi(clampf(speed.length() / 34.0, 0.0, 3.0)) + big
		var flat := c.darkened(0.15)
		for k in long:
			var p := at + on * k
			_dot(p, Color(flat, 0.84))
			if big > 1 and k < long - 1:
				_dot(p + Vector2(0, 1), Color(c.darkened(0.38), 0.8))
			if big > 2 and k < long - 2:
				_dot(p + Vector2(0, -1), Color(flat, 0.84))
		if big > 1:
			_dot(at + on * (long + 2), Color(flat, 0.7))
		_fresh = true

	func _dot(at: Vector2, c: Color) -> void:
		var p := SIZE / 2 + Vector2i(at.round())
		if Rect2i(Vector2i.ZERO, SIZE).has_point(p) and not _seen.has(p):
			_image.set_pixelv(p, c)

	## Too many lie about: the oldest goes now.
	func hurry() -> void:
		_t = maxf(_t, STAYS)

	func _process(delta: float) -> void:
		var weather := get_tree().get_first_node_in_group(&"weather") as Weather
		_t += delta * (1.0 + (RAIN - 1.0) * (weather.rain if weather else 0.0))
		_wait -= delta
		if _noise:
			_plan()
		elif spread < 1.0:
			spread = minf(spread + delta / SPREAD, 1.0)
		if _wait <= 0.0 and (_fresh or _done < RINGS):
			_wait = EVERY
			var to := int(sqrt(spread) * RINGS) if _noise == null else 0 # quick at first
			while _done < to:
				for p: Array in _rings[_done]:
					_image.set_pixelv(p[0], p[1])
					_seen[p[0]] = true
				_done += 1
			_texture.update(_image)
			_fresh = false
			queue_redraw()
		var dry := clampf(_t / (STAYS * 0.7), 0.0, 1.0)
		modulate = Color(1.0 - 0.34 * dry, 1.0 - 0.26 * dry, 1.0 - 0.26 * dry, 1.0 - clampf((_t - STAYS) / FADES, 0.0, 1.0))
		if modulate.a <= 0.0:
			queue_free()

	func _draw() -> void:
		draw_texture(_texture, -Vector2(SIZE / 2))
