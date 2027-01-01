extends SceneTree
## Is he ever held in his place for good? A wild fight with random keys, tools and blows; whoever is planted too long, or presses a way and stays where
## he is for no reason, is reported. Also: nothing but a boss's skill moves him, and goblins go alone outside the town.
##   godot --headless --fixed-fps 60 --path . --script res://tests/held_test.gd [-- seconds]     (HELD TEST: PASS)

var bad: int = 0


func _initialize() -> void:
	seed(11)
	change_scene_to_file("res://game/main/main.tscn")
	_run.call_deferred()


func check(good: bool, what: String) -> void:
	print("  %s   %s" % ["ok  " if good else "FAIL", what])
	bad += 0 if good else 1


func _keys(on: Dictionary) -> void:
	for a: String in ["move_right", "move_left", "move_down", "move_up", "sprint", "block"]:
		if on.has(a):
			Input.action_press(a)
		else:
			Input.action_release(a)


func _run() -> void:
	await create_timer(4.0).timeout
	var p := get_first_node_in_group(&"player") as Player
	var spawner := get_first_node_in_group(&"monster_spawner") as MonsterSpawner
	var hordes := GoblinHordes.of(self)
	# goblins alone, from the town's gate
	p.global_position = Vector2(TownPlan.TOWN.position.x - 6, 110) * 16.0
	p.reset_physics_interpolation()
	await create_timer(24.0).timeout
	var near := hordes.strays().filter(func(g: Goblin) -> bool: return g.global_position.distance_to(p.global_position) < 1100.0)
	check(near.size() >= 8, "goblins go alone near the town's wall (%d of %d)" % [near.size(), hordes.strays().size()])
	check(hordes.strays().all(func(g: Goblin) -> bool: return not TownPlan.TOWN.grow(2).has_point(Vector2i((g.global_position / 16.0).floor()))), "none of them in the town")
	print("       nearest %d px, hordes %d" % [near.map(func(g: Goblin) -> float: return g.global_position.distance_to(p.global_position)).min() if near else -1, hordes.living().size()])
	hordes.process_mode = Node.PROCESS_MODE_DISABLED
	for m in get_nodes_in_group(&"monster"):
		m.free()
	p.global_position = Vector2(100, 232) * 16.0 + Vector2(-60, 200)
	p.reset_physics_interpolation()
	await create_timer(2.0).timeout
	var home := p.global_position
	# common blows don't move him, a boss's skill does
	p.max_health = 99999.0
	p.health = 99999.0
	for kind: String in ["goblin_grunt", "goblin_brute", "goblin_warchief"]:
		var g := spawner.spawn(load("res://data/monsters/%s.tres" % kind), home + Vector2(200, 0)) as Goblin
		g.set_physics_process(false)
		for mv: MonsterMove in g.data.moves:
			if mv.damage <= 0.0:
				continue
			p.velocity = Vector2.ZERO
			p._invulnerable = 0.0
			p.global_position = home
			g._move = mv
			g.state = Monster.State.ATTACK
			p.take_hit(1.0, home + Vector2(20, 0), g)
			await create_timer(0.6).timeout
			var went := p.global_position.distance_to(home)
			var may := kind == "goblin_warchief" and mv.push > 0.0
			check(went > 3.0 if may else went < 0.6, "%s's %s throws him %.1f px" % [kind, mv.id, went])
		g.free()
	# struck in the middle of a tool's swing
	p.set_combat_stance(false, false)
	for i in 10:
		if p.inventory.slots[i].item and p.inventory.slots[i].item.tool == &"axe":
			p.inventory.select(i)
	p._invulnerable = 0.0
	p.stamina = p.max_stamina
	p.mana = p.max_mana
	check(p.use_held_item(home + Vector2(20, 0)), "he swings the axe")
	await create_timer(0.1).timeout
	p.take_hit(1.0, home + Vector2(20, 0))
	await create_timer(1.2).timeout
	check(p._using == null, "a blow in the middle of it doesn't hold him")
	# the wild fight
	var args := OS.get_cmdline_user_args()
	var long := float(args[0]) if args else 90.0
	var t := 0.0
	var next := 0.0
	var way := Vector2.ZERO
	var held := 0.0
	var still := 0.0
	var worst := 0.0
	var at := p.global_position
	var names := ["grunt", "spearman", "archer", "brute", "warchief", "shaman"]
	while t < long:
		await physics_frame
		var d := 1.0 / 60.0
		t += d
		next -= d
		p.stamina = maxf(p.stamina, 40.0)
		p.health = 99999.0
		if get_nodes_in_group(&"monster").size() < 9:
			spawner.spawn(load("res://data/monsters/goblin_%s.tres" % names[randi() % 6]), p.global_position + Vector2.from_angle(randf() * TAU) * 90.0)
		if p.global_position.distance_to(home) > 500.0:
			p.global_position = home
			at = home
		if next <= 0.0:
			next = randf_range(0.05, 0.5)
			way = Vector2.from_angle(randf() * TAU) if randf() < 0.8 else Vector2.ZERO
			var on := {}
			if way.x > 0.35: on["move_right"] = 1
			if way.x < -0.35: on["move_left"] = 1
			if way.y > 0.35: on["move_down"] = 1
			if way.y < -0.35: on["move_up"] = 1
			if randf() < 0.25: on["block"] = 1; on["sprint"] = 1
			_keys(on)
			var aim := p.global_position + Vector2.from_angle(randf() * TAU) * 40.0
			match randi() % 9:
				0, 1: p.combat_input(&"light", aim)
				2: p.combat_input(&"heavy", aim)
				3, 4: p.use_skill(randi() % 10, aim)
				5: p.dash(way)
				6: p.set_combat_stance(randf() < 0.75, randf() < 0.5)
				7, 8:
					p.inventory.select(randi() % 10)
					p.use_held_item(aim)
			for id: String in p._skill_rest:
				p._skill_rest[id] = 0.0
		var planted: bool = p._using != null or p._attack != null or p._reacting > 0.0 or p._guard_broken > 0.0
		held = held + d if planted else 0.0
		var quiet := not planted and way != Vector2.ZERO and p._knocked_out <= 0.0 and p.global_position.distance_to(at) < 0.02 and p.get_slide_collision_count() == 0 and p._hitstop_left <= 0.0
		still = still + d if quiet else 0.0
		at = p.global_position
		worst = maxf(worst, held)
		if held > 4.5 or still > 1.0:
			check(false, "he can't move at %.1f s: using %s, attack %s, reacting %.2f, broken %.2f, kneel %d, clip %s, playing %s, speed %.2f, stop %.2f, still %.1f, lock %s, swim %s, led %s" % [t,
				p._using.id if p._using else &"-", p._attack.id if p._attack else &"-", p._reacting, p._guard_broken, p._kneel, p.sprite.animation, p.sprite.is_playing(), p.sprite.speed_scale, p._hitstop_left, still, p.fishing_lock, p.is_swimming(), p.led])
			held = 0.0
			still = 0.0
			p._using = null
			p.cancel_attack()
	print("       longest planted: %.1f s" % worst)
	print("HELD TEST: %s" % ("PASS" if bad == 0 else "FAIL (%d)" % bad))
	quit()
