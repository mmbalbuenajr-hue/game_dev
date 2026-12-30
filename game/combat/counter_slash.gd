class_name CounterSlash
extends SkillFx
## The answer of the Vengeful Guard (docs/combat.md): iron on iron, a star, a ring; then the sword goes round him from right to left in one bright bow
## with pale images of the blade in it, and the air of it runs on. With an element the bow is made of it and, `zone_tick` s later, it does its own to
## everyone the cut went through (`attack.field`).

const BLADE: Array[float] = [70, 82, 84, 58, -4, -74, -112, -112, -112, -112] ## the blade from the aim at each frame, + his right (tool_poses.json "vengeful_counter")
const FROM := 88.0
const TO := -112.0

var _arc: SpellArc
var _head: float = FROM
var _ghost: float = 0.0


static func start(p: Player, a: AttackData) -> SkillFx:
	for n in p.get_tree().get_nodes_in_group(&"skill_fx"):
		if n is CounterSlash and (n as SkillFx).knight == p and (n as SkillFx)._t < 0.2:
			return n
	return CounterSlash.new().begin(p, a)


func _begin() -> void:
	z_index = 2
	_arc = SpellArc.make(get_parent(), element, position, toward(), attack.reach, 14.0, 9.0)
	_arc.fade(0.0)
	var at := aim * 13.0 + Vector2(0, -10)
	ShieldImpact.spawn(knight, global_position + at, aim, 1.8, 1.0)
	wave(position, 8.0, 32.0, 0.3, 4.0, 9.0, 0.0, &"steel").most = 0.35
	fx().burst(&"steel", global_position + aim * 13.0, 10.0, aim, 1.5)
	if element != &"":
		fx().burst(element, global_position + aim * 13.0, 10.0, aim, 0.8)
	shine(at, 1.3)


func _enough() -> float: return 5.0


func _at_frame(f: int) -> void:
	match f:
		3:
			sound(&"counter_slash", 0.0)
			element_sound(-10.0)
			dust(global_position, 5, 10.0, aim)
		5:
			wave(position + Vector2(aim.x, aim.y * SQUASH) * 4.0, attack.reach * 0.7, attack.reach * 1.35, 0.32, 6.0, 1.2)
			if attack.field:
				later(attack.field.zone_tick, _again)


func _step(delta: float) -> void:
	if not is_over():
		var f := int(now())
		if now() >= 2.0:
			_head = minf(_head, lerpf(BLADE[mini(f, 9)], BLADE[mini(f + 1, 9)], now() - f))
		_ghost -= delta
		if now() > 2.6 and now() < 6.0 and _ghost <= 0.0:
			_ghost = 0.02
			ghost_of(knight.rig.main_hand, 0.14)
	_arc.place(position)
	_arc.turn(deg_to_rad(_head), -1.0, 2.6)
	_arc.fade(smoothstep(2.4, 3.0, now()) * (1.0 - smoothstep(6.2, 8.4, now())) * (1.0 - smoothstep(0.0, 0.2, _over)))
	if element != &"" and now() > 2.6 and now() < 6.2 and not is_over():
		fx().puff(element, global_position + spot(_head, attack.reach * 0.88) * Vector2(1, SQUASH), 9.0, aim.rotated(deg_to_rad(_head - 65.0)), 0.8, 100.0 * delta)


func _again() -> void:
	match element:
		&"lightning":
			var cut := AttackResolver.targets(get_tree(), attack, global_position + Vector2(0, -6), aim)
			struck.append_array(cut)
			for m in cut.slice(0, 3):
				leap(m, 1)
			return
		&"holy":
			for i in 3:
				fx().ray(global_position + spot(-40.0 + 40.0 * i, 22.0), 34.0)
		&"earth":
			for i in 4:
				fx().source(&"earth", (global_position + spot(-50.0 + 33.0 * i, attack.field.reach * 0.8)).round(), 3.0, 0.3, 0.8)
		&"water", &"wind":
			wave(position, attack.reach * 0.7, attack.field.reach + 6.0, 0.45, 11.0, 1.3)
	strike(global_position, aim)


func _exit_tree() -> void:
	if is_instance_valid(_arc):
		_arc.queue_free()
