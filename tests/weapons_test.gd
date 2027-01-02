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
	await _in_hand(classes)
	await _its_own()
	await _both_hands()
	await _control()
	_tuning()
	player.equipment.equip(load("res://data/items/knight_helm.tres"))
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
		if a.art != &"": # (docs/arts.md: what it does is in its script, and every number has a name)
			does = does and not a.numbers.is_empty() and ResourceLoader.exists("res://game/combat/arts/%s_arts.gd" % a.art.get_slice("/", 0))
		elif WeaponClass.role_of(i) == WeaponClass.Role.STRIKE:
			does = does and a.damage_scale > 0.0
			wide += 1 if a.max_targets != 1 and (a.shape != AttackData.Shape.ARC or a.arc_degrees >= 60.0) else 0
		else:
			does = does and a.damage_scale == 0.0 and a.poise_damage == 0.0 and a.field == null and a.extra_damage.is_empty()
			does = does and (a.gives != null if WeaponClass.role_of(i) == WeaponClass.Role.AID else a.move_distance > 12.0)
		for element in Elements.ALL:
			does = does and (WeaponForms.of(a, element) != a or wc.element_finishers.has("%s/%s" % [element, wc.skills[i]]) or (load("res://data/items/storm_sword.tres") as ItemData).finishers.has(wc.skills[i])) # (the Storm Slam hangs on its sword)
		_check(does, "%d %s (%s), in all elements" % [i + 1, a.display_name, WeaponClass.ROLE_NAMES[WeaponClass.role_of(i)]])
	if _arts(wc):
		wide = 1
	_check(wide > 0, "at least one against many")
	_check(mana <= player.max_mana, "his mana is enough for all eight once (%.0f)" % mana)
	for what: StringName in WeaponClass.STANCE:
		_check(player.can_play(StringName(wc.clip(what) + "_south")), "a clip for %s" % what)


func _arts(wc: WeaponClass) -> bool:
	return wc.finisher_for(wc.skills[0]).art != &""


## The plain steel weapon of a class.
func _steel(wc: WeaponClass) -> ItemData:
	var id := wc.resource_path.get_file().get_basename()
	return load("res://data/items/knight_%s.tres" % ("sword" if id == "sword_shield" else id))


func _take(id: String) -> void:
	while player.current_attack():
		await physics_frame
	player.boons.clear()
	player.rest_skills()
	player.health = player.max_health
	player.mana = player.max_mana
	player.equipment.equip(load("res://data/items/%s.tres" % id))
	player.equipment.unequip(ItemData.Slot.HEAD) # (no lucky blows: they would spoil the measures)
	player.set_combat_stance(false, false)
	player.set_combat_stance(true, false)
	player.global_position = Vector2(153.5, 120.0) * 16.0
	player.reset_physics_interpolation()
	await physics_frame


func _dummy(off: Vector2, moving: bool = false) -> Monster:
	var kind := (load("res://data/monsters/slime.tres") as MonsterData).duplicate() as MonsterData
	kind.max_health = 9000.0
	kind.max_poise = 9000.0
	kind.armor = 0.0
	kind.multipliers = {}
	var m := spawner.spawn(kind, player.global_position + off)
	m.set_physics_process(moving)
	return m


## He does skill `slot` toward `way`; waits till it is over, and a little more (arrows, spells).
func _do(slot: int, way: Vector2, more: float = 0.7) -> bool:
	player.mana = player.max_mana
	var did := player.use_skill(slot, player.global_position + way)
	await physics_frame
	while player.current_attack():
		await physics_frame
	var t := 0.0
	while t < more:
		await physics_frame
		t += 1.0 / 60.0
	return did


