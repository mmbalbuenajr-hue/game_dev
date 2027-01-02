extends SceneTree
## The arts (docs/arts.md): what each of them does, done for real on foes that stand still; the second press; the marks; the numbers the skill tree will change.
##   godot --headless --fixed-fps 60 --path . --script res://tests/arts_test.gd     (must print ARTS TEST: PASS)

const HOME := Vector2(150.0, 120.0) * 16.0
var fails: int = 0
var p: Player
var sp: MonsterSpawner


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
	p = get_first_node_in_group(&"player") as Player
	sp = get_first_node_in_group(&"monster_spawner") as MonsterSpawner
	for n in get_nodes_in_group(&"monster"):
		n.queue_free()
	for n in root.find_children("*", "GoblinHordes", true, false):
		n.process_mode = Node.PROCESS_MODE_DISABLED
	p.face_mouse_on_guard = false
	await _daggers()
	print("ARTS TEST: %s" % ("PASS" if fails == 0 else "FAIL (%d)" % fails))
	quit(0 if fails == 0 else 1)


func _take(id: String) -> void:
	while p.current_attack():
		await physics_frame
	for n in get_nodes_in_group(&"monster") + get_nodes_in_group(&"weapon_art"):
		n.queue_free()
	p.skill_mods = {}
	p._chains.clear()
	p.boons.clear()
	p.rest_skills()
	p.unseen = 0.0
	p.equipment.unequip(ItemData.Slot.HEAD) # (no lucky blows)
	p.equipment.equip(load("res://data/items/%s.tres" % id))
	p.set_combat_stance(true, false)
	p.health = p.max_health
	p.mana = p.max_mana
	p.global_position = HOME
	p.velocity = Vector2.ZERO
	p.reset_physics_interpolation()
	await process_frame
	await physics_frame


func _foe(off: Vector2) -> Monster:
	var kind := (load("res://data/monsters/slime.tres") as MonsterData).duplicate() as MonsterData
	kind.max_health = 9000.0
	kind.max_poise = 9000.0
	kind.armor = 0.0
	kind.multipliers = {}
	var m := sp.spawn(kind, HOME + off)
	m.set_physics_process(false)
	return m


func _wait(seconds: float) -> void:
	var t := 0.0
	while t < seconds:
		await physics_frame
		t += 1.0 / 60.0


func _use(slot: int, off: Vector2, wait: float = 1.3) -> bool:
	p.mana = p.max_mana
	var did := p.use_skill(slot, HOME + off)
	await _wait(wait)
	return did


func _harm(m: Monster) -> float:
	return m.data.max_health - m.health


