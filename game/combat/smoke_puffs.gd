class_name SmokePuffs
extends Node2D
## Dust and smoke with body: billows that swell, turn and thin out, lit by the day and by a light at the middle (`lamp`).
## SmokePuffs.ring(...): dust driven out along the ground by a blow. SmokePuffs.wisps(...): thin smoke that rises from spots.

const BILLOWS := preload("res://assets/art/fx/storm_slam/smoke.png")
const SHADER := preload("res://game/combat/smoke_puff.gdshader")
const SQUASH := 0.6

static var _stuff: ShaderMaterial

var lamp: float = 0.0
var shade: float = 1.0 ## of its own colour (dark air round it)
var _puffs: Array[Dictionary] = [] # {"node", "v", "t", "life", "from", "to", "late", "thick", "lift", "spin"}
var _rng := RandomNumberGenerator.new()


static func ring(parent: Node, at: Vector2, count: int, reach: float, color: Color = Color("8a7660"), thick: float = 0.5) -> SmokePuffs:
	var s := SmokePuffs.new()
	s._rng.randomize()
	for i in count:
		var w := TAU * (i + s._rng.randf_range(-0.4, 0.4)) / count
		var way := Vector2(cos(w), sin(w) * SQUASH)
		s._puff(way * reach * 0.12, way * reach * s._rng.randf_range(1.1, 1.9), s._rng.randf_range(0.55, 1.0), 6.0, s._rng.randf_range(15.0, 25.0) * reach / 60.0, 0.0,
			thick * s._rng.randf_range(0.7, 1.0), 9.0, color)
	parent.add_child(s)
	s.global_position = at
	return s


static func wisps(parent: Node, at: Vector2, spots: Array[Vector2], color: Color = Color("8f959e")) -> SmokePuffs:
	var s := SmokePuffs.new()
	s._rng.randomize()
	for spot in spots:
		for i in 7: # one after the other: a thread that widens as it climbs
			s._puff(spot + Vector2(s._rng.randf_range(-1, 1), 0), Vector2(s._rng.randf_range(-1.5, 2.5), 0), s._rng.randf_range(1.5, 2.1), 2.5, s._rng.randf_range(9.0, 14.0), i * 0.17,
				0.2 * (1.0 - i * 0.07), s._rng.randf_range(15.0, 20.0), color)
	parent.add_child(s)
	s.global_position = at
	return s


func _puff(at: Vector2, v: Vector2, life: float, from: float, to: float, late: float, thick: float, lift: float, color: Color) -> void:
	if _stuff == null:
		_stuff = ShaderMaterial.new()
		_stuff.shader = SHADER
	var n := Sprite2D.new()
	n.texture = BILLOWS
	n.hframes = 4
	n.frame = _rng.randi_range(0, 3)
	n.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	n.material = _stuff
	n.position = at
	n.rotation = _rng.randf() * TAU
	n.visible = false
	add_child(n)
	_puffs.append({"node": n, "v": v, "t": -late, "life": life, "from": from, "to": to, "thick": thick, "lift": lift, "spin": _rng.randf_range(-0.5, 0.5), "color": color})


func _ready() -> void:
	z_index = 2


func _process(delta: float) -> void:
	for i in range(_puffs.size() - 1, -1, -1):
		var p := _puffs[i]
		var n: Sprite2D = p["node"]
		p["t"] += delta
		var k: float = p["t"] / p["life"]
		if k < 0.0:
			continue
		if k >= 1.0:
			n.queue_free()
			_puffs.remove_at(i)
			continue
		n.position += (p["v"] as Vector2) * pow(1.0 - k, 2.2) * delta * 2.2 - Vector2(0, float(p["lift"]) * delta * (0.4 + 0.6 * k))
		n.rotation += float(p["spin"]) * delta
		n.scale = Vector2.ONE * lerpf(p["from"], p["to"], 1.0 - pow(1.0 - k, 2.4)) / 42.0
		n.visible = true
		var c: Color = (p["color"] as Color) * shade
		n.set_instance_shader_parameter(&"own", Vector4(c.r, c.g, c.b, float(p["thick"]) * smoothstep(0.0, 0.1, k) * pow(1.0 - k, 0.8)))
		var to := -n.position
		n.set_instance_shader_parameter(&"lamp", Vector4(to.x, to.y + 6.0, lamp / (1.0 + to.length() * 0.03), 0.0))
		n.set_instance_shader_parameter(&"turn", n.rotation)
	if _puffs.is_empty():
		queue_free()
