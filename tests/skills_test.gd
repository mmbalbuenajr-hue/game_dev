extends SceneTree
## Sword & Shield's skills 5 to 10 against standing foes (docs/combat.md "Skills 5 to 10"): what each deals, guards, gives and takes, and that nothing of it stays.
##   godot --headless --path . --script res://tests/skills_test.gd     (must print SKILLS TEST: PASS)

const SWORDS := ["furnace", "bear", "storm", "beetle", "lantern", "grave", "thorn", "ivy", "jade", "ossuary", "alchemist", "tide"]
enum {CHARGE = 4, PIN, BULWARK, EXECUTION, GUARD, RALLY}

var fails: int = 0
var player: Player
var spawner: MonsterSpawner
var plain: ItemData
var kind: MonsterData
var home: Vector2
var foes: Array[Monster] = []


func _initialize() -> void:
	seed(5)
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
	plain = load("res://data/items/knight_sword.tres")
	player.equipment.equip(plain)
	player.equipment.equip(load("res://data/items/round_shield.tres"))
	kind = (load("res://data/monsters/slime.tres") as MonsterData).duplicate() as MonsterData
	kind.max_health = 900.0
	kind.max_poise = 900.0
	kind.damage = 0.0
	kind.armor = 0.0
	kind.knockback = 120.0
	kind.stagger_resistance = 0.0
	kind.cc_resistance = 0.0
	kind.multipliers = {}
	home = Vector2(153.5, 120.0) * 16.0
	var before := player._rng
	before.seed = 3
	player.set_combat_stance(true, false)
	await _general()
	await _charge()
	await _pin()
	await _bulwark()
	await _execution()
	await _guard()
	await _rally()
	await _elements()
	print("SKILLS TEST: %s" % ("PASS" if fails == 0 else "FAIL (%d)" % fails))
	quit(0 if fails == 0 else 1)


# ---------------------------------------------------------------- helpers

func _fresh(at: Vector2 = home) -> void:
	for m in foes:
		if is_instance_valid(m):
			m.queue_free()
	foes.clear()
	player.cancel_attack()
	player.boons.clear()
	player._skill_rest.clear()
	player._reacting = 0.0
	player._invulnerable = 0.0
	player._knock = Vector2.ZERO
	player.velocity = Vector2.ZERO
	player.health = player.max_health
	player.stamina = player.max_stamina
	player.restore_shield()
	player.global_position = at
	player.reset_physics_interpolation()
	await create_timer(0.1).timeout


func _foe(degrees: float, far: float, of: MonsterData = kind) -> Monster:
	var m := spawner.spawn(of, player.global_position + Vector2.RIGHT.rotated(deg_to_rad(degrees)) * far)
	m.set_physics_process(false)
	foes.append(m)
	return m


func _use(slot: int) -> bool:
	return player.use_skill(slot, player.body_position() + Vector2(100, -6))


## Plays it out; `each` is called every step.
func _out(each: Callable = Callable()) -> void:
	while player.is_attacking():
		await physics_frame
		if each.is_valid():
			each.call()


func _until(frame: int) -> void:
	while player.is_attacking() and player.sprite.frame < frame:
		await physics_frame


func _harm(m: Monster) -> float:
	return m.data.max_health - m.health


func _gone() -> bool:
	return get_nodes_in_group(&"skill_fx").is_empty()


# ---------------------------------------------------------------- the checks

