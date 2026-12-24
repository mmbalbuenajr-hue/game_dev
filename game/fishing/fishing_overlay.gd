class_name FishingOverlay
extends CanvasLayer
## Fishing marks drawn over the world, unaffected by the night tint (a CanvasLayer that follows the
## camera, made by FishingController on the map):
##   aiming: a dotted line toward the mouse and a mark where the float would land, gold on water it
##   can reach (with the depth: SHALLOW / MEDIUM / DEEP), red where it can't (and why);
##   charging: the mark sweeping out and back, and a small power bar at his feet;
##   the fight: the timing ring over the hooked fish (see _draw_ring);
##   notices (TOO SLOW..., THE LINE SNAPPED!) rising and fading where they happen.

const GOLD := Color("e0c070")
const RED := Color("d0604a")
const DIM := Color(0.9, 0.88, 0.82, 0.35)
const OUTLINE := Color("141210")
const RING_SIZE := 44

var controller: FishingController
var _draw_node: Node2D
var _font: Font
var _notices: Array[Dictionary] = [] ## {text, color, at, age}
var _pops: Array[Dictionary] = [] ## reel results over the ring: {text, color, age}
var _ring_at: Vector2 = Vector2.INF
var _ring_img: Image
var _ring_tex: ImageTexture


func _ready() -> void:
	layer = 3
	follow_viewport_enabled = true
	_font = load("res://assets/fonts/silkscreen.woff2") as Font
	_draw_node = Node2D.new()
	_draw_node.name = "Marks"
	add_child(_draw_node)
	_draw_node.draw.connect(_on_draw)
	if controller:
		controller.notice.connect(_on_notice)
		controller.reeled.connect(_on_reeled)


func _on_notice(text: String, color: Color, at: Vector2) -> void:
	_notices.append({"text": text, "color": color, "at": at, "age": 0.0})


func _on_reeled(outcome: int, streak: int) -> void:
	var text: String = FishingEncounter.REEL_NAMES[outcome]
	if outcome == FishingEncounter.Reel.PERFECT and streak >= 2:
		text += " x%d" % streak
	var col: Color = [GOLD, Color("a8c890"), RED][outcome]
	_pops = [{"text": text, "color": col, "age": 0.0}]


func _process(delta: float) -> void:
	for p in _pops:
		p["age"] = float(p["age"]) + delta
	while not _pops.is_empty() and float(_pops[0]["age"]) > 0.8:
		_pops.pop_front()
	if controller and controller.phase != FishingController.Phase.FIGHTING:
		_ring_at = Vector2.INF
	for n in _notices:
		n["age"] = float(n["age"]) + delta
	while not _notices.is_empty() and float(_notices[0]["age"]) > 1.6:
		_notices.pop_front()
	_draw_node.queue_redraw()


func _on_draw() -> void:
	var c := controller
	if c == null or c.player == null:
		return
	match c.phase:
		FishingController.Phase.AIMING, FishingController.Phase.CHARGING:
			_draw_aim(c)
		FishingController.Phase.FIGHTING:
			_draw_ring(c)
	for n in _notices:
		var k := float(n["age"]) / 1.6
		var col: Color = n["color"]
		col.a = 1.0 if k < 0.6 else (1.0 - k) / 0.4
		var at: Vector2 = n["at"]
		_text(String(n["text"]), at + Vector2(0, -14.0 - 10.0 * k), col)


func _draw_aim(c: FishingController) -> void:
	var r := c.rod()
	if r == null or c.cast_target == Vector2.INF:
		return
	var from := c.player.global_position + Vector2(0, -4)
	var ok := c.cast_problem == ""
	var charging := c.phase == FishingController.Phase.CHARGING
	var mouse_far := c.player.get_global_mouse_position().distance_to(from) > r.max_cast * 1.4
	if not ok and not charging and (mouse_far or c.cast_problem == "NOT WATER"):
		return # just walking about with the rod: no mark unless it points at water in reach
	var dir := c.aim_dir
	# dotted range line: dim to the longest cast, brighter up to where the float would go
	var target_d := from.distance_to(c.cast_target)
	var d := r.min_cast * 0.5
	while d < r.max_cast:
		var col := (GOLD if ok else RED) if d <= target_d else DIM
		col.a *= 0.8 if d <= target_d else 0.6
		_dot(from + dir * d, col)
		d += 4.0
	_dot(from + dir * r.max_cast, Color(DIM, 0.8))
	# the mark: a small diamond ring
	var at := c.cast_target.round()
	var col := GOLD if ok else RED
	for p: Vector2 in [Vector2(0, -3), Vector2(1, -2), Vector2(2, -1), Vector2(3, 0), Vector2(2, 1), Vector2(1, 2),
			Vector2(0, 3), Vector2(-1, 2), Vector2(-2, 1), Vector2(-3, 0), Vector2(-2, -1), Vector2(-1, -2)]:
		_dot(at + p, col)
	_dot(at, Color(col, 0.6))
	var label := c.cast_problem if not ok else ""
	if ok and c.waters:
		var depth := int(c.waters.depth_at(c.cast_target))
		if c.debug_force_depth >= 0:
			depth = c.debug_force_depth
		label = String(WaterAreaData.DEPTH_NAMES[depth]).to_upper()
	if label != "":
		_text(label, at + Vector2(0, 12), Color(col, 0.95))
	if charging:
		# power bar under his feet
		var bar := Rect2(c.player.global_position + Vector2(-8, 5), Vector2(16, 2)).abs()
		_draw_node.draw_rect(bar.grow(1), OUTLINE)
		_draw_node.draw_rect(Rect2(bar.position, Vector2(roundf(16.0 * c.charge), 2)), GOLD)


