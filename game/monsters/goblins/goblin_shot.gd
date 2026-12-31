class_name GoblinShot
extends Node2D
## An arrow, or a shaman's green fire, on its way. It flies straight on (so he can step aside), sticks in trees and walls, goes through whoever dashes. The
## host's one hurts; a mate's copy only flies.

const LONG := 270.0 ## px it carries
const HIGH := 10.0

var what: StringName = &"arrow"
var way := Vector2.RIGHT
var speed: float = 190.0
var damage: float = 0.0
var by: Monster
var tone: StringName = &"" ## a fire's (GoblinFx.TONES)
var move: MonsterMove
var _gone: float = 0.0
var _stuck: float = -1.0
var _t: float = 0.0


static func fly(parent: Node, from: Vector2, dir: Vector2, sort: StringName, fast: float, harm: float, who: Monster, tone_: StringName = &"") -> GoblinShot:
	var s := GoblinShot.new()
	s.what = sort
	s.way = dir.normalized()
	s.speed = fast
	s.damage = harm
	s.by = who
	s.tone = tone_
	s.position = from
	if who is Goblin:
		s.move = (who as Goblin)._move
	s.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	parent.add_child(s)
	return s


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()
	if _stuck >= 0.0:
		_stuck -= delta
		modulate.a = clampf(_stuck * 2.0, 0.0, 1.0)
		if _stuck < 0.0:
			queue_free()
		return
	var step := speed * delta
	position += way * step
	_gone += step
	if what == &"fire":
		if randf() < delta * 34.0:
			Bits.of(self).puff(GoblinFx.bits(tone), global_position, HIGH, -way, 0.5)
	for who in Coop.players(get_tree()):
		if who.is_dashing() or who.is_knocked_out() or who.is_flying() or who.lift > Monster.CLIMB:
			continue
		var d := who.global_position + Vector2(0, -2) - global_position
		if Vector2(d.x, d.y * 1.2).length() < (8.0 if what != &"fire" else 10.0):
			if damage > 0.0:
				Goblin.strike_late(by if is_instance_valid(by) else null, move, who, global_position - way * 14.0, damage)
			_break()
			queue_free()
			return
	var q := PhysicsPointQueryParameters2D.new()
	q.position = global_position
	q.collision_mask = 1
	var wall := not get_world_2d().direct_space_state.intersect_point(q, 1).is_empty()
	if wall or _gone > LONG:
		_break()
		if what != &"fire":
			_stuck = 2.5
		else:
			queue_free()


func _break() -> void:
	if what == &"fire":
		Bits.of(self).burst(GoblinFx.bits(tone), global_position, HIGH, way, 0.55)
		GoblinFx.sound(self, &"goblin_fire", global_position, 1.3)
	else:
		GoblinFx.sound(self, &"arrow_hit", global_position)


func _draw() -> void:
	if what == &"fire":
		var core := GoblinFx.tone(tone if tone != &"" else &"witch")
		var r := 3.4 + 0.7 * sin(_t * 31.0)
		for q: Array in [[r + 1.6, Color(core.darkened(0.55), 0.55)], [r, core.darkened(0.15)], [r - 1.6, core.lerp(Color.WHITE, 0.6)]]:
			var n := ceili(q[0])
			for y in range(-n, n + 1):
				var w := roundf(sqrt(maxf(float(q[0]) * float(q[0]) - y * y, 0.0)))
				if w > 0.0:
					draw_rect(Rect2(-w, y - HIGH, w * 2.0, 1), q[1])
		draw_rect(Rect2(-3, -1, 6, 2), Color(0, 0, 0, 0.25))
		return
	var low := 4.0 if _stuck >= 0.0 else HIGH
	var tail := -(way * Vector2(1.0, 0.8)).normalized() * 10.0
	if _stuck < 0.0:
		draw_rect(Rect2(-3, -1, 6, 1), Color(0, 0, 0, 0.25))
	if what == &"thorn":
		for i in 8:
			var p := (tail * 0.8 * i / 7.0).round() + Vector2(0, -low)
			draw_rect(Rect2(p + Vector2(0, 1), Vector2.ONE * (1.0 if i < 3 else 2.0)), Color("171018", 0.8))
			draw_rect(Rect2(p, Vector2.ONE * (1.0 if i < 4 else 2.0)), Color("e8d8a8") if i < 2 else Color("7a4a68") if i < 5 else Color("4a3048"))
		return
	for i in 11:
		var p := (tail * i / 10.0).round() + Vector2(0, -low)
		var c := Color("dfe6e8") if i < 2 else Color("22242c") if i > 7 else Color("9a7440")
		draw_rect(Rect2(p + Vector2(0, 1), Vector2.ONE), Color("1a1412", 0.7))
		draw_rect(Rect2(p, Vector2.ONE * (1.0 if i <= 7 else 2.0)), c)