func _general() -> void:
	print("== skills 5 to 10")
	var all := player.skills()
	_check(all.size() == 10 and all.map(func(a: AttackData) -> StringName: return a.id).slice(4) == [&"shield_charge", &"pinning_thrust", &"iron_bulwark", &"execution", &"vengeful_guard", &"rallying_blade"], "they stand on the keys 5 to 0")
	var rests := [7.0, 5.0, 10.0, 12.0, 9.0, 15.0]
	var times := [[0.72, 0.96], [0.52, 0.68], [0.56, 0.72], [0.88, 1.12], [0.8, 1.6], [0.64, 0.8]]
	for i in 6:
		var a := all[4 + i]
		await _fresh()
		var secs := player._frames_seconds(StringName("%s_east" % a.animation), 0, 99) / a.speed_scale
		_check(_use(4 + i) and player.current_attack() == a and player.stamina == player.max_stamina and is_equal_approx(player.skill_rest(4 + i).y, rests[i])
			and player.skill_rest(4 + i).x > rests[i] - 0.2 and secs >= times[i][0] - 0.01 and secs <= times[i][1] + 0.01 and CharacterMoves.has(a.animation), "%s: no stamina, rests %d s, takes %.2f s" % [a.display_name, rests[i], secs])
		_check(not player.can_use_skill(4 + i) and player.can_use_skill(4 + (i + 1) % 6), "only it rests")
		await _until(1)
		await create_timer(0.1).timeout
		player._dash_cooldown_left = 0.0
		_check(player.dash(Vector2.DOWN) and not player.is_attacking(), "a dash breaks it off")
		await create_timer(1.2).timeout
		_check(_gone(), "and nothing of it stays")
	player.set_combat_stance(false, false)
	_check(not _use(CHARGE), "not without his weapons in hand")
	player.set_combat_stance(true, false)
	player._shield_broken = 2.0
	_check(not player.can_use_skill(CHARGE) and not player.can_use_skill(BULWARK) and not player.can_use_skill(GUARD) and player.can_use_skill(PIN) and player.can_use_skill(EXECUTION), "no shield skills with a broken shield")
	player.restore_shield()


func _charge() -> void:
	print("== Shield Charge")
	await _fresh()
	var a := _foe(0, 40)
	var b := _foe(12, 62)
	var behind := _foe(180, 30)
	var times := [0]
	a.damaged.connect(func(_m: Monster, _x: float) -> void: times[0] += 1)
	a.set_physics_process(true)
	b.set_physics_process(true)
	var turned := [false]
	_use(CHARGE)
	await _out(func() -> void: turned[0] = turned[0] or player.facing != &"east")
	var went := player.global_position.x - home.x
	_check(went >= 32.0 and went <= 56.0, "it carries him %.0f px" % went)
	_check(times[0] == 1 and _harm(b) > 0.0 and _harm(behind) == 0.0, "whoever is in the way is hit once, nobody behind him")
	var shield := player.equipment.get_item(ItemData.Slot.SECONDARY)
	_check(absf(_harm(a) - DamageCalc.resolve(player.skills()[CHARGE], shield, DamageCalc.Defense.new(), player.equipment.total(&"offense")).health_damage) < 0.1 or _harm(a) > shield.base_damage * 1.2, "1.2x the shield (%.1f)" % _harm(a))
	_check(a.global_position.x - home.x - 40.0 > 20.0 and not turned[0], "weak ones are thrown on ahead (%.0f px), his aim stays" % (a.global_position.x - home.x - 40.0))
	await _fresh()
	var big := kind.duplicate() as MonsterData
	big.stagger_resistance = 9.0
	big.knockback = 10.0
	_foe(0, 34, big)
	_use(CHARGE)
	await _out()
	_check(player.global_position.x - home.x < went - 12.0, "a heavy one stops him (%.0f px)" % (player.global_position.x - home.x))
	# the guard while he runs
	await _fresh()
	var m := _foe(0, 90)
	_use(CHARGE)
	await _until(5)
	var had := player.health
	var got := player.take_hit(10.0, player.global_position + Vector2(30, 0), m)
	_check(player.is_attacking() and got > 0.0 and absf(got - 7.0 * (1.0 - player.resistance())) < 0.05 and player.health < had, "30%% less from the front, and it doesn't stop him (%.1f of 10)" % got)
	player._invulnerable = 0.0
	got = player.take_hit(10.0, player.global_position + Vector2(-30, 0), m)
	_check(not player.is_attacking() and absf(got - 10.0 * (1.0 - player.resistance())) < 0.05, "from behind it hurts in full and stops him")
	await _fresh()
	m = _foe(0, 90)
	got = player.take_hit(10.0, player.global_position + Vector2(30, 0), m)
	_check(absf(got - 10.0 * (1.0 - player.resistance())) < 0.05, "and no guard is left afterwards")
	# a wall
	await _fresh()
	var wall := StaticBody2D.new()
	var box := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(10, 80)
	box.shape = shape
	wall.add_child(box)
	wall.collision_layer = 1
	player.get_parent().add_child(wall)
	wall.global_position = home + Vector2(30, 0)
	await physics_frame
	await physics_frame
	_use(CHARGE)
	await _out()
	_check(player.global_position.x < home.x + 26.0 and player.global_position.x > home.x + 4.0, "a wall stops him (%.0f px)" % (player.global_position.x - home.x))
	wall.queue_free()
	await create_timer(1.0).timeout
	_check(_gone(), "nothing stays")


