class_name FrenzyEyes
extends Node2D
## The red eyes of the frenzied (Frenzy), all in one drawing over the dark of the night (map layer NightFX): one sees them before one sees whose they are. Where
## each has its eyes: GoblinRig.eyes(). A crisp px or two each, a small glow round it, and a short streak behind them when they run.

const TAIL := 0.13 ## s
const GROWS := 0.7 ## s until they burn

var _seen: Dictionary = {} # monster -> {"was", "now" (its place, the last two physics steps), "k" (how bright), "tails": [[at, when], ..] each eye, "eyes"}
var _glow := Node2D.new()
var _soft: GradientTexture2D
var _t: float = 0.0


func _init() -> void:
	name = "FrenzyEyes"
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	process_priority = 6 # after they are put together
	process_physics_priority = 50


func _ready() -> void:
	_soft = GradientTexture2D.new()
	_soft.fill = GradientTexture2D.FILL_RADIAL
	_soft.fill_from = Vector2(0.5, 0.5)
	_soft.fill_to = Vector2(0.5, 0.0)
	_soft.width = 32
	_soft.height = 32
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.4, Color(1, 1, 1, 0.32))
	_soft.gradient = g
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = add
	_glow.show_behind_parent = true
	_glow.draw.connect(_draw_glow)
	add_child(_glow)


## How many burn now, in sight.
func burning() -> int:
	return _seen.size()


func eyes_of(m: Monster) -> PackedVector2Array:
	return _seen[m]["eyes"] if _seen.has(m) else PackedVector2Array()


func _physics_process(_delta: float) -> void:
	for m: Monster in Monster.awake():
		if not is_instance_valid(m) or not m is Goblin:
			continue
		if _seen.has(m):
			_seen[m]["was"] = _seen[m]["now"]
			_seen[m]["now"] = m.global_position
		elif m.frenzied and m.visible:
			_seen[m] = {"was": m.global_position, "now": m.global_position, "k": 0.0, "tails": [], "eyes": PackedVector2Array()}


func _process(delta: float) -> void:
	if _seen.is_empty():
		return
	_t += delta
	var part := Engine.get_physics_interpolation_fraction() if get_tree().physics_interpolation else 1.0
	var hunters := Coop.players(get_tree())
	for m: Variant in _seen.keys():
		if not is_instance_valid(m) or not (m as Goblin).is_inside_tree():
			_seen.erase(m)
			continue
		var g := m as Goblin
		var q: Dictionary = _seen[m]
		var open := g.frenzied and g.visible and g.state != Monster.State.DEAD and g._doing != "vigil"
		q["k"] = move_toward(float(q["k"]), 1.0 if open else 0.0, delta / GROWS)
		if float(q["k"]) <= 0.0 and not g.frenzied or not g.visible:
			_seen.erase(m)
			continue
		var out := PackedVector2Array()
		if g.rig and is_instance_valid(g.rig) and float(q["k"]) > 0.0:
			var at := (q["was"] as Vector2).lerp(q["now"], part) if (q["was"] as Vector2).distance_to(q["now"]) < 40.0 else q["now"] as Vector2
			for e in g.rig.eyes():
				var p := at + g._sprite.position + e
				if not _covered(p, at.y, hunters):
					out.append(p)
		q["eyes"] = out
		var tails: Array = q["tails"]
		if tails.size() != out.size() or tails.size() > 2 and g.data.bulk < 2: # (a spider's many eyes leave none)
			tails.clear()
			if out.size() <= 2:
				for p in out:
					tails.append([])
		for i in mini(tails.size(), out.size()):
			var line: Array = tails[i]
			if not line.is_empty() and (line[-1][0] as Vector2).distance_to(out[i]) > 26.0:
				line.clear()
			line.append([out[i], _t])
			while line.size() > 1 and _t - float(line[0][1]) > TAIL:
				line.pop_front()
	queue_redraw()
	_glow.queue_redraw()


## Does a hunter stand before it?
func _covered(p: Vector2, foot: float, hunters: Array[Player]) -> bool:
	for h in hunters:
		var q := h.drawn_ground()
		if q.y > foot and Rect2(q.x - 6.0, q.y - 26.0, 12.0, 26.0).has_point(p):
			return true
	return false


func _draw() -> void:
	for m: Variant in _seen:
		if not is_instance_valid(m):
			continue
		var q: Dictionary = _seen[m]
		var k := float(q["k"])
		var big := _size(m)
		for p: Vector2 in q["eyes"]:
			var at := (p - Vector2(big, big) * 0.5).round()
			draw_rect(Rect2(at, Vector2(big, big)), Color(Frenzy.RED, k))
			if big > 1.0:
				draw_rect(Rect2((p - Vector2(0.5, 0.5)).round(), Vector2.ONE), Color(1.0, 0.72, 0.5, k))


func _draw_glow() -> void:
	for m: Variant in _seen:
		if not is_instance_valid(m):
			continue
		var q: Dictionary = _seen[m]
		var big := _size(m)
		var k := float(q["k"]) * (0.86 + 0.14 * sin(_t * 5.0 + float((m as Node).get_index())))
		var flare := 1.0 + 1.4 * sin(minf(float(q["k"]), 1.0) * PI) # they flare up as they turn
		var r := (3.4 + 2.4 * big) * flare
		var strong := 0.62 * k * 2.0 / maxf((q["eyes"] as PackedVector2Array).size(), 2.0)
		for p: Vector2 in q["eyes"]:
			_glow.draw_texture_rect(_soft, Rect2(p - Vector2(r, r * 0.8), Vector2(r * 2.0, r * 1.6)), false, Color(1.0, 0.10, 0.05, strong))
		for line: Array in q["tails"]:
			if line.size() < 2 or (line[0][0] as Vector2).distance_to(line[-1][0]) < 2.5:
				continue
			for i in line.size() - 1:
				var fresh := 1.0 - (_t - float(line[i + 1][1])) / TAIL
				_glow.draw_line(line[i][0], line[i + 1][0], Color(1.0, 0.13, 0.06, 0.6 * k * clampf(fresh, 0.0, 1.0)), maxf(big * fresh, 1.0))


## px an eye has.
func _size(m: Variant) -> float:
	var g := m as Goblin
	return 3.0 if g.data.bulk == 2 else 2.0 if g.data.body in ["treant", "troll", "bramble", "ogre", "toad", "mirebrute"] else 1.0
