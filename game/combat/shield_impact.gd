class_name ShieldImpact
extends Node2D
## A blow landing on the raised shield, drawn pixel by pixel: a white star where it strikes, a curved
## ward of light flaring along the shield's side of him, streaks of sparks thrown back at the attacker
## and, for heavy blows (`power` over 1), a second ward and splinters. With `broken` the shield gives
## way: a big ring, and boards and iron flying off, bouncing and lying a moment before they fade.
## Its colour tells how much the shield has left after the blow (STAGES): steel blue sound, gold worn,
## orange weak, red about to break.
## ShieldImpact.spawn(player, at, toward, power, share, broken). Frees itself.

## [the shield has more than this share left, colour], strongest first.
const STAGES: Array[Array] = [[0.7, Color("6fb4ff")], [0.45, Color("ffd34a")], [0.25, Color("ff8a24")], [-1.0, Color("ff2f28")]]
const PIECES: Array[Color] = [Color("7a5638"), Color("5a3d28"), Color("9a7a52"), Color("8f979e"), Color("5f676e")]
const WARD_TIME := 0.36
const SPARK_TIME := 0.3

var toward: Vector2 = Vector2.RIGHT
var power: float = 1.0
var broken: bool = false
var color: Color = Color.WHITE
var _t: float = 0.0
var _body: Vector2 # his middle, relative to the point struck
var _sparks: Array[Dictionary] = []
var _pieces: Array[Dictionary] = []


static func spawn(owner_node: Node2D, at: Vector2, direction: Vector2, strength: float = 1.0,
		share_left: float = 1.0, shattered: bool = false) -> ShieldImpact:
	var fx := ShieldImpact.new()
	fx.toward = direction if direction != Vector2.ZERO else Vector2.DOWN
	fx.power = strength
	fx.broken = shattered
	fx.color = color_for(share_left)
	fx.z_index = 5
	var struck := (at + fx.toward * 5.0).round()
	fx._body = owner_node.global_position + Vector2(0, -11) - struck
	owner_node.get_parent().add_child(fx)
	fx.global_position = struck
	return fx


## The colour for a shield with `share_left` (0..1) of its strength.
static func color_for(share_left: float) -> Color:
	for stage in STAGES:
		if share_left > float(stage[0]):
			return stage[1]
	return STAGES[-1][1]


func _ready() -> void:
	for i in int(5 + 6 * power):
		_sparks.append({"dir": toward.rotated(randf_range(-0.85, 0.85)), "speed": randf_range(50.0, 95.0) * (0.7 + 0.4 * power),
			"life": randf_range(0.5, 1.0) * SPARK_TIME, "hot": randf() < 0.4})
	var count := 16 if broken else (4 if power > 1.0 else 0)
	for i in count:
		_pieces.append({"p": Vector2.ZERO, "v": toward.rotated(randf_range(-1.6, 1.6)) * randf_range(12.0, 55.0 if broken else 30.0),
			"z": 9.0, "vz": randf_range(30.0, 85.0), "size": Vector2(randi_range(1, 4 if broken else 2), randi_range(1, 2)),
			"color": PIECES.pick_random()})


func _process(delta: float) -> void:
	_t += delta
	for c in _pieces:
		if c["z"] <= 0.0 and absf(c["vz"]) < 12.0:
			continue
		c["p"] += c["v"] * delta
		c["vz"] -= 260.0 * delta
		c["z"] += c["vz"] * delta
		if c["z"] <= 0.0:
			c["z"] = 0.0
			c["vz"] = -c["vz"] * 0.35
			c["v"] *= 0.5
	if _t > (1.3 if broken else 0.7):
		queue_free()
	queue_redraw()


func _draw() -> void:
	_draw_ward()
	if broken and _t < 0.4:
		var k := 1.0 - pow(1.0 - _t / 0.4, 2.0)
		_arc(_body, 10.0 + 24.0 * k, 0.0, PI, Color(color.lightened(0.4), 1.0 - k))
		_arc(_body, 7.0 + 20.0 * k, 0.0, PI, Color(color, 0.8 * (1.0 - k)))
	for s in _sparks:
		var k: float = _t / s["life"]
		if k >= 1.0:
			continue
		var far: float = s["speed"] * _t * (1.0 - 0.45 * k)
		var tail := (4.0 + 3.0 * power) * (1.0 - k)
		var tint := color if s["hot"] else color.lightened(0.55)
		_line(s["dir"] * maxf(far - tail, 0.0), s["dir"] * far, Color(tint, 1.0 - k * k))
	var fade := clampf(((1.3 if broken else 0.7) - _t) / 0.3, 0.0, 1.0)
	for c in _pieces: # lying on the ground at his feet's height, thrown up by z
		var ground: Vector2 = c["p"] + Vector2(0, 9)
		draw_rect(Rect2((ground - Vector2(0, c["z"])).round(), c["size"]), Color(c["color"], fade))
	# the star where it struck
	if _t < 0.1:
		var r := roundf((5.0 + 3.0 * power) * (1.0 - _t / 0.1 * 0.7))
		draw_rect(Rect2(-r, 0, r * 2.0 + 1.0, 1), Color.WHITE)
		draw_rect(Rect2(0, -r, 1, r * 2.0 + 1.0), Color.WHITE)
		var d := roundf(r * 0.5)
		_line(Vector2(-d, -d), Vector2(d, d), color)
		_line(Vector2(-d, d), Vector2(d, -d), color)
		draw_rect(Rect2(-2, -2, 5, 5), Color.WHITE)


## The ward: an arc of light round his shield side, pushed outward as it fades.
func _draw_ward() -> void:
	if _t >= WARD_TIME:
		return
	var k := _t / WARD_TIME
	var a := 1.0 - k * k
	var r := 14.0 + 5.0 * power * (1.0 - pow(1.0 - k, 2.0))
	var half := deg_to_rad(58.0) * (1.0 - 0.3 * k)
	_arc(_body, r, toward.angle(), half, Color(color.lightened(0.45), a))
	_arc(_body, r - 1.0, toward.angle(), half * 0.92, Color(color, a))
	_arc(_body, r - 2.0, toward.angle(), half * 0.75, Color(color, a * 0.7))
	if power > 1.0:
		_arc(_body, r + 4.0 + 5.0 * k, toward.angle(), half * 0.7, Color(color, a * 0.6))


func _arc(centre: Vector2, r: float, angle: float, half: float, c: Color) -> void:
	var steps := int(maxf(8.0, r * half * 2.5))
	var last := Vector2(INF, INF)
	for i in steps + 1:
		var a := angle - half + 2.0 * half * i / steps
		var p := (centre + Vector2(cos(a), sin(a) * 0.85) * r).round()
		if p != last:
			draw_rect(Rect2(p, Vector2.ONE), c)
			last = p


func _line(a: Vector2, b: Vector2, c: Color) -> void:
	var n := int(maxf(absf(b.x - a.x), absf(b.y - a.y)))
	for i in n + 1:
		draw_rect(Rect2(a.lerp(b, float(i) / maxf(n, 1)).round(), Vector2.ONE), c)
