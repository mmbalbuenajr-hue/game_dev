class_name FishingOverlay
extends CanvasLayer
## Fishing marks drawn over the world, unaffected by the night tint (a CanvasLayer that follows the
## camera, made by FishingController on the map):
##   aiming: a dotted line toward the mouse and a mark where the float would land, gold on water it
##   can reach (with the depth: SHALLOW / MEDIUM / DEEP), red where it can't (and why);
##   charging: the mark sweeping out and back, and a small power bar at his feet;
##   the fight: by the fish, a ring with an arrow for the way it pulls and the keys to counter it
##   (gold while he counters right), flashing before a dash, grey while it is tired;
##   notices (TOO SLOW..., THE LINE SNAPPED!) rising and fading where they happen.

const GOLD := Color("e0c070")
const RED := Color("d0604a")
const DIM := Color(0.9, 0.88, 0.82, 0.35)
const PULL := Color("e08850")
const TIRED := Color("8b878e")
const OUTLINE := Color("141210")

var controller: FishingController
var _draw_node: Node2D
var _font: Font
var _notices: Array[Dictionary] = [] ## {text, color, at, age}


func _ready() -> void:
	layer = 2
	follow_viewport_enabled = true
	_font = load("res://assets/fonts/silkscreen.woff2") as Font
	_draw_node = Node2D.new()
	_draw_node.name = "Marks"
	add_child(_draw_node)
	_draw_node.draw.connect(_on_draw)
	if controller:
		controller.notice.connect(_on_notice)


func _on_notice(text: String, color: Color, at: Vector2) -> void:
	_notices.append({"text": text, "color": color, "at": at, "age": 0.0})


func _process(delta: float) -> void:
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
			_draw_pull(c)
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


func _draw_pull(c: FishingController) -> void:
	var enc := c.encounter
	if enc == null:
		return
	var centre := (enc.position + Vector2(0, -16)).round()
	var state := enc.state
	var t := Time.get_ticks_msec() / 1000.0
	var ring := PULL
	if state == FishingEncounter.State.EXHAUSTED or state == FishingEncounter.State.RECOVERING:
		ring = TIRED
	elif state == FishingEncounter.State.DASH_WARNING:
		ring = Color.WHITE if fmod(t * 8.0, 1.0) < 0.5 else RED
	elif state == FishingEncounter.State.FINAL_STRUGGLE:
		ring = RED.lerp(Color.WHITE, 0.5 + 0.5 * sin(t * 12.0))
	var good := enc.input_quality >= 1.0
	# ring of eight dots: gold while he holds the right counter
	for i in 8:
		var p := centre + Vector2.from_angle(i * PI / 4.0) * 9.0
		_dot(p.round(), Color(GOLD, 0.9) if good else Color(ring, 0.5))
	if state == FishingEncounter.State.EXHAUSTED or state == FishingEncounter.State.RECOVERING:
		_text("TIRED" if state == FishingEncounter.State.EXHAUSTED else "RESTING", centre + Vector2(0, 16), TIRED)
		return
	# the pull: a bold arrow from the middle out through the ring, the way it swims
	var pull := enc.pull_vector()
	_arrow(centre - pull * 3.0, centre + pull * 12.0, ring, true)
	# the counter: the keys to press, under the ring
	var keys := FishingEncounter.keys_for(enc.counter_vector())
	if state == FishingEncounter.State.DASH_WARNING:
		_text("!", centre + Vector2(0, -14), Color.WHITE)
	_text(keys, centre + Vector2(0, 18), GOLD if good else Color(0.95, 0.92, 0.85))


func _arrow(from: Vector2, to: Vector2, col: Color, bold: bool = false) -> void:
	var length := from.distance_to(to)
	var dir := (to - from).normalized()
	var side := dir.orthogonal()
	var steps := int(length) + 1
	for i in steps:
		var p := from + dir * float(i)
		_dot(p.round(), col)
		if bold and i < steps - 2:
			_dot((p + side * 0.7).round(), col)
	for k in ([1.0, 2.0, 3.0] if bold else [1.0, 2.0]):
		_dot((to - dir * k + side * k).round(), col)
		_dot((to - dir * k - side * k).round(), col)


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
