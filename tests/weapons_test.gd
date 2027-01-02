extends SceneTree
## The frame all weapon classes stand in (docs/weapons.md): every class in data/weapon_classes has its eight skills in order, and the rules between weapons: both hands,
## guarding with the weapon, its own stance clips, one count of crowd control on everybody, fine tuning against hunters, monsters and bosses.
## At the end a table of what each class can do on paper, a start for balancing (fights decide, not this table).
##   godot --headless --path . --script res://tests/weapons_test.gd     (must print WEAPONS TEST: PASS)

var fails: int = 0
var player: Player
var spawner: MonsterSpawner


func _initialize() -> void:
	seed(7)
	change_scene_to_file("res://game/main/main.tscn")
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	print("  ok   " if ok else "  FAIL ", what)
	if not ok:
		fails += 1


func _run() -> void:
	await create_timer(1.5).timeout
	player = get_first_node_in_group(&"player") as Player
	spawner = get_first_node_in_group(&"monster_spawner") as MonsterSpawner
	for n in get_nodes_in_group(&"monster"):
		n.queue_free()
	for hordes in root.find_children("*", "GoblinHordes", true, false):
		hordes.process_mode = Node.PROCESS_MODE_DISABLED
	player.face_mouse_on_guard = false
	player.global_position = Vector2(153.5, 120.0) * 16.0
	var classes: Array[WeaponClass] = []
	for file in DirAccess.get_files_at("res://data/weapon_classes"):
		classes.append(load("res://data/weapon_classes/" + file.trim_suffix(".remap")))
	for wc in classes:
		_class(wc)
	await _both_hands()
	await _control()
	_tuning()
	_table(classes)
	print("WEAPONS TEST: %s" % ("PASS" if fails == 0 else "FAIL (%d)" % fails))
	quit(0 if fails == 0 else 1)


func _class(wc: WeaponClass) -> void:
	print("== ", wc.display_name)
	_check(wc.identity != "" and wc.strengths.size() > 0 and wc.weaknesses.size() > 0 and wc.aims.size() == 6, "it says what it is")
	_check(wc.skills.size() == 8, "eight skills")
	var mana := 0.0
	var wide := 0
	for i in wc.skills.size():
		var a := wc.finisher_for(wc.skills[i])
		var does := a != null and a.display_name != "" and a.description != "" and float(wc.skill_rests.get(wc.skills[i], 0.0)) > 0.0
		mana += float(wc.skill_mana.get(wc.skills[i], 0.0))
		if WeaponClass.role_of(i) == WeaponClass.Role.STRIKE:
			does = does and a.damage_scale > 0.0
			wide += 1 if a.max_targets != 1 and (a.shape != AttackData.Shape.ARC or a.arc_degrees >= 60.0) else 0
		else:
			does = does and a.damage_scale == 0.0 and a.poise_damage == 0.0 and a.field == null and a.extra_damage.is_empty()
			does = does and (a.gives != null if WeaponClass.role_of(i) == WeaponClass.Role.AID else a.move_distance > 12.0)
		for element in Elements.ALL:
			does = does and (wc.element_finishers.has("%s/%s" % [element, wc.skills[i]]) or (load("res://data/items/storm_sword.tres") as ItemData).finishers.has(wc.skills[i])) # (the Storm Slam hangs on its sword)
		_check(does, "%d %s (%s), in all elements" % [i + 1, a.display_name, WeaponClass.ROLE_NAMES[WeaponClass.role_of(i)]])
	_check(wide > 0, "at least one against many")
	_check(mana <= player.max_mana, "his mana is enough for all eight once (%.0f)" % mana)
	for what: StringName in WeaponClass.STANCE:
		_check(player.can_play(StringName(wc.clip(what) + "_south")), "a clip for %s" % what)


## A made-up class for both hands on a made-up sword.
func _both_hands() -> void:
	print("== both hands")
	var sword := (load("res://data/items/knight_sword.tres") as ItemData).duplicate() as ItemData
	var wc := sword.weapon_class.duplicate() as WeaponClass
	wc.two_handed = true
	wc.weapon_guard = true
	wc.clips = {&"idle": &"crushing_slash"}
	sword.weapon_class = wc
	player.equipment.equip(load("res://data/items/knight_shield.tres"))
	var before := player.equipment.total(&"defense")
	player.equipment.equip(sword)
	_check(player.equipment.total(&"defense") == before - (load("res://data/items/knight_shield.tres") as ItemData).stat(&"defense"), "the shield on his back gives him nothing")
	player.set_combat_stance(true, false)
	_check(player.rig.off_hand.texture == null and player.idle_animation() == StringName("crushing_slash_" + player.facing), "it stays there, and he stands in the weapon's own way")
	player._set_blocking(true)
	_check(player.is_blocking(), "he guards with the weapon")
	player._set_blocking(false)
	player.equipment.unequip(ItemData.Slot.SECONDARY)
	player._set_blocking(true)
	_check(player.is_blocking(), "without a shield too")
	player._set_blocking(false)
	player.equipment.equip(load("res://data/items/knight_sword.tres"))
	player._set_blocking(true)
	_check(not player.is_blocking(), "sword and shield can't without one")
	player.equipment.equip(load("res://data/items/knight_shield.tres"))
	player.set_combat_stance(false, false)
	await process_frame


