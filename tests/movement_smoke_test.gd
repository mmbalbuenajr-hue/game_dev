extends SceneTree
## Movement smoke test: simulates WASD input and checks movement, facing, animation and collision.
## Run headless:  godot --headless --path . --script res://tests/movement_smoke_test.gd
## Optional screenshots (needs a real renderer, not --headless):
##   godot --path . --script res://tests/movement_smoke_test.gd -- --shots=/tmp/shots

var failures: Array[String] = []
var shots_dir := ""
var player: Player


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			shots_dir = arg.trim_prefix("--shots=")
			DirAccess.make_dir_recursive_absolute(shots_dir)
	_run()


func _run() -> void:
	var main := (load("res://game/main/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	player = main.get_node("TestMap/Entities/Player") as Player
	await create_timer(0.3).timeout
	await _shot("01_idle")
	_check(player.sprite.animation == &"idle_down", "starts idle_down (got %s)" % player.sprite.animation)

	var p0 := player.global_position
	await _hold([&"move_right"], 0.6)
	_check(player.global_position.x - p0.x > 30.0, "D moves right (dx=%.1f)" % (player.global_position.x - p0.x))
	_check(player.sprite.animation == &"walk_right_down", "walking right plays walk_right_down (got %s)" % player.sprite.animation)
	await _shot("02_walk_right")
	_release_all()
	await create_timer(0.4).timeout
	_check(player.velocity.length() < 1.0, "stops when keys released")
	_check(player.sprite.animation == &"idle_right_down", "idles facing right_down (got %s)" % player.sprite.animation)

	var p1 := player.global_position
	await _hold([&"move_up", &"move_left"], 0.5)
	_check(player.global_position.x < p1.x and player.global_position.y < p1.y, "W+A moves up-left")
	_check(player.sprite.animation == &"walk_left_up", "up-left plays walk_left_up (got %s)" % player.sprite.animation)
	await _hold([&"move_left"], 0.2)
	_check(player.sprite.animation == &"walk_left_up", "pure left keeps the up lean (got %s)" % player.sprite.animation)
	await _shot("03_walk_left_up")
	_release_all()

	await _hold([&"move_down"], 0.4)
	_check(player.sprite.animation == &"walk_down", "S plays walk_down (got %s)" % player.sprite.animation)
	_release_all()

	var diag_start := player.global_position
	await _hold([&"move_down", &"move_right"], 0.5)
	var diag_speed := (player.global_position - diag_start).length() / 0.5
	_check(diag_speed <= player.max_speed * 1.05, "diagonal is not faster than max speed (%.1f px/s)" % diag_speed)
	_release_all()

	# Collision: west border wall occupies x 0..16
	player.global_position = Vector2(40, 20 * 16 + 8)
	player.velocity = Vector2.ZERO
	await _hold([&"move_left"], 1.0)
	_check(player.global_position.x >= 16.0 + 4.0, "border wall blocks the player (x=%.1f)" % player.global_position.x)
	_release_all()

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
