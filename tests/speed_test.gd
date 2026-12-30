extends SceneTree
## How long the scripts take per frame, in four situations (not a pass / fail test). Say which: town, forest, fight.
##   godot --headless --path . --script res://tests/speed_test.gd -- town forest fight
## With `-d --profiling` before `--path` the engine lists every function after "@@ACC": the way to find what is dear.
var times: Array[float] = []
var last := 0
var rec := false
func _initialize() -> void:
	change_scene_to_file("res://game/main/main.tscn")
	_go.call_deferred()
func _process(_d: float) -> bool:
	return false
func _measure(name_: String, secs: float, each: Callable = Callable()) -> void:
	times.clear()
	var until := Time.get_ticks_msec() + int(secs * 1000.0)
	var pt := 0.0
	var ph := 0.0
	print("@@BEGIN ", name_)
	if EngineDebugger.is_active() and EngineDebugger.has_profiler(&"scripts"):
		EngineDebugger.profiler_enable(&"scripts", false)
		EngineDebugger.profiler_enable(&"scripts", true)
	while Time.get_ticks_msec() < until:
		if each.is_valid(): each.call()
		var t := Time.get_ticks_usec()
		await process_frame
		times.append((Time.get_ticks_usec() - t) / 1000.0)
		pt += Performance.get_monitor(Performance.TIME_PROCESS)
		ph += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)
	print("@@ACC ", name_)
	if EngineDebugger.is_active() and EngineDebugger.has_profiler(&"scripts"):
		EngineDebugger.profiler_enable(&"scripts", false)
	var s := times.duplicate(); s.sort()
	var sum := 0.0
	for x: float in s: sum += x
	print("@@%-22s frames %d avg %.2f med %.2f p95 %.2f p99 %.2f max %.1f | process %.2f physics %.2f nodes %d mobs %d" % [name_, s.size(), sum / s.size(), s[s.size() / 2], s[int(s.size() * 0.95)], s[int(s.size() * 0.99)], s[-1], pt / s.size() * 1000.0, ph / s.size() * 1000.0, Performance.get_monitor(Performance.OBJECT_NODE_COUNT), get_nodes_in_group(&"monster").size()])
func _go() -> void:
	Engine.max_fps = 0
	OS.low_processor_usage_mode = false
	OS.low_processor_usage_mode_sleep_usec = 1
	await create_timer(4.0).timeout
	var p := get_first_node_in_group(&"player") as Player
	p.face_mouse_on_guard = false
	p.max_health = 99999.0
	p.health = 99999.0
	var which := OS.get_cmdline_user_args()
	var spawner := get_first_node_in_group(&"monster_spawner") as MonsterSpawner
	(root.get_node("GameClock") as Node).call("set_phase", &"day", 200.0)
	(get_first_node_in_group(&"weather") as Weather).set_weather(&"clear", true, 20)
	if "town" in which:
		await _measure("town", 8.0)
	if "forest" in which:
		p.global_position = Vector2(60, 60) * 16.0; p.reset_physics_interpolation(); p.snap_camera()
		await create_timer(3.0).timeout
		Input.action_press(&"move_right")
		await _measure("forest running", 8.0, func() -> void: p.stamina = p.max_stamina; p.velocity = p.velocity)
		Input.action_release(&"move_right")
	if "fight" in which:
		var at := Vector2(120, 185) * 16.0
		p.global_position = at; p.reset_physics_interpolation(); p.snap_camera()
		await create_timer(3.0).timeout
		p.set_combat_stance(true, false)
		var kinds := ["goblin_grunt", "goblin_spearman", "goblin_archer", "goblin_shaman", "goblin_brute"]
		for i in 14:
			var d := (load("res://data/monsters/%s.tres" % kinds[i % 5]) as MonsterData).duplicate() as MonsterData
			d.max_health = 99999.0
			spawner.spawn(d, at + Vector2.from_angle(TAU * i / 14.0) * 90.0)
		await create_timer(1.0).timeout
		await _measure("goblin fight", 8.0, func() -> void: p.health = 99999.0)
		var n := [0]
		await _measure("fight with skills", 12.0, func() -> void:
			p.health = 99999.0
			if not p.is_attacking() and p.is_on_floor() == p.is_on_floor():
				p._skill_rest.clear()
				p._reacting = 0.0
				if p.use_skill(n[0] % 10, p.body_position() + Vector2.from_angle(n[0]) * 60.0): n[0] += 1)
	quit()
