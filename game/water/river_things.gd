class_name RiverThings
extends Node2D
## What lies in the rivers: rocks, stones and sunken logs (docs/rivers.md, "Alive"), with the water breaking on them, and
## every wake and ring on the water (`wake`, `ring`: the swimmers', the ducks', the boats'). Where they lie is worked out once
## from the rivers' seed, the same on every PC; pictures and bodies stand only where the camera is. Child of Rivers.

const ART := "res://assets/art/water/things/"
const WAKE := preload("res://game/water/river_wake.gdshader")
const QUAD := 128.0
const BUCKET := 128.0
const GREAT: Array[String] = ["boulder", "boulder_moss"]
const ROCKS: Array[String] = ["rock", "rock_moss"]
const STONES: Array[String] = ["stone_1", "stone_2", "stone_3"]
const LOGS: Array[String] = ["log", "log_level", "log_flat"]

var rivers: Rivers
var things: Array[Dictionary] = [] ## name, at (the front of its waterline), flip, r (half its width), log
var _info: Dictionary = {}
var _buckets: Dictionary = {}
var _shown: Dictionary = {} # index -> its sprite
var _entities: Node2D
var _still: Node2D # the wakes of what lies there: drawn again only when that changes
var _moving: Node2D # wakes of whoever swims, and rings: every frame there are some
var _wakes: Array[Vector4] = []
var _wake_at: PackedVector2Array = PackedVector2Array()
var _rings: Array = [] # [place, age, size, strength]
var _dot: ImageTexture
var _mat := ShaderMaterial.new()
var _look: float = 0.0
var _snowy: bool = false


func _init() -> void:
	name = "RiverThings"
	show_behind_parent = true
	_info = JSON.parse_string(FileAccess.get_file_as_string(ART + "things.json"))
	var img := Image.create(1, 1, false, Image.FORMAT_RGBA8)
	img.fill(Color.WHITE)
	_dot = ImageTexture.create_from_image(img)
	_mat.shader = WAKE
	_still = Node2D.new()
	_moving = Node2D.new()
	for n: Node2D in [_still, _moving]:
		n.material = _mat
		add_child(n)
	_still.draw.connect(_draw_still)
	_moving.draw.connect(_draw_moving)


## The shoreline, for the wakes to stop at (Rivers.give_map).
func give_map(from: ShaderMaterial) -> void:
	for what: StringName in [&"bank_map", &"river_from", &"river_size"]:
		_mat.set_shader_parameter(what, from.get_shader_parameter(what))


# ---------------------------------------------------------------- laying them

func lay(entities: Node2D) -> void:
	_entities = entities
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([WildsGen.SEED, "river things"])
	var next := RiverMap.START + 6.0
	for i in RiverMap._at.size() - 1:
		var r := RiverMap._of[i]
		if r != RiverMap._of[i + 1]:
			next = RiverMap.START + 6.0
			continue
		if RiverMap._along[i] < next:
			continue
		var s := RiverMap._along[i]
		var half := RiverMap._wide[i]
		var pace := RiverMap.pace(r, s, half)
		next = s + rng.randf_range(7.0, 19.0) / clampf(pace, 0.7, 1.4) # more of them where it runs quick
		var mid := RiverMap._at[i]
		if RiverMap.BRIDGED.any(func(b: Vector2) -> bool: return b.distance_to(mid) < 11.0):
			continue
		var on := (RiverMap._at[i + 1] - mid).normalized()
		_group(mid, on, half, pace, rng)


## A few that lie together, on one side: the other stays open for boats.
func _group(mid: Vector2, on: Vector2, half: float, pace: float, rng: RandomNumberGenerator) -> void:
	var side := on.orthogonal() * (1.0 if rng.randf() < 0.5 else -1.0)
	var roll := rng.randf()
	if roll < 0.22: # a tree that fell in, long ago, by the bank
		_put(LOGS[rng.randi() % LOGS.size()], mid + side * (half - rng.randf_range(1.4, 2.6)), rng, -0.9)
		if rng.randf() < 0.5:
			_put("snag", mid + side * (half - rng.randf_range(0.7, 1.6)) + on * rng.randf_range(-3.0, 3.0), rng, -0.5)
	elif roll < 0.56: # stones to hop on, along the bank
		var n := rng.randi_range(3, 6)
		var a := rng.randf_range(-2.0, 2.0)
		for k in n:
			var what: String = STONES[rng.randi() % STONES.size()] if rng.randf() < 0.75 else ROCKS[rng.randi() % ROCKS.size()]
			_put(what, mid + on * a + side * (half - rng.randf_range(0.5, 2.0)), rng, -0.45)
			a += rng.randf_range(1.3, 2.3)
	elif roll < 0.86 or pace > 1.2: # rocks out in the stream, with small ones in their lee
		var out := half * rng.randf_range(0.25, 0.7)
		var at := mid + side * out
		_put(GREAT[rng.randi() % 2] if rng.randf() < 0.45 and half > 3.6 else ROCKS[rng.randi() % 2], at, rng, -1.3)
		for k in rng.randi_range(1, 4):
			var by := at + on * rng.randf_range(-2.5, 4.0) + side * rng.randf_range(-1.8, 2.2)
			_put(STONES[rng.randi() % STONES.size()] if rng.randf() < 0.7 else ROCKS[rng.randi() % 2], by, rng, -0.5)
	else:
		_put("snag" if rng.randf() < 0.4 else "pebbles", mid + side * (half - rng.randf_range(0.6, 1.8)), rng, -0.45)