## Every skill of every later class, done for real: the four attacks hurt the one before him, the other four hurt nobody.
func _in_hand(classes: Array[WeaponClass]) -> void:
	print("== in his hands")
	for wc in classes:
		var id := wc.resource_path.get_file().get_basename()
		if id == "sword_shield" or _arts(wc): # (tests/skills_test.gd; tests/arts_test.gd)
			continue
		var far := 20.0 if id in ["gauntlet", "daggers"] else 34.0
		var hurt: Array[String] = []
		for i in 8:
			await _take("storm_" + id)
			var m := _dummy(Vector2(far, 0))
			var did := await _do(i, Vector2(far, 0), 1.2 if i < 4 else 0.3)
			var harm := m.data.max_health - m.health
			var right := did and (harm > 0.0 if i < 4 else harm == 0.0)
			if i in [4, 5]:
				right = right and player.global_position.distance_to(Vector2(153.5, 120.0) * 16.0) > 16.0
			if i >= 6:
				right = right and player.boons.active().size() > 0
			if not right:
				hurt.append("%s (%.0f harm)" % [wc.skills[i], harm])
			m.queue_free()
		_check(hurt.is_empty(), "%s: four strike, two move, two strengthen %s" % [wc.display_name, "" if hurt.is_empty() else str(hurt)])
		await _take("storm_" + id)
		var m := _dummy(Vector2(far, 0))
		player.combat_input(&"light", m.global_position)
		await _do(-1, Vector2.RIGHT, 0.9)
		_check(m.health < m.data.max_health, "%s: a click strikes" % wc.display_name)
		m.queue_free()


func _harm(slot: int, m: Monster, way: Vector2, more: float = 0.7) -> float:
	var had := m.health
	await _do(slot, way, more)
	return had - m.health


