class_name VengefulGuard
extends SkillFx
## Vengeful Guard (key 9, docs/combat.md): the waiting. A flash over the shield, one ring, then a thin shimmering bow before him and small lights along
## its rim as long as a blow would be answered (the attack's guard_frames). Nobody strikes: it fades and nothing comes. If one does, Player._take_guarded
## begins the counter-attack and CounterSlash shows it.

var _ward: SpellArc
var _next: float = 0.0


static func start(p: Player, a: AttackData) -> SkillFx:
	return VengefulGuard.new().begin(p, a)


func _begin() -> void:
	_ward = bow(20.0, 7.0, 1.15, 8.0)


func _at_frame(f: int) -> void:
	if f == attack.guard_frames.x:
		sound(&"guard_ready", -4.0)
		knight.rig.off_hand.add_child(GlintFx.new())
		wave(position, 6.0, 25.0, 0.34, 5.0)
		shine(aim * 10.0 + Vector2(0, -9), 0.6)


func is_ready() -> bool:
	return not is_over() and now() >= attack.guard_frames.x and now() < attack.guard_frames.y + 1


func _step(delta: float) -> void:
	var on := smoothstep(attack.guard_frames.x - 0.3, attack.guard_frames.x + 0.3, now()) * (1.0 - smoothstep(attack.guard_frames.y + 0.7, attack.guard_frames.y + 1.6, now()))
	on *= 1.0 - smoothstep(0.0, 0.12, _over)
	_ward.place(position + Vector2(aim.x, aim.y * SQUASH) * 1.0)
	_ward.tell(&"outer", 19.5 + 0.8 * sin(_t * 9.0))
	_ward.fade(on * (0.72 + 0.16 * sin(_t * 13.0)))
	_next -= delta
	if is_ready() and _next <= 0.0:
		_next = 0.05
		var at := global_position + spot(_rng.randf_range(-62, 62), 18.0) * Vector2(1, SQUASH)
		var b := fx()
		b.add(Bits.Kind.TWINKLE, at, _rng.randf_range(3.0, 15.0), 0.28, 1.0, Bits.GLINT.get(element, &"steel"), 0.1)
		if element != &"":
			b.puff(element, at, 8.0, Vector2.ZERO, 0.35, 0.5)


func _exit_tree() -> void:
	if is_instance_valid(_ward):
		_ward.queue_free()
