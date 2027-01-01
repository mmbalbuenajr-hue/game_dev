extends SceneTree
## Where the time goes: runs through town, forest and a goblin fight and prints the frame times and the dearest scripts. Best without a picture:
##   godot --headless --fixed-fps 60 --path . --script res://tests/bench.gd [-- town|wild|fight|boss]
## Each script's _process / _physics_process is called once more by hand (with no time passed) and timed, so the numbers are close, not exact.

const BOSS := "res://data/monsters/orc_overlord.tres"

var player: Player
var where: String = ""


func _initialize() -> void:
	seed(5)
	change_scene_to_file("res://game/main/main.tscn")
	_run.call_deferred()


func _run() -> void:
	await create_timer(4.0).timeout
	player = get_first_node_in_group(&"player") as Player
	player.max_health = 99999.0
	player.health = 99999.0
	var want := OS.get_cmdline_user_args()
	for place: String in ["town", "wild", "fight", "boss"]:
		if want.is_empty() or want[0] == "plain" or place in want:
			where = place
			await call("_" + place)
	quit()


func _town() -> void:
	player.set_combat_stance(false, false)
	await _measure(6.0, Callable())


func _run_way(way: Vector2) -> void:
	for q: Array in [["move_right", way.x], ["move_left", -way.x], ["move_down", way.y], ["move_up", -way.y]]:
		if float(q[1]) > 0.35:
			Input.action_press(q[0])
		else:
			Input.action_release(q[0])


func _wild() -> void:
	player.global_position = Vector2(100, 232) * 16.0 + Vector2(-900, 260)
	player.reset_physics_interpolation()
	player.snap_camera()
	await create_timer(3.0).timeout
	await _measure(9.0, func(t: float) -> void:
		player.stamina = player.max_stamina
		player.mana = player.max_mana
		Input.action_press("sprint")
		_run_way(Vector2.RIGHT if fmod(t, 6.0) < 3.0 else Vector2(1, 1).normalized()))
	Input.action_release("sprint")
	_run_way(Vector2.ZERO)


## A giant in its lair, he cuts at it and uses his skills.
func _boss() -> void:
	player.global_position = Vector2(100, 232) * 16.0 + Vector2(-60, 200)
	player.reset_physics_interpolation()
	player.snap_camera()
	await create_timer(3.0).timeout
	player.set_combat_stance(true, false)
	var spawner := get_first_node_in_group(&"monster_spawner") as MonsterSpawner
	var giant: Monster = spawner.spawn(load(BOSS), player.global_position + Vector2(90, -40))
	var swings := [0]
	await _measure(25.0, func(_t: float) -> void:
		if not is_instance_valid(giant) or giant.state == Monster.State.DEAD:
			return
		giant.health = maxf(giant.health, giant.data.max_health * 0.3)
		var to := giant.global_position - player.global_position
		_run_way(to.normalized() if to.length() > 50.0 else Vector2.ZERO)
		if to.length() < 70.0 and not player.is_attacking():
			swings[0] += 1
			if swings[0] % 3 == 0:
				player._skill_rest.clear()
				player.use_skill(swings[0] / 3 % 10, giant.global_position)
			else:
				player.combat_input(&"light", giant.global_position))
	_run_way(Vector2.ZERO)


func _fight() -> void:
	player.global_position = Vector2(100, 232) * 16.0 + Vector2(-60, 200)
	player.reset_physics_interpolation()
	player.snap_camera()
	await create_timer(3.0).timeout
	player.set_combat_stance(true, false)
	var spawner := get_first_node_in_group(&"monster_spawner") as MonsterSpawner
	var names := ["grunt", "grunt", "spearman", "archer", "grunt", "shaman", "grunt", "brute"]
	for i in 16:
		spawner.spawn(load("res://data/monsters/goblin_%s.tres" % names[i % 8]), player.global_position + Vector2.from_angle(TAU * i / 16.0) * 90.0)
	var swings := [0]
	await _measure(25.0, func(_t: float) -> void:
		var best: Monster = null
		for n in get_nodes_in_group(&"monster"):
			var g := n as Monster
			if g.state != Monster.State.DEAD and (best == null or g.global_position.distance_to(player.global_position) < best.global_position.distance_to(player.global_position)):
				best = g
		if best == null:
			return
		var to := best.global_position - player.global_position
		_run_way(to.normalized() if to.length() > 34.0 else Vector2.ZERO)
		if to.length() < 46.0 and not player.is_attacking():
			swings[0] += 1
			if swings[0] % 3 == 0:
				player._skill_rest.clear()
				player.use_skill(swings[0] / 3 % 10, best.global_position)
			else:
				player.combat_input(&"light", best.global_position))
	_run_way(Vector2.ZERO)


## Plays `seconds`, `each` a step, and prints what it cost: first the frames alone, then the scripts one by one.
func _measure(seconds: float, each: Callable) -> void:
	var frames := PackedFloat32Array()
	var draws := 0.0
	var steps := int(seconds * 60.0)
	var last := Time.get_ticks_usec()
	for n in steps:
		await process_frame
		var now := Time.get_ticks_usec()
		frames.append((now - last) / 1000.0)
		last = now
		draws += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		if each.is_valid():
			each.call(n / 60.0)
	var sorted := frames.duplicate()
	sorted.sort()
	var spikes := PackedStringArray()
	for i in frames.size():
		if frames[i] > maxf(sorted[steps / 2] * 2.5, 6.0):
			spikes.append("%d:%.0f" % [i, frames[i]])
	print("== %s: a frame takes %.2f ms (middle), 95%% %.2f, 99%% %.2f, worst %.2f; %d draws, %d nodes" % [where, sorted[steps / 2], sorted[int(steps * 0.95)], sorted[int(steps * 0.99)], sorted[steps - 1], draws / steps, Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
	print("   spikes (frame:ms) ", " ".join(spikes.slice(0, 40)))
	if "plain" in OS.get_cmdline_user_args(): # (for the engine's profiler: -d --profiling)
		return
	var cost := {}
	var count := {}
	for n in 180:
		await process_frame
		if each.is_valid():
			each.call(seconds + n / 60.0)
		if n % 10 == 0:
			_probe(root, cost, count)
	var keys := cost.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return cost[a] > cost[b])
	for k: String in keys.slice(0, 14):
		print("   %7.3f ms  x%-4d %s" % [cost[k] / 18.0 / 1000.0, count[k] / 18, k])


func _probe(node: Node, cost: Dictionary, count: Dictionary) -> void:
	for c in node.get_children():
		_probe(c, cost, count)
	var s := node.get_script() as Script
	if s == null or not is_instance_valid(node):
		return
	var id := s.resource_path.get_file()
	if node.is_processing() and node.can_process() and node.has_method(&"_process"):
		var a := Time.get_ticks_usec()
		node.call(&"_process", 0.0001)
		cost[id + " process"] = float(cost.get(id + " process", 0.0)) + Time.get_ticks_usec() - a
		count[id + " process"] = int(count.get(id + " process", 0)) + 1
	if is_instance_valid(node) and node.is_physics_processing() and node.can_process() and node.has_method(&"_physics_process"):
		var a := Time.get_ticks_usec()
		node.call(&"_physics_process", 0.0001)
		cost[id + " physics"] = float(cost.get(id + " physics", 0.0)) + Time.get_ticks_usec() - a
		count[id + " physics"] = int(count.get(id + " physics", 0)) + 1