func _daggers() -> void:
	print("== Dual Daggers")
	var id := "knight_daggers"
	await _take(id)
	var a := _foe(Vector2(20, 0))
	for i in 3:
		p.combat_input(&"light", a.global_position)
		await _wait(0.25)
	_check(Marks.of(p).count(a) >= 3, "every cut leaves a mark (%d)" % Marks.of(p).count(a))
	_check(p.is_light() and p.dash_rest() < 1.5, "quick feet: no guard, a dash every %.1f s" % p.dash_rest())
	# Seven Ravens
	await _take(id)
	var row: Array[Monster] = [_foe(Vector2(60, 0)), _foe(Vector2(50, 26)), _foe(Vector2(50, -26))]
	await _use(0, Vector2(60, 0), 0.6)
	var first := row.map(_harm)
	_check(first.all(func(h: float) -> bool: return h > 0.0), "seven ravens meet all three %s" % str(first.map(roundi)))
	_check(p.chain_left(0) > 0.0 and p.skills()[0].id == &"ravens_home" and p.skill_mana(0) == 0.0, "the same key calls them, and it costs nothing")
	await _use(0, Vector2(60, 0), 1.0)
	_check(row.all(func(m: Monster) -> bool: return _harm(m) > first[row.find(m)]) and p.chain_left(0) == 0.0, "they come home through everybody %s" % str(row.map(_harm).map(roundi)))
	_check(not p.can_use_skill(0), "and then it rests")
	# what the skill tree will do
	await _take(id)
	_check(WeaponArt.number(p, p.skills()[0], "knives") == 7.0, "seven knives")
	p.skill_mods = {&"seven_ravens": {"knives": 4}}
	_check(WeaponArt.number(p, p.skills()[0], "knives") == 11.0, "eleven, when he has learnt it")
	# Between Heartbeats
	await _take(id)
	row = [_foe(Vector2(50, 0)), _foe(Vector2(70, 24)), _foe(Vector2(76, -22)), _foe(Vector2(96, 4))]
	p.use_skill(1, HOME + Vector2(70, 0))
	await _wait(0.45)
	_check(row.all(func(m: Monster) -> bool: return _harm(m) == 0.0), "nobody feels a thing")
	await _wait(0.6)
	_check(row.all(func(m: Monster) -> bool: return _harm(m) > 0.0), "then all of them do %s" % str(row.map(_harm).map(roundi)))
	_check(p.modulate.a == 1.0, "he is there again")
	# Razor Wheel
	await _take(id)
	a = _foe(Vector2(50, 0))
	var b := _foe(Vector2(90, 3))
	await _use(2, Vector2(60, 0))
	_check(_harm(a) > 0.0 and _harm(b) > 0.0 and p.global_position.x > HOME.x + 80.0 and p.modulate.a == 1.0, "the wheel goes through both (%.0f, %.0f) and %.0f px on" % [_harm(a), _harm(b), p.global_position.x - HOME.x])
	# Last Breath
	await _take(id)
	a = _foe(Vector2(60, 0))
	b = _foe(Vector2(-110, 0))
	var c := _foe(Vector2(76, 8))
	Marks.of(p).add(a, 5)
	Marks.of(p).add(b, 1)
	await _use(3, Vector2(60, 0))
	_check(_harm(a) > _harm(b) * 4.0 and _harm(b) > 0.0, "five marks open as five (%.0f, %.0f)" % [_harm(a), _harm(b)])
	_check(_harm(c) > 0.0, "and tear at the one beside it (%.0f)" % _harm(c))
	_check(Marks.of(p).count(a) == 0, "they are spent")
	# Shadow Left Behind
	await _take(id)
	a = _foe(Vector2(14, 0))
	await _use(4, Vector2(60, 0), 0.5)
	var away := p.global_position
	_check(away.distance_to(HOME) > 50.0, "he is %.0f px away, his shadow isn't" % away.distance_to(HOME))
	await _use(4, Vector2(60, 0), 0.4)
	_check(p.global_position.distance_to(HOME) < 12.0 and _harm(a) == 0.0, "the same key, and he is back")
	# At Your Back
	await _take(id)
	a = _foe(Vector2(60, 0))
	a.facing = &"west"
	await _use(5, Vector2(60, 0), 0.4)
	_check(p.global_position.x > a.global_position.x and Marks.of(p).count(a) == 2 and _harm(a) == 0.0, "behind it, two marks, no harm (%s, %d, %.0f)" % [p.global_position - a.global_position, Marks.of(p).count(a), _harm(a)])
	_check(p.boons.has(&"behind"), "the next one will hurt")
	# Night in a Jar
	await _take(id)
	a = _foe(Vector2(26, 0))
	await _use(6, Vector2(4, 0), 0.9)
	_check(p.unseen > 0.0 and p.boons.has(&"in_the_dark"), "nobody finds him in the smoke, and he is stronger")
	_check(a.statuses.has(&"pinned") and _harm(a) == 0.0, "whoever stands in it is slow")
	p.global_position = HOME + Vector2(200, 0)
	await _wait(1.0)
	_check(p.unseen <= 0.0, "outside they see him again")
	# Three of Me
	await _take(id)
	a = _foe(Vector2(20, 0))
	p.combat_input(&"light", a.global_position)
	await _wait(0.6)
	var alone := _harm(a)
	await _take(id)
	a = _foe(Vector2(20, 0))
	await _use(7, Vector2(20, 0), 0.5)
	p.combat_input(&"light", a.global_position)
	await _wait(0.6)
	_check(is_equal_approx(snappedf(_harm(a) / alone, 0.01), 1.6), "two shadows strike along: x%.2f" % (_harm(a) / alone))
	await _take("knight_sword")