## In the water by at least `most` tiles, and not on another.
func _put(what: String, p: Vector2, rng: RandomNumberGenerator, most: float) -> void:
	if RiverMap.bank(p) > most or not WildsGen.RECT.grow(-4).has_point(Vector2i(p)):
		return
	var it: Dictionary = _info[what]
	var r := (float(it["right"]) - float(it["left"])) / 2.0
	var at := (p * 16.0).round()
	for other in near(at, 90.0):
		var gap := at - (other["at"] as Vector2)
		if absf(gap.x) < r + float(other["r"]) - 2.0 and absf(gap.y) < 9.0 + (r + float(other["r"])) * 0.22:
			return
	var key := Vector2i((at / BUCKET).floor())
	if not _buckets.has(key):
		_buckets[key] = []
	(_buckets[key] as Array).append(things.size())
	things.append({"name": what, "at": at, "flip": rng.randf() < 0.5, "r": r, "log": what in LOGS, "low": what in ["snag", "pebbles"]})


# ---------------------------------------------------------------- asking

## Those within `reach` px.
func near(world: Vector2, reach: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var lo := Vector2i(((world - Vector2(reach, reach)) / BUCKET).floor())
	var hi := Vector2i(((world + Vector2(reach, reach)) / BUCKET).floor())
	for y in range(lo.y, hi.y + 1):
		for x in range(lo.x, hi.x + 1):
			for i: int in _buckets.get(Vector2i(x, y), []):
				if (things[i]["at"] as Vector2).distance_to(world) <= reach:
					out.append(things[i])
	return out


## The middle of its foot in the water, and half its size there.
static func foot(t: Dictionary) -> Rect2:
	var r := float(t["r"])
	var tall := clampf(r * 0.42, 3.0, 9.0) if not t["log"] else 5.5
	return Rect2((t["at"] as Vector2) - Vector2(0, tall), Vector2(r, tall))


## Does something stick out of the water there? (Nothing floats there, no boat goes over it.)
func blocked(world: Vector2, room: float = 0.0) -> bool:
	for t in near(world, 48.0):
		if t["low"]:
			continue
		var f := foot(t)
		var q := (world - f.position) / (f.size + Vector2(room, room))
		if q.length_squared() < 1.0:
			return true
	return false


## Where the stream carries what drifts by, off the things in its way, px/s.
func round_them(world: Vector2, flow: Vector2) -> Vector2:
	var out := flow
	for i: int in _shown:
		var f := foot(things[i])
		var gap := (world - f.position) * Vector2(1.0, 1.6)
		var room := f.size.x + 7.0
		if gap.length() < room:
			var away := gap.normalized() if gap != Vector2.ZERO else flow.orthogonal().normalized()
			var hard := 1.0 - gap.length() / room
			var into := minf(out.normalized().dot(away), 0.0)
			out -= away * out.length() * into * 1.1 # it can't go in: it slips along it
			out += away * (6.0 + 40.0 * hard) * hard
	return out


## Somewhere to sit out of the water within `reach`: {"at", "high"} (its place on the ground, px up), {} if none.
func perch(world: Vector2, reach: float, rng: RandomNumberGenerator, not_at: Vector2 = Vector2.INF, small: bool = false) -> Dictionary:
	var all := near(world, reach).filter(func(t: Dictionary) -> bool:
		return t["name"] != "pebbles" and (t["at"] as Vector2).distance_to(not_at) > 8.0 and not (small and (float(t["r"]) > 16.0 or t["low"])))
	if all.is_empty():
		return {}
	var t: Dictionary = all[rng.randi() % all.size()]
	var it: Dictionary = _info[t["name"]]
	return {"at": (t["at"] as Vector2) + Vector2(0, 1), "high": float(it["base"]) - float(it["perch"]) - 2.0, "of": t["at"]}


# ---------------------------------------------------------------- the water's answer

## Something is in the water at `world` this frame, `by` the way and speed the water goes past it (px/s), `r` px wide each way.
func wake(world: Vector2, by: Vector2, r: float) -> void:
	if by.length() < 2.5 or not get_viewport_rect().size.x > 0.0:
		return
	_wake_at.append(world)
	_wakes.append(_code(by, r))


## A ring that spreads to `size` px.
func ring(world: Vector2, size: float = 14.0, strength: float = 0.8) -> void:
	if _rings.size() < 60:
		_rings.append([world, 0.0, size, strength])


func ring_count() -> int:
	return _rings.size()


func shown_count() -> int:
	return _shown.size()


static func _code(by: Vector2, r: float) -> Vector4:
	var way := by.normalized() * 0.5 + Vector2(0.5, 0.5)
	return Vector4(way.x, way.y, clampf(by.length() / 34.0, 0.12, 1.0), r / 64.0)


func _process(delta: float) -> void:
	_look -= delta
	if _look <= 0.0:
		_look = 0.3
		_refresh()
	for i in range(_rings.size() - 1, -1, -1):
		var one: Array = _rings[i]
		one[1] += delta / 1.3
		one[0] += rivers.flow_at(one[0]) * delta * 0.8
		if float(one[1]) >= 1.0:
			_rings.remove_at(i)
	_moving.queue_redraw()


func _refresh() -> void:
	var view := get_viewport().get_canvas_transform().affine_inverse() * get_viewport().get_visible_rect()
	var keep := view.grow(90.0)
	var flat := Wilds.is_flat(get_tree())
	var home := get_tree().get_first_node_in_group(&"home") as Home
	var seasons := Seasons.of(get_tree())
	var snowy := seasons != null and seasons.snow() > 0.45
	var changed := snowy != _snowy
	for i: int in _shown.keys():
		if snowy != _snowy or flat or not keep.grow(40.0).has_point(things[i]["at"]) or (home and _decked(home, things[i]["at"])):
			(_shown[i] as Node).queue_free()
			_shown.erase(i)
			changed = true
	_snowy = snowy
	if not flat:
		var lo := Vector2i((keep.position / BUCKET).floor())
		var hi := Vector2i((keep.end / BUCKET).floor())
		for y in range(lo.y, hi.y + 1):
			for x in range(lo.x, hi.x + 1):
				for i: int in _buckets.get(Vector2i(x, y), []):
					if not _shown.has(i) and keep.has_point(things[i]["at"]) and not (home and _decked(home, things[i]["at"])):
						_show(i)
						changed = true
	if changed:
		_still.queue_redraw()


## Under a bridge somebody has built.
func _decked(home: Home, at: Vector2) -> bool:
	var tile := Home.tile_at(at)
	return home.is_bridge(tile) or home.is_bridge(tile - Vector2i(0, 1)) or home.is_bridge(tile + Vector2i(1, 0)) or home.is_bridge(tile - Vector2i(1, 0))


func _show(i: int) -> void:
	var t := things[i]
	var it: Dictionary = _info[t["name"]]
	var s := Sprite2D.new()
	s.texture = load(ART + String(t["name"]) + ("_snow" if _snowy else "") + ".png")
	s.centered = false
	s.flip_h = t["flip"]
	var middle := (float(it["left"]) + float(it["right"])) / 2.0
	s.offset = Vector2(-roundf(float(it["w"]) - 1.0 - middle if t["flip"] else middle), -float(it["base"]))
	s.position = t["at"]
	if not t["low"]:
		var f := foot(t)
		var body := StaticBody2D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		var shape := CollisionPolygon2D.new()
		var points := PackedVector2Array()
		for k in 10:
			points.append(f.position - s.position + Vector2.RIGHT.rotated(k * TAU / 10.0) * f.size * 0.94)
		shape.polygon = points
		body.add_child(shape)
		s.add_child(body)
	_entities.add_child(s)
	_shown[i] = s


func _square(on: Node2D, at: Vector2, c: Vector4) -> void:
	on.draw_texture_rect(_dot, Rect2(at.round() - Vector2(QUAD, QUAD) / 2.0, Vector2(QUAD, QUAD)), false, Color(c.x, c.y, c.z, c.w))


func _draw_still() -> void:
	for i: int in _shown:
		var t := things[i]
		var f := foot(t)
		var flow := rivers.flow_at(f.position)
		if flow == Vector2.ZERO:
			continue
		if t["log"]: # long: it breaks the water in three places
			for k: float in [-0.68, 0.0, 0.68]:
				_square(_still, f.position + Vector2(f.size.x * k, 2), _code(flow * 1.2, 7.0))
		else:
			_square(_still, f.position + Vector2(0, f.size.y * 0.3), _code(flow * (0.8 if t["low"] else 1.6), f.size.x * (0.35 if t["low"] else 0.98)))


func _draw_moving() -> void:
	for i in _wakes.size():
		_square(_moving, _wake_at[i], _wakes[i])
	_wakes.clear()
	_wake_at.clear()
	for one: Array in _rings:
		_square(_moving, one[0], Vector4(one[1], one[3], 0.0, float(one[2]) / 64.0))
