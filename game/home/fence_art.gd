class_name FenceArt
extends RefCounted
## Rail fences and gates of Home (docs/farm.md "Fences and gates"). Logs lie from post to post over two tiles, each a little different, here and there a broken
## one; all pictures are the season's (tools/make_fence_art.py) and the wood darkens in the rain. A gate turns on its pin: pushed open away from whoever comes, it
## falls shut behind the last one, knocks against its post and comes to rest. Everybody sees his own gates swing: they are worked out from who stands where.

const PICTURES := preload("res://assets/art/farming/gate.png")
const CELL := Vector2(40, 52)
const HINGE := Vector2(20, 34) ## the pin's foot in a picture
const TURNS := 36
const ROWS := {&"summer": 0, &"spring": 1, &"autumn": 2, &"winter": 3, &"long_dusk": 4}
const WIDE_OPEN := 92.0 ## degrees
const NEAR := 25.0 ## px: he has his hand on it
const FAR := 620.0
const LINGER := 0.5 ## s it stands open after the last one

var home: Home
var _gates: Dictionary = {} ## tile -> {s: degrees from shut, v: degrees / s, want, wait, frame}
var _wet: int = -1
var _look: float = 0.0


func _init(of: Home) -> void:
	home = of


static func _hash(a: int, b: int) -> int:
	return posmod(hash(Vector2i(a, b)), 1000)


func _id_at(t: Vector2i) -> StringName:
	return home.piece_at(t, Furnishing.Layer.THING).get("id", &"")


## A post on every second tile, and wherever a fence ends, turns, or meets something else.
func has_post(t: Vector2i) -> bool:
	var ew := int(_id_at(t + Vector2i.LEFT) == &"fence") + int(_id_at(t + Vector2i.RIGHT) == &"fence")
	var ns := int(_id_at(t + Vector2i.UP) == &"fence") + int(_id_at(t + Vector2i.DOWN) == &"fence")
	var others := [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN].any(func(d: Vector2i) -> bool: return home._fence_at(t + d) and _id_at(t + d) != &"fence")
	if others or not (ew == 2 and ns == 0 or ns == 2 and ew == 0):
		return true
	return posmod(t.x if ew == 2 else t.y, 2) == 0


func _part(ci: Node2D, pic: String, from: Rect2, at: Vector2) -> void:
	var r: Rect2 = home._map[home._in_season(pic)]
	ci.draw_texture_rect_region(home._art, Rect2(at, from.size), Rect2(r.position + from.position, from.size))


func draw(ci: Node2D, p: Dictionary, t: Vector2i) -> void:
	var foot := 1.0
	var west := home._fence_at(t + Vector2i.LEFT)
	var east := home._fence_at(t + Vector2i.RIGHT)
	var north := home._fence_at(t + Vector2i.UP)
	var south := home._fence_at(t + Vector2i.DOWN)
	if (p["data"] as Furnishing).use == &"pen_gate":
		_draw_gate(ci, t, foot, north and south and not (west and east))
		return
	var shade := Color(0.02, 0.015, 0.01, 0.22)
	if west or east:
		ci.draw_rect(Rect2(-8 if west else 0, foot - 2, (8 if west else 0) + (8 if east else 0), 3), shade)
	if north: # the log that runs away from us, on this side of the posts and on that
		var span := floori(t.y / 2.0)
		var side := -4.0 if posmod(span, 2) == 0 else -1.0
		ci.draw_rect(Rect2(side, foot - 15, 5, 15), shade)
		_part(ci, "rail_up_%d" % (_hash(t.x, span) % 2), Rect2(0, posmod(t.y, 2) * 16, 5, 16), Vector2(side, foot - 13 - 16))
	for right: bool in [false, true]:
		if not (east if right else west):
			continue
		var even := posmod(t.x, 2) == 0
		var span := floori(t.x / 2.0) - (1 if even and not right else 0)
		var from := (0.0 if right else 24.0) if even else (16.0 if right else 8.0)
		var roll := _hash(span, t.y)
		_part(ci, "rail_%d" % (3 if roll % 9 == 0 else roll % 3), Rect2(from, 0, 8, 14), Vector2(0 if right else -8, foot - 17))
	if has_post(t):
		var roll := _hash(t.x * 3 + 1, t.y)
		_part(ci, "rail_post_%d" % (2 if roll % 5 == 0 else roll % 2), Rect2(0, 0, 12, 21), Vector2(-6, foot - 20 + (roll / 10) % 2))


# ---------------------------------------------------------------- gates

func gate(t: Vector2i) -> Dictionary:
	if not _gates.has(t):
		_gates[t] = {"s": 0.0, "v": 0.0, "want": 0.0, "wait": 0.0, "frame": 0}
	return _gates[t]


func _upright(t: Vector2i) -> bool:
	return home._fence_at(t + Vector2i.UP) and home._fence_at(t + Vector2i.DOWN) and not (home._fence_at(t + Vector2i.LEFT) and home._fence_at(t + Vector2i.RIGHT))


## The way it points when it is shut (degrees, clockwise from east). Of two side by side the east one hangs on the east.
func _shut(t: Vector2i) -> float:
	return 90.0 if _upright(t) else 180.0 if _id_at(t + Vector2i.LEFT) == &"pen_gate" else 0.0