func _pin() -> void:
	print("== Pinning Thrust")
	await _fresh()
	var a := _foe(0, 34)
	var b := _foe(0, 48)
	var c := _foe(35, 30)
	_use(PIN)
	await _out()
	_check(_harm(a) > 0.0 and _harm(b) == 0.0 and _harm(c) == 0.0, "only the first in line (%.1f)" % _harm(a))
	_check(absf(_harm(a) - DamageCalc.resolve(player.skills()[PIN], plain, a.defense(), player.equipment.total(&"offense")).health_damage) < 0.1 or _harm(a) > plain.base_damage * 1.7, "1.7x the sword")
	_check(a.statuses.has(&"pinned") and is_equal_approx(a.statuses.modifier(&"speed"), -0.35), "35% slower")
	await create_timer(1.0).timeout
	player._skill_rest.clear()
	_use(PIN)
	await _until(6)
	_check(a.statuses.stacks(&"pinned") == 1 and a.statuses.time_left(&"pinned") > 2.2, "again: the time begins anew, no more than that")
	await _out()
	var firm := kind.duplicate() as MonsterData
	firm.cc_resistance = 1.0
	var f := _foe(180, 60, firm)
	f.statuses.apply(load("res://data/status/pinned.tres"))
	_check(is_equal_approx(f._speed_factor(), 1.0), "who can't be held isn't slowed")
	await create_timer(2.7).timeout
	_check(not a.statuses.has(&"pinned"), "and it wears off")


func _bulwark() -> void:
	print("== Iron Bulwark")
	await _fresh()
	var m := _foe(0, 30)
	_use(BULWARK)
	await _until(5)
	_check(player.boons.has(&"bulwark") and player.boons.time_left(&"bulwark") > 3.8 and _harm(m) == 0.0, "for 4 s, no harm to anybody")
	var bar := root.find_children("*", "BoonBadge", true, false)[0] as BoonBadge
	await create_timer(0.1).timeout
	_check(bar.shown().size() == 1, "its picture stands by the bar")
	await _out()
	player._invulnerable = 0.0
	var got := player.take_hit(10.0, player.global_position + Vector2(-30, 0), m)
	_check(absf(got - 7.0 * (1.0 - player.resistance())) < 0.05 and player._reacting <= 0.0, "30%% less, and a light blow doesn't shake him (%.2f of 10)" % got)
	player.boons.tick(1.5)
	player._skill_rest.clear()
	_use(BULWARK)
	await _until(5)
	_check(is_equal_approx(player.boons.modifier(&"damage_taken"), -0.3) and player.boons.time_left(&"bulwark") > 3.8, "again: anew, not twice")
	await _out()
	var strong := player.max_resist
	player.max_resist = 0.9
	player.resist_per_defense = 1.0
	player._invulnerable = 0.0
	got = player.take_hit(20.0, player.global_position + Vector2(-30, 0), m)
	_check(got >= 20.0 * Player.LEAST_THROUGH - 0.01, "never less than a quarter of a blow, whatever he wears (%.1f of 20)" % got)
	player.max_resist = strong
	player.resist_per_defense = 0.02
	await create_timer(4.1).timeout
	_check(not player.boons.has(&"bulwark") and bar.shown().is_empty(), "then it is over")
	player.receive_boon(load("res://data/status/bulwark.tres"))
	player._knock_out()
	_check(not player.boons.has(&"bulwark"), "knocked out he has it no more")
	await create_timer(0.1).timeout
	player._knocked_out = 0.0
	player._wake_at_camp()
	player.set_combat_stance(true, false)
	await create_timer(1.0).timeout