## What only one class can do.
func _its_own() -> void:
	print("== what is each one's own")
	# the spear: its point
	await _take("knight_spear")
	var near := _dummy(Vector2(14, 0))
	var a := await _harm(0, near, Vector2.RIGHT * 40)
	near.queue_free()
	await _take("knight_spear")
	var far := _dummy(Vector2(60, 0))
	var b := await _harm(0, far, Vector2.RIGHT * 40)
	far.queue_free()
	_check(b > a * 1.1, "the spear: the point hurts more than the shaft (%.0f, %.0f)" % [b, a])
	# the battleaxe: wounds, and the blow for them
	await _take("knight_battleaxe")
	var m := _dummy(Vector2(26, 0))
	a = await _harm(3, m, Vector2.RIGHT * 26)
	await _take("knight_battleaxe")
	await _do(1, Vector2.RIGHT * 26, 0.1)
	_check(m.statuses.has(&"rend"), "the battleaxe: Rend leaves a wound")
	b = await _harm(3, m, Vector2.RIGHT * 26, 0.1)
	_check(b > a * 1.2, "and Headsman's Fall asks for it (%.0f, %.0f)" % [b, a])
	m.queue_free()
	# the staff: the ward takes blows, the spell finds its place, Rift Step keeps to free ground
	await _take("knight_staff")
	await _do(6, Vector2.RIGHT * 20, 0.1)
	player._invulnerable = 0.0
	var had := player.health
	player.take_hit(10.0, player.global_position + Vector2(-20, 0))
	_check(player.health == had, "the staff: the ward takes the blow (%.1f)" % (had - player.health))
	await create_timer(1.0).timeout
	await _take("knight_staff")
	m = _dummy(Vector2(88, 0))
	var other := _dummy(Vector2(30, 0))
	await _do(1, Vector2(88, 0), 1.4)
	_check(m.health < m.data.max_health and other.health == other.data.max_health, "a rune bursts where he points, not on the way there (%.0f, %.0f, %s)" % [m.data.max_health - m.health, other.data.max_health - other.health, m.global_position - player.global_position])
	m.queue_free()
	other.queue_free()
	# the bow: through a row, each a little less; nailed down
	await _take("knight_bow")
	var row: Array[Monster] = [_dummy(Vector2(40, 0)), _dummy(Vector2(66, 0)), _dummy(Vector2(92, 0))]
	await _do(0, Vector2.RIGHT * 90, 1.0)
	var harms := row.map(func(n: Monster) -> float: return n.data.max_health - n.health)
	_check(harms[0] > harms[1] and harms[1] > harms[2] and harms[2] > 0.0, "the bow: one arrow through three, each time weaker %s" % str(harms.map(func(h: float) -> int: return roundi(h))))
	await _take("knight_bow")
	await _do(2, Vector2.RIGHT * 90, 0.5)
	_check(row[0].statuses.has(&"pinned") and not row[1].statuses.has(&"pinned"), "and one that nails the first to the ground")
	for n in row:
		n.queue_free()
	# the gauntlets: a flurry, and quicker fists
	await _take("knight_gauntlet")
	m = _dummy(Vector2(18, 0))
	var blows := [0]
	m.damaged.connect(func(_who: Monster, _much: float) -> void: blows[0] += 1)
	a = await _harm(3, m, Vector2.RIGHT * 18, 0.1)
	_check(a > 20.0 and blows[0] >= 8, "the gauntlets: a hundred fists (%d blows, %.0f harm)" % [blows[0], a])
	var speed: float = player._hastened(player.weapon_class().attack_for(&"light", 0))
	await _do(7, Vector2.RIGHT, 0.05)
	_check(player._hastened(player.weapon_class().attack_for(&"light", 0)) > speed, "and the rhythm makes the next blows quicker")
	m.queue_free()
	# the greatsword: might in the next blow alone
	await _take("knight_greatsword")
	m = _dummy(Vector2(34, 0))
	a = await _harm(0, m, Vector2.RIGHT * 34, 0.1)
	await _take("knight_greatsword")
	await _do(7, Vector2.RIGHT * 34, 0.0)
	b = await _harm(0, m, Vector2.RIGHT * 34, 0.1)
	_check(b > a * 1.25 and not player.boons.has(&"might"), "the greatsword: Focused Might is in the next blow, then it is spent (%.0f, %.0f)" % [b, a])
	m.queue_free()
	# thrown up and pulled: only what isn't too heavy
	await _take("knight_gauntlet")
	m = _dummy(Vector2(18, 0))
	m.data.cc_resistance = 0.0
	player.use_skill(1, m.global_position)
	var high := 0.0
	var stood := {}
	for n in m.get_children():
		if n is Node2D:
			stood[n] = (n as Node2D).position.y
	for i in 70:
		await physics_frame
		for n: Node2D in stood:
			if n.has_meta(&"up"):
				high = maxf(high, float(stood[n]) - n.position.y)
	_check(high > 3.0, "Rising Knuckle throws it up (%.0f px, %.0f harm)" % [high, m.data.max_health - m.health])
	m.queue_free()
	await _take("knight_sword")
	player.equipment.equip(load("res://data/items/knight_shield.tres"))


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
	print("== on paper (plain steel, the shield 4; no armor)")
	for wc in classes:
		var base := _steel(wc).base_damage
		var best := 0.0
		var poise := 0.0
		for row: String in ["LLLL", "HHHH", "LHLH", "HLHL", "LLHH", "HHLL"]:
			var harm := 0.0
			var shaken := 0.0
			var secs := 0.0
			for i in 4 if wc.blows.size() > 0 else wc.combo_length:
				var a := wc.blow_for(row.left(i + 1))
				if a == null: # (a class whose blows go by their place in the row)
					a = wc.attack_for(&"light" if row[i] == "L" else &"heavy", i)
				var n := maxi(a.hit_frames.size(), 1) if a.sweep.is_empty() else 1
				harm += a.damage_scale * n * (4.0 if a.source == AttackData.Source.SECONDARY else base) * wc.share_of(a)
				shaken += a.poise_damage * n
				secs += _seconds(a)
			best = maxf(best, harm / secs)
			poise = maxf(poise, shaken / secs)
		var burst := 0.0
		var burst_s := 0.0
		var over := 0.0
		for i in 4:
			var a := wc.finisher_for(wc.skills[i])
			var harm := a.damage_scale * (4.0 if a.source == AttackData.Source.SECONDARY else base) * wc.share_of(a)
			burst += harm
			burst_s += _seconds(a)
			over += harm / float(wc.skill_rests[wc.skills[i]])
		print("  %-16s blows %.1f harm/s, %.1f poise/s; four attacks %.0f harm in %.1f s, over time +%.1f harm/s; speed on guard x%.2f" % [wc.display_name, best, poise, burst, burst_s, over, wc.combat_speed_forward])
