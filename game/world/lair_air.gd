class_name LairAir
extends Node2D
## What is in the air near a giant's lair (Lairland): threads of web, spores, falling needles, midges, mist, ash, cold lights: more of it the nearer he comes; now and
## then something is heard far off, louder and oftener; the light takes on a little of the land's color (`tint`, DayNight). Its name is said when he comes in.
## Everybody sees his own. One drawing for all of it; nothing at all in the common forest. Group: lair_air; made by Main.

const MOST := {&"thread": 26, &"spore": 46, &"needle": 26, &"midge": 34, &"mist": 12, &"ash": 60, &"wisp": 14}
const SAID_AGAIN := 240.0 ## s

var here: Array = [&"", 0.0]
var _bits: Array = [] # [at, speed, age, life, size, phase]
var _look: float = 0.0
var _voice_in: float = 8.0
var _said: Dictionary = {} # giant -> when
var _t: float = 0.0
var _shown: float = 0.0
var _soft: GradientTexture2D


static func of(tree: SceneTree) -> LairAir:
	return tree.get_first_node_in_group(&"lair_air") as LairAir


func _init() -> void:
	name = "LairAir"
	add_to_group(&"lair_air")
	z_index = 30
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _ready() -> void:
	_soft = GradientTexture2D.new()
	_soft.fill = GradientTexture2D.FILL_RADIAL
	_soft.fill_from = Vector2(0.5, 0.5)
	_soft.fill_to = Vector2(0.5, 0.0)
	_soft.width = 64
	_soft.height = 64
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0.5))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.55, Color(1, 1, 1, 0.22))
	_soft.gradient = g


## The color of the light here.
func tint() -> Color:
	return Color.WHITE if _shown <= 0.01 or here[0] == &"" else Color.WHITE.lerp(Lairland.LANDS[here[0]]["tint"], _shown * 0.75)


func _process(delta: float) -> void:
	var me := get_tree().get_first_node_in_group(&"player") as Player
	if me == null or Wilds.of(get_tree()) == null:
		return
	_t += delta
	_look -= delta
	if _look <= 0.0:
		_look = 0.4
		var now := Lairland.at(me.global_position / 16.0)
		if now[0] == &"" and here[0] != &"" and _shown > 0.02: # (it fades with its own color)
			now = [here[0], 0.0]
		here = now
		_say_name(me)
	_shown = move_toward(_shown, float(here[1]) if not me.is_flying() else 0.0, delta * 0.35)
	if _shown <= 0.01:
		if not _bits.is_empty():
			_bits.clear()
			queue_redraw()
		return
	_voices(delta, me)
	_blow(delta)
	queue_redraw()


func _say_name(me: Player) -> void:
	if float(here[1]) < 0.16 or me.is_flying():
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now - float(_said.get(here[0], -1e9)) > SAID_AGAIN:
		var land: Dictionary = Lairland.LANDS[here[0]]
		SeasonCard.announce(get_tree(), land["name"], land["words"], (land["tint"] as Color).lerp(Color("e8d8b0"), 0.4), null, true)
	_said[here[0]] = now


## Far off, from where the lair is.
func _voices(delta: float, me: Player) -> void:
	_voice_in -= delta * (0.5 + _shown)
	if _voice_in > 0.0:
		return
	_voice_in = randf_range(7.0, 17.0)
	var land: Dictionary = Lairland.LANDS[here[0]]
	var lair := Lairland.nearest(me.global_position / 16.0)
	var deep := randf() < _shown * 0.6
	var which: StringName = land["deep"] if deep else land["voice"]
	var toward := me.global_position.direction_to((lair[0] as Vector2) * 16.0) if deep and not lair.is_empty() else Vector2.from_angle(randf() * TAU)
	Sfx.play(self, which, me.global_position + toward * lerpf(330.0, 210.0, _shown), lerpf(-12.0, -3.0, _shown), 0.8 if deep else 1.0, 420.0)


