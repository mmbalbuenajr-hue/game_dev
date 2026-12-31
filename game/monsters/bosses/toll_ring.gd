class_name TollRing
extends Node2D
## (Others use it too: `kind` gives its light, `inward` lets it close in from outside.)
## One toll of the Forgotten Knight's bell: a ring of cold light runs outward over the ground, with a gap in it. It hurts whoever it runs over, once; whoever
## stands in the gap, dashes or is off the ground is spared. Each PC hurts only the hunters it answers for (the host's one: `damage` > 0).

const SQUASH := 0.6
const FAST := 118.0
const GAP := 0.62 ## rad, half of it
const FAR := 300.0
const BELL := preload("res://assets/art/monsters/dead/bell.png")

var damage: float = 0.0
var gap: float = 0.0
var by: Monster
var kind: StringName = &"grave"
var inward: bool = false
var _r: float = 20.0
var _done: Array = []
var _bit: float = 0.0


static func go(world: Node, at: Vector2, gap_: float, harm: float, who: Monster, kind_: StringName = &"grave", inward_: bool = false) -> void:
	var t := TollRing.new()
	t.kind = kind_
	t.inward = inward_
	if inward_:
		t._r = 210.0
	t.damage = harm
	t.gap = gap_
	t.by = who
	var low := world.get_tree().get_first_node_in_group(&"farm_land") as Node
	var under := low.get_parent() if low and low.get_parent() else world
	under.add_child(t)
	if low and low.get_parent():
		under.move_child(t, low.get_index() + 1)
	t.global_position = at.round()
	if kind_ == &"grave":
		GoblinFx.sound(world, &"bell_toll", at)
		Bell.swing(world, at)
	else:
		GoblinFx.sound(world, &"club_slam", at, 0.8)


func _process(delta: float) -> void:
	_r += FAST * delta * (-0.62 if inward else 1.0)
	if _r > FAR or _r < 14.0:
		queue_free()
		return
	queue_redraw()
	_bit -= delta
	if _bit <= 0.0:
		_bit = 0.03
		var a := randf() * TAU
		if absf(angle_difference(a, gap)) > GAP:
			Bits.of(self).puff(GoblinFx.bits(kind), global_position + Vector2.from_angle(a) * _r * Vector2(1.0, SQUASH), 2.0, Vector2.from_angle(a) * 0.5, 0.8)
	if damage <= 0.0:
		return
	for p in Coop.players(get_tree()):
		if p in _done or p.is_knocked_out() or p.is_flying() or p.lift > Monster.CLIMB:
			continue
		var d := (p.global_position - global_position) * Vector2(1.0, 1.0 / SQUASH)
		if absf(d.length() - _r) < 6.0:
			_done.append(p)
			if absf(angle_difference(d.angle(), gap)) > GAP and not p.is_dashing():
				p.take_hit(damage, global_position, by if is_instance_valid(by) else null)


func _draw() -> void:
	var k := smoothstep(FAR, FAR * 0.6, _r) if not inward else smoothstep(14.0, 40.0, _r) * smoothstep(212.0, 190.0, _r)
	var c := GoblinFx.tone(kind)
	var n := int(_r * 1.7)
	for ring: Array in [[0.0, c.lerp(Color.WHITE, 0.8), 0.95, 2.0], [-3.0, c.lerp(Color.WHITE, 0.25), 0.6, 2.0], [-7.0, c.darkened(0.1), 0.32, 3.0], [-13.0, c.darkened(0.3), 0.15, 4.0]]:
		var r := _r + float(ring[0])
		if r < 2.0:
			continue
		for i in n:
			var a := TAU * i / n
			var off := absf(angle_difference(a, gap))
			if off < GAP:
				continue
			var p := (Vector2.from_angle(a) * (r + 1.6 * sin(a * 9.0 + _r * 0.05)) * Vector2(1.0, SQUASH)).round()
			draw_rect(Rect2(p, Vector2(4.4, float(ring[3]) * 0.7).ceil()), Color(ring[1], float(ring[2]) * k * smoothstep(GAP, GAP + 0.12, off)))


## The bell itself: it hangs in the air over him, pale, and swings; it goes after a while when nobody rings it.
class Bell extends Node2D:
	static var one: Bell
	var left: float = 2.6
	var _t: float = 0.0
	var _hard: float = 0.0

	static func swing(world: Node, at: Vector2) -> void:
		if not is_instance_valid(one):
			one = Bell.new()
			world.add_child(one)
			one.modulate.a = 0.0
			one.z_index = 6
		one.global_position = at + Vector2(0, 1)
		one.left = 2.6
		one._t = 0.0
		one._hard = 1.0

	func _process(delta: float) -> void:
		_t += delta
		left -= delta
		_hard = maxf(_hard - delta * 0.45, 0.0)
		modulate.a = move_toward(modulate.a, 0.62 if left > 0.0 else 0.0, delta * 1.6)
		if left <= 0.0 and modulate.a <= 0.0:
			queue_free()
		queue_redraw()

	func _draw() -> void:
		var size := BELL.get_size()
		draw_set_transform(Vector2(0, -246), sin(_t * 4.4) * 0.30 * _hard, Vector2.ONE)
		for o: Vector2 in [Vector2(-2, 0), Vector2(2, 0), Vector2(0, -2), Vector2(0, 2)]:
			draw_texture(BELL, Vector2(-size.x / 2.0, 0) + o, Color(0.5, 0.8, 1.0, 0.22 + 0.4 * _hard))
		draw_texture(BELL, Vector2(-size.x / 2.0, 0), Color(0.82 + 0.5 * _hard, 0.95 + 0.4 * _hard, 1.15 + 0.5 * _hard, 1.0))
