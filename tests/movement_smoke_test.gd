extends SceneTree
## Movement smoke test: simulates WASD input and checks movement, facing, animation and collision.
## Run headless:  godot --headless --path . --script res://tests/movement_smoke_test.gd
## Optional screenshots (needs a real renderer, not --headless):
##   godot --path . --script res://tests/movement_smoke_test.gd -- --shots=/tmp/shots

var failures: Array[String] = []
var shots_dir := ""
var player: Player
var main: Node


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			shots_dir = arg.trim_prefix("--shots=")
			DirAccess.make_dir_recursive_absolute(shots_dir)
	_run()


func _run() -> void:
	main = (load("res://game/main/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	player = main.get_node("TestMap/Entities/Player") as Player
	await create_timer(0.3).timeout
	await _shot("01_idle")
	_check(player.sprite.animation == &"idle_south", "starts idle_south (got %s)" % player.sprite.animation)

	var p0 := player.global_position
	await _hold([&"move_right"], 0.6)
	_check(player.global_position.x - p0.x > 30.0, "D moves right (dx=%.1f)" % (player.global_position.x - p0.x))
	_check(player.sprite.animation == &"walk_east", "walking right plays walk_east (got %s)" % player.sprite.animation)
	await _shot("02_walk_right")
	_release_all()
	await create_timer(0.4).timeout
	_check(player.velocity.length() < 1.0, "stops when keys released")
	_check(player.sprite.animation == &"idle_east", "idles facing east (got %s)" % player.sprite.animation)

	var p1 := player.global_position
	await _hold([&"move_up", &"move_left"], 0.5)
	_check(player.global_position.x < p1.x and player.global_position.y < p1.y, "W+A moves up-left")
	_check(player.sprite.animation == &"walk_north_west", "up-left plays walk_north_west (got %s)" % player.sprite.animation)
	await _hold([&"move_left"], 0.2)
	_check(player.sprite.animation == &"walk_west", "A plays walk_west (got %s)" % player.sprite.animation)
	await _shot("03_walk_left_up")
	_release_all()

	await _hold([&"move_down"], 0.4)
	_check(player.sprite.animation == &"walk_south", "S plays walk_south (got %s)" % player.sprite.animation)
	_release_all()

	var diag_start := player.global_position
	await _hold([&"move_down", &"move_right"], 0.5)
	var diag_speed := (player.global_position - diag_start).length() / 0.5
	_check(diag_speed <= player.max_speed * 1.05, "diagonal is not faster than max speed (%.1f px/s)" % diag_speed)
	_release_all()

	# Collision: invisible bounds start at the map's west edge (x = 0)
	player.global_position = Vector2(24, 20 * 16 + 8)
	player.velocity = Vector2.ZERO
	await _hold([&"move_left"], 1.0)
	_check(player.global_position.x >= 4.0, "map edge blocks the player (x=%.1f)" % player.global_position.x)
	_release_all()

	# Idle life: breathing loop, then a fidget after standing still, then back to idle.
	_check(player.sprite.sprite_frames.get_frame_count(&"idle_south") >= 8, "idle breathing loop has 8+ frames")
	player.fidget_interval = Vector2(0.3, 0.3)
	player.reset_idle_timer()
	await create_timer(0.6).timeout
	_check(String(player.sprite.animation).begins_with("fidget_scratch"), "fidget plays after standing still (got %s)" % player.sprite.animation)
	await _shot("04_fidget")
	player.fidget_interval = Vector2(60, 60)
	player.reset_idle_timer()
	await create_timer(1.6).timeout
	_check(String(player.sprite.animation).begins_with("idle_"), "returns to idle after the fidget (got %s)" % player.sprite.animation)

	# Collectable world objects: hit areas on the interactables layer, tool rules.
	var trees := 0
	var with_hit := 0
	var tree: Harvestable = null
	for n in main.get_node("TestMap/Entities").get_children():
		if n is Harvestable:
			if n.has_node("HitArea"):
				with_hit += 1
			if n.tool == &"axe" and tree == null:
				tree = n
			if n.tool == &"axe":
				trees += 1
	_check(trees > 20 and with_hit > 100, "map has collectables with hit areas (axe objects %d, hit areas %d)" % [trees, with_hit])
	if tree:
		var before := tree.hits
		_check(not tree.take_hit(&"hand") and tree.hits == before, "an axe object ignores bare hands")
		tree.take_hit(&"axe")
		_check(tree.hits == before - 1, "an axe hit counts down (%d -> %d)" % [before, tree.hits])

	# Plants react: walking through grass bends it, then it springs back upright.
	player.global_position = Vector2(24, 22) * 16
	player.velocity = Vector2.ZERO
	var tuft := (load("res://game/world/props/grass_tuft.tscn") as PackedScene).instantiate() as Node2D
	tuft.position = player.global_position + Vector2(-30, 4)
	main.get_node("TestMap/Entities").add_child(tuft)
	await physics_frame
	var tuft_sprite := tuft.get_node("Sprite") as Node2D
	var max_bend := 0.0
	Input.action_press(&"move_left")
	for i in 40:
		await physics_frame
		max_bend = maxf(max_bend, absf(tuft_sprite.skew))
	Input.action_release(&"move_left")
	_check(max_bend > 0.1, "grass bends when walked through (max skew %.2f)" % max_bend)
	await create_timer(2.0).timeout
	_check(absf(tuft_sprite.skew) < 0.01, "grass springs back upright (skew %.3f)" % tuft_sprite.skew)
	tuft.queue_free()

	# Trees: bumping the trunk shudders the tree; walking behind fades the canopy.
	player.global_position = Vector2(24, 22) * 16 + Vector2(0, 14)
	player.velocity = Vector2.ZERO
	var test_tree := (load("res://game/world/props/tree_round.tscn") as PackedScene).instantiate() as Node2D
	test_tree.position = player.global_position + Vector2(-60, -3)
	main.get_node("TestMap/Entities").add_child(test_tree)
	await physics_frame
	var tree_sprite := test_tree.get_node("Sprite") as Node2D
	var shudder := 0.0
	Input.action_press(&"move_left")
	for i in 50:
		await physics_frame
		shudder = maxf(shudder, absf(tree_sprite.skew))
	Input.action_release(&"move_left")
	_check(shudder > 0.01, "bumping a trunk shudders the tree (max skew %.3f)" % shudder)
	_check(tree_sprite.self_modulate.a > 0.95, "canopy stays solid with the player in front")
	player.global_position = test_tree.global_position + Vector2(0, -30)
	for i in 20:
		await physics_frame
	_check(tree_sprite.self_modulate.a < 0.6, "canopy fades with the player behind it (alpha %.2f)" % tree_sprite.self_modulate.a)
	test_tree.queue_free()

	# Camp, clock, HUD and day/night.
	var map := main.get_node("TestMap")
	_check(map.has_node("Entities/Bonfire") and map.has_node("Entities/TentOld"), "camp has a bonfire and a tent")
	var bonfire := map.get_node("Entities/Bonfire") as Node2D
	_check(bonfire.global_position.distance_to(Vector2(24, 22) * 16) < 64.0, "bonfire is next to the start")
	var clock := root.get_node("GameClock") # looked up at runtime: autoload names don't exist when test scripts compile
	var clock_label := main.get_node("HUD/TopLeft/Clock/Row/Time") as Label
	clock.set_time(12, 0)
	await process_frame
	_check(clock_label.text == "12:00", "HUD shows the time (got %s)" % clock_label.text)
	var tint := map.get_node("DayNight") as CanvasModulate
	await process_frame
	var noon := tint.color.v
	var light := bonfire.get_node("Light") as PointLight2D
	var noon_light := light.energy
	await _shot("05_noon")
	clock.set_time(23, 30)
	await process_frame
	await process_frame
	_check(tint.color.v < noon * 0.5, "night is darker than noon (%.2f vs %.2f)" % [tint.color.v, noon])
	_check(light.energy > noon_light * 2.0, "bonfire glows brighter at night (%.2f vs %.2f)" % [light.energy, noon_light])
	_check(clock_label.text == "23:30", "HUD follows the clock (got %s)" % clock_label.text)
	await _shot("06_night")
	var day_before: int = clock.day
	clock.advance(60.0)
	_check(clock.day == day_before + 1, "midnight starts a new day")

	if failures.is_empty():
		print("MOVEMENT SMOKE TEST: PASS")
		quit(0)
	else:
		for f in failures:
			printerr("FAIL: " + f)
		print("MOVEMENT SMOKE TEST: FAIL (%d)" % failures.size())
		quit(1)


func _hold(actions: Array[StringName], seconds: float) -> void:
	for a in actions:
		Input.action_press(a)
	await create_timer(seconds).timeout
	for a in actions:
		Input.action_release(a)


func _release_all() -> void:
	for a: StringName in [&"move_up", &"move_down", &"move_left", &"move_right"]:
		Input.action_release(a)


func _check(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	if not ok:
		failures.append(what)


func _shot(shot_name: String) -> void:
	if shots_dir.is_empty():
		return
	await process_frame
	await process_frame
	var img := root.get_texture().get_image()
	if img:
		img.save_png(shots_dir.path_join(shot_name + ".png"))