## The timing ring above the hooked fish: a wooden rim with iron rivets, the dark track, success
## zones (muted green, hatched, with bright end caps) and their perfect middles (gold, standing
## proud of the track), the needle, and a gold progress fill in the hub. Above it: surprise warnings,
## LINE TENSION HIGH!, IT'S SLIPPING!; below: the line-tension bar and the catch %. Reel results
## (PERFECT! / GOOD! / MISS!) pop up over it. Drawn into a small image each frame, pixel by pixel.
func _draw_ring(c: FishingController) -> void:
	var enc := c.encounter
	if enc == null or c.fish_pos == Vector2.INF:
		return
	var want := c.fish_pos + Vector2(0, -40)
	if _ring_at == Vector2.INF or _ring_at.distance_to(want) > 120.0:
		_ring_at = want
	_ring_at = _ring_at.lerp(want, clampf(get_process_delta_time() * 2.0, 0.0, 1.0))
	var t := Time.get_ticks_msec() / 1000.0
	var shake := Vector2(roundf(sin(t * 70.0)), 0) if enc.is_struggling() else Vector2.ZERO
	var centre := _ring_at.round() + shake
	var since := float(Time.get_ticks_usec() - c._step_usec) / 1000000.0
	_paint_ring(enc, enc.angle_at(since), t)
	_draw_node.draw_texture(_ring_tex, centre - Vector2(RING_SIZE, RING_SIZE) * 0.5)
	# above: what is about to happen, or what's wrong
	var label := ""
	var label_col := Color.WHITE
	var flash := fmod(t * 6.0, 1.0) < 0.55
	if enc.warning != FishingEncounter.Surprise.NONE:
		label = ["", "FASTER!", "SLOWER...", "REVERSE!", "PAUSE!"][enc.warning]
		label_col = Color("e08850") if flash else Color.WHITE
	elif enc.tension >= 1.0:
		label = "LINE SNAPPING!"
		label_col = RED if flash else Color.WHITE
	elif enc.tension >= c.rules.high_tension:
		label = "LINE TENSION HIGH!"
		label_col = RED
	elif enc.is_slipping():
		label = "IT'S SLIPPING!"
		label_col = Color("c38b80") if flash else Color("988056")
	if label != "":
		_text(label, centre + Vector2(0, -27), label_col)
	# below: line tension and catch progress
	var bar := Rect2(centre + Vector2(-18, 22), Vector2(36, 3))
	_draw_node.draw_rect(bar.grow(1), OUTLINE)
	var tcol := Color("6f9a58") if enc.tension < 0.5 else (Color("c09040") if enc.tension < c.rules.high_tension else RED)
	if enc.tension >= 1.0 and not flash:
		tcol = Color.WHITE
	_draw_node.draw_rect(Rect2(bar.position, Vector2(roundf(36.0 * enc.tension), 3)), tcol)
	_draw_node.draw_rect(Rect2(bar.end.x - 1, bar.position.y - 1, 1, 5), RED) # where it snaps
	_text("%d%%" % roundi(enc.progress * 100.0), centre + Vector2(0, 32), GOLD)
	if enc.time < 4.0 and enc.successes + enc.misses == 0:
		_text("CLICK ON THE MARK", centre + Vector2(0, 42), Color(0.95, 0.92, 0.85, 0.9)) # first reel only
	# perfect streak: gold pips to the right
	for i in mini(enc.streak, 5):
		_draw_node.draw_rect(Rect2(centre + Vector2(22, 8 - i * 4), Vector2(2, 2)), GOLD)
	# reel results popping up
	for p in _pops:
		var k := float(p["age"]) / 0.8
		var col: Color = p["color"]
		col.a = 1.0 if k < 0.6 else (1.0 - k) / 0.4
		_text(String(p["text"]), centre + Vector2(0, -38.0 - 8.0 * k), col)