func _blow(delta: float) -> void:
	var air: StringName = Lairland.LANDS[here[0]]["air"]
	var view := get_viewport().get_canvas_transform().affine_inverse() * get_viewport().get_visible_rect()
	var weather := get_tree().get_first_node_in_group(&"weather") as Weather
	var wind := weather.wind if weather else 0.4
	var want := int(float(MOST[air]) * _shown * clampf(view.size.x / 640.0, 0.7, 1.6))
	if _bits.size() < want:
		for n in mini(want - _bits.size(), 2):
			var at := view.position + Vector2(randf(), randf()) * view.size
			var life := randf_range(4.0, 9.0) if air != &"mist" else randf_range(10.0, 18.0)
			_bits.append([at, Vector2.ZERO, 0.0, life, randf_range(0.6, 1.3), randf() * TAU])
	for i in range(_bits.size() - 1, -1, -1):
		var b: Array = _bits[i]
		b[2] += delta
		if b[2] > b[3] or not view.grow(120.0).has_point(b[0]):
			_bits.remove_at(i)
			continue
		var ph: float = b[5]
		var v := Vector2.ZERO
		match air:
			&"thread":
				v = Vector2(9.0 + 26.0 * wind, 3.0 + 4.0 * sin(_t * 1.1 + ph)) * float(b[4])
			&"spore":
				v = Vector2(5.0 * sin(_t * 0.7 + ph) + 6.0 * wind, -5.0 - 5.0 * float(b[4]))
			&"needle":
				v = Vector2(8.0 + 22.0 * wind + 6.0 * sin(_t * 1.6 + ph), 17.0 + 9.0 * float(b[4]))
			&"midge":
				v = Vector2(sin(_t * 5.0 + ph), cos(_t * 4.1 + ph * 1.7)) * 17.0
			&"mist":
				v = Vector2(5.0 + 7.0 * wind, 0.0)
			&"ash":
				v = Vector2(7.0 + 24.0 * wind + 7.0 * sin(_t * 0.9 + ph), 8.0 + 8.0 * float(b[4]))
			&"wisp":
				v = Vector2(8.0 * sin(_t * 0.5 + ph), 5.0 * cos(_t * 0.63 + ph * 2.0))
		b[0] = (b[0] as Vector2) + v * delta


func _draw() -> void:
	if here[0] == &"" or _bits.is_empty():
		return
	var air: StringName = Lairland.LANDS[here[0]]["air"]
	for b: Array in _bits:
		var at: Vector2 = (b[0] as Vector2).floor()
		var a := clampf(float(b[2]) / 1.2, 0.0, 1.0) * clampf((float(b[3]) - float(b[2])) / 1.2, 0.0, 1.0)
		var ph: float = b[5]
		match air:
			&"thread":
				for i in 9:
					draw_rect(Rect2((at + Vector2(i * 2.0, 2.6 * sin(_t * 1.8 + ph + i * 0.6))).floor(), Vector2(2, 1)), Color(0.97, 0.96, 0.93, 0.85 * a * (0.55 + 0.45 * sin(ph + i * 0.7 + _t))))
			&"spore":
				var beat := 0.65 + 0.35 * sin(_t * 1.9 + ph)
				draw_texture_rect(_soft, Rect2(at - Vector2(4, 4), Vector2(9, 9)), false, Color(0.70, 0.42, 0.90, 0.55 * a * beat))
				draw_rect(Rect2(at, Vector2.ONE), Color(0.90, 0.72, 1.0, 0.95 * a * beat))
			&"needle":
				var lean := signf(sin(_t * 2.4 + ph))
				for i in 3:
					draw_rect(Rect2(at + Vector2(i * lean, i), Vector2.ONE), Color(0.55, 0.36, 0.20, 0.8 * a) if int(ph * 10.0) % 3 else Color(0.36, 0.44, 0.22, 0.8 * a))
			&"midge":
				draw_rect(Rect2(at, Vector2.ONE), Color(0.96, 0.97, 0.66, (0.55 + 0.4 * sin(_t * 7.0 + ph)) * a))
			&"mist":
				var w := 150.0 * float(b[4])
				draw_texture_rect(_soft, Rect2(at - Vector2(w, w * 0.22), Vector2(w * 2.0, w * 0.44)), false, Color(0.80, 0.90, 0.90, 0.46 * a * _shown))
			&"ash":
				draw_rect(Rect2(at, Vector2(1, 1) if float(b[4]) < 1.1 else Vector2(2, 1)), Color(0.82, 0.80, 0.78, 0.8 * a) if int(ph * 10.0) % 9 else Color(1.0, 0.50, 0.20, 0.85 * a * (0.6 + 0.4 * sin(_t * 6.0 + ph))))
			&"wisp":
				var beat := 0.55 + 0.45 * sin(_t * 1.4 + ph)
				draw_texture_rect(_soft, Rect2(at - Vector2(9, 9), Vector2(19, 19)), false, Color(0.50, 0.74, 1.0, 0.42 * a * beat))
				draw_rect(Rect2(at, Vector2.ONE), Color(0.88, 0.96, 1.0, 0.9 * a * beat))