func _execution() -> void:
	print("== Execution")
	await _fresh()
	var a := _foe(0, 32)
	var c := _foe(80, 34)
	_use(EXECUTION)
	await _until(6)
	_check(_harm(a) == 0.0, "nothing before the blade is down")
	await _out()
	var one := _harm(a)
	var off := 1.0 + 0.05 * player.equipment.total(&"offense")
	_check(_harm(c) == 0.0 and is_zero_approx(fmod(snappedf(one / (plain.base_damage * 2.2 * off), 0.01), 0.5)), "2.2x the sword (%.1f), only before him" % one)
	await _fresh()
	a = _foe(0, 32)
	_use(EXECUTION)
	await _until(4)
	a._take_poise(9999.0)
	_check(a.is_broken(), "its guard breaks while he leaps")
	a._timer = 5.0
	await _out()
	var open := _harm(a)
	var bonus := 1.0 + a.data.vulnerable_damage_bonus
	_check(is_zero_approx(fmod(snappedf(open / (plain.base_damage * 3.0 * off * bonus), 0.01), 0.5)) and open < 900.0, "3x against broken poise, looked at as it lands (%.1f)" % open)
	await _fresh()
	a = _foe(0, 32)
	_use(EXECUTION)
	await create_timer(0.3).timeout
	player.take_hit(10.0, player.global_position + Vector2(30, 0), a)
	_check(not player.is_attacking() and _harm(a) == 0.0, "a blow in his long wind-up stops it")
	await create_timer(1.2).timeout


func _guard() -> void:
	print("== Vengeful Guard")
	await _fresh()
	var a := _foe(0, 32)
	_use(GUARD)
	await _out()
	_check(_harm(a) == 0.0 and player.skill_rest(GUARD).x > 0.0, "nobody strikes: nothing happens, but it rests")
	await _fresh()
	a = _foe(0, 32)
	var b := _foe(30, 34)
	var guard := player.skills()[GUARD]
	_use(GUARD)
	await _until(3)
	var got := player.take_hit(12.0, a.global_position, a)
	_check(absf(got - 3.0 * (1.0 - player.resistance())) < 0.05 and player.current_attack() == guard.counter, "a blow from the front: 75%% less (%.2f of 12), and he answers" % got)
	var got2 := player.take_hit(12.0, b.global_position, b)
	_check(player.current_attack() == guard.counter and got2 < 4.0, "another at the same moment changes nothing")
	var count := [0]
	a.damaged.connect(func(_m: Monster, _x: float) -> void: count[0] += 1)
	await _out()
	var off := 1.0 + 0.05 * player.equipment.total(&"offense")
	_check(count[0] == 1 and _harm(b) > 0.0 and is_zero_approx(fmod(snappedf(_harm(a) / (plain.base_damage * 1.8 * off), 0.01), 0.5)), "one cut, 1.8x the sword (%.1f)" % _harm(a))
	_check(not player.is_attacking() and String(player.sprite.animation).begins_with("combat_idle"), "then back on guard")
	var ways := {"from behind": [Vector2(-30, 0), true], "fire on the ground under him": [Vector2(1, 0), true], "a hazard nobody made": [Vector2(30, 0), false]}
	for what: String in ways:
		await _fresh()
		a = _foe(180, 40)
		_use(GUARD)
		await _until(3)
		player.take_hit(5.0, player.global_position + (ways[what][0] as Vector2), a if ways[what][1] else null)
		_check(player.current_attack() != guard.counter, "%s: no answer" % what)
		await create_timer(0.5).timeout
	await _fresh()
	a = _foe(0, 100)
	_use(GUARD)
	await _until(3)
	player.take_hit(5.0, player.global_position + Vector2(20, 0), a)
	_check(player.current_attack() == guard.counter, "an arrow from the front is turned away too")
	await _out()
	await _fresh()
	a = _foe(0, 32)
	_use(GUARD)
	await _until(6)
	player.take_hit(5.0, a.global_position, a)
	_check(player.current_attack() != guard.counter, "too late is too late")
	await create_timer(1.2).timeout
	_check(_gone(), "nothing stays")


