class_name TideWave
extends Node2D
## A wave that runs over the land: a wall of water `wide` px to either side of its middle, going `far` px straight on. It hurts whoever it reaches, once
## (a dash goes through it), wets him, and is gone. The Drowned King and the Mireborn call them.

const FAST := 128.0

var way := Vector2.RIGHT
var wide: float = 40.0
var far: float = 200.0
var damage: float = 0.0
var by: Monster
var _gone: float = 0.0
var _done: Array = []
var _bit: float = 0.0
var _t: float = 0.0


static func go(world: Node, at: Vector2, way_: Vector2, wide_: float, far_: float, harm: float, who: Monster) -> void:
	var w := TideWave.new()
	w.way = way_.normalized()
	w.wide = wide_
	w.far = far_
	w.damage = harm
	w.by = who
	w.position = at
	w.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	world.add_child(w)
	GoblinFx.sound(world, &"wave", at)


func _process(delta: float) -> void:
	_t += delta
	var step := FAST * delta * (0.4 + 0.6 * smoothstep(0.0, 0.4, _t))
	position += way * Vector2(1.0, 0.8) * step
	_gone += step
	if _gone > far:
		queue_free()
		return
	queue_redraw()
	var side := way.orthogonal() * Vector2(1.0, 0.8)
	_bit -= delta
	if _bit <= 0.0:
		_bit = 0.03
		Bits.of(self).puff(&"water", global_position + side * randf_range(-wide, wide), randf_range(2.0, 12.0), way * 0.8, 0.9)
	if damage <= 0.0:
		return
	for p in Coop.players(get_tree()):
		if p in _done or p.is_knocked_out() or p.is_flying() or p.lift > Monster.CLIMB:
			continue
		var d := p.global_position - global_position
		if absf(d.dot(way)) < 9.0 and absf(d.dot(way.orthogonal())) < wide + 4.0:
			_done.append(p)
			if not p.is_dashing():
				p.take_hit(damage, global_position - way * 20.0, by if is_instance_valid(by) else null)


func _draw() -> void:
	var k := smoothstep(0.0, 0.25, _t) * smoothstep(far, far - 40.0, _gone)
	var side := way.orthogonal() * Vector2(1.0, 0.8)
	var n := int(wide * 2.0)
	for i in n + 1:
		var s := i / float(n) * 2.0 - 1.0
		var tall := (13.0 + 3.0 * sin(s * 7.0 + _t * 9.0)) * (1.0 - pow(absf(s), 4.0)) * k
		var foot := (side * s * wide - way * Vector2(1.0, 0.8) * absf(s) * 9.0).round()
		draw_rect(Rect2(foot + Vector2(0, -tall), Vector2(2, tall + 2)), Color(0.12, 0.34, 0.42, 0.72 * k))
		draw_rect(Rect2(foot + Vector2(0, -tall * 0.62), Vector2(2, tall * 0.3)), Color(0.27, 0.58, 0.64, 0.6 * k))
		draw_rect(Rect2(foot + Vector2(0, -tall - 1 + roundf(sin(i * 2.3 + _t * 14.0))), Vector2(2, 2)), Color(0.88, 0.97, 0.98, 0.9 * k))
		if i % 3 == 0:
			draw_rect(Rect2(foot + Vector2(0, 1), Vector2(3, 1)), Color(0.8, 0.94, 0.96, 0.45 * k))