func _control() -> void:
	print("== crowd control")
	var kind := (load("res://data/monsters/slime.tres") as MonsterData).duplicate() as MonsterData
	kind.cc_resistance = 0.0
	kind.max_health = 900.0
	var m := spawner.spawn(kind, player.global_position + Vector2(40, 0))
	m.set_physics_process(false)
	var other := Node.new()
	_check(is_equal_approx(m.apply_crowd_control(&"stun", 1.0, player), 1.0) and is_equal_approx(m.apply_crowd_control(&"stun", 1.0, other), 0.6)
		and is_equal_approx(m.apply_crowd_control(&"stun", 1.0, player), 0.3) and m.apply_crowd_control(&"stun", 1.0, other) == 0.0, "100, 60, 30 percent, then none, whoever does it")
	_check(is_equal_approx(m.apply_crowd_control(&"slow", 1.0), 1.0), "a slow is counted apart")
	other.free()
	kind.control_resists = {&"launch": 1.0, &"pull": 0.5}
	_check(m.apply_crowd_control(&"launch", 1.0) == 0.0 and is_equal_approx(m.apply_crowd_control(&"pull", 1.0), 0.5), "it can resist one kind alone")
	_check(is_equal_approx(player.control.apply(&"stun", 1.0, 0.0), 1.0) and is_equal_approx(player.control.apply(&"stun", 1.0, 1.0), 0.6) and is_equal_approx(player.control.apply(&"stun", 1.0, 2.0), 0.3)
		and player.control.apply(&"stun", 1.0, 3.0) == 0.0 and is_equal_approx(player.control.apply(&"stun", 1.0, 30.0), 1.0), "the same for hunters")
	m.queue_free()
	await process_frame


func _tuning() -> void:
	print("== fine tuning")
	var hit := DamageCalc.Hit.new()
	hit.health_damage = 10.0
	hit.by_type = {&"slash": 10.0}
	hit.scale_by(0.9)
	_check(is_equal_approx(hit.health_damage, 9.0) and is_equal_approx(hit.by_type[&"slash"], 9.0), "a hit can be made a little weaker or stronger")
	var wc := WeaponClass.new()
	wc.against_hunters = 0.5
	wc.against_bosses = 0.8
	var foe := KnightFoe.new()
	var m := Monster.new()
	m.data = MonsterData.new()
	var boss := Monster.new()
	boss.data = MonsterData.new()
	boss.data.is_boss = true
	_check(wc.against(foe) == 0.5 and wc.against(m) == 1.0 and wc.against(boss) == 0.8, "apart for hunters, monsters and bosses")
	for n: Node in [foe, m, boss]:
		n.free()


func _seconds(a: AttackData) -> float:
	var last := a.cancel_from_frame if a.cancel_from_frame > 0 else 99
	return player._frames_seconds(StringName("%s_east" % a.animation), 0, last) / a.speed_scale


## Harm a second of plain blows, the harm of all four attacks at once, and how long before each lands.
func _table(classes: Array[WeaponClass]) -> void:
	print("== on paper (base damage 8, the shield 4; no armor)")
	for wc in classes:
		var best := 0.0
		var poise := 0.0
		for row: String in ["LLLL", "HHHH", "LHLH", "HLHL", "LLHH", "HHLL"]:
			var harm := 0.0
			var shaken := 0.0
			var secs := 0.0
			for i in 4:
				var a := wc.blow_for(row.left(i + 1))
				var n := maxi(a.hit_frames.size(), 1)
				harm += a.damage_scale * n * (4.0 if a.source == AttackData.Source.SECONDARY else 8.0)
				shaken += a.poise_damage * n
				secs += _seconds(a)
			best = maxf(best, harm / secs)
			poise = maxf(poise, shaken / secs)
		var burst := 0.0
		var burst_s := 0.0
		var over := 0.0
		for i in 4:
			var a := wc.finisher_for(wc.skills[i])
			var harm := a.damage_scale * (4.0 if a.source == AttackData.Source.SECONDARY else 8.0)
			burst += harm
			burst_s += _seconds(a)
			over += harm / float(wc.skill_rests[wc.skills[i]])
		print("  %-16s blows %.1f harm/s, %.1f poise/s; four attacks %.0f harm in %.1f s, over time +%.1f harm/s; speed on guard x%.2f" % [wc.display_name, best, poise, burst, burst_s, over, wc.combat_speed_forward])
