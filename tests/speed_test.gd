extends SceneTree
## The frame rate he chooses, and what was made cheaper: the ground's picture, board games nobody sees, water out of sight.
##   godot --headless --fixed-fps 60 --path . --script res://tests/speed_test.gd      (must print SPEED TEST: PASS)

var bad: int = 0


func check(ok: bool, what: String) -> void:
	print("  %s   %s" % ["ok  " if ok else "FAIL", what])
	bad += 0 if ok else 1


func _initialize() -> void:
	change_scene_to_file("res://game/main/main.tscn")
	_run.call_deferred()


func _run() -> void:
	await create_timer(4.0).timeout
	var was := GameSettings.frame_rate()
	var number := GameSettings.shows_rate()
	check(FrameRate.limit(60, 60.0) == 0 and FrameRate.limit(60, 59.94) == 0 and FrameRate.limit(60, 144.0) == 60 and FrameRate.limit(30, 60.0) == 30 and FrameRate.limit(120, 60.0) == 0 and FrameRate.limit(120, -1.0) == 120, "the engine is held back only where the screen is quicker")
	for rate in FrameRate.CHOICES:
		FrameRate.set_to(rate)
		GameSettings._frame_rate = -1 # (as after a new start)
		check(FrameRate.now() == rate and Engine.max_fps == FrameRate.limit(rate, DisplayServer.screen_get_refresh_rate()), "%d is kept and told to the engine" % rate)
	FrameRate.set_to(77)
	check(FrameRate.now() == 60, "nothing else is taken")
	var page := DisplayPage.new()
	root.add_child(page)
	check(DisplayPage._all().slice(0, 3) == ([&"mode", &"size", &"vsync"] as Array[StringName]) and ScreenMode.names().size() == 3 and ScreenMode.now() == 0, "window, borderless, full screen; its size; V-Sync")
	page.opened()
	for i in 4:
		page.act(&"down")
	page.act(&"right")
	page.act(&"right")
	check(FrameRate.now() == 120, "the menu's page: right, and no further")
	page.act(&"left")
	page.act(&"left")
	check(FrameRate.now() == 30, "  left")
	page.act(&"accept")
	check(FrameRate.now() == 60, "  Enter goes round")
	for i in 7:
		page.act(&"down")
	GameSettings.set_shows_rate(false)
	page.act(&"accept")
	check(GameSettings.shows_rate() and page.hint().contains("FPS"), "  the number on")
	await create_timer(1.2).timeout
	check((current_scene.get_node(^"HUD/RateCounter") as RateCounter).visible and int((current_scene.get_node(^"HUD/RateCounter") as RateCounter)._said) > 0, "  it stands at the top")
	# --- Low, Medium, High
	page.opened()
	for i in 3:
		page.act(&"down")
	Graphics.set_level(Graphics.Level.HIGH)
	page.act(&"left")
	page.act(&"left")
	page.act(&"left")
	var mirror := get_first_node_in_group(&"water_reflections") as CanvasItem
	var tufts := get_nodes_in_group(&"ground_cover").filter(func(n: Node) -> bool: return n.has_node(^"Sprite"))
	var seen := func() -> int: return tufts.filter(func(n: Node) -> bool: return (n.get_node(^"Sprite") as CanvasItem).visible).size()
	var few: int = seen.call()
	check(Graphics.level() == Graphics.Level.LOW and not mirror.visible and not mirror.is_processing() and few < tufts.size() * 0.45 and few > tufts.size() * 0.2, "Low: no mirrors on the water, few small plants (%d of %d)" % [few, tufts.size()])
	check(CameraZoom.sky(2.0) == 1.0 and is_equal_approx(CameraZoom.sky(3.0), 2.0 / 3.0), "  one view from the air")
	Graphics._level = -1 # (as after a new start)
	check(Graphics.level() == Graphics.Level.LOW and Graphics.of(&"sharp") == 0, "  it is kept")
	page.act(&"right")
	page.act(&"right")
	check(Graphics.level() == Graphics.Level.HIGH and mirror.visible and seen.call() == tufts.size() and Graphics.share(&"life") == 1.0, "High: all of it")
	Graphics.set_part(&"lights", 0)
	check(Graphics.level() == Graphics.Level.OWN and page.hint().begins_with("Your own"), "one part by itself: his own mix")
	Graphics.set_part(&"lights", 2)
	check(Graphics.level() == Graphics.Level.HIGH, "  and High again when it is the same")
	var rtx := "ANGLE (NVIDIA, NVIDIA GeForce RTX 5070 (0x00002F04) Direct3D11 vs_5_0 ps_5_0, D3D11)"
	check(Graphics.short_chip(rtx) == "NVIDIA GeForce RTX 5070" and not Graphics.is_small(rtx) and not Graphics.is_software(rtx), "the graphics chip by its name")
	check(Graphics.is_small("ANGLE (AMD, AMD Radeon(TM) Graphics (0x000013C0) Direct3D11 vs_5_0 ps_5_0, D3D11)") and Graphics.is_software("ANGLE (Google, Vulkan 1.3.0 (SwiftShader Device (Subzero) (0x0000C0DE)), SwiftShader driver)"), "  small ones, and none at all")
	page.queue_free()
	FrameRate.set_to(was)
	GameSettings.set_shows_rate(number)
	# --- the ground's picture
	var gp := current_scene.find_child("GroundPicture", true, false) as GroundPicture
	var player := get_first_node_in_group(&"player") as Player
	root.content_scale_size = Vector2i(640, 360)
	root.size = Vector2i(1920, 1080)
	CameraZoom.goal = 1.0
	await create_timer(1.0).timeout
	gp._before()
	var up: Node = gp.ground.get_parent()
	check(gp.on and gp._shown.visible and gp.ground.visibility_layer == GroundPicture.LAYER and root.canvas_cull_mask & GroundPicture.LAYER == 0 and (up as CanvasItem).visibility_layer & GroundPicture.LAYER != 0, "the ground is painted once an art pixel")
	var view := root.get_canvas_transform().affine_inverse() * root.get_visible_rect()
	check(Rect2(gp._shown.position, Vector2(gp._port.size)).encloses(view) and gp._shown.position == gp._shown.position.floor(), "  all that is in view, on whole pixels")
	check(gp._shown.get_index() == gp.ground.get_index() + 1, "  and lies where the ground lies")
	gp.ground.visible = false
	gp._before()
	check(not gp.on and gp.ground.visibility_layer == 1 and root.canvas_cull_mask & GroundPicture.LAYER != 0, "  not when there is none to see")
	gp.ground.visible = true
	gp._before()
	# --- board games nobody sees
	var town := get_first_node_in_group(&"settlement") as Settlement
	var tables := ConquestClub.of(self).tables
	player.global_position = Vector2(60, 260) * 16.0
	var keys := tables.all_tables().filter(func(k: Vector3i) -> bool: return tables.is_free(k))
	var games: Array[ConquestTableGame] = []
	var men := town.men()
	for i in mini(keys.size(), 2):
		var g := tables.sit_down(men[i * 2], men[i * 2 + 1], keys[i])
		if g and g.set_up():
			g.begin()
			games.append(g)
	check(games.size() > 0, "games are on (%d)" % games.size())
	var steps := [0]
	for g in games:
		g.ticked.connect(func(_what: Array) -> void: steps[0] += 1)
	for i in 120:
		await process_frame
	check(steps[0] >= 40 and steps[0] <= 64, "  and all of them together take %d steps in two seconds" % steps[0])
	# --- the clock
	var clk := root.get_node("GameClock")
	clk.call("set_phase", &"night", 60.0)
	check(float(clk.call("darkness")) > 0.99, "dark at night")
	clk.call("set_phase", &"day", 60.0)
	check(float(clk.call("darkness")) < 0.01, "  light by day, at once")
	print("SPEED TEST: %s" % ("PASS" if bad == 0 else "FAIL (%d)" % bad))
	quit()