func _draw_gate(ci: Node2D, t: Vector2i, foot: float, upright: bool) -> void:
	var g := gate(t)
	var shut := _shut(t)
	var points := shut + float(g["s"])
	var pin := Vector2(0, foot - 16) if upright else Vector2(8.0 if shut == 180.0 else -8.0, foot)
	var way := Vector2.RIGHT.rotated(deg_to_rad(points))
	var now := Seasons.now(home.get_tree())
	var row := int(ROWS.get(now.id if now else &"summer", 0))
	var frame := posmod(roundi(points / 360.0 * TURNS), TURNS)
	var show := func() -> void:
		ci.draw_texture_rect_region(PICTURES, Rect2((pin - HINGE).round(), CELL), Rect2(Vector2(frame * CELL.x, row * CELL.y), CELL))
	ci.draw_line(pin, pin + way * 16.0, Color(0.02, 0.015, 0.01, 0.25), 2.0)
	if way.y < -0.05: # it stands behind its posts
		show.call()
	for x: Vector2 in [Vector2(0, foot - 16), Vector2(0, foot)] if upright else [Vector2(-9, foot), Vector2(9, foot)]:
		_part(ci, "gate_post", Rect2(0, 0, 5, 23), x + Vector2(-2, -22))
	if way.y >= -0.05:
		show.call()


## Swings the gates near `player`, and lets the rain into the wood.
func update(player: Player, delta: float) -> void:
	_look -= delta
	if _look <= 0.0:
		_look = 0.5
		_soak()
		for t: Vector2i in _gates.keys():
			if _id_at(t) != &"pen_gate":
				_gates.erase(t)
	if _gates.is_empty():
		return
	var folk: Array[Node2D] = []
	for who in Coop.players(home.get_tree()):
		if not who.is_flying():
			folk.append(who)
	for who: Node2D in home.get_tree().get_nodes_in_group(&"townsfolk"):
		folk.append(who)
	for t: Vector2i in _gates:
		var at := Vector2(t * 16) + Vector2(8, 11)
		var g: Dictionary = _gates[t]
		if at.distance_to(player.global_position) > FAR and g["s"] == 0.0:
			continue
		_swing(t, g, at, folk, minf(delta, 0.05))


func _swing(t: Vector2i, g: Dictionary, at: Vector2, folk: Array[Node2D], delta: float) -> void:
	var by: Node2D = null
	for who in folk:
		if who.global_position.distance_to(at) < NEAR and (by == null or who.global_position.distance_to(at) < by.global_position.distance_to(at)):
			by = who
	if by:
		g["wait"] = LINGER
		if g["want"] == 0.0: # away from him
			var from := by.global_position - at
			var shut := _shut(t)
			var side := signf(from.x) if _upright(t) else signf(from.y) * (1.0 if shut == 180.0 else -1.0)
			g["want"] = WIDE_OPEN * (side if side != 0.0 else 1.0)
			_opened(at)
	elif g["want"] != 0.0:
		g["wait"] -= delta
		if g["wait"] <= 0.0:
			g["want"] = 0.0
			home._sound(&"gate_creak", at)
	var s := float(g["s"])
	var v := float(g["v"])
	if s == 0.0 and v == 0.0 and g["want"] == 0.0:
		return
	if g["want"] != 0.0: # a push, and it runs out against the end of its pin
		v += ((float(g["want"]) - s) * 75.0 - v * 12.0) * delta
	else: # its own weight brings it back
		v += (-signf(s) * 230.0 - s * 3.0 - v * 1.6) * delta
	var next := s + v * delta
	if g["want"] == 0.0 and s != 0.0 and next * s <= 0.0: # it knocks against the post
		if absf(v) > 60.0:
			home._sound(&"trunk_knock", at)
			next = signf(s) * 0.01
			v = -v * 0.24
		else:
			next = 0.0
			v = 0.0
	g["s"] = next
	g["v"] = v
	var frame := roundi(next / 360.0 * TURNS)
	if frame != g["frame"]:
		g["frame"] = frame
		var p := home.piece_at(t, Furnishing.Layer.THING)
		if not p.is_empty():
			(p["node"] as Node2D).queue_redraw()
	var p := home.piece_at(t, Furnishing.Layer.THING)
	if not p.is_empty():
		p["open"] = g["want"] != 0.0


## The creak, and what lay on the top bar comes down.
func _opened(at: Vector2) -> void:
	home._sound(&"gate_creak", at)
	var now := Seasons.now(home.get_tree())
	if now == null or not now.id in [&"winter", &"autumn"]:
		return
	var bits := CPUParticles2D.new()
	bits.position = at + Vector2(0, 5)
	bits.amount = 14 if now.id == &"winter" else 4
	bits.one_shot = true
	bits.explosiveness = 0.85
	bits.lifetime = 0.6 if now.id == &"winter" else 1.1
	bits.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	bits.emission_rect_extents = Vector2(8, 1)
	bits.position.y -= 15.0
	bits.direction = Vector2(0, -1)
	bits.spread = 70.0
	bits.gravity = Vector2(0, 110) if now.id == &"winter" else Vector2(0, 34)
	bits.initial_velocity_min = 4.0
	bits.initial_velocity_max = 16.0
	bits.color = Color(0.9, 0.94, 0.98) if now.id == &"winter" else Color(0.76, 0.45, 0.17)
	bits.z_index = 1
	bits.finished.connect(bits.queue_free)
	home._entities.add_child(bits)
	bits.emitting = true


## Wet wood is dark wood: every fence, in four steps.
func _soak() -> void:
	var puddles := home.get_tree().get_first_node_in_group(&"puddles")
	var step := roundi(clampf(maxf(float(puddles.get(&"wetness")), float(puddles.get(&"dampness")) * 0.8), 0.0, 1.0) * 4.0) if puddles else 0
	if step == _wet:
		return
	_wet = step
	var tint := tint_now()
	for p: Dictionary in home.pieces.values():
		if (p["data"] as Furnishing).use in Home.FENCES and is_instance_valid(p["node"]):
			(p["node"] as Node2D).self_modulate = tint


func tint_now() -> Color:
	return Color.WHITE.lerp(Color(0.70, 0.71, 0.78), maxi(_wet, 0) / 4.0)
