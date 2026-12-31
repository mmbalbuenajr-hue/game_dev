class_name BloomRig
extends GoblinRig
## The Corrupted Bloom: rooted leaves, a stem that bends like a snake, and a head that opens before it bites. Pictures: tools/make_bugs.py.

static var _art: Dictionary = {}

var _bones := PackedVector2Array()
var _open: float = 0.0
var _turn: float = 0.0
var _gone: float = 0.0


func wear(l: GoblinLook) -> void:
	if _art.is_empty():
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/monsters/nature/bloom.json"))
		for id: String in d:
			if id != "_about":
				var a: Array = d[id]["at"]
				_art[id] = Rect2(a[0], a[1], a[2], a[3])
		_art["sheet"] = load("res://assets/art/monsters/nature/bloom.png")
	look = l
	self_modulate = l.tone


func pose_now(_delta: float) -> void:
	var c := GoblinMoves.clip(look.stance, clip)
	var k := clampf(time / c.long, 0.0, 1.0) if not c.loop else fposmod(time / c.long, 1.0)
	var now := Time.get_ticks_msec() / 1000.0 + float(look.seed_ % 97)
	var way: Vector2 = M.FACINGS[facing]
	var high := 38.0
	var out := 7.0 + 2.0 * sin(now * 0.9)
	var sway := 3.0 * sin(now * 1.3)
	_open = 0.0
	_gone = 0.0
	match clip:
		"sit":
			high = 26.0
		"lash":
			var back := WildRig._hump(k, 0.0, 0.5)
			var snap := smoothstep(0.42, 0.52, k) * (1.0 - smoothstep(0.62, 0.95, k))
			_open = smoothstep(0.1, 0.35, k) * (1.0 - smoothstep(0.52, 0.58, k))
			high += 9.0 * back - 27.0 * snap
			out += -15.0 * back + 33.0 * snap
		"spit":
			var w := smoothstep(0.1, 0.45, k) * (1.0 - smoothstep(0.52, 0.6, k))
			_open = smoothstep(0.4, 0.5, k) * (1.0 - smoothstep(0.75, 0.9, k))
			high += 8.0 * w
			out += -9.0 * w + 13.0 * _open
		"burst":
			_open = smoothstep(0.4, 0.55, k) * (1.0 - smoothstep(0.85, 1.0, k))
			high += -13.0 * WildRig._hump(k, 0.0, 0.55) + 9.0 * _open
			sway *= 1.0 + 2.0 * WildRig._hump(k, 0.2, 0.6)
		"hurt":
			out -= 12.0 * sin(k * PI)
		"dazed":
			high = 24.0
			sway *= 2.4
		"death":
			_gone = smoothstep(0.05, 0.7, k)
			high = lerpf(high, 5.0, _gone)
			out = lerpf(out, 24.0, _gone)
	high *= look.size
	out *= look.size
	var head := Vector2(way.x * out + sway * absf(way.y), way.y * out * 0.6 - high)
	_bones.clear()
	for i in 10:
		var t := i / 9.0
		var bow := sin(t * PI) * (7.0 + 0.25 * out)
		_bones.append(Vector2(lerpf(0.0, head.x, t * t) - way.x * bow * 0.55 + sin(now * 1.3 + t * 3.0) * 1.4 * t, lerpf(-2.0, head.y, sin(t * PI / 2.0))))
	_turn = head.x * 0.006
	hand = head
	tip = head + Vector2(way.x, way.y * 0.6) * 12.0
	queue_redraw()


func eyes() -> PackedVector2Array: # (it has none: something glows in its bud)
	var way: Vector2 = M.FACINGS[facing]
	if _gone > 0.3 or way.y < -0.1 or _bones.is_empty():
		return PackedVector2Array()
	return PackedVector2Array([hand + Vector2(-3.0 + way.x * 3.0, 3.0), hand + Vector2(3.0 + way.x * 3.0, 3.0)])


func _piece(id: String, at: Vector2, turn: float, size: Vector2, pin: Vector2) -> void:
	var r: Rect2 = _art[id]
	draw_set_transform_matrix(Transform2D(turn, at * F) * Transform2D().scaled(size) * Transform2D(0.0, -r.size * pin))
	draw_texture_rect_region(_art["sheet"], Rect2(Vector2.ZERO, r.size), r)


func _draw() -> void:
	if look == null or _bones.is_empty():
		return
	var s := Vector2.ONE * look.size
	_piece("foot", Vector2(0, 4), 0.0, s * Vector2(1.0, 0.92), Vector2(0.5, 0.80))
	var r: Rect2 = _art["stem"]
	for i in 9:
		var a := _bones[i]
		var b := _bones[i + 1]
		var part := Rect2(r.position + Vector2(0, r.size.y * (8 - i) / 9.0), Vector2(r.size.x, r.size.y / 9.0))
		var line := (b - a) * F
		draw_set_transform_matrix(Transform2D(line.angle() + PI / 2.0, a * F) * Transform2D().scaled(Vector2(look.size * lerpf(1.0, 0.72, i / 8.0), line.length() / part.size.y * 1.25)) * Transform2D(0.0, Vector2(-part.size.x / 2.0, -part.size.y)))
		draw_texture_rect_region(_art["sheet"], Rect2(Vector2.ZERO, part.size), part)
	var view: String = VIEW[facing]
	var side := -1.0 if facing.ends_with("west") else 1.0
	var at := _bones[9]
	if _open > 0.35:
		var w := lerpf(0.72, 1.0, _open)
		if view in ["east", "south_east"]:
			_piece("open_side", at, _turn * 0.5, s * Vector2(side * w, w), Vector2(0.24, 0.55))
		elif view == "south":
			_piece("open", at, _turn, s * w, Vector2(0.5, 0.42))
		else:
			_piece("open_back", at, _turn, s * w, Vector2(0.5, 0.5))
	elif view in ["east", "south_east"]:
		_piece("bud_side", at, _turn * 0.5, s * Vector2(side, 1.0), Vector2(0.28, 0.25))
	else:
		_piece("bud", at, _turn, s * Vector2(1.0, 0.96), Vector2(0.5, 0.18))
	draw_set_transform_matrix(Transform2D.IDENTITY)