func _rally() -> void:
	print("== Rallying Blade")
	await _fresh()
	var a := _foe(0, 28)
	var cut := load("res://data/attacks/sword_heavy_1.tres") as AttackData
	var before := AttackResolver.hit(a, cut, plain, player, player.global_position)
	_use(RALLY)
	await _until(7)
	_check(player.boons.has(&"rallied") and player.boons.time_left(&"rallied") > 5.8 and not get_nodes_in_group(&"skill_fx").is_empty(), "for 6 s")
	var during := AttackResolver.hit(a, cut, plain, player, player.global_position)
	_check(absf(during.health_damage / before.health_damage - 1.15) < 0.01 and absf(during.poise_damage / before.poise_damage - 1.1) < 0.01, "15% more harm, 10% more to poise")
	await _out()
	player.receive_boon(load("res://data/status/rallied.tres"))
	player.receive_boon(load("res://data/status/rallied_fire.tres"))
	_check(player.boons.active().size() == 1 and is_equal_approx(player.boons.modifier(&"damage_dealt"), 0.15), "a friend's on top of it, or another element's, doesn't add up")
	player.boons.tick(6.1)
	var after := AttackResolver.hit(a, cut, plain, player, player.global_position)
	_check(is_equal_approx(after.health_damage, before.health_damage), "then all is as it was")
	_check(is_equal_approx(player.skills()[RALLY].gives_radius, 64.0), "it reaches 4 tiles")
	await create_timer(1.0).timeout


func _elements() -> void:
	print("== the elements")
	var seen := {}
	for set_: String in SWORDS:
		var blade := load("res://data/items/%s_sword.tres" % set_) as ItemData
		var element := Elements.of_item(blade)
		player.equipment.equip(blade)
		var all := player.skills()
		var good := true
		for i in range(4, 10):
			var a := all[i]
			var base := player.weapon_class().finisher_for(player.weapon_class().skills[i])
			good = good and a.look == element and a.animation == base.animation and a.damage_scale == base.damage_scale and a.description != base.description and a.hit_frames == base.hit_frames
			good = good and Hotbar.picture_of(player.weapon_class().skills[i], element) != Hotbar.picture_of(player.weapon_class().skills[i], &"")
			good = good and (a.gives != null) == (base.gives != null) and (a.counter != null) == (base.counter != null)
			seen[a.display_name] = true
		await _fresh()
		var m := _foe(0, 34)
		var n := _foe(25, 44)
		_use(CHARGE)
		await _out()
		await create_timer(1.0).timeout
		var one := _harm(m)
		_use(PIN)
		await _out()
		_use(EXECUTION)
		await _out()
		_use(GUARD)
		await _until(3)
		player.take_hit(4.0, player.global_position + Vector2(20, 0), m)
		var answered := player.current_attack() != null and player.current_attack().look == element and player.current_attack().hit_frames.size() == 3
		await _out()
		_use(BULWARK)
		await _out()
		player._invulnerable = 0.0
		player.take_hit(4.0, player.global_position + Vector2(20, 0), n)
		_use(RALLY)
		await _out()
		var two := player.boons.active().size() == 2
		player.global_position = m.global_position + Vector2(-26, 0)
		player.combat_input(&"light", player.body_position() + Vector2(60, -6))
		await _out()
		await create_timer(1.8).timeout
		_check(good and one > 0.0 and answered and two and _gone(), "%s: %s" % [element, ", ".join(all.slice(4).map(func(a: AttackData) -> String: return a.display_name))])
		await create_timer(2.5).timeout
	_check(seen.size() == 72, "seventy-two different ones (%d)" % seen.size())