func _paint_ring(enc: FishingEncounter, needle: float, t: float) -> void:
	if _ring_img == null:
		_ring_img = Image.create(RING_SIZE, RING_SIZE, false, Image.FORMAT_RGBA8)
		_ring_tex = ImageTexture.create_from_image(_ring_img)
	_ring_img.fill(Color(0, 0, 0, 0))
	var half := RING_SIZE * 0.5
	var warn := enc.warning != FishingEncounter.Surprise.NONE and fmod(t * 6.0, 1.0) < 0.55
	var ripple := 18.5 + fmod(t * 3.0, 3.0)
	for y in RING_SIZE:
		for x in RING_SIZE:
			var dx := x + 0.5 - half
			var dy := y + 0.5 - half
			var r := sqrt(dx * dx + dy * dy)
			if r > 21.5:
				continue
			var a := fposmod(rad_to_deg(atan2(dx, -dy)), 360.0)
			var col := Color(0, 0, 0, 0)
			if r >= 18.2:
				if absf(r - ripple) < 0.5:
					col = Color(0.75, 0.82, 0.85, 0.22 * (1.0 - (ripple - 18.5) / 3.0)) # a faint ripple round the dial
			elif r >= 16.0:
				# the rim: dark wood, lit on top, iron rivets every 45 degrees
				col = Color("4d311f") if r < 17.4 else Color("2c2416")
				if r < 16.6:
					col = Color("1f1910")
				if dy < -8.0 and r >= 16.6 and r < 17.4:
					col = Color("614030")
				if warn:
					col = col.lerp(Color("e08850"), 0.6)
				for k in 8:
					if absf(FishingEncounter.diff(a, k * 45.0)) < 4.5 and r >= 16.4 and r < 17.8:
						col = Color("b0abb3") if dy < 0.0 else Color("8b878e")
			elif r >= 11.0:
				col = Color("1d2630") if r >= 12.0 else Color(0, 0, 0, 0)
				var zone_col := _zone_pixel(enc, a, r, x, y)
				if zone_col.a > 0.0:
					col = zone_col
			else:
				col = Color(0.08, 0.07, 0.06, 0.88)
				if r < 9.5 and a <= enc.progress * 360.0:
					col = Color("8a6d2c") if r < 8.5 else Color("c9a03a") # catch progress fills the hub
			if col.a > 0.0:
				_ring_img.set_pixel(x, y, col)
	# the needle, from the hub to the rim
	var dir := Vector2(sin(deg_to_rad(needle)), -cos(deg_to_rad(needle)))
	var ncol := Color("e08850") if warn else Color("efdcb6")
	for i in range(4, 17):
		var p := Vector2(half, half) + dir * (float(i) + 0.3)
		var px := Vector2i(int(floor(p.x)), int(floor(p.y)))
		if px.x >= 0 and px.y >= 0 and px.x < RING_SIZE and px.y < RING_SIZE:
			_ring_img.set_pixelv(px, Color.WHITE if i >= 14 else ncol)
	_ring_tex.update(_ring_img)


## A success zone's pixel (green, hatched, bright caps) or its perfect middle (gold, wider ring).
func _zone_pixel(enc: FishingEncounter, a: float, r: float, x: int, y: int) -> Color:
	for z in enc.zones:
		var d := absf(FishingEncounter.diff(a, float(z["center"])))
		var w := float(z["width"]) * 0.5
		var pw := float(z["perfect"]) * 0.5
		if d <= pw and r >= 11.0:
			return Color("e0c070") if r >= 14.5 else Color("c9a03a")
		if d <= w and r >= 12.0:
			if d >= w - 2.5:
				return Color("a8c890") # bright end caps mark the zone's edges
			return Color("6f8f58") if (x + y) % 3 == 0 else Color("4f6b3e")
	return Color(0, 0, 0, 0)


func _dot(p: Vector2, col: Color) -> void:
	_draw_node.draw_rect(Rect2(p.round(), Vector2(1, 1)), col)


## Text centred on `at`, with a dark outline (the HUD's pixel font).
func _text(text: String, at: Vector2, col: Color) -> void:
	if _font == null:
		return
	var w := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
	var pos := (at + Vector2(-w * 0.5, 3)).round()
	_draw_node.draw_string_outline(_font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, 2, Color(OUTLINE, col.a))
	_draw_node.draw_string(_font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, col)
