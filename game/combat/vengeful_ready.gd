class_name VengefulReady
extends SkillFx
## The blow went into the Vengeful Guard (docs/combat.md): iron on iron, a star, a ring, the shield jolts; then the sword drinks it: lights run from the shield to the
## blade, which glows from now on (the boon Vengeance, BoonAura) till he strikes. He does not strike by himself. `paid`: what is seen when that blow lands.


static func start(p: Player, a: AttackData) -> SkillFx:
	return VengefulReady.new().begin(p, a)


func _enough() -> float: return 1.0


func _begin() -> void:
	z_index = 2
	var at := aim * 13.0 + Vector2(0, -10)
	ShieldImpact.spawn(knight, global_position + at, aim, 1.8, 1.0)
	wave(position, 8.0, 32.0, 0.3, 4.0, 9.0, 0.0, &"steel").most = 0.35
	wave(position, 10.0, 27.0, 0.34, 7.0, 1.2)
	fx().burst(&"steel", global_position + aim * 13.0, 10.0, aim, 1.5)
	if element != &"":
		fx().burst(element, global_position + aim * 13.0, 10.0, aim, 0.8)
	shine(at, 1.3)
	dust(global_position - aim * 5.0, 6, 9.0, -aim)


func _at_frame(f: int) -> void:
	match f:
		2: # from the shield into the sword
			var hand := knight.rig.main_hand.global_position
			for i in 9:
				var from := global_position + aim * 12.0 + aim.orthogonal() * _rng.randf_range(-8.0, 8.0)
				var way := (hand - from - Vector2(0, -14)) * 4.5
				fx().gust(from, _rng.randf_range(5.0, 15.0), way, 0.2, 8.0, Bits.GLINT.get(element, &"gold") if element != &"" else &"gold")
		3:
			sound(&"guard_ready", -5.0)
			element_sound(-12.0)
			knight.rig.main_hand.add_child(GlintFx.new())
			shine(Vector2(0, -20), 0.8)


## The empowered blow has struck `m`.
static func paid(who: Player, m: Monster, element_: StringName) -> void:
	var at := m.global_position + Vector2(0, 1)
	var way := (m.global_position - who.global_position).normalized()
	var b := Bits.of(who)
	b.burst(&"steel", at, 10.0, way, 1.2)
	b.burst(element_ if element_ != &"" else &"fire", at, 9.0, way, 0.7)
	SpellArc.wave(who.get_parent(), element_ if element_ != &"" else &"steel", m.global_position, 5.0, 26.0, 0.3, 7.0)
	ImpactFx.spawn(who.get_parent(), m.hurt_box().get_center(), way, &"slash", 2.2)
	who.play_sound(&"counter_slash")
