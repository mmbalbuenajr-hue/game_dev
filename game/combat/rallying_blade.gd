class_name RallyingBlade
extends SkillFx
## Rallying Blade (key 10, docs/combat.md): what is seen of it: sparks as the sword is struck on the shield, then, blade up, rings of bright steel (and
## of his element) run out as far as the boon reaches, dust with them, a streak of light up along the sword, small gold motes that hang. It is a call to
## fight, not a spell. The boon (AttackData.gives, gives_radius) is given by Player._give; BoonAura shows it on everybody who has it.

const CLASH := 3
const RAISED := 6


static func start(p: Player, a: AttackData) -> SkillFx:
	return RallyingBlade.new().begin(p, a)


func _stays() -> float: return 0.9


func _enough() -> float: return RAISED


func _at_frame(f: int) -> void:
	match f:
		1:
			dust(global_position + aim * 4.0, 3, 6.0)
		CLASH:
			sound(&"rally", 0.0)
			knight.shake_camera(1.5)
			var at := knight.rig.off_hand.global_position
			fx().burst(&"steel", Vector2(at.x, global_position.y + 2), global_position.y + 2 - at.y, Vector2.ZERO, 1.3)
			wave(position, 5.0, 17.0, 0.26, 5.0, 9.0, 0.0, &"steel")
			shine(at - global_position, 1.0)
		RAISED:
			_call()


func _call() -> void:
	var far := maxf(attack.gives_radius, 40.0)
	element_sound(-10.0)
	wave(position, 8.0, far, 0.62, 6.0, 9.0, 0.0, &"steel")
	wave(position, 8.0, far * 0.94, 0.7, 7.0, 9.0, 0.09, &"holy" if element == &"" else element) # (white and gold: bright steel, no one element)
	dust(global_position, 16, 24.0)
	var h := knight.rig.main_hand
	var tip := h.global_position if h else global_position + Vector2(0, -20)
	for i in 3:
		fx().ray(Vector2(tip.x - 2 + 2 * i, global_position.y + 1), 62.0 - 12.0 * absf(i - 1))
	h.add_child(GlintFx.new())
	var b := fx()
	for i in 22:
		var a := Vector2.from_angle(TAU * i / 22.0)
		var m := b.add(Bits.Kind.DOT, global_position + a * Vector2(1, SQUASH) * _rng.randf_range(10.0, far * 0.6), _rng.randf_range(2.0, 16.0), _rng.randf_range(0.6, 1.2), 1.0, &"gold", 0.0)
		m.vz = _rng.randf_range(9.0, 24.0)
		m.sway = 2.0
	if element != &"":
		for i in 8:
			b.puff(element, global_position + spot(45.0 * i, 14.0), 10.0, aim.rotated(TAU * i / 8.0), 0.9, 2.0)
	shine(Vector2(0, -26), 1.3)
	for p in Coop.players(get_tree()): # it reaches a friend: a small ring round him
		if p != knight and p.global_position.distance_to(knight.global_position) <= attack.gives_radius:
			later(0.25, func() -> void:
				if is_instance_valid(p):
					wave(p.drawn_position(), 4.0, 18.0, 0.35, 5.0))
