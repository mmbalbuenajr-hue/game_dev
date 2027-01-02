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
	ConquestBook.rules().all_figurines = false # (the real game: everybody has only his own)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			shots_dir = arg.trim_prefix("--shots=")
			DirAccess.make_dir_recursive_absolute(shots_dir)
	_run()


func _run() -> void:
	Home.starter = false
	Settlement.at_work = false # his own checks put him to work
	Fort.starter = false # open ground for the older checks; _fort_checks raises the camp's walls
	main = (load("res://game/main/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	player = main.get_node("TestMap/Entities/Player") as Player
	player.face_mouse_on_guard = false # headless: no real mouse to aim with; tests set his facing
	await create_timer(0.3).timeout
	GoblinHordes.of(self).alone = 0 # (one by himself would come and spoil a check; held_test looks at them)
	player.zoom.set_zoom(1.0, true)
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

	# Collision: invisible bounds start at the great forest's west edge
	var edge := float(WildsGen.RECT.position.x * 16)
	player.global_position = Vector2(edge + 24, 20 * 16 + 8)
	player.velocity = Vector2.ZERO
	await _hold([&"move_left"], 1.0)
	_check(player.global_position.x >= edge + 4.0 and player.global_position.x < edge + 24.0, "map edge blocks the player (x=%.1f)" % player.global_position.x)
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
	for n in _world_objects(main.get_node("TestMap/Entities")):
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
	var tuft_reactor := tuft.get_node("Reactor")
	_check(tuft_reactor.sounds_played >= 1 and tuft_reactor.get_node_or_null("Sound") is AudioStreamPlayer2D,
		"walking through grass rustles (%d sounds)" % tuft_reactor.sounds_played)
	_check((tuft_reactor.get_node("Sound") as AudioStreamPlayer2D).bus == &"SFX", "foliage sounds use the SFX bus")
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
	_check(test_tree.get_node("Reactor").sounds_played >= 1, "bumping a trunk thuds")
	_check(tree_sprite.self_modulate.a > 0.95, "canopy stays solid with the player in front")
	player.global_position = test_tree.global_position + Vector2(0, -30)
	for i in 20:
		await physics_frame
	_check(tree_sprite.self_modulate.a < 0.6, "canopy fades with the player behind it (alpha %.2f)" % tree_sprite.self_modulate.a)
	test_tree.queue_free()

	# Twigs on the ground snap underfoot; every foliage sound set is wired.
	player.global_position = Vector2(24, 22) * 16 + Vector2(0, 30)
	player.velocity = Vector2.ZERO
	var sticks := (load("res://game/world/props/sticks.tscn") as PackedScene).instantiate() as Node2D
	sticks.position = player.global_position + Vector2(-30, 4)
	main.get_node("TestMap/Entities").add_child(sticks)
	await physics_frame
	Input.action_press(&"move_left")
	for i in 40:
		await physics_frame
	Input.action_release(&"move_left")
	_check(sticks.get_node("Reactor").sounds_played >= 1, "stepping on sticks snaps twigs")
	sticks.queue_free()
	for set_name in ["grass_rustle", "leaves_rustle", "twig_snap", "tree_bump", "trunk_knock"]:
		var r := load("res://assets/audio/sfx/%s.tres" % set_name) as AudioStreamRandomizer
		_check(r != null and r.streams_count >= 3, "sound set %s has variations" % set_name)
	_check(AudioServer.get_bus_index(&"Music") > 0 and AudioServer.get_bus_index(&"SFX") > 0, "Music and SFX buses exist")

	# Camp, clock, HUD and day/night.
	var map := main.get_node("TestMap")
	_check(map.has_node("Entities/Bonfire"), "the town has its bonfire")
	var bonfire := map.get_node("Entities/Bonfire") as Node2D
	_check(bonfire.global_position.distance_to(Vector2(154, 113) * 16) < 64.0, "bonfire is next to the start")
	_check(WildsGen.RECT.get_area() >= 20 * WildsGen.CORE.get_area() and bonfire.global_position.distance_to(Vector2(WildsGen.CORE.get_center()) * 16) < 400.0
		and Vector2(WildsGen.CORE.get_center()).distance_to(Vector2(WildsGen.RECT.get_center())) < 12.0,
		"the land is 20 times the old map, the town in the middle of it (%s)" % str(WildsGen.RECT.size))
	var camp_rects: Array[Rect2] = []
	for camp_name: String in ["LogSeat", "FirewoodPile", "StumpAxe", "Well", "Workbench", "CharcoalKiln"]:
		var piece := map.get_node("Entities/" + camp_name) as Node2D
		var spr := piece.get_node("Sprite") as Sprite2D
		camp_rects.append(Rect2(spr.get_rect().position + piece.global_position + spr.position, spr.get_rect().size))
	var covering: Array[String] = []
	for n in _world_objects(map.get_node("Entities")):
		if n.name in ["TentOld", "Bedroll", "LogSeat", "FirewoodPile", "StumpAxe", "Well", "Workbench", "CharcoalKiln", "Bonfire", "Player"] \
				or not (n.get_node_or_null("Sprite") is Sprite2D):
			continue
		var spr := n.get_node("Sprite") as Sprite2D
		var r := Rect2(spr.get_rect().position + (n as Node2D).global_position + spr.position, spr.get_rect().size)
		for k in camp_rects:
			if r.intersects(k):
				covering.append(String(n.name))
	_check(covering.is_empty(), "no tree, bush or grass is drawn over the camp pieces (%s)" % str(covering))
	await process_frame
	var shown := 0
	var hidden := 0
	for chunk: Node in get_nodes_in_group(&"map_chunk"):
		if (chunk as Node2D).visible:
			shown += 1
		else:
			hidden += 1
	_check(shown > 0 and hidden > shown * 5, "only the prop chunks near the camera are drawn (%d shown, %d hidden)" % [shown, hidden])
	var clock := root.get_node("GameClock") # looked up at runtime: autoload names don't exist when test scripts compile
	var hud := "HUD/TopLeft/Clock/Row/"
	var phase_label := main.get_node(hud + "Info/PhaseRow/Phase") as Label
	var season_label := main.get_node(hud + "Info/Season") as Label
	var day_label := main.get_node(hud + "Dial/DayNumber") as Label
	var dial := main.get_node("HUD/TopLeft/Clock").get(&"dial") as ColorRect # (by name: the clock needs the autoloads, which this script is compiled before)
	_check(is_equal_approx(clock.DAY_SECONDS, 1200.0) and clock.SEGMENTS == 16, "a day is 16 segments of 75 s (20 min)")
	_check(clock.season == &"spring" and clock.day == 1, "the game starts on day 1 of spring")
	var seg_sum: int = clock.segments.x + clock.segments.y + clock.segments.z
	_check(seg_sum == 16, "today's day/dusk/night segments add up to 16 (got %d)" % seg_sum)
	var mid_summer: Vector3i = clock.segments_for(&"summer", 7)
	var mid_winter: Vector3i = clock.segments_for(&"winter", 7)
	_check(mid_summer == Vector3i(11, 2, 3), "mid-summer is 11 day / 2 dusk / 3 night (got %s)" % mid_summer)
	_check(mid_winter == Vector3i(5, 4, 7), "mid-winter is 5 day / 4 dusk / 7 night (got %s)" % mid_winter)
	clock.set_phase(&"day", 60.0)
	await process_frame
	await process_frame
	_check(phase_label.text == "DAY" and season_label.text == "SPRING 1" and day_label.text == "1",
		"HUD shows day 1, spring, day phase (got %s / %s / %s)" % [day_label.text, season_label.text, phase_label.text])
	_check(dial.is_visible_in_tree() and dial.material != null, "HUD dial is drawn")
	var music := main.get_node("Music")
	var day_track := music.get_node("Day") as AudioStreamPlayer
	var night_track := music.get_node("Night") as AudioStreamPlayer
	_check(day_track.stream != null and night_track.stream != null, "day and night music tracks are loaded")
	_check(day_track.playing and day_track.bus == &"Music", "music plays on the Music bus")
	music.fade_seconds = 0.05
	await process_frame
	await process_frame
	_check(day_track.volume_db > night_track.volume_db + 20.0, "the day theme plays by day (%.1f vs %.1f dB)" % [day_track.volume_db, night_track.volume_db])
	var tint := map.get_node("DayNight") as CanvasModulate
	var noon := tint.color.v
	var light := bonfire.get_node("Light") as PointLight2D
	var noon_light := light.energy
	await _shot("05_noon")
	clock.set_phase(&"dusk", 20.0)
	await process_frame
	await process_frame
	var dusk := tint.color.v
	_check(phase_label.text == "DUSK", "HUD shows dusk (got %s)" % phase_label.text)
	_check(dusk < noon * 0.9, "dusk is dimmer than day (%.2f vs %.2f)" % [dusk, noon])
	clock.set_phase(&"night", 20.0)
	await process_frame
	await process_frame
	_check(tint.color.v < dusk * 0.6, "night is darker than dusk (%.2f vs %.2f)" % [tint.color.v, dusk])
	_check(light.energy > noon_light * 2.0, "bonfire glows brighter at night (%.2f vs %.2f)" % [light.energy, noon_light])
	_check(phase_label.text == "NIGHT", "HUD shows night (got %s)" % phase_label.text)
	for i in 5:
		await process_frame
	_check(night_track.volume_db > day_track.volume_db + 20.0, "the night theme takes over at night (%.1f vs %.1f dB)" % [night_track.volume_db, day_track.volume_db])
	await _shot("06_night")
	var day_before: int = clock.day
	clock.advance(clock.DAY_SECONDS - clock.elapsed + 1.0)
	_check(clock.day == day_before + 1 and clock.phase() == &"day", "the night ends in a new day")
	await process_frame
	_check(day_label.text == str(day_before + 1), "HUD day number follows (got %s)" % day_label.text)
	var to_winter: int = 43 - clock.day
	clock.advance(to_winter * clock.DAY_SECONDS)
	_check(clock.season == &"winter" and clock.day_in_season == 1, "day 43 is the first day of winter (got %s, %d)" % [clock.season, clock.day_in_season])
	await process_frame
	_check(season_label.text == "WINTER 1", "HUD shows the season (got %s)" % season_label.text)
	await _season_checks()
	await _walled_land_checks()
	player.inventory.remove(9, 9999) # what the checks picked up


	# Equipment, hotbar and skeleton.
	player.global_position = Vector2(24, 22) * 16
	player.velocity = Vector2.ZERO
	var eq: Equipment = player.equipment
	var inv: Inventory = player.inventory
	var stats := eq.total_stats()
	_check(eq.get_item(ItemData.Slot.HEAD).id == &"knight_helm" and eq.get_item(ItemData.Slot.CHEST).id == &"knight_breastplate"
		and eq.get_item(ItemData.Slot.LEGS).id == &"knight_greaves", "the knight starts in his helm, breastplate and greaves")
	_check(eq.get_item(ItemData.Slot.PRIMARY).id == &"knight_sword" and eq.get_item(ItemData.Slot.SECONDARY).id == &"knight_shield",
		"with the sword and the round shield")
	_check(stats[&"precision"] == 1 and stats[&"defense"] == 8 and stats[&"offense"] == 1 and stats[&"endurance"] == 2
		and stats[&"mobility"] == 1, "knight's stats (%s)" % str(stats))
	_check(inv.get_stack(0).item.id == &"axe" and inv.count_of(load("res://data/items/sticks.tres")) == 12,
		"the start kit is in the inventory (axe first, 12 sticks)")
	_check(inv.get_stack(4).item.id == &"wooden_bucket" and inv.get_stack(4).water == 10,
		"a full wooden bucket in hotbar slot 5 (%d water)" % inv.get_stack(4).water)
	_check(inv.get_stack(5).item.id == &"carrot_seeds" and inv.get_stack(5).count == 10, "carrot seeds in hotbar slot 6")
	_check(inv.get_stack(7).item.id == &"sickle", "the sickle is in hotbar slot 8")
	_check(inv.get_stack(8).item.id == &"willow_rod" and inv.get_stack(9).is_empty() and inv.get_stack(13).item.id == &"sticks"
		and inv.get_stack(10).item.id == &"wooden_club", "the willow rod in hotbar slot 9; the club, buckler, sticks... in the bag")
	var key3 := InputEventAction.new()
	key3.action = &"hotbar_3"
	key3.pressed = true
	Input.parse_input_event(key3)
	await process_frame
	await process_frame
	_check(inv.selected == 2, "key 3 selects hotbar slot 3 (got %d)" % (inv.selected + 1))
	var main_hand := player.rig.main_hand
	_check(inv.get_stack(2).item.id == &"hoe", "the hoe is in hotbar slot 3")
	_check(main_hand.texture == load("res://data/items/hoe.tres").held_texture, "the selected hoe is held in the hand")
	_check(inv.get_stack(3).item.id == &"shovel", "the shovel is in hotbar slot 4")
	inv.swap(10, 8) # bag -> hotbar slot 9
	_check(inv.get_stack(8).item.id == &"wooden_club" and inv.get_stack(10).item.id == &"willow_rod",
		"a bag item swaps with a hotbar one")
	inv.select(8)
	_check(main_hand.texture == load("res://data/items/wooden_club.tres").icon, "the selected club is held in the hand")
	inv.select(0)
	_check(main_hand.texture == load("res://data/items/axe.tres").held_texture, "selecting the axe puts it in the hand")
	inv.select(9) # an empty slot: in normal stance the sword stays in its scabbard
	_check(main_hand.texture == null, "selecting an empty slot leaves the hand empty (sword sheathed)")
	var sword := load("res://data/items/knight_sword.tres") as ItemData
	var shield := load("res://data/items/knight_shield.tres") as ItemData
	_check(not player.combat_stance and player.rig.sheath.texture == sword.stowed_texture
		and player.rig.back_shield.texture == shield.held_texture and player.rig.off_hand.texture == null,
		"normal stance: the sword at his hip, the shield on his back")
	var stance_key := InputEventAction.new()
	stance_key.action = &"stance"
	stance_key.pressed = true
	Input.parse_input_event(stance_key)
	await create_timer(0.9).timeout # weapon_draw plays: the sword comes out on its grip frame
	_check(player.combat_stance and main_hand.texture == sword.held_texture and player.rig.off_hand.texture == shield.held_texture
		and player.rig.sheath.texture == null and player.rig.back_shield.texture == null,
		"R draws the sword and the shield (combat stance)")
	_check(String(player.sprite.animation).begins_with("combat_idle_"), "and he stands on guard (%s)" % player.sprite.animation)
	var stance_up := InputEventAction.new()
	stance_up.action = &"stance"
	Input.parse_input_event(stance_up)
	Input.parse_input_event(stance_key)
	await create_timer(0.9).timeout # weapon_draw reversed: sheathed
	_check(not player.combat_stance and main_hand.texture == null and player.rig.sheath.texture != null
		and String(player.sprite.animation).begins_with("idle_"), "R again puts them away: relaxed idle (%s)" % player.sprite.animation)
	Input.parse_input_event(stance_up)
	var base_speed: float = player.max_speed / 1.03
	_check(Equipment.SLOTS == [ItemData.Slot.HEAD, ItemData.Slot.CHEST, ItemData.Slot.LEGS, ItemData.Slot.PRIMARY,
		ItemData.Slot.SECONDARY, ItemData.Slot.RING, ItemData.Slot.AMULET], "three armour slots: headgear, armor (vest + gauntlets), leggings (+ boots), two weapons, a ring and an amulet")
	var made := CharacterRig.of(player)
	var helm_layer := player.get_node("HeadLayer") as AnimatedSprite2D
	var chest_layer_k := player.get_node("ChestLayer") as AnimatedSprite2D
	var from := func(id: StringName) -> int: return inv.slots.find_custom(func(st: ItemStack) -> bool: return not st.is_empty() and st.item.id == id)
	_check(made != null and rig_wears(made, "knight", "knight", "knight"), "he is put together out of pieces: the knight's (%s)" % str(made.worn))
	_check(helm_layer.visible and chest_layer_k.visible and helm_layer.scale == Vector2.ONE and chest_layer_k.sprite_frames.has_animation(&"combat_idle_south"),
		"in the world's own pixels, for every clip")
	player.unequip_to_inventory(ItemData.Slot.HEAD)
	_check(rig_wears(made, "knight_body", "knight", "knight") and helm_layer.visible, "without the helm: his own head and hair")
	player.equip_from_inventory(from.call(&"knight_helm"))
	_check(player.unequip_to_inventory(ItemData.Slot.CHEST) and rig_wears(made, "knight", "knight_body", "knight"), "without the breastplate: his shirt")
	_check(player.equip_from_inventory(from.call(&"knight_breastplate")) and rig_wears(made, "knight", "knight", "knight"), "putting it back on (from the bag) shows it again")
	_check(player.unequip_to_inventory(ItemData.Slot.LEGS) and eq.total(&"mobility") == 0 and rig_wears(made, "knight", "knight", "knight_body")
		and is_equal_approx(player.max_speed, base_speed), "taking the leggings off removes their Mobility speed bonus, and shows his own trousers")
	_check(player.equip_from_inventory(from.call(&"knight_greaves")) and player.max_speed > base_speed,
		"putting the leggings back on makes him faster")
	var rig: SkeletonRig = player.rig
	var body := player.sprite
	player.set_physics_process(false) # hold the animation still while we step through it
	body.play(&"walk_east")
	body.frame = 0
	await process_frame
	_check(rig.current.size() == 18, "the skeleton has 18 joints on every frame")
	var hand_a := (rig.get_node("HandR") as Node2D).position
	var foot_a := (rig.get_node("FootR") as Node2D).position
	body.frame = 3
	await process_frame
	var foot_b := (rig.get_node("FootR") as Node2D).position
	_check(foot_a != foot_b, "the feet move with the walk (%s -> %s)" % [foot_a, foot_b])
	_check(hand_a.y > -24 and hand_a.y < -4, "the right hand sits at hand height (%s)" % hand_a)
	_check((rig.get_node("Head") as Node2D).position.y < (rig.get_node("Hips") as Node2D).position.y,
		"head above hips")
	body.play(&"idle_south")
	player.set_physics_process(true)

	# Tool use (left click): the axe chops, the shovel digs, weapons are put away while a tool is out.
	inv.select(9)
	player.set_combat_stance(true, false)
	_check(player.rig.off_hand.texture != null, "in combat stance the shield is on his arm")
	inv.select(0) # axe
	_check(not player.combat_stance and player.rig.off_hand.texture == null and player.rig.back_shield.texture != null,
		"picking the axe puts the weapons away (shield back on his back)")
	var hits: Array = []
	player.tool_used.connect(func(item: ItemData, at: Vector2) -> void: hits.append([item, at]))
	_check(player.use_held_item(player.global_position + Vector2(60, 0)), "left click uses the axe")
	_check(body.animation == &"tool_chop_east" and player.is_using(), "the axe chops toward the click (%s)" % body.animation)
	_check(not player.use_held_item(player.global_position + Vector2(0, 60)), "no second swing while one is playing")
	await create_timer(0.12).timeout
	_check(main_hand.transform != Transform2D.IDENTITY, "the axe swings with the hands")
	var layer_frame := (player.get_node("ChestLayer") as AnimatedSprite2D).animation
	_check(layer_frame == &"tool_chop_east", "the tunic follows the chop (%s)" % layer_frame)
	await create_timer(0.9).timeout
	_check(hits.size() == 1 and hits[0][0].id == &"axe" and hits[0][1].x > player.global_position.x,
		"the chop lands once, in front of him (%s)" % str(hits))
	_check(not player.is_using() and body.animation == &"idle_east", "back to idle after the chop (%s)" % body.animation)
	var in_hand := CharacterRig.of(player)
	var level := in_hand.points("east", SkeletonRig.TRAIL)
	_check(in_hand.grip == &"trail" and absf(level.x) < 35.0 and main_hand.transform.is_equal_approx(SkeletonRig.swing_transform(level.x, level.z, false)),
		"between swings he carries the axe level at his side, its head before him (%.0f degrees)" % level.x)
	var some: Townsman = (get_first_node_in_group(&"settlement") as Settlement).man(&"osric")
	for id: StringName in [&"ale", &"logs", &"wooden_bucket"]:
		var load_ := Settlement.item(id)
		some.carry(load_)
		some._lay_by()
		some._place_load()
		var pic := some._load_back if some._load_back.visible else some._load_sprite
		var far := (pic.position + pic.texture.get_size() / 2.0).distance_to(Vector2(0, -9))
		_check(pic.visible and far < 16.0 and pic.texture.get_width() <= 15 and CharacterRig.of(some.knight).grip == Carried.how(load_) and some.knight.rig.main_hand.texture == null,
			"what a townsman carries is in his hands, in proportion to him (%s: %.0f px off, %s)" % [id, far, pic.texture.get_size()])
	some.carry(null)
	some._lay_by()
	_check(not some.knight.has_meta(&"laden") and not some._load_sprite.visible, "and his hands are free again")
	inv.select(2) # hoe
	_check(player.use_held_item(player.global_position + Vector2(0, -60)) and body.animation == &"tool_chop_north",
		"the hoe uses the same chop (%s)" % body.animation)
	await create_timer(1.0).timeout
	inv.select(3) # shovel
	_check(player.use_held_item(player.global_position + Vector2(0, 60)) and body.animation == &"tool_dig_south",
		"the shovel digs (%s)" % body.animation)
	await create_timer(1.0).timeout
	_check(hits.size() == 3 and hits[2][0].id == &"shovel", "the dig lands (%d hits)" % hits.size())
	inv.select(0)
	player.use_held_item(player.global_position + Vector2(-60, 0))
	await create_timer(0.3).timeout
	var behind_copy := player.get_node("BehindBody/MainHandBehind") as Sprite2D
	_check(player.rig.is_held_behind(main_hand) and behind_copy.texture == main_hand.texture and not main_hand.visible,
		"facing west, the axe in his far hand is drawn behind the body (not under the ground)")
	await create_timer(0.8).timeout
	inv.select(9) # an empty slot: the sword is in hand
	_check(player.use_held_item(player.global_position + Vector2(60, 0)) and player.is_attacking()
		and player.current_attack().id == &"sword_heavy_1" and player.combat_stance,
		"left click with the sword in hand draws it and swings it (%s)" % body.animation)
	await create_timer(1.4).timeout
	_check(not player.is_using() and String(body.animation).begins_with("combat_idle_"),
		"the attack ends on guard (%s)" % body.animation)
	inv.select(5)
	_check(player.rig.main_hand.texture == null and player.rig.off_hand.texture == null,
		"with seeds selected the weapons are put away")
	inv.select(0)

	# Farming: hoe an empty tile, plant a carrot, water it, it grows on watered days, harvest it,
	# refill the bucket at the well.
	var farm := main.get_node("TestMap/FarmLand") as FarmLand
	var game_clock := root.get_node("GameClock")
	player.global_position = Vector2(143 * 16 + 8, 94 * 16 + 10) # just north of the free part of the field
	await physics_frame
	var plot := Vector2i(143, 95)
	_check(farm.plots.is_empty() and farm.withered_textures.size() == 6, "no dead plot in the town, but the farm still knows dead plants")
	for chunk in get_nodes_in_group(&"map_chunk"): # room for a test field
		for thing: Node2D in chunk.get_children():
			if Rect2(136, 92, 10, 9).has_point(thing.position / 16.0):
				thing.free()
	await physics_frame
	for k in 8:
		farm.withered_plots.append(Vector2i(138 + k % 4, 95 + k / 4))
	farm._add_withered_plots()
	_check(not farm.can_till(Vector2i(141, 104)), "the well's tile can't be tilled")
	_check(farm.is_withered(Vector2i(138, 95)) and farm.is_withered(Vector2i(141, 96)) and not farm.can_plant(Vector2i(138, 95)),
		"withered plots start tilled and can't be planted yet")
	_check(farm.till(Vector2i(138, 95)) and not farm.is_withered(Vector2i(138, 95)) and farm.can_plant(Vector2i(138, 95)),
		"the hoe clears a withered plot, ready to plant")
	_check(farm.interact(farm.cell_center(Vector2i(139, 95))) and farm.can_plant(Vector2i(139, 95)), "E pulls a withered plant")
	var shovel := load("res://data/items/shovel.tres") as ItemData
	var soil := farm.get_node("Soil") as TileMapLayer
	var dug := Vector2i(142, 97)
	_check(farm.till(dug) and soil.get_cell_source_id(dug) >= 0, "the hoe tills a tile to fill back in")
	player.tool_used.emit(shovel, farm.cell_center(dug))
	_check(not farm.plots.has(dug) and soil.get_cell_source_id(dug) == -1 and farm.can_till(dug),
		"the shovel fills tilled soil back in (plain ground, can be tilled again)")
	player.tool_used.emit(shovel, farm.cell_center(Vector2i(141, 96)))
	_check(not farm.plots.has(Vector2i(141, 96)) and not farm.is_withered(Vector2i(141, 96)),
		"the shovel digs up a withered plot with its dead plant")
	var spare := Vector2i(140, 98)
	farm.till(spare)
	farm.drop_withered(Rect2i(140, 95, 1, 1))
	_check(not farm.plots.has(Vector2i(140, 95)) and farm.is_withered(Vector2i(140, 96)) and farm.plots.has(spare), "an old game's dead plot can be taken out, the rest of the farm stays")
	farm.untill(spare)
	farm.plots[Vector2i(140, 95)] = farm._new_plot()
	farm._refresh_soil(Vector2i(140, 95))
	inv.select(2) # hoe
	var stamina_before := player.stamina
	player.use_held_item(player.global_position + Vector2(0, 60))
	_check(player.stamina == stamina_before, "swinging a tool takes no stamina")
	await create_timer(1.0).timeout
	_check(farm.is_tilled(plot), "the hoe turns the empty tile in front of him into tilled soil")
	inv.select(5) # seeds
	_check(player.use_held_item(player.global_position + Vector2(0, 60)) and farm.stage_at(plot) == 0
		and inv.get_stack(5).count == 9, "a carrot seed is planted on the tilled soil (%d seeds left)" % inv.get_stack(5).count)
	await create_timer(0.5).timeout
	_check(not player.use_held_item(player.global_position + Vector2(0, 60)) and inv.get_stack(5).count == 9,
		"can't plant twice on one plot")
	inv.select(4) # bucket
	await create_timer(0.5).timeout
	_check(player.use_held_item(player.global_position + Vector2(0, 60)) and farm.is_watered(plot)
		and inv.get_stack(4).water == 9, "the bucket waters the plot (9 water left)")
	await create_timer(0.1).timeout
	_check(player.rig.pour > 0.0 and player.rig.off_hand.texture == null, "the bucket tips as it pours")
	game_clock.advance(GameClock.DAY_SECONDS)
	_check(farm.stage_at(plot) == 1 and not farm.is_watered(plot), "a watered day grows it a stage; the soil dries overnight")
	game_clock.advance(GameClock.DAY_SECONDS)
	_check(farm.stage_at(plot) == 1, "a day without water: no growth")
	for d in 3:
		farm.water(plot)
		game_clock.advance(GameClock.DAY_SECONDS)
	_check(farm.is_grown(plot) and farm.stage_at(plot) == 4, "after 4 watered days the carrot is grown (stage %d)" % farm.stage_at(plot))
	var carrot := load("res://data/items/carrot.tres") as ItemData
	await create_timer(0.5).timeout
	_check(player.interact_ahead() and inv.count_of(carrot) == 1 and farm.is_tilled(plot) and farm.crop_at(plot) == null,
		"E harvests the grown carrot into the inventory; the soil stays tilled")
	inv.set_water(4, 0)
	player.global_position = Vector2(141 * 16 + 8, 105 * 16 + 12) # just south of the well
	await physics_frame
	await create_timer(0.5).timeout
	_check(player.use_held_item(player.global_position + Vector2(0, -60)) and inv.get_stack(4).water == 10,
		"using the bucket on the well fills it (%d)" % inv.get_stack(4).water)
	await create_timer(0.5).timeout
	inv.select(0)
	player.stamina = 1.0
	_check(player.use_held_item(player.global_position + Vector2(60, 0)), "he swings a tool out of breath, too")
	await create_timer(1.0).timeout
	_check(player.stamina > 1.0, "stamina comes back while resting (%.1f)" % player.stamina)
	player.stamina = player.max_stamina
	player.mana = player.max_mana
	# The sword held facing the camera leans away from his face (up and to the left of the screen).
	inv.select(9)
	player.facing = &"south"
	player.set_combat_stance(true, false)
	player.sprite.play(player.idle_animation())
	await process_frame
	var club_dir := player.rig.main_hand.transform.basis_xform(Vector2(1, -1))
	_check(eq.get_item(ItemData.Slot.PRIMARY) != null and club_dir.x < 0.0 and club_dir.y < 0.0,
		"facing the camera, the sword points up-left, away from the face (%s)" % club_dir)
	inv.select(0)
	var hud_layer := main.get_node("HUD")
	var minimap := hud_layer.get_node("TopRight/Minimap") as Minimap
	_check(minimap != null and minimap.visible, "the minimap is in the top-right corner")
	_check(hud_layer.has_node("Bottom/Hotbar") and hud_layer.has_node("Inventory"), "HUD has the hotbar and the inventory")
	var panel := hud_layer.get_node("Inventory") as InventoryScreen
	var tab := InputEventAction.new()
	tab.action = &"inventory"
	tab.pressed = true
	Input.parse_input_event(tab)
	await process_frame
	await process_frame
	_check(panel.visible, "Tab opens the inventory")
	await _inventory_checks(panel)
	await _shot("07_equipment")

	# Esc: closes the inventory first, then opens the settings (game paused), then closes them.
	var settings := hud_layer.get_node("SettingsMenu") as SettingsMenu
	var esc := InputEventAction.new()
	esc.action = &"pause"
	esc.pressed = true
	Input.parse_input_event(esc)
	await process_frame
	await process_frame
	_check(not panel.visible and not settings.visible,
		"Esc closes the inventory (and does not open the settings)")
	Input.parse_input_event(esc)
	await process_frame
	await process_frame
	_check(settings.visible and paused, "Esc opens the settings and pauses the game")
	var music_bus := AudioServer.get_bus_index(&"Music")
	var music_node := main.get_node("Music")
	_check(music_node.can_process(), "the music keeps playing while paused")
	var left := InputEventAction.new()
	left.action = &"move_left"
	left.pressed = true
	Input.parse_input_event(left) # the music row is selected: one step down
	await process_frame
	var left_up := InputEventAction.new()
	left_up.action = &"move_left"
	Input.parse_input_event(left_up)
	_check(GameSettings.volume(&"Music") == GameSettings.VOLUME_STEPS - 1 and AudioServer.get_bus_volume_db(music_bus) < -0.5,
		"A lowers the music volume (%d, %.1f dB)" % [GameSettings.volume(&"Music"), AudioServer.get_bus_volume_db(music_bus)])
	await _shot("08_settings")
	GameSettings.set_volume(&"Music", 0)
	_check(AudioServer.is_bus_mute(music_bus), "music at 0 is muted")
	GameSettings.set_volume(&"Music", GameSettings.VOLUME_STEPS)
	_check(not AudioServer.is_bus_mute(music_bus) and is_equal_approx(AudioServer.get_bus_volume_db(music_bus), 0.0), "music back to full")
	await _menu_checks(settings)
	Input.parse_input_event(esc)
	await process_frame
	await process_frame
	_check(not settings.visible and not paused, "Esc closes the settings and resumes")

	# World map: M opens it (paused), M closes; the minimap's corner button opens it; Esc closes it.
	var world_map := hud_layer.get_node("WorldMap") as WorldMap
	var map_key := InputEventAction.new()
	map_key.action = &"map"
	map_key.pressed = true
	Input.parse_input_event(map_key)
	await process_frame
	await process_frame
	var whole := world_map.map_rect()
	_check(world_map.visible and paused and whole.size.x > 500.0
		and Rect2(Vector2.ZERO, world_map.size).encloses(whole),
		"M opens the world map: the whole 304x202 map on screen (%s), game paused" % whole)
	_check(whole.has_point(world_map.to_map(player.global_position)), "the player is marked on the world map")
	await _shot("12_world_map")
	Input.parse_input_event(map_key)
	await process_frame
	await process_frame
	_check(not world_map.visible and not paused, "M closes it again")
	var maximize := hud_layer.get_node("TopRight/Minimap/Maximize") as Control
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	maximize.gui_input.emit(click)
	await process_frame
	_check(world_map.visible, "the button on the minimap's corner opens the world map")
	Input.parse_input_event(esc)
	await process_frame
	await process_frame
	_check(not world_map.visible and not paused and not settings.visible, "Esc closes the world map (not opening the settings)")

	# Weather: six kinds, a forecast that takes over, rain that waters the farm, lightning, fog.
	var weather := main.get_node("TestMap/Weather") as Weather
	var kinds: Array[String] = []
	for t: WeatherType in weather.types:
		kinds.append(t.display_name)
	_check(kinds.slice(0, 6) == ["Clear", "Overcast", "Light Rain", "Heavy Rain", "Thunderstorm", "Fog"] and kinds.size() == 9, "nine kinds of weather (%s)" % str(kinds))
	_check(weather.current != null and weather.upcoming != null and weather.upcoming != weather.current and weather.time_left > 0.0,
		"there is a current weather and a different one forecast")
	var info := "TopLeft/Clock/Row/Info/"
	await process_frame
	_check((hud_layer.get_node(info + "WeatherRow/Name") as Label).text == weather.current.display_name.to_upper()
		and (hud_layer.get_node(info + "ForecastRow/Name") as Label).text == weather.upcoming.display_name.to_upper()
		and (hud_layer.get_node(info + "ForecastRow/Icon") as TextureRect).texture == weather.upcoming.icon,
		"the clock shows the weather and the forecast")
	var forecast := weather.upcoming
	weather.advance(weather.time_left + 0.1)
	await process_frame
	_check(weather.current == forecast and weather.upcoming != forecast
		and (hud_layer.get_node(info + "WeatherRow/Name") as Label).text == forecast.display_name.to_upper(),
		"when a spell ends the forecast weather arrives and a new forecast is made")
	var ok_order := true
	for i in 300:
		var before := weather.current
		weather.advance(weather.time_left + 0.01)
		if weather.current == before or not weather.current.can_follow(before):
			ok_order = false
	_check(ok_order, "300 changes of weather all follow the rules (never the same twice, storms build from rain or clouds)")
	weather.set_weather(&"heavy_rain", true)
	await process_frame
	var dry := 0
	for cell: Vector2i in farm.plots:
		if not farm.plots[cell]["watered"]:
			dry += 1
	_check(weather.is_raining() and dry == 0 and not farm.plots.is_empty(), "rain waters every plot (%d plots)" % farm.plots.size())
	_check((weather.get_node("RainHeavy") as CPUParticles2D).emitting and (weather.get_node("CloudShadows") as CanvasItem).visible,
		"heavy rain falls under cloud shadows")
	var day_night := main.get_node("TestMap/DayNight") as CanvasModulate
	_check(weather.tint().v < 1.0, "the light dims a little under rain")
	var darkest := 1.0
	for t: WeatherType in weather.types:
		darkest = minf(darkest, Color.WHITE.lerp(weather.dim_color, t.dim).v)
	_check(darkest >= 0.9, "no weather dims the daylight by more than 10%% (darkest %.2f)" % darkest)
	await _shot("09_rain")
	weather.set_weather(&"thunderstorm", true)
	var struck: Array[bool] = [false]
	weather.lightning_struck.connect(func() -> void: struck[0] = true)
	weather.advance(16.0)
	_check(struck[0], "thunderstorms bring lightning")
	weather.set_weather(&"fog", true)
	await process_frame
	_check((weather.get_node("Fog") as CanvasItem).visible and not (weather.get_node("RainHeavy") as CPUParticles2D).emitting,
		"fog rolls in and the rain stops")
	var fog_mat := (weather.get_node("Fog") as CanvasItem).material as ShaderMaterial
	_check((fog_mat.get_shader_parameter(&"clear_center") as Vector2).distance_to(player.global_position) < 20.0
		and (fog_mat.get_shader_parameter(&"clear_radius") as Vector2).y > 0.0, "fog keeps clear around the player")
	await _shot("10_fog")
	weather.set_weather(&"clear")
	weather.advance(5.0)
	_check(weather.fog > 0.1 and weather.fog < 0.85, "weather changes blend in gradually (fog %.2f)" % weather.fog)
	weather.set_weather(&"clear", true)
	await process_frame
	_check(not (weather.get_node("Fog") as CanvasItem).visible and weather.tint().is_equal_approx(Color.WHITE), "clear skies")

	# Rain puddles: every rain on dry ground scatters them afresh; they fill in the rain (more and
	# bigger in heavy rain), reflect him, dry afterwards (slower in Winter), and ripple and splash when
	# walked through. Rain-soaked mud: the shovel digs earthworms out of it.
	var puddles := main.get_node("TestMap/Puddles") as Puddles
	puddles.set_wetness(0.0)
	puddles.dampness = 0.0
	weather.set_weather(&"light_rain", true)
	puddles.advance(1.0)
	puddles.finish_scatter()
	_check(puddles.puddle_count() > 300 and puddles.mud_count() > 100,
		"rain scatters puddles and soaked mud over the forest (%d, %d)" % [puddles.puddle_count(), puddles.mud_count()])
	_check(puddles.largest_puddle() >= 76, "some are big pools (%d px wide)" % puddles.largest_puddle())
	puddles.advance(600.0)
	var light_water := puddles.water_amount()
	_check(puddles.wetness > 0.4 and puddles.wetness < 0.6, "light rain leaves the ground half soaked (%.2f)" % puddles.wetness)
	weather.set_weather(&"heavy_rain", true)
	puddles.advance(puddles.fill_seconds)
	_check(puddles.wetness > 0.97, "heavy rain soaks it within %d s (%.2f)" % [puddles.fill_seconds, puddles.wetness])
	_check(puddles.water_amount() > light_water * 1.8, "heavy rain: more and bigger puddles (%.0f vs %.0f)"
		% [puddles.water_amount(), light_water])
	var pud := puddles.puddle_near(player.global_position, 1600.0, 42)
	_check(pud != Vector2.INF and puddles.is_puddle(pud), "a puddle near the camp holds water")
	var before_puddle := player.global_position
	player.global_position = pud + Vector2(0, -6)
	player.snap_camera()
	await physics_frame
	await process_frame
	await process_frame
	_check(puddles.shown_count() > 0, "puddles in view are drawn (%d)" % puddles.shown_count())
	_check(puddles.reflection_count() > 0, "standing at the water's edge, he's reflected in it (%d pictures)"
		% puddles.reflection_count())
	_check(not puddles.splash(Vector2(-500, -500)), "no splash on dry ground")
	player.global_position = pud
	await physics_frame
	await physics_frame
	await process_frame
	_check(puddles.ripple_count() > 0, "stepping into a puddle sends out ripples")
	await _shot("10b_puddle")
	var mud := puddles.mud_near(player.global_position, 2400.0)
	_check(mud != Vector2.INF, "the rain has soaked some patches of soil")
	var worm := load("res://data/items/earthworm.tres") as ItemData
	var worms_before := inv.count_of(worm)
	player.global_position = mud + Vector2(0, -16)
	player.facing = &"south"
	player.snap_camera()
	await physics_frame
	player.stamina = player.max_stamina
	player.mana = player.max_mana
	inv.select(3) # the shovel
	await process_frame
	_check(player.use_held_item(mud), "he digs the mud with the shovel")
	await create_timer(1.8).timeout
	_check(inv.count_of(worm) > worms_before, "and digs up earthworms (%d)" % (inv.count_of(worm) - worms_before))
	_check(not puddles.dig_at(mud), "a dug patch gives no more")
	inv.select(0)
	weather.set_weather(&"clear", true)
	var pud_clock := root.get_node("GameClock")
	var season_was: StringName = pud_clock.season
	pud_clock.season = &"autumn"
	var autumn_rate := puddles.drying_factor()
	pud_clock.season = &"winter"
	_check(puddles.drying_factor() < autumn_rate * 0.6, "puddles dry slower in Winter")
	pud_clock.season = &"summer"
	_check(puddles.drying_factor() > autumn_rate * 1.5, "and faster in Summer")
	pud_clock.season = season_was
	puddles.advance(puddles.dry_seconds * 0.5 / puddles.drying_factor())
	_check(puddles.wetness > 0.4 and puddles.wetness < 0.6, "after the rain they shrink as they dry (%.2f)" % puddles.wetness)
	puddles.advance(puddles.dry_seconds * 3.0 / puddles.drying_factor())
	await process_frame
	await process_frame
	_check(puddles.wetness == 0.0 and puddles.dampness == 0.0 and not puddles.is_puddle(pud) and puddles.shown_count() == 0,
		"and in time they're gone, damp soil and mud and all (wet %.2f, damp %.2f, puddle %s, shown %d)"
		% [puddles.wetness, puddles.dampness, puddles.is_puddle(pud), puddles.shown_count()])
	var old_spots := puddles.puddle_positions()
	var old_episode := puddles.episode
	weather.set_weather(&"light_rain", true)
	puddles.advance(1.0)
	puddles.finish_scatter()
	var same_spots := 0
	for p in puddles.puddle_positions():
		if old_spots.has(p):
			same_spots += 1
	_check(puddles.episode == old_episode + 1 and same_spots < puddles.puddle_count() / 5,
		"the next rain makes its puddles in new places (%d of %d the same)" % [same_spots, puddles.puddle_count()])
	weather.set_weather(&"clear", true)
	puddles.set_wetness(0.0)
	puddles.dampness = 0.0
	await _footprint_checks(weather, puddles)
	player.global_position = before_puddle
	player.snap_camera()
	await physics_frame

	# Fishing: the lake and depths, casting (aim checks, the cast, he's planted), bites (nibbles, the
	# strike window), the fight (counters, tension, stamina, progress), catching, snapping, escaping,
	# and what interrupts it.
	var waters := get_first_node_in_group(&"fishing_waters") as FishingWaters
	_check(waters != null and waters.body_count() >= 8, "the fishing waters know every pond and the lake (%d bodies)"
		% (waters.body_count() if waters else 0))
	var lake := waters.body_by_name("DUSKMERE LAKE")
	var lake_depths := waters.body_depth_counts(lake)
	var pond_open := 0.0
	var ponds_n := 0
	for b in waters.body_count():
		if b != lake and not waters._bodies[b].has("river"):
			var dc := waters.body_depth_counts(b)
			pond_open += dc[0] + dc[1] + dc[2]
			ponds_n += 1
	var lake_open := lake_depths[0] + lake_depths[1] + lake_depths[2]
	var ratio := float(lake_tiles_or(waters, lake)) / (float(_pond_tiles(waters, lake)) / ponds_n)
	_check(lake >= 0 and ratio >= 3.0 and ratio <= 4.5, "Duskmere Lake is %.1fx a pond's water" % ratio)
	_check(lake_depths[0] > 0 and lake_depths[1] > 0 and lake_depths[2] > 30,
		"the lake has shallow, medium and deep water (%s)" % lake_depths)
	_check(waters.area_at(waters.body_marker(lake).global_position).id == &"lake" and lake_open > pond_open / ponds_n,
		"the lake has its own fish tables")
	var water_mat := (get_first_node_in_group(&"world_water") as CanvasItem).material as ShaderMaterial
	_check(water_mat.get_shader_parameter(&"depth_map") != null and (water_mat.get_shader_parameter(&"depth_size") as Vector2).x > 0.0,
		"deeper water is drawn darker (the depth map is on the water shader)")
	var lake_area := waters.area_at(waters.body_marker(lake).global_position)
	_check(FishingWaters.depth_shade(0.5, lake_area) < FishingWaters.depth_shade(3.0, lake_area)
		and FishingWaters.depth_shade(3.0, lake_area) < FishingWaters.depth_shade(8.0, lake_area),
		"the water is lighter by the banks and darker out in the deep")
	var rare_deep := 0.0
	var rare_shallow := 0.0
	for d in 3:
		var table := lake_area.table(d as WaterAreaData.Depth)
		for i in table.fish.size():
			if table.fish[i].rarity >= FishData.Rarity.RARE:
				if d == 2:
					rare_deep += table.weights[i]
				elif d == 0:
					rare_shallow += table.weights[i]
	_check(rare_shallow == 0.0 and rare_deep > 50.0, "rare fish keep to deep water")
	var reflections := get_first_node_in_group(&"water_reflections") as WaterReflections
	_check(reflections != null and reflections.block_count() > 5 and reflections.static_count() > 100,
		"the water reflects the bank (%d blocks, %d reflected props)" % [reflections.block_count(), reflections.static_count()])
	var fishing := player.get_node(^"Fishing") as FishingController
	var rod_item := load("res://data/items/willow_rod.tres") as ItemData
	var rod_at := -1
	for i in inv.size:
		if not inv.get_stack(i).is_empty() and inv.get_stack(i).item == rod_item:
			rod_at = i
	inv.swap(rod_at, 9)
	inv.select(9)
	await physics_frame
	_check(fishing.rod_in_hand() == rod_item and fishing.phase == FishingController.Phase.AIMING
		and player.rig.main_hand.texture == null, "the willow rod in hand: aiming (the rod is drawn by the fishing)")
	_check(inv.count_of(load("res://data/items/earthworm.tres")) > 0 and (load("res://data/items/earthworm.tres") as ItemData).bait != null,
		"earthworms are bait")
	# stand on the lake's west bank, facing the water
	var lake_centre := waters.body_marker(lake).global_position
	var bank_dir := Vector2.from_angle(deg_to_rad(200.0))
	var bank_d := 40.0
	while waters.is_water(lake_centre + bank_dir * bank_d):
		bank_d += 2.0
	var stand := lake_centre + bank_dir * (bank_d + 10.0)
	var before_fishing := player.global_position
	player.global_position = stand
	player.snap_camera()
	player.reset_physics_interpolation()
	await physics_frame
	fishing.aim_point = stand + bank_dir * 40.0 # inland
	await physics_frame
	_check(fishing.cast_problem == "NOT WATER", "aiming at dry land: no cast (%s)" % fishing.cast_problem)
	for k in 6:
		await process_frame
	_check(reflections.mover_count() > 0, "standing on the bank, he is reflected in the water")
	fishing.aim_point = stand - bank_dir * 400.0
	await physics_frame
	_check(fishing.cast_target.distance_to(stand) <= fishing.rod().max_cast + 0.5, "the cast is limited to the rod's reach")
	_check(fishing.check_cast(stand - bank_dir * (fishing.rod().max_cast + 30.0)) == "OUT OF REACH", "beyond the rod's reach: out of reach")
	fishing.aim_point = stand - bank_dir * 60.0
	await physics_frame
	_check(fishing.cast_problem == "", "aiming at the lake within reach: a good cast (%s)" % fishing.cast_problem)
	_check(waters.depth_at(stand - bank_dir * 20.0) == WaterAreaData.Depth.SHALLOW, "water by the bank is shallow")
	fishing.start_charging()
	_check(fishing.phase == FishingController.Phase.CHARGING and player.fishing_lock, "holding LMB charges the cast; he is planted")
	Input.action_press(&"move_right")
	for i in 20:
		await physics_frame
	_check(player.velocity.length() < 1.0 and player.global_position.distance_to(stand) < 1.0, "no walking while the line is out")
	Input.action_release(&"move_right")
	_check(fishing.charge > 0.2, "the charge grows while held (%.2f)" % fishing.charge)
	fishing._charge_time = 0.6 * fishing.rod().charge_time
	fishing._update_aim(true)
	fishing._release_cast()
	_check(fishing.phase == FishingController.Phase.CASTING, "releasing LMB casts")
	for i in 90:
		await physics_frame
		if fishing.phase == FishingController.Phase.WAITING:
			break
	_check(fishing.phase == FishingController.Phase.WAITING and waters.can_float(fishing.bobber_pos),
		"the float lands on the water and waits")
	_check(fishing.body == lake and fishing.bait_item != null, "fishing the lake with a worm on the hook")
	_check((get_first_node_in_group(&"fishing_hud") as Control).visible,
		"the fishing HUD is up while the line is out (it draws no panel over the float; Esc closes it)")
	# a bite: nibbles first, then the float goes under; too slow and it's gone
	fishing.debug_force_fish = load("res://data/fishing/fish/reed_perch.tres")
	fishing.debug_quick_bite = true
	fishing._start_wait()
	var nibbled := false
	for i in 60 * 12:
		await physics_frame
		nibbled = nibbled or fishing.phase == FishingController.Phase.NIBBLING
		if fishing.phase == FishingController.Phase.BITE:
			break
	_check(nibbled and fishing.phase == FishingController.Phase.BITE and fishing.bobber_under,
		"a fish comes, nibbles, then pulls the float under")
	var window := fishing.hook().reaction_window
	for i in int(window * 60.0) + 10:
		await physics_frame
	_check(fishing.phase == FishingController.Phase.WAITING, "missing the strike window: the fish is gone, the float waits again")
	for i in 60 * 12:
		await physics_frame
		if fishing.phase == FishingController.Phase.BITE:
			break
	var bait_before := inv.count_of(load("res://data/items/earthworm.tres"))
	fishing.set_hook()
	for again in 5: # (a frame too late now and then: the next bite)
		for i in 20:
			await physics_frame
		if fishing.phase == FishingController.Phase.FIGHTING:
			break
		for i in 60 * 12:
			await physics_frame
			if fishing.phase == FishingController.Phase.BITE:
				break
		fishing.set_hook()
	_check(fishing.phase == FishingController.Phase.FIGHTING and fishing.encounter != null, "LMB in time sets the hook: the fight starts")
	_check(inv.count_of(load("res://data/items/earthworm.tres")) == bait_before - 1, "the worm is used up")
	var fenc := fishing.encounter
	_check(not fenc.zones.is_empty() and (get_first_node_in_group(&"fishing_hud") as Control).visible,
		"the reeling minigame: a needle, a marked zone, the HUD")
	# Perfect in the gold middle, Good in the f_zone, Miss outside; spamming is ignored
	var f_zone: Dictionary = fenc.zones[0]
	fenc.angle = float(f_zone["center"])
	var f_before_progress := fenc.progress
	var f_scale := fenc.behavior.progress_scale * fenc.rod.progress_multiplier
	_check(fishing.reel_now() == FishingEncounter.Reel.PERFECT and is_equal_approx(fenc.progress,
		f_before_progress + fenc.rules.perfect_progress * f_scale), "a reel in the gold middle is PERFECT (+%d%%)"
		% roundi(fenc.rules.perfect_progress * f_scale * 100.0))
	_check(fishing.reel_now() == -1, "clicking again at once is ignored (input recovery: no spamming)")
	_check(absf(FishingEncounter.diff(float(f_zone["center"]), float(fenc.zones[0]["center"]))) > 1.0,
		"after a reel the zone moves to a new spot")
	fenc.cooldown = 0.0
	f_zone = fenc.zones[0]
	fenc.angle = float(f_zone["center"]) + float(f_zone["perfect"]) * 0.5 + 2.0
	f_before_progress = fenc.progress
	_check(fishing.reel_now() == FishingEncounter.Reel.GOOD and fenc.streak == 0
		and is_equal_approx(fenc.progress, f_before_progress + fenc.rules.good_progress * f_scale),
		"in the zone but off the gold: GOOD (and the perfect streak ends)")
	fenc.cooldown = 0.0
	fenc.angle = float(fenc.zones[0]["center"]) + 180.0
	var f_before_tension := fenc.tension
	f_before_progress = fenc.progress
	_check(fishing.reel_now() == FishingEncounter.Reel.MISS and fenc.tension > f_before_tension + 0.2
		and fenc.progress < f_before_progress and fenc.is_struggling(),
		"outside the zone: MISS (tension up, progress down, the fish struggles)")
	# f_rules on their own encounters: streaks, timing behaviours, frame-rate independence
	var f_rules := fishing.rules
	var f_plain := FishData.new()
	f_plain.behavior = FishBehavior.new()
	f_plain.behavior.phases.append(FishTimingPhase.new())
	var f_streak_enc := FishingEncounter.new()
	f_streak_enc.start(f_plain, f_rules, fishing.rod(), 5)
	f_streak_enc.force_reel(FishingEncounter.Reel.PERFECT)
	f_streak_enc.force_reel(FishingEncounter.Reel.PERFECT)
	_check(f_streak_enc.events.has(&"streak2") and is_equal_approx(f_streak_enc.progress,
		(2.0 * f_rules.perfect_progress + f_rules.streak2_progress) * fishing.rod().progress_multiplier),
		"two Perfects in a row: a small progress bonus")
	f_streak_enc.tension = 0.5
	f_streak_enc.force_reel(FishingEncounter.Reel.PERFECT)
	_check(f_streak_enc.events.has(&"streak3") and is_equal_approx(f_streak_enc.tension,
		0.5 - f_rules.perfect_tension_relief - f_rules.streak3_relief), "three in a row: extra tension relief")
	var f_a30 := FishingEncounter.new()
	var f_a120 := FishingEncounter.new()
	f_a30.start(f_plain, f_rules, fishing.rod(), 9)
	f_a120.start(f_plain, f_rules, fishing.rod(), 9)
	for i in 60:
		f_a30.step(1.0 / 30.0)
	for i in 240:
		f_a120.step(1.0 / 120.0)
	_check(absf(FishingEncounter.diff(f_a30.angle, f_a120.angle)) < 0.5, "the needle runs the same at 30 and 120 fps")
	var f_surprise := FishTimingPhase.new()
	f_surprise.reverse_weight = 1.0
	f_surprise.event_interval = Vector2(0.2, 0.2)
	var f_tricky := FishData.new()
	f_tricky.behavior = FishBehavior.new()
	f_tricky.behavior.phases.append(f_surprise)
	var f_rev := FishingEncounter.new()
	f_rev.start(f_tricky, f_rules, fishing.rod(), 3)
	var f_warned := false
	for i in 60:
		f_rev.step(1.0 / 60.0)
		f_warned = f_warned or f_rev.warning == FishingEncounter.Surprise.REVERSE
	_check(f_warned and f_rev.angular_velocity() < 0.0, "a reversal is announced first, then the needle turns back")
	f_surprise.reverse_weight = 0.0
	f_surprise.pause_weight = 1.0
	var f_paused := FishingEncounter.new()
	f_paused.start(f_tricky, f_rules, fishing.rod(), 4)
	var f_stopped := false
	for i in 90:
		f_paused.step(1.0 / 60.0)
		f_stopped = f_stopped or (f_paused.paused_left > 0.0 and f_paused.angular_velocity() == 0.0)
	_check(f_stopped, "a pause: the needle stops for a moment (after a warning)")
	var f_moving := FishTimingPhase.new()
	f_moving.zone_move_range = 30.0
	f_moving.zone_move_speed = 40.0
	f_moving.zone_shrink = 0.3
	f_moving.zone_count = 2
	f_moving.acceleration = 30.0
	var f_lively := FishData.new()
	f_lively.behavior = FishBehavior.new()
	f_lively.behavior.phases.append(f_moving)
	var f_mz := FishingEncounter.new()
	f_mz.start(f_lively, f_rules, fishing.rod(), 6)
	var f_c0 := float(f_mz.zones[0]["center"])
	var f_w0 := float(f_mz.zones[0]["width"])
	var f_v0 := absf(f_mz.angular_velocity())
	for i in 60:
		f_mz.step(1.0 / 60.0)
	_check(f_mz.zones.size() == 2 and absf(FishingEncounter.diff(f_c0, float(f_mz.zones[0]["center"]))) > 3.0
		and float(f_mz.zones[0]["width"]) < f_w0 and absf(f_mz.angular_velocity()) > f_v0 + 20.0,
		"two zones, moving and shrinking, and a needle speeding up")
	var f_final_phase := FishTimingPhase.new()
	f_final_phase.clear_all_zones = true
	f_final_phase.zone_count = 3
	var f_finale := FishData.new()
	f_finale.behavior = FishBehavior.new()
	f_finale.behavior.phases.append(f_final_phase)
	var f_fin := FishingEncounter.new()
	f_fin.start(f_finale, f_rules, fishing.rod(), 7)
	for i in 3:
		f_fin.angle = float(f_fin.zones[0]["center"])
		f_fin.cooldown = 0.0
		f_fin.reel()
	_check(f_fin.result == FishingEncounter.Result.CAUGHT, "the final challenge: hit every mark to land it")
	var f_tense := FishingEncounter.new()
	f_tense.start(f_plain, f_rules, fishing.rod(), 8)
	f_tense.tension = 1.0
	f_tense.step(0.2)
	f_tense.force_reel(FishingEncounter.Reel.GOOD)
	f_tense.force_reel(FishingEncounter.Reel.PERFECT)
	_check(f_tense.result == FishingEncounter.Result.NONE and f_tense.tension < 1.0, "at full tension a good reel saves the line")
	f_tense.tension = 1.0
	f_plain.behavior.strain = 0.5 # a strong fish keeps it there
	for i in int(f_tense.line.break_warning * 60.0) + 5:
		f_tense.step(1.0 / 60.0)
	_check(f_tense.result == FishingEncounter.Result.LINE_BROKE, "left at full tension, it snaps after the warning")
	f_plain.behavior.strain = 0.0
	var f_lazy := FishingEncounter.new()
	f_lazy.start(f_plain, f_rules, fishing.rod(), 10)
	for i in int(f_rules.idle_escape * 60.0) + 5:
		f_lazy.step(1.0 / 60.0)
	_check(f_lazy.result == FishingEncounter.Result.ESCAPED, "left alone too long, the fish slips away")
	# the whole fight with a pretend angler: landed into the bag
	var perch_item := load("res://data/items/reed_perch.tres") as ItemData
	var had := inv.count_of(perch_item)
	var stock_before := waters.stock(lake, fishing.depth)
	fishing.debug_force_fish = null
	fishing.debug_auto_play = FishingAutoPlayer.Skill.PERFECT
	var perfects_seen := 0
	for i in 60 * 30:
		await physics_frame
		if fishing.encounter:
			perfects_seen = fishing.encounter.perfects
		if fishing.phase == FishingController.Phase.SHOWING:
			break
	_check(fishing.phase == FishingController.Phase.SHOWING and inv.count_of(perch_item) == had + 1,
		"reeled in on the marks, landed and in the bag: a Reed Perch")
	_check(perfects_seen >= 2, "timed right, the reels were Perfect (%d)" % perfects_seen)
	_check(waters.stock(lake, fishing.depth) == stock_before - 1 or stock_before < 0, "a catch thins the water's stock")
	await _shot("10c_fishing_catch")
	for i in 150:
		await physics_frame
	_check(fishing.phase == FishingController.Phase.AIMING and not player.fishing_lock, "then he is free again, rod in hand")
	# the line snaps when held at full tension
	fishing.debug_auto_play = FishingAutoPlayer.Skill.IDLE
	fishing.debug_force_fish = load("res://data/fishing/fish/bog_pike.tres")
	fishing.aim_point = stand - bank_dir * 60.0
	fishing.start_charging()
	fishing._charge_time = 0.6 * fishing.rod().charge_time
	fishing._release_cast()
	for i in 90:
		await physics_frame
	fishing.debug_bite_now()
	fishing.set_hook()
	var snapped := false
	for i in 60 * 6:
		if fishing.encounter:
			fishing.debug_set_tension(1.0)
		await physics_frame
		if fishing.phase == FishingController.Phase.SNAPPED:
			snapped = true
			break
	_check(snapped, "held at full tension, the line snaps")
	for i in 90:
		await physics_frame
	# a fish left on an idle line slips away
	fishing.debug_auto_play = FishingAutoPlayer.Skill.IDLE
	fishing.start_charging()
	fishing._charge_time = 0.6 * fishing.rod().charge_time
	fishing._release_cast()
	for i in 90:
		await physics_frame
	fishing.debug_bite_now()
	fishing.set_hook()
	var got_away := false
	for i in 60 * 20:
		await physics_frame
		if fishing.phase == FishingController.Phase.ESCAPED:
			got_away = true
			break
	_check(got_away, "left alone, the fish gets away")
	for i in 90:
		await physics_frame
	# what stops it: damage, Esc, LMB before a bite, combat stance
	fishing.debug_auto_play = -1
	fishing.start_charging()
	fishing._charge_time = 0.6 * fishing.rod().charge_time
	fishing._release_cast()
	for i in 90:
		await physics_frame
	fishing.debug_bite_now()
	fishing.set_hook()
	for i in 10:
		await physics_frame
	player.take_hit(1.0, player.global_position + Vector2(0, -20))
	await physics_frame
	_check(not fishing.is_active() and not player.fishing_lock, "taking damage interrupts the fight")
	for i in 50:
		await physics_frame # out of the hit's invulnerable blink
	fishing.start_charging()
	fishing._charge_time = 0.6 * fishing.rod().charge_time
	fishing._release_cast()
	for i in 90:
		await physics_frame
	(get_first_node_in_group(&"fishing_hud") as Control).visible = false # what Esc does (esc_closes)
	await physics_frame
	_check(not fishing.is_active(), "Esc cancels the cast")
	fishing.start_charging()
	fishing._release_cast()
	for i in 90:
		await physics_frame
	fishing.reel_in()
	_check(not fishing.is_active() and fishing.phase == FishingController.Phase.AIMING, "LMB before a bite reels the float back in")
	fishing.start_charging()
	await physics_frame
	player.set_combat_stance(true, false)
	await physics_frame
	_check(not fishing.is_active() and fishing.rod_in_hand() == null, "drawing the sword (combat stance) stops fishing; no fishing on guard")
	player.set_combat_stance(false, false)
	await _boat_checks(waters, lake, fishing, stand)
	fishing.debug_force_fish = null
	fishing.debug_quick_bite = false
	fishing.aim_point = Vector2.INF
	inv.swap(9, rod_at)
	inv.select(0)
	player.global_position = before_fishing
	player.snap_camera()
	player.reset_physics_interpolation()
	await physics_frame

	# Tall grass: meadows that slow him down; the sickle and the sword cut it, the shield doesn't;
	# cut grass grows back.
	var grass := main.get_node("TestMap/TallGrass") as TallGrass
	# the wild things (docs/seasons.md): each tree's own slim stump, several of a kind, the wind, who walks through plants
	for pair: Array in [["oak_large", "stump_oak"], ["birch", "stump_birch"], ["birch_pair", "stump_birches"], ["tree_tall", "stump_elm"], ["dead_tree", "stump_dead"]]:
		var wood := (load("res://game/world/props/%s.tscn" % pair[0]) as PackedScene).instantiate() as Harvestable
		_check(wood.leaves == StringName(pair[1]) and wood.cut_width > 4.0 and wood.cut_width < 20.0 and ResourceLoader.exists("res://game/world/props/%s.tscn" % pair[1]),
			"%s leaves a stump of its own, %d px across" % [pair[0], int(wood.cut_width)])
		wood.free()
	var oak_art := load("res://assets/art/environment/forest/oak_large.png") as Texture2D
	_check(Seasons.kinds_of(oak_art).size() == 2 and Seasons.kinds_of(oak_art)[1].get_size() == oak_art.get_size(), "two kinds of oak on the same canvas")
	_check(Seasons.kind_at(oak_art, Vector2(200, 80)) == Seasons.kind_at(oak_art, Vector2(200, 80)), "the same one always stands at a spot")
	var breeze := main.find_child("Breeze", true, false) as Breeze
	_check(breeze != null and breeze.blow >= 0.1, "the wind goes over the land")
	breeze.look()
	_check(breeze.near.all(func(one: Dictionary) -> bool: return one["node"] != player), "he bends plants himself, the breeze tells of the others (%d)" % breeze.near.size())
	_check(FieldWork.cart_picture("", 2, 0.0) != FieldWork.cart_picture("", 2, FieldWork.WHEEL_STEP * 1.5) and FieldWork.cart_picture("", 2) != FieldWork.cart_picture("", 2, 0.0),
		"the handcart's wheels turn, and it stands tipped when nobody holds it")
	_check(grass.clump_count() > 1000, "tall grass meadows across the forest (%d clumps)" % grass.clump_count())
	var meadow := grass.meadow_spot(3, player.global_position)
	_check(meadow != Vector2.INF, "a meadow big enough to walk in")
	var before_grass := player.global_position
	player.set_combat_stance(false, false)
	player.global_position = meadow
	player.snap_camera()
	await physics_frame
	_check(grass.is_grass(player.global_position) and is_equal_approx(grass.speed_scale_at(player.global_position), grass.slow_factor),
		"he stands in tall grass")
	Input.action_press(&"move_right")
	await create_timer(0.3).timeout
	var grass_speed := player.velocity.length()
	var grass_steps := player.sprite.speed_scale
	Input.action_release(&"move_right")
	_check(grass_speed > player.max_speed * grass.slow_factor * 0.85 and grass_speed < player.max_speed * grass.slow_factor * 1.1,
		"tall grass slows him (%.0f px/s of %.0f)" % [grass_speed, player.max_speed])
	_check(grass_steps < 0.7, "and his steps slow with him")
	await _shot("10c_tall_grass")
	await create_timer(0.3).timeout
	player.global_position = meadow
	player.stamina = player.max_stamina
	player.mana = player.max_mana
	inv.select(7)
	await process_frame
	var cut_before := grass.cut_count()
	_check(player.use_held_item(meadow + Vector2(40, 0)), "he swings the sickle")
	await create_timer(0.7).timeout
	var by_sickle := grass.cut_count() - cut_before
	_check(by_sickle >= 4, "the sickle cuts a wide swath (%d clumps)" % by_sickle)
	await _shot("10d_sickle")
	grass.regrow_all()
	_check(grass.cut_count() == 0, "cut grass can grow back")
	player.stamina = player.max_stamina
	player.mana = player.max_mana
	player.set_combat_stance(true, false)
	await process_frame
	_check(player.combat_input(&"light", meadow + Vector2(40, 0)), "a sword cut into the grass")
	await create_timer(0.9).timeout
	var by_sword := grass.cut_count()
	_check(by_sword > 0, "the sword mows the grass it sweeps through (%d clumps)" % by_sword)
	for d in grass.regrow_days - 1:
		grass._on_day_passed(d)
	_check(grass.cut_count() == by_sword, "cut grass stays cut for a while")
	grass._on_day_passed(grass.regrow_days)
	_check(grass.cut_count() == 0, "and grows back after %d days" % grass.regrow_days)
	await create_timer(0.5).timeout
	player.stamina = player.max_stamina
	player.mana = player.max_mana
	var bashed := false
	for i in 30: # (something wild may just have hit him, or the last cut isn't over)
		bashed = player.combat_input(&"heavy", meadow + Vector2(40, 0))
		if bashed:
			break
		await create_timer(0.1).timeout
	_check(bashed, "a shield bash into the grass (knocked out %s, flinching %.1f, guard broken %.1f, swimming %s, using %s, dashing %s, %s)" % [player._knocked_out, player._reacting, player._guard_broken, player.is_swimming(), player._using, player.is_dashing(), player.weapon_class()])
	await create_timer(0.9).timeout
	_check(grass.cut_count() == 0, "the shield doesn't cut grass")
	player.set_combat_stance(false, false)
	inv.select(0)
	player.global_position = before_grass
	player.facing = &"south"
	player.sprite.play(&"idle_south")
	player.snap_camera()
	await physics_frame

	# The fire torch: hotbar slot 7; in hand it burns (flame + light), brighter at night.
	_check(inv.get_stack(6) != null and inv.get_stack(6).item.id == &"torch", "the fire torch is in hotbar slot 7")
	inv.select(6)
	await process_frame
	await process_frame
	var torch_light := player.rig.held_light()
	_check(torch_light != null and torch_light.light().enabled, "a torch in hand burns and gives light")
	var torch_clock := root.get_node("GameClock")
	torch_clock.set_phase(&"day", 30.0) # past the light's fade-in
	await process_frame
	var day_glow := torch_light.light().energy
	torch_clock.set_phase(&"night", 20.0)
	await process_frame
	await process_frame
	_check(torch_light.light().energy > day_glow * 2.0, "the torch matters at night (%.2f vs %.2f by day)" % [torch_light.light().energy, day_glow])
	var hand_pos := player.rig.main_hand.global_position
	_check(torch_light.global_position.distance_to(hand_pos) < 16.0 and torch_light.global_position.y < hand_pos.y,
		"the flame sits on top of the torch, above the hand")
	player.sprite.play(&"idle_south")
	await process_frame
	var torch_dir := player.rig.main_hand.transform.basis_xform(Vector2.UP)
	_check(torch_dir.x < -0.3 and torch_dir.y < 0.0,
		"facing the camera, the torch leans up-left like the club, away from the face (%s)" % torch_dir)
	await _shot("11_torch")
	inv.select(0)
	await process_frame
	_check(player.rig.held_light() == null, "putting the torch away puts it out")
	torch_clock.set_phase(&"day")

	# Monsters, combat, drops, crafting and armour sets.
	var monster_kinds := {}
	var nearest := INF
	for node in get_nodes_in_group(&"monster"):
		var mon := node as Monster
		monster_kinds[mon.data.id] = int(monster_kinds.get(mon.data.id, 0)) + 1
		nearest = minf(nearest, mon.global_position.distance_to(player.respawn_point))
	_check(int(monster_kinds.get(&"goblin_grunt", 0)) >= 9 and int(monster_kinds.get(&"goblin_archer", 0)) >= 1 and not monster_kinds.has(&"slime") and not monster_kinds.has(&"wolf"),
		"goblins roam the forest in hordes, the old monsters are gone (%s)" % str(monster_kinds))
	await _goblin_checks()
	_check(nearest > 200.0, "none start near the camp (nearest %.0f px)" % nearest)
	var spawner := get_first_node_in_group(&"monster_spawner") as MonsterSpawner
	var slime_data := load("res://data/monsters/slime.tres") as MonsterData
	var wolf_data := load("res://data/monsters/wolf.tres") as MonsterData
	var root_data := load("res://data/monsters/rootling.tres") as MonsterData
	var club := load("res://data/items/wooden_club.tres") as ItemData
	var axe_item := load("res://data/items/axe.tres") as ItemData
	var torch_item := load("res://data/items/torch.tres") as ItemData
	_check(club.element == &"blunt" and axe_item.element == &"slash" and torch_item.element == &"fire"
		and club.use_animation == &"attack_strike" and torch_item.use_animation == &"attack_strike",
		"the club is blunt, the axe slashes, the torch burns; club and torch strike")
	_check(slime_data.max_health < wolf_data.max_health and wolf_data.max_health < root_data.max_health
		and root_data.damage <= 12.0 and slime_data.frames.has_animation(&"walk")
		and wolf_data.frames.has_animation(&"attack_east") and root_data.frames.has_animation(&"death_north"),
		"basic monsters: modest health and damage, with walk / attack / death animations")
	player.global_position = player.respawn_point
	player.facing = &"east"
	await physics_frame
	var rootling := spawner.spawn(root_data, player.global_position + Vector2(14, 0))
	var slime := spawner.spawn(slime_data, player.global_position + Vector2(14, 4))
	await process_frame
	var club_on_root := rootling.damage_from(club.base_damage, club.element)
	var axe_on_root := rootling.damage_from(axe_item.base_damage, axe_item.element)
	var club_on_slime := slime.damage_from(club.base_damage, club.element)
	var axe_on_slime := slime.damage_from(axe_item.base_damage, axe_item.element)
	_check(axe_on_root > club_on_root and club_on_slime > axe_on_slime,
		"the stronger weapon isn't always best: the axe hurts a rootling more than the club (%.1f vs %.1f), the club a slime (%.1f vs %.1f)"
		% [axe_on_root, club_on_root, club_on_slime, axe_on_slime])
	var hp0 := rootling.health
	_check(player.strike(axe_item) >= 1, "a swing hits the monsters in front of him")
	var dealt := hp0 - rootling.health
	var offense_mult := 1.0 + DamageCalc.OFFENSE_BONUS * player.equipment.total(&"offense")
	var armor_mult := DamageCalc.ARMOR_SCALE / (DamageCalc.ARMOR_SCALE + root_data.armor)
	var plain := axe_on_root * offense_mult * armor_mult
	_check(dealt >= plain - 0.01 and dealt <= plain * DamageCalc.CRIT_MULTIPLIER + 0.01,
		"damage = base x the monster's multiplier for the element, + Offense, - its armor, crits (%.2f)" % dealt)
	var behind := spawner.spawn(slime_data, player.global_position + Vector2(-16, 0))
	await process_frame
	var behind_hp := behind.health
	player.strike(club)
	_check(is_equal_approx(behind.health, behind_hp), "a swing doesn't hit what is behind him")
	for m: Monster in [rootling, slime, behind]:
		m.take_hit(999.0, player.global_position)
	await create_timer(0.3).timeout
	# A sure drop (every chance 100%) to check drops and pickups.
	var sure := slime_data.duplicate() as MonsterData
	sure.drop_chances = PackedFloat32Array([1.0, 1.0])
	var gel := load("res://data/items/slime_gel.tres") as ItemData
	var core := load("res://data/items/slime_core.tres") as ItemData
	for id: String in ["storm_sword", "storm_shield", "storm_helm", "storm_plate", "storm_greaves"]: # room in the bag for what follows
		player.inventory.take(load("res://data/items/%s.tres" % id) as ItemData, 1)
	var gel_before := player.inventory.count_of(gel)
	var core_before := player.inventory.count_of(core)
	var goo := spawner.spawn(sure, player.global_position + Vector2(8, 0))
	await process_frame
	goo.take_hit(999.0, player.global_position)
	_check(goo.state == Monster.State.DEAD and not goo.is_in_group(&"monster"), "a monster dies at 0 health")
	_check(get_nodes_in_group(&"pickup").size() >= 2, "it drops its loot on the ground")
	await create_timer(1.5).timeout
	_check(player.inventory.count_of(gel) > gel_before and player.inventory.count_of(core) >= core_before + 1,
		"walking near the drops picks them up (gel %d -> %d)" % [gel_before, player.inventory.count_of(gel)])
	await create_timer(1.0).timeout
	_check(not is_instance_valid(goo), "the body fades away")

	# Being hit: armour blocks part of it, then a moment of invulnerability.
	player.heal(999.0)
	await create_timer(1.0).timeout # past any invulnerability
	var taken := player.take_hit(10.0, player.global_position + Vector2(10, 0))
	_check(is_equal_approx(taken, 10.0 * (1.0 - player.resistance())) and player.resistance() > 0.0,
		"armour (Defense) blocks part of a hit (%.1f of 10)" % taken)
	_check(player.take_hit(10.0, player.global_position) == 0.0, "no second hit right away")
	await create_timer(1.0).timeout
	var hurt_by := [0.0]
	player.hurt.connect(func(amount: float) -> void: hurt_by[0] += amount)
	var wolf := spawner.spawn(wolf_data, player.global_position + Vector2(18, 0))
	await create_timer(3.0).timeout
	_check(hurt_by[0] > 0.0, "a wolf next to him attacks and bites (%.1f damage)" % hurt_by[0])
	if is_instance_valid(wolf):
		wolf.take_hit(999.0, player.global_position)
	player.global_position = player.respawn_point + Vector2(40, 0)
	player.take_damage(player.health)
	_check(player.is_knocked_out(), "at 0 health he is knocked out")
	await create_timer(player.knockout_time + 0.4).timeout
	_check(not player.is_knocked_out() and player.global_position.distance_to(player.respawn_point) < 1.0
		and is_equal_approx(player.health, player.max_health), "and wakes up at the camp, healed")

	# The workbench: E next to it opens crafting; crafting takes the materials.
	var bench := map.get_node("Entities/Workbench") as Node2D
	_check(bench != null and bench.is_in_group(&"map_icon"), "a workbench stands at the camp (on the map)")
	var craft_panel := main.get_node("HUD/CraftingPanel") as CraftingPanel
	player.global_position = bench.global_position + Vector2(0, 14)
	await physics_frame
	player.inventory.add(gel, 10)
	bench.call(&"interact", bench.global_position)
	_check(craft_panel.visible and paused, "E at the workbench opens crafting and pauses")
	_check(craft_panel.categories().slice(0, 7) == ["Knight", "Raven", "Storm", "Slimeguard", "Wolfpelt", "Rootwarden", "Fort"] and craft_panel.categories().size() == 18 and craft_panel._tab_recipes().size() == 9
		and not craft_panel.recipes.any(func(q: Recipe) -> bool: return q.enabled and q.result.kind == ItemData.Kind.ARMOR and q.category in ["Slimeguard", "Wolfpelt", "Rootwarden"]),
		"the weapons of six sets, the fort and the house; the old armour recipes are switched off for now (%s)" % str(craft_panel.categories()))
	for id: String in ["cabbage_seeds", "turnip_seeds", "frostbloom"]: # room in the bag
		var extra := load("res://data/items/%s.tres" % id) as ItemData
		for i in 40:
			if player.inventory.get_stack(i).item == extra:
				player.inventory.remove(i, 99)
	for r: Recipe in craft_panel.recipes:
		r.enabled = true # the crafting itself still works: test it with the recipes switched on
	_check(craft_panel.categories().slice(0, 7) == ["Knight", "Raven", "Storm", "Slimeguard", "Wolfpelt", "Rootwarden", "Fort"], "six sets to craft (%s)" % str(craft_panel.categories()))
	craft_panel.tab = 3
	craft_panel.selected = craft_panel._tab_recipes().find_custom(func(q: Recipe) -> bool: return q.result.id == &"gel_hood")
	var hood_recipe := craft_panel.selected_recipe()
	var gel_had := player.inventory.count_of(gel)
	_check(hood_recipe != null and hood_recipe.result.id == &"gel_hood" and craft_panel.craft_selected()
		and player.inventory.count_of(gel) == gel_had - 4 and player.inventory.count_of(hood_recipe.result) == 1,
		"crafting the Gel Hood takes 4 gel and gives the hood")
	craft_panel.tab = 4
	craft_panel.selected = 0
	var pelt := load("res://data/items/wolf_pelt.tres") as ItemData
	var pelts_had := player.inventory.take(pelt, 99999) # the start kit carries test materials for now
	_check(not craft_panel.craft_selected(), "can't craft without the materials")
	player.inventory.add(pelt, pelts_had)
	await _shot("12_crafting")
	craft_panel.tab = 6
	craft_panel.selected = 3
	var log_wall := craft_panel.selected_recipe().result
	player.inventory.take(log_wall, 9999)
	player.inventory.add(load("res://data/items/logs.tres") as ItemData, 4)
	_check(log_wall.structure == &"wall" and craft_panel.craft_selected() and player.inventory.count_of(log_wall) == 1,
		"four logs and some fiber make a wall")
	for r: Recipe in craft_panel.recipes:
		r.enabled = not (r.category in ["Slimeguard", "Wolfpelt", "Rootwarden"] and r.result.kind == ItemData.Kind.ARMOR)
	craft_panel.close()
	_check(not paused and craft_panel.is_in_group(&"esc_closes"), "it closes (Esc too) and the game goes on")

	await _storm_gear_checks()
	await _armoury_checks()

	# Armour sets: bonuses for pieces of one set worn together; the worn look changes.
	var equipment := player.equipment
	var mob0 := equipment.total(&"mobility")
	var prec0 := equipment.total(&"precision")
	var wolf_set := equipment.get_set(&"wolfpelt")
	for piece: ItemData in wolf_set.pieces:
		equipment.equip(piece)
	await process_frame
	_check(int(equipment.set_counts().get(&"wolfpelt", 0)) == 3, "all three Wolfpelt pieces worn")
	var piece_mob := 0
	for piece: ItemData in wolf_set.pieces:
		piece_mob += piece.mobility
	_check(equipment.total(&"mobility") == piece_mob + 4 and equipment.total(&"precision") >= prec0 + 5,
		"set bonuses add up (mobility %d -> %d)" % [mob0, equipment.total(&"mobility")])
	_check(rig_wears(CharacterRig.of(player), "knight_body", "knight_body", "knight_body"), "gear that has no pieces yet leaves him in his own clothes")
	var health_max0 := player.max_health
	for piece: ItemData in equipment.get_set(&"rootwarden").pieces:
		equipment.equip(piece)
	await process_frame
	_check(is_equal_approx(player.max_health, health_max0 + 30.0), "three Rootwarden pieces: +30 max health (%.0f)" % player.max_health)
	await _shot("13_rootwarden")

	await _harvesting_checks()
	await _sprint_dash_checks()
	await _combat_checks()
	await _critter_checks()
	await _survival_checks()
	await _pond_checks()
	await _river_checks()
	await _fort_checks()
	await _home_checks()
	await _conquest_checks()
	await _zoom_checks()
	await _animal_checks()
	await _mount_checks()
	await _wilds_checks()
	await _house_life_checks()
	await _conquest_town_checks()
	await _save_checks()

	if failures.is_empty():
		print("MOVEMENT SMOKE TEST: PASS")
		quit(0)
	else:
		for f in failures:
			printerr("FAIL: " + f)
		print("MOVEMENT SMOKE TEST: FAIL (%d)" % failures.size())
		quit(1)


## Hit areas that fit the drawn monsters, attacks that can't freeze, room between him and them, bites
## that only land in front, and clean deaths.
## The farm animals: the town's herds in their pens, the herdsman's care, and a coop of the player's own.
func _animal_checks() -> void:
	print("== animals")
	var farm := get_first_node_in_group(&"livestock") as Livestock
	var town := get_first_node_in_group(&"settlement") as Settlement
	var home := get_first_node_in_group(&"home") as Home
	HomeStarter.raise_town(home)
	farm.sync()
	_check(farm.kinds.size() == 5 and farm.kinds.values().all(func(d: AnimalData) -> bool: return farm.herd_of(d.id, true) != null and farm.herd_of(d.id, true).fenced and farm.herd_of(d.id, true).ground.size() > 20), "five herds of the town's, each in its fenced pen")
	var whole := true
	for d: AnimalData in farm.kinds.values():
		var ids: Array = d.eats.keys() + d.butcher.keys() + [d.live.id] + d.gives.map(func(g: Dictionary) -> StringName: return g["item"])
		for id: StringName in ids:
			whole = whole and Settlement.item(id) != null and Settlement.item(id).icon != null and Settlement._prices.has(String(id))
		for look in d.looks:
			whole = whole and ResourceLoader.exists("res://assets/art/animals/%s_%s.png" % [d.id, look])
	_check(whole, "all they eat and give is there, with a picture and a price")
	var hodge := town.man(&"hodge") as Herdsman
	var h := farm.herd_of(&"chicken", true)
	h.beasts = []
	for i in 4:
		h.beasts.append(farm._beast(h.data, 20.0, i))
	h.feed = h.feed_max()
	h.water = 3.0
	h.ready = {}
	h.part = {}
	h.breed = 0.0
	for i in 3:
		farm.day_of(h)
	_check(int(h.ready.get(&"egg", 0)) >= 6 and h.feed < h.feed_max() and h.breed > 0.0, "fed hens lay (%s)" % h.ready)
	farm.day_of(h)
	farm.day_of(h)
	_check(h.beasts.size() == 5 and not h.is_grown(h.beasts[4]), "and there is a chick")
	h.feed = 0.0
	h.water = 0.0
	h.ready = {}
	for i in 8:
		farm.day_of(h)
	var eggs := int(h.ready.get(&"egg", 0))
	farm.day_of(h)
	_check(h.beasts.size() == 5 and int(h.ready.get(&"egg", 0)) == eggs, "hungry ones give nothing, but none starves")
	h.ready = {&"egg": 5}
	var had: int = hodge.person.has(&"egg")
	town.store(&"barley", 20)
	farm.tend(h, hodge.person, town)
	_check(hodge.person.has(&"egg") == had + 5 and h.feed > 1.0 and h.water >= 2.5 and h.ready.is_empty(), "the herdsman feeds them and fetches the eggs")
	var flock := farm.herd_of(&"sheep", true)
	flock.beasts = [farm._beast(flock.data, 30.0), farm._beast(flock.data, 30.0)]
	flock.ready = {}
	_check(farm.shear(flock) == 6 and not farm.wool_waits(flock) and int(flock.ready.get(&"wool", 0)) == 6, "sheep are shorn once their wool is long")
	flock.beasts[0]["happy"] = 1.0
	for i in 12:
		flock.feed = 20.0
		flock.water = 3.0
		farm.day_of(flock)
	_check(farm.wool_waits(flock), "and it grows again")
	# his own
	var at := Vector2i(212, 118)
	(get_first_node_in_group(&"fort") as Fort).clear_ground(Rect2(at * 16, Vector2(9, 8) * 16.0))
	for y in 8:
		for x in 9:
			if x in [0, 8] or y in [0, 7]:
				home.put(&"pen_gate" if Vector2i(x, y) == Vector2i(4, 7) else &"fence", at + Vector2i(x, y))
	home.put(&"chicken_coop", at + Vector2i(1, 1))
	home.put(&"water_trough", at + Vector2i(5, 4))
	home.put(&"feed_trough", at + Vector2i(1, 5))
	await _frames(3)
	farm.sync()
	var mine: Livestock.Herd = farm.herds.get(Vector3i(at.x + 1, at.y + 1, Furnishing.Layer.THING))
	_check(mine != null and not mine.town and mine.fenced and mine.beasts.is_empty() and mine.area.size() == 42, "a coop and a fence make a pen of his own")
	var live := Settlement.item(&"live_hen")
	var inv := player.inventory
	var kept := inv.save_state()
	inv.add(live, 2)
	inv.add(Settlement.item(&"barley"), 5)
	player.global_position = Vector2(at * 16) + Vector2(72, 104)
	player.reset_physics_interpolation()
	await _frames(20)
	_check(home.use(mine.key) and farm._panel.visible, "F at the coop opens it")
	farm._panel._clicked(farm._panel.beast_rect(0).get_center(), false)
	farm._panel._clicked(farm._panel.beast_rect(1).get_center(), false)
	farm._panel._clicked(farm._panel.low_rect(0).get_center(), false)
	_check(mine.beasts.size() == 2 and inv.count_of(live) == 0 and mine.feed > 0.9, "two hens move in and are fed")
	await _frames(20)
	_check(mine.shown.size() == 2 and mine.shown.all(func(a: FarmAnimal) -> bool: return mine.area.has(Home.tile_at(a.position))), "and walk about in the pen")
	mine.water = 1.0
	farm.day_of(mine)
	mine.ready[&"egg"] = 2
	farm._panel._clicked(farm._panel.low_rect(2 + mine.ready.keys().find(&"egg")).get_center(), false)
	_check(inv.count_of(Settlement.item(&"egg")) >= 2, "he takes the eggs")
	farm._panel._clicked(farm._panel.beast_rect(0).get_center(), true)
	_check(mine.beasts.size() == 1 and inv.count_of(Settlement.item(&"fowl")) == 1, "one goes to the pot")
	farm._panel._clicked(farm._panel.beast_rect(3).get_center(), true)
	farm._panel.close()
	farm.touched(mine)
	_check(bool(home.pieces[Vector3i(at.x + 1, at.y + 5, Furnishing.Layer.THING)]["open"]) == (mine.feed > 0.05), "the trough shows what is in it")
	var saved := farm.save_state()
	mine.beasts.clear()
	farm.load_state(saved)
	mine = farm.herds.get(Vector3i(at.x + 1, at.y + 1, Furnishing.Layer.THING))
	_check(mine != null and mine.beasts.size() == 1 and farm.herds.size() == 6 and farm.herd_of(&"chicken", true).beasts.size() == 5, "the herds are saved")
	home.take_away(mine.key)
	farm.sync()
	_check(farm.herds.size() == 5, "without its house a herd is no more")
	var coat := Settlement.item(&"padded_gambeson")
	var was := player.equipment.equip(coat)
	_check(player.equipment.is_warm(), "a padded gambeson keeps the cold out")
	player.equipment.equip(was)
	inv.load_state(kept)
	home.clear()


## Cooking: the kitchen's pot, oven and spit, good meals, and the pot over the bonfire.
func _cooking_checks(home: Home, kitchen: KitchenPanel) -> void:
	var item := func(id: String) -> ItemData: return load("res://data/items/%s.tres" % id) as ItemData
	var inv := player.inventory
	var key := Vector3i(146, 92, Furnishing.Layer.THING)
	var lamp := home.pieces[key]["lamp"] as Lamp
	for need: Array in [["boar_meat", 2], ["wild_garlic", 1], ["barley", 4], ["mushrooms", 3]]:
		inv.add(item.call(need[0]), need[1])
	home.use(key)
	_check(kitchen.cooker.dishes(&"pot").size() == 11 and kitchen.cooker.dishes(&"oven").size() == 6 and kitchen.cooker.dishes(&"spit").size() == 3,
		"twenty dishes to cook here")
	kitchen._clicked(kitchen.tab_rect(3).get_center(), false)
	_check(kitchen.kind() == &"spit" and kitchen.recipes[kitchen.chosen].id == &"food_roast_boar" and kitchen.prepare()
		and inv.count_of(item.call("boar_meat")) == 0 and lamp.cooker.jobs.has(&"spit"), "a boar roast goes on the spit")
	kitchen._clicked(kitchen.tab_rect(1).get_center(), false)
	_check(kitchen.prepare() and lamp.cooker.jobs.size() == 2, "and a broth in the pot beside it")
	_check(not home.take_away(key), "the kitchen can't be taken down while it cooks")
	lamp.cooker.advance(21.0)
	_check(lamp.cooker.is_ready_to_eat(&"pot") and not lamp.cooker.is_ready_to_eat(&"spit"), "each in its own time")
	var kept := lamp.save_state()
	lamp.cooker.jobs.clear()
	lamp.load_state(kept)
	_check(lamp.cooker.jobs.size() == 2, "what cooks is saved")
	lamp.cooker.advance(40.0)
	kitchen._clicked(kitchen.result_rect().get_center(), false)
	kitchen._clicked(kitchen.tab_rect(3).get_center(), false)
	kitchen._clicked(kitchen.result_rect().get_center(), false)
	var roast := item.call("roast_boar") as ItemData
	_check(inv.count_of(item.call("mushroom_broth")) == 1 and inv.count_of(roast) == 1 and lamp.cooker.is_empty(), "a click takes each out")
	kitchen.close()
	await create_timer(0.1).timeout
	var strong := player.equipment.total(&"offense")
	player.health = player.max_health
	_check(player.eat(roast) and player.equipment.total(&"offense") == strong + 4 and player.meal_left > 500.0, "a good meal makes him stronger for a while")
	player.set_meal(item.call("hearty_stew"), 100.0)
	player._suffer(load("res://data/monsters/winterfang.tres") as MonsterData)
	_check(player.equipment.total(&"offense") == strong and not player.is_chilled(), "one meal at a time; stew keeps the cold out")
	player.set_meal(null, 0.0)
	# the pot over the bonfire
	var fire := get_first_node_in_group(&"campfire") as Campfire
	var fuel_panel := get_first_node_in_group(&"fire_panel") as FirePanel
	if not fire.is_lit():
		fire.add_fuel(load(FuelFire.LOGS) as ItemData, 2)
	player.global_position = fire.global_position + Vector2(-24, 4)
	player.reset_physics_interpolation()
	inv.add(item.call("cooking_pot"), 1)
	await physics_frame
	fire.open_panel()
	_check(fuel_panel.visible and not kitchen.visible, "without a pot the bonfire only opens its fuel")
	fuel_panel._clicked(fuel_panel.pot_rect().get_center(), false)
	_check(fire.pot and inv.count_of(item.call("cooking_pot")) == 0 and kitchen.visible and kitchen.recipes.size() == 8 and kitchen.tabs == [&"pot"],
		"the pot hangs over the bonfire: the basic dishes")
	inv.add(item.call("mushrooms"), 3)
	kitchen.show_tab(0)
	_check(kitchen.prepare() and not fire.take_pot(inv), "a broth cooks; the pot stays while something is in it")
	fire.cooker.advance(30.0)
	_check(kitchen.prepare() and inv.count_of(item.call("mushroom_broth")) == 2, "and is ladled out")
	kitchen._clicked(kitchen.fire_rect().get_center(), false)
	_check(fuel_panel.visible and not kitchen.visible, "the flame mark leads to the fuel")
	fuel_panel._clicked(fuel_panel.pot_rect().get_center(), true)
	_check(not fire.pot and inv.count_of(item.call("cooking_pot")) == 1, "a right click takes the pot down")
	fuel_panel.close()


## The Long Dusk: when it comes, its dark, its monsters, shrines and Warden. Comes in and leaves in winter.
func _long_dusk_checks(clock: Node, seasons: Seasons, weather: Weather, spawner: MonsterSpawner) -> void:
	var player := get_first_node_in_group(&"player") as Player
	clock.jump_to(&"spring")
	var y: int = clock.year()
	clock.load_state({"day": 42, "season": &"autumn", "day_in_season": 14, "day_seconds": clock.DAY_SECONDS})
	clock.advance(clock.DAY_SECONDS)
	_check(y > 1 and clock.season == &"winter" and clock.day == 43, "the first year has a winter")
	clock.load_state({"day": 98, "season": &"autumn", "day_in_season": 14, "day_seconds": clock.DAY_SECONDS})
	clock.advance(clock.DAY_SECONDS)
	_check(clock.season == &"long_dusk" and clock.year() == 2 and clock.phase() == &"dusk" and clock.segments.x == 0,
		"in the second The Long Dusk stands in its place, without a day")
	await process_frame
	await process_frame
	await physics_frame
	weather.set_weather(&"gloom", true)
	await process_frame
	_check(clock.darkness() > 0.6 and seasons.data.dread and weather._thick >= 1.0, "dark from its first hour, in thick violet fog (%.2f)" % clock.darkness())
	_check(weather._pick_next(weather.current).weight_in(&"long_dusk") > 0.0 and load("res://data/weather/snow.tres").weight_in(&"long_dusk") == 0.0, "with a sky of its own")
	spawner._take_season()
	_check(spawner.species.is_empty(), "no other monsters come with it")
	# light and dark
	var shrines := get_first_node_in_group(&"shrines") as Shrines
	shrines.refresh()
	_check(shrines.stones.size() == 8, "eight shrines stand in the forest")
	var stone := shrines.stones[0]
	for m in get_nodes_in_group(&"monster"):
		if (m as Node2D).global_position.distance_to(stone.global_position) < 500.0:
			m.queue_free()
	player.global_position = stone.global_position + Vector2(0, 14)
	player.reset_physics_interpolation()
	await physics_frame
	player.inventory.selected = 0
	await process_frame
	var beast := spawner.spawn(load("res://data/monsters/dusk_wolf.tres") as MonsterData, stone.global_position + Vector2(40, 30))
	beast.set_physics_process(false)
	_check(seasons.in_dread(player.global_position) and is_zero_approx(beast.defense().damage_taken), "out of the light the dark weighs on him")
	var shard := load("res://data/items/dusk_shard.tres") as ItemData
	player.inventory.take(shard, 99)
	_check(shrines.interact(Vector2.ZERO) and shrines.lit.is_empty(), "a shrine wants dusk shards")
	player.inventory.add(shard, 3)
	player.health = 20.0
	_check(shrines.interact(Vector2.ZERO) and shrines.lit.size() == 1 and player.inventory.count_of(shard) == 0 and stone.burning, "three kindle it")
	await create_timer(1.6).timeout
	_check(player.health > 60.0 and not seasons.in_dread(player.global_position) and beast.defense().damage_taken > 0.2,
		"it heals him, and in its light the corrupted are weaker")
	beast.queue_free()
	# blooms of the dark
	var bell := seasons.forage.places(&"nightbell")[0]
	var plant: Harvestable = null
	for t in seasons.forage._things:
		if is_instance_valid(t) and (t as Node2D).global_position == bell:
			plant = t as Harvestable
	var was := stone.global_position
	player.global_position = bell + Vector2(0, 20)
	stone.global_position = bell
	seasons.forage._open_and_shut()
	var shut := plant.tool == &"none"
	stone.global_position = was
	seasons.forage._open_and_shut()
	_check(shut and plant.tool == &"hand", "nightbells close near a light and open in the dark")
	# the Warden
	for i in [1, 2]:
		shrines.kindle(i)
	_check(shrines.warden == null, "three shrines: it sleeps")
	shrines.kindle(3)
	var warden := shrines.warden
	_check(warden is Goblin and warden.data.is_boss, "the fourth brings a goblin warchief")
	player.global_position = warden.global_position + Vector2(0, 60)
	var state := shrines.save_state()
	warden._apply_damage(9999.0)
	_check(shrines.warden_slain and state["lit"].size() == 4, "slain, it stays slain")
	await create_timer(0.3).timeout
	for m in get_nodes_in_group(&"pickup"):
		m.queue_free()
	player.set_meal(null, 0.0)
	seasons.jump_to(&"winter")
	await process_frame
	await process_frame
	_check(clock.season == &"winter" and shrines.stones.is_empty() and is_equal_approx(clock.dusk_darkness, 0.5), "gone, it takes its shrines and its dark along")
	player.health = player.max_health


## Land closed in by walls stays clear, and tufts of short grass can be cut.
func _walled_land_checks() -> void:
	var fort := get_first_node_in_group(&"fort") as Fort
	var grass := get_first_node_in_group(&"tall_grass") as TallGrass
	var harvesting := get_first_node_in_group(&"harvesting") as Harvesting
	var tuft := grass.tuft_spot(Vector2(40, 34) * 16.0)
	var player := get_first_node_in_group(&"player") as Player
	player.global_position = tuft + Vector2(-12, 0)
	var n := grass.mown_count()
	grass._on_swept(load("res://data/items/sickle.tres") as ItemData, player.global_position, Vector2.RIGHT, 24.0, 120.0, &"slash")
	_check(grass.mown_count() > n and grass.tuft_spot(tuft) != tuft, "the sickle cuts the small tufts of grass")
	var middle := Fort.cell_at(tuft)
	fort.batch(true)
	for y in range(-2, 3):
		for x in range(-2, 3):
			if maxi(absi(x), absi(y)) == 2 and not (x == 0 and y == 2):
				fort._set_piece(middle + Vector2i(x, y), &"wall", false)
	fort.batch(false)
	fort._rings_known = false
	_check(not Fort.enclosed(self, tuft), "with a gap in the wall the land is open")
	fort._set_piece(middle + Vector2i(0, 2), &"gate", true)
	fort._rings_known = false
	_check(Fort.enclosed(self, tuft) and not Fort.enclosed(self, tuft + Vector2(200, 0)), "a closed ring (a gate counts) encloses it")
	var key := Vector2i(tuft.round())
	harvesting.regrowth.trees[key] = {"prop": "birch", "flip": false, "stage": TreeRegrowth.Stage.STUMP, "day": -90}
	harvesting.regrowth.grow()
	grass._day += 9
	grass._on_day_passed()
	_check(int(harvesting.regrowth.trees[key]["stage"]) == TreeRegrowth.Stage.STUMP and grass.tuft_spot(tuft) != tuft, "what he cleared there doesn't grow back")
	for y in range(-2, 3):
		for x in range(-2, 3):
			if maxi(absi(x), absi(y)) == 2:
				fort.take_down(middle + Vector2i(x, y), -1, false)
	fort._rings_known = false
	grass._on_day_passed()
	_check(grass.tuft_spot(tuft) == tuft, "with the walls gone it does")
	harvesting.regrowth.trees.erase(key)


func _known_land(map: Minimap) -> float:
	var n := 0.0
	for page: Vector2i in map._explored:
		for v in map._explored[page]:
			n += v / 255.0
	return n


func _solid(at: Vector2) -> bool:
	var query := PhysicsPointQueryParameters2D.new()
	query.position = at
	query.collision_mask = WaterRules.SOLID
	return not root.world_2d.direct_space_state.intersect_point(query, 1).is_empty()


## The four seasons (docs/seasons.md). Comes in on winter's first day, leaves in summer.
func _season_checks() -> void:
	var clock := root.get_node("GameClock")
	var player := get_first_node_in_group(&"player") as Player
	var seasons := Seasons.of(self)
	var waters := get_first_node_in_group(&"fishing_waters") as FishingWaters
	var weather := get_first_node_in_group(&"weather") as Weather
	var farm := get_first_node_in_group(&"farm_land") as FarmLand
	var prints := get_first_node_in_group(&"footprints") as Footprints
	_check(seasons != null and seasons.get_parent().name == &"TestMap", "the seasons belong to the forest's map (a dungeon has none)")
	var year := 0
	for s: StringName in clock.SEASONS:
		year += int(clock.SEASON_DAYS[s])
	_check(year == 56 and is_equal_approx(year * clock.DAY_SECONDS / 3600.0, 18.0 + 2.0 / 3.0), "a year is 56 days: 18 h 40 min")
	await process_frame
	seasons.turned = 0.999
	await process_frame
	await process_frame
	await physics_frame
	await physics_frame
	_check(seasons.season == &"winter" and seasons.data.id == &"winter" and seasons.turned >= 1.0, "it is winter in the forest")
	var dressed := 0
	var trees := 0
	for n in _world_objects(player.get_parent()):
		var h := n as Harvestable
		if h and h.falls and h.sprite is Sprite2D:
			trees += 1
			if (h.sprite as Sprite2D).texture.resource_path.contains("seasons/winter"):
				dressed += 1
	_check(trees > 100 and dressed == trees, "every tree wears snow (%d of %d)" % [dressed, trees])
	var lake := waters.body_by_name("DUSKMERE LAKE")
	var pond := (lake + 1) % waters.body_count()
	var on_pond := waters.water_spot(pond)
	var on_lake := waters.water_spot(lake, WaterAreaData.Depth.DEEP)
	_check(seasons.frozen_at(on_pond) and not _solid(on_pond), "the ponds are frozen and carry him")
	_check(not seasons.frozen_at(on_lake) and _solid(on_lake), "the lake is open water still")
	var was_at := player.global_position
	player.global_position = on_pond
	player.velocity = Vector2.ZERO
	player.reset_physics_interpolation()
	Input.action_press(&"move_right")
	for i in 12: await physics_frame
	_check(player._on_ice and player.velocity.x > 5.0 and player.velocity.x < player.max_speed * 0.6, "on the ice he is slow to get going (%.0f)" % player.velocity.x)
	for i in 30: await physics_frame
	Input.action_release(&"move_right")
	var let_go := player.global_position.x
	for i in 18: await physics_frame
	_check(player.velocity.x > 20.0 and player.global_position.x - let_go > 10.0, "and slides on when he lets go (%.0f px)" % (player.global_position.x - let_go))
	player.velocity = Vector2.ZERO
	player.global_position = was_at
	for i in 3: await physics_frame
	_check(not player._on_ice, "firm ground is firm")
	player.global_position = on_pond
	_check((load("res://data/monsters/winterfang.tres") as MonsterData).sure_on_ice and not (load("res://data/monsters/wolf.tres") as MonsterData).sure_on_ice, "the winter kinds keep their feet, the others don't")
	var fishing := player.get_node(^"Fishing") as FishingController
	_check(fishing.check_cast(on_pond + Vector2(0, 30)) != "", "no fishing through the ice")
	_check(weather.types.size() == 9 and weather.current.weight_in(&"winter") > 0.0, "snow and blizzards are among the weather, and rain has given way")
	for i in 40:
		weather._begin(weather._pick_next(weather.current), 0.0)
		if weather.current.rain > 0.0:
			_check(false, "it rained in winter")
			break
	weather.set_weather(&"blizzard", true)
	await process_frame
	await process_frame
	_check(weather.snow >= 1.0 and weather._snow_storm.emitting and weather._sound_wind.volume_db > -20.0, "a blizzard drives the snow and howls")
	weather.set_weather(&"clear", true)
	_check(prints.snow() >= 1.0 and prints.look() > 0.8 and prints.print_color().b > prints.print_color().r, "footprints stand blue in the snow")
	# monsters
	var spawner := get_first_node_in_group(&"monster_spawner") as MonsterSpawner
	for pair: Array in [["frost_slime", "frozen_gel"], ["winterfang", "frost_fang"], ["autumn_rootling", "amber_bark"],
			["venomweaver", "toxic_silk"], ["mossback", "mossback_hide"], ["frostbound_goblin", "frostbound_leather"]]:
		var data := load("res://data/monsters/%s.tres" % pair[0]) as MonsterData
		var rng := RandomNumberGenerator.new()
		var got := data.roll_drops(rng).any(func(d: Array) -> bool: return (d[0] as ItemData).id == StringName(pair[1]))
		_check(got and data.frames.has_animation(&"walk") != data.frames.has_animation(&"walk_east") and data.lore != "",
			"%s always leaves its %s" % [data.display_name, pair[1]])
	# cold and venom
	player.global_position = was_at
	var full := player.health
	player._invulnerable = 0.0
	player._suffer(load("res://data/monsters/winterfang.tres") as MonsterData)
	_check(player.is_chilled() and player._ground_speed_scale() < 0.7, "a frost bite slows him")
	player._suffer(load("res://data/monsters/venomweaver.tres") as MonsterData)
	player._wear_off(1.1)
	player._wear_off(1.1)
	_check(player.is_poisoned() and player.health < full - 2.0, "venom works on (%.0f -> %.0f)" % [full, player.health])
	player._wear_off(20.0)
	player.heal(100.0)
	_check(not player.is_poisoned() and not player.is_chilled(), "and both wear off")
	# plants
	_check(seasons.forage.count() >= 160 and seasons.forage.places(&"frostbloom").size() >= 70, "winter plants lie about to gather (%d)" % seasons.forage.count())
	var bloom := seasons.forage.places(&"frostbloom")[0]
	player.global_position = bloom + Vector2(0, -10)
	player.facing = &"south"
	await physics_frame
	await physics_frame
	var harvesting := get_first_node_in_group(&"harvesting") as Harvesting
	var kept := harvesting.save_state()["broken"].size() as int
	_check(harvesting.interact(bloom) and harvesting.save_state()["broken"].size() == kept, "F picks one up")
	await create_timer(0.3).timeout
	var state := seasons.forage.save_state()
	_check(not bloom in seasons.forage.places(&"frostbloom") and (state["picked"] as PackedVector2Array).size() == 1, "and it is gone")
	seasons.forage._wave = Vector2i(-1, -1)
	seasons.forage.load_state(state)
	_check(seasons.forage.count() >= 159 and not bloom in seasons.forage.places(&"frostbloom"), "a loaded game has the same ones, without the one he took")
	# crops
	var bed := Vector2i(40, 30)
	for n in 20:
		if farm.till(bed):
			break
		bed.x += 1
	_check(farm.is_tilled(bed) and not farm.plant(bed, CropData.load_crop(&"cabbage")) and farm.plant(bed, CropData.load_crop(&"leek")),
		"in winter only leeks go into the ground")
	farm.untill(bed)
	# the testing buttons
	var buttons := main.get_node("HUD/SeasonButtons") as SeasonButtons
	var hour: float = clock.elapsed
	for i: int in [2, 3]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = true
		click.position = buttons.button_rect(i).get_center()
		buttons._gui_input(click)
		await process_frame
		_check(clock.season == [&"spring", &"summer", &"autumn", &"winter"][i] and seasons.season == clock.season and seasons.turned >= 1.0
			and clock.day_in_season == 1 and (clock.day - 1) % 14 == 0 and absf(clock.elapsed - hour) < 5.0 and seasons.frozen_at(on_pond) == (i == 3),
			"the button under the clock makes it %s at once" % clock.season)
	await _long_dusk_checks(clock, seasons, weather, spawner)
	player.global_position = on_pond
	# spring again: the ice breaks, the look changes over time
	player.global_position = on_pond
	clock.next_season()
	await process_frame
	_check(clock.season == &"spring" and seasons.season == &"spring" and seasons.turned < 0.2 and get_first_node_in_group(&"season_card") != null,
		"spring is announced, and the forest begins to turn")
	seasons.turned = 0.999
	await process_frame
	await physics_frame
	await physics_frame
	_check(not seasons.frozen_at(on_pond) and _solid(on_pond) and not waters.is_water(player.global_position), "the ice breaks up and he stands on the bank (%s %s %s %s)" % [on_pond, seasons.frozen_at(on_pond), _solid(on_pond), waters.is_water(player.global_position)])
	player.global_position = was_at
	for n in 20:
		if farm.till(bed):
			break
		bed.x += 1
	farm.plant(bed, CropData.load_crop(&"carrot"))
	for d in 3:
		farm.water(bed)
		clock.advance(clock.DAY_SECONDS)
	_check(farm.is_grown(bed), "crops grow faster in spring: a carrot in 3 watered days")
	farm.untill(bed)
	clock.next_season()
	await process_frame
	seasons.turned = 0.999
	await process_frame
	farm.till(bed)
	farm.plant(bed, CropData.load_crop(&"barley"))
	_check(farm.crop_at(bed) != null and clock.season == &"summer", "barley is a summer crop")
	var roach := load("res://data/fishing/fish/lantern_koi.tres") as FishData
	var table := FishTable.new()
	table.fish = [roach, load("res://data/fishing/fish/mud_carp.tres") as FishData]
	table.weights = PackedFloat32Array([1.0, 1.0])
	var winter := load("res://data/seasons/winter.tres") as SeasonData
	var koi := 0
	var rng2 := RandomNumberGenerator.new()
	for i in 60:
		if table.pick(rng2, null, PackedFloat32Array(), &"", -1, winter.fish) == roach:
			koi += 1
	_check(koi == 0, "lantern koi don't bite in winter")
	farm.untill(bed)
	weather.set_weather(&"clear", true)
	clock.set_phase(&"day", 60.0)
	await process_frame


func _monster_fight_checks(spawner: MonsterSpawner, start: Vector2) -> void:
	var cut := load("res://data/attacks/sword_heavy_1.tres") as AttackData
	var from := start + Vector2(0, -6)
	for id: String in ["slime", "wolf", "rootling"]:
		var data := load("res://data/monsters/%s.tres" % id) as MonsterData
		var m := spawner.spawn(data, start + Vector2(200, 0))
		await process_frame
		m.set_physics_process(false)
		m.facing = &"west"
		var edge := -data.hurt_box(&"west").position.x # how far its picture reaches toward him
		m.global_position = start + Vector2(cut.reach + edge - 2.0, 0)
		_check(AttackResolver.targets(self, cut, from, Vector2.RIGHT).has(m), "%s: a cut that touches its drawn edge hits" % id)
		_check(not AttackResolver.targets(self, cut, from, Vector2.LEFT).has(m), "%s: a cut the other way doesn't" % id)
		m.global_position.x += 6.0
		_check(not AttackResolver.targets(self, cut, from, Vector2.RIGHT).has(m), "%s: nor one that falls short of it" % id)
		# struck in the middle of its attack without being interrupted: it finishes the attack
		player.global_position = start
		player.heal(999.0)
		m.global_position = start + Vector2(data.attack_range - 2.0, 0)
		m.health = 9999.0
		m.set_physics_process(true)
		m._player = player
		m._start_attack()
		m.hitstop(0.09)
		await create_timer(1.6).timeout
		_check(m._attack_cd > 0.0 or m._hit_done, "%s: a hit in the middle of its attack doesn't freeze it" % id)
		_check(m.state != Monster.State.ATTACK or m._sprite.speed_scale > 0.0, "%s: its attack clip runs on" % id)
		# it keeps its distance
		player.global_position = start
		m.global_position = start + Vector2(3, 0)
		await create_timer(0.5).timeout
		_check(m.room_to_player() >= -1.5, "%s doesn't stand inside him (%.1f px of room)" % [id, m.room_to_player()])
		# its blow has a direction
		m.set_physics_process(false)
		m._aim = Vector2.LEFT
		player.global_position = m.global_position + Vector2(-16, 0)
		var front := m.can_reach_player()
		player.global_position = m.global_position + Vector2(16, 0)
		_check(front and not m.can_reach_player(), "%s hits in front of it, not behind" % id)
		player.global_position = start
		m._sprite.speed_scale = 0.0
		m.take_hit(99999.0, player.global_position)
		_check(m.state == Monster.State.DEAD and m._sprite.speed_scale == 1.0 and m._sprite.position == Vector2.ZERO,
			"%s: its death plays at full speed" % id)
	# a pack: every wolf's whole body keeps off him and off the others, and they still bite
	player.global_position = start
	player.set_combat_stance(false, false)
	player.heal(999.0)
	player._invulnerable = 0.0
	var pack: Array[Monster] = []
	for i in 3:
		pack.append(spawner.spawn(load("res://data/monsters/wolf.tres") as MonsterData, start + Vector2(-50 - i * 6, i * 8 - 8)))
	await create_timer(1.5).timeout
	var bitten := [0]
	var count_bite := func(_amount: float) -> void: bitten[0] += 1
	player.hurt.connect(count_bite)
	var inside := 0
	var stacked := 0
	for i in 180:
		await physics_frame
		player.health = player.max_health
		for a in pack:
			inside += 1 if a.room_to_player() < -3.0 else 0
			for b in pack:
				if a != b and absf(a.global_position.x - b.global_position.x) < 12.0 and absf(a.global_position.y - b.global_position.y) < 6.0:
					stacked += 1
	player.hurt.disconnect(count_bite)
	_check(inside < 25, "a wolf pack doesn't cover him (%d of 540 samples)" % inside)
	_check(stacked < 50, "nor do the wolves stand in one another (%d of 1080)" % stacked)
	_check(bitten[0] >= 1, "and they still bite (%d)" % bitten[0])
	for a in pack:
		a.take_hit(99999.0, player.global_position)
	player.heal(999.0)
	player.set_combat_stance(true, false)
	player.global_position = start
	player.reset_physics_interpolation()
	await create_timer(1.0).timeout


## Three clicks and the chains of old for the checks of the finishers; the four blows of the game itself: tests/combos_test.gd.
func _old_clicks(on: bool) -> void:
	var wc := player.weapon_class()
	if on and not wc.blows.is_empty():
		_blows = wc.blows
		wc.blows = {}
		wc.combo_length = 3
	elif not on:
		wc.blows = _blows
		wc.combo_length = 4


var _blows: Dictionary = {}


## The menu's pages: turning them, the key list, the combo list, the book of monsters, quests.
func _menu_checks(menu: SettingsMenu) -> void:
	var names: Array = menu.pages.map(func(p: MenuPage) -> String: return p.title())
	_check(names == ["Audio", "Display", "Controls", "Keys", "Skills", "Book of Monsters", "Book of Items", "The Town", "Folk", "Quests", "Crown & Conquest", "Play Together", "Save Data"], "the menu's pages (%s)" % str(names))
	_check(not (main.get_node("HUD/BottomRight") as Control).visible, "the rest of the HUD steps aside for it")
	var turn := InputEventAction.new()
	turn.action = &"potion_mana"
	turn.pressed = true
	var charges := player.potion_charges(1)
	Input.parse_input_event(turn)
	await process_frame
	await process_frame
	_check(menu.current_page() is DisplayPage and menu.current_page().visible and player.potion_charges(1) == charges,
		"E turns the page (and drinks nothing)")
	_check(MenuPage.keys_of(&"attack")[0] == "LMB" and "SPACE" in MenuPage.keys_of(&"dash"), "keys are read from the input map")
	menu.show_page(2)
	for line: Variant in ControlsPage.LIST:
		if line is Array:
			for action: StringName in line[0]:
				_check(InputMap.has_action(action) or action == &"", "the key list names a real action (%s)" % action)
	for i in ControlsPage.LIST.size() + 3:
		menu.current_page().act(&"down")
	_check(menu.current_page().hint() != "", "the key list scrolls to its end")
	await _shot("08b_controls")
	menu.show_page(4)
	var moves := (menu.current_page() as ComboPage).moves()
	var skills := moves.filter(func(m: Array) -> bool: return m[2])
	_check(moves.size() == 12 and skills.map(func(m: Array) -> String: return m[0]) == ["HHH", "HHL", "HLL", "execution", "charge", "step", "bulwark", "rally"]
		and skills.all(func(m: Array) -> bool: return m[1] != null), "the skills page: four attacks and the eight skills, by their keys")
	_check((moves[0][1] as AttackData).description != "" and (skills[0][1] as AttackData).description != "", "each with a description")
	await _shot("08c_combos")
	menu.show_page(5)
	var book := get_first_node_in_group(&"bestiary") as Bestiary
	_check(book.kinds.size() == 80 and book.pages()[0].id == &"goblin_grunt" and book.pages().size() >= 6, "the goblins stand first in the book (%d pages)" % book.pages().size())
	for data in book.kinds:
		if data.id == &"spider_egg":
			continue
		_check(data.lore != "" and data.advice != "" and data.habitat != "", "%s has its page written" % data.id)
	_check(MonsterPage.pips(2.5) == 3 and MonsterPage.pips(1.2) == 2 and MonsterPage.pips(1.0) == 1 and MonsterPage.pips(0.6) == 0,
		"weakness pips: 3 weak, 1 normal, 0 resists")
	var beasts := menu.current_page() as MonsterPage
	var counted := 0
	for g in range(MonsterPage.KINDS.size()):
		beasts.show_kind(g)
		if g > 1 and g < 9:
			counted += beasts.shown.size()
		_check(not beasts.shown.is_empty() or g == 9, "%s: %d kinds" % [beasts.kind_name(), beasts.shown.size()])
	_check(counted == book.pages().size(), "every kind has its people (%d of %d)" % [counted, book.pages().size()])
	beasts.show_kind(1)
	_check(beasts.shown.size() == 16 and beasts.shown.all(func(d: MonsterData) -> bool: return d.lore.length() > 200), "the sixteen leaders and giants have long stories")
	beasts.act(&"accept")
	_check(beasts.fighting, "the page turns over")
	beasts.act(&"accept")
	beasts.show_kind(0)
	await _shot("08d_monsters")
	menu.show_page(6)
	var things := get_first_node_in_group(&"item_book") as ItemBook
	var page := menu.current_page() as ItemPage
	_check(things.items.size() > 120 and things.is_known(&"axe") and not things.is_known(&"dusk_heart"), "the Book of Items: %d things, %d known" % [things.items.size(), things.known_count()])
	_check(things.items.all(func(it: ItemData) -> bool: return it.icon != null and it.description != "" and not things.sources(it.id).is_empty()), "each with a picture, a line and where it comes from")
	_check(things.sources(&"wolf_pelt").any(func(q: Array) -> bool: return q[1] == &"goblin_grunt") and things.sources(&"logs")[0][0] == "Trees" and things.recipe_for(&"torch") != null
		and things.uses(&"sticks").size() > 5, "goblins leave the pelts they hunted, trees logs; a torch has its recipe and sticks their uses")
	_check(not things.items.any(func(it: ItemData) -> bool: return it.id == &"gel_hood") or things.is_known(&"gel_hood"), "what can't be had isn't listed")
	for g in ItemPage.TABS.size():
		page.show_group(g)
		_check(not page.shown.is_empty(), "%s: %d" % [page.group_name(), page.shown.size()])
	page.show_group(0)
	page.act(&"down")
	page.act(&"right")
	_check(page.selected == ItemPage.COLUMNS + 1, "W A S D walk through the shelves")
	things._known.erase(&"axe")
	things.learn(load("res://data/items/axe.tres") as ItemData)
	_check(things.is_known(&"axe") and &"axe" in things.save_state(), "what he picks up is written down and saved")
	await _shot("08d_items")
	menu.show_page(7)
	await _shot("08e_quests")
	menu.show_page(0)
	await process_frame


## Saving and loading: a slot is written, the world restarts and everything is as it was.
func _save_checks() -> void:
	SaveGame.file_name = "user://smoke_save_%d.dat"
	for i in SaveGame.SLOTS:
		DirAccess.remove_absolute(SaveGame.path(i + 1))
	var saves := get_first_node_in_group(&"save_game") as SaveGame
	var book := get_first_node_in_group(&"bestiary") as Bestiary
	_check(book.is_known(&"slime") and book.is_known(&"wolf") and book.slain(&"rootling") > 0, "the monsters he fought are in the book")
	_check(SaveGame.summary(1).is_empty() and not saves.load_slot(1), "an empty slot can't be loaded")
	var clock := root.get_node("GameClock")
	clock.day = 7
	clock.set_phase(&"dusk", 30.0)
	var harvest := get_first_node_in_group(&"harvesting") as Harvesting
	var broken := harvest._broken.size()
	_check(broken > 0, "what he broke is remembered (%d)" % broken)
	var farm := get_first_node_in_group(&"farm_land") as FarmLand
	var plots := farm.plots.size()
	var fire := get_first_node_in_group(&"campfire") as Campfire
	fire.fuel.clear()
	fire.add_fuel(load("res://data/items/logs.tres") as ItemData, 2)
	player.global_position = player.respawn_point + Vector2(0, 14)
	player.health = 61.0
	var gel := load("res://data/items/slime_gel.tres") as ItemData
	var gels := player.inventory.count_of(gel)
	var sword := player.equipment.get_item(ItemData.Slot.PRIMARY)
	var spot := player.global_position
	var explored: float = 0.0
	var map := get_first_node_in_group(&"minimap") as Minimap
	explored = _known_land(map)
	var slain := book.slain(&"rootling")
	_check(saves.save(2) and int(SaveGame.summary(2)["day"]) == 7 and SaveGame.summary(1).is_empty(), "the game is saved in slot 2 (day 7)")
	# change things, then load
	player.inventory.take(gel, 99999)
	player.equipment.unequip(ItemData.Slot.PRIMARY)
	clock.day = 9
	current_scene = main
	_check(saves.load_slot(2), "loading it")
	await create_timer(3.0).timeout
	main = current_scene
	player = get_first_node_in_group(&"player") as Player
	_check(player != null and player.global_position.distance_to(spot) < 2.0 and absf(player.health - 61.0) < 2.0,
		"he is back where he saved, with the same health (%s, %.0f)" % [player.global_position - spot, player.health])
	_check(player.inventory.count_of(gel) == gels and player.equipment.get_item(ItemData.Slot.PRIMARY) == sword, "with his bag and his sword")
	_check(clock.day == 7 and clock.phase() == &"dusk", "on the same evening")
	_check((get_first_node_in_group(&"farm_land") as FarmLand).plots.size() == plots, "the farm is as it was (%d plots)" % plots)
	fire = get_first_node_in_group(&"campfire") as Campfire
	_check(fire.fuel.size() == 2 and fire.fuel[0].id == &"logs", "two logs in the fire")
	harvest = get_first_node_in_group(&"harvesting") as Harvesting
	var back := 0
	for at in harvest._broken:
		for thing in _world_objects(player.get_parent()):
			if thing is Harvestable and not String(thing.scene_file_path).contains("stump") \
					and (thing as Harvestable).global_position.distance_to(at) < 0.6:
				back += 1
	_check(harvest._broken.size() == broken and back == 0, "what was broken stays broken (%d, %d back)" % [broken, back])
	_check((get_first_node_in_group(&"bestiary") as Bestiary).slain(&"rootling") == slain, "the book of monsters is kept")
	var seen: float = 0.0
	seen = _known_land(get_first_node_in_group(&"minimap") as Minimap)
	_check(absf(seen - explored) < 60.0, "and so is the explored map (%.0f of %.0f tiles)" % [seen, explored])
	for i in SaveGame.SLOTS:
		DirAccess.remove_absolute(SaveGame.path(i + 1))


## Harvesting: the axe fells a tree (it topples, leaves a stump, drops logs and the minimap loses
## its crown), the stump chops apart, the pickaxe breaks a rock the axe only clinks off, any swing
## breaks a twig shrub, E picks mushrooms, camp pieces can't be taken apart.
func _harvesting_checks() -> void:
	var harvesting := main.get_node_or_null("TestMap/Harvesting") as Harvesting
	_check(harvesting != null, "the map has a Harvesting node")
	if harvesting == null:
		return
	var entities := main.get_node("TestMap/Entities")
	var spot := Vector2i(40, 30)
	for n in _world_objects(entities):
		if n is Node2D and n != player and Vector2(((n as Node2D).global_position / 16.0).floor()).distance_to(Vector2(spot)) < 9.0:
			n.free()
	for m in get_nodes_in_group(&"monster"):
		m.queue_free()
	var base := Vector2(spot.x * 16 + 8, spot.y * 16 + 13)
	var tree := (load("res://game/world/props/oak_large.tscn") as PackedScene).instantiate() as Harvestable
	tree.position = base
	entities.add_child(tree)
	player.global_position = base + Vector2(0, 16)
	player.velocity = Vector2.ZERO
	player.health = player.max_health
	player.inventory.selected = 0 # the axe
	_check(player.inventory.selected_item().id == &"axe", "the axe is selected")
	var logs := load("res://data/items/logs.tres") as ItemData
	var logs0 := player.inventory.count_of(logs)
	var sticks0 := player.inventory.count_of(load("res://data/items/sticks.tres") as ItemData)
	player.facing = &"north"
	await physics_frame
	await physics_frame
	_check(harvesting.target_at(player.front_point(), &"axe") == tree, "the tree in front is the target")
	var swings := 0
	var hits0 := tree.hits
	while is_instance_valid(tree) and not tree.is_breaking() and swings < 12:
		player.stamina = player.max_stamina
		player.mana = player.max_mana
		if player.use_held_item(base + Vector2(0, -10)):
			swings += 1
		await create_timer(0.1).timeout
		while player.is_using():
			await process_frame
	_check(swings == hits0, "the oak falls after %d axe swings (took %d)" % [hits0, swings])
	await create_timer(0.5).timeout
	_check(is_instance_valid(tree) and absf(tree.sprite.rotation) > 1.0, "the tree topples over")
	await _shot("14_tree_falling")
	await create_timer(1.5).timeout
	_check(not is_instance_valid(tree), "the felled tree is gone")
	var stump: Harvestable = null
	for n in entities.get_children():
		if n is Harvestable and (n as Node2D).position.distance_to(base) < 1.0:
			stump = n
	_check(stump != null and stump.scene_file_path.ends_with("stump_oak.tscn"), "it leaves a stump")
	var drops := get_nodes_in_group(&"pickup")
	# one may already have floated to him (the first lies near the stump, inside the pickup magnet)
	var sticks := load("res://data/items/sticks.tres") as ItemData
	var gained := player.inventory.count_of(logs) - logs0 + player.inventory.count_of(sticks) - sticks0
	_check(drops.size() + gained >= 6, "logs and sticks drop (%d on the ground, %d already picked up)" % [drops.size(), gained])
	for d in drops:
		(d as Node2D).global_position = player.global_position + Vector2(2, 0)
	await create_timer(1.0).timeout
	_check(player.inventory.count_of(logs) >= logs0 + 5, "the logs go into the bag (%d -> %d)" % [logs0, player.inventory.count_of(logs)])
	var minimap := main.get_node("HUD").find_child("Minimap", true, false)
	_check(minimap != null, "the minimap is there to redraw the felled tree")
	if stump:
		var at := player.front_point()
		var broke := false
		for i in 4:
			broke = harvesting.hit_at(at, &"axe") or broke
			if broke:
				break
		_check(broke, "the stump chops apart")
	await create_timer(0.3).timeout

	var rock := (load("res://game/world/props/rock_small.tscn") as PackedScene).instantiate() as Harvestable
	rock.position = base
	entities.add_child(rock)
	await physics_frame
	await physics_frame
	var rock_hits := rock.hits
	_check(not harvesting.hit_at(player.front_point(), &"axe") and rock.hits == rock_hits, "the axe clinks off a rock")
	# From the north he can stand inside the rock's tile (its footprint is low): the swing still lands.
	var south_pos := player.global_position
	player.global_position = base + Vector2(0, -9)
	player.facing = &"south"
	await physics_frame
	_check(harvesting.target_at(player.front_point(), &"pickaxe") == rock, "a rock is hit from the north side too")
	player.global_position = south_pos
	player.facing = &"north"
	await physics_frame
	var pickups0 := get_nodes_in_group(&"pickup").size()
	var rock_broke := false
	for i in rock_hits:
		rock_broke = harvesting.hit_at(player.front_point(), &"pickaxe")
	_check(rock_broke, "the pickaxe breaks the rock in %d hits" % rock_hits)
	await process_frame
	var stones := 0
	for d in get_nodes_in_group(&"pickup"):
		if (d.get(&"item") as ItemData).id == &"stones":
			stones += 1
	_check(stones >= 2 and get_nodes_in_group(&"pickup").size() > pickups0, "stones drop (%d)" % stones)
	await create_timer(0.3).timeout

	# Footprints follow the art: walking from the side into a big stump or boulder he stops at its
	# roots / rock (the old footprints were thin strips at the base, so he walked into the picture).
	for solid_name: String in ["stump_large", "boulder_large"]:
		var solid := (load("res://game/world/props/%s.tscn" % solid_name) as PackedScene).instantiate() as Node2D
		solid.position = base
		entities.add_child(solid)
		var start := player.global_position
		player.global_position = base + Vector2(-56, -8)
		player.reset_physics_interpolation()
		await physics_frame
		Input.action_press(&"move_right")
		await create_timer(0.9).timeout
		Input.action_release(&"move_right")
		await physics_frame
		_check(player.global_position.x < base.x - 16.0,
			"he can't walk into the %s from the side (stops %.0f px from its middle)" % [solid_name, base.x - player.global_position.x])
		solid.free()
		player.global_position = start
		player.facing = &"north"
		player.reset_physics_interpolation()
		await physics_frame

	var shrub := (load("res://game/world/props/twig_shrub.tscn") as PackedScene).instantiate() as Harvestable
	shrub.position = base
	entities.add_child(shrub)
	await physics_frame
	await physics_frame
	_check(not harvesting.interact(player.front_point()), "E doesn't pull up a twig shrub")
	_check(harvesting.hit_at(player.front_point(), &"hoe"), "any tool swing breaks a twig shrub")
	await create_timer(0.3).timeout

	var shroom := (load("res://game/world/props/mushrooms.tscn") as PackedScene).instantiate() as Harvestable
	shroom.position = base
	entities.add_child(shroom)
	await physics_frame
	await physics_frame
	_check(harvesting.interact(player.front_point()), "E picks the mushrooms")
	await create_timer(0.3).timeout

	var seat := (load("res://game/world/props/log_seat.tscn") as PackedScene).instantiate() as Harvestable
	_check(seat != null and not seat.can_harvest_with(&"axe"), "camp pieces can't be chopped")
	if seat:
		seat.free()
	await _shot("15_harvested")


## Sprint (Shift): faster, the PixelLab run cycle, stamina drains, winded when it runs out.
## Dash (Space): a quick burst with its own clip, afterimages, a stamina cost, hits go through it.
func _sprint_dash_checks() -> void:
	_release_all()
	# The starter outfit has sprint and dash drawn (the armour sets don't: he sprints with a faster walk).
	for id: String in ["peasant_hood", "linen_tunic", "patched_trousers"]:
		player.equipment.equip(load("res://data/items/%s.tres" % id) as ItemData)
	await process_frame
	var start := Vector2(40 * 16 + 8, 34 * 16 + 13)
	player.global_position = start
	player.velocity = Vector2.ZERO
	player.stamina = player.max_stamina
	player.mana = player.max_mana
	await physics_frame
	await _hold([&"move_right"], 0.5)
	var walked := player.global_position.x - start.x
	await create_timer(0.3).timeout
	player.global_position = start
	player.stamina = player.max_stamina
	player.mana = player.max_mana
	await physics_frame
	Input.action_press(&"sprint")
	Input.action_press(&"move_right")
	await create_timer(0.25).timeout
	_check(player.is_sprinting() and player.sprite.animation == &"sprint_east",
		"Shift sprints with the run cycle (%s)" % player.sprite.animation)
	_check((player.get_node("HeadLayer") as AnimatedSprite2D).animation == &"sprint_east",
		"the hood is drawn running too")
	await create_timer(0.25).timeout
	Input.action_release(&"move_right")
	Input.action_release(&"sprint")
	var sprinted := player.global_position.x - start.x
	_check(sprinted > walked * 1.35, "sprinting covers more ground (%.0f vs %.0f px)" % [sprinted, walked])
	_check(player.stamina < player.max_stamina - 3.0, "sprinting drains stamina (%.0f)" % player.stamina)
	await _shot("16_sprint")
	await create_timer(0.3).timeout
	player.stamina = 1.0
	Input.action_press(&"sprint")
	Input.action_press(&"move_right")
	await create_timer(0.3).timeout
	_check(not player.is_sprinting(), "out of stamina he can't sprint")
	Input.action_release(&"move_right")
	Input.action_release(&"sprint")
	await create_timer(0.2).timeout

	player.global_position = start
	player.velocity = Vector2.ZERO
	player.stamina = player.max_stamina
	player.mana = player.max_mana
	await physics_frame
	_check(player.dash(Vector2.RIGHT), "Space dashes")
	_check(player.sprite.animation == &"dash_east", "with the dash clip (%s)" % player.sprite.animation)
	_check(player.stamina == player.max_stamina, "a dash takes no stamina")
	var hp := player.health
	_check(player.take_hit(10.0, player.global_position + Vector2(10, 0)) == 0.0 and player.health == hp,
		"hits go through him mid-dash")
	await create_timer(0.1).timeout
	var ghosts := 0
	for n in player.get_parent().get_children():
		if String(n.name).begins_with("Afterimage"):
			ghosts += 1
	_check(ghosts >= 2, "afterimages trail behind (%d)" % ghosts)
	await _shot("17_dash")
	await create_timer(0.3).timeout
	var dashed := player.global_position.x - start.x
	_check(dashed > 45.0 and not player.is_dashing(), "the dash carries him forward (%.0f px)" % dashed)
	await create_timer(0.5).timeout
	player.stamina = player.max_stamina
	player.mana = player.max_mana
	_check(is_equal_approx(player.dash_cooldown, 4.0) and player.dash_cooldown_left() > 2.0
		and not player.dash(Vector2.LEFT), "the dash then cools down for 4 s (%.1f s left)" % player.dash_cooldown_left())
	player._dash_cooldown_left = 0.0


## Combat framework (docs/combat.md): the damage order, armor reduction vs penetration, poise breaks,
## crowd-control diminishing returns, status effects, combos (all 8 finisher sequences reserved), the
## block, R stance, no sprint on guard, projectiles and zones. Then Q / E potions.
func _combat_checks() -> void:
	_release_all()
	_check(_has_mouse(&"attack", MOUSE_BUTTON_LEFT) and _has_mouse(&"attack_heavy", MOUSE_BUTTON_RIGHT)
		and _has_key(&"block", KEY_SHIFT) and _has_key(&"stance", KEY_R) and _has_key(&"dash", KEY_SPACE)
		and _has_key(&"interact", KEY_F) and _has_key(&"potion_health", KEY_Q) and _has_key(&"potion_mana", KEY_E)
		and InputMap.has_action(&"skill_1") and InputMap.has_action(&"skill_8") and not InputMap.has_action(&"skill_9"),
		"LMB sword, RMB shield, Shift block, R stance, Space dash; his skills have keys of their own (KeyMap)")
	var wheel := main.find_child("SkillWheel", true, false) as SkillWheel
	_check(wheel != null and wheel.buttons() == 3 and wheel.key_label(-1) == "LMB" and wheel.key_label(0) == "SPC"
		and wheel.key_label(1) == "RMB" and wheel.key_label(2) == "SHIFT", "the combat wheel shows LMB, SPC, RMB and SHIFT")
	var hud_rect := wheel.get_global_rect() if wheel else Rect2()
	_check(hud_rect.end.x <= 640.0 and hud_rect.end.y <= 360.0 and hud_rect.position.x > 500.0,
		"the wheel sits in the lower right (%s)" % hud_rect)

	# --- the damage calculation, step by step
	_old_clicks(true)
	player.weapon_class().finish_by_clicks = true # (these checks reach the finishers click by click; in the game they are skills on the keys)
	var sword := load("res://data/items/knight_sword.tres") as ItemData
	var shield := load("res://data/items/knight_shield.tres") as ItemData
	var test_weapon := ItemData.new()
	test_weapon.base_damage = 10.0
	test_weapon.element = &"slash"
	var atk := AttackData.new()
	atk.poise_damage = 20.0
	var d := DamageCalc.Defense.new()
	d.multipliers = {&"slash": 2.0}
	d.armor = 20.0
	var h := DamageCalc.resolve(atk, test_weapon, d)
	_check(is_equal_approx(h.health_damage, 10.0), "damage: 10 base x2 slash weakness x armor 20/(20+20) = 10 (%.2f)" % h.health_damage)
	d.armor_reduction = 10.0
	var reduced := DamageCalc.resolve(atk, test_weapon, d).health_damage
	d.armor_reduction = 0.0
	atk.armor_penetration = 0.5
	var pierced := DamageCalc.resolve(atk, test_weapon, d).health_damage
	atk.armor_penetration = 0.0
	_check(is_equal_approx(reduced, 40.0 / 3.0) and is_equal_approx(pierced, 40.0 / 3.0)
		and is_equal_approx(DamageCalc.resolve(atk, test_weapon, d).health_damage, 10.0),
		"armor reduction (a status, lasting) and penetration (this hit only) both cut armor (%.2f, %.2f)" % [reduced, pierced])
	d.armor = 1000.0
	d.damage_taken = -0.9
	_check(is_equal_approx(DamageCalc.resolve(atk, test_weapon, d).health_damage, 5.0),
		"stacked defences never stop more than 75%%: no invulnerability (%.2f)" % DamageCalc.resolve(atk, test_weapon, d).health_damage)
	var tiny := ItemData.new()
	tiny.base_damage = 0.1
	_check(DamageCalc.resolve(atk, tiny, d).health_damage >= 1.0, "every hit deals at least 1")
	d.armor = 0.0
	d.damage_taken = 0.0
	_check(is_equal_approx(DamageCalc.resolve(atk, test_weapon, d, 10).health_damage, 30.0),
		"Offense adds 5%% a point before the target's defences")
	d.multipliers = {&"fire": 0.5}
	atk.damage_split = {&"slash": 0.5, &"fire": 0.5}
	d.armor = 20.0
	_check(is_equal_approx(DamageCalc.resolve(atk, test_weapon, d).health_damage, 2.5 + 2.5),
		"split damage: armor only on the physical part, the element's multiplier on its part")
	atk.damage_split = {}
	d.poise_resistance = 0.5
	_check(is_equal_approx(DamageCalc.resolve(atk, test_weapon, d).poise_damage, 10.0), "poise resistance halves poise damage")
	d.poise_broken = true
	_check(DamageCalc.resolve(atk, test_weapon, d).poise_damage == 0.0, "no poise damage while already broken")

	# --- crowd control diminishing returns
	var cc := CrowdControlRules.Tracker.new(load("res://data/combat/crowd_control.tres"))
	var stuns := [cc.apply(&"stun", 2.0, 0.0), cc.apply(&"stun", 2.0, 1.0), cc.apply(&"stun", 2.0, 2.0), cc.apply(&"stun", 2.0, 3.0)]
	_check(is_equal_approx(stuns[0], 2.0) and is_equal_approx(stuns[1], 1.2) and is_equal_approx(stuns[2], 0.6) and stuns[3] == 0.0,
		"stuns in a row: 100%%, 60%%, 30%%, then immune (%s)" % str(stuns))
	_check(cc.apply(&"stun", 2.0, 5.0) == 0.0 and is_equal_approx(cc.apply(&"stun", 2.0, 20.0), 2.0),
		"immune for a while, full strength again after the recovery window")
	_check(is_equal_approx(cc.apply(&"root", 2.0, 0.0), 2.0) and is_equal_approx(cc.apply(&"stagger", 1.0, 0.0), 1.0),
		"each category keeps its own count")

	# --- live: a rootling, poise, stagger rules, statuses
	var start := Vector2(40 * 16 + 8, 34 * 16 + 13)
	for piece_id: String in ["knight_breastplate", "knight_greaves", "knight_sword", "knight_shield"]:
		player.equipment.equip(load("res://data/items/%s.tres" % piece_id))
	var helm := player.equipment.get_item(ItemData.Slot.HEAD)
	if helm:
		player.equipment.unequip(ItemData.Slot.HEAD)
	player.inventory.select(9)
	player.global_position = start
	player.reset_physics_interpolation()
	player.velocity = Vector2.ZERO
	player.facing = &"east"
	player.stamina = player.max_stamina
	player.mana = player.max_mana
	player.set_combat_stance(true, false)
	await create_timer(0.2).timeout
	_check(player.weapon_class() != null and player.weapon_class().id == &"sword_shield"
		and player.weapon_class().reserved_sequences.size() == 8, "the Knight's Sword fights as Sword & Shield (8 finisher slots)")
	var spawner := get_first_node_in_group(&"monster_spawner") as MonsterSpawner
	var root_data := load("res://data/monsters/rootling.tres") as MonsterData
	await _monster_fight_checks(spawner, start)
	var dummy := spawner.spawn(root_data, start + Vector2(200, 0))
	await process_frame
	dummy.set_physics_process(false)
	var bash := load("res://data/attacks/shield_bash.tres") as AttackData
	var heavy := load("res://data/attacks/sword_heavy_1.tres") as AttackData
	var hit := DamageCalc.resolve(bash, shield, dummy.defense())
	dummy.receive_hit(hit, dummy.global_position - Vector2(10, 0))
	_check(dummy.state == Monster.State.HURT, "a shield bash (stagger 1.5) staggers an idle rootling (resistance 1.2)")
	dummy.state = Monster.State.ATTACK
	dummy.receive_hit(DamageCalc.resolve(bash, shield, dummy.defense()), dummy.global_position - Vector2(10, 0))
	_check(dummy.state == Monster.State.ATTACK, "but not once it commits to its attack (interruption resistance 1.6)")
	dummy.state = Monster.State.ATTACK
	dummy.crowd_control_tracker().state.clear()
	dummy.receive_hit(DamageCalc.resolve(heavy, sword, dummy.defense()), dummy.global_position - Vector2(10, 0))
	_check(dummy.state == Monster.State.HURT, "a heavy cut (stagger 1.8) does interrupt it")
	_check(dummy.statuses.buildup(&"bleeding") > 0.0, "the heavy cut builds up bleeding (shield hits don't)")
	dummy.health = 999.0
	dummy.poise = dummy.data.max_poise
	var breaks := [0]
	dummy.poise_broken.connect(func(_m: Monster) -> void: breaks[0] += 1)
	for i in 4:
		dummy.receive_hit(DamageCalc.resolve(heavy, sword, dummy.defense()), dummy.global_position - Vector2(10, 0))
	_check(breaks[0] == 1 and dummy.is_broken(), "heavy hits drain its poise until it breaks (%d breaks)" % breaks[0])
	_check(dummy.defense().damage_taken > 0.0 and dummy.defense().poise_broken, "while broken it is vulnerable")
	dummy.set_physics_process(true)
	await create_timer(dummy.data.vulnerable_time + 0.3).timeout
	_check(not dummy.is_broken() and is_equal_approx(dummy.poise, dummy.data.max_poise), "it recovers with full poise")
	var stunned := [dummy.apply_crowd_control(&"stun", 2.0), dummy.apply_crowd_control(&"stun", 2.0),
		dummy.apply_crowd_control(&"stun", 2.0), dummy.apply_crowd_control(&"stun", 2.0)]
	_check(dummy.state == Monster.State.STUNNED and stunned[1] < stunned[0] and stunned[2] < stunned[1] and stunned[3] == 0.0,
		"stunning it again and again: shorter, then immune (%s)" % str(stunned))
	var armor_break := load("res://data/status/armor_break.tres") as StatusEffectData
	for i in 5:
		dummy.statuses.apply(armor_break)
	_check(dummy.statuses.stacks(&"armor_break") == 3 and is_equal_approx(dummy.defense().armor_reduction, 9.0),
		"armor break stacks to its limit of 3 (-9 armor for later hits)")
	dummy.statuses.tick(armor_break.duration + 0.01)
	_check(dummy.statuses.stacks(&"armor_break") == 2, "and loses one stack each time it runs out")
	var bleeding := load("res://data/status/bleeding.tres") as StatusEffectData
	dummy.statuses.clear()
	_check(not dummy.statuses.apply(bleeding, 40.0, player, &"slash") and not dummy.statuses.apply(bleeding, 400.0, player, &"blunt")
		and dummy.statuses.buildup(&"bleeding") > 0.0, "bleeding builds up (only from slash hits; rootlings resist it by half)")
	var hp_before := dummy.health
	_check(dummy.statuses.apply(bleeding, 200.0, player, &"slash") and dummy.statuses.has(&"bleeding"), "and triggers when full")
	dummy.statuses.tick(2.05)
	_check(dummy.health < hp_before, "bleeding ticks damage over time (%.1f -> %.1f)" % [hp_before, dummy.health])
	dummy.take_hit(9999.0, player.global_position)

	# --- combos: every sequence reaches the finisher slot (finishers not made yet: standard attacks)
	var wc := player.weapon_class()
	var all_ok := true
	for seq: String in wc.reserved_sequences:
		var tracker := ComboTracker.new(wc)
		var last := {}
		for letter in seq:
			last = tracker.advance(&"light" if letter == "L" else &"heavy")
		all_ok = all_ok and String(last["finisher"]) == seq and last["attack"] != null \
			and (last["attack"] as AttackData).input == (&"light" if seq.ends_with("L") else &"heavy")
	_check(all_ok, "all 8 sequences (LLL ... HHH) reach their finisher slot; the standard 3rd hit plays meanwhile")
	var t2 := ComboTracker.new(wc)
	t2.advance(&"light")
	_check(String(t2.advance(&"heavy")["attack"].id) == "shield_swipe", "L then H: the shield chain's second attack")

	# live combo with buffering
	await create_timer(0.3).timeout
	player.stamina = player.max_stamina
	player.mana = player.max_mana
	var target := spawner.spawn(root_data, start + Vector2(18, -2))
	await process_frame
	target.set_physics_process(false)
	var target_hp := target.health
	var started: Array = []
	var finishers: Array = []
	player.attack_started.connect(func(a: AttackData, s: String) -> void: started.append([a.id, s]))
	player.finisher_started.connect(func(s: String, f: AttackData) -> void: finishers.append([s, f]))
	var ahead := start + Vector2(60, -6)
	_check(player.combat_input(&"light", ahead), "left click: the sword")
	_check(player.is_attacking() and player.current_attack().id == &"sword_heavy_1"
		and String(player.sprite.animation).begins_with("sword_heavy_1_"),
		"a sword cut (%s)" % player.sprite.animation)
	while player.sprite.frame < heavy.buffer_from_frame:
		await create_timer(0.02).timeout
	_check(player.combat_input(&"heavy", ahead), "right click (the shield) during it is buffered")
	var waited := 0.0
	while started.size() < 2 and waited < 2.5:
		await create_timer(0.05).timeout
		waited += 0.05
	_check(started.size() >= 2 and started[1][0] == &"shield_swipe" and started[1][1] == "LH",
		"then the buffered shield swipe follows: L-H (%s)" % str(started))
	_check(target.health < target_hp, "the attacks hit the rootling in front (%.1f -> %.1f)" % [target_hp, target.health])
	_check(player.combo_sequence() == "LH" and wheel.next_attack(&"light") != null, "the wheel shows the combo so far")
	waited = 0.0 # inputs count from the attack's buffer frame on (earlier presses are dropped: no mashing)
	while player.is_attacking() and player.sprite.frame < player.current_attack().buffer_from_frame and waited < 2.0:
		await create_timer(0.02).timeout
		waited += 0.02
	player.combat_input(&"light", ahead)
	waited = 0.0
	while finishers.is_empty() and waited < 2.5:
		await create_timer(0.05).timeout
		waited += 0.05
	_check(finishers.size() == 1 and finishers[0][0] == "LHL" and finishers[0][1] == null,
		"the third hit is the LHL finisher slot (not made yet: reported, standard attack plays)")
	waited = 0.0
	while player.is_attacking() and waited < 3.0:
		await create_timer(0.05).timeout
		waited += 0.05
	await create_timer(0.1).timeout
	_check(player.combo_sequence() == "", "after the finisher the combo starts over")
	target.take_hit(9999.0, player.global_position)
	_check(is_equal_approx(heavy.speed_scale, 2.43), "attacks play faster than the clips' own timing (x%.1f)" % heavy.speed_scale)
	player.stamina = player.max_stamina
	player.mana = player.max_mana
	player.combat_input(&"light", ahead)
	await create_timer(0.03).timeout
	_check(player.is_attacking() and player.dash(Vector2.DOWN) and not player.is_attacking() and player.is_dashing(),
		"a dash cancels an attack even in its wind-up")
	await create_timer(0.5).timeout
	player._dash_cooldown_left = 0.0
	# Shift cancels an attack too (a fresh press; clicking while already holding it still attacks).
	player.stamina = player.max_stamina
	player.mana = player.max_mana
	player.combat_input(&"light", ahead)
	await create_timer(0.03).timeout
	var was := player.is_attacking()
	Input.action_press(&"block")
	await physics_frame
	await physics_frame
	_check(was and not player.is_attacking() and player.is_blocking(), "pressing Shift cancels an attack into the block")
	Input.action_release(&"block")
	await create_timer(0.3).timeout
	await _shield_slam_checks(start, spawner, root_data, shield, sword, ahead)
	await _crushing_slash_checks(start, spawner, root_data, shield, sword, ahead)

	# --- block
	player.stamina = player.max_stamina
	player.mana = player.max_mana
	player.global_position = start
	player.reset_physics_interpolation()
	await create_timer(0.8).timeout
	Input.action_press(&"block")
	Input.action_press(&"move_right")
	await create_timer(0.15).timeout
	_check(player.is_blocking() and not player.is_sprinting(), "Shift in combat stance raises the shield (no sprint on guard)")
	await create_timer(0.3).timeout # the raise plays out first
	_check(String(player.sprite.animation).begins_with("block_walk_"),
		"moving with the shield up plays the shield-up walk (%s)" % player.sprite.animation)
	player.facing = &"west" # on guard he turns to the aim; the shield turns with him
	await physics_frame
	await physics_frame
	_check(player.sprite.animation == &"block_walk_west", "turning while blocking turns the clip too (%s, facing %s)"
		% [player.sprite.animation, player.facing])
	var block_speed := player.velocity.length()
	_check(block_speed > 5.0 and block_speed <= player.max_speed * 0.3 + 0.5,
		"with the shield up he still moves, at 30%% speed (%.1f of %.1f)" % [block_speed, player.max_speed])
	Input.action_release(&"move_right")
	Input.action_release(&"block")
	Input.action_press(&"move_right")
	await create_timer(0.4).timeout
	var guard_speed := player.velocity.length()
	_check(absf(guard_speed - player.max_speed) < 1.0, "on guard he walks as fast as ever (%.1f of %.1f)" % [guard_speed, player.max_speed])
	Input.action_release(&"move_right")
	Input.action_press(&"block")
	await create_timer(0.15).timeout
	player.velocity = Vector2.ZERO
	var front := player.global_position + Player.facing_vector(player.facing) * 20.0
	var behind := player.global_position - Player.facing_vector(player.facing) * 20.0
	var sta := player.stamina
	var hp0 := player.health
	var through := player.take_hit(20.0, front)
	_check(through < 20.0 * 0.5 and player.stamina >= sta, "a hit from the front is blocked: little damage, no stamina spent (%.1f)" % through)
	_check(is_equal_approx(player.shield, player.shield_max() - 20.0), "the shield is worn by the blow (%.0f of %.0f)"
		% [player.shield, player.shield_max()])
	var impacts := 0
	var impact_color := Color.BLACK
	for n in player.get_parent().get_children():
		if n is ShieldImpact:
			impacts += 1
			impact_color = (n as ShieldImpact).color
	_check(impacts == 1, "the blow flares on the shield")
	_check(impact_color == ShieldImpact.STAGES[1][1], "gold: the shield is half worn")
	_check(not player.has_node("ShieldBar"), "no shield bar over his head")
	var stages: Array[Color] = []
	for left: float in [0.75, 0.5, 0.3, 0.25, 0.1]:
		stages.append(ShieldImpact.color_for(left))
	_check(stages[0].b > 0.9 and stages[1] != stages[2] and stages[3] == stages[4] and stages[4].r > 0.9 and stages[4].g < 0.3,
		"blows turn from blue through gold and orange to red as the shield gives out")
	_check(String(player.sprite.animation).begins_with("block_hit_heavy_"),
		"a heavy blow on the shield rocks him back (%s)" % player.sprite.animation)
	await create_timer(0.8).timeout
	_check(player.is_blocking() and String(player.sprite.animation).begins_with("block_hold_"),
		"then he settles back into the guard (%s)" % player.sprite.animation)
	player._invulnerable = 0.0
	player.take_hit(player.block_heavy_threshold - 3.0, front)
	_check(String(player.sprite.animation).begins_with("block_hit_light_"),
		"a light blow only jolts the guard (%s)" % player.sprite.animation)
	await create_timer(0.5).timeout
	player._invulnerable = 0.0
	player.stamina = player.max_stamina
	player.mana = player.max_mana
	player.shield = 5.0
	player.take_hit(20.0, front)
	_check(player.is_guard_broken() and player.is_shield_broken() and not player.is_blocking(), "worn out, the shield breaks")
	_check(player.shield_broken_left() > 4.5, "for 5 seconds (%.1f)" % player.shield_broken_left())
	await create_timer(1.5).timeout
	_check(not player.is_guard_broken() and not player.is_blocking(), "holding Shift doesn't raise a broken shield")
	player.stamina = player.max_stamina
	player.mana = player.max_mana
	_check(not player.combat_input(&"heavy", ahead) and not player.is_attacking(), "nor can he bash with it")
	_check(player.combat_input(&"light", ahead) and player.is_attacking(), "but the sword still cuts")
	await create_timer(1.0).timeout
	_check(player.is_shield_broken(), "it stays broken")
	await create_timer(2.8).timeout
	_check(not player.is_shield_broken() and is_equal_approx(player.shield, player.shield_max()) and player.is_blocking(),
		"then it is whole again and Shift raises it")
	player.shield = 20.0
	player._shield_rest = 0.3
	Input.action_release(&"block")
	await create_timer(1.0).timeout
	_check(player.shield > 23.0 and player.shield < 32.0, "left alone, a worn shield recovers bit by bit (%.1f)" % player.shield)
	player.restore_shield()
	player._invulnerable = 0.0
	player.stamina = player.max_stamina
	player.mana = player.max_mana
	Input.action_press(&"block")
	await create_timer(0.1).timeout
	behind = player.global_position - Player.facing_vector(player.facing) * 20.0 # the blocked blows pushed him back
	var from_back := player.take_hit(10.0, behind)
	_check(from_back > 5.0 and not player.is_blocking(), "a hit from behind gets round the shield (%.1f)" % from_back)
	Input.action_release(&"block")
	await create_timer(0.5).timeout
	player._invulnerable = 0.0
	Input.action_press(&"block")
	await create_timer(0.1).timeout
	player._dash_cooldown_left = 0.0
	_check(player.is_blocking() and player.dash(Vector2.LEFT) and not player.is_blocking(), "a dash drops the guard")
	Input.action_release(&"block")
	player.health = player.max_health
	await create_timer(0.5).timeout
	# The shield (off hand) shows whenever he faces the camera or west, and only hides when he faces away.
	player.face_mouse_on_guard = false
	var shown := []
	for face: StringName in [&"south", &"south_west", &"west", &"south_east", &"north"]:
		player.facing = face
		await create_timer(0.15).timeout
		shown.append(player.rig.off_hand.visible)
	player.face_mouse_on_guard = true
	_check(shown == [true, true, true, true, false], "the shield is in front facing S / SW / W / SE, behind facing N (%s)" % str(shown))

	# --- projectile and zone deliveries (prepared for bows and spells)
	var mark := spawner.spawn(root_data, start + Vector2(90, 0))
	var mark2 := spawner.spawn(root_data, start + Vector2(130, 0))
	await process_frame
	for m: Monster in [mark, mark2]:
		m.set_physics_process(false)
	var arrow := AttackData.new()
	arrow.delivery = AttackData.Delivery.PROJECTILE
	arrow.projectile_speed = 300.0
	arrow.projectile_range = 200.0
	arrow.projectile_pierce = 1
	arrow.shape = AttackData.Shape.CIRCLE
	var bow := ItemData.new()
	bow.base_damage = 5.0
	bow.element = &"pierce"
	var shot := Projectile.launch(player.get_parent(), start + Vector2(30, -6), Vector2.RIGHT, arrow, bow, player)
	shot.set_physics_process(false)
	var m1 := mark.health
	var m2 := mark2.health
	for i in 60:
		if not is_instance_valid(shot):
			break
		shot.step(1.0 / 60.0)
	_check(mark.health < m1 and mark2.health < m2, "a piercing projectile hits both targets in its line")
	var fire_ground := AttackData.new()
	fire_ground.delivery = AttackData.Delivery.ZONE
	fire_ground.damage_split = {&"fire": 1.0}
	fire_ground.reach = 20.0
	fire_ground.zone_duration = 2.0
	fire_ground.zone_tick = 0.5
	fire_ground.poise_damage = 0.0
	mark.health = 999.0
	var zone := DamageZone.place(player.get_parent(), mark.global_position + Vector2(0, -6), fire_ground, bow, player)
	zone.set_physics_process(false)
	for i in 3:
		zone.advance(0.5)
	_check(zone.hit_count >= 4, "a persistent zone keeps hitting what stands in it (%d hits)" % zone.hit_count)
	for m: Monster in [mark, mark2]:
		m.take_hit(9999.0, player.global_position)

	# --- stance with R
	player.set_combat_stance(false, false)
	player.stamina = 5.0
	await create_timer(0.3).timeout
	var breath_ := player.stamina
	_check(player.combat_input(&"light") and player.stamina == breath_, "a sword swing takes no stamina")
	player.cancel_attack()
	player.set_combat_stance(false, false)
	player.stamina = player.max_stamina
	player.mana = player.max_mana
	await _potion_checks(start)


func _potion_checks(away: Vector2) -> void:
	_check(player.potions.size() == 2 and player.potions[0].stat == &"health" and player.potions[1].stat == &"mana"
		and player.potions[0].action == &"potion_health" and player.potions[1].action == &"potion_mana",
		"a health potion (Q) and a mana potion (E)")
	var hp_slot := main.find_child("HealthPotion", true, false) as PotionSlot
	var st_slot := main.find_child("ManaPotion", true, false) as PotionSlot
	_check(hp_slot != null and st_slot != null and hp_slot.potion() == player.potions[0] and st_slot.potion() == player.potions[1],
		"their buttons are on the HUD")
	if hp_slot and st_slot:
		var bar := (main.find_child("Hotbar", true, false) as Control).get_global_rect()
		_check(hp_slot.get_global_rect().get_center().x < bar.position.x + 60.0 and st_slot.get_global_rect().get_center().x > bar.end.x - 60.0,
			"health potion by the health orb (left), mana potion by the mana orb (right)")
	player.global_position = away # far from the bonfire, which refills them
	player.reset_physics_interpolation()
	await create_timer(0.6).timeout
	player.refill_potions()
	var full := player.potions[0].max_charges
	_check(player.potion_charges(0) == full and player.potion_charges(1) == player.potions[1].max_charges, "flasks start full")
	player.heal(999.0)
	_check(not player.drink_potion(0), "no drinking a health potion at full health")
	player.take_damage(50.0)
	var hp := player.health
	_check(player.drink_potion(0), "Q drinks a health potion")
	_check(player.potion_charges(0) == full - 1, "using one charge (%d/%d)" % [player.potion_charges(0), full])
	_check(not player.drink_potion(0), "not again during its cooldown")
	await create_timer(player.potions[0].seconds + 0.3).timeout
	_check(player.health >= minf(hp + player.potions[0].amount - 0.5, player.max_health),
		"it heals %.0f over %.1f s (%.0f -> %.0f)" % [player.potions[0].amount, player.potions[0].seconds, hp, player.health])
	player.mana = 10.0
	_check(player.drink_potion(1), "E drinks a mana potion")
	await create_timer(player.potions[1].seconds + 0.2).timeout
	_check(player.mana >= 10.0 + player.potions[1].amount - 1.0, "it restores mana (%.0f)" % player.mana)
	for i in full:
		await create_timer(player.potions[0].cooldown + 0.05).timeout
		player.take_damage(5.0)
		player.drink_potion(0)
	_check(player.potion_charges(0) == 0 and not player.drink_potion(0), "an empty flask can't be drunk")
	var fire := get_first_node_in_group(&"rest_point") as Node2D
	player.global_position = fire.global_position + Vector2(0, 24)
	player.reset_physics_interpolation()
	await create_timer(0.7).timeout
	_check(player.potion_charges(0) == full and player.potion_charges(1) == player.potions[1].max_charges,
		"resting at the bonfire refills the flasks")
	await _charcoal_checks()
	player.heal(999.0)
	player.stamina = player.max_stamina
	player.mana = player.max_mana


## A left-button drag with real mouse events (press, moves, release), in window pixels.
func _mouse_drag(from: Vector2, to: Vector2) -> void:
	var b := InputEventMouseButton.new()
	b.button_index = MOUSE_BUTTON_LEFT
	b.pressed = true
	b.button_mask = MOUSE_BUTTON_MASK_LEFT
	b.position = from
	b.global_position = from
	root.push_input(b)
	await process_frame
	var last := from
	for k in 12:
		var at := from.lerp(to, (k + 1) / 12.0)
		var m := InputEventMouseMotion.new()
		m.position = at
		m.global_position = at
		m.relative = at - last
		m.button_mask = MOUSE_BUTTON_MASK_LEFT
		root.push_input(m)
		last = at
		await process_frame
	var r := InputEventMouseButton.new()
	r.button_index = MOUSE_BUTTON_LEFT
	r.pressed = false
	r.position = to
	r.global_position = to
	root.push_input(r)
	await process_frame
	await process_frame


## The charcoal kiln turns logs into charcoal; charcoal fuels the bonfire (6 at most), which burns it
## very slowly and goes out without it (and then is no rest point) until charcoal relights it.
## Empties the last bag slots (what earlier checks picked up and made).
func _make_room() -> void:
	for i in range(29, 40):
		var stack := player.inventory.get_stack(i)
		if not stack.is_empty():
			player.inventory.remove(i, stack.count)


func _charcoal_checks() -> void:
	_make_room()
	var kiln := get_first_node_in_group(&"charcoal_kiln") as CharcoalKiln
	var fire := get_first_node_in_group(&"campfire") as Campfire
	_check(kiln != null and fire != null and kiln.global_position.distance_to(fire.global_position) < 240.0,
		"a charcoal kiln stands at the camp")
	if kiln == null or fire == null:
		return
	var inv := player.inventory
	var logs := kiln.log_item()
	var coal := kiln.charcoal_item()
	var had_logs := inv.count_of(logs)
	var had_coal := inv.count_of(coal)
	inv.take(logs, had_logs)
	inv.take(coal, had_coal)
	inv.add(logs, 7)
	player.global_position = kiln.global_position + Vector2(-26, 6)
	player.reset_physics_interpolation()
	await physics_frame
	var kiln_panel := get_first_node_in_group(&"kiln_panel") as KilnPanel
	_check(kiln.interact(Vector2.ZERO) and kiln_panel.visible and kiln.logs == 0 and inv.count_of(logs) == 7,
		"F at the kiln only opens its panel")
	_check(kiln.interact(Vector2.ZERO) and not kiln_panel.visible, "F again closes it")
	_check(player.click_world(kiln.global_position + Vector2(0, -20)) and kiln_panel.visible, "clicking the kiln opens it too")
	kiln_panel._clicked(kiln_panel.product_rect().get_center(), false)
	_check(kiln.logs == kiln.logs_per_charcoal and kiln.is_burning(), "clicking the charcoal on top loads the logs for one")
	kiln_panel._clicked(kiln_panel.input_rect().get_center(), false)
	_check(kiln.logs == 7 and inv.count_of(logs) == 0, "clicking the log slot loads all he carries (%d)" % kiln.logs)
	await process_frame
	await process_frame
	_check((kiln.get_node("Smoke") as CPUParticles2D).emitting and (kiln.get_node("Light") as CanvasItem).visible,
		"in use, its chimney smokes and its mouth glows")
	kiln_panel._clicked(kiln_panel.input_rect().get_center(), true)
	await process_frame
	await process_frame
	_check(not (kiln.get_node("Smoke") as CPUParticles2D).emitting, "idle, the smoke stops")
	_check(kiln.logs == 0 and inv.count_of(logs) == 7 and not kiln.is_burning(), "right-click takes the logs back out")
	var kiln_slot := -1
	for i in inv.slots.size():
		if inv.slots[i].item == logs:
			kiln_slot = i
	_check(kiln_panel._can_drop_data(Vector2.ZERO, {"inventory_slot": kiln_slot})
		and not kiln_panel._can_drop_data(Vector2.ZERO, {"inventory_slot": 0}), "logs can be dropped on it, an axe can't")
	kiln_panel._drop_data(Vector2.ZERO, {"inventory_slot": kiln_slot})
	_check(kiln.logs == 7 and inv.count_of(logs) == 0, "dropping them loads the kiln")
	kiln.advance(kiln.seconds_per_charcoal * 3.0 + 0.5)
	_check(kiln.charcoal == 3 and kiln.logs == 1 and not kiln.is_burning(),
		"every %d logs become a charcoal over time (%d charcoal, %d log left, idle)" % [kiln.logs_per_charcoal, kiln.charcoal, kiln.logs])
	kiln_panel._clicked(kiln_panel.output_rect().get_center(), false)
	_check(inv.count_of(coal) == 3 and kiln.charcoal == 0, "clicking the charcoal slot takes it out")
	inv.add(logs, 20)
	kiln_panel._clicked(kiln_panel.input_rect().get_center(), false)
	_check(kiln.logs == kiln.log_capacity and inv.count_of(logs) == 20 - (kiln.log_capacity - 1),
		"it holds at most %d logs" % kiln.log_capacity)
	# the bonfire: six fuel slots, charcoal or logs, logs burn faster
	_check(fire.fuel_slots == 6 and coal.burn_seconds >= logs.burn_seconds * 2.0 and logs.burn_seconds > 0.0,
		"the bonfire takes 6 pieces of fuel; logs burn faster than charcoal (%.0f s vs %.0f s)" % [logs.burn_seconds, coal.burn_seconds])
	var was_fuel: Array[ItemData] = fire.fuel.duplicate()
	var was_left := fire.burn_left
	fire.burn(fire.time_left() + 1.0)
	_check(not fire.is_lit() and not (fire.get_node("Fire") as CanvasItem).visible and not fire.light.visible,
		"without fuel the bonfire goes out")
	# the flames show how much fuel is in it
	var stages: Array[int] = []
	var glows: Array[float] = []
	for n in 6:
		fire.add_fuel(coal, 1)
		stages.append(fire.flame_stage())
		glows.append(fire.strength())
	_check(stages == [0, 1, 2, 2, 3, 3] and glows[0] < 0.2 and is_equal_approx(glows[5], 1.0),
		"the more fuel, the stronger the fire (%s)" % str(stages))
	await process_frame
	await process_frame
	var full_flames := (fire.get_node("Fire") as AnimatedSprite2D).animation
	fire.burn(fire.time_left() - 10.0)
	await process_frame
	await process_frame
	_check(full_flames == &"default" and (fire.get_node("Fire") as AnimatedSprite2D).animation == &"low_1",
		"it burns low on the last piece")
	var fire_clock := root.get_node("GameClock")
	var was_elapsed: float = fire_clock.elapsed
	fire_clock.set_phase(&"night", 30.0)
	await create_timer(2.5).timeout # the light eases down
	var last_reach := 0.0
	var last_energy := 0.0 # averaged: the light flickers
	for i in 60:
		await process_frame
		last_reach += fire.light.texture_scale * 64.0 / 60.0
		last_energy += fire.light.energy / 60.0
	_check(fire.flame_stage() == 0 and last_energy > HeldLight.NIGHT_ENERGY * 1.1 and last_reach > 92.0,
		"even its last embers outshine the torch at night (%.2f, %.0f px)" % [last_energy, last_reach])
	fire_clock.elapsed = was_elapsed
	fire.burn(fire.time_left() + 1.0)
	_check(fire.flame_stage() == -1 and not fire.is_lit(), "and out again")
	player.global_position = fire.global_position + Vector2(0, 24)
	player.reset_physics_interpolation()
	player.take_damage(5.0)
	player.drink_potion(0)
	var charges := player.potion_charges(0)
	await create_timer(0.7).timeout
	_check(player.potion_charges(0) == charges, "a cold fire refills no flasks")
	# its panel: click the fire (or F)
	var panel := get_first_node_in_group(&"fire_panel") as FirePanel
	_check(player.click_world(fire.global_position + Vector2(0, -10)) and panel.visible and panel.fire == fire,
		"clicking the bonfire opens its fuel panel")
	_check(not kiln_panel.visible, "only one station panel is open at a time")
	_check(panel.add_one(coal) and fire.is_lit() and fire.fuel.size() == 1 and inv.count_of(coal) == 2,
		"+ CHARCOAL puts one on and relights it")
	await create_timer(0.7).timeout
	_check(player.potion_charges(0) > charges, "lit again, it refills the flasks")
	var log_slot := -1
	for i in inv.slots.size():
		if inv.slots[i].item == logs:
			log_slot = i
	var hotbar := get_first_node_in_group(&"hotbar") as Hotbar
	var bag_logs := inv.count_of(logs)
	_check(log_slot >= 0 and panel._can_drop_data(Vector2.ZERO, {"inventory_slot": log_slot}),
		"a stack of logs can be dragged onto the panel")
	panel._drop_data(Vector2.ZERO, {"inventory_slot": log_slot})
	_check(fire.fuel.size() == 6 and inv.count_of(logs) == bag_logs - 5 and fire.room() == 0,
		"dropping it fills the free slots (%d in the fire, %d logs kept)" % [fire.fuel.size(), inv.count_of(logs)])
	_check(not panel._can_drop_data(Vector2.ZERO, {"inventory_slot": log_slot}) and not panel.add_one(coal),
		"a full fire takes no more")
	var axe_slot := 0
	_check(hotbar != null and hotbar.slot_at(hotbar.slot_rect(axe_slot).get_center()) == axe_slot,
		"hotbar slots can be found under the mouse for dragging")
	_check(panel.take_back(5) and fire.fuel.size() == 5 and inv.count_of(logs) == bag_logs - 4,
		"right-click takes a waiting piece back")
	_check(not panel.take_back(0), "the burning piece can't be taken back")
	var left := fire.time_left()
	_check(absf(left - (fire.burn_left + 4.0 * logs.burn_seconds)) < 0.01, "the panel knows when it goes out (%.0f s)" % left)
	fire.burn(fire.burn_left + 0.5)
	_check(fire.fuel.size() == 4 and fire.fuel[0] == logs, "when one is spent the next one catches")
	player.global_position = fire.global_position + Vector2(200, 0)
	player.reset_physics_interpolation()
	await process_frame
	await process_frame
	_check(not panel.visible, "walking away closes the panel")
	# a real mouse drag: from a hotbar slot onto the open panel
	player.global_position = fire.global_position + Vector2(-26, 12)
	player.reset_physics_interpolation()
	await physics_frame
	fire.open_panel()
	await process_frame
	var old_item: ItemData = inv.slots[9].item
	var old_count: int = inv.slots[9].count
	inv.slots[9].item = null
	inv.slots[9].count = 0
	inv.put(9, logs, 5)
	var room_before := fire.room()
	var window_was := root.size
	root.size = Vector2i(1280, 720) # a real window size (headless starts tiny)
	await process_frame
	await process_frame
	var screen := root.get_final_transform() # canvas -> window pixels
	var from := screen * (hotbar.get_global_transform_with_canvas() * hotbar.slot_rect(9).get_center())
	var to := screen * (panel.get_global_transform_with_canvas() * panel.slot_rect(4).get_center())
	await _mouse_drag(from, to)
	root.size = window_was
	_check(room_before > 0 and fire.room() == 0 and inv.slots[9].count == 5 - room_before,
		"dragging logs from the hotbar onto the fire's panel puts them on (%d went in)" % (5 - inv.slots[9].count))
	inv.slots[9].item = old_item
	inv.slots[9].count = old_count
	inv.slot_changed.emit(9)
	panel.close()
	# the new kiln and the fire answer clicks; a click elsewhere doesn't
	if inv.selected_item() and (inv.selected_item().furnishing or inv.selected_item().structure != &""):
		print("  (he holds %s: a click would build with it)" % inv.selected_item().id)
	var chosen := inv.selected
	inv.select(0) # (the axe)
	_check(not player.click_world(fire.global_position + Vector2(300, 300)), "a click on open ground is not taken")
	inv.select(chosen)
	# put things back
	fire.fuel = was_fuel
	fire.burn_left = was_left
	kiln.logs = 0
	kiln.charcoal = 0
	inv.take(logs, inv.count_of(logs))
	inv.take(coal, inv.count_of(coal))
	inv.add(logs, had_logs)
	inv.add(coal, had_coal)


## The inventory screen: hand crafting, dragging between bag, hotbar and gear.
func _inventory_checks(screen: InventoryScreen) -> void:
	var player := get_first_node_in_group(&"player") as Player
	var inv := player.inventory
	var saved := inv.save_state()
	var worn := player.equipment.save_state()
	_check(screen.recipes.size() >= 6 and screen.recipes[0].id == &"hand_torch", "things to make by hand, the torch first (%d)" % screen.recipes.size())
	var torch := load("res://data/items/torch.tres") as ItemData
	var sticks := load("res://data/items/sticks.tres") as ItemData
	var fiber := load("res://data/items/plant_fiber.tres") as ItemData
	inv.take(fiber, inv.count_of(fiber))
	_check(not screen.craft(screen.recipes[0]), "no torch without fiber")
	inv.add(fiber, 2)
	var had := Vector2i(inv.count_of(torch), inv.count_of(sticks))
	_check(screen.craft(screen.recipes[0]) and inv.count_of(torch) == had.x + 1 and inv.count_of(sticks) == had.y - 2 and inv.count_of(fiber) == 1,
		"two sticks and a fiber make a torch, no workbench needed")
	# gear by drag: the breastplate off into the bag and on again
	var chest := player.equipment.get_item(ItemData.Slot.CHEST)
	var free := -1
	for i in range(Inventory.HOTBAR_SIZE, inv.size):
		if inv.get_stack(i).is_empty():
			free = i
	screen._drop_data(screen.bag_rect(free).get_center(), {"equipment_slot": ItemData.Slot.CHEST})
	_check(player.equipment.get_item(ItemData.Slot.CHEST) == null and inv.get_stack(free).item == chest, "gear drags off into the bag")
	var on_chest := screen.gear_rect(ItemData.Slot.CHEST).get_center()
	_check(screen._can_drop_data(on_chest, {"inventory_slot": free}) and not screen._can_drop_data(screen.gear_rect(ItemData.Slot.HEAD).get_center(), {"inventory_slot": free}),
		"it only goes where it is worn")
	screen._drop_data(on_chest, {"inventory_slot": free})
	_check(player.equipment.get_item(ItemData.Slot.CHEST) == chest and inv.get_stack(free).is_empty(), "and back on")
	# stacks
	inv.put(free, sticks, 3)
	var other := -1
	for i in inv.size:
		if i != free and inv.get_stack(i).item == sticks:
			other = i
	var n := inv.get_stack(other).count
	screen._drop_data(screen.bag_rect(free).get_center(), {"inventory_slot": other})
	_check(inv.get_stack(free).count == n + 3 and inv.get_stack(other).is_empty(), "the same things stack when dragged together")
	var hotbar := get_first_node_in_group(&"hotbar") as Hotbar
	hotbar._drop_data(hotbar.slot_rect(9).get_center(), {"inventory_slot": free})
	_check(inv.get_stack(9).item == sticks, "and drop into the hotbar")
	# sorting
	for i in inv.size:
		inv.remove(i, 99999)
	for entry: Array in [[2, "sticks", 1], [12, "sticks", 5], [14, "carrot", 3], [17, "wooden_club", 1], [20, "sticks", 9], [25, "mud_carp", 1], [30, "logs", 40]]:
		inv.put(entry[0], load("res://data/items/%s.tres" % entry[1]) as ItemData, entry[2])
	var order := func() -> Array:
		return inv.slots.slice(10, 16).map(func(s: ItemStack) -> String: return "-" if s.is_empty() else "%s %d" % [s.item.id, s.count])
	screen._clicked(screen.thing_at(screen.sort_buttons.rect(0).get_center()))
	_check(order.call() == ["wooden_club 1", "carrot 3", "mud_carp 1", "logs 40", "sticks 14", "-"] and inv.get_stack(2).count == 1,
		"sorted by type: weapons, food, fish, materials; stacks joined, the hotbar left alone (%s)" % str(order.call()))
	screen._clicked(screen.thing_at(screen.sort_buttons.rect(1).get_center()))
	_check(order.call() == ["carrot 3", "logs 40", "mud_carp 1", "sticks 14", "wooden_club 1", "-"], "by name (%s)" % str(order.call()))
	screen._clicked(screen.thing_at(screen.sort_buttons.rect(2).get_center()))
	_check(order.call().slice(0, 3) == ["logs 40", "sticks 14", "carrot 3"], "by amount (%s)" % str(order.call()))
	inv.load_state(saved)
	player.equipment.load_state(worn)
	await process_frame


## Falling trees, regrowth, treasure, gravestones, the dark, torches, exhaustion, the kneel, bending grass,
## and what the animals do.
func _survival_checks() -> void:
	var player := get_first_node_in_group(&"player") as Player
	var clock := root.get_node("GameClock")
	var harvesting := get_first_node_in_group(&"harvesting") as Harvesting
	var spawner := get_first_node_in_group(&"critter_spawner") as CritterSpawner
	for m in get_nodes_in_group(&"monster"):
		m.queue_free()
	player.set_combat_stance(false, false)
	player.health = player.max_health
	clock.set_phase(&"day", 60.0)
	# --- a tree comes down on him, and grows back
	var tree: Harvestable = null
	for thing in _world_objects(player.get_parent()):
		if thing is Harvestable and thing.scene_file_path.ends_with("/tree_round.tscn") and not (thing as Harvestable).is_breaking() \
				and thing.global_position.x > 400.0 and thing.global_position.x < 4400.0:
			tree = thing
			break
	var at := tree.global_position
	player.global_position = at + Vector2(-16, 3)
	player.reset_physics_interpolation()
	await physics_frame
	while is_instance_valid(tree) and not tree.is_breaking():
		harvesting._strike(tree, &"axe", player.global_position)
	player.global_position = at + Vector2(38, 0)
	player._invulnerable = 0.0
	await create_timer(1.35).timeout
	_check(player.health < player.max_health - 5.0, "a falling tree hurts whoever is under it (%.0f)" % player.health)
	player.health = player.max_health
	player.global_position = at + Vector2(-90, 40)
	var regrowth := harvesting.regrowth
	var key := Vector2i(at.round())
	_check(regrowth.trees.has(key) and harvesting.thing_at(at).scene_file_path.contains("stump"), "its stump stays")
	var seen: Array[String] = []
	for d in 12:
		player.global_position = at + Vector2(-90, 40)
		clock.call(&"advance", GameClock.DAY_SECONDS)
		for m in get_nodes_in_group(&"monster"):
			m.queue_free()
		await process_frame
		await process_frame
		var thing := harvesting.thing_at(at)
		var what := thing.scene_file_path.get_file().get_basename() if thing else "?"
		if seen.is_empty() or seen[-1] != what:
			seen.append(what)
	_check(" ".join(seen) == "stump_cut sapling tree_young tree_round", "stump, sapling, young tree, full tree (%s)" % str(seen))
	_check(not regrowth.trees.has(key) and not harvesting._broken.any(func(p: Vector2) -> bool: return p.distance_to(at) < 1.0),
		"then it is an ordinary tree again")
	# --- treasure
	var treasure := get_first_node_in_group(&"treasure") as BuriedTreasure
	_check(treasure.marks.size() >= 1 or treasure.bury() != Vector2.INF, "a chest is buried somewhere, marked with an X")
	var spot: Vector2 = treasure.marks[0]["at"]
	_check(spot.distance_to(player.respawn_point) > 500.0, "well away from the camp")
	var state := treasure.save_state()
	treasure.load_state(state)
	_check(treasure.marks.size() == (state["marks"] as Array).size() and treasure.marks[0]["at"] == spot, "the X is saved")
	var marks := treasure.marks.size()
	var pickups := get_nodes_in_group(&"pickup").size()
	_check(not treasure.dig(spot + Vector2(80, 0)), "nothing beside it")
	for i in treasure.digs:
		_check(treasure.dig(spot), "the shovel goes in")
	await create_timer(1.0).timeout
	_check(treasure.marks.size() == marks - 1 and get_nodes_in_group(&"pickup").size() > pickups + 2,
		"three strokes bring it up, and it spills out (%d things)" % (get_nodes_in_group(&"pickup").size() - pickups))
	# --- a wrong tool bounces off
	var rock: Harvestable = null
	for thing in _world_objects(player.get_parent()):
		if thing is Harvestable and thing.scene_file_path.ends_with("/boulder_large.tscn") and not Wilds.is_wild(thing.global_position):
			rock = thing
	player.global_position = rock.global_position + Vector2(0, 14)
	player.reset_physics_interpolation()
	player.facing = &"north"
	await physics_frame
	await physics_frame
	player._hitstop_left = 0.0
	player.last_swing_hits = 0
	var hits := rock.hits
	harvesting._on_tool_used(load("res://data/items/axe.tres"), rock.global_position)
	_check(rock.hits == hits and player._hitstop_left > 0.0 and player._knock.y > 0.0, "an axe on a boulder jolts him back (at %s)" % (rock.global_position / 16.0))
	player._hitstop_left = 0.0
	player.last_swing_hits = 1
	harvesting._on_tool_used(load("res://data/items/knight_sword.tres"), rock.global_position)
	_check(player._hitstop_left <= 0.0, "but not a blow that met a monster in front of it")
	player.last_swing_hits = 0
	# --- exhaustion
	player.stamina = 0.0
	await create_timer(0.8).timeout
	var tired: Exhaustion = null
	for c in player.get_children():
		if c is Exhaustion:
			tired = c
	_check(player.is_exhausted() and tired.level() > 0.5 and player.sprite.speed_scale > 2.0, "out of stamina he pants")
	player.stamina = player.max_stamina
	player.mana = player.max_mana
	await create_timer(1.6).timeout
	_check(not player.is_exhausted() and tired.level() < 0.1, "until he has his breath back")
	# --- the kneel
	player.face_mouse_on_guard = false
	player.facing = &"east"
	player.set_combat_stance(true, false)
	player.restore_shield()
	Input.action_press(&"block")
	await create_timer(0.3).timeout
	player.shield = 2.0
	player._invulnerable = 0.0
	var stood := player.global_position
	player.take_hit(10.0, player.global_position + Vector2(20, 0))
	await create_timer(0.4).timeout
	_check(player.is_kneeling() and absf(stood.x - player.global_position.x) < 3.0, "his shield breaks: down on one knee where he stands (%.0f px)" % (stood.x - player.global_position.x))
	var before := player.health
	player._invulnerable = 0.0
	player.take_hit(10.0, player.global_position + Vector2(20, 0))
	_check(before - player.health > 10.0 * (1.0 - player.resistance()) and player.is_kneeling(), "open to every blow, and harder")
	_check(not player.dash(Vector2.LEFT) and not player.combat_input(&"light"), "he can't act")
	Input.action_release(&"block")
	await create_timer(2.0).timeout
	_check(not player.is_kneeling() and String(player.sprite.animation).begins_with("combat_idle"), "then he gets up (%s)" % player.sprite.animation)
	player.set_combat_stance(false, false)
	player.health = player.max_health
	# --- the dark, and the torch
	var night := get_first_node_in_group(&"night_vision") as NightVision
	await process_frame
	_check(night.amount() < 0.01, "no dark by day")
	var grass := get_first_node_in_group(&"tall_grass") as TallGrass
	grass.regrow_all()
	var meadow := grass.meadow_spot(2, Vector2(2400, 900))
	player.global_position = meadow
	player.reset_physics_interpolation()
	player.snap_camera()
	clock.set_phase(&"night", 20.0)
	(get_first_node_in_group(&"weather") as Weather).set_weather(&"clear", true)
	player.inventory.select(0)
	await create_timer(0.3).timeout
	var near := night.darkness_at(meadow + Vector2(30, 0))
	var mid := night.darkness_at(meadow + Vector2(110, 0))
	var far := night.darkness_at(meadow + Vector2(290, 0))
	_check(near < 0.1 and mid > near and far > mid and far > 0.7, "at night it gets darker the further he looks (%.2f %.2f %.2f)" % [near, mid, far])
	player.inventory.select(6)
	await create_timer(0.3).timeout
	_check(night.darkness_at(meadow + Vector2(110, 0)) < mid - 0.15, "a torch pushes the dark back (%.2f)" % night.darkness_at(meadow + Vector2(110, 0)))
	var weather := get_first_node_in_group(&"weather") as Weather
	var dim := night.amount()
	weather.strike()
	await process_frame
	await process_frame
	_check(weather.flash() > 0.3 and night.amount() < dim, "lightning lights the night (%.2f)" % weather.flash())
	await create_timer(1.4).timeout
	_check(weather.flash() < 0.01, "for a moment")
	var stack := player.inventory.get_stack(6)
	var count := stack.count
	stack.wear = 0.0
	player._burn_torch(10.0)
	var dry := stack.wear
	weather.rain = 1.0
	player._burn_torch(10.0)
	_check(dry > 5.0 and stack.wear - dry > dry * 3.0, "it burns down, much faster in the rain (%.0f, %.0f)" % [dry, stack.wear - dry])
	weather.rain = 0.0
	var kept := player.inventory.save_state()
	player.inventory.load_state(kept)
	_check(absf(player.inventory.get_stack(6).wear - stack.wear) < 0.1 and stack.wear > 10.0, "how far it has burnt is saved")
	stack.wear = stack.item.light_seconds - 0.5
	player._burn_torch(2.0)
	_check(player.inventory.get_stack(6).count == count - 1 and stack.wear < 1.0, "burnt out, he lights the next one")
	player.inventory.add(load("res://data/items/torch.tres"), 1)
	player.inventory.select(0)
	clock.set_phase(&"day", 60.0)
	# --- tall grass keeps the way he went
	Input.action_press(&"move_right")
	await create_timer(0.8).timeout
	Input.action_release(&"move_right")
	_check(grass.bent_at(meadow + Vector2(16, 0)) > 0.9, "grass he walked through stays bent")
	await create_timer(grass.bent_seconds + grass.straighten_seconds + 0.3).timeout
	_check(grass.bent_at(meadow + Vector2(16, 0)) < 0.05, "and straightens again")
	_check(spawner.flush(player.global_position, Vector2.RIGHT) > 0, "animals burst out of it")
	# --- the animals
	for n in get_nodes_in_group(&"critter"):
		n.queue_free()
	await process_frame
	spawner.set_process(false)
	var pond := get_nodes_in_group(&"pond")[0] as Node2D
	player.global_position = pond.global_position + Vector2(0, 130)
	player.reset_physics_interpolation()
	player.snap_camera()
	var fish := spawner.spawn(load("res://data/critters/fish.tres") as CritterData, pond.global_position)
	var leapt := false
	for i in 20:
		leapt = leapt or fish.leap()
	_check(leapt and not fish.visible, "a fish jumps")
	await create_timer(0.8).timeout
	_check(fish.visible and spawner.is_water(fish.global_position), "and drops back into the water")
	var frog := spawner.spawn(load("res://data/critters/frog.tres") as CritterData, player.global_position + Vector2(70, 0))
	var meal := frog.catch_fly()
	await create_timer(1.72).timeout
	_check(not is_instance_valid(meal) or meal.caught, "a frog catches a fly")
	var worm := spawner.spawn(load("res://data/critters/earthworm.tres") as CritterData, player.global_position + Vector2(-90, 0))
	worm._life = 60.0
	var crow := spawner.spawn(load("res://data/critters/crow.tres") as CritterData, worm.global_position)
	crow.fly_in(worm.global_position)
	_check(crow.height > 50.0, "a crow comes down from the sky")
	for i in 120:
		if not is_instance_valid(worm):
			break
		await create_timer(0.1).timeout
	_check(not is_instance_valid(worm) and is_instance_valid(crow) and crow.height < 1.0, "and eats the worm it landed by")
	var squirrel := spawner.spawn(load("res://data/critters/squirrel.tres") as CritterData, player.global_position + Vector2(120, 0))
	squirrel.nut_chance = 1.0
	pickups = get_nodes_in_group(&"pickup").size()
	squirrel._climb()
	_check(get_nodes_in_group(&"pickup").size() == pickups + 1, "a squirrel leaves a nut behind")
	player.global_position = (get_first_node_in_group(&"pond") as Node2D).global_position + Vector2(0, 90)
	var over_water := load("res://data/critters/pond_firefly.tres") as CritterData
	clock.set_phase(&"night", 20.0)
	_check(over_water in spawner.species and spawner.is_out(over_water) and spawner.is_water(spawner.find_home(over_water)), "fireflies over the water at night")
	clock.set_phase(&"day", 60.0)
	spawner.set_process(true)
	# --- a gravestone where he falls
	var graves := get_first_node_in_group(&"gravestones") as Gravestones
	var had := graves.graves.size()
	var fell := player.global_position
	player._invulnerable = 0.0
	player.take_damage(9999.0)
	await process_frame
	_check(graves.graves.size() == had + 1 and (graves.graves[-1]["at"] as Vector2).distance_to(fell) < 2.0, "a gravestone where he fell")
	await create_timer(player.knockout_time + 0.3).timeout
	var stones := graves.save_state()
	graves.load_state(stones)
	_check(graves.graves.size() == mini(had + 1, graves.keep) and graves.graves[-1]["name"] != "", "it is saved, with his name")


## Ambient critters: squirrels by trees, crows on open ground, rabbits and butterflies by plants by
## day; fireflies at dusk and night; worms on wet soil. Each is startled by the player and leaves.
func _critter_checks() -> void:
	var clock := root.get_node("GameClock")
	clock.call(&"set_phase", &"day", 5.0)
	for n in get_nodes_in_group(&"critter"):
		n.free()
	var spawner := get_first_node_in_group(&"critter_spawner") as CritterSpawner
	_check(spawner != null, "a critter spawner in the world")
	if spawner == null:
		return
	var visits := spawner.crow_visit_chance
	spawner.crow_visit_chance = 0.0 # crows that come down to a worm may land in view
	var ids: Array[StringName] = []
	for d in spawner.species:
		ids.append(d.id)
	_check(ids == [&"squirrel", &"crow", &"rabbit", &"earthworm", &"butterfly", &"firefly", &"frog", &"dragonfly", &"fish", &"pond_firefly", &"duck", &"heron", &"kingfisher"],
		"squirrels, crows, rabbits, earthworms, butterflies, fireflies, frogs, dragonflies, fish and water birds (%s)" % str(ids))
	var spot := Vector2(86 * 16, 96 * 16) # the forest west of the town
	player.global_position = spot
	player.reset_physics_interpolation()
	player.snap_camera()
	await create_timer(0.3).timeout
	_check(spawner._props_near(&"tree", spot, 300.0).size() > 10 and spawner._props_near(&"plant", spot, 300.0).size() > 30,
		"trees and plants are mapped for them")
	for n in get_nodes_in_group(&"critter"): # those placed while he stood elsewhere
		n.free()
	for i in 4:
		spawner.top_up()
	var kinds := _critter_counts()
	_check(int(kinds.get(&"squirrel", 0)) > 0 and int(kinds.get(&"crow", 0)) > 0 and int(kinds.get(&"rabbit", 0)) > 0
		and int(kinds.get(&"butterfly", 0)) > 0 and not kinds.has(&"firefly"),
		"by day: squirrels, crows, rabbits and butterflies round him, no fireflies (%s)" % str(kinds))
	var view := Rect2(player.global_position - Vector2(320, 180), Vector2(640, 360))
	var outside := true
	for n in get_nodes_in_group(&"critter"):
		var c := n as Critter
		if c.data.kind in [&"squirrel", &"crow", &"rabbit"] and view.has_point(c.home):
			outside = false
	_check(outside, "ground critters appear just outside the view, not in front of him")
	spawner.crow_visit_chance = visits
	for n in get_nodes_in_group(&"critter"):
		n.free()
	# a crow flock takes off when he comes close
	var crow_data := load("res://data/critters/crow.tres") as CritterData
	var crow := spawner.spawn(crow_data, spot + Vector2(40, 0))
	var mate := spawner.spawn(crow_data, spot + Vector2(80, 6))
	await create_timer(0.6).timeout
	_check(crow.state == Critter.State.FLEE and mate.state == Critter.State.FLEE, "crows near him fly off, the flock with them")
	await create_timer(0.5).timeout
	_check(not is_instance_valid(crow) or crow.height > 20.0, "rising into the air")
	await create_timer(1.2).timeout
	_check(not is_instance_valid(crow) and not is_instance_valid(mate), "and are gone")
	# a squirrel runs up a tree, a rabbit dives into a bush
	var tree := spawner._random_prop(&"tree", spot, 200.0)
	var squirrel := spawner.spawn(load("res://data/critters/squirrel.tres") as CritterData, tree.global_position + Vector2(14, 6))
	await process_frame
	squirrel.startle_away(tree.global_position + Vector2(60, 0))
	await create_timer(0.8).timeout
	_check(not is_instance_valid(squirrel) or squirrel.state == Critter.State.LEAVE, "a startled squirrel climbs its tree")
	var bush := spawner._random_prop(&"plant", spot, 200.0)
	var rabbit := spawner.spawn(load("res://data/critters/rabbit.tres") as CritterData, bush.global_position + Vector2(30, 0))
	await process_frame
	rabbit.startle_away(bush.global_position + Vector2(70, 0))
	await create_timer(2.5).timeout
	_check(not is_instance_valid(rabbit), "a startled rabbit hides in a bush")
	# worms come up on wet soil
	var farm := get_first_node_in_group(&"farm_land")
	var plots: Dictionary = farm.get(&"plots")
	var worm_data := load("res://data/critters/earthworm.tres") as CritterData
	for cell: Vector2i in plots:
		plots[cell]["watered"] = false
	player.global_position = player.respawn_point
	player.reset_physics_interpolation()
	var weather := get_first_node_in_group(&"weather")
	var dry_spot := spawner.find_home(worm_data) if not bool(weather.call(&"is_raining")) else Vector2.INF
	_check(dry_spot == Vector2.INF or bool(weather.call(&"is_raining")), "no worms on dry soil")
	var wet_cell: Vector2i = plots.keys()[0]
	plots[wet_cell]["watered"] = true
	var wet_spot := spawner.find_home(worm_data)
	var ground := get_first_node_in_group(&"world_ground") as TileMapLayer
	_check(wet_spot != Vector2.INF and wet_spot.distance_to(ground.map_to_local(wet_cell)) < 8.0,
		"earthworms crawl out of a watered plot")
	plots[wet_cell]["watered"] = false
	# at night: fireflies on the night layer, butterflies leave
	player.global_position = spot
	player.reset_physics_interpolation()
	var fly := spawner.spawn(load("res://data/critters/butterfly.tres") as CritterData, spot + Vector2(60, 40))
	clock.call(&"set_phase", &"night", 5.0)
	await create_timer(0.3).timeout
	_check(not is_instance_valid(fly) or fly.state == Critter.State.LEAVE, "butterflies leave at night")
	spawner.top_up()
	spawner.top_up()
	var glowing := 0
	for n in get_nodes_in_group(&"critter"):
		var c := n as Critter
		if c.data.kind == &"firefly" and c.get_parent().name == &"NightFX":
			glowing += 1
	_check(glowing > 0, "fireflies come out at night, glowing on the night layer (%d)" % glowing)
	clock.call(&"set_phase", &"day", 5.0)
	await create_timer(1.5).timeout
	_check(not _critter_counts().has(&"firefly"), "and go again by day")


## The rivers (docs/rivers.md): where they run, wading, swimming, the deep, the current, bridges and boats.
func _river_checks() -> void:
	print("== the rivers")
	var player := get_first_node_in_group(&"player") as Player
	var rivers := Rivers.of(self)
	var waters := get_first_node_in_group(&"fishing_waters") as FishingWaters
	var home := get_first_node_in_group(&"home") as Home
	var inv := player.inventory
	var was_at := player.global_position
	var clock := root.get_node("GameClock")
	clock.set_phase(&"day", 60.0)
	(get_first_node_in_group(&"weather") as Weather).set_weather(&"clear", true, 9)
	var in_town := 0
	var in_pond := 0
	for c: Vector2i in rivers.tiles:
		in_town += 1 if TownPlan.TOWN.grow(3).has_point(c) else 0
		in_pond += 1 if waters.area_at(Vector2(c * 16) + Vector2(8, 8)).kind != WaterAreaData.Kind.RIVER else 0
	_check(rivers.tiles.size() > 20000 and in_town == 0 and in_pond == 0, "three rivers, none through the town or a pond (%d tiles)" % rivers.tiles.size())
	var counts := waters.body_depth_counts(waters.body_at(rivers.nearest(Vector2(84, 100) * 16, 200.0)))
	_check(counts[0] > 1000 and counts[1] > 1000 and counts[2] > 1000, "shallow, medium and deep water (%s)" % counts)
	var shallow := 0
	for f in RiverMap.fords:
		var ok := WildsGen.RECT.grow(-8).has_point(Vector2i(f["at"]))
		var across: Vector2 = RiverMap.at(f["at"])["flow"]
		for i in range(-10, 11):
			var at: Vector2 = ((f["at"] as Vector2) + across.orthogonal() * i) * 16.0
			ok = ok and (not waters.can_float(at) or waters.depth_at(at) == WaterAreaData.Depth.SHALLOW)
		shallow += 1 if ok else 0
	_check(RiverMap.fords.size() >= 12 and shallow >= RiverMap.fords.size() - 4, "fords one can walk through (%d of %d)" % [shallow, RiverMap.fords.size()])
	# from the west bank into it
	player.set_combat_stance(false, false)
	var y := 101.5
	var x := 84.0
	while waters.can_float(Vector2(x, y) * 16.0):
		x -= 0.25
	player.global_position = Vector2(x - 0.6, y) * 16.0
	player.reset_physics_interpolation()
	player.stamina = player.max_stamina
	player.mana = player.max_mana
	Wilds.of(self).settle()
	for i in 4:
		await physics_frame
	var seen := {}
	player.wading.soaking.amount = 0.0
	player.wading.soaking.line = 0.0
	Input.action_press(&"move_right")
	for i in 900:
		await physics_frame
		seen[player.wading.state] = true
		if player.wading.state == Wading.WADING and not seen.has(Wading.SWIMMING):
			seen["legs"] = Vector2(player.wading.soaking.amount, player.wading.soaking.line)
		if player.wading.state == Wading.SWIMMING and not player.wading.deep and player.velocity.length() > 5.0:
			seen["swum"] = maxf(seen.get("swum", 0.0), player.velocity.length())
		if player.wading.deep and player.lift < -8.0:
			seen["deep"] = int(seen.get("deep", 0)) + 1
			if seen["deep"] > 40:
				seen["deep_speed"] = player.velocity.length()
				break
		if player.wading.state == Wading.WADING and not seen.has("slow") and player.velocity.length() > 20.0:
			seen["slow"] = player.velocity.length() < player.max_speed * 0.9
	Input.action_release(&"move_right")
	_check(seen.has(Wading.WADING) and seen.get("slow", false), "he wades through the shallows, slower")
	_check(player.is_swimming() and player.lift < -8.0 and player.rig.held_light() == null, "further out he swims, sunk to the shoulders")
	_check(player.wading.deep and float(seen.get("deep_speed", 99.0)) < float(seen.get("swum", 0.0)), "the deep he swims too, slower (%.0f, else %.0f)" % [seen.get("deep_speed", 99.0), seen.get("swum", 0.0)])
	var soaking := player.wading.soaking
	_check(seen.get("legs", Vector2.ONE) == Vector2.ZERO, "wading leaves him dry")
	_check(player.get_node_or_null(^"WaterCover") == null and player.wading.waterline() > 10.0, "what is under water isn't drawn, and nothing is painted over it (%d px)" % player.wading.waterline())
	_check(soaking.amount > 0.9 and soaking.line > 30.0 and player.sprite.material == soaking._mat, "swimming soaks him through (%.2f)" % soaking.amount)
	_check(player.stamina == player.max_stamina, "swimming takes no stamina: only running does")
	player.set_combat_stance(true, false)
	_check(not player.combat_stance and not player.use_held_item(player.global_position + Vector2(20, 0)) and not player.combat_input(&"light") and not player.dash(Vector2.RIGHT), "no fighting, no tools, no dash while he swims")
	var before := player.global_position
	for i in 60:
		await physics_frame
	var flow := rivers.flow_at(before)
	_check(flow.length() > 2.0 and (player.global_position - before).dot(flow) > 0.0 and player.global_position.distance_to(before) > 2.0, "the current carries him down (%s)" % (player.global_position - before))
	Rivers.rules.float_stamina = 1.5 # (were it to cost strength again)
	Rivers.rules.swim_stamina = 5.0
	player.stamina = 0.0
	player.wading.tired = Rivers.rules.drown_after
	var health := player.health
	for i in 30:
		await physics_frame
	_check(player.health < health, "without strength the water gets the better of him")
	Rivers.rules.float_stamina = 0.0
	Rivers.rules.swim_stamina = 0.0
	player.health = player.max_health
	player.stamina = player.max_stamina
	player.mana = player.max_mana
	Input.action_press(&"move_left")
	for i in 900:
		await physics_frame
		if player.wading.state == Wading.DRY:
			break
	Input.action_release(&"move_left")
	for i in 20:
		await physics_frame
		await process_frame
	_check(player.wading.state == Wading.DRY and is_zero_approx(player.lift), "back on the bank he stands as before")
	var drenched := soaking.amount
	soaking._process(5.0)
	_check(soaking.amount < drenched and soaking.amount > 0.3, "he dries bit by bit (%.2f, %.2f)" % [drenched, soaking.amount])
	for i in 30:
		soaking._process(10.0)
	_check(soaking.amount == 0.0 and player.sprite.material == null, "until he is dry")
	var winds: Array[float] = []
	for speed: float in [player.max_speed, player.max_speed * player.sprint_multiplier, 230.0]: # walking, running, a gallop
		soaking._was = player.global_position + Vector2(speed * 0.5, 0)
		soaking._feel(0.5)
		winds.append(soaking.wind)
	_check(winds[0] == 1.0 and winds[1] > 2.0 and winds[2] > winds[1], "running dries him faster, a fast mount more still (%s)" % [winds])
	# shut in by walls that weren't there before: he gets out of them
	var back := player.global_position
	var walls := StaticBody2D.new()
	for side: Vector2 in [Vector2(-12, 0), Vector2(12, 0), Vector2(0, -10), Vector2(0, 8)]:
		var box := CollisionShape2D.new()
		var form := RectangleShape2D.new()
		form.size = Vector2(12, 32) if side.x != 0.0 else Vector2(32, 12)
		box.shape = form
		box.position = side + Vector2(0, -1)
		walls.add_child(box)
	walls.position = back
	player.get_parent().add_child(walls)
	for i in 3:
		await physics_frame
	_check(player.is_stuck(), "walls on every side")
	Input.action_press(&"move_left")
	for i in 80:
		await physics_frame
	Input.action_release(&"move_left")
	_check(not player.is_stuck() and player.global_position.distance_to(back) > 12.0, "he pushes, and gets out (%s)" % (player.global_position - back))
	walls.queue_free()
	player.global_position = back
	player.reset_physics_interpolation()
	await _test_chat(player)
	await _test_pings(player)
	await _test_leaving(player)
	# running through the shallows (into them and back out)
	soaking.amount = 0.0
	var ran := 0.0
	var foam := 0
	for go: StringName in [&"move_right", &"move_left"]:
		Input.action_press(&"sprint")
		Input.action_press(go)
		for i in 60:
			await physics_frame
			if player.wading.state == Wading.WADING:
				ran = maxf(ran, player.velocity.length())
				if player.wading._pace > Wading.RUN:
					foam += 1
			elif player.wading.state == Wading.SWIMMING:
				break
		Input.action_release(go)
		Input.action_release(&"sprint")
	_check(ran > player.max_speed * 1.05 and foam > 0, "he can run through shallow water, and it splashes (%.0f px/s)" % ran)
	player.global_position = Vector2(x - 1.6, y) * 16.0
	player.reset_physics_interpolation()
	player.stamina = player.max_stamina
	player.mana = player.max_mana
	soaking.amount = 0.0
	for i in 20:
		await physics_frame
	await _river_life(rivers, waters)
	# the town's bridge, and one of his own
	Bridge.raise_first(home) # (the starter pieces are off up to here)
	for i in 3:
		await physics_frame
	var mid := Vector2i(84, 110)
	_check(home.is_bridge(mid) and player.wading.depth_at(Vector2(mid * 16) + Vector2(8, 8)) == Wading.DRY and not _solid(Vector2(mid * 16) + Vector2(8, 8)), "a bridge carries the west road over it")
	var grid := get_first_node_in_group(&"settlement").find_children("*", "TownGrid", true, false)[0] as TownGrid
	grid._dirty = true
	for i in 480:
		await physics_frame
	var way := grid._grid.get_point_path(Vector2i(96, 110), Vector2i(74, 110))
	var wet := 0
	for at in way:
		wet += 1 if waters.can_float(at) and not home.is_bridge(Home.tile_at(at)) else 0
	_check(way.size() > 10 and wet == 0, "the townsfolk's way west goes over the bridge, never through water (%d steps)" % way.size())
	var spot := Vector2i(floori(x) + 1, floori(y))
	while not waters.can_float(Vector2(spot * 16) + Vector2(8, 8)):
		spot.x += 1
	player.global_position = Vector2(spot * 16) + Vector2(-18, 8)
	inv.add(load("res://data/items/home_bridge_deck.tres"), 8)
	var deck := home.kind(&"bridge_deck")
	_check(home.why_not(deck, spot + Vector2i(3, 0)) == "START AT THE BANK" and home.why_not(deck, spot + Vector2i(-6, 0)) == "NEEDS WATER", "a deck starts at a bank")
	_check(home.build(&"bridge_deck", spot) and home.build(&"bridge_deck", spot + Vector2i(1, 0)) and home.build(&"bridge_deck", spot + Vector2i(2, 0)), "tile by tile it grows over the water")
	var jetty := Vector2((spot + Vector2i(2, 0)) * 16) + Vector2(8, 8)
	await physics_frame
	await physics_frame
	_check(player.wading.depth_at(jetty) == Wading.DRY and not _solid(jetty), "one can stand on it")
	home.take_away(Vector3i(spot.x + 2, spot.y, Furnishing.Layer.FLOOR))
	await physics_frame
	await physics_frame
	_check(player.wading.depth_at(jetty) != Wading.DRY and _solid(jetty), "taken away, there is water again")
	home.take_away(Vector3i(spot.x + 1, spot.y, Furnishing.Layer.FLOOR))
	home.take_away(Vector3i(spot.x, spot.y, Furnishing.Layer.FLOOR))
	# a boat of his own
	var boats := get_first_node_in_group(&"boats") as Boats
	var slot := inv.selected
	var kept := inv.slots[0].item
	var kept_n := inv.slots[0].count
	inv.slots[0].item = null
	inv.slots[0].count = 0
	inv.put(0, load(Boats.ITEM), 1)
	inv.select(0)
	var water := Vector2(84.5, 103.0) * 16.0
	player.global_position = water + Vector2(-50, 0)
	_check(boats.plan_at(player.global_position + Vector2(-40, 0))["why"] == "NEEDS WATER" and boats.plan_at(water)["why"] == "", "a boat goes on water only")
	_check(player.click_world(water) and inv.slots[0].is_empty() and get_nodes_in_group(&"boat").size() == 2, "a click launches it")
	inv.put(0, kept, kept_n)
	inv.select(slot)
	var boat: Boat = null
	for b: Boat in get_nodes_in_group(&"boat"):
		boat = b if b.id != 0 else boat
	await physics_frame
	_check(boat.board(player) and not player.is_swimming(), "he boards it")
	var from := boat.global_position
	for i in 60:
		await physics_frame
	_check(boat.global_position.distance_to(from) > 3.0 and (boat.global_position - from).dot(rivers.flow_at(from)) > 0.0, "the current takes the boat along (%s)" % (boat.global_position - from))
	var over_deep := false
	Input.action_press(&"move_down")
	for i in 420:
		await physics_frame
		over_deep = over_deep or waters.depth_at(boat.global_position) == WaterAreaData.Depth.DEEP
	Input.action_release(&"move_down")
	_check(over_deep and boat.global_position.y > 113.0 * 16.0 and boat.fits(boat.global_position), "it rows over the deep and under the bridge, never on land (%s)" % (boat.global_position / 16.0))
	var landed := boat.go_ashore()
	for i in 40:
		if landed:
			break
		Input.action_press(&"move_right")
		for k in 12:
			await physics_frame
		Input.action_release(&"move_right")
		landed = boat.go_ashore()
	_check(landed and not waters.can_float(player.global_position), "he goes ashore")
	var lies := boat.global_position
	var state := boats.save_state()
	boats.take_out(boat)
	await process_frame
	boats.load_state(state)
	await process_frame
	boat = Boats.find(self, boat.id if is_instance_valid(boat) else int((state["boats"] as Array).filter(func(r: Array) -> bool: return r[0] != 0)[0][0]))
	_check(boat != null and boat.global_position.distance_to(lies) < 1.0 and get_nodes_in_group(&"boat").size() == 2, "saved and loaded it lies where he left it")
	var axe := load("res://data/items/iron_axe.tres") as ItemData if ResourceLoader.exists("res://data/items/iron_axe.tres") else inv.get_stack(0).item
	for i in 3:
		boats._on_tool(axe, boat.global_position)
	_check(inv.count_of(load(Boats.ITEM)) == 1 and get_nodes_in_group(&"boat").size() == 1, "the axe takes it apart into the bag")
	inv.take(load(Boats.ITEM), 1)
	# life on it
	player.global_position = Vector2(84, 111) * 16.0
	player.snap_camera()
	for i in 240:
		await process_frame
	_check(rivers.leaf_count() > 3, "leaves drift down it (%d)" % rivers.leaf_count())
	_check((get_first_node_in_group(&"minimap") as Minimap).place_name() == "WITHYWATER", "the map names it")
	_check(rivers._sound.playing, "and it is heard")
	player.global_position = was_at
	player.reset_physics_interpolation()
	player.snap_camera()
	Wilds.of(self).settle()
	await physics_frame


## Ponds: water that blocks the way, a muddy shore with reeds, marshwort to pick, lily pads, frogs that
## leap in when startled, dragonflies over the water, and the pond's name on the minimap.
func _pond_checks() -> void:
	var clock := root.get_node("GameClock")
	clock.call(&"set_phase", &"day", 5.0)
	var ponds := get_nodes_in_group(&"pond")
	_check(ponds.size() > 60, "ponds and lakes all over the forest (%d)" % ponds.size())
	ponds = ponds.filter(func(p: Node2D) -> bool: return not Wilds.is_wild(p.global_position))
	_check(ponds.size() == 8, "seven ponds and the lake round the town (%d)" % ponds.size())
	var water := get_first_node_in_group(&"world_water") as TileMapLayer
	var spawner := get_first_node_in_group(&"critter_spawner") as CritterSpawner
	_check(water != null and spawner.is_water((ponds[0] as Node2D).global_position), "pond water on the Water layer")
	var camp := player.respawn_point
	var far_enough := true
	var dry := true
	for p: Node2D in ponds:
		far_enough = far_enough and p.global_position.distance_to(camp) > 25.0 * 16.0
		var q := PhysicsPointQueryParameters2D.new()
		q.position = p.global_position
		q.collision_mask = WaterRules.SOLID
		dry = dry and not player.get_world_2d().direct_space_state.intersect_point(q, 1).is_empty()
	_check(far_enough, "ponds lie away from the camp")
	_check(dry, "the water blocks the way (solid on the world layer)")
	var pond := ponds[0] as Node2D
	var props_in_water := 0
	var herbs: Array[Harvestable] = []
	var reeds := 0
	var lilies := 0
	for chunk in player.get_parent().get_children():
		if not chunk.is_in_group(&"map_chunk"):
			continue
		for n in chunk.get_children():
			var node := n as Node2D
			if node == null:
				continue
			var d := node.global_position.distance_to(pond.global_position)
			if d < 160.0:
				if String(node.name).begins_with("Marshwort"):
					herbs.append(node as Harvestable)
				elif String(node.name).begins_with("Reeds") or String(node.name).begins_with("Cattails"):
					reeds += 1
			if spawner.is_water(node.global_position) and not node.scene_file_path.contains("/reeds_") \
					and not node.scene_file_path.contains("/cattails_"):
				props_in_water += 1
				print("  in the water: ", node.name, node.global_position / 16.0, " bank ", RiverMap.bank(node.global_position / 16.0))
	for n in main.find_child("PondDecor", true, false).get_children():
		if (n as Node2D).global_position.distance_to(pond.global_position) < 160.0:
			lilies += 1
	_check(props_in_water == 0, "no trees or rocks stand in the water (%d)" % props_in_water)
	_check(reeds >= 4 and lilies >= 1 and herbs.size() >= 2,
		"reeds and cattails on the bank, lily pads on the water, marshwort by it (%d reeds, %d pads, %d herbs)" % [reeds, lilies, herbs.size()])
	# picking marshwort
	var marsh := load("res://data/items/marshwort.tres") as ItemData
	_make_room()
	var before := player.inventory.count_of(marsh)
	var herb := herbs[0]
	player.global_position = herb.global_position + Vector2(0, 14)
	player.reset_physics_interpolation()
	player.snap_camera()
	await create_timer(0.3).timeout
	var harvesting := get_first_node_in_group(&"harvesting")
	_check(bool(harvesting.call(&"interact", herb.global_position)), "F picks marshwort")
	await create_timer(1.5).timeout
	_check(player.inventory.count_of(marsh) > before, "it goes into the bag as an ingredient (%d)" % player.inventory.count_of(marsh))
	# the minimap names the pond
	var minimap := main.find_child("Minimap", true, false)
	player.global_position = pond.global_position + Vector2(0, float(pond.get_meta(&"ry")) + 30.0)
	player.reset_physics_interpolation()
	player.snap_camera()
	await create_timer(0.4).timeout
	var label := minimap.get(&"_name_label") as Label
	_check(label != null and label.text == String(pond.get_meta(&"pond_name")),
		"the minimap names the pond (%s)" % (label.text if label else "?"))
	# frogs by the reeds leap into the water; dragonflies over it
	for n in get_nodes_in_group(&"critter"):
		n.free()
	for i in 4:
		spawner.top_up()
	var kinds := _critter_counts()
	_check(int(kinds.get(&"frog", 0)) > 0 and int(kinds.get(&"dragonfly", 0)) > 0,
		"frogs and dragonflies round the pond (%s)" % str(kinds))
	var over_water := true
	for n in get_nodes_in_group(&"critter"):
		var c := n as Critter
		if c.data.kind == &"dragonfly":
			over_water = over_water and (c.global_position.distance_to(pond.global_position) < float(pond.get_meta(&"rx")) + 8.0 or Rivers.of(self).nearest(c.global_position, 24.0) != Vector2.INF)
	_check(over_water, "dragonflies hover over the water")
	for n in get_nodes_in_group(&"critter"):
		n.free()
	var frog_data := load("res://data/critters/frog.tres") as CritterData
	var reed := spawner._random_prop(&"pond", pond.global_position, 200.0)
	var frog := spawner.spawn(frog_data, reed.global_position + Vector2(0, 4))
	await process_frame
	frog.startle_away(frog.global_position + (frog.global_position - pond.global_position).normalized() * 30.0)
	await create_timer(2.2).timeout
	_check(not is_instance_valid(frog), "a startled frog leaps into the pond")
	# moving water and fish swimming under it
	var mat := water.material as ShaderMaterial
	_check(mat != null and mat.shader != null and mat.shader.resource_path.ends_with("pond_water.gdshader"),
		"the pond water is animated (ripple shader)")
	var life := get_first_node_in_group(&"pond_life")
	var fish_data := load("res://data/critters/fish.tres") as CritterData
	var fish: Array[Critter] = []
	for i in 3:
		var at := spawner._over_water(pond.global_position)
		if at != Vector2.INF and spawner.is_water(at):
			fish.append(spawner.spawn(fish_data, at))
	_check(fish.size() > 0 and fish[0].get_parent() == life, "fish swim under the surface (below the lily pads)")
	var starts: Array[Vector2] = []
	for f in fish:
		starts.append(f.global_position)
	var moved := false
	var wet := true
	for tick in 30: # they rest now and then: give them up to 15 s
		await create_timer(0.5).timeout
		for i in fish.size():
			if is_instance_valid(fish[i]):
				moved = moved or fish[i].global_position.distance_to(starts[i]) > 2.0
				wet = wet and spawner.is_water(fish[i].global_position)
		if moved and tick >= 7:
			break
	_check(moved, "the fish swim about")
	_check(wet, "and stay in the water")
	var rings := life.get_child_count()
	spawner.ripple(pond.global_position)
	_check(life.get_child_count() == rings + 1, "a fish rising (or a frog leaping in) rings the surface")
	for f in fish:
		if is_instance_valid(f):
			f.free()


## The footprint trail: he leaves prints as he walks, alternating feet; how they show and fade follows
## the soil (dry faint, light rain moderate, heavy rain clear but washed away, after rain deep and dark
## and lasting, drying soil paler); none in water or tall grass.
func _footprint_checks(weather: Node, puddles: Puddles) -> void:
	var fp := get_first_node_in_group(&"footprints") as Footprints
	_check(fp != null, "the footprint trail is in the world")
	if fp == null:
		return
	var spot := Vector2(154 * 16, 106 * 16) # beaten earth: seven bare tiles in a row with nothing on them
	var bed := get_first_node_in_group(&"world_ground") as TileMapLayer
	for i in 1200:
		var from := Vector2i(130 + i % 30, 95 + i / 30)
		var bare := true
		for x in 7:
			var c := from + Vector2i(x, 0)
			bare = bare and int(Puddles.DIRT_CORNERS[bed.get_cell_atlas_coords(c)]) == 4 and fp.surface_at(Vector2(c * 16) + Vector2(8, 8)) >= 1.0 and not _solid(Vector2(c * 16) + Vector2(8, 8))
		if bare:
			spot = Vector2(from * 16) + Vector2(8, 8)
			break
	player.global_position = spot
	player.reset_physics_interpolation()
	player.snap_camera()
	await physics_frame
	fp.clear()
	await _hold([&"move_right"], 0.7)
	for i in 5:
		await physics_frame
	var feet := {}
	for i in fp.print_count():
		feet[int(fp._prints[i][2])] = true
	_check(fp.print_count() >= 4 and feet.has(0) and feet.has(1) and int(fp.newest()[1]) == 0,
		"walking leaves a trail of prints, left and right, heading his way (%d, heading %d, %d px)" % [fp.print_count(), int(fp.newest()[1]) if fp.print_count() > 0 else -1, player.global_position.x - spot.x])
	var at := spot + Vector2(30, 0)
	puddles.set_wetness(0.95) # (not where a puddle has formed: prints don't show in water)
	for x in 7:
		if not puddles.is_puddle(at):
			break
		at = spot + Vector2(16.0 * x, 0)
	var stats := {}
	for row: Array in [["dry", &"clear", 0.0, 0.0], ["light rain", &"light_rain", 0.45, 0.45],
			["heavy rain", &"heavy_rain", 0.95, 0.95], ["after rain", &"clear", 0.9, 0.95]]:
		weather.set_weather(row[1], true)
		puddles.set_wetness(row[2])
		puddles.dampness = row[3]
		fp.clear()
		fp.stamp(at, 0, 0)
		stats[row[0]] = [fp.newest_alpha(), fp.life_now()]
	var dry: Array = stats["dry"]
	var light: Array = stats["light rain"]
	var heavy: Array = stats["heavy rain"]
	var after: Array = stats["after rain"]
	_check(float(dry[0]) > 0.15 and float(dry[0]) < 0.4, "dry weather: faint prints (%.2f)" % dry[0])
	_check(float(light[0]) > float(dry[0]) + 0.1 and float(light[0]) < float(after[0]),
		"light rain: moderately visible (%.2f)" % light[0])
	_check(float(heavy[0]) > float(light[0]) and float(heavy[1]) < float(dry[1]) * 0.6,
		"heavy rain: clearly visible (%.2f) but washed away soon (%.0f s)" % [heavy[0], heavy[1]])
	_check(float(after[0]) > 0.75 and float(after[1]) > float(dry[1]) * 4.0,
		"after rain: deep, dark and lasting (%.2f, %.0f s)" % [after[0], after[1]])
	_check(fp.print_color().v < fp.dust_color.v - 0.01, "wet prints are darker mud")
	var was := fp.newest_alpha()
	puddles.set_wetness(0.0)
	puddles.dampness = 0.3
	_check(fp.newest_alpha() < was * 0.8, "drying soil: the same prints grow paler (%.2f -> %.2f)" % [was, fp.newest_alpha()])
	weather.set_weather(&"heavy_rain", true)
	fp.advance(float(heavy[1]) * 1.2)
	_check(fp.print_count() == 0, "a heavy rain washes the old prints away")
	weather.set_weather(&"clear", true)
	puddles.set_wetness(0.0)
	puddles.dampness = 0.0
	var waters := get_first_node_in_group(&"fishing_waters") as FishingWaters
	var lake := waters.body_marker(waters.body_by_name("DUSKMERE LAKE")).global_position
	var grass := get_first_node_in_group(&"tall_grass") as TallGrass
	var meadow := grass.meadow_spot(2000.0, spot)
	_check(not fp.stamp(lake, 0, 0) and (meadow == Vector2.INF or not fp.stamp(meadow, 0, 0)),
		"no prints on water or in tall grass")
	fp.clear()


## The rowboat on Duskmere Lake: deep water can only be fished from it; F boards it from the bank,
## WASD rows it over the water only, no dash or combat stance aboard, F takes him ashore (not out in
## the middle), and knocked out aboard it drifts back to its mooring.
func _boat_checks(waters: FishingWaters, lake: int, fishing: FishingController, stand: Vector2) -> void:
	var boat := get_first_node_in_group(&"boat") as Boat
	_check(boat != null and waters.body_at(boat.global_position) == lake and boat.fits(boat.global_position),
		"a rowboat is moored on Duskmere Lake")
	if boat == null:
		return
	var centre := waters.body_marker(lake).global_position
	var deep := Vector2.INF # a spot out in the deep where the boat floats, with deep water 50 px east
	for y in range(-48, 49, 8):
		for x in range(-120, 121, 8):
			var at := centre + Vector2(x, y)
			if deep == Vector2.INF and waters.depth_at(at) == WaterAreaData.Depth.DEEP and boat.fits(at) \
					and waters.depth_at(at + Vector2(50, 0)) == WaterAreaData.Depth.DEEP:
				deep = at
	_check(deep != Vector2.INF, "the lake has deep water room for the boat")
	# from the bank: deep water is out of bounds (a bank spot within the rod's reach of deep water)
	var deep_from_bank := Vector2.INF
	var bank := Vector2.INF
	for y in range(-64, 65, 8):
		for x in range(-140, 141, 8):
			var at := centre + Vector2(x, y)
			if bank != Vector2.INF or not waters.can_float(at) or waters.depth_at(at) != WaterAreaData.Depth.DEEP:
				continue
			for k in 16:
				var dir := Vector2.from_angle(k * TAU / 16.0)
				var r := 0.0
				while waters.can_float(at + dir * r) and r < 120.0:
					r += 2.0
				if bank == Vector2.INF and r + 8.0 <= fishing.rod().max_cast - 4.0:
					bank = at + dir * (r + 8.0)
					deep_from_bank = at
	_check(bank != Vector2.INF, "a bank spot within the rod's reach of deep water")
	if bank != Vector2.INF:
		player.global_position = bank
		player.reset_physics_interpolation()
		await physics_frame
		_check(fishing.check_cast(deep_from_bank) == "NEED A BOAT",
			"from the bank a cast into deep water is refused: %s" % fishing.check_cast(deep_from_bank))
	# board
	var land := boat.landing_spot()
	_check(land != Vector2.INF and not waters.can_float(land), "there is dry bank beside the moored boat")
	player.global_position = land
	player.reset_physics_interpolation()
	await physics_frame
	_check(boat.interact(Vector2.ZERO) and player.in_boat() and boat.is_boarded()
		and player.global_position.distance_to(boat.global_position + Boat.SEAT) < 0.5, "F beside the boat boards it")
	# row out
	var moored := boat.global_position
	await _hold([&"move_right"], 1.2)
	for i in 20:
		await physics_frame
	_check(boat.global_position.distance_to(moored) > 30.0 and boat.strokes > 0 and boat.fits(boat.global_position)
		and player.global_position.distance_to(boat.global_position + Boat.SEAT) < 1.0,
		"WASD rows the boat out onto the lake (%d px, %d strokes), with him in it" % [roundi(boat.global_position.distance_to(moored)), boat.strokes])
	await _hold([&"move_left"], 2.5) # back toward the bank and on into it
	for i in 20:
		await physics_frame
	_check(boat.fits(boat.global_position) and waters.can_float(player.global_position),
		"the boat stays on the water (it can't be rowed onto the bank)")
	_check(not player.dash(Vector2.RIGHT), "no dashing in the boat")
	player.set_combat_stance(true, false)
	_check(not player.combat_stance, "no combat stance in the boat")
	# out to the deep: a deep cast is fine from the boat
	boat.global_position = deep
	boat.reset_physics_interpolation()
	await physics_frame
	await physics_frame
	_check(player.global_position.distance_to(deep + Boat.SEAT) < 1.0, "he goes where the boat goes")
	_check(fishing.check_cast(deep + Vector2(50, 0)) == "", "from the boat deep water can be fished: '%s'" % fishing.check_cast(deep + Vector2(50, 0)))
	_check(not boat.interact(Vector2.ZERO) and player.in_boat(), "out in the middle there is no place to land")
	# back to the mooring and ashore
	boat.global_position = moored
	boat.reset_physics_interpolation()
	await physics_frame
	await physics_frame
	_check(boat.interact(Vector2.ZERO) and not player.in_boat() and not boat.is_boarded()
		and not waters.can_float(player.global_position), "F by the bank takes him ashore")
	# knocked out aboard: it drifts home
	boat.interact(Vector2.ZERO)
	boat.global_position = deep
	boat.reset_physics_interpolation()
	await physics_frame
	player._knock_out()
	var waited := 0.0
	while player.is_knocked_out() and waited < player.knockout_time + 1.0:
		await physics_frame
		waited += 1.0 / 60.0
	await physics_frame
	_check(not player.in_boat() and boat.global_position.distance_to(boat.home) < 0.5 and not boat.is_boarded(),
		"knocked out aboard, he wakes at camp and the boat drifts back to its mooring")
	player.global_position = stand
	player.snap_camera()
	player.reset_physics_interpolation()
	await physics_frame


func _critter_counts() -> Dictionary:
	var d := {}
	for n in get_nodes_in_group(&"critter"):
		var c := n as Critter
		if c.state != Critter.State.LEAVE:
			d[c.data.id] = int(d.get(c.data.id, 0)) + 1
	return d


func _has_mouse(action: StringName, button: MouseButton) -> bool:
	for ev in InputMap.action_get_events(action):
		if ev is InputEventMouseButton and (ev as InputEventMouseButton).button_index == button:
			return true
	return false


func _has_key(action: StringName, key: Key) -> bool:
	for ev in InputMap.action_get_events(action):
		if ev is InputEventKey and (ev as InputEventKey).physical_keycode == key:
			return true
	return false


func _hold(actions: Array[StringName], seconds: float) -> void:
	for a in actions:
		Input.action_press(a)
	await create_timer(seconds).timeout
	for a in actions:
		Input.action_release(a)


## Crushing Slash, the finisher of shield, shield, sword (HHL), against a Standard (no armor) and an Armored dummy:
## its place in the combos, damage and poise by the shared formula, the armor it takes (after its own hit, 5 s,
## refreshed, never stacked, given back), the focused arc, timing and the way back to guard.
func _crushing_slash_checks(start: Vector2, spawner: MonsterSpawner, root_data: MonsterData, shield: ItemData,
		sword: ItemData, ahead: Vector2) -> void:
	var crush := load("res://data/attacks/crushing_slash.tres") as AttackData
	var cut := load("res://data/attacks/sword_heavy_1.tres") as AttackData
	var slam := load("res://data/attacks/shield_slam.tres") as AttackData
	var bash := load("res://data/attacks/shield_bash.tres") as AttackData
	var status := load("res://data/status/sundered_armor.tres") as StatusEffectData
	var wc := player.weapon_class()
	# 1, 2: the combos.
	var third := {}
	for seq: String in wc.reserved_sequences:
		var tracker := ComboTracker.new(wc)
		var last: AttackData
		for l in seq:
			last = tracker.advance(&"light" if l == "L" else &"heavy")["attack"]
			tracker.attack_finished()
		third[seq] = last.id
	_check(third["HHL"] == &"crushing_slash" and third["HHH"] == &"shield_slam", "shield, shield, sword ends in the Crushing Slash; three shield blows in the Shield Slam")
	_check(third["HLL"] == &"crescent_slash" and ["LLL", "LHL"].all(func(q: String) -> bool: return third[q] == &"sword_heavy_1")
		and ["LLH", "LHH"].all(func(q: String) -> bool: return third[q] == &"shield_bash") and third["HLH"] == &"shield_sweep", "shield, sword, shield in the Shield Sweep, shield, sword, sword in the Crescent Slash; the other four combos are as they were (%s)" % str(third))
	# 12: the clip.
	var frames := player.sprite.sprite_frames
	var whole := true
	for f: String in ["south", "south_east", "east", "north_east", "north", "north_west", "west", "south_west"]:
		var anim := StringName("crushing_slash_" + f)
		whole = whole and frames.has_animation(anim) and frames.get_frame_count(anim) == 15 and player.can_play(anim) \
			and player.rig.data.has_held_pose(anim) and player.rig.data.frames[String(anim)].size() == 15 \
			and player.rig.data.joints(anim, 14)[4].distance_to(player.rig.data.joints(StringName("sword_heavy_1_" + f), 13)[4]) < 3.0
	_check(whole, "drawn in all 8 directions, 15 frames, sword and shield in hand, ending on the guard")
	var secs := player._frames_seconds(&"crushing_slash_east", 0, 14) / crush.speed_scale
	var up := player._frames_seconds(&"crushing_slash_east", 0, 6) / crush.speed_scale
	_check(secs >= 0.6 and secs <= 0.76 and up > 0.24, "it takes %.2f s (0.60-0.76), %.2f s of it winding up" % [secs, up])
	_check(crush.hit_frames.size() == 1 and &"impact" in crush.events.get(crush.hit_frames[0], []) and crush.sound == &"crushing_slash"
		and crush.trail_frames.x < crush.hit_frames[0] and crush.trail_frames.y >= crush.hit_frames[0]
		and ResourceLoader.exists("res://assets/audio/sfx/crushing_slash.tres"), "one hit; sound, trail and sparks on its frame")

	var standard := root_data.duplicate() as MonsterData
	standard.max_health = 9999.0
	standard.max_poise = 500.0
	standard.multipliers = {}
	standard.armor = 0.0
	var armored := standard.duplicate() as MonsterData
	armored.armor = 20.0
	var from := Vector2(-10, 0)
	var make := func(d: MonsterData, at: Vector2) -> Monster:
		var m := spawner.spawn(d, at)
		m.set_physics_process(false)
		return m
	var std: Monster = make.call(standard, start + Vector2(220, 0))
	var arm: Monster = make.call(armored, start + Vector2(220, 40))
	await process_frame
	# 3, 4: damage and poise.
	var plain := DamageCalc.resolve(crush, sword, std.defense())
	_check(is_equal_approx(plain.health_damage, sword.base_damage * 1.6) and plain.by_type.keys() == [&"slash"], "Standard dummy: 1.6x the sword, slashing (%.1f)" % plain.health_damage)
	var hit := DamageCalc.resolve(crush, sword, arm.defense())
	_check(is_equal_approx(hit.health_damage, sword.base_damage * 1.6 * 20.0 / 40.0), "Armored dummy (armor 20): half of it (%.1f)" % hit.health_damage)
	_check(is_equal_approx(hit.poise_damage, crush.poise_damage * (1.0 - armored.poise_resistance)) and crush.poise_damage > cut.poise_damage * 1.5
		and crush.poise_damage < slam.poise_damage, "high poise damage (%.0f: heavy cut %.0f, Shield Slam %.0f)" % [crush.poise_damage, cut.poise_damage, slam.poise_damage])
	# 6: its own hit gains nothing.
	var before := DamageCalc.resolve(cut, sword, arm.defense()).health_damage
	var before_blunt := DamageCalc.resolve(bash, shield, arm.defense()).health_damage
	var hp := arm.health
	AttackResolver.hit(arm, crush, sword, null, arm.global_position + from)
	_check(is_equal_approx(hp - arm.health, hit.health_damage), "the slash itself still meets the whole armor (%.1f)" % (hp - arm.health))
	_check(arm.statuses.has(&"sundered_armor") and is_equal_approx(arm.defense().effective_armor(), 16.0) and arm.is_weakened(), "then 20%% of the armor is gone, and shown (20 -> %.0f)" % arm.defense().effective_armor())
	# 7, 8: whatever follows does.
	var after := DamageCalc.resolve(cut, sword, arm.defense()).health_damage
	var ratio := (20.0 / (20.0 + 16.0 * (1.0 - cut.armor_penetration))) / (20.0 / (20.0 + 20.0 * (1.0 - cut.armor_penetration)))
	_check(is_equal_approx(after / before, ratio) and DamageCalc.resolve(bash, shield, arm.defense()).health_damage > before_blunt, "every later physical blow bites deeper, as the formula says (%.2f -> %.2f)" % [before, after])
	var fire := DamageCalc.mitigate({&"fire": 10.0}, arm.defense())
	_check(is_equal_approx(fire[&"fire"], 10.0), "fire never minded armor")
	# 10: again: refreshed, not stacked.
	arm.statuses.tick(3.0)
	AttackResolver.hit(arm, crush, sword, null, arm.global_position + from)
	_check(arm.statuses.stacks(&"sundered_armor") == 1 and is_equal_approx(arm.defense().armor_weakened, 0.2)
		and is_equal_approx(arm.statuses.time_left(&"sundered_armor"), status.duration) and is_equal_approx(status.duration, 5.0), "a second one starts the 5 s anew and doesn't stack")
	# 9, 11: over after 5 s.
	arm.statuses.tick(4.9)
	var still := arm.statuses.has(&"sundered_armor")
	arm.statuses.tick(0.15)
	_check(still and not arm.statuses.has(&"sundered_armor") and is_equal_approx(arm.defense().effective_armor(), 20.0)
		and is_equal_approx(DamageCalc.resolve(cut, sword, arm.defense()).health_damage, before), "after 5 s its armor is whole again")
	arm.statuses.resistances = {&"sundered_armor": 1.0}
	AttackResolver.hit(arm, crush, sword, null, arm.global_position + from)
	_check(not arm.statuses.has(&"sundered_armor"), "an immune foe keeps its armor")
	std.take_hit(99999.0, player.global_position)
	arm.take_hit(99999.0, player.global_position)

	# 5: a focused arc in front.
	var center := start + Vector2(0, -6)
	var got := {}
	var probes := {"front": Vector2(24, 4), "diagonal": Vector2(16, 16), "beside": Vector2(0, 34), "behind": Vector2(-26, 0), "far": Vector2(60, 0)}
	for key: String in probes:
		var m: Monster = make.call(standard, center + probes[key])
		await physics_frame
		got[key] = m in AttackResolver.targets(get_root().get_tree(), crush, center, Vector2.RIGHT)
		m.take_hit(99999.0, player.global_position)
		await process_frame
	_check(got["front"] and got["diagonal"] and not got["beside"] and not got["behind"] and not got["far"] and crush.arc_degrees < cut.arc_degrees,
		"only what stands before him is hit (%s)" % str(got))

	# 13-15: the live combo.
	player.global_position = start
	player.reset_physics_interpolation()
	player.stamina = player.max_stamina
	player.mana = player.max_mana
	player.combo.reset()
	await create_timer(0.3).timeout
	var target: Monster = make.call(armored, start + Vector2(20, -2))
	await physics_frame
	var started: Array = []
	var seen: Array = []
	var struck_at := [-1]
	var on_start := func(a: AttackData, _s: String) -> void: started.append(a.id)
	var on_struck := func(k: int) -> void:
		if player.current_attack() == crush:
			seen.append(k)
			struck_at[0] = player.sprite.frame
			struck_at.append(player.sprite.speed_scale)
	player.attack_started.connect(on_start)
	player.struck.connect(on_struck)
	for i in 3:
		var waited := 0.0
		while player.is_attacking() and player.sprite.frame < player.current_attack().buffer_from_frame and waited < 2.0:
			await create_timer(0.02).timeout
			waited += 0.02
		player.combat_input(&"heavy" if i < 2 else &"light", ahead)
		waited = 0.0
		while started.size() < i + 1 and waited < 2.0:
			await create_timer(0.02).timeout
			waited += 0.02
	_check(started == [&"shield_bash", &"shield_swipe", &"crushing_slash"], "right, right, left: bash, swipe, Crushing Slash (%s)" % str(started))
	player.combat_input(&"light", ahead) # too early: not remembered
	var left := 3.0
	while player.is_attacking() and left > 0.0:
		await create_timer(0.02).timeout
		left -= 0.02
	await create_timer(0.1).timeout
	player.attack_started.disconnect(on_start)
	player.struck.disconnect(on_struck)
	_check(seen == [1] and struck_at[0] == crush.hit_frames[0] and struck_at[1] == 0.0, "it strikes once, on its impact frame, and the blow holds for a moment")
	_check(target.statuses.has(&"sundered_armor"), "the foe's armor is split")
	_check(started.size() == 3 and not player.is_attacking() and player.combo_sequence() == "" and player.combat_stance
		and String(player.sprite.animation).begins_with("combat_idle"), "clicks in the wind-up are ignored; then he is back on guard, the combo over")
	target.take_hit(99999.0, player.global_position)
	# 14: Shift and Space cut it short, as any attack.
	player.stamina = player.max_stamina
	player.mana = player.max_mana
	player._dash_cooldown_left = 0.0
	player.combo.reset()
	for i in 2:
		player.combo.advance(&"heavy")
		player.combo.attack_finished()
	player.combat_input(&"light", ahead)
	await create_timer(0.05).timeout
	var on := player.current_attack() == crush
	_check(on and player.dash(Vector2.DOWN) and not player.is_attacking(), "a dash cancels it")
	await create_timer(0.6).timeout
	player._dash_cooldown_left = 0.0


## The storm knight's gear: a lightning sword and shield and a closed suit, drawn in every clip he has.
func _storm_gear_checks() -> void:
	var eq := player.equipment
	var slots: Array[ItemData.Slot] = [ItemData.Slot.HEAD, ItemData.Slot.CHEST, ItemData.Slot.LEGS, ItemData.Slot.PRIMARY, ItemData.Slot.SECONDARY]
	var ids: Array[String] = ["storm_helm", "storm_plate", "storm_greaves", "storm_sword", "storm_shield"]
	var before := {}
	for i in ids.size():
		before[slots[i]] = eq.get_item(slots[i])
		var piece := load("res://data/items/%s.tres" % ids[i]) as ItemData
		_check(piece.slot == slots[i] and piece.icon != null and piece.description != "" and Settlement.price(piece.id) > 50
			and player.start_kit.items.has(piece), "the %s is there to put on" % piece.display_name)
		eq.equip(piece)
	var body := player.sprite.sprite_frames
	_check(body.resource_path.ends_with("nobody_frames.tres"), "nothing of him shows under the whole suit")
	var plain := load("res://game/player/peasant_frames.tres") as SpriteFrames
	var guarded := player.combat_stance
	var made := CharacterRig.of(player)
	_check(made != null and player.rig.source == made and made.joints.size() == 18, "the suit hangs on the shared skeleton, and his hands go by it")
	var moves := true
	for clip in plain.get_animation_names():
		var side := SkeletonRig.facing_of(String(clip))
		var bare := String(clip).trim_suffix("_" + side)
		moves = moves and CharacterMoves.has(bare) and is_equal_approx(CharacterMoves.length(bare), plain.get_frame_count(clip))
	_check(moves, "every clip has its smooth moves, as long as its frames")
	var pictures := true
	for set_: String in ["knight_body", "knight", "raven", "sovereign", "furnace", "pyre", "bear", "beetle", "lantern", "lion", "dawn", "grave", "thorn",
		"ivy", "mushroom", "steppe", "jade", "ossuary", "ram", "alchemist", "plague", "toad", "deepsea", "drowned", "turtle", "tide", "pike"]:
		for view: String in made._book(set_)["views"]:
			for piece: String in made._book(set_)["views"][view]:
				pictures = pictures and ResourceLoader.exists("res://assets/art/rig/%s/%s/%s.png" % [set_, view, piece])
	_check(pictures and made._of.size() == 15 - int(not made._book("sovereign")["views"]["south"].has("helm")), "every piece of every set has its picture from every side (%d pieces)" % made._of.size())
	var stand := CharacterMoves.pose("walk", 0.0)
	var mid := CharacterMoves.pose("walk", 2.0)
	_check(stand[CharacterMoves.FOOT_R].y > mid[CharacterMoves.FOOT_R].y + 0.05 and stand[CharacterMoves.FOOT_L].y < stand[CharacterMoves.FOOT_R].y - 0.1, "he steps out when he walks")
	var living := LivingArmor.of(player)
	_check(living != null and is_equal_approx((player.get_node(^"ChestLayer") as Node2D).scale.x, 1.0), "the Sovereign's armor is alive, in the world's own pixels")
	player.set_combat_stance(false, false)
	var cape := RigCape.of(player)
	for way: StringName in [&"south", &"north", &"west"]:
		player.facing = way
		player.sprite.play(StringName("idle_" + way))
		await process_frame
		await process_frame
		_check(cape.piece.visible and (cape.piece.z_index > 0) == (way == &"north"), "the cape hangs behind him (%s)" % way)
	var calm := living.charge
	player.set_combat_stance(true, false)
	await create_timer(0.4).timeout
	_check(living.charge > calm + 0.1, "the armor wakes when he is on guard (%.2f, before %.2f)" % [living.charge, calm])
	player.set_combat_stance(guarded, false)
	eq.equip(load("res://data/items/knight_breastplate.tres"))
	_check(rig_wears(made, "sovereign", "knight", "sovereign") and not living._parts.has(&"plate") and (RigCape.of(player) == null), "sets mix freely: another plate, and its cape is gone")
	eq.equip(load("res://data/items/raven_plate.tres"))
	_check(rig_wears(made, "sovereign", "raven", "sovereign") and RigCape.of(player).from == "raven", "the Raven Mantle brings its own cloak")
	eq.equip(load("res://data/items/storm_plate.tres"))
	eq.unequip(ItemData.Slot.HEAD)
	_check(rig_wears(made, "knight_body", "sovereign", "sovereign") and (made._pieces["helm"] as Sprite2D).z_index > (made._pieces["torso"] as Sprite2D).z_index,
		"without its helm his own head shows over the Sovereign's plate")
	eq.equip(load("res://data/items/storm_helm.tres"))
	_check(int(eq.set_counts().get(&"storm", 0)) == 3 and float(eq.strikes().get(&"lightning", 0.0)) == 2.0, "three pieces: 2 lightning on every hit")
	var stance := player.combat_stance
	player.set_combat_stance(true, false)
	_check(player.rig.main_hand.get_node_or_null(^"Aura") != null and player.rig.off_hand.get_node_or_null(^"Aura") != null, "small bolts play on the sword and the shield")
	var cut := load("res://data/attacks/sword_heavy_1.tres") as AttackData
	var sword := eq.get_item(ItemData.Slot.PRIMARY)
	var old := load("res://data/items/knight_sword.tres") as ItemData
	var hurt := {}
	for foe: String in ["slime", "rootling"]:
		var d := DamageCalc.Defense.new()
		var data := load("res://data/monsters/%s.tres" % foe) as MonsterData
		d.multipliers = data.multipliers
		d.armor = data.armor
		var rng := RandomNumberGenerator.new()
		hurt[foe] = [DamageCalc.resolve(cut, sword, d, 0, 0, rng).health_damage, DamageCalc.resolve(cut, old, d, 0, 0, rng).health_damage]
	_check(hurt["slime"][0] > hurt["slime"][1] and hurt["rootling"][0] < hurt["rootling"][1],
		"the Storm Sword beats the plain one on a slime, not on a rootling (%s)" % str(hurt))
	_check(sword.damage_lines() == PackedStringArray(["6 slash", "3 storm"]), "both kinds of damage are told (%s)" % str(sword.damage_lines()))
	for slot: ItemData.Slot in slots:
		eq.equip(before[slot])
	player.set_combat_stance(stance, false)
	await process_frame
	_check(LivingArmor.of(player) == null and (player.get_node(^"ChestLayer") as Node2D).scale == Vector2.ONE and RigCape.of(player) == null, "no cape, no halo left")
	_check(player.rig.main_hand.get_node_or_null(^"Aura") == null and rig_wears(CharacterRig.of(player), "knight", "knight", "knight"), "taken off, all is as it was")


## The Crushing Slash with a sword of each element: its own attack, the line through the ground, what it leaves on a foe.
func _element_slash_checks(spawner: MonsterSpawner, plain: ItemData, ahead: Vector2) -> void:
	var wc := player.weapon_class()
	_check(ComboTracker.finisher(wc, plain, "HHL").id == &"crushing_slash", "plain steel: the plain Crushing Slash")
	var had := player.equipment.get_item(ItemData.Slot.PRIMARY)
	var leaves := {"furnace": &"burning", "bear": &"chilled", "storm": &"shocked", "beetle": &"off_balance", "lantern": &"", "grave": &"cursed", "thorn": &"deep_wound",
		"ivy": &"root", "jade": &"windswept", "ossuary": &"splintered", "alchemist": &"poisoned", "tide": &"soaked"}
	var at := player.global_position
	for set_: String in leaves:
		var blade := load("res://data/items/%s_sword.tres" % set_) as ItemData
		var element := Elements.of_item(blade)
		var a := ComboTracker.finisher(wc, blade, "HHL")
		_check(a != null and a.look == element and a.field != null and a.animation == &"crushing_slash" and a.damage_scale == wc.finisher_for("HHL").damage_scale
			and a.hit_frames == wc.finisher_for("HHL").hit_frames and ElementSlash.KINDS.has(element), "%s: the same movement and blow (%s)" % [a.display_name, element])
		player.equipment.equip(blade)
		player.health = 50.0
		var foes: Array[Monster] = []
		for off: Vector2 in [Vector2(60, 0), Vector2(60, 45), Vector2(-40, 0)]:
			var d := (load("res://data/monsters/goblin.tres") as MonsterData).duplicate() as MonsterData
			d.max_health = 500.0
			d.max_poise = 500.0
			d.knockback = 0.0
			var m := spawner.spawn(d, at + off)
			m.set_physics_process(false)
			foes.append(m)
		await process_frame
		var fx := ElementSlash.strike(player, a, player.body_position(), Vector2.RIGHT)
		await create_timer(0.6).timeout
		var in_line := 500.0 - foes[0].health
		var wants: StringName = leaves[set_]
		_check(in_line > 2.0 and (foes[0].statuses.has(wants) if wants != &"" else foes[0].state == Monster.State.STUNNED) and foes[2].health == 500.0
			and (foes[1].health < 500.0) == (set_ == "storm"), "%s: it runs on to who is ahead (%.1f), not behind%s" % [a.display_name, in_line, "; it leaps to the next" if set_ == "storm" else ""])
		_check((player.health > 52.5) == (set_ == "thorn"), "%s: health given back only by the thorns (%.1f)" % [a.display_name, player.health])
		_check(foes[0].get_node_or_null("Look_" + element) != null or wants in [&"", &"root"], "%s: it shows on the foe" % a.display_name)
		for m in foes:
			m.queue_free()
		fx._t = 9.0
		await process_frame
		await process_frame
		_check(not is_instance_valid(fx) and get_nodes_in_group(&"element_slash").is_empty(), "and nothing of it stays")
	player.health = player.max_health
	player.equipment.equip(had)


## The Shield Slam with a sword of each element: its own field round him, and what that does.
func _element_slam_checks(spawner: MonsterSpawner, plain: ItemData) -> void:
	var wc := player.weapon_class()
	var base := wc.finisher_for("HHH")
	_check(ComboTracker.finisher(wc, plain, "HHH") == base, "plain steel: the plain Shield Slam")
	var had := player.equipment.get_item(ItemData.Slot.PRIMARY)
	var at := player.global_position
	for set_: String in ["furnace", "bear", "beetle", "lantern", "grave", "thorn", "ivy", "jade", "ossuary", "alchemist", "tide"]:
		var blade := load("res://data/items/%s_sword.tres" % set_) as ItemData
		var element := Elements.of_item(blade)
		var a := ComboTracker.finisher(wc, blade, "HHH")
		_check(a != null and a != base and a.look == element and a.field != null and a.animation == base.animation and a.damage_scale == base.damage_scale and a.reach == base.reach
			and a.hit_frames == base.hit_frames and a.cc_duration == base.cc_duration and a.poise_damage == base.poise_damage, "%s: the same movement, blow and stun" % a.display_name)
		player.equipment.equip(blade)
		player.health = 50.0
		var foes: Array[Monster] = []
		for off: Vector2 in [Vector2(55, 0), Vector2(0, 55), Vector2(-120, 0)]:
			var d := (load("res://data/monsters/goblin.tres") as MonsterData).duplicate() as MonsterData
			d.max_health = 500.0
			d.max_poise = 900.0
			d.knockback = 0.0
			var m := spawner.spawn(d, at + off)
			m.set_physics_process(false)
			foes.append(m)
		await process_frame
		var fx := ElementSlam.strike(player, a, player.body_position())
		_check(fx.is_inside(at + Vector2(55, 0)) and not fx.is_inside(at + Vector2(0, 55)), "%s: the field lies flat on the ground" % a.display_name)
		await create_timer(0.35).timeout
		var first := 500.0 - foes[0].health
		var there := foes[0].global_position
		var marks: bool = {&"fire": foes[0].statuses.has(&"burning"), &"frost": foes[0].state == Monster.State.STUNNED and foes[0].statuses.has(&"chilled"),
			&"earth": foes[0].statuses.has(&"off_balance"), &"holy": true, &"dark": foes[0].statuses.has(&"cursed"),
			&"blood": foes[0].statuses.has(&"deep_wound") and foes[0].statuses.has(&"root"), &"nature": foes[0].statuses.has(&"root"), &"wind": foes[0].statuses.has(&"windswept"),
			&"bone": foes[0].statuses.has(&"splintered"), &"poison": foes[0].statuses.has(&"poisoned"), &"water": foes[0].statuses.has(&"soaked")}[element]
		_check(first > 2.0 and foes[1].health == 500.0 and foes[2].health == 500.0 and marks, "%s: it takes who stands in it (%.1f), and leaves its mark" % [a.display_name, first])
		await create_timer(fx.lasts()).timeout
		_check(fx.strikes == fx.count() and fx.count() == {&"frost": 1, &"dark": 2, &"blood": 2, &"nature": 2, &"bone": 2, &"poison": 4, &"water": 2}.get(element, 3), "%s: %d strikes" % [a.display_name, fx.strikes])
		_check((player.health > 51.5) == (element in [&"holy", &"blood", &"nature"]), "%s: health back only from light and thorns (%.1f)" % [a.display_name, player.health])
		var drawn := there.x - foes[0].global_position.x
		_check((drawn > 8.0) == (element in [&"dark", &"wind"]), "%s: only the shadow and the wind draw them in (%.0f px)" % [a.display_name, drawn])
		for m in foes:
			m.queue_free()
		fx.struck_at = 90.0
		await process_frame
		await process_frame
		_check(get_nodes_in_group(&"element_slam").is_empty(), "and nothing of it stays")
	player.health = player.max_health
	player.equipment.equip(had)


## The Shield Sweep (right, left, right): one great turn that strikes everybody in front of him once, as the shield passes, and throws them back.
func _shield_sweep_checks(spawner: MonsterSpawner, standard: MonsterData, heavy: MonsterData, plain: ItemData) -> void:
	var wc := player.weapon_class()
	var a := wc.finisher_for("HLH")
	var slam := wc.finisher_for("HHH")
	_check(a != null and a.id == &"shield_sweep" and is_equal_approx(a.damage_scale, 0.8) and a.split_for(null).keys() == [&"blunt"] and a.source == AttackData.Source.SECONDARY,
		"Shield Sweep: 0.8x the shield's power, blunt")
	_check(a.arc_degrees * 2.0 >= 180.0 and a.arc_degrees * 2.0 <= 220.0 and a.hit_frames.size() == a.sweep.size() and a.crowd_control == &"" and a.poise_damage >= 26.0, "a wide arc, much poise, no stun")
	var n := player.sprite.sprite_frames.get_frame_count(&"shield_sweep_east")
	var secs := player._frames_seconds(&"shield_sweep_east", 0, n - 1) / a.speed_scale
	_check(secs >= 0.6 and secs <= 0.76 and CharacterMoves.has("shield_sweep"), "it takes %.2f s" % secs)
	var had := player.equipment.get_item(ItemData.Slot.PRIMARY)
	player.equipment.equip(plain)
	var home := player.global_position
	var light := standard.duplicate() as MonsterData
	var weighty := heavy.duplicate() as MonsterData
	var rock := standard.duplicate() as MonsterData
	light.knockback = 120.0
	weighty.knockback = 60.0
	weighty.cc_resistance = 0.5
	rock.knockback = 0.0
	for d: MonsterData in [light, weighty, rock]:
		d.damage = 0.0
		d.max_health = 999.0
	# ahead a light one, a heavy one to his right, a rock and one before a wall to his left, one behind him
	var foes: Array[Monster] = []
	for q: Array in [[light, 0.0], [weighty, 60.0], [rock, -40.0], [light, -85.0], [light, 180.0]]:
		var m := spawner.spawn(q[0], home + Vector2.RIGHT.rotated(deg_to_rad(q[1])) * 30.0)
		foes.append(m)
	var wall := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(80, 10)
	shape.shape = box
	wall.add_child(shape)
	player.get_parent().add_child(wall)
	wall.global_position = home + Vector2(0, -52)
	player.combo.reset()
	for k: StringName in [&"heavy", &"light"]:
		player.combo.advance(k)
		player.combo.attack_finished()
	player.stamina = player.max_stamina
	player.mana = player.max_mana
	var was := foes.map(func(m: Monster) -> Vector2: return m.global_position)
	_check(player.combat_input(&"heavy", home + Vector2(60, -6)) and player.current_attack() == a, "right, left, right: the Shield Sweep")
	var order: Array[int] = []
	var swings := {}
	for i in 5:
		foes[i].damaged.connect(func(_m: Monster, _x: float) -> void:
			order.append(i)
			swings[i] = int(swings.get(i, 0)) + 1)
	var seen := 0
	var head := 200.0
	var turned := false
	while player.is_attacking():
		await physics_frame
		turned = turned or player.facing != &"east"
		for s: ShieldSweep in get_nodes_in_group(&"shield_sweep"):
			seen += 1
			head = minf(head, s.head)
	_check(order == [1, 0, 2, 3], "from his right to his left, each once, and nobody behind him (%s)" % str(order))
	_check(seen > 5 and head < -95.0 and not turned, "the trail follows his arm all the way round (%.0f), and his aim is locked" % head)
	_check(player.combo.sequence == "" and String(player.sprite.animation).begins_with("combat_idle"), "then back on guard, the combo over")
	var step := player.global_position - home
	_check(step.y < -4.0 and step.length() < 16.0, "he steps to his left (%s)" % str(step.round()))
	await create_timer(0.3).timeout
	var thrown := func(i: int) -> float: return ((foes[i].global_position - (was[i] as Vector2)) as Vector2).length()
	_check(thrown.call(0) > 35.0 and (foes[0].global_position - was[0]).normalized().dot(Vector2.RIGHT) > 0.7, "the light one flies away from him (%.0f px)" % thrown.call(0))
	_check(thrown.call(1) < thrown.call(0) * 0.6 and foes[2].global_position.distance_to(was[2]) < 14.0, "a heavy one much less (%.0f px), a rock not (%.0f)" % [thrown.call(1), thrown.call(2)])
	_check(foes[3].global_position.y > wall.global_position.y, "nobody goes through a wall")
	var hurt := 999.0 - foes[0].health
	_check(hurt < 999.0 * 0.01 and a.damage_scale < slam.damage_scale and a.knockback > slam.knockback * 2.0,
		"little harm (%.1f): it makes room, the Shield Slam stuns" % hurt)
	for m in foes:
		m.queue_free()
	# a wall at his left: he can't step through it
	player.global_position = home
	wall.global_position = home + Vector2(0, -14)
	await physics_frame
	await physics_frame
	var near := player.global_position.y
	await create_timer(0.8).timeout # (one of them may just have struck him: he can't swing while he flinches)
	player._reacting = 0.0
	for k: StringName in [&"heavy", &"light"]:
		player.combo.advance(k)
		player.combo.attack_finished()
	player.stamina = player.max_stamina
	player.mana = player.max_mana
	_check(player.combat_input(&"heavy", player.global_position + Vector2(60, -6)), "again, by a wall")
	while player.is_attacking():
		await physics_frame
	_check(player.global_position.y > wall.global_position.y and near - player.global_position.y < 9.0, "a wall stops his step (%.1f px)" % (near - player.global_position.y))
	wall.queue_free()
	player.global_position = home
	# cut short by a dash
	for k: StringName in [&"heavy", &"light"]:
		player.combo.advance(k)
		player.combo.attack_finished()
	player.stamina = player.max_stamina
	player.mana = player.max_mana
	player._dash_cooldown_left = 0.0
	var started := player.combat_input(&"heavy", player.global_position + Vector2(60, -6))
	await create_timer(0.35).timeout
	var going := player.is_attacking()
	var dashed := player.dash(Vector2.DOWN)
	_check(started and going and dashed and not player.is_attacking(), "a dash cuts it short (%s %s %s, stamina %.0f, %s)" % [started, going, dashed, player.stamina, player.sprite.animation])
	await create_timer(0.6).timeout
	player._dash_cooldown_left = 0.0
	# the elements: the same movement, each with its own mark
	for set_: String in ["furnace", "bear", "storm", "beetle", "lantern", "grave", "thorn", "ivy", "jade", "ossuary", "alchemist", "tide"]:
		var blade := load("res://data/items/%s_sword.tres" % set_) as ItemData
		var element := Elements.of_item(blade)
		var e := ComboTracker.finisher(wc, blade, "HLH")
		_check(e != null and e != a and e.look == element and e.animation == a.animation and e.hit_frames == a.hit_frames and e.damage_scale == a.damage_scale and e.callout != a.callout,
			"%s: the same movement and blow" % (e.display_name if e else set_))
		player.equipment.equip(blade)
		player.global_position = home
		player.health = 50.0
		var m := spawner.spawn(light, home + Vector2(30, 0))
		player.combo.weapon = blade
		player.combo.reset()
		for k: StringName in [&"heavy", &"light"]:
			player.combo.advance(k)
			player.combo.attack_finished()
		player.stamina = player.max_stamina
		player.mana = player.max_mana
		player.combat_input(&"heavy", home + Vector2(60, -6))
		var fx: ShieldSweep
		while player.is_attacking():
			await physics_frame
			for s: ShieldSweep in get_nodes_in_group(&"shield_sweep"):
				fx = s if not s.is_over() else fx
		var mark: StringName = {&"fire": &"burning", &"frost": &"chilled", &"lightning": &"shocked", &"earth": &"off_balance", &"dark": &"cursed", &"blood": &"deep_wound",
			&"nature": &"root", &"wind": &"windswept", &"bone": &"splintered", &"poison": &"poisoned", &"water": &"soaked"}.get(element, &"")
		_check(m.health < 999.0 and (mark == &"" or m.statuses.has(mark)) and is_instance_valid(fx) and fx.things == ShieldSweep.THINGS, "%s: it leaves its mark" % e.display_name)
		_check((player.health > 51.0) == (element in [&"holy", &"blood"]), "health back only from light and thorns (%.1f)" % player.health)
		m.queue_free()
	await create_timer(1.6).timeout
	_check(get_nodes_in_group(&"shield_sweep").is_empty(), "and nothing of it stays")
	player.health = player.max_health
	player.equipment.equip(had)
	player.combo.weapon = had
	player.combo.reset()
	player.global_position = home


## Puts the combo at its third blow and strikes it.
func _third_blow(first: Array[StringName], input: StringName, toward: Vector2) -> bool:
	player.combo.weapon_class = player.weapon_class()
	player.combo.weapon = player.equipment.get_item(ItemData.Slot.PRIMARY)
	player.combo.reset()
	for k in first:
		player.combo.advance(k)
		player.combo.attack_finished()
	player.stamina = player.max_stamina
	player.mana = player.max_mana
	player._reacting = 0.0
	return player.combat_input(input, toward)


## The Crescent Slash (right, left, left): one wide cut from his left to his right, much harm to everybody in it, hardly any push; each element does something after it.
func _crescent_slash_checks(spawner: MonsterSpawner, standard: MonsterData, plain: ItemData) -> void:
	var wc := player.weapon_class()
	var a := wc.finisher_for("HLL")
	var sweep := wc.finisher_for("HLH")
	var cut := load("res://data/attacks/sword_heavy_1.tres") as AttackData
	_check(a != null and a.id == &"crescent_slash" and is_equal_approx(a.damage_scale, 1.8) and a.split_for(plain).keys() == [&"slash"] and a.source == AttackData.Source.PRIMARY,
		"Crescent Cleave: 1.8x the sword's power, slash")
	_check(a.arc_degrees * 2.0 >= 180.0 and a.arc_degrees * 2.0 <= 220.0 and a.reach > cut.reach and a.hit_frames.size() == a.sweep.size() and a.crowd_control == &""
		and a.status_effects.is_empty() and a.armor_penetration == 0.0 and a.poise_damage < sweep.poise_damage and a.knockback > 60.0 and a.knockback < sweep.knockback * 0.5, "wide, a little longer than a cut, no stun, no broken armor, a small push")
	var n := player.sprite.sprite_frames.get_frame_count(&"crescent_slash_east")
	var secs := player._frames_seconds(&"crescent_slash_east", 0, n - 1) / a.speed_scale
	_check(secs >= 0.68 and secs <= 0.8 and CharacterMoves.has("crescent_slash"), "it takes %.2f s" % secs)
	var had := player.equipment.get_item(ItemData.Slot.PRIMARY)
	player.equipment.equip(plain)
	var home := player.global_position
	var d := standard.duplicate() as MonsterData
	d.knockback = 120.0
	d.damage = 0.0
	d.max_health = 999.0
	d.max_poise = 900.0
	var foes: Array[Monster] = []
	for q: Array in [[0.0, 30.0], [-75.0, 28.0], [75.0, 28.0], [180.0, 34.0], [0.0, 90.0]]:
		var m := spawner.spawn(d, home + Vector2.RIGHT.rotated(deg_to_rad(q[0])) * float(q[1]))
		m.set_physics_process(false)
		foes.append(m)
	await create_timer(0.1).timeout
	var order: Array[int] = []
	for i in 5:
		foes[i].damaged.connect(func(_m: Monster, _x: float) -> void: order.append(i))
	_check(_third_blow([&"heavy", &"light"], &"light", home + Vector2(60, -6)) and player.current_attack() == a, "right, left, left: the Crescent Slash")
	var head := -200.0
	var turned := false
	var sides := {}
	while player.is_attacking():
		await physics_frame
		turned = turned or player.facing != &"east"
		sides[CharacterRig.of(player)._turned("east")] = true
		for s: CrescentSlash in get_nodes_in_group(&"crescent_slash"):
			head = maxf(head, s.head)
	_check(order == [1, 0, 2], "from his left to his right, each once; nobody behind him or far off (%s)" % str(order))
	_check(head > 100.0 and not turned and sides.has("north_east") and sides.has("south_east"), "the trail goes with the blade to the end (%.0f), his aim is locked, his body turns to both sides (%s)" % [head, str(sides.keys())])
	_check(player.combo.sequence == "" and String(player.sprite.animation).begins_with("combat_idle"), "then back on guard, the combo over")
	var hurt := 999.0 - foes[0].health
	var swept := DamageCalc.resolve(sweep, player.equipment.get_item(ItemData.Slot.SECONDARY), foes[4].defense()).health_damage
	_check(hurt > swept * 2.0 and (player.global_position - home).length() < 12.0, "far more harm than the Shield Sweep (%.1f against %.1f)" % [hurt, swept])
	for m in foes:
		m.queue_free()
	player.global_position = home
	player._dash_cooldown_left = 0.0
	var started := _third_blow([&"heavy", &"light"], &"light", home + Vector2(60, -6))
	await create_timer(0.3).timeout
	var going := player.is_attacking()
	_check(started and going and player.dash(Vector2.DOWN) and not player.is_attacking(), "a dash cuts it short")
	await create_timer(0.7).timeout
	player._dash_cooldown_left = 0.0
	# the elements
	for set_: String in ["furnace", "bear", "storm", "beetle", "lantern", "grave", "thorn", "ivy", "jade", "ossuary", "alchemist", "tide"]:
		var blade := load("res://data/items/%s_sword.tres" % set_) as ItemData
		var element := Elements.of_item(blade)
		var e := ComboTracker.finisher(wc, blade, "HLL")
		_check(e != null and e.look == element and e.field != null and e.animation == a.animation and e.hit_frames == a.hit_frames and e.damage_scale == a.damage_scale, "%s: the same cut" % (e.display_name if e else set_))
		player.equipment.equip(blade)
		player.global_position = home
		player.health = 50.0
		var near := spawner.spawn(d, home + Vector2(28, 0)) # cut
		var far := spawner.spawn(d, home + Vector2(62, 0)) # out of the blade's reach
		for m: Monster in [near, far]:
			m.set_physics_process(false)
		_third_blow([&"heavy", &"light"], &"light", home + Vector2(60, -6))
		var fx: CrescentSlash
		while player.is_attacking():
			await physics_frame
			for s: CrescentSlash in get_nodes_in_group(&"crescent_slash"):
				fx = s
		var mark: StringName = {&"fire": &"burning", &"frost": &"chilled", &"lightning": &"shocked", &"earth": &"off_balance", &"dark": &"cursed", &"blood": &"deep_wound",
			&"nature": &"root", &"wind": &"windswept", &"bone": &"splintered", &"poison": &"poisoned", &"water": &"soaked"}.get(element, &"")
		var marked: bool = mark == &"" or near.statuses.has(mark) # (some wear off soon)
		var want := fx.count() if is_instance_valid(fx) else 0
		var got := 0
		for i in 90:
			await physics_frame
			if is_instance_valid(fx):
				got = fx.strikes
		_check(near.health < 999.0 and marked and want == (2 if element in [&"fire", &"poison"] else 1) and got == want, "%s: its mark, and %d more after it" % [e.display_name, got])
		_check((far.health < 999.0) == (element in [&"earth", &"lightning", &"holy", &"wind", &"water"]), "%s: %s" % [e.display_name, "it reaches the one further off" if far.health < 999.0 else "it stays by the cut"])
		_check((player.health > 51.0) == (element in [&"holy", &"blood"]), "health back only from light and thorns (%.1f)" % player.health)
		near.queue_free()
		far.queue_free()
	await create_timer(1.6).timeout
	_check(get_nodes_in_group(&"crescent_slash").is_empty(), "and nothing of it stays")
	player.health = player.max_health
	player.equipment.equip(had)
	player.combo.weapon = had
	player.combo.reset()
	player.global_position = home


## The action bar: in combat stance its slots turn over to the weapon's skills, on the number keys, without stamina, each with its rest.
func _action_bar_checks(spawner: MonsterSpawner, standard: MonsterData) -> void:
	var bar := get_first_node_in_group(&"hotbar") as Hotbar
	var wc := player.weapon_class()
	wc.finish_by_clicks = false
	_old_clicks(false)
	var had := player.equipment.get_item(ItemData.Slot.PRIMARY)
	var home := player.global_position
	var ahead := home + Vector2(60, -6)
	var press := func(key: Key) -> void:
		var e := InputEventKey.new()
		e.physical_keycode = key
		e.keycode = key
		e.pressed = true
		player._unhandled_input(e)
	player.cancel_attack()
	player._skill_rest.clear()
	player._reacting = 0.0
	player.set_combat_stance(false, false)
	await create_timer(1.0).timeout
	_check(not bar.shows_skills() and bar.turned(0) == 0.0 and bar.turned(9) == 0.0, "at ease the bar holds his things")
	press.call(KEY_3)
	_check(player.inventory.selected == 2 and not player.is_attacking(), "and the keys pick them")
	player.set_combat_stance(true, false)
	await create_timer(0.2).timeout
	_check(bar.shows_skills() and bar.turned(0) > bar.turned(4) and bar.turned(9) == 0.0, "on guard the slots turn over, one after the other")
	await create_timer(0.7).timeout
	_check(bar.turned(9) == 1.0, "till all are round")
	_check(player.skills().map(func(a: AttackData) -> StringName: return a.id).slice(0, 4) == [&"shield_slam", &"crushing_slash", &"crescent_slash", &"execution"], "skills 1 to 4 in their order (5 to 8: tests/skills_test.gd)")
	player.stamina = player.max_stamina
	player.mana = player.max_mana
	press.call(KEY_1)
	_check(player.current_attack() == player.skills()[0] and player.stamina == player.max_stamina and player.inventory.selected == 2, "key 1 is skill 1: no stamina, and his things stay as they are")
	var all_ten := 0.0
	for i in player.skills().size():
		all_ten += player.skill_mana(i)
	_check(player.skills().size() == 8 and player.max_mana >= all_ten, "his mana is enough for all eight skills once (%.0f of %.0f)" % [all_ten, player.max_mana])
	_check(player.mana <= player.max_mana - 19.0 and player.skill_mana(0) == 20.0, "it takes mana (%.0f left)" % player.mana)
	_check(player.skill_rest(0).x > 4.0 and player.skill_rest(1).x == 0.0, "it rests now, the others don't")
	press.call(KEY_4)
	_check(player.current_attack() == player.skills()[0], "the next one waits for it")
	for i in 240:
		await physics_frame
		if player.current_attack() == player.skills()[3]:
			break
	_check(player.current_attack() == player.skills()[3], "and follows by itself")
	while player.is_attacking():
		await physics_frame
	var refused: Array[int] = []
	var hears := func(i: int) -> void: refused.append(i)
	player.skill_refused.connect(hears)
	player._skill_rest["HHH"] = 3.0
	press.call(KEY_1)
	_check(not player.is_attacking() and refused == [0], "a skill that rests can't be used")
	player._skill_rest.clear()
	player.mana = 5.0
	press.call(KEY_1)
	_check(not player.is_attacking() and refused == [0, 0] and bar._short, "nor one he hasn't the mana for")
	await create_timer(0.5).timeout
	_check(player.mana > 7.0 and player.mana < 10.0, "mana comes back by itself (%.1f)" % player.mana)
	player.mana = player.max_mana
	var whole := wc.skills
	_check(Hotbar.skill_in(4) == -1 and Hotbar.skill_in(7) == -1 and Hotbar.skill_in(9) == 7, "a plain plate stands between attacks, movement and strength")
	wc.skills = whole.slice(0, 3)
	press.call(KEY_4)
	_check(not player.is_attacking() and player.inventory.selected == 2, "an empty slot does nothing")
	wc.skills = whole
	player.skill_refused.disconnect(hears)
	# a skill breaks into a plain blow as soon as that has landed
	player.combat_input(&"light", ahead)
	var cut := player.current_attack()
	player.use_skill(2, ahead)
	player.combat_input(&"light", ahead)
	for i in 120:
		await physics_frame
		if player.current_attack() != cut:
			break
	_check(player.current_attack() == player.skills()[2], "a skill comes right after the blow in hand, whatever he clicks")
	while player.is_attacking():
		await physics_frame
	# three clicks are three plain blows
	player.combo.reset()
	var last: AttackData
	for k: StringName in [&"heavy", &"heavy", &"light"]:
		last = player.combo.advance(k)["attack"]
		player.combo.attack_finished()
	_check(last.id == &"quick_thrust", "clicking three times is plain fighting")
	player.combo.reset()
	# rests end by themselves
	player._skill_rest["HHH"] = 0.3
	await create_timer(0.45).timeout
	_check(player.can_use_skill(0), "and after its rest it is there again")
	player._shield_broken = 2.0
	_check(not player.can_use_skill(0) and not player.can_use_skill(4) and (player.skill_rest(3).x > 0.0 or player.can_use_skill(3)), "no shield skills with a broken shield")
	player.restore_shield()
	# the element in the sword
	player.equipment.equip(load("res://data/items/furnace_sword.tres") as ItemData)
	_check(player.skills()[0].look == &"fire" and bar.skill_region(0) != Hotbar.picture_of("HHH", &""), "with another sword the skills and their pictures change")
	player.equipment.equip(had)
	var m := spawner.spawn(standard, home + Vector2(500, 0))
	m.queue_free()
	player.set_combat_stance(false, false)
	await create_timer(1.0).timeout
	_check(bar.turned(0) == 0.0 and bar._get_drag_data(bar.slot_rect(0).get_center()) != null, "weapons away: his things are back")
	player.set_combat_stance(true, false)
	wc.finish_by_clicks = true
	_old_clicks(true)
	player._skill_rest.clear()
	player.global_position = home


## The armoury (F4): every set with its element, put on and off without touching the bag; the elements in a fight.
func _armoury_checks() -> void:
	var a := get_first_node_in_group(&"armoury") as Armoury
	var eq := player.equipment
	var before := {}
	for slot: ItemData.Slot in Equipment.SLOTS:
		before[slot] = eq.get_item(slot)
	var bag := func() -> int:
		var n := 0
		for i in player.inventory.size:
			n += player.inventory.get_stack(i).count if not player.inventory.get_stack(i).is_empty() else 0
		return n
	var carried: int = bag.call()
	_check(Armoury.sets().size() == 26 and Armoury.sets()[0].id == &"knight", "twenty-six suits in the armoury (%d)" % Armoury.sets().size())
	a.toggle()
	await process_frame
	await process_frame
	_check(a.visible and a.is_in_group(&"esc_closes") and a.current().id == &"knight", "it opens on what he wears")
	for i in Armoury.sets().size():
		var s := Armoury.sets()[i]
		a.choose(i)
		a.wear_all()
		await process_frame
		await process_frame
		var whole := Armoury.things(s).size() == 5 and a.wears_all() and Armoury.things(s).all(func(t: ItemData) -> bool: return t.icon != null and t.description != "")
		if s.id == &"knight":
			whole = whole and s.element == &""
		else:
			whole = whole and Elements.of_player(player) == s.element and float(eq.strikes().get(s.element, 0.0)) == 2.0 \
				and s.weapons[0].extra_damage.has(s.element) and s.weapons[0].aura == s.element and Elements.icon(s.element) != null and s.bonus_text.size() == 2
		whole = whole and CharacterRig.of(player).worn[ItemData.Slot.CHEST] == s.pieces[1].suit and a._rig.worn[ItemData.Slot.HEAD] == s.pieces[0].suit
		_check(whole, "%s: five things, worn and shown, element %s" % [s.display_name, s.element])
		if s.id == &"furnace":
			_check(SuitFx.of(player) != null and SuitFx.of(player)._smoke.size() == 2, "the furnace smokes")
	_check(SuitFx.of(player) == null and bag.call() == carried, "nothing of it ends up in the bag (%d, before %d)" % [bag.call(), carried])
	a.wear(a.current().pieces[0])
	_check(eq.get_item(ItemData.Slot.HEAD) == null, "a second click takes it off")
	eq.equip(load("res://data/items/gel_hood.tres"))
	a.wear(a.current().pieces[0])
	_check(bag.call() == carried + 1, "what isn't the armoury's goes to his bag")
	player.inventory.take(load("res://data/items/gel_hood.tres"), 1)
	a.toggle()
	_check(not a.visible, "and it shuts")
	for file in ResourceLoader.list_directory("res://data/monsters/"):
		var m := load("res://data/monsters/" + file) as MonsterData
		_check(m == null or Elements.ALL.all(func(e: StringName) -> bool: return m.multipliers.has(e)), "%s has a number for every element" % file)
	_check(Armoury.best_against(&"holy").size() >= 7 and Armoury.best_against(&"blood").size() >= 3, "light is for the Long Dusk, blood for beasts")
	for slot: ItemData.Slot in before:
		eq.unequip(slot)
		if before[slot]:
			eq.equip(before[slot])
	await process_frame


## Shield Slam, the shield chain's finisher (HHH), against training dummies made from the rootling:
## Standard (no resistances), Heavy (half stun resistance, tough poise), Reactive (caught winding up)
## and a Boss (never stunned). Stun, diminishing returns, poise, boss resistance, combo damage,
## timing, transitions and the hit area's direction.
## The Storm Sword changes the slam: an electric field that slows and strikes three times.
func _storm_slam_checks(spawner: MonsterSpawner, sword: ItemData, ahead: Vector2) -> void:
	var storm := load("res://data/items/storm_sword.tres") as ItemData
	var plain := player.weapon_class().finisher_for("HHH")
	_check(ComboTracker.finisher(player.weapon_class(), sword, "HHH") == plain and ComboTracker.finisher(player.weapon_class(), storm, "HHH").id == &"storm_slam"
		and ComboTracker.finisher(player.weapon_class(), storm, "LLL") == null, "only the Storm Sword changes the slam")
	var before := player.equipment.get_item(ItemData.Slot.PRIMARY)
	player.equipment.equip(storm)
	player.combo.weapon_class = player.weapon_class()
	player.combo.weapon = storm
	player.stamina = player.max_stamina
	player.mana = player.max_mana
	player.combo.reset()
	for i in 2:
		player.combo.advance(&"heavy")
		player.combo.attack_finished()
	var data := (load("res://data/monsters/wolf.tres") as MonsterData).duplicate() as MonsterData
	data.max_health = 400.0
	data.aggro_radius = 0.0
	var near := spawner.spawn(data, player.global_position + Vector2(24, 0))
	var far := spawner.spawn(data, player.global_position + Vector2(120, 0))
	near.set_physics_process(false) # (they stand still and don't bite)
	far.set_physics_process(false)
	player.combat_input(&"heavy", ahead)
	_check(player.current_attack() and player.current_attack().id == &"storm_slam" and player.sprite.animation == &"shield_slam_east", "right click x3 with it: the Storm Slam, with the slam's own movement")
	var field: StormSlam = null
	var waited := 0.0
	while waited < 2.0 and (field == null or field.struck_at < 0.0):
		await create_timer(0.02).timeout
		waited += 0.02
		field = get_first_node_in_group(&"storm_slam") as StormSlam
	_check(field != null and field.struck_at >= 0.0, "a bolt, and the field lies round him")
	if field == null:
		return
	await create_timer(0.35).timeout
	var after_slam := near.health
	_check(near.statuses.has(&"storm_slow") and not far.statuses.has(&"storm_slow") and near.statuses.modifier(&"speed") <= -0.5, "in it they are slow, outside not")
	waited = 0.0
	while is_instance_valid(field) and field.is_alive() and waited < 6.0:
		near.global_position = field.global_position + Vector2(24, 0)
		far.global_position = field.global_position + Vector2(120, 0)
		await create_timer(0.02).timeout
		waited += 0.02
	_check(is_instance_valid(field) and field.strikes == 3 and field.hits == 3, "lightning strikes three times")
	_check(near.health < after_slam - 8.0 and far.health == 400.0, "each time it hurts who is inside (%.1f)" % (after_slam - near.health))
	await create_timer(0.8).timeout
	_check(not near.statuses.has(&"storm_slow"), "then they are free again")
	near.queue_free()
	far.queue_free()
	player.equipment.equip(before)
	player.combo.weapon = before
	waited = 0.0
	while player.is_attacking() and waited < 2.0:
		await create_timer(0.02).timeout
		waited += 0.02


func _shield_slam_checks(start: Vector2, spawner: MonsterSpawner, root_data: MonsterData, shield: ItemData,
		sword: ItemData, ahead: Vector2) -> void:
	var slam := load("res://data/attacks/shield_slam.tres") as AttackData
	var bash := load("res://data/attacks/shield_bash.tres") as AttackData
	var swipe := load("res://data/attacks/shield_swipe.tres") as AttackData
	var cut := load("res://data/attacks/sword_heavy_1.tres") as AttackData
	var wc := player.weapon_class()
	_check(slam != null and wc.finisher_for("HHH") == slam and slam.finisher_sequence == "HHH"
		and wc.finisher_for("LLL") == null, "Shield Slam is the HHH finisher")
	_check(slam.source == AttackData.Source.SECONDARY and is_equal_approx(slam.damage_scale, 1.2)
		and slam.split_for(shield).keys() == [&"blunt"], "1.2x the shield's power, blunt")
	# Attack weight (the overhaul kept each attack's length within a few hundredths of a second): shield
	# strikes quick, sword strikes committed, and the hit lands on the clip's contact frame.
	var lengths := {}
	for id: String in ["shield_bash", "shield_swipe", "sword_heavy_1", "sword_heavy_2"]:
		var a := load("res://data/attacks/%s.tres" % id) as AttackData
		var n := player.sprite.sprite_frames.get_frame_count(StringName(id + "_east"))
		lengths[id] = snappedf(player._frames_seconds(StringName(id + "_east"), 0, n - 1) / a.speed_scale, 0.01)
		_check(a.hit_frames[0] > 2 and a.hit_frames[a.hit_frames.size() - 1] < n - 3 and a.trail_frames.x >= 0
			and a.trail_frames.x <= a.hit_frames[0] and a.trail_frames.y >= a.hit_frames[a.hit_frames.size() - 1],
			"%s: hits on frame %s of %d, its trail spans the contact" % [id, str(a.hit_frames), n])
	_check(lengths["shield_bash"] < lengths["sword_heavy_1"] and lengths["shield_bash"] <= 0.5
		and lengths["sword_heavy_1"] >= 0.37 and lengths["sword_heavy_1"] <= 0.45,
		"shield strikes are quicker than the committed sword strikes (%s)" % str(lengths))
	var secs := player._frames_seconds(StringName("shield_slam_east"), 0, 11) / slam.speed_scale
	_check(secs >= 0.44 and secs <= 0.6, "the slam takes %.2f s (0.44-0.60)" % secs)
	_check(slam.callout == "Shield Slam!" and &"shockwave" in slam.events.get(slam.hit_frames[0], [])
		and &"shield_glint" in slam.events.get(2, []), "it calls out its name, glints on the way up and shockwaves on impact")
	_check(player.sprite.sprite_frames.has_animation(&"shield_slam_south_west")
		and player.sprite.sprite_frames.get_frame_count(&"shield_slam_north") == 12, "drawn in all 8 directions, 12 frames")

	# Training dummies: no element weaknesses or resistances (every type x1), lots of health.
	var standard := root_data.duplicate() as MonsterData
	standard.max_health = 999.0
	standard.multipliers = {}
	var heavy_d := root_data.duplicate() as MonsterData
	heavy_d.max_health = 999.0
	heavy_d.max_poise = root_data.max_poise * 3.0
	heavy_d.cc_resistance = 0.5
	heavy_d.multipliers = {}
	var boss := root_data.duplicate() as MonsterData
	boss.max_health = 999.0
	boss.is_boss = true
	boss.multipliers = {}
	var from := Vector2(-10, 0)
	var make := func(d: MonsterData, at: Vector2) -> Monster:
		var m := spawner.spawn(d, at)
		m.set_physics_process(false)
		return m

	# Standard: a full 1 s stun, then the diminishing returns: 0.6, 0.3, immune.
	var std: Monster = make.call(standard, start + Vector2(220, 0))
	await process_frame
	var stuns: Array = []
	for i in 4:
		std.receive_hit(DamageCalc.resolve(slam, shield, std.defense()), std.global_position + from)
		stuns.append(snappedf(std._timer, 0.01) if std.state == Monster.State.STUNNED else 0.0)
		std.state = Monster.State.IDLE
		std._timer = 0.0
		std.poise = std.data.max_poise
	_check(is_equal_approx(stuns[0], 1.0) and is_equal_approx(stuns[1], 0.6) and is_equal_approx(stuns[2], 0.3)
		and stuns[3] == 0.0, "Standard dummy: stunned 1 s, then 0.6, 0.3, then immune (%s)" % str(stuns))
	var slam_hit := DamageCalc.resolve(slam, shield, std.defense())
	var bash_hit := DamageCalc.resolve(bash, shield, std.defense())
	var cut_hit := DamageCalc.resolve(cut, sword, std.defense())
	_check(slam_hit.poise_damage >= 2.0 * bash_hit.poise_damage and slam_hit.poise_damage > cut_hit.poise_damage,
		"very high poise damage (%.0f vs bash %.0f, heavy cut %.0f)" % [slam_hit.poise_damage, bash_hit.poise_damage, cut_hit.poise_damage])
	_check(slam_hit.health_damage < cut_hit.health_damage,
		"but less health damage than the sword (%.1f vs %.1f)" % [slam_hit.health_damage, cut_hit.health_damage])
	var sweep := load("res://data/attacks/sword_heavy_2.tres") as AttackData
	var hhh := bash_hit.health_damage + DamageCalc.resolve(swipe, shield, std.defense()).health_damage + slam_hit.health_damage
	var lll := cut_hit.health_damage * 2.0 + DamageCalc.resolve(sweep, sword, std.defense()).health_damage * sweep.hit_frames.size()
	_check(hhh < lll, "combo damage on the Standard dummy: HHH %.1f (bash + swipe + slam) < LLL %.1f (sword)" % [hhh, lll])
	std.take_hit(99999.0, player.global_position)

	# Heavy: stun-resistant (half the stun), its big poise bar still drained hard.
	var hv: Monster = make.call(heavy_d, start + Vector2(220, 30))
	await process_frame
	var poise0 := hv.poise
	hv.receive_hit(DamageCalc.resolve(slam, shield, hv.defense()), hv.global_position + from)
	_check(hv.state == Monster.State.STUNNED and is_equal_approx(snappedf(hv._timer, 0.01), 0.5) and hv.poise < poise0,
		"Heavy dummy (50%% stun resistance): 0.5 s stun, poise %.0f -> %.0f" % [poise0, hv.poise])
	hv.take_hit(99999.0, player.global_position)

	# Boss: no stun at all, only the poise damage.
	var bs: Monster = make.call(boss, start + Vector2(220, 60))
	await process_frame
	poise0 = bs.poise
	bs.receive_hit(DamageCalc.resolve(slam, shield, bs.defense()), bs.global_position + from)
	_check(bs.state != Monster.State.STUNNED and bs.poise < poise0,
		"Boss: never stunned, takes the poise damage (%.0f -> %.0f)" % [poise0, bs.poise])
	bs.take_hit(99999.0, player.global_position)

	# Reactive: caught winding up its attack, it is interrupted and loses half again as much poise.
	var rx: Monster = make.call(standard, start + Vector2(220, 90))
	await process_frame
	rx.state = Monster.State.ATTACK
	poise0 = rx.poise
	var calm_loss := DamageCalc.resolve(slam, shield, rx.defense()).poise_damage
	rx.receive_hit(DamageCalc.resolve(slam, shield, rx.defense()), rx.global_position + from)
	var lost := poise0 - rx.poise if not rx.is_broken() else poise0
	_check(rx.state in [Monster.State.STUNNED, Monster.State.BROKEN] and (rx.is_broken() or lost > calm_loss * 1.4),
		"Reactive dummy: its wind-up is interrupted, +50%% poise damage (%.0f vs %.0f)" % [lost, calm_loss])
	rx.take_hit(99999.0, player.global_position)

	# The hit area: a circular shockwave all round him (in front, beside, behind), not further.
	var center := start + Vector2(0, -6)
	var probes := {"front": Vector2(18, 0), "side": Vector2(0, 30), "behind": Vector2(-34, 0),
		"too_far": Vector2(60, 0)}
	var got := {}
	for key: String in probes:
		var m: Monster = make.call(standard, center + probes[key])
		await physics_frame
		got[key] = m in AttackResolver.targets(get_root().get_tree(), slam, center, Vector2.RIGHT)
		m.take_hit(99999.0, player.global_position)
		await process_frame
	_check(slam.shape == AttackData.Shape.CIRCLE and got["front"] and got["side"] and got["behind"]
		and not got["too_far"], "a circular shockwave round him, radius %.0f (%s)" % [slam.reach, str(got)])

	# The live combo: right click x3 plays bash, swipe, then the slam; one hit; combo over after it.
	player.global_position = start
	player.reset_physics_interpolation()
	player.stamina = player.max_stamina
	player.mana = player.max_mana
	await create_timer(0.3).timeout
	var target: Monster = make.call(standard, start + Vector2(18, -2))
	await physics_frame
	var hp0 := target.health
	var started: Array = []
	var hits_seen: Array = []
	var on_start := func(a: AttackData, _s: String) -> void: started.append(a.id)
	var on_struck := func(n: int) -> void: hits_seen.append([player.current_attack().id if player.current_attack() else &"", n])
	player.attack_started.connect(on_start)
	player.struck.connect(on_struck)
	var facing_locked := true
	for i in 3:
		var waited := 0.0
		while player.is_attacking() and player.sprite.frame < player.current_attack().buffer_from_frame and waited < 2.0:
			await create_timer(0.02).timeout
			waited += 0.02
		player.combat_input(&"heavy", ahead)
		waited = 0.0
		while started.size() < i + 1 and waited < 2.0:
			await create_timer(0.02).timeout
			waited += 0.02
	var bubble := player.get_node_or_null(^"SpeechBubble") as SpeechBubble
	_check(bubble != null and bubble.text == "Shield Slam!", "a chat bubble says SHIELD SLAM! over his head")
	# Mid-slam the aim is locked: the mouse (top-left of the view here) doesn't turn him.
	while player.is_attacking() and player.current_attack().id == &"shield_slam" and player.sprite.frame < 8:
		facing_locked = facing_locked and player.facing == &"east"
		await create_timer(0.02).timeout
	var waited2 := 0.0
	while player.is_attacking() and waited2 < 2.0:
		await create_timer(0.02).timeout
		waited2 += 0.02
	await create_timer(0.1).timeout
	player.attack_started.disconnect(on_start)
	player.struck.disconnect(on_struck)
	var slam_hits := hits_seen.filter(func(h: Array) -> bool: return h[0] == &"shield_slam")
	var waves := get_nodes_in_group(&"shockwave")
	_check(waves.size() >= 1, "the impact spawns the shockwave effect (ring, cracks, dust, debris, sparks)")
	_check(started == [&"shield_bash", &"shield_swipe", &"shield_slam"], "right click x3: bash, swipe, Shield Slam (%s)" % str(started))
	_check(slam_hits.size() == 1, "the slam hits once (no duplicate hits: %s)" % str(slam_hits))
	_check(facing_locked, "his direction is locked while the slam commits")
	_check(not player.is_attacking() and player.combo_sequence() == "" and player.combat_stance
		and String(player.sprite.animation).begins_with("combat_idle"),
		"then the combo resets and he is back on guard (%s)" % player.sprite.animation)
	_check(target.health < hp0, "the whole HHH combo dealt %.1f damage" % (hp0 - target.health))
	target.take_hit(99999.0, player.global_position)

	await _storm_slam_checks(spawner, sword, ahead)
	await _element_slash_checks(spawner, sword, ahead)
	await _element_slam_checks(spawner, sword)
	await _shield_sweep_checks(spawner, standard, heavy_d, sword)
	await _crescent_slash_checks(spawner, standard, sword)
	await _action_bar_checks(spawner, standard)

	# A dash or Shift still cuts the slam short.
	player.stamina = player.max_stamina
	player.mana = player.max_mana
	player._dash_cooldown_left = 0.0
	player.combo.reset()
	for i in 2:
		player.combo.advance(&"heavy")
		player.combo.attack_finished()
	player.combat_input(&"heavy", ahead)
	await create_timer(0.03).timeout
	var slamming := player.is_attacking() and player.current_attack().id == &"shield_slam"
	_check(slamming and player.dash(Vector2.DOWN) and not player.is_attacking(), "a dash cancels the slam")
	_check(String(player.sprite.animation).begins_with("combat_dodge_"),
		"on guard Space is the knight's dodge, weapons kept ready (%s)" % player.sprite.animation)
	await create_timer(0.24).timeout
	_check(not player.is_dashing() and String(player.sprite.animation).begins_with("combat_dodge_"),
		"after the burst he lands and recovers on the dodge's own frames (%s)" % player.sprite.animation)
	await create_timer(0.3).timeout
	_check(String(player.sprite.animation).begins_with("combat_idle_"), "then he is back on guard (%s)" % player.sprite.animation)
	player._dash_cooldown_left = 0.0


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


## Every water tile of a body (bank tiles too), and of all other bodies together.
func lake_tiles_or(waters: FishingWaters, body: int) -> int:
	return waters.body_tiles(body)


func _pond_tiles(waters: FishingWaters, lake: int) -> int:
	var n := 0
	for b in waters.body_count():
		if b != lake and not waters._bodies[b].has("river"):
			n += waters.body_tiles(b)
	return n


## Everything standing in the world: Entities' children, with the prop chunks opened up.
func _world_objects(entities: Node) -> Array[Node]:
	var out: Array[Node] = []
	for n in entities.get_children():
		if n.is_in_group(&"map_chunk"):
			out.append_array(n.get_children())
		else:
			out.append(n)
	return out


## The fort: the camp's walls, joining, stairs up, walking round, towers, gates, building, taking down, monsters.
func _fort_checks() -> void:
	var fort := get_first_node_in_group(&"fort") as Fort
	for m in get_nodes_in_group(&"monster"):
		m.queue_free()
	_release_all()
	player.set_combat_stance(false, false)
	player.health = player.max_health
	fort._raise_starter()
	await _frames(3)
	var gates := 0
	var towers := 0
	for c: Vector2i in fort.pieces:
		gates += 1 if fort.kind_at(c) == &"gate" else 0
		towers += 1 if fort.kind_at(c) == &"tower" else 0
	_check(fort.pieces.size() == 198 and gates == 5 and towers == 16 and fort.stairs.size() == 4,
		"walls all round the camp: %d pieces, %d gates, %d towers, %d stairs" % [fort.pieces.size(), gates, towers, fort.stairs.size()])
	_check(TownPlan.wall_cells().all(func(c: Vector2i) -> bool: return fort.kind_at(c) != &""), "with no hole in them")
	var corner := Vector2i(49, 25)
	_check(fort.is_joined(corner, Fort.Side.E) and fort.is_joined(corner, Fort.Side.S)
		and not fort.is_joined(corner, Fort.Side.N) and not fort.is_joined(corner, Fort.Side.W), "a corner joins its two walls")
	# The wall stops him on the ground.
	player.global_position = Vector2(68 * 32 + 16, 26 * 32 + 30)
	await _hold([&"move_up"], 0.6)
	_check(not player.on_boards and player.global_position.y > 26 * 32, "he can't walk into a wall (y %.0f)" % player.global_position.y)
	# Up the stairs.
	player.global_position = Vector2(53 * 32 + 16, 26 * 32 + 60)
	await _hold([&"move_up"], 0.55)
	_check(player.on_boards and player.lift > 4.0 and player.lift < 34.0, "half way up the stairs (%.0f px)" % player.lift)
	_check(is_equal_approx(player.sprite.position.y, -roundf(player.lift)), "and drawn that much higher")
	await _hold([&"move_up"], 1.6)
	_check(player.lift == Fort.HEIGHT and Fort.cell_at(player.global_position) == Vector2i(53, 25), "up on the wall")
	_check(player.global_position.y > 25 * 32 + 6.0, "the stakes keep him from falling off outside")
	var wolf_kind := load("res://data/monsters/wolf.tres") as MonsterData
	var spawner := get_first_node_in_group(&"monster_spawner") as MonsterSpawner
	var wolf := spawner.spawn(wolf_kind, player.global_position + Vector2(0, -26))
	var had := player.health
	await create_timer(2.5).timeout
	_check(player.health == had and wolf.global_position.y < 25 * 32 + 2, "a wolf below can't reach him, nor get in")
	wolf.queue_free()
	await _hold([&"move_left"], 3.2)
	_check(player.on_boards and Fort.cell_at(player.global_position) == corner, "along the wall into the corner tower")
	await _hold([&"move_down"], 1.2)
	_check(player.on_boards and player.global_position.x < 50 * 32 and player.global_position.y > 26 * 32 + 16, "and on along the next wall, round the corner")
	# Saved and loaded up there.
	var kept := fort.save_state()
	var me := player.save_state()
	fort.load_state(kept)
	player.load_state(me)
	_check(fort.pieces.size() == 198 and fort.stairs.size() == 4 and player.on_boards and player.lift == Fort.HEIGHT, "saved and loaded, still up there")
	# Down again by the west stairs.
	player.global_position = Vector2(49 * 32 + 16, 45 * 32 + 18)
	await _hold([&"move_right"], 1.6)
	_check(not player.on_boards and player.lift == 0.0 and player.sprite.position.y == 0.0 and player.collision_mask != 0,
		"down the side stairs onto the ground")
	# The gate.
	player.global_position = Vector2(77 * 32, 82 * 32 - 14)
	await _hold([&"move_down"], 1.0)
	_check(player.global_position.y > 83 * 32, "out through the open gate")
	player.global_position = Vector2(77 * 32, 83 * 32 + 14)
	await _frames(2)
	_check(fort.interact(player.front_point()), "F shuts it")
	_check(not bool(fort.pieces[Vector2i(76, 82)]["open"]) and not bool(fort.pieces[Vector2i(77, 82)]["open"]), "both halves")
	await _frames(3)
	await _hold([&"move_up"], 0.8)
	_check(player.global_position.y > 83 * 32, "and it keeps him out")
	# Building: a wall, one beside it, a tower in place of the corner, a gate, stairs; an axe takes it down.
	var wall := load(Fort.ITEMS[&"wall"]) as ItemData
	for kind: StringName in Fort.ITEMS:
		player.inventory.add(load(Fort.ITEMS[kind]) as ItemData, 20)
	var a := Vector2i(74, 64)
	for y in range(62, 70):
		for x in range(72, 80):
			fort.clear_ground(Fort.cell_rect(Vector2i(x, y)))
	player.global_position = Vector2(79 * 32, 66 * 32)
	await _frames(3)
	var walls := player.inventory.count_of(wall)
	_check(fort.build(&"wall", a) and fort.build(&"wall", a + Vector2i(1, 0)) and fort.build(&"wall", a + Vector2i(0, 1))
		and fort.build(&"wall", a + Vector2i(0, 2)) and player.inventory.count_of(wall) == walls - 4, "four walls put down from the bag")
	_check(fort.is_joined(a, Fort.Side.E) and fort.is_joined(a, Fort.Side.S), "they join at the corner by themselves")
	_check(not fort.build(&"wall", a) and not fort.build(&"gate", a), "not on top of each other, no gate on a corner")
	_check(fort.build(&"tower", a) and fort.kind_at(a) == &"tower" and player.inventory.count_of(wall) == walls - 3, "a tower takes the corner's place and the wall comes back")
	_check(fort.build(&"gate", a + Vector2i(0, 1)) and fort.gate_sideways(a + Vector2i(0, 1)), "a gate in a wall that runs north-south")
	_check(fort.build(&"stairs", a + Vector2i(1, 0), Fort.Side.S) and not fort.build(&"stairs", a + Vector2i(1, 0), Fort.Side.S), "stairs on a free side")
	_check(fort.why_not(&"stairs", a, Fort.Side.E) != "" and fort.why_not(&"wall", Vector2i(79, 65)) != "", "nothing goes where there is no room or where he stands")
	await _frames(3)
	player.global_position = Vector2(75 * 32 + 16, 65 * 32 + 60)
	await _hold([&"move_up"], 1.8)
	_check(player.on_boards and not fort.take_down(a + Vector2i(1, 0)), "nobody pulls a wall down from under him")
	player.leave_boards()
	player.global_position = Vector2(79 * 32, 66 * 32)
	var stair_item := load(Fort.ITEMS[&"stairs"]) as ItemData
	var flights := player.inventory.count_of(stair_item)
	for i in Fort.HITS:
		fort.strike(Fort.cell_center(a + Vector2i(1, 0)))
	_check(not fort.pieces.has(a + Vector2i(1, 0)) and fort.stairs.size() == 4 and player.inventory.count_of(stair_item) == flights + 1,
		"three strokes take a wall and its stairs down, back into the bag")
	player.inventory.select(9)
	player.inventory.take(player.inventory.get_stack(9).item, 9999) if not player.inventory.get_stack(9).is_empty() else 0
	player.inventory.put(9, wall, 5)
	_check(player.click_world(Fort.cell_center(a + Vector2i(2, 1))) and fort.kind_at(a + Vector2i(2, 1)) == &"wall", "a click puts the piece in his hand down")
	_check(player.click_world(Fort.cell_center(a + Vector2i(20, 1))) and not fort.pieces.has(a + Vector2i(20, 1)), "but not too far away")
	await _shot("30_fort")
	fort.clear()
	_check(fort.map_tiles().is_empty(), "and all of it can go")
	player.inventory.select(0)
	player.global_position = player.respawn_point
	await _frames(3)


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


## The house: rooms and their roof, rain, doors, furniture, building, storage, taking away, saving.
## The mouse wheel zooms the view in crisp steps; over the hotbar it picks a slot.
func _wheel(button: MouseButton, at: Vector2) -> void:
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = button
		e.pressed = down
		e.position = root.get_final_transform() * at
		e.global_position = e.position
		Input.parse_input_event(e)
	await create_timer(0.1).timeout


## Shelves that show what is in them, fires that burn fuel, beds, chairs, the kitchen and the woodcutter.
func _house_life_checks() -> void:
	print("== life in the house")
	var home := get_first_node_in_group(&"home") as Home
	var clock := root.get_node("GameClock")
	var thing := Furnishing.Layer.THING
	home.clear()
	HomeStarter.furnish(home)
	for i in player.inventory.slots.size():
		player.inventory.remove(i, 9999)
	await _frames(4)
	# Shelves.
	var shelf := Vector3i(156, 92, thing)
	var books: Inventory = home.pieces[shelf]["store"]
	_check(books.slots.size() == 12 and books.slots[0].item.id == &"book_red", "books stand on the bookshelf")
	for id: String in ["book_red", "scrolls", "great_tome", "pewter_plate", "pewter_cup", "clay_jug", "wooden_bowl", "book_blue", "book_green", "book_brown"]:
		_check(home._map.has("on_%s_1" % id), "%s has its picture on a shelf" % id)
	player.global_position = Vector2(147 * 16 + 8, 94 * 16)
	_check(home.open_store(shelf), "the bookshelf opens")
	player.inventory.put(20, load("res://data/items/stones.tres") as ItemData, 5)
	player.inventory.put(21, load("res://data/items/book_blue.tres") as ItemData, 1)
	_check(home._panel.move(player.inventory, 20, home._panel.store, 5) == 0 and home._panel.move(player.inventory, 21, home._panel.store, 1) == 1,
		"it takes books, not stones")
	home._panel.close()
	_check(home.kind(&"crate").slots == 8 and home.kind(&"barrel").slots == 6, "crates and barrels hold things")
	var full: Array = []
	for i in 9:
		full.append([])
	full[8] = ["res://data/items/stones.tres", 7, 0, 0.0]
	home.put(&"crate", Vector2i(148, 100), 0, full)
	var chest: Inventory = home.pieces[Vector3i(146, 100, thing)]["store"]
	var stones := load("res://data/items/stones.tres") as ItemData
	var had := 0
	for key: Vector3i in home.pieces:
		had += (home.pieces[key]["store"] as Inventory).count_of(stones) if home.pieces[key]["store"] else 0
	home._find_places()
	var now := 0
	for key: Vector3i in home.pieces:
		now += (home.pieces[key]["store"] as Inventory).count_of(stones) if home.pieces[key]["store"] else 0
	_check(now == had + 7 and chest.count_of(stones) >= 99, "what no longer fits in a crate moves to a chest")
	# Fires.
	var torch := home.pieces[Vector3i(152, 103, Furnishing.Layer.HUNG)]["lamp"] as Lamp
	var hearth := home.pieces[Vector3i(152, 92, thing)]["lamp"] as Lamp
	var candles := home.pieces[Vector3i(149, 98, thing)]["lamp"] as Lamp
	_check(torch.flame == &"torch" and hearth.flame == &"hearth" and candles.flames.size() == 3, "torch, hearth and all three candles have moving flames")
	_check(torch.is_lit() and hearth.fuel.size() == 6, "they burn charcoal from the first day")
	var left := torch.time_left()
	torch.burn(100.0)
	_check(absf(left - torch.time_left() - 100.0) < 1.0, "their fuel burns away")
	torch.burn(99999.0)
	hearth.burn(99999.0)
	_check(not torch.is_lit() and torch.night_light() == Vector2.ZERO and not hearth.is_lit(), "and with none left they go out")
	player._potion_charges[0] = 1
	player.global_position = Vector2(154 * 16, 94 * 16)
	await create_timer(0.6).timeout
	_check(player.potion_charges(0) == 1, "a cold hearth is no place to rest")
	player.inventory.put(22, load(FuelFire.CHARCOAL) as ItemData, 3)
	player.inventory.put(23, load(FuelFire.LOGS) as ItemData, 3)
	player.global_position = Vector2(156 * 16 + 8, 93 * 16)
	var fire_panel := get_first_node_in_group(&"fire_panel") as FirePanel
	_check(home.use(Vector3i(152, 103, Furnishing.Layer.HUNG)) and fire_panel.fire == torch and fire_panel.title == "WALL TORCH", "F at the torch opens its fuel")
	_check(fire_panel.add_from_slot(22) == 2 and torch.is_lit() and torch.fuel.size() == 2 and player.inventory.count_of(load(FuelFire.CHARCOAL) as ItemData) == 1, "charcoal lights it again, two pieces fit")
	fire_panel.close()
	_check(hearth.add_fuel(load(FuelFire.LOGS) as ItemData, 1) == 1 and hearth.is_lit(), "a log does for the hearth")
	var kept := home.save_state()
	home.load_state(kept)
	torch = home.pieces[Vector3i(152, 103, Furnishing.Layer.HUNG)]["lamp"] as Lamp
	_check(torch.fuel.size() == 2 and (home.pieces[Vector3i(152, 92, thing)]["lamp"] as Lamp).fuel.size() == 1, "their fuel is saved")
	# Chairs.
	await _frames(2)
	var chair := Vector3i(153, 97, thing)
	player.global_position = Vector2(153 * 16 + 8, 96 * 16 + 4)
	var stood := player.global_position
	_check(home.use(chair) and player.is_resting() and player.facing == &"south" and player.sprite.material != null, "he sits on a chair")
	_check(player.global_position.y > (home.pieces[chair]["node"] as Node2D).position.y, "in front of its back")
	await create_timer(0.3).timeout
	_check(player.rest.kind == RestPose.Kind.SIT and player.velocity == Vector2.ZERO, "and stays there")
	await _hold([&"move_left"], 0.1)
	_check(not player.is_resting() and player.sprite.material == null and player.global_position.distance_to(stood) < 14.0, "a step and he is up")
	_release_all()
	_check(home.seat_facing(Vector3i(151, 99, thing)) == &"east" and home.seat_facing(Vector3i(156, 99, thing)) == &"west"
		and home.seat_facing(Vector3i(153, 100, thing)) == &"north", "each chair faces the table")
	# Bed.
	var bed := Vector3i(159, 95, thing)
	clock.call(&"set_phase", &"day", 60.0)
	player.global_position = Vector2(159 * 16, 96 * 16)
	_check(home.use(bed) and player.rest.kind == RestPose.Kind.LIE, "he lies down in the bed")
	var day: int = clock.get(&"day")
	await create_timer(2.2).timeout
	_check(clock.get(&"day") == day and not player.asleep_pictures().is_empty(), "by day he only rests")
	player.take_damage(40.0)
	clock.call(&"set_phase", &"night", 20.0)
	await create_timer(3.6).timeout
	_check(int(clock.get(&"day")) == day + 1 and String(clock.call(&"phase")) == "day" and player.health == player.max_health, "at night he sleeps till morning and wakes healed")
	player.rest.get_up()
	# The kitchen.
	var inv := player.inventory
	for i in inv.slots.size():
		inv.remove(i, 9999)
	for need: Array in [["carrot", 2], ["nuts", 2], ["marshwort", 1], ["reed_perch", 1]]:
		inv.add(load("res://data/items/%s.tres" % need[0]) as ItemData, need[1])
	player.global_position = Vector2(148 * 16, 97 * 16)
	var kitchen := get_first_node_in_group(&"kitchen_panel") as KitchenPanel
	_check(home.use(Vector3i(146, 92, thing)) and kitchen.visible and kitchen.recipes.size() == 12 and kitchen.tabs.size() == 4,
		"the kitchen: a table, a pot, an oven and a spit in one")
	for dish: StringName in [&"food_chopped_carrots", &"food_crushed_nuts", &"food_fish_fillet", &"food_herb_salad"]:
		for i in kitchen.recipes.size():
			if kitchen.recipes[i].id == dish:
				kitchen._clicked(kitchen.dish_rect(i).get_center(), false)
				if kitchen.progress < 0.0:
					kitchen._clicked(kitchen.dish_rect(i).get_center(), false)
		await create_timer(KitchenPanel.WORK + 0.2).timeout
	_check(inv.count_of(load("res://data/items/fish_fillet.tres") as ItemData) == 2, "any fish makes fillets")
	var salad := load("res://data/items/herb_salad.tres") as ItemData
	_check(inv.count_of(salad) == 1, "and what is cut up makes a salad")
	kitchen.close()
	player.health = 50.0
	_check(player.eat(salad) and inv.count_of(salad) == 0, "he eats it")
	await create_timer(3.2).timeout
	await _cooking_checks(home, kitchen)
	_check(player.health > 70.0, "and feels better (%.0f)" % player.health)
	player.health = player.max_health
	await _woodcutter_checks()
	await _shot("33_house_life")
	home.clear()
	player.global_position = player.respawn_point
	await _frames(3)


func _woodcutter_checks() -> void:
	var town := get_first_node_in_group(&"settlement") as Settlement
	var w := get_first_node_in_group(&"woodcutter") as Woodcutter
	var tam := get_first_node_in_group(&"lamplighter") as Lamplighter
	var clock := root.get_node("GameClock")
	var kiln := get_first_node_in_group(&"charcoal_kiln") as CharcoalKiln
	clock.call(&"set_phase", &"day", 100.0)
	kiln.logs = 0
	kiln.charcoal = 0
	town._first_stock()
	town.grid._dirty = true
	town.grid.ready_once = false
	var fires := tam.fires()
	_check(fires.size() >= 40, "the lamplighter looks after every fire in town (%d)" % fires.size())
	_check(not w.knight in Coop.players(self), "the townsfolk are no hunters")
	var seen_faces := {}
	for one: Townsman in (get_first_node_in_group(&"settlement") as Settlement).men():
		var made := CharacterRig.of(one.knight)
		_check(made != null and made._of.size() >= 9 and made.worn[ItemData.Slot.HEAD] == "town_" + String(one.data.id) and one.data.abed != null, "%s is made of pieces of his own (%d)" % [one.data.display_name, made._of.size() if made else 0])
		seen_faces[one.data.still.resource_path] = true
	_check(seen_faces.size() == 20, "no two look the same (%d)" % seen_faces.size())
	fires[3].burn(99999.0)
	town.store(&"charcoal", 12) # (the checks before this one may have emptied the stores)
	var trees := w.felled
	var fed := tam.fed
	Settlement.at_work = true
	Engine.time_scale = 6.0
	var t := 0.0
	while t < 260.0 and (w.felled == trees or tam.fed == fed or kiln.logs + kiln.charcoal == 0 or not fires[3].is_lit()):
		clock.call(&"set_phase", &"day", 100.0)
		await create_timer(2.0).timeout
		t += 2.0
	_check(w.felled > trees, "the woodcutter fells a tree")
	_check(kiln.logs + kiln.charcoal > 0, "puts the logs in the kiln (%d logs, %d charcoal)" % [kiln.logs, kiln.charcoal])
	_check(tam.fed > fed and fires[3].is_lit(), "the lamplighter lights the fire that had gone out (%.0f s, fed %d, lit %s, at %s, he %s doing %s)" % [t, tam.fed - fed, fires[3].is_lit(), fires[3].global_position / 16.0, tam.knight.position / 16.0, tam.get("doing")])
	await _town_checks(town, clock)
	Engine.time_scale = 1.0
	Settlement.at_work = false


## The people of the town (docs/town.md): houses, work, the shares, the stores, the merchant, the evening.
## Each spends his evening as he is, as the season is and as his purse allows (docs/town.md).
func _evening_checks(town: Settlement, clock: Node) -> void:
	var sky := get_first_node_in_group(&"weather") as Weather
	var was := sky.current.id
	sky.set_weather(&"clear", true, 6)
	var share := func(id: StringName, what: StringName) -> float:
		var odds := town.evening_odds(town.folk[id])
		var sum := 0.0
		for k: StringName in odds:
			sum += float(odds[k]) if k != &"lend_hand" else 0.0 # (the harvest aside)
		return float(odds[what]) / sum
	for id: StringName in town.folk:
		(town.folk[id] as Settlement.Person).gold = 40
	_check(share.call(&"godric", &"tavern") > 0.45 and share.call(&"perrin", &"home") > 0.4 and share.call(&"perrin", &"tavern") < 0.25,
		"the smith likes the tavern (%.2f), the fisherman his own hearth (%.2f)" % [share.call(&"godric", &"tavern"), share.call(&"perrin", &"home")])
	var hob: Settlement.Person = town.folk[&"hob"]
	hob.gold = 0
	_check(share.call(&"hob", &"tavern") == 0.0, "no gold, no tavern")
	hob.gold = 40
	sky.set_weather(&"heavy_rain", true, 6)
	_check(share.call(&"hob", &"social") == 0.0 and share.call(&"hob", &"stroll") == 0.0, "nobody walks about in the rain")
	sky.set_weather(was, true, 6)
	var cook: Settlement.Person = town.folk[&"bart"]
	hob.evening = [int(clock.day) * 16 + int(clock.call(&"segment")), &"tavern"]
	for id: StringName in town.folk: # (nobody goes shopping meanwhile)
		if id != &"hob":
			(town.folk[id] as Settlement.Person).evening = [int(clock.day) * 16 + int(clock.call(&"segment")), &"home"]
	hob.fed = 1.0
	hob.energy = 30.0
	cook.give(&"barley_bread", 3)
	var till := cook.gold
	town._leisure(int(clock.call(&"segment")))
	_check(hob.gold == 40 - Settlement.DRINK - Settlement.SUPPER and cook.gold > till and hob.fed > 1.0 and hob.energy > 30.0, "a mug and a dish: the cook is paid, he is fed and rested")
	_check(cook.data.makes.any(func(l: Dictionary) -> bool: return not Settlement.item(l["item"]).meal.is_empty() and Settlement.item(l["item"]).meal.has(&"offense")), "the cook sells dishes a hunter fights better on")


## Minds of their own (docs/town.md "Minds"): real trades, tales, dreams, plans, the hunter's favours, every word filled in.
func _mind_checks(town: Settlement) -> void:
	var minds := town.minds
	var hob: Settlement.Person = town.folk[&"hob"]
	var godric: Settlement.Person = town.folk[&"godric"]
	var keep := town._people().duplicate(true)
	var blank := 0
	var every: Array = [minds.words["buy"], minds.words["buy_friend"], minds.words["buy_cold"], minds.words["buy_food"], minds.words["sell"], minds.words["sell_merchant"], minds.words["gift"], minds.words["visit"], minds.words["mend"]]
	every.append_array((minds.words["how"] as Dictionary).values())
	every.append_array((minds.words["news"] as Dictionary).values())
	var facts := {"item": &"iron_ore", "n": 3, "pay": 18, "who": &"wat", "with": &"tam", "dream": "an axe with my name on it", "left": 121, "what": "sale"}
	for list: Array in every:
		for i in list.size():
			var t := minds._talk([list[i]], hob, godric, facts)
			blank += (t["lines"] as Array).filter(func(l: Array) -> bool: return String(l[1]).contains("{") or String(l[1]).contains("  ") or String(l[1]) == "").size()
			blank += 0 if (t["lines"] as Array).any(func(l: Array) -> bool: return l[0] == 0) and (t["lines"] as Array).any(func(l: Array) -> bool: return l[0] == 1) else 1
	for kind: String in minds.words["hunter"]:
		for line: String in minds.words["hunter"][kind]:
			blank += 1 if minds.fill(line, facts).contains("{") else 0
	_check(blank == 0, "every talk has two sides and all its facts (%d lacking)" % blank)
	_check(minds.number(121) == "121" and minds.number(7) == "seven" and minds.fill("{Goods}", {"item": &"iron_ore", "n": 3}) == "Three pieces of iron ore", "they count in words, big numbers in figures")
	godric.gold = 100
	godric.goods.erase(&"iron_ore")
	hob.wares[&"iron_ore"] = 6
	var purse := hob.gold
	_check(minds.wants(town.man(&"godric")).any(func(w: Array) -> bool: return w[1] == "buy" and w[2] == &"hob" and w[3] == &"iron_ore"), "the smith without ore wants to see the miner")
	var deal := minds.conversation(town.man(&"godric"), town.man(&"hob"), {"kind": "buy", "item": &"iron_ore", "n": 3})
	(deal["then"] as Callable).call()
	_check(godric.has(&"iron_ore") == 3 and int(hob.wares[&"iron_ore"]) == 3 and hob.gold > purse and hob.gold - purse == 100 - godric.gold, "hand on it: the ore and the coin really change hands")
	var tale := minds.recall(hob, "sale", &"hob")
	var rowan: Settlement.Person = town.folk[&"rowan"]
	var told := minds.tell(hob, rowan, tale)
	(told["then"] as Callable).call()
	_check(not minds.recall(rowan, "sale", &"hob").is_empty() and minds.tell(hob, rowan, tale).is_empty(), "he tells it to one who doesn't know, and only once")
	hob.dream = 0
	hob.gold = int(minds.dream(hob)[1]) + 40
	minds.market_day(hob)
	_check(hob.dream == 1 and hob.gold < 60, "what he saved for, he buys (%s)" % minds.recall(hob, "dream").get("dream", ""))
	var tam: Settlement.Person = town.folk[&"tam"]
	tam.fed = 0.2
	tam.goods.clear()
	_check(minds.state(tam) == "hungry", "a hungry man says so")
	hob.wish = {"item": &"mushrooms", "n": 2, "pay": 9, "until": 999}
	hob.gold = 30
	var coins := player.inventory.count_of(Settlement.item(&"coin"))
	player.inventory.add(Settlement.item(&"mushrooms"), 2)
	var liked := town.relations.score(&"hob")
	_check(minds.grant(hob, player) and player.inventory.count_of(Settlement.item(&"coin")) == coins + 9 and town.relations.score(&"hob") > liked and hob.wish.is_empty(), "the hunter grants a wish: he is paid and liked for it")
	player.inventory.take(Settlement.item(&"coin"), 9)
	town.relations._move(&"godric", 90.0 - town.relations.score(&"godric"), Relations.ME)
	_check(town.price_for(godric, &"iron_tools") < Settlement.price(&"iron_tools"), "a friend pays less")
	town.take_people(keep)
	_check((town.folk[&"hob"] as Settlement.Person).dream == int(keep[&"hob"]["dream"]) and (town.folk[&"hob"] as Settlement.Person).bonds == keep[&"hob"]["bonds"], "minds are saved with the rest")


## The six who came later: the jeweler's rings, the bard's songs, the guard's round, the mare (docs/town.md, docs/jewellery.md).
func _quarter_checks(town: Settlement, clock: Node) -> void:
	print("== the new quarter")
	var p := get_first_node_in_group(&"player") as Player
	var gear := p.equipment
	for id: StringName in [&"ring_garnet", &"ring_moonstone", &"ring_boar_tusk", &"ring_wolf_eye", &"amulet_amber", &"amulet_toadstone", &"amulet_heartwood", &"amulet_dusk"]:
		var jewel := Settlement.item(id)
		_check(jewel != null and jewel.is_jewel() and jewel.icon != null and Settlement.price(id) > 0 and (not jewel.charm_lines().is_empty() or id == &"ring_wolf_eye") and ResourceLoader.exists("res://data/recipes/jewel_%s.tres" % id), "%s can be made and does something" % id)
	var foe := DamageCalc.Defense.new()
	var attack := load("res://data/attacks/sword_heavy_1.tres") as AttackData
	var sword := gear.get_item(ItemData.Slot.PRIMARY)
	var plain := DamageCalc.resolve(attack, sword, foe, 0, 0)
	gear.equip(Settlement.item(&"ring_garnet"))
	var hot := DamageCalc.resolve(attack, sword, foe, 0, 0, null, gear.strikes(), gear.charm(&"poise"))
	_check(is_equal_approx(hot.health_damage, plain.health_damage + 2.0) and hot.by_type.has(&"fire"), "a garnet adds two fire damage to a blow (%.1f, %.1f)" % [plain.health_damage, hot.health_damage])
	gear.equip(Settlement.item(&"ring_boar_tusk"))
	_check(is_equal_approx(DamageCalc.resolve(attack, sword, foe, 0, 0, null, gear.strikes(), gear.charm(&"poise")).poise_damage, plain.poise_damage * 1.2), "the boar's tusk a fifth to its weight")
	gear.unequip(ItemData.Slot.RING)
	var most := p.max_health
	gear.equip(Settlement.item(&"amulet_heartwood"))
	_check(is_equal_approx(p.max_health, most + 20.0), "heartwood gives health")
	gear.equip(Settlement.item(&"amulet_amber"))
	_check(gear.is_warm() and is_equal_approx(p.max_health, most), "amber keeps him warm, and the health goes with the heartwood")
	var state := gear.save_state()
	gear.unequip(ItemData.Slot.AMULET)
	gear.load_state(state)
	_check(gear.get_item(ItemData.Slot.AMULET) == Settlement.item(&"amulet_amber"), "jewels are saved with him")
	gear.unequip(ItemData.Slot.AMULET)
	# Songs.
	var book := get_first_node_in_group(&"bestiary") as Bestiary
	var kills := book._slain.duplicate()
	book._slain = {}
	_check(Songs.known(self) == ([&"road_home"] as Array[StringName]), "the bard knows one song about a hunter who has done nothing yet")
	book._slain = {&"wolf": 7, &"dusk_wolf": 5, &"duskwarden": 1}
	_check(Songs.known(self).has(&"grey_brothers") and Songs.known(self).has(&"last_light") and Songs.known(self).size() == 3, "wolves of any season make a song, and so does the Warden")
	book._slain = kills
	var guard_ := gear.total(&"defense")
	p.hear_song(&"walking_tree", 60.0)
	_check(gear.total(&"defense") == guard_ + 2, "a song goes with him")
	p._wear_off(61.0)
	_check(p.song == &"" and gear.total(&"defense") == guard_, "till it is out of his ears")
	var lucan := town.man(&"lucan") as Bard
	lucan.perform(&"last_light")
	_check(lucan.is_playing(), "Lucan takes up his lute")
	lucan.hold(null)
	lucan._for_hunter = 0.0
	var night: int = town._night_from()
	_check(town.role(town.folk[&"lucan"], night - 2) in [&"tavern", &"feast"], "of an evening he plays in the tavern")
	_check(town.role(town.folk[&"garrick"], night) == &"watch" and town.role(town.folk[&"garrick"], night + 2) == &"sleep" and town.role(town.folk[&"edith"], night) == &"sleep", "Garrick makes his round when the others go to bed")
	for post in Guard.POSTS:
		_check(not town.grid.way(TownPlan.SQUARE * 16.0, post * 16.0, 24.0).is_empty(), "he can walk to %s" % post)
	for out in Stablemaster.OUTINGS:
		_check(not town.grid.way(TownPlan.SQUARE * 16.0, out * 16.0, 26.0).is_empty(), "Oswin can lead his mare to %s" % out)
	var oswin := town.man(&"oswin") as Stablemaster
	_check(oswin.mare != null and oswin.mare.position.distance_to(TownMare.HOME * 16.0) < 200.0, "Juniper stands by the stable")
	# Isolde's bench.
	var panel := get_first_node_in_group(&"crafting_panel") as CraftingPanel
	panel.open_station(&"jeweller")
	_check(panel.visible and panel.categories() == (["Rings", "Amulets"] as Array[String]) and panel._tab_recipes().size() == 13, "Isolde makes rings and amulets")
	var gold: int = town.folk[&"isolde"].gold
	p.inventory.add(Settlement.item(&"garnet"), 1)
	p.inventory.add(Settlement.item(&"iron_ingot"), 1)
	p.inventory.add(Settlement.item(&"coin"), 40)
	panel.selected = panel._tab_recipes().map(func(r: Recipe) -> StringName: return r.result.id).find(&"ring_garnet")
	_check(panel.craft_selected() and p.inventory.count_of(Settlement.item(&"ring_garnet")) == 1 and town.folk[&"isolde"].gold == gold + 40, "she makes one, and the gold is hers")
	p.inventory.take(Settlement.item(&"ring_garnet"), 1)
	panel.close()
	panel.open()
	_check(panel.categories()[2] == "Fort", "the workbench is the workbench")
	panel.close()
	await _frames(2)


## What lies between the player and the townsfolk (docs/relationships.md).
func _relation_checks(town: Settlement) -> void:
	print("== friends and foes")
	var rel := town.relations
	var me := Relations.ME
	var keep := rel.save_state()
	var folk_keep := town._people().duplicate(true)
	rel.books.clear()
	var at := {-100: "hostile", -76: "hostile", -75: "disliked", -26: "disliked", -25: "neutral", 19: "neutral", 20: "acquaintance", 39: "acquaintance", 40: "friendly", 59: "friendly", 60: "trusted", 79: "trusted", 80: "close", 100: "close"}
	_check(at.keys().all(func(v: int) -> bool: return String(rel.rules.levels[rel.rules.level_of(v)][1]) == at[v]), "every level begins and ends at its number")
	_check(rel.profiles.size() == 20 and town.folk.keys().all(func(npc: StringName) -> bool: return rel.profiles.has(npc)), "everybody has a nature of his own")
	var unknown := 0
	for npc: StringName in rel.profiles:
		var who := rel.profile(npc)
		unknown += who.traits.filter(func(t: StringName) -> bool: return not rel.rules.traits.has(t)).size()
		for list: Array in [who.loved, who.liked, who.disliked, who.hated, [who.food], who.quests.map(func(q: Dictionary) -> StringName: return q["item"]), who.quests.map(func(q: Dictionary) -> StringName: return q["reward"])]:
			unknown += list.filter(func(id: StringName) -> bool: return Settlement.item(id) == null).size()
	_check(unknown == 0, "what they like and ask for exists (%d don't)" % unknown)
	for npc: StringName in rel.profiles:
		var hints := rel.profile(npc)
		var told := (hints.wants + " " + hints.avoids).to_lower()
		_check(hints.about != "" and hints.wants != "" and hints.avoids != "" and (hints.loved + hints.hated).all(func(id: StringName) -> bool: return not told.contains(Settlement.item(id).display_name.to_lower()))
			and PeoplePage.fold(hints.about, 266.0).size() <= 2 and PeoplePage.fold(hints.wants, 253.0).size() <= 2 and PeoplePage.fold(hints.avoids, 253.0).size() == 1, "%s: who he is and a hint at gifts, no names" % npc)
	# talking counts once a day, and more for a cheerful man than for a gruff one
	rel.books.clear()
	var first := rel.happen(&"hob", &"talk")
	var again := 0.0
	for i in 20:
		again += rel.happen(&"hob", &"talk")
	_check(first > 0.0 and again == 0.0, "twenty more talks the same day win nothing (%.1f)" % first)
	_check(rel.worth(&"hob", &"talk") > rel.rules.events[&"talk"]["points"], "a cheerful man warms quicker")
	# gifts
	_check(rel.gift(&"hob", &"iron_ore") == "loved" and rel.refuses(&"hob") == "day" and &"iron_ore" in rel.card(&"hob")["tastes"], "ore is what he loves, one gift a day, and the player remembers it")
	var c := rel.card(&"hob")
	var today := rel.day()
	c["gifts"] = [[today - 1, &"ale"], [today - 2, &"ale"], [today - 3, &"ale"]]
	_check(rel.refuses(&"hob") == "week", "three gifts a week are enough")
	c["gifts"] = []
	var liked := rel.score(&"hob")
	rel.gift(&"hob", &"ale")
	var once := rel.score(&"hob") - liked
	liked = rel.score(&"hob")
	rel.gift(&"hob", &"ale")
	_check(once > 0.0 and rel.score(&"hob") - liked < once * 0.6, "the same gift again is worth half")
	liked = rel.score(&"hob")
	_check(rel.gift(&"hob", &"nightbell") == "hated" and rel.score(&"hob") < liked, "a hated gift costs")
	rel._move(&"tam", -90.0, me)
	_check(rel.refuses(&"tam") == "hostile" and rel.price_share(&"tam") > 1.0 and rel.price_share(&"hob") <= 1.0, "an enemy takes no gifts and asks more")
	# a promise kept and one broken
	var hob: Settlement.Person = town.folk[&"hob"]
	hob.wish = {"item": &"mushrooms", "n": 2, "pay": 5, "until": today + 1}
	hob.gold = 50
	rel.promise(&"hob")
	_check(rel.has_promised(&"hob") and int(hob.wish["until"]) >= today + rel.rules.promise_days, "his word given, he waits for it")
	rel.card(&"hob")["promise"]["until"] = today - 1
	liked = rel.score(&"hob")
	var name_was := rel.repute()
	rel.dawn()
	_check(not rel.has_promised(&"hob") and rel.score(&"hob") < liked and rel.repute() < name_was, "a broken promise costs him and the good name")
	# theft: his own things back are none, what is taken unseen is missed at dawn
	var chest := Vector3i.MAX
	for piece: Vector3i in town.home.pieces:
		if (town.home.pieces[piece]["data"] as Furnishing).slots > 0 and rel.owner_of(piece) == &"godric":
			chest = piece
	_check(chest != Vector3i.MAX, "the smith has a chest of his own")
	if chest != Vector3i.MAX:
		var ore := Settlement.item(&"iron_ore")
		liked = rel.score(&"godric")
		rel.moved(chest, ore, 4)
		rel.moved(chest, ore, -4)
		_check(rel.score(&"godric") == liked and int(rel.card(&"godric")["missed"]) == 0, "what the player put there himself he may take back")
		var smith := town.man(&"godric")
		for m in town.men():
			m.knight.position = Vector2(153, 97) * 16
		rel.moved(chest, ore, -3)
		_check(rel.score(&"godric") == liked and int(rel.card(&"godric")["missed"]) > 0, "unseen, nobody is angry yet")
		rel.dawn()
		_check(rel.score(&"godric") < liked, "in the morning he misses it")
		liked = rel.score(&"godric")
		smith.knight.position = Vector2(chest.x, chest.y + 1) * 16.0 + Vector2(8, 8)
		smith.doing = Townsman.Do.THINK
		rel.moved(chest, ore, -3)
		_check(rel.score(&"godric") < liked - 5.0, "caught at it, he is angry at once")
		smith.stand()
	# a favour, its reward, and what friends teach
	rel._move(&"hob", 45.0 - rel.score(&"hob"), me)
	var q := rel.quest(&"hob")
	_check(not q.is_empty() and not rel.finish_quest(&"hob", player), "a friend asks a favour; not taken on, it can't be done")
	rel.take_quest(&"hob")
	player.inventory.add(Settlement.item(q["item"]), int(q["n"]))
	liked = rel.score(&"hob")
	var had := player.inventory.count_of(Settlement.item(q["reward"]))
	_check(rel.finish_quest(&"hob", player) and rel.score(&"hob") > liked and player.inventory.count_of(Settlement.item(q["reward"])) == had + int(q["reward_n"]), "done: thanks and the reward")
	player.inventory.take(Settlement.item(q["reward"]), int(q["reward_n"]))
	var recipe := load("res://data/recipes/friend_iron_tools.tres") as Recipe
	_check(not rel.knows_recipe(recipe), "the smith keeps his craft to himself")
	rel._move(&"godric", 100.0, me)
	rel._move(&"godric", 100.0, me)
	town.minds._of_friendship(town.man(&"godric"))
	town.minds._of_friendship(town.man(&"godric"))
	_check(rel.knows_recipe(recipe), "a friend is taught it")
	# four things kept apart, and one book for each player
	hob.happy = 10.0
	hob.morale = 90.0
	liked = rel.score(&"hob")
	_check(rel.score(&"hob") == liked and rel.repute() != liked, "an unhappy man can be a good friend with a will to work")
	rel.happen(&"hob", &"protect", {}, "someone else")
	_check(rel.score(&"hob") == liked and rel.score(&"hob", "someone else") > 0.0, "each player has his own friends")
	var saved := rel.save_state()
	rel.books.clear()
	rel.load_state(saved)
	_check(rel.score(&"hob") == liked and rel.score(&"hob", "someone else") > 0.0 and rel.knows_recipe(recipe), "friendships are saved")
	# what they think of each other
	var bond := town.minds.bond(hob, &"godric")
	town.minds._neighbours()
	_check(absf(town.minds.bond(hob, &"godric") - bond) < 5.0, "and neighbours grow on each other slowly")
	rel.load_state(keep)
	town.take_people(folk_keep)


func _town_checks(town: Settlement, clock: Node) -> void:
	print("== the town")
	(get_first_node_in_group(&"fort") as Fort)._raise_starter()
	await _frames(4)
	town.survey()
	_check(town.folk.size() == 20, "twenty people live there")
	# The plan: every house clear of the walls and of each other, nothing standing in anything else.
	var inner := Rect2i(TownPlan.TOWN.position + Vector2i(2, 2), TownPlan.TOWN.size - Vector2i(4, 4))
	var rects: Array[Rect2i] = [HomeStarter.HOUSE]
	for id: StringName in TownPlan.BUILDINGS:
		var r: Rect2i = TownPlan.BUILDINGS[id]["rect"]
		_check(inner.grow(-TownPlan.CLEAR).encloses(r) and rects.all(func(o: Rect2i) -> bool: return not o.grow(1).intersects(r)),
			"%s stands clear of the walls and its neighbours" % id)
		rects.append(r)
	_check(TownPlan.YARD.all(func(row: Array) -> bool: return town.home.pieces.has(Vector3i(row[1].x, row[1].y, town.home.kind(StringName(row[0])).layer))), "and everything of the yards found its place")
	var hour: float = root.get_node("GameClock").get(&"elapsed")
	root.get_node("GameClock").call(&"set_phase", &"night", 10.0)
	town.home._light_windows()
	_check(town.home.window_light > 0.9 and not town.home.lit_windows.is_empty(), "there is light behind the windows when it gets dark")
	root.get_node("GameClock").call(&"set_phase", &"night", 0.7 * 75.0 * (root.get_node("GameClock").get(&"segments") as Vector3i).z)
	town.home._light_windows()
	_check(town.home.window_light == 0.0, "and none when all are in bed")
	root.get_node("GameClock").set(&"elapsed", hour)
	town.home._light_windows()
	var lost := PackedStringArray() # and everything of the houses, on its floor, in a corner or on a wall
	for id: StringName in TownPlan.BUILDINGS:
		for row: Array in TownPlan.BUILDINGS[id]["things"]:
			var on: Vector2i = (TownPlan.BUILDINGS[id]["rect"] as Rect2i).position + (row[1] as Vector2i)
			var there: Dictionary = town.home.pieces.get(Vector3i(on.x, on.y, town.home.kind(StringName(row[0])).layer), {})
			if there.is_empty() or there["id"] != StringName(row[0]):
				lost.append("%s %s %s" % [id, row[0], row[1]])
	_check(lost.is_empty(), "every piece of the houses stands where the plan has it (%s)" % ", ".join(lost))
	var signs := root.find_child("TownSigns", true, false) as TownSigns
	_check(signs.boards.size() == TownPlan.BUILDINGS.size() + 1 and signs.boards.values().all(func(b: Node2D) -> bool: return b.visible), "a board with its name hangs over every door")
	_mind_checks(town)
	_relation_checks(town)
	await _quarter_checks(town, clock)
	# They talk.
	var hob := town.man(&"hob")
	var bart := town.man(&"bart")
	clock.call(&"set_phase", &"day", 200.0)
	await create_timer(3.0).timeout
	for m: Townsman in [hob, bart]:
		m._get_up()
		m.role = &"work"
	hob.knight.position = TownPlan.SQUARE * 16.0
	bart.knight.position = hob.knight.position + Vector2(40, 0)
	player.global_position = hob.knight.position + Vector2(0, 40)
	hob.knight.visible = true
	bart.knight.visible = true
	town.talk.leave(hob)
	town.talk.leave(bart)
	var talks := town.talk.talked
	town.talk.start(hob, bart)
	_check(hob.chatting and bart.chatting, "two who meet fall to talking")
	var heard := {}
	var waited := 0.0
	while waited < 90.0 and (hob.chatting or bart.chatting):
		await process_frame
		waited += root.get_process_delta_time()
		for m: Townsman in [hob, bart]:
			var said := m.knight.get_node_or_null(^"SpeechBubble") as SpeechBubble
			if said and said.text != "":
				heard[m.data.id] = said.text
	_check(heard.size() == 2 and town.talk.talked > talks, "both have their say, then go back to their day (%s)" % str(heard.values()))
	var far := 0
	for c: Dictionary in town.talk._words["chats"]:
		for line: Array in c["lines"]:
			far += 1 if String(line[1]).length() > 75 or (line.size() > 2 and not SpeechBubble.EMOTES.has(line[2])) else 0
		for who: String in c["who"]:
			far += 0 if who == "any" or town.folk.has(StringName(who)) else 1
	_check(far == 0, "every line fits its bubble, every speaker is known")
	hob._worked = 0.0
	hob._wait = 0.0
	hob.role = &"work"
	var rested := false
	for k in 60:
		rested = rested or hob._pastime()
		hob._get_up()
	_check(rested, "they take a break from work")
	var sensible := true
	for m: Townsman in town.men():
		for part: StringName in [&"work", &"home", &"tavern", &"market", &"meal", &"together", &"feast", &"social", &"shop", &"stroll"]:
			m.role = part
			sensible = sensible and not m.pastimes().any(func(w: String) -> bool: return w in ["nap", "sleep"])
		m.role = &"work"
	var sky := get_first_node_in_group(&"weather") as Weather
	var before_sky := sky.current.id
	sky.set_weather(&"heavy_rain", true, 4)
	sensible = sensible and town.men().all(func(m: Townsman) -> bool: return not m.pastimes().any(func(w: String) -> bool: return w in ["sit", "drink", "fire"]))
	sky.set_weather(before_sky, true, 4)
	_check(sensible, "nobody naps by day or sits out in the rain")
	hob.role = &"work"
	hob._seat = town.seat_for(hob, &"sleep", &"hob")
	hob.doing = Townsman.Do.LIE
	hob._sit_down()
	_check(not hob.is_seated(), "nobody lies down before the night")
	var by_hour := true
	for h in 16:
		for id: StringName in town.folk:
			if id in [&"barnaby", &"wilkin"]: # (they sleep in: tests/folk_test.gd)
				continue
			by_hour = by_hour and (town.role(town.folk[id], h) in [&"sleep", &"watch"]) == (h >= town._night_from())
	_check(by_hour, "they sleep at night and only then")
	# The season makes the day.
	var days := {}
	var whole := true
	for of_year: StringName in [&"spring", &"summer", &"autumn", &"winter", &"long_dusk"]:
		var split: Vector3i = clock.call(&"segments_for", of_year, 7)
		var night := split.x + split.y
		var osrics := []
		for h in 16:
			osrics.append(Routine.role(&"osric", h, night, of_year, 1))
		days[of_year] = str(osrics)
		for part: StringName in [&"home", &"work", &"meal", &"together", &"market", &"evening", &"sleep"]:
			whole = whole and part in osrics
		for m: Townsman in town.men():
			for again in 6:
				for shared: bool in [false, true]:
					m.job = Routine.job(m.data, of_year, shared)
					whole = whole and m.work_place() != Vector2.INF
					if m.job.has("at"):
						for spot: Array in m.job["at"]:
							if town.grid.way(TownPlan.SQUARE * 16.0, Vector2(spot[0], spot[1]) * 16.0 + Vector2(8, 8), 14.0).is_empty():
								whole = false
								print("no way to ", spot, " ", m.job["label"])
	_check(whole, "in every season each has his work, a meal, the market, an evening and his sleep, all within reach")
	_check(days.values().all(func(d: String) -> bool: return days.values().count(d) == 1), "and no two seasons have the same day")
	_check(Routine.role(&"hob", 10, 12, &"spring", 7) == &"feast" and Routine.role(&"hob", 10, 12, &"spring", 8) == &"evening", "on the feast day they gather round the fire")
	for id: StringName in town.folk:
		var p: Settlement.Person = town.folk[id]
		_check(town.housing(p).is_empty() and town.has_workplace(p) and p.needs[&"safety"] and p.needs[&"warmth"],
			"%s has a house, a workplace, walls round him and a fire (%s)" % [id, town.housing(p)])
	# The hours: everyone on his way to where he should be.
	clock.call(&"set_phase", &"dusk", 160.0)
	_evening_checks(town, clock)
	var all_in := func() -> void: # tonight they all fancy the tavern
		for id: StringName in town.folk:
			(town.folk[id] as Settlement.Person).evening = [int(clock.day) * 16 + int(clock.call(&"segment")), &"tavern"]
	all_in.call()
	_check(town.role(town.folk[&"osric"]) == &"tavern" and town.role(town.folk[&"bart"]) == &"work", "in the evening they go to the tavern, where the cook works")
	var t := 0.0
	var seated := 0
	while t < 180.0 and seated < 6:
		clock.call(&"set_phase", &"dusk", 160.0)
		all_in.call()
		await create_timer(4.0).timeout
		t += 4.0
		seated = town.men().filter(func(m: Townsman) -> bool: return m.knight.rest.kind == RestPose.Kind.SIT).size()
	_check(seated >= 6, "%d of them sit there (%.0f s)" % [seated, t])
	var with_mugs := town.men().filter(func(m: Townsman) -> bool: return m._mug.visible)
	_check(with_mugs.size() >= 5, "with a mug before them (%d)" % with_mugs.size())
	# A drink for a rumour.
	var teller: Townsman = with_mugs[0]
	var purse := Settlement.item(Settlement.COIN)
	player.inventory.take(purse, 99999)
	_check(town.rumours.can_ask(teller) and not town.rumours.ask(teller, player), "no gold, no drink, no rumour")
	player.inventory.add(purse, 10)
	_check(town.rumours.ask(teller, player) and player.inventory.count_of(purse) == 10 - Rumours.COST, "for a drink he tells what he has heard")
	_check(not town.rumours.can_ask(teller), "once an evening")
	town.rumours.marks.clear()
	var tale := town.rumours.make("den")
	_check(town.rumours.marks.size() == 1 and tale.length() <= 62, "a den is on the map (%s)" % tale)
	var spawner := get_first_node_in_group(&"monster_spawner") as MonsterSpawner
	var den: Dictionary = town.rumours.marks[0]
	den["at"] = Vector2(196, 109) * 16.0 # (brought near, where the ground is loaded)
	town.rumours._fill(den)
	_check(den.has("beasts") and (den["beasts"] as Array).size() >= 4 and (den["beasts"] as Array).all(func(b: Monster) -> bool: return b is Goblin) and spawner != null, "and the beasts are there (%d)" % (den.get("beasts", []) as Array).size())
	for b: Monster in den.get("beasts", []):
		b.queue_free()
	await create_timer(1.3).timeout
	_check(town.rumours.marks.is_empty(), "cleared, it is off the map")
	var chests := (get_first_node_in_group(&"treasure") as BuriedTreasure).marks.size()
	_check(town.rumours.make("chest") == "" or (get_first_node_in_group(&"treasure") as BuriedTreasure).marks.size() == chests + 1, "a chest he hears of is really buried")
	for kind: String in ["fish", "trade"]:
		var words := town.rumours.make(kind)
		_check(words != "" and words.length() <= 62, words)
	t = 0.0
	var abed := 0
	while t < 180.0 and abed < 20:
		clock.call(&"set_phase", &"night", 100.0)
		await create_timer(4.0).timeout
		t += 4.0
		abed = town.men().filter(func(m: Townsman) -> bool: return m.knight.rest.kind == RestPose.Kind.LIE or m is Drunkard and m.is_dozing()).size()
	_check(abed == 20, "at night all are asleep (%d, %.0f s %s)" % [abed, t, town.men().filter(func(m: Townsman) -> bool: return m.knight.rest.kind != RestPose.Kind.LIE).map(func(m: Townsman) -> String: return "%s %d %s lost %d" % [m.data.id, m.doing, m.knight.position / 16.0, m._lost])])
	# Shares: what he keeps, what the town gets, what he sells.
	var osric: Settlement.Person = town.folk[&"osric"]
	var had := town.stored(&"barley")
	osric.goods = {&"barley": 100}
	osric.wares = {}
	town.share_out(osric)
	var kept := int(osric.data.keeps.get(&"barley", 0))
	_check(town.stored(&"barley") - had == roundi((100 - kept) * osric.data.commons_share) and int(osric.wares[&"barley"]) == Settlement.WARES
		and osric.has(&"barley") >= kept, "the harvest is divided: seed corn, the granary, the market")
	# The town's stores are for needs, not for goods to sell.
	var smith: Settlement.Person = town.folk[&"godric"]
	smith.goods = {}
	town.store(&"iron_ore", 40)
	town.store(&"charcoal", 20)
	town.store(&"iron_ingot", 20)
	town.store(&"iron_tools", 5)
	var ore := town.stored(&"iron_ore")
	for k in 6:
		town.work(smith)
	_check(town.stored(&"iron_ore") == ore and smith.goods.is_empty(), "the smith gets no ore from the stores for his own trade")
	town.draw(&"iron_ingot", 99)
	for k in 3:
		town.work(smith)
	_check(town.stored(&"iron_ore") < ore and town.stored(&"iron_ingot") > 0 and smith.has(&"iron_ingot") == 0, "but he works for the town when it runs short, and the town gets what he makes")
	# The merchant.
	var shop: Settlement.Person = town.folk[&"jocelin"]
	var all_gold := func() -> int:
		var n := 0
		for id: StringName in town.folk:
			n += (town.folk[id] as Settlement.Person).gold
		return n
	shop.gold = 7
	shop.wares = {}
	for id: StringName in town.folk:
		if id != &"jocelin":
			(town.folk[id] as Settlement.Person).gold = 0
			(town.folk[id] as Settlement.Person).wares = {}
	osric.wares = {&"barley": 12}
	town._market()
	_check(all_gold.call() == 7 and shop.gold >= 0 and int(shop.wares.get(&"barley", 0)) > 0 and osric.wares.has(&"barley"), "the merchant buys as long as his gold lasts; none comes from nowhere")
	var coin := Settlement.item(&"coin")
	player.inventory.take(coin, 9999)
	player.inventory.add(coin, 50)
	shop.gold = 5
	shop.wares = {&"torch": 3}
	var cost := Settlement.price(&"torch")
	_check(town.sell_to(player, shop, &"torch", 2) == 2 and player.inventory.count_of(coin) == 50 - 2 * cost and shop.gold == 5 + 2 * cost, "he sells to the player for gold")
	player.inventory.take(coin, 9999)
	_check(town.sell_to(player, shop, &"torch", 1) == 0, "no gold, no goods")
	var slot := 0
	while not player.inventory.slots[slot].is_empty():
		slot += 1
	player.inventory.put(slot, Settlement.item(&"wolf_pelt"), 30)
	var pay := town.offer(&"wolf_pelt")
	shop.gold = pay * 4 + 1
	_check(town.buy_from(player, shop, slot, 9999) == 4 and player.inventory.count_of(coin) == pay * 4 and shop.gold == 1, "and buys from him till his purse is empty")
	# A fortnight by itself: nobody starves, nobody is left without a coin for good.
	var fields := TownField.now.work
	Settlement.at_work = false # (nobody walks meanwhile: the field work is reckoned)
	for d in 14:
		fields.picks = 0 # (the calendar stands still here: a new day's baskets, and a few sheaves from the barn)
		fields.barn["wheat"] = 30.0
		for h in 16:
			town.pass_hour(h)
	Settlement.at_work = true
	var hungry := 0
	var sad := 0
	for id: StringName in town.folk:
		hungry += 0 if town.folk[id].needs[&"food"] else 1
		sad += 1 if town.folk[id].happy < 60.0 else 0
	_check(hungry == 0 and sad == 0, "after a fortnight all are fed and content (%d hungry, %d sad)" % [hungry, sad])
	# What is taken from him he misses.
	var tam: Settlement.Person = town.folk[&"tam"]
	var home := town.home
	for key: Vector3i in home.pieces.keys():
		if home.pieces[key]["id"] == &"single_bed" and TownPlan.rect_of(&"tam").has_point(Vector2i(key.x, key.y)):
			home.take_away(key)
	await _frames(2)
	town.survey()
	_check(not tam.needs[&"shelter"] and town.complaint(tam).contains("bed"), "without a bed he complains (%s)" % town.complaint(tam))
	var older := home.save_state()
	(older["pieces"] as Array).append([&"chest", Vector2i(140, 128), 0, [["res://data/items/iron_ore.tres", 7, 0, 0.0]]])
	older["town"] = 1
	var ore_before := town.stored(&"iron_ore")
	home.load_state(older)
	await _frames(2)
	_check(home.wall_at(Vector2i(135, 83)) == &"door", "a game from before the town was laid out anew gets the new one")
	_check(town.stored(&"iron_ore") >= mini(ore_before, 1), "with what lay in the old stores (%d)" % town.stored(&"iron_ore"))
	for key: Vector3i in home.pieces.keys():
		if home.pieces[key]["id"] == &"single_bed" and TownPlan.rect_of(&"tam").has_point(Vector2i(key.x, key.y)):
			home.take_away(key)
	var before := town.save_state()
	tam.gold = 999
	town.load_state(before)
	_check(tam.gold == int(before["people"][&"tam"]["gold"]), "saved and loaded")
	town.open_panel(town.man(&"jocelin"))
	_check((get_first_node_in_group(&"townsman_panel") as TownsmanPanel).visible, "a word with the merchant opens his wares")
	(get_first_node_in_group(&"townsman_panel") as TownsmanPanel).close()
	await _talk_checks(town)
	(get_first_node_in_group(&"fort") as Fort).clear()


## The market screen (TownsmanPanel).
func _market_checks(town: Settlement, her: Townsman) -> void:
	var m := get_first_node_in_group(&"townsman_panel") as TownsmanPanel
	var coin := Settlement.item(Settlement.COIN)
	her.person.gold = 100
	her.person.wares[&"carrot_seeds"] = 5
	player.inventory.add(coin, 60)
	await _frames(20)
	m._fill()
	_check(m._goods.size() == her.person.wares.size() and m.size.x >= 640.0, "a card for each thing she sells (%d)" % m._goods.size())
	m.group = ItemGroups.Group.FOOD
	m._fill()
	_check(m._goods.all(func(r: Dictionary) -> bool: return ItemGroups.of(r["item"]) == ItemGroups.Group.FOOD), "by kind")
	m.group = -1
	m._search.text = "carrot"
	m._fill()
	_check(m._goods.size() >= 1 and m._goods.size() < her.person.wares.size(), "by a word (%d)" % m._goods.size())
	m._search.text = ""
	m.order = 1
	m._fill()
	var up := true
	for i in range(1, m._goods.size()):
		up = up and m._goods[i]["price"] >= m._goods[i - 1]["price"]
	_check(up, "by price")
	m.order = 0
	m._fill()
	var seeds := Settlement.item(&"carrot_seeds")
	var had := player.inventory.count_of(seeds)
	var purse := player.inventory.count_of(coin)
	m.pick(&"carrot_seeds")
	m.amount = 3
	var cost := int(m._row(&"carrot_seeds")["price"])
	m._confirm()
	_check(player.inventory.count_of(seeds) == had + 3 and player.inventory.count_of(coin) == purse - 3 * cost and m.chosen == &"", "he buys three seeds")
	m.turn(true)
	_check(m.selling and not m._row(&"carrot_seeds").is_empty() and m._row(Settlement.COIN).is_empty(), "the other way round: what he has lies there, but not his coins")
	purse = player.inventory.count_of(coin)
	m.pick(&"carrot_seeds")
	m.amount = 2
	m._confirm()
	_check(player.inventory.count_of(seeds) == had + 1 and player.inventory.count_of(coin) > purse, "and he sells two")
	var key := InputEventAction.new()
	key.action = &"potion_health"
	key.pressed = true
	m._input(key)
	_check(not m.selling, "Q: buying again")
	m.close()
	await _frames(2)
	m.open_for(town.man(&"bart"))
	m.turn(true)
	_check(not m.selling, "nobody but the merchant buys")
	var card := m.card_rect(0).get_center()
	m._clicked(card, false)
	_check(m.chosen == m._goods[0]["id"], "a click on a card opens the trade box")
	m._clicked(m.FRAME.position + Vector2(20, 20), false)
	_check(m.chosen == &"" and m.visible, "a click beside it closes the box, not the shop")
	m._clicked(m.close_rect().get_center(), false)
	_check(not m.visible, "LEAVE closes the shop")
	m.close()
	await _frames(2)
	m.open_for(her)


## A blow on horseback: it doesn't make the horse bolt.
func _hit_in_the_saddle(horse: Mount) -> void:
	horse.velocity = Vector2.ZERO
	player._invulnerable = 0.0
	var from := player.global_position
	player.take_hit(2.0, from + Vector2(-20, 0))
	var top := 0.0
	for i in 60:
		await physics_frame
		top = maxf(top, horse.velocity.length())
	_check(player.is_riding() and top < 5.0 and player.global_position.distance_to(from) < 8.0, "a blow only nudges the horse (%.0f px, %.0f px/s)" % [player.global_position.distance_to(from), top])
	player.health = player.max_health


## What lies and lives in the river (docs/rivers.md, "Alive").
func _river_life(rivers: Rivers, waters: FishingWaters) -> void:
	var things := rivers.things
	var logs := things.things.filter(func(t: Dictionary) -> bool: return t["log"])
	_check(things.things.size() > 250 and logs.size() > 15, "rocks and sunken logs lie in the rivers (%d, %d logs)" % [things.things.size(), logs.size()])
	var dry := things.things.filter(func(t: Dictionary) -> bool: return rivers.bank_at(RiverThings.foot(t).position) > 0.3)
	_check(dry.size() < 4, "in the water, not on land (%d)" % dry.size())
	var again := RiverThings.new()
	again.rivers = rivers
	again.lay(null)
	_check(again.things.size() == things.things.size() and again.things[-1]["at"] == things.things[-1]["at"], "the same ones on every PC")
	again.free()
	var quick := INF
	var slow := 0.0
	for f: Dictionary in RiverMap.fords:
		for o: float in [20.0, 35.0]:
			var p := RiverMap.pace(f["river"], float(f["s"]) + o, 5.0)
			quick = minf(quick, p)
			slow = maxf(slow, p)
	_check(slow > quick * 1.25, "it runs quicker here than there (%.2f .. %.2f)" % [quick, slow])
	var rock: Dictionary = things.things.filter(func(t: Dictionary) -> bool: return String(t["name"]).begins_with("rock") and rivers.flow_at(RiverThings.foot(t).position).length() > 4.0)[0]
	var foot := RiverThings.foot(rock)
	_check(things.blocked(foot.position) and not waters.can_float(foot.position), "no boat goes over a rock")
	var was := player.global_position
	player.global_position = foot.position + Vector2(0, 70)
	player.reset_physics_interpolation()
	player.snap_camera()
	Wilds.of(self).settle()
	await create_timer(0.5).timeout
	await physics_frame
	_check(things.shown_count() > 0 and _solid(foot.position), "it stands there, and is solid (%d in sight)" % things.shown_count())
	var flow := rivers.flow_at(foot.position)
	var up := foot.position - flow.normalized() * (foot.size.x + 3.0)
	_check(things.round_them(up, flow).dot(flow.normalized()) < flow.length() * 0.6, "leaves go round it")
	things.ring(foot.position)
	_check(things.ring_count() > 0, "rings on the water")
	# the animals
	var spawner := get_first_node_in_group(&"critter_spawner") as CritterSpawner
	var of := func(id: String) -> CritterData: return (load("res://data/critters/%s.tres" % id) as CritterData)
	var tall := func(id: String) -> int:
		var d: CritterData = of.call(id)
		return d.frames.get_frame_texture(&"idle", 0).get_image().get_used_rect().size.y
	_check(tall.call("heron") <= 20 and tall.call("duck") <= 8 and tall.call("duckling") <= 5 and tall.call("kingfisher") <= 8 and tall.call("frog") <= 7, "none too large beside him (27 px)")
	spawner.set_process(false)
	var open := Vector2.INF
	for t in things.things:
		var at: Vector2 = t["at"] + flow.normalized() * 70.0
		if rivers.is_river(at) and rivers.bank_at(at) < -2.5 and not things.blocked(at, 20.0):
			open = at
			break
	player.global_position = open + Vector2(170, 0)
	player.snap_camera()
	var drake := spawner.family(of.call("duck"), open)
	drake._timer = 0.0
	for i in 40:
		await create_timer(0.05).timeout
	_check(is_instance_valid(drake) and drake._in_water(drake.global_position) and drake.global_position.distance_to(open) > 3.0, "ducks swim on the river")
	drake.startle_away(player.global_position)
	await create_timer(0.8).timeout
	_check(is_instance_valid(drake) and drake.doing == WaterBird.Doing.AWAY and drake.height > 4.0, "and fly up when he comes")
	var shallow := Vector2.INF
	for i in 400:
		var at := open + Vector2.RIGHT.rotated(i * 2.4) * (i * 0.5)
		if WaterBird.stands(rivers, at):
			shallow = at
			break
	_check(shallow != Vector2.INF, "a heron finds shallows to stand in")
	if shallow != Vector2.INF:
		var heron := spawner.spawn(of.call("heron"), shallow) as WaterBird
		heron.data = heron.data.duplicate()
		heron.data.flee_radius = 1.0
		heron._strike()
		await create_timer(2.0).timeout
		_check(is_instance_valid(heron) and heron.doing == WaterBird.Doing.SIT, "it stabs at a fish and stands again")
		heron.free()
	player.global_position = foot.position + Vector2(0, 150)
	player.snap_camera()
	for i in 5:
		await process_frame
	var rng := RandomNumberGenerator.new()
	var seat := things.perch(rock["at"], 4.0, rng)
	_check(not seat.is_empty() and float(seat["high"]) > 4.0, "a rock is a seat above the water")
	var frog := spawner.spawn(of.call("frog"), foot.position)
	frog.data = frog.data.duplicate()
	frog.data.flee_radius = 1.0
	frog.hop_to(seat["at"], seat["high"])
	await create_timer(0.8).timeout
	_check(absf(frog.height - float(seat["high"])) < 0.6, "a frog hops onto it")
	frog.free()
	var fisher := spawner.spawn(of.call("kingfisher"), seat["at"]) as WaterBird
	fisher.data = fisher.data.duplicate()
	fisher.data.flee_radius = 1.0
	fisher._sits = seat
	fisher.home = seat["at"]
	fisher.doing = WaterBird.Doing.SIT
	fisher._rng.seed = 3
	var dived := fisher.dive()
	_check(dived, "a kingfisher dives from it")
	if dived:
		await create_timer(2.6).timeout
		_check(is_instance_valid(fisher) and fisher.global_position.distance_to(seat["at"]) < 1.0 and fisher.visible, "and comes back to its seat")
	fisher.free()
	spawner.set_process(true)
	player.global_position = was
	player.reset_physics_interpolation()
	player.snap_camera()
	player.stamina = player.max_stamina
	player.mana = player.max_mana
	Wilds.of(self).settle()
	for i in 10:
		await physics_frame


## Talking (docs/town.md, Conversation): F opens it, he picks from a list, a farewell ends it.
func _talk_checks(town: Settlement) -> void:
	var her := town.man(&"jocelin")
	var talks := get_first_node_in_group(&"conversation") as Conversation
	her.stand()
	player.global_position = her.knight.position + Vector2(-18, 0)
	var zoom := player.zoom.now
	her.interact(Vector2.ZERO)
	await _frames(3)
	_check(talks.visible and player.talking and town.is_talking(her) and her.said != "", "F: they talk (%s)" % her.said)
	_check(talks.size.x > 300.0, "on the whole screen")
	var ids: Array = talks.choices().map(func(c: Dictionary) -> String: return c["id"])
	for id: String in ["shop", "how", "about", "news", "give", "bye"]:
		_check(ids.has(id), "one can choose %s" % id)
	for id: String in ["how", "about", "news"]:
		talks._letters = 999.0
		talks.choose(id)
		_check(her.said.length() > 3, "%s: %s" % [id, her.said])
	talks._letters = 999.0
	talks.choose("shop")
	_check(town.is_shopping(), "her wares open")
	await _market_checks(town, her)
	town.close_shop()
	await _frames(3)
	talks._letters = 999.0
	talks.choose("bye")
	for i in 60:
		await create_timer(0.1).timeout
		if not talks.visible:
			break
	await create_timer(1.0).timeout
	_check(not talks.visible and not player.talking, "a farewell ends it")
	_check(absf(player.zoom.now - zoom) < 0.05 and not CameraZoom.close, "and the view goes back (%.2f, %.2f)" % [player.zoom.now, zoom])
	# easy words, short lines
	var hard: Array[String] = []
	var re := RegEx.create_from_string("(?i)\\b(thou|thee|thy|thine|hath|doth|nay|aye|'tis|ere|shalt)\\b")
	var own := town.minds.said_by(&"osric", "talk", "greet")
	_check(own.size() > 1 and town.folk.keys().all(func(id: StringName) -> bool: return id == &"osric" or not (town.minds.said_by(id, "talk", "greet") as Array).any(func(l: String) -> bool: return l in own or l in town.minds.words["talk"]["greet"])), "everybody speaks with a voice of his own")
	_check(town.minds.words["voices"].values().all(func(v: Dictionary) -> bool: return v.keys().all(func(g: String) -> bool: return g in ["season", "self"] or (v[g] as Dictionary).keys().all(func(k: String) -> bool: return (town.minds.words[g] as Dictionary).has(k) or (town.minds.words["hunter_news"] as Dictionary).has(k)))), "every voice answers to things that are really asked")
	_check(town.folk.values().all(func(p: Settlement.Person) -> bool: return p.data.portrait != null and p.data.age > 0 and p.data.epithet != "" and p.data.still != null), "each has a face, an age and a figure of his own")
	_check(town.folk[&"rowan"].data.woman and town.folk[&"rowan"].data.say("He has his bow.") == "She has her bow." and town.minds.fill("{W} is here. Ask {whim}.", {"with": &"rowan"}) == "Rowan is here. Ask her."
		and town.minds.fill("{S} lost {shis} hat.", {"who": &"hob"}) == "Hob lost his hat.", "he and she are told apart")
	# old ties
	var osric: Settlement.Person = town.folk[&"osric"]
	var hodge: Settlement.Person = town.folk[&"hodge"]
	_check((town.minds.words["pairs"] as Array).all(func(two: Dictionary) -> bool: return (two["who"] as Array).all(func(id: String) -> bool: return town.folk.has(StringName(id)))) and town.minds.ties(&"rowan").size() == 6, "old ties are between people of the town")
	town.minds.grow(osric, hodge, -100.0)
	_check(town.minds.bond(osric, &"hodge") >= 80.0, "nothing parts the farmer and the herdsman")
	var tam: Settlement.Person = town.folk[&"tam"]
	town.minds.grow(tam, town.folk[&"aldous"], 100.0)
	_check(town.minds.bond(tam, &"aldous") <= 60.0, "the lamplighter and the alchemist never quite agree")
	for p: Settlement.Person in [osric, hodge]:
		p.goods.clear()
	osric.give(&"turnip", 5)
	hodge.give(&"milk", 9)
	var purse := osric.gold + hodge.gold
	var deal := town.minds.conversation(town.man(&"hodge"), town.man(&"osric"), {"kind": "pair", "with": &"osric", "item": &"", "n": 0})
	_check(not deal.is_empty() and not ", ".join((deal["lines"] as Array).map(func(l: Array) -> String: return l[1])).contains("{"), "the two talk when they meet")
	(deal["then"] as Callable).call()
	_check(osric.has(&"milk") == 1 and hodge.has(&"turnip") == 2 and osric.gold + hodge.gold == purse, "turnips for milk, and no coin")
	var said := town.minds.conversation(town.man(&"hob"), town.man(&"wat"), {"kind": "pair", "with": &"wat", "item": &"", "n": 0})
	for p: Settlement.Person in [town.folk[&"hob"], town.folk[&"wat"]]:
		p.plan = [-1, &"", &""]
		p.gold = maxi(p.gold, 20)
	Settlement.at_work = true
	(said["then"] as Callable).call()
	Settlement.at_work = false
	_check(town.folk[&"hob"].plan[1] == &"tavern" and town.folk[&"wat"].plan[2] == &"hob", "the miner and the woodcutter go drinking together")
	for path: String in ["res://data/town/talk.json", "res://data/town/speech.json"]:
		for hit in re.search_all(FileAccess.get_file_as_string(path)):
			hard.append(hit.get_string())
	_check(hard.is_empty(), "they speak plainly (%s)" % [hard.slice(0, 5)])


## The forest beyond the first map (docs/wilds.md): made from its seed as he comes near, gone behind him.
## Flying (docs/mounts.md).
func _griffin_checks() -> void:
	var griffin := get_first_node_in_group(&"mount_griffin") as Griffin
	var home := get_first_node_in_group(&"home") as Home
	griffin.load_state({})
	griffin._mind(Mount.Mind.STAND, 90.0)
	player.global_position = griffin.global_position + Vector2(0, 14)
	player.snap_camera()
	await _frames(3)
	_check(griffin.home.distance_to(Stable.NEST * 16.0) < 1.0 and player.interact_ahead() and griffin.rider == player, "the griffin lets him up at its nest")
	for f in Player.FACINGS:
		griffin.facing = f
		for high: float in [0.0, 1.0]:
			griffin.air = high
			for i in 12:
				griffin._step_on(0.06)
				griffin._paint(1.0)
				if griffin.seat().y > -24.0 or griffin.seat().y < -38.0 or absf(griffin.seat().x) > 6.0:
					_check(false, "the saddle is on its back (%s %.0f: %s)" % [f, high, griffin.seat()])
		griffin.air = 0.0
	_check(griffin.rig.spread > 0.0, "in the air its wings are open")
	for i in 60:
		griffin._step_on(0.05)
	griffin._ruffle = 0.0
	griffin._ruffle_in = 9.0
	for i in 12:
		griffin._step_on(0.05)
	_check(griffin.rig.spread == 0.0, "on the ground they are folded")
	griffin._ruffle_in = 0.0
	for i in 12:
		griffin._step_on(0.05)
	_check(griffin.rig.spread > 0.5, "but standing there it opens them now and then")
	var zoom := CameraZoom.now
	_check(not griffin.is_airborne() and griffin.leap(), "Space: it takes off")
	await create_timer(3.2).timeout
	_check(player.is_flying() and griffin.air == 1.0 and is_equal_approx(CameraZoom.now, CameraZoom.sky(Graphics.pixels(root))) and CameraZoom.now < 0.7 and CameraZoom.goal == zoom, "up there the view is a step out, always the same (%.2f)" % CameraZoom.now)
	_check(griffin.clip == &"hover", "standing in the air it hangs there on beating wings (%s)" % griffin.clip)
	var highest := -9.0
	var lowest := 9.0
	for i in 200: # ten seconds in one place
		griffin._step_on(0.05)
		highest = maxf(highest, griffin.rig.arm)
		lowest = minf(lowest, griffin.rig.arm)
		if griffin._carried > 0.0:
			lowest = 9.0
	_check(highest > 0.9 and lowest < -0.5, "and never stops beating while it doesn't move (%.1f to %.1f)" % [highest, lowest])
	_check(absf(griffin.scale.x * CameraZoom.now - zoom) < 0.02 and player.scale == griffin.scale, "but he stays as large on the screen")
	_check(griffin.z_index == Mount.ALOFT and player.z_index == Mount.ALOFT, "over every treetop")
	var health := player.health
	player._invulnerable = 0.0
	_check(player.take_hit(50.0, player.global_position + Vector2(9, 0)) == 0.0 and player.health == health, "nothing down there reaches him")
	_check(not player.zoom.step(1) and not player.use_held_item() and not player.click_world(player.global_position), "no tools up there")
	player.set_combat_stance(true, false)
	_check(player.is_flying() and not player.combat_stance, "and no jumping off")
	_check((get_first_node_in_group(&"save_game") as SaveGame).blocked() != "", "and no saving")
	# straight over his house and its walls
	player.global_position = Vector2(HomeStarter.HOUSE.get_center().x, HomeStarter.HOUSE.end.y + 6) * 16.0
	griffin.global_position = player.global_position
	var from := player.global_position
	Input.action_press(&"move_up")
	await create_timer(0.8).timeout
	_check(griffin.clip in [&"fly", &"glide"], "under way it flies stretched out (%s)" % griffin.clip)
	Input.action_release(&"move_up")
	await _hold([&"move_up"], 0.8)
	_check(from.y - player.global_position.y > 220.0, "it flies over houses (%d px)" % (from.y - player.global_position.y))
	player.global_position = Vector2(HomeStarter.HOUSE.get_center()) * 16.0
	await _frames(2)
	_check(griffin.leap() and griffin._spot != Vector2.INF and not home.is_indoor(Home.tile_at(griffin._spot)), "it doesn't land in the house but beside it")
	await create_timer(1.4).timeout
	_check(griffin.air == 0.0 and not player.is_flying() and player.scale == Vector2.ONE and player.z_index == 0 and player.collision_layer == player._ground_layer, "down again, he is as he was")
	_check(not home.is_indoor(player.current_cell()) and not player._in_something(), "on open ground (%s)" % player.current_cell())
	await create_timer(1.5).timeout
	_check(is_equal_approx(CameraZoom.now, zoom), "and the view is back")
	# over the lake
	griffin.leap()
	await create_timer(1.0).timeout
	var waters := get_first_node_in_group(&"fishing_waters") as FishingWaters
	var lake := Vector2.INF
	for y in range(80, 110):
		for x in range(180, 230):
			var at := Vector2(x, y) * 16.0
			if lake == Vector2.INF and waters.can_float(at) and waters.can_float(at + Vector2(170, 0)) and waters.can_float(at + Vector2(0, 170)) and waters.can_float(at - Vector2(0, 170)) and waters.can_float(at - Vector2(170, 0)):
				lake = at
	player.global_position = lake if lake != Vector2.INF else Vector2(200, 95) * 16.0
	var spot := griffin.landing_near(player.global_position)
	_check(spot == Vector2.INF or not waters.can_float(spot), "it won't land on the water")
	player.global_position = Vector2(180, 109) * 16.0
	griffin._ground(player)
	griffin.set_down()
	_check(not player.is_riding() and not CameraZoom.aloft and player.scale == Vector2.ONE, "off its back")
	# it comes when called, from anywhere
	griffin.load_state({})
	griffin._whistled = 0.0
	player.snap_camera()
	await create_timer(1.5).timeout
	_check(griffin.whistle() and griffin.air == 1.0, "he calls, it comes flying")
	var came := false
	for i in 600:
		await physics_frame
		if griffin.is_near(player) and griffin.air == 0.0:
			came = true
			break
	_check(came, "and settles beside him (%d px off)" % griffin.global_position.distance_to(player.global_position))


## Riding (docs/mounts.md).
func _mount_checks() -> void:
	var horse := get_first_node_in_group(&"mount") as Mount
	var home := get_first_node_in_group(&"home") as Home
	var was := player.global_position
	_check(horse != null and get_first_node_in_group(&"stable") != null, "his horse stands by the stable")
	var room := Rect2i(TownPlan.STABLE)
	var clear := true
	for y in range(room.position.y, room.end.y):
		for x in range(room.position.x, room.end.x):
			clear = clear and not home.is_taken(Vector2i(x, y))
	_check(clear, "nothing is built where the stable stands")
	player.set_combat_stance(false, false)
	horse.load_state({})
	horse._mind(Mount.Mind.STAND, 60.0)
	player.global_position = horse.global_position + Vector2(0, 14)
	await _frames(3)
	_check(player.interact_ahead() and player.is_riding() and horse.rider == player, "F beside it: up into the saddle")
	_check(not (player.get_node(^"Shadow") as CanvasItem).visible and player.sprite.position.y < -8.0, "he sits on its back")
	player.global_position = Vector2(148, 109) * 16.0
	await _hold([&"move_right"], 1.0)
	_check(horse.clip == &"walk" and player.velocity.x > player.max_speed + 10.0 and horse.global_position == player.global_position, "it trots faster than he walks (%d)" % player.velocity.x)
	var breath := player.stamina
	await _hold([&"move_left", &"sprint"], 1.5)
	_check(horse.clip == &"gallop" and -player.velocity.x > player.max_speed * player.sprint_multiplier + 30.0, "it gallops faster than he runs (%d)" % -player.velocity.x)
	_check(horse.stamina < 97.0 and player.stamina >= breath, "on its own stamina (%d)" % horse.stamina)
	horse.stamina = 0.5
	await _hold([&"move_right", &"sprint"], 0.9)
	_check(horse.spent and horse.velocity.length() <= horse.data.trot_speed + 2.0, "a spent horse only trots")
	horse.stamina = 100.0
	for f in Player.FACINGS:
		horse.facing = f
		for c in Mount.CLIPS:
			horse.clip = c
			for i in 8:
				horse.frame = i
				if horse.seat().y > -16.0 or horse.seat().y < -40.0 or absf(horse.seat().x) > 12.0:
					_check(false, "the saddle is on its back (%s %s %d: %s)" % [c, f, i, horse.seat()])
	horse.frame = 0
	horse.clip = &"idle"
	player.global_position = Vector2(HomeStarter.DOORS[0]) * 16.0 + Vector2(16, 40)
	await _hold([&"move_up"], 1.0)
	_check(not home.is_indoor(player.current_cell()) and player.is_riding(), "it won't go into the house")
	_check(not player.use_held_item() and not player.dash(Vector2.RIGHT) and not player.on_boards, "no tools and no dodging in the saddle")
	player.set_combat_stance(true, false)
	_check(player.combat_stance and not player.is_riding() and player.sprite.position.y > -40.0 and (player.get_node(^"Shadow") as CanvasItem).visible, "drawing his sword he jumps down")
	player.set_combat_stance(false, false)
	horse._mind(Mount.Mind.STAND, 60.0)
	_check(horse.take_up(player), "and up again")
	player._invulnerable = 0.0
	player.health = player.max_health
	player.take_hit(2.0, player.global_position + Vector2(20, 0))
	_check(player.is_riding(), "a light blow doesn't unseat him")
	await _hit_in_the_saddle(horse)
	player._invulnerable = 0.0
	player.take_hit(60.0, player.global_position + Vector2(20, 0))
	_check(not player.is_riding() and horse.mind == Mount.Mind.SHY, "a hard one throws him and the horse shies")
	player.health = player.max_health
	await _frames(40)
	# out on the road, far from the stable
	player.global_position = Vector2(180, 109) * 16.0
	player.snap_camera()
	horse.load_state({})
	horse._whistled = 0.0
	_check(horse.whistle(), "he whistles for it")
	var came := false
	for i in 480:
		await physics_frame
		if horse.is_near(player):
			came = true
			break
	_check(came, "it comes running (%d px off)" % horse.global_position.distance_to(player.global_position))
	var kept := horse.save_state()
	horse.global_position = horse.home
	horse.load_state(kept)
	_check(horse.global_position.distance_to(player.global_position) < 40.0, "where it was left is saved")
	await _griffin_checks()
	horse.take_up(player)
	player._knock_out()
	player._wake_at_camp()
	player._knocked_out = 0.0
	_check(not player.is_riding() and horse.global_position == horse.home, "knocked out, it goes home without him")
	player.global_position = was
	player.snap_camera()
	await _frames(3)


func _wilds_checks() -> void:
	print("== the wilds")
	var wilds := Wilds.of(self)
	_check(WildsGen.RECT.get_area() >= WildsGen.CORE.get_area() * 20, "the forest is twenty times the size")
	var yard_props: Array = []
	for y in range(floori(82 / 24.0), floori(107 / 24.0) + 1):
		for x in range(floori(-60 / 24.0), floori(-25 / 24.0) + 1):
			yard_props.append_array(wilds.data(Vector2i(x, y))["props"])
	_check(OldGraveyard.things().all(func(t: Array) -> bool: return yard_props.any(func(p: Array) -> bool: return p[0] == t[0] and p[1] == t[1])), "the old graveyard stands whole, across its chunks")
	var planned: Array = OldGraveyard.things().map(func(t: Array) -> Vector2: return t[1])
	var astray := yard_props.filter(func(p: Array) -> bool: return WildsGen.TREES.has(p[0]) and OldGraveyard.holds(Vector2i((p[1] / 16.0).floor())) and not p[1] in planned)
	_check(astray.is_empty(), "nothing grew through it by chance")
	for key: Vector2i in [Vector2i(-6, -4), Vector2i(20, 14)]:
		var a: Dictionary = wilds.gen.chunk(key)
		var b: Dictionary = wilds.gen.chunk(key)
		_check(str(a["props"]) == str(b["props"]), "the same land each time (%s, %d things)" % [key, (a["props"] as Array).size()])
	var back := player.global_position
	var far := Vector2(-300 * 16, 60 * 16)
	_check(not wilds.is_loaded(far), "what is far away isn't there yet")
	player.global_position = far
	player.snap_camera()
	wilds.settle()
	await _frames(4)
	_check(wilds.is_loaded(far) and wilds.chunk_at(far) != null, "it is there when he comes")
	var tree: Harvestable = null
	for h: Node in wilds.chunk_at(far).get_children():
		if h is Harvestable and (h as Harvestable).falls and not (h as Harvestable).drop_items.is_empty():
			tree = h
			break
	_check(tree != null, "with trees to fell")
	if tree:
		var at := tree.global_position
		var harvesting := get_first_node_in_group(&"harvesting") as Harvesting
		while is_instance_valid(tree) and not tree.is_breaking():
			harvesting.townsman_hit(tree, at + Vector2(16, 0))
		await create_timer(4.0).timeout
		player.global_position = back
		player.snap_camera()
		wilds.settle()
		await create_timer(1.5).timeout
		_check(not wilds.is_loaded(far), "it goes again behind him")
		player.global_position = far
		player.snap_camera()
		wilds.settle()
		await create_timer(2.0).timeout
		var again := false
		for h: Node in wilds.chunk_at(far).get_children():
			if h is Harvestable and (h as Harvestable).falls and (h as Node2D).global_position.distance_to(at) < 2.0 and not h.is_queued_for_deletion():
				again = true
		_check(not again, "the tree he felled stays felled")
	# from the air it is all pictures; where he lands it is real
	var griffin := get_first_node_in_group(&"mount_griffin") as Mount
	player.global_position = Vector2(-60, 90) * 16.0
	player.snap_camera()
	wilds.settle()
	await _frames(4)
	griffin.global_position = player.global_position + Vector2(8, 0)
	_check(griffin.take_up(player) and griffin.leap(), "he takes off in the wilds")
	await create_timer(3.0).timeout
	_check(wilds.far.flat and wilds.far.covers(wilds._view()), "from the air the forest is pictures (%d)" % wilds.far.count())
	_check(wilds.chunks().values().all(func(c: Node2D) -> bool: return not c.visible), "the real trees are out of the way")
	var gaps := 0
	Input.action_press(&"move_left")
	for n in 240:
		await process_frame
		gaps += 0 if wilds.far.covers(wilds._view()) else 1
	Input.action_release(&"move_left")
	_check(gaps == 0, "no gap opens under him (%d frames)" % gaps)
	await create_timer(1.0).timeout
	griffin.leap()
	await create_timer(3.5).timeout
	_check(griffin.air == 0.0 and not wilds.far.flat and wilds.is_loaded(player.global_position), "he comes down where the land is real")
	if wilds.chunk_at(player.global_position):
		_check(wilds.chunk_at(player.global_position).visible and wilds.chunk_at(player.global_position).get_child_count() > 50, "among real trees")
	griffin._ground(player)
	griffin.set_down()
	griffin.load_state({})
	player.global_position = back
	player.snap_camera()
	wilds.settle()
	await _frames(4)


## The test board of Crown & Conquest, played with the mouse (the rules themselves: tests/conquest_test.gd).
func _conquest_checks() -> void:
	print("crown & conquest")
	var p := get_first_node_in_group(&"player") as Player
	var s := ConquestScreen.of(self)
	var view := s._board
	var key := InputEventAction.new()
	key.action = &"debug_conquest"
	key.pressed = true
	Input.parse_input_event(key)
	for i in 4:
		await process_frame
	_check(s.visible and p.talking and s.step == ConquestScreen.Step.SETUP, "F9 opens the test board")
	var tile := func(cell: Vector2i) -> Vector2: return s._off() + ConquestScreen.BOARD_AT + view.foot(ConquestDeployment.on_board(cell, s.side, s.game.rules))
	var in_box := func(id: StringName) -> Vector2: return s._off() + s._shelf(s._shown().find(ConquestBook.unit(id))).get_center()
	var right := true
	for y in 8:
		for x in 8:
			right = right and view.square_at(view.foot(Vector2i(x, y))) == Vector2i(x, y)
	_check(right, "each hexagon is found under the mouse")
	await _mouse_drag(in_box.call(&"militia"), tile.call(Vector2i(3, 0)))
	_check(s.box().army().units.size() == 1 and s.box().army().at(Vector2i(3, 0)) == 0, "a figurine is dragged onto a tile")
	await _mouse_drag(tile.call(Vector2i(3, 0)), tile.call(Vector2i(5, 1)))
	_check(s.box().army().units.size() == 1 and s.box().army().at(Vector2i(5, 1)) == 0, "and to another")
	await _mouse_drag(in_box.call(&"spearman"), tile.call(Vector2i(5, 1)))
	_check(s.box().army().units.size() == 1 or s.box().army().units[0]["cell"] != s.box().army().units[1]["cell"], "never two on one tile")
	s.press("clear")
	await _mouse_drag(in_box.call(&"militia"), tile.call(Vector2i(3, -2)))
	_check(s.box().army().units.is_empty(), "not outside his rows")
	s.ready_up()
	_check(s.step == ConquestScreen.Step.SETUP and s._note != "", "an empty army can't be ready")
	s.press("against")
	s.place(&"militia", Vector2i(3, 0))
	s.take_off(Vector2i(3, 0))
	s.place(&"dire_wolf", Vector2i(3, 0))
	s.ready_up()
	_check(s.step == ConquestScreen.Step.SETUP and s.side == 1 and view.actors.is_empty(), "both by hand: now the other side, and the first army is out of sight")
	s.place(&"militia", Vector2i(3, 0))
	s.ready_up()
	_check(s.step == ConquestScreen.Step.REVEAL and s.side == 0 and view.actors.size() == 2, "both ready: both are seen")
	s._t = 3.2
	for i in 3:
		await process_frame
	_check(s.step == ConquestScreen.Step.FIGHT and view.awake == 1.0, "they wake up and fight")
	s.skip()
	_check(s.step == ConquestScreen.Step.DONE and s.game.result.winner == 0 and s.box().spare() == s.box().owned, "a dire wolf beats a man of the militia, and all figurines are back in their box")
	s.again()
	_check(s.step == ConquestScreen.Step.SETUP and s.game.phase == ConquestMatch.Phase.DEPLOY and not s.box().army().units.is_empty(), "again, with the same army")
	s.press("against")
	_check(s.against == ConquestScreen.Against.WATCH, "or only watch")
	s.ready_up()
	s._t = 3.2
	for i in 3:
		await process_frame
	s.give_up()
	_check(s.step == ConquestScreen.Step.FIGHT, "giving up asks first")
	s.give_up()
	_check(s.step == ConquestScreen.Step.DONE and s.game.result.winner == 1 and s.game.result.gave_up == 0, "who gives up has lost")
	s.close()
	await _frames(2)
	_check(not s.visible and not p.talking and s.step == ConquestScreen.Step.OFF, "and he is back in the world")
	# the coats of arms: who belongs together
	s.open_test()
	s.press("clear")
	for row: Array in [["militia", 2], ["shield_bearer", 3], ["dire_wolf", 6]]:
		s.place(StringName(row[0]), Vector2i(row[1], 0))
	var look := func(at: Vector2) -> void:
		var m := InputEventMouseMotion.new()
		m.position = at
		s._gui_input(m)
		s._process(0.016)
	s._only = ConquestBook.synergy(&"wildfolk") # (so that he is in view)
	look.call(in_box.call(&"axeman"))
	_check(s._then != null and s._then.step_of(&"wildfolk") == 0 and s._board.tags.size() == 2, "pointing at one shows with whom he would make a bonus (%d)" % s._board.tags.size())
	s._only = null
	s._hand = &"axeman"
	s._process(0.016)
	_check(s._board.gold.size() == 2, "and where standing would bring one (%d)" % s._board.gold.size())
	s._hand = &""
	s.place(&"axeman", Vector2i(4, 0))
	_check(s._lit.has(&"wildfolk") and s._lit.has(&"shield_wall"), "a bonus that comes together shines")
	look.call(s._off() + s._bonus_rect(0).get_center())
	_check(s._over_bonus != null and s._board.tags.size() >= 2, "pointing at a bonus shows who makes it up")
	s._down()
	_check(s._only == s._over_bonus and s._in_box().size() > 0 and s._in_box().all(func(d: FigurineData) -> bool: return s._belongs(d, s._only)), "a click: only those in the box (%d)" % s._in_box().size())
	s._down()
	_check(s._only == null, "once more: all")
	look.call(s._off() + s._people_rect(3).get_center())
	s._down()
	_check(s._only != null and s._only.id == &"wildfolk" and s._shown().all(func(d: FigurineData) -> bool: return &"wildfolk" in d.factions()), "a people's coat of arms over the box: only that people")
	s._down()
	FigurineSort.choose(FigurineSort.By.NAME)
	var names := s._men().map(func(m: Array) -> String: return (m[0] as FigurineData).display_name)
	_check(names.size() == 4 and range(1, 4).all(func(i: int) -> bool: return names[i - 1] < names[i]), "his army stands in a list, sorted like the box %s" % [names])
	look.call(s._off() + s._man_rect(0).get_center())
	_check(s._thought() == (s._men()[0][0] as FigurineData).id, "pointing at one in the list shows him")
	var rmb := InputEventMouseButton.new()
	rmb.button_index = MOUSE_BUTTON_RIGHT
	rmb.pressed = true
	rmb.position = s._off() + s._man_rect(0).get_center()
	s._gui_input(rmb)
	_check(s._men().size() == 3, "a right click there takes him off")
	FigurineSort.choose(FigurineSort.By.POINTS)
	s._row = 999
	_check(not s._shown().is_empty() and s._shown()[-1] == s._in_box()[-1], "scrolled to its end the box shows the last ones")
	s._row = 0
	s.close()
	await _frames(2)


## Crown & Conquest in the town: everybody's box, the carver, trading, a match in a talk, matches at the tables, the book.
func _conquest_town_checks() -> void:
	print("crown & conquest in the town")
	var p := get_first_node_in_group(&"player") as Player
	var town := get_first_node_in_group(&"settlement") as Settlement
	var club := ConquestClub.of(self)
	var clock := root.get_node(^"GameClock")
	var home := town.home
	var rel := town.relations
	clock.call(&"set_phase", &"day", 60.0)
	Settlement.at_work = false
	home.clear()
	HomeStarter.furnish(home)
	await _frames(4)
	town.survey()
	club.tables.clear()
	_check(club.profiles.size() == 20 and club.profiles.keys().all(func(id: StringName) -> bool: return club.profile(id).interest <= 0.0 or club.can_play(club.box(id))), "all the townsfolk have a nature and a box of their own")
	_check(club.stock.size() >= club.rules.stock_size - 3, "the carver has %d kinds" % club.stock.size())
	_check(club.tables.all_tables().size() == 3 and club.tables.all_tables().all(func(k: Vector3i) -> bool: return TownPlan.building_at(Vector2i(k.x, k.y)) == &"tavern"), "three tables in the tavern (%d)" % club.tables.all_tables().size())
	_check(p.figurines.has_starter and p.figurines.problems().is_empty(), "the hunter has his free figurines")
	# what they answer
	var bart := town.man(&"bart")
	bart._get_up()
	bart.errand = {}
	rel.card(&"bart")["score"] = 0.0
	club.played_on.erase(&"bart")
	for part: StringName in [&"work", &"together", &"market", &"meal", &"social", &"tavern", &"stroll", &"home", &"sleep"]:
		bart.role = part
		_check(club.answer(bart)[0], "he plays wherever he is asked (%s)" % part)
	_check(town.men().all(func(m: Townsman) -> bool: return m == bart or m.table_game != null or m.doing == Townsman.Do.LIE or rel.level_id(m.data.id) == &"hostile" or club.answer(m)[0]), "and so does everybody else in the town")
	rel.card(&"bart")["score"] = -90.0
	_check(club.answer(bart) == [false, "cold"], "but nobody plays with somebody he can't stand")
	rel.card(&"bart")["score"] = 20.0
	bart.role = &"work"
	# F: rather the one before him than the bench he sits on
	var words_ := get_first_node_in_group(&"conversation") as Conversation
	var seat := town.seat_near(bart, TownPlan.SQUARE * 16.0, 12.0 * 16.0, false)
	bart._seat = seat
	bart.doing = Townsman.Do.SIT
	bart._sit_down()
	_check(bart.is_seated(), "Bart sits on a bench")
	for off: Vector2 in [Vector2(0, 14), Vector2(0, 22), Vector2(14, 10)]:
		p.global_position = bart.knight.position + off
		p.facing = Player.facing_from(-off)
		_check(p.interact_ahead() and words_.visible and not p.is_resting(), "F before him (%s): a talk, not a seat" % off)
		words_.close()
		await _frames(2)
	p.facing = &"south"
	p.global_position = bart.knight.position + Vector2(0, 22)
	_check(town.faced(p) == null, "with his back to him it is nobody he talks to")
	bart._get_up()
	# nobody stands in anybody: he steps aside, and goes round
	var open := TownPlan.SQUARE * 16.0 + Vector2(-56, 40)
	p.global_position = open + Vector2(200, 0)
	var hob := town.man(&"hob")
	hob._get_up()
	hob.doing = Townsman.Do.REST
	bart.doing = Townsman.Do.REST
	bart.knight.position = open
	hob.knight.position = open + Vector2(3, 1)
	for i in 60:
		bart._make_room(1.0 / 60.0)
		hob._make_room(1.0 / 60.0)
	_check(Townsman.nearness(bart.knight.position, hob.knight.position) > 0.9, "two who stood in each other step apart (%s)" % (bart.knight.position - hob.knight.position))
	bart.knight.position = open
	hob.knight.position = open + Vector2(32, 0)
	var closest := 9.0
	if bart.go(open + Vector2(72, 0), 10.0, Townsman.Do.REST):
		for i in 240:
			if bart.doing != Townsman.Do.WALK:
				break
			bart._walk(1.0 / 60.0)
			closest = minf(closest, Townsman.nearness(bart.knight.position, hob.knight.position))
	_check(closest > 0.85 and closest < 9.0 and bart.knight.position.x > open.x + 50.0, "he goes round whoever is in his way (%.2f, %d px on)" % [closest, bart.knight.position.x - open.x])
	# a bubble hides no hunter
	p.global_position = bart.knight.position + Vector2(0, -24)
	var bubble := SpeechBubble.say(bart.knight, "The soup is hot, my friend. Sit down and eat with us.", 36.0, 30.0)
	await create_timer(0.8).timeout
	_check(bubble.see_through > 0.9 and absf(bubble._slip) > 0.9, "a bubble before the hunter slides aside and turns clear")
	p.global_position = bart.knight.position + Vector2(0, 40)
	await create_timer(0.8).timeout
	_check(bubble.see_through < 0.1, "and is paper again when he is out from behind it")
	bubble.free()
	# a match in a talk
	p.global_position = Vector2(140, 136) * 16.0
	p.reset_physics_interpolation()
	bart.knight.position = p.global_position + Vector2(20, 0)
	var talk := get_first_node_in_group(&"conversation") as Conversation
	town.converse(bart)
	await _frames(3)
	_check(talk.visible and talk.choices().any(func(c: Dictionary) -> bool: return c["id"] == "play") and not talk.choices().any(func(c: Dictionary) -> bool: return c["id"] == "figures"), "he can be asked for a game, but sells no figurines")
	talk.choose("play")
	talk._letters = 999.0
	talk._bye = 0.05
	var s := ConquestScreen.of(self)
	for i in 60:
		if s.visible:
			break
		await _frames(1)
	_check(s.visible and not talk.visible and s.kind == ConquestScreen.Kind.TOWN and s.rival == bart and p.talking, "the talk makes way for the board")
	var before: float = rel.score(&"bart")
	var had := p.figurines.owned.duplicate()
	s.ready_up()
	_check(s.step == ConquestScreen.Step.REVEAL and ConquestDeployment.problems(s.game.army(1), club.rules, club.box(&"bart").owned).is_empty(), "his army is from his own box")
	s._t = 3.2
	for i in 3:
		await process_frame
	s.skip()
	await _frames(2)
	_check(s.step == ConquestScreen.Step.DONE and int(club.records.book("me")["n"]) == 1 and int(club.records.against("bart", "me")["n"]) == 1, "the match stands in the book")
	_check(rel.score(&"bart") > before and s._words != "" and s._words != s._words.to_upper(), "he likes that, and has something to say: %s" % s._words)
	_check(p.figurines.owned == had and p.figurines.spare() == p.figurines.owned.duplicate() or p.figurines.owned == had, "nobody has lost a figurine")
	var once: float = rel.score(&"bart") - before
	s.again()
	_check(s.step == ConquestScreen.Step.SETUP, "and again")
	before = rel.score(&"bart")
	s.ready_up()
	s.close()
	await _frames(2)
	_check(int(club.records.against("bart", "me")["won"]) >= 1 and int(club.records.book("me")["n"]) == 2 and not s.visible and not p.talking, "who gets up in the middle has lost")
	_check(rel.score(&"bart") - before < maxf(once, 3.0), "the second match of a day counts for less")
	for i in 12:
		club.settle(club.play(&"bart", p.figurines.army(), i, p.figurines.owned, Relations.ME, "You"))
	_check(rel.score(&"bart") - before < 16.0, "and a day has its limit (%.1f)" % (rel.score(&"bart") - before))
	_check(club.play(&"bart", ConquestArmy.from_data([["hollow_king", 3, 0]]), 1, p.figurines.owned, Relations.ME, "You").is_empty(), "an army that isn't his isn't allowed")
	# the carver
	var ansel := town.man(&"ansel")
	ansel._get_up()
	bart.knight.position = Vector2(150, 126) * 16.0
	ansel.knight.position = p.global_position + Vector2(20, 0)
	town.converse(ansel)
	await _frames(3)
	_check(["figures", "sell_figures", "swap", "play"].all(func(id: String) -> bool: return talk.choices().any(func(c: Dictionary) -> bool: return c["id"] == id)), "the carver shows, buys, trades and plays")
	talk.choose("figures")
	await _frames(3)
	var shop := FigurineTradeScreen.of(self)
	_check(shop.visible and shop.mode == &"buy", "his shelf opens")
	var kind: StringName = club.stock[0]["id"]
	var left := club.in_stock(kind)
	var coin := Settlement.item(Settlement.COIN)
	p.inventory.take(coin, p.inventory.count_of(coin))
	club.deal(&"buy", &"ansel", {}, {kind: 1}, 0, p)
	_check(p.figurines.owned == had and club.in_stock(kind) == left, "nothing without coin")
	var empty_slot := p.inventory.slots.find(p.inventory.slots.filter(func(x: ItemStack) -> bool: return x.item == null)[0]) if p.inventory.slots.any(func(x: ItemStack) -> bool: return x.item == null) else 38
	p.inventory.put(empty_slot, coin, 500)
	var cost := club.price_here(kind)
	shop._chosen = kind
	shop.trade()
	await _frames(2)
	_check(p.inventory.count_of(coin) == 500 - cost and p.figurines.count(kind) == int(had.get(kind, 0)) + 1 and club.in_stock(kind) == left - 1, "one bought for %d" % cost)
	_check(p.figurines.story[0]["how"] == &"bought", "and written down how he got it")
	club.deal(&"sell", &"ansel", {kind: 1}, {}, 0, p)
	_check(p.figurines.count(kind) == int(had.get(kind, 0)) and p.inventory.count_of(coin) < 500 and club.in_stock(kind) == left, "sold again, at a loss (%d of 500)" % p.inventory.count_of(coin))
	_check(ConquestBook.units().all(func(d: FigurineData) -> bool: return club.pays(d.id) < roundi(club.price(d.id) * 0.7)), "there is no money to be made from buying and selling")
	shop.close()
	await _frames(2)
	# trading
	var his := club.box(&"ansel")
	var one: StringName = &""
	for id: StringName in his.owned:
		if not id in club.profile(&"ansel").favourites and ConquestBook.unit(id).rarity == FigurineData.Rarity.UNCOMMON:
			one = id
	if one == &"":
		one = &"wolf"
		his.owned[one] = 2
	rel.card(&"ansel")["score"] = 20.0
	_check(not club.judge(&"ansel", {&"militia": 1}, {one: 1}, 0)[0], "one militia for a better one: no")
	_check(club.judge(&"ansel", {&"militia": 1}, {one: 1}, 200)[0], "with enough gold on top: yes")
	_check(not club.judge(&"ansel", {&"militia": 1}, {}, -1000)[0], "he doesn't give what he hasn't got")
	_check(not club.judge(&"ansel", {}, his.owned, 99999)[0], "and never all he has: he keeps an army")
	_check(club.profile(&"ansel").favourites.is_empty() or his.count(club.profile(&"ansel").favourites[0]) == 0 or club.judge(&"ansel", {}, {club.profile(&"ansel").favourites[0]: 1}, 99999) == [false, "deal_loved", 0], "nor his favourite, to a stranger")
	var n := his.count(one)
	var militia := his.count(&"militia")
	club.deal(&"swap", &"ansel", {&"militia": 1}, {one: 1}, 200, p)
	_check(p.figurines.count(one) == int(had.get(one, 0)) + 1 and p.figurines.count(&"militia") == int(had[&"militia"]) - 1 and his.count(one) == n - 1 and his.count(&"militia") == militia + 1, "both boxes change")
	_check(not p.figurines.problems().is_empty(), "his army misses one now, and he is told")
	p.figurines.add(&"militia", 1, &"gift")
	club.stock_day = club.day()
	var shelf := club.stock.duplicate(true)
	club._dawn()
	_check(club.stock == shelf, "the shelf stays the same for some days")
	var folk_had := {}
	var purses := 0
	for id: StringName in club.profiles:
		folk_had[id] = club.box(id).owned.values().reduce(func(a: int, b: int) -> int: return a + b, 0)
		town.folk[id].gold += 100 if id != ConquestClub.CARVER else 0
		purses += town.folk[id].gold
	for i in 30:
		club._they_buy()
	var bought := 0
	var paid := 0
	for id: StringName in club.profiles:
		bought += club.box(id).owned.values().reduce(func(a: int, b: int) -> int: return a + b, 0) - int(folk_had[id])
		paid += town.folk[id].gold
	var gone := 0
	for x: Dictionary in shelf:
		gone += int(x["n"]) - club.in_stock(x["id"])
	_check(bought > 0 and bought == gone and paid == purses, "the townsfolk buy from the carver, too, with their own gold (%d)" % bought)
	for i in 40:
		club._they_swap()
	_check(club.profiles.keys().all(func(id: StringName) -> bool: return club.profile(id).interest <= 0.0 or club.can_play(club.box(id))), "and swap, and still everybody has an army")
	club.stock_day = club.day() - club.rules.stock_days
	club._dawn()
	_check(club.stock != shelf and club.stock.size() >= club.rules.stock_size, "then something new comes")
	# a match at a table
	var tables := club.tables
	var green: Vector3i = tables.all_tables()[0]
	var asked := tables.place_for(town.man(&"tam"), town.man(&"godric"))
	_check(asked in tables.all_tables(), "among themselves they play in the tavern")
	var tam := town.man(&"tam")
	var godric := town.man(&"godric")
	var near := Vector2(green.x + 2, green.y + 3) * 16.0
	for m: Townsman in [tam, godric]:
		m._get_up()
		m.errand = {}
		m.knight.position = near + Vector2(20 if m == tam else -20, 0)
	p.global_position = near + Vector2(0, 16)
	p.reset_physics_interpolation()
	Settlement.at_work = true
	for i in 400: # (until they know what hour it is)
		await _frames(1)
		if town.grid.ready_once and godric.role == town.role(godric.person) and tam.role == town.role(tam.person):
			break
	var g := tables.sit_down(godric, tam, green)
	_check(g != null and not tables.is_free(green) and tables.sit_down(town.man(&"hob"), town.man(&"wat"), green) == null and club.answer(tam) == [false, "at_table"], "two sit down, the table is theirs")
	Engine.time_scale = 4.0
	for i in 2400:
		if g.state >= ConquestTableGame.State.SETUP:
			break
		await _frames(1)
	_check(g.state == ConquestTableGame.State.SETUP and godric.is_seated() and tam.is_seated() and godric.knight.facing != tam.knight.facing, "both sit, opposite each other (%s)" % g.state)
	for i in 3000:
		if g.state >= ConquestTableGame.State.FIGHT and g.game.fight.tick > 30:
			break
		await _frames(1)
	_check(tables._view.has(g) and home.use(green) and s.visible and s.kind == ConquestScreen.Kind.WATCH, "little figures fight on the table, and he looks on")
	s.close()
	await _frames(2)
	_check(g.state == ConquestTableGame.State.FIGHT, "they play on")
	var digest := ConquestMatch.between_two(g.armies[0], g.armies[1], g.dice[0], null, g.dice[1]).digest
	p.global_position = Vector2(163, 148) * 16.0 # far off, but inside the walls: in the forest wolves got him now and then
	p.reset_physics_interpolation()
	var many := int(club.records.book("godric")["n"])
	for i in 6000:
		if g.state >= ConquestTableGame.State.OVER:
			break
		await _frames(1)
	Engine.time_scale = 1.0
	_check(g.game.result != null and g.game.result.digest == digest, "seen or not, it is the same match")
	_check(int(club.records.book("godric")["n"]) == many + 1 and int(club.records.against("tam", "godric")["n"]) == 1, "and stands in their books")
	g.leave()
	await _frames(2)
	_check(tables.is_free(green) and godric.table_game == null and not godric.is_seated(), "the table is free again")
	g = tables.sit_down(godric, tam, green)
	var turn: int = home.pieces[green]["turn"]
	home.take_away(green, false)
	await _frames(3)
	_check(g.state == ConquestTableGame.State.GONE and tam.table_game == null and int(club.records.book("godric")["n"]) == many + 1, "taken away under their hands: no match, and nobody hangs in the air")
	home.put(&"conquest_table", Vector2i(green.x, green.y), turn)
	Settlement.at_work = false
	# the book
	var book := ConquestBookScreen.of(self)
	book.open()
	await _frames(2)
	_check(book.visible and p.talking and book._list.size() == ConquestBook.units().size(), "the book opens: %d figurines" % book._list.size())
	book.f_own = 1
	book._find()
	_check(book._list.size() == p.figurines.owned.size() and book._list.all(func(d: FigurineData) -> bool: return p.figurines.count(d.id) > 0), "only his own (%d)" % book._list.size())
	book.f_own = 0
	book.f_rarity = 5
	book._find()
	_check(book._list.size() == ConquestBook.units().filter(func(d: FigurineData) -> bool: return d.rarity == 5).size(), "only the mythic ones")
	book.f_rarity = -1
	book.f_faction = 0
	book.f_role = FigurineData.Role.ARCHER
	book._find()
	_check(book._list.size() == 3, "the archers of the kingdom (%d)" % book._list.size())
	book.f_faction = -1
	book.f_role = -1
	book._word.text = "wol"
	book._find()
	_check(book._list.size() == 2, "by name")
	book._word.text = ""
	book._find()
	for i in 5:
		book.turn_to(i)
		await _frames(2)
	await create_timer(0.6).timeout
	_check(book.section == 4 and book._turn >= 1.0, "all five ribbons")
	book.close()
	await _frames(2)
	_check(not book.visible and not p.talking, "shut")
	# saving
	var kept: Dictionary = club.save_state()
	kept = bytes_to_var(var_to_bytes(kept))
	var boxes := club.box(&"bart").owned.duplicate()
	var played := int(club.records.book("me")["n"])
	var on_shelf := club.stock.duplicate(true)
	club.box(&"bart").owned.clear()
	club.records.of.clear()
	club.stock.clear()
	club.load_state(kept)
	_check(club.box(&"bart").owned == boxes and int(club.records.book("me")["n"]) == played and club.stock == on_shelf, "boxes, records and the shelf are saved")
	club.boxes.clear()
	club.load_state({})
	_check(club.can_play(club.box(&"bart")) and club.box(&"bart").owned != {}, "in an older game everybody gets his box now")
	home.clear()
	Settlement.at_work = false


func _zoom_checks() -> void:
	print("== zoom")
	_check(CameraZoom.steps(3.0) == PackedFloat32Array([2.0 / 3.0, 1.0, 4.0 / 3.0, 5.0 / 3.0, 2.0]), "1080p: steps of whole pixels (%s)" % CameraZoom.steps(3.0))
	for px in [1.0, 2.0, 3.0, 4.0, 6.0]:
		var all := CameraZoom.steps(px)
		_check(all.has(1.0) and all[0] >= CameraZoom.FARTHEST and all[0] < 1.0 and all[-1] <= CameraZoom.NEAREST and all[-1] > 1.0,
			"at %d screen pixels a pixel he can zoom both ways (%s)" % [int(px), all])
	player.zoom.set_zoom(1.0, true)
	var middle := Vector2(320, 120)
	var slot := player.inventory.selected
	await _wheel(MOUSE_BUTTON_WHEEL_DOWN, middle)
	await create_timer(0.8).timeout
	_check(CameraZoom.now < 1.0 and is_equal_approx(player.camera.zoom.x, CameraZoom.now), "scrolling down shows more (%.2f)" % CameraZoom.now)
	_check(player.inventory.selected == slot, "scrolling over the world leaves the hotbar alone")
	_check(CameraZoom.wide() > 1.0, "wide() says how much more shows")
	for k in 8:
		await _wheel(MOUSE_BUTTON_WHEEL_UP, middle)
	await create_timer(0.8).timeout
	_check(is_equal_approx(CameraZoom.now, CameraZoom.NEAREST), "scrolling up looks closer, to the end of the range (%.2f)" % CameraZoom.now)
	_check(not player.zoom.step(1), "and no closer")
	var on_screen := root.get_canvas_transform() * player.drawn_position()
	_check(on_screen.distance_to(Vector2(320, 180)) < 8.0, "he stays in the middle (%s)" % on_screen)
	var bar := main.find_child("Hotbar", true, false) as Hotbar
	var goal := CameraZoom.goal
	await _wheel(MOUSE_BUTTON_WHEEL_DOWN, bar.get_global_transform_with_canvas() * bar.slot_rect(3).get_center())
	_check(player.inventory.selected != slot and CameraZoom.goal == goal, "over the hotbar the wheel picks a slot")
	await create_timer(1.2).timeout
	_check(is_equal_approx(GameSettings.zoom(), goal), "the zoom is remembered")
	player.zoom.set_zoom(1.0, true)
	GameSettings.set_zoom(1.0)


func _home_checks() -> void:
	_release_all()
	var home := get_first_node_in_group(&"home") as Home
	var weather := get_first_node_in_group(&"weather") as Weather
	HomeStarter.furnish(home)
	for i in player.inventory.slots.size(): # room in the bag
		player.inventory.remove(i, 9999)
	await _frames(4)
	var middle := Vector2i(154, 101)
	_check(home.is_indoor(middle) and not home.is_indoor(Vector2i(154, 105)) and home.is_roofed(HomeStarter.DOORS[0]), "the house is a closed room with a roof")
	var chests := 0
	var kinds := {}
	for key: Vector3i in home.pieces:
		kinds[home.pieces[key]["id"]] = true
		if home.pieces[key]["id"] == &"chest":
			chests += 1
	for want: StringName in [&"hearth", &"double_bed", &"table", &"chair", &"bookshelf", &"crate", &"barrel", &"wall_torch", &"rug_big", &"bear_rug", &"window"]:
		_check(kinds.has(want) or kinds.has(StringName("stone_" + want)), "there is a %s" % want)
	# Roofs.
	var mine: Dictionary = home.houses[home._house_of[middle]]
	_check(home.houses.size() == TownPlan.BUILDINGS.size() + 1 and home.houses.all(func(h: Dictionary) -> bool: return not (h["roofs"] as Array).is_empty() and (h["roofs"] as Array).all(func(r: Roof) -> bool: return r.visible and r.modulate.a == 1.0)),
		"every closed house has its roof (%d)" % home.houses.size())
	_check(home.is_hidden(Vector2(middle * 16)) and not (home.pieces[Vector3i(152, 92, Furnishing.Layer.THING)]["node"] as Node2D).visible, "and hides what is inside")
	var looks := {}
	var covers := {}
	for h: Dictionary in home.houses:
		for r: Roof in h["roofs"]:
			looks[r.look] = true
			covers[r.stuff] = true
	_check(looks.size() >= 6 and covers.size() >= 6, "walls and roofs of many kinds (%d, %d)" % [looks.size(), covers.size()])
	_town_houses(home)
	var hut := Vector2i(212, 118)
	(get_first_node_in_group(&"fort") as Fort).clear_ground(Rect2(hut * 16, Vector2(8, 9) * 16.0))
	for y in 5:
		for x in 6:
			if x in [0, 5] or y in [0, 4]:
				home.put(&"stone_door" if Vector2i(x, y) == Vector2i(2, 4) else &"stone_wall", hut + Vector2i(x, y))
	await _frames(3)
	_check(home.houses.size() == TownPlan.BUILDINGS.size() + 2 and home._house_of.has(hut), "four walls and a door he builds get a roof by themselves")
	home.take_away(Vector3i(hut.x, hut.y + 2, Furnishing.Layer.WALL), false)
	await _frames(3)
	_check(home.houses.size() == TownPlan.BUILDINGS.size() + 2, "with a hole in the wall it stays up")
	for key: Vector3i in home.pieces.keys():
		if Rect2i(hut, Vector2i(6, 5)).has_point(Vector2i(key.x, key.y)):
			home.take_away(key, false)
	await _frames(3)
	_check(home.houses.size() == TownPlan.BUILDINGS.size() + 1 and home._holes.is_empty(), "and goes with the last of the walls")
	_check(HomeStarter.dressed(&"wall", Vector2i(132, 80)) == &"stone_wall" and HomeStarter.dressed(&"door", Vector2i(300, 80)) == &"door", "an older game's houses get their new walls")
	mine = home.houses[home._house_of[middle]]
	# A single door is as wide as a pair, and he gets through well off its middle.
	var lone: Vector2i = (TownPlan.BUILDINGS[&"apothecary"]["rect"] as Rect2i).position + (TownPlan.BUILDINGS[&"apothecary"]["doors"][0] as Vector2i)
	_check(home._wide.has(lone) and not home._wide.has(HomeStarter.DOORS[0]), "a single door has the width of a pair")
	for off: float in [-6.0, 6.0]:
		player.global_position = Vector2(lone * 16) + Vector2(8 + off, 26)
		player.reset_physics_interpolation()
		await _frames(4)
		await _hold([&"move_up"], 0.6)
		_check(home.is_indoor(player.current_cell()), "through it %d px off the middle" % int(off))
	await _check_fields(home)
	for id: StringName in TownPlan.BUILDINGS:
		var plan: Dictionary = TownPlan.BUILDINGS[id]
		var hung: Array = (plan["things"] as Array).filter(func(e: Array) -> bool: return e[0] == "trade_sign").map(func(e: Array) -> Vector2i: return e[1])
		_check(hung.all(func(at: Vector2i) -> bool: return not at in plan["windows"] and not at in plan["doors"] and (plan["doors"].size() > 1 or absi(at.x - plan["doors"][0].x) > 1)), "the %s's sign hangs clear" % id)
	# In through his own door, by himself.
	player.global_position = Vector2(154 * 16, 106 * 16 + 8)
	await _hold([&"move_up"], 1.2)
	_check(home.is_indoor(player.current_cell()), "the door opens and he walks in (%s)" % str(player.current_cell()))
	await create_timer(0.4).timeout
	_check(home._cut == 1.0, "the near walls are cut down while he is inside")
	_check(home.houses[home._house_of[middle]]["roofs"].all(func(r: Roof) -> bool: return not r.visible) and home.houses.filter(func(h: Dictionary) -> bool: return h["cut"] > 0.0).size() == 1, "and its roof opens, only this one's")
	player.global_position = Vector2(149 * 16 + 8, 100 * 16)
	await _hold([&"move_left"], 0.8)
	_check(player.global_position.x > 146 * 16, "furniture and walls stop him")
	# Rain.
	weather.set_weather(&"heavy_rain", true, 20)
	_check(Home.sheltered(self, Vector2(middle * 16)) and not Home.sheltered(self, Vector2(154 * 16, 110 * 16)), "the rain stays outside")
	_check(home.roof_map.get_pixelv(middle - Home.MAP.position).r > 0.9 and home.roof_map.get_pixelv(Vector2i(154, 110) - Home.MAP.position).r < 0.1, "none falls on the floor")
	await create_timer(1.0).timeout
	var burning := {}
	for key: Vector3i in home.pieces:
		if home.pieces[key]["id"] == &"wall_torch":
			burning[Vector2i(key.x, key.y)] = (home.pieces[key]["lamp"] as Lamp).burning()
	_check((home.pieces[Vector3i(146, 92, Furnishing.Layer.THING)]["lamp"] as Lamp).burning() == 1.0 and float(burning[Vector2i(114, 108)]) < 0.8, "the kitchen fire burns full indoors, a wall torch low in the rain outside")
	var torch := load("res://data/items/torch.tres") as ItemData
	player.inventory.select(9)
	if not player.inventory.get_stack(9).is_empty():
		player.inventory.remove(9, 9999)
	player.inventory.put(9, torch, 1)
	player.global_position = Vector2(middle * 16)
	player.inventory.get_stack(9).wear = 0.0
	await create_timer(1.0).timeout
	var dry := player.inventory.get_stack(9).wear
	player.global_position = Vector2(154 * 16, 107 * 16)
	player.inventory.get_stack(9).wear = 0.0
	await create_timer(1.0).timeout
	_check(player.inventory.get_stack(9).wear > dry * 2.0, "his torch lasts indoors (%.2f, outside %.2f)" % [dry, player.inventory.get_stack(9).wear])
	weather.set_weather(&"clear", true, 20)
	# Resting by the hearth.
	player._potion_charges[0] = 1
	player.global_position = Vector2(154 * 16, 94 * 16)
	await create_timer(0.8).timeout
	_check(player.potion_charges(0) == player.potions[0].max_charges, "the hearth refills the potions")
	# A chest.
	player.global_position = Vector2(159 * 16 + 8, 99 * 16 + 8)
	await _frames(2)
	var chest := Vector3i(160, 99, Furnishing.Layer.THING)
	_check(home.interact(player.front_point()) and home._panel.visible, "F opens a chest")
	var key_now := home._panel.key
	var store: Inventory = home._panel.store
	_check(home.pieces[key_now]["open"] and store.slots.size() == 20 and store.slots[0].count == 999, "it stands open, 999 of each piece in it (%s)" % str(key_now))
	var piece := store.slots[0].item
	var bag := player.inventory.count_of(piece)
	home._panel._clicked(home._panel.slot_rect(0, false).get_center(), true)
	_check(player.inventory.count_of(piece) == bag + 1 and store.slots[0].count == 998, "right click takes one")
	home._panel._clicked(home._panel.slot_rect(0, false).get_center(), false)
	_check(store.slots[0].is_empty() and player.inventory.count_of(piece) == bag + 999, "a click takes the stack")
	home._panel.move(player.inventory, 0, store, 1)
	player.inventory.add(piece, 0)
	store.put(19, load("res://data/items/carrot.tres") as ItemData, 2)
	var things := store.slots.filter(func(s: ItemStack) -> bool: return not s.is_empty()).size()
	home._panel._clicked(home._panel.sort_store.rect(0).get_center(), false)
	_check(range(things).all(func(i: int) -> bool: return not store.slots[i].is_empty()) and ItemGroups.of(store.slots[0].item) <= ItemGroups.of(store.slots[things - 1].item)
		and store.slots[19].is_empty(), "the chest's own buttons put it in order (%d stacks)" % things)
	home._panel.close()
	_check(not home.pieces[key_now]["open"] and not home.take_away(key_now), "shut again; a chest with things in it can't be taken away")
	# Building: a shed of his own outside.
	for id: StringName in [&"wall", &"door", &"plank_floor", &"chair", &"wall_torch", &"crate"]:
		player.inventory.add(load(Home.ITEM % id) as ItemData, 20)
	var fort := get_first_node_in_group(&"fort") as Fort
	var a := Vector2i(108, 130)
	fort.clear_ground(Rect2(Vector2(a * 16) - Vector2(16, 16), Vector2(160, 160)))
	player.global_position = Vector2(a * 16) + Vector2(120, 40)
	await _frames(3)
	var built := true
	for y in 5:
		for x in 5:
			if x in [0, 4] or y in [0, 4]:
				built = home.build(&"door" if y == 4 and x == 2 else &"wall", a + Vector2i(x, y)) and built
	_check(built and home.is_indoor(a + Vector2i(2, 2)), "walls all round and a door make a room")
	_check(home.build(&"plank_floor", a + Vector2i(1, 1)) and not home.build(&"plank_floor", a + Vector2i(1, 1)), "a floor goes down once")
	_check(home.build(&"chair", a + Vector2i(1, 2), 1) and not home.build(&"crate", a + Vector2i(1, 2)), "a chair stands, nothing else in its place")
	_check(home.build(&"wall_torch", a + Vector2i(1, 0)) and not home.build(&"wall_torch", a + Vector2i(2, 2)), "a torch hangs on a wall only")
	_check(fort.why_not(&"wall", Vector2i(55, 67)) != "", "a log wall can't go through the house")
	var walls := player.inventory.count_of(load(Home.ITEM % &"wall") as ItemData)
	_check(not home.take_away(Vector3i(a.x + 1, a.y, Furnishing.Layer.WALL)), "a wall with something on it stays")
	home._settle()
	for i in Home.HITS:
		home.strike(a, [Furnishing.Layer.THING, Furnishing.Layer.HUNG, Furnishing.Layer.WALL])
	await _frames(2)
	_check(home.wall_at(a) == &"" and player.inventory.count_of(load(Home.ITEM % &"wall") as ItemData) == walls + 1, "a wall comes down, back into the bag")
	_check(home.is_indoor(a + Vector2i(2, 2)), "a missing corner doesn't open the room")
	home.take_away(Vector3i(a.x + 2, a.y, Furnishing.Layer.WALL))
	_check(home.is_indoor(a + Vector2i(2, 2)), "nor a hole in the wall: the roof holds")
	for y in range(1, 5):
		home.take_away(Vector3i(a.x, a.y + y, Furnishing.Layer.WALL))
		home.take_away(Vector3i(a.x + 4, a.y + y, Furnishing.Layer.WALL))
	_check(not home.is_indoor(a + Vector2i(2, 2)), "with more than half of the walls gone it falls in")
	# Saving.
	var count := home.pieces.size()
	var kept := home.save_state()
	home.load_state(kept)
	_check(home.pieces.size() == count and (home.pieces[Vector3i(160, 101, Furnishing.Layer.THING)]["store"] as Inventory).slots[0].count == 999,
		"saved and loaded, with what is in the chests (%d pieces)" % count)
	await _shot("31_house")
	home.clear()
	player.inventory.select(0)
	player.global_position = player.respawn_point
	await _frames(3)
	_check(home.map_tiles().is_empty() and not home.is_indoor(middle), "and all of it can go")


## Every house of the town is its owner's: no two alike, all craftable; what a cover, a loft and the Deeds do.
func _town_houses(home: Home) -> void:
	var seen := {}
	var kinds := {}
	for id: StringName in TownPlan.BUILDINGS:
		var b: Dictionary = TownPlan.BUILDINGS[id]
		seen["%s %s %s" % [b["look"], b["roof"], b["rect"].size]] = true
		var things := PackedStringArray()
		for key: Vector3i in home.pieces:
			if TownPlan.grounds_of(id).has_point(Vector2i(key.x, key.y)) and key.z >= Furnishing.Layer.THING:
				var kind := String(home.pieces[key]["id"])
				if not things.has(kind):
					things.append(kind)
		things.sort()
		kinds[",".join(things)] = true
	_check(seen.size() == TownPlan.BUILDINGS.size() and kinds.size() == seen.size(), "no two houses of the town are alike")
	var bare := PackedStringArray()
	for file in ResourceLoader.list_directory("res://data/home"):
		var d := load("res://data/home/" + file) as Furnishing
		if d and not (ResourceLoader.exists("res://data/recipes/home_%s.tres" % d.id) and ResourceLoader.exists(Home.ITEM % d.id)):
			bare.append(String(d.id))
	_check(bare.is_empty(), "everything in them can be crafted (%s)" % ", ".join(bare))
	var ring := {}
	for c in TownPlan.wall_cells():
		ring[c] = ring.get(c, 0) + 1
	var open := 0
	for c: Vector2i in ring:
		var sides := 0
		for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			sides += 1 if ring.has(c + step) else 0
		open += 1 if sides < 2 else 0
	_check(open == 0 and ring.size() > 100, "the town's wall is closed all round (%d cells)" % ring.size())
	var shed := Vector3i.ZERO
	var picked := Vector3i.ZERO
	for key: Vector3i in home.pieces:
		if key.z == Furnishing.Layer.COVER and home.pieces[key]["id"] == &"shed_stone":
			shed = key
		if (home.pieces[key]["data"] as Furnishing).use == &"pick":
			picked = key
	_check(shed != Vector3i.ZERO and Home.sheltered(self, Vector2(shed.x + 2, shed.y + 1) * 16.0) and not home.is_indoor(Vector2i(shed.x + 2, shed.y + 1)), "the smith works under a roof on posts")
	var player := get_first_node_in_group(&"player") as Player
	player.whet(5.0)
	_check(player.equipment.whet.get(&"offense", 0) == 2, "the grindstone puts an edge on his blades")
	player.whet(0.0)
	_check(player.equipment.whet.is_empty(), "which wears off")
	if picked != Vector3i.ZERO:
		var p: Dictionary = home.pieces[picked]
		p["picked"] = -1
		var gives: Dictionary = (p["data"] as Furnishing).gives
		var item := load("res://data/items/%s.tres" % gives.keys()[0]) as ItemData
		var had := player.inventory.count_of(item)
		Deeds.at(home, picked, p)
		var after := player.inventory.count_of(item)
		Deeds.at(home, picked, p)
		_check(after > had and player.inventory.count_of(item) == after, "a rack or a pot gives once a day")
		player.inventory.take(item, after - had)
	else:
		_check(false, "something to pick in the yards")


## The farm's small life: who is out when, sparrows, bees, the mouse and the owl, snails, grasshoppers, crickets, the scarecrow's coat.
## The work on the fields (FieldWork): a farmer's acts one after the other, with fast steps.
func _field_work(field: TownField, clock: Node) -> void:
	var work := field.work
	var town := work.town()
	var weather := get_first_node_in_group(&"weather") as Weather
	weather.set_weather(&"clear", true, 40)
	clock.set("day_in_season", 4) # (nothing need be cut yet)
	clock.set("elapsed", 20.0)
	field.refresh(true)
	var osric := town.man(&"osric")
	var was := osric.knight.position
	if osric.is_seated():
		osric._get_up()
	Settlement.at_work = false
	var bed: Dictionary = field.beds[0]
	for i in bed["done"].size():
		bed["done"][i] = 0.0
	field.refresh(true)
	for key: int in work.piles.keys():
		if work.piles[key]["kind"] != "cart":
			work._clear(key)
	work.barn = {}
	osric.leave_field()
	osric.role = &"work"
	osric.job = Routine._in_the_fields()
	_check(osric.job.has("field"), "there is work in the fields")
	osric._go_to_job()
	work._new_day()
	work.picks = 9 # (not today)
	# Walks on: straight to each place, so that the test doesn't wait for his feet.
	var run := func(seconds: float, until: Callable) -> bool:
		var t := 0.0
		while t < seconds:
			t += 0.05
			if osric.hand == null:
				return until.call()
			if not osric.hand.act.is_empty() and osric.hand.act[0] == "go":
				osric.knight.position = osric.hand.act[1]
			osric.hand.tick(0.05)
			if until.call():
				return true
		return false
	osric.hand.acts = work._harvest(osric.hand)
	var rows := (bed["done"] as PackedFloat32Array).size()
	_check(osric.job["label"] == "REAPING" and work.claims.has("bed 0 row %d" % (rows - 1)), "he starts at the south end of the great field")
	_check(run.call(6.0, func() -> bool: return float(bed["done"][rows - 1]) > 0.4) and osric.hand.style != &"" and osric.knight.inventory.slots[0].item.id == &"sickle", "the wheat falls where his sickle goes")
	_check(float(bed["done"][0]) == 0.0, "and nowhere else")
	_check(run.call(200.0, func() -> bool: return work.piles.values().any(func(p: Dictionary) -> bool: return p["kind"] == "stook" and int(p["n"]) >= 2)), "swaths are tied and stood up in stooks")
	for i in rows:
		bed["done"][i] = 1.0
	field.refresh(true)
	for b in field.beds:
		if b != bed:
			for i in b["done"].size():
				b["done"][i] = 4.0
	_check(run.call(200.0, func() -> bool: return not work.barn.is_empty()), "the cart brings them to the barn")
	_check(work.piles.values().filter(func(p: Dictionary) -> bool: return p["kind"] == "cart").size() <= 1, "one handcart, never two")
	var had := town.stored(&"wheat")
	work.barn = {"wheat": 12.0}
	osric.hand.stop()
	osric.hand.acts = work._thresh(osric.hand)
	_check(town.stored(&"wheat") == had and run.call(60.0, func() -> bool: return town.stored(&"wheat") > had), "threshed with the flail, the grain is in the granary when he sets the sack down there")
	osric.hand.stop()
	work.release(osric)
	work.ox["at"] = Vector2(112, 134) * 16.0
	osric.hand.acts = work._team(osric.hand)
	osric.hand.acts.remove_at(2)
	_check(osric.job["label"] == "PLOUGHING" and run.call(120.0, func() -> bool: return float(bed["done"][rows - 1]) >= 2.0) and field.crop_at(Vector2(108, 137.4) * 16.0) == "", "then the ox and the plough turn the stubble under")
	osric.leave_field()
	_check(work.claims.is_empty() and work.ox["gear"] == "", "called away he lets go of everything")
	var state := work.save_state()
	var before: float = bed["done"][rows - 1]
	bed["done"][rows - 1] = 0.0
	work.load_state(state)
	_check(float(bed["done"][rows - 1]) == before, "how far the work is gets saved")
	_check(work.span(bed, rows - 1).x > 0.1 or work.span(bed, rows - 1).y < 0.95, "a row ends where the wall cuts the corner")
	for style: StringName in FieldHand.STYLES:
		var look: Dictionary = FieldHand.STYLES[style]
		_check((look["angles"] as Array).size() in [0, (look["frames"] as Array).size()] and osric.knight.sprite.sprite_frames.has_animation("%s_south" % look["clip"]), "the stroke '%s' is whole" % style)
	for id: String in ["wheat", "pumpkin", "pea", "bean", "onion", "kale", "flax"]:
		var crop := CropData.load_crop(StringName(id))
		_check(crop != null and crop.stages.size() == 5 and crop.harvest_item != null and crop.seed_item.crop == StringName(id) and Settlement.price(StringName(id)) > 1, "%s can be sown, harvested and sold" % id)
	osric.knight.position = was
	osric.role = &""
	osric.doing = Townsman.Do.THINK
	Settlement.at_work = false
	await process_frame


## Helping himself to the farmer's crops (CropTheft): free when nobody looks, dear when somebody does.
func _stealing(field: TownField, clock: Node) -> void:
	var theft := field.theft
	var town := field.work.town()
	var rel := town.relations
	var player := get_first_node_in_group(&"player") as Player
	var stood := player.global_position
	clock.set("season", &"spring")
	clock.set("day_in_season", 11)
	clock.set("elapsed", 310.0)
	clock.call("advance", 1.0) # (the hour strikes now, not in the middle of it)
	field.refresh(true)
	var bed: Dictionary = field.beds.filter(func(b: Dictionary) -> bool: return b["crop"] == "carrot")[0] # (ripe, and not yet to be cut)
	var where: Rect2 = bed["ground"]
	var at := Vector2(where.position.x + 70.0, field.row_at(bed, 0) + 6.0)
	player.global_position = at
	for m in town.men():
		m.knight.position = Vector2(153, 97) * 16.0
	var osric := town.man(&"osric")
	var wat := town.man(&"wat")
	for m: Townsman in [osric, wat]:
		if m.is_seated():
			m._get_up()
	var plant := theft.ripe_at(at + Vector2(6, -2))
	_check(not plant.is_empty() and plant["bed"] == bed, "a ripe carrot is within his reach")
	if plant.is_empty():
		player.global_position = stood
		return
	var liked := rel.score(&"osric")
	_check(theft.witnesses(player).is_empty() and theft.take(player, bed["nr"], plant["row"], plant["k"]) == [&"carrot", 1], "nobody about: he pulls it out")
	_check(rel.score(&"osric") == liked and osric.cross == 0.0, "and nobody is angry")
	_check((bed["holes"] as Dictionary).size() == 1 and theft.take(player, bed["nr"], plant["row"], plant["k"]).is_empty(), "there is a gap, and nothing more in it")
	_check(theft.ripe_at(at + Vector2(6, -2)).get("k", -1) != plant["k"], "the next one is another plant")
	osric.knight.position = at + Vector2(70, 0)
	osric.knight.facing = &"east"
	_check(theft.witnesses(player).is_empty(), "who looks the other way sees nothing")
	osric.knight.facing = &"west"
	wat.knight.position = at + Vector2(-80, 0)
	wat.knight.facing = &"east"
	_check(theft.witnesses(player).size() == 2, "the farmer and the lumberjack look his way")
	var wood := rel.score(&"wat")
	clock.call("advance", 5.0)
	plant = theft.ripe_at(at + Vector2(6, -2))
	theft.take(player, bed["nr"], plant["row"], plant["k"])
	_check(rel.score(&"osric") < liked - 3.0 and rel.score(&"wat") < wood and rel.score(&"osric") - liked < rel.score(&"wat") - wood, "caught: both think less of him, the farmer most (%.1f, %.1f)" % [rel.score(&"osric") - liked, rel.score(&"wat") - wood])
	_check(osric.cross > 100.0 and wat.cross > 100.0 and osric._after > 0.0 and wat._after == 0.0, "they won't talk to him, and the farmer comes after him")
	osric._after = 0.0
	osric.knight.position = Vector2(153, 97) * 16.0
	liked = rel.score(&"osric")
	clock.call("advance", 5.0)
	wat.knight.position += Vector2(24, 0)
	at.x += 24.0
	player.global_position = at
	plant = theft.ripe_at(at + Vector2(6, -2))
	theft.take(player, bed["nr"], plant["row"], plant["k"])
	_check(rel.score(&"osric") == liked, "the farmer didn't see that one")
	theft._morning()
	_check(rel.score(&"osric") < liked, "but by the morning he has been told")
	var state := field.work.save_state()
	bed["holes"] = {}
	field.work.load_state(state)
	_check((bed["holes"] as Dictionary).size() == 3 and field.work.gaps().size() == 3, "the gaps are saved (%s, %d open; %s)" % [bed["holes"], field.work.gaps().size(), field.work.gaps().map(func(g: Array) -> String: return "%s %s" % [g[0]["crop"], g[1]])])
	osric.role = &"work"
	osric.job = Routine._in_the_fields()
	osric._go_to_job()
	_check(theft.unseen == 2 and theft.alarm > int(clock.get("day")), "two of them he knows nothing of yet; he will sleep badly")
	osric.hand.acts = field.work._mend(osric.hand)
	_check(osric.hand.acts.any(func(a: Array) -> bool: return a[0] == "do" and a[1] == &"shock") and osric.hand.acts.any(func(a: Array) -> bool: return a[0] == "do" and a[1] == &"rage") and theft.unseen == 0, "shock, then anger, then on with it")
	_check(osric.job["label"] == "PLANTING ANEW", "the farmer finds them")
	var t := 0.0
	while t < 120.0 and not field.work.gaps().is_empty() and osric.hand:
		t += 0.05
		if not osric.hand.act.is_empty() and osric.hand.act[0] == "go":
			osric.knight.position = osric.hand.act[1]
		osric.hand.tick(0.05)
	_check(field.work.gaps().is_empty() and (bed["holes"] as Dictionary).size() == 3, "and sets new plants in them")
	wat.startled(at, theft.words("found_other"))
	wat._startle(0.5)
	_check(wat.mood == &"shock" and wat.tell_state()[5] == &"shock", "a neighbour starts, hands to his head")
	wat._startle(1.2)
	_check(wat.mood == &"rage", "and shakes his fist")
	wat._startle(5.0)
	_check(wat.mood == &"" and wat.start_left == 0.0 and wat.knight.sprite.position.y == 0.0, "then he moves on")
	theft._night = {"day": int(clock.get("day")), "who": &"osric", "hour": 14}
	_check(theft.keeps_watch(&"osric", 14) and not theft.keeps_watch(&"osric", 13) and not theft.keeps_watch(&"wat", 14), "one night hour he gets up")
	osric.leave_field()
	osric.role = &"crops"
	osric.hand = FieldHand.new(osric, field.work)
	osric.hand.acts = theft.round_of(osric.hand)
	t = 0.0
	var torch := false
	while t < 200.0 and osric.hand and not osric.hand.acts.is_empty():
		t += 0.05
		if not osric.hand.act.is_empty() and osric.hand.act[0] == "go":
			osric.knight.position = osric.hand.act[1]
			torch = torch or osric.knight.inventory.slots[0].item != null and osric.knight.inventory.slots[0].item.id == &"torch"
		osric.hand.tick(0.05)
	osric.hand.tick(0.05)
	_check(torch and theft._night["who"] == &"", "round the fields with a torch, and back to bed")
	clock.set("day", int(clock.get("day")) + 3)
	field.refresh(true)
	_check((bed["holes"] as Dictionary).is_empty(), "which have grown in three days")
	clock.set("day", int(clock.get("day")) - 3)
	osric.leave_field()
	for m: Townsman in [osric, wat]:
		m.cross = 0.0
		m.role = &""
		m.doing = Townsman.Do.THINK
	player.global_position = stood
	await process_frame


func _farm_life(field: TownField) -> void:
	var life := field.life
	var clock := root.get_node("GameClock")
	var kept: Dictionary = clock.save_state()
	var was := player.global_position
	var weather := get_first_node_in_group(&"weather") as Weather
	var sky := weather.current.id
	weather.set_weather(&"clear", true, 20)
	clock.set("season", &"spring")
	clock.set("day_in_season", 1)
	clock.set("elapsed", 200.0)
	field.refresh(true)
	player.global_position = Vector2(114, 151) * 16.0
	player.reset_physics_interpolation()
	var count := func(kind: StringName) -> int: return get_nodes_in_group(&"farm_critter").filter(func(n: Node) -> bool: return (n as Critter).data.kind == kind).size()
	life._look_round()
	for i in 60:
		life.top_up(player)
	await _frames(4)
	_check(count.call(&"sparrow") >= 3 and count.call(&"bee") >= 3 and count.call(&"ladybird") >= 1 and count.call(&"barn_owl") == 1, "by day: sparrows, bees, ladybirds, the owl on the barn (%d %d %d)" % [count.call(&"sparrow"), count.call(&"bee"), count.call(&"ladybird")])
	_check(count.call(&"snail") == 0, "no snails on dry ground")
	var birds: Array = get_nodes_in_group(&"farm_critter").filter(func(n: Node) -> bool: return (n as Critter).data.kind == &"sparrow")
	(birds[0] as FarmCritter)._burst((birds[0] as Node2D).global_position + Vector2(10, 0))
	_check((birds[0] as FarmCritter).state in [Critter.State.HOP, Critter.State.FLEE], "a sparrow flies up when somebody comes")
	var flower := life.blossom(Vector2(105, 156) * 16.0, 200.0)
	for again in 20: # (it looks at a few at random)
		if flower.is_empty():
			flower = life.blossom(Vector2(105, 156) * 16.0, 200.0)
	_check(not flower.is_empty() and not life.hive().is_empty(), "bees find flowers, and their hive")
	_check(life.grain_near(Vector2(122, 144) * 16.0, 200.0) != Vector2.INF, "grain lies about by the barn")
	_check(not life.wall_for_crow(player.global_position).is_empty() and not Home.scared(self, life.wall_for_crow(player.global_position)["at"]), "a stone wall for a crow, out of the scarecrows' sight")
	# the mouse and the owl
	clock.call("set_phase", &"night", 60.0)
	for n in get_nodes_in_group(&"farm_critter"):
		if (n as Critter).data.kind == &"field_mouse":
			n.free()
	var mouse := life.bring("field_mouse", Vector2(118, 145) * 16.0)
	mouse.state = Critter.State.IDLE
	mouse._next = 60.0
	player.global_position = Vector2(114, 158) * 16.0
	var owl := get_nodes_in_group(&"farm_critter").filter(func(n: Node) -> bool: return (n as Critter).data.kind == &"barn_owl")[0] as FarmCritter
	var roof := owl.height
	owl.state = Critter.State.IDLE
	owl._strike(mouse)
	await create_timer(3.0).timeout
	_check(not is_instance_valid(mouse), "the owl takes the mouse")
	await create_timer(3.0).timeout
	_check(is_instance_valid(owl) and absf(owl.height - roof) < 1.0 and owl.state == Critter.State.IDLE, "and is back on its roof")
	# rain
	clock.set("elapsed", 200.0)
	var puddles := get_first_node_in_group(&"puddles") as Puddles
	puddles.set_wetness(1.0)
	puddles.dampness = 1.0
	for i in 40:
		life.top_up(player)
	_check(count.call(&"snail") > 0, "snails after rain")
	weather.set_weather(&"thunderstorm", true, 20)
	var spawner := get_first_node_in_group(&"critter_spawner") as CritterSpawner
	_check(not spawner.is_out(load("res://data/critters/butterfly.tres") as CritterData) and life.stormy(), "no butterflies in a storm")
	weather.set_weather(&"clear", true, 20)
	# before his feet
	var before: int = count.call(&"grasshopper")
	for i in 12:
		life._scare_up(Vector2(109, 135) * 16.0, Vector2(109, 134) * 16.0, 1.0)
	_check(count.call(&"grasshopper") > before, "grasshoppers spring out of the crop")
	_check(get_nodes_in_group(&"home")[0].pieces.values().filter(func(e: Dictionary) -> bool: return e["id"] == &"scarecrow").all(func(e: Dictionary) -> bool: return (e["node"] as Node).get_child(0) is ScarecrowCloth), "the scarecrows' coats flap")
	for n in get_nodes_in_group(&"farm_critter"):
		n.queue_free()
	puddles.set_wetness(0.0)
	puddles.dampness = 0.0
	weather.set_weather(sky, true, 4)
	clock.load_state(kept)
	field.refresh(true)
	player.global_position = was
	player.reset_physics_interpolation()
	await _frames(3)


## The farmer's fields: walls, what grows, the harvest hour by hour, what he works at, the lantern on its chain.
func _check_fields(home: Home) -> void:
	var gaps := 0
	var gates := 0
	for id: StringName in TownPlan.PLOTS:
		var edge := TownPlan.border(id)
		for at: Vector2i in edge:
			gaps += int(edge[at] != "" and home.piece_at(at, Furnishing.Layer.THING).get("id", &"") != StringName(edge[at]))
			gates += int(edge[at] == "pen_gate")
	_check(gaps == 0 and gates == 4, "walls, rails and wattle stand round the four plots, a gate in each (%d wrong)" % gaps)
	_check(TownPlan.SCARECROWS.all(func(c: Vector2i) -> bool: return Home.scared(self, Vector2(c * 16))) and not Home.scared(self, Vector2(300, 300) * 16.0), "scarecrows keep the crows off")
	for row: Array in TownPlan.YARD:
		if home.piece_at(row[1], Furnishing.Layer.THING).get("id", &"") != StringName(row[0]) and home.piece_at(row[1], Furnishing.Layer.HUNG).is_empty():
			_check(false, "%s stands at %s" % [row[0], row[1]])
	var field := TownField.now
	var keys: Array = field.beds[0]["data"]["spring"]
	var first := TownField.state_of(keys, 1.0)
	_check(first[0] == "wheat" and float(first[1]) > 3.0 and field.beds.any(func(b: Dictionary) -> bool: return b["data"]["spring"][0][1] == "pumpkin"), "wheat and pumpkins stand grown on the first day")
	_check(float(TownField.state_of(keys, 5.7)[2]) == float(TownField.state_of(keys, 5.95)[2]) and float(TownField.state_of(keys, 6.4)[2]) > float(TownField.state_of(keys, 6.1)[2])
		and float(TownField.state_of(keys, 9.7)[2]) == 1.0, "he reaps by day, and in five days it is done at the latest")
	var clock := root.get_node("GameClock")
	var kept: Dictionary = clock.save_state()
	clock.set("season", &"spring")
	clock.set("day_in_season", 1)
	clock.set("elapsed", 300.0)
	field.refresh(true)
	var in_wheat := Vector2(110, 134) * 16.0
	_check(field.crop_at(in_wheat) == "wheat" and field.speed_scale_at(in_wheat) < 1.0 and field.crop_at(Vector2(117, 134) * 16.0) == "", "standing wheat slows one down, the lane doesn't")
	clock.set("day_in_season", 6)
	field.refresh(true)
	_check(field.crop_at(Vector2(108, 137.4) * 16.0) == "" and field.crop_at(Vector2(108, 129.5) * 16.0) == "wheat", "half reaped: stubble in the south, wheat in the north")
	await _field_work(field, clock)
	for season: StringName in [&"summer", &"autumn", &"winter", &"long_dusk", &"spring"]:
		clock.set("season", season)
		for day: int in [1, 7, 14]:
			clock.set("day_in_season", day)
			field.refresh(true)
	clock.load_state(kept)
	field.refresh(true)
	var farm := get_first_node_in_group(&"farm_land") as FarmLand
	_check(not farm.can_till(Vector2i(108, 133)), "the farmer's ground is his")
	await _stealing(field, clock)
	clock.load_state(kept)
	field.refresh(true)
	await _farm_life(field)
	# The gates: pushed open away from whoever comes, shut behind him.
	var way := Vector2i(106, 142)
	var here := Vector2(way * 16) + Vector2(8, 11)
	var hinge := home._fences.gate(way)
	hinge["s"] = 0.0
	hinge["want"] = 0.0
	var visitor := Node2D.new()
	root.add_child(visitor)
	var leaf: Array = []
	for from: float in [14.0, -14.0]:
		visitor.global_position = here + Vector2(0, from)
		for i in 60:
			home._fences._swing(way, hinge, here, [visitor] as Array[Node2D], 0.03)
		leaf.append(float(hinge["s"]))
		visitor.global_position = here + Vector2(0, 200)
		for i in 200:
			home._fences._swing(way, hinge, here, [visitor] as Array[Node2D], 0.03)
		leaf.append(float(hinge["s"]))
	visitor.free()
	_check(leaf[0] < -80.0 and leaf[2] > 80.0 and leaf[1] == 0.0 and leaf[3] == 0.0, "a gate swings away from him, whichever side he comes from, and falls shut (%s)" % str(leaf))
	_check(home.pieces.values().all(func(e: Dictionary) -> bool: return e["id"] != &"lamp_post"), "no fire baskets on posts in town any more")
	home.put(&"lamp_post", Vector2i(96, 100))
	_check(home.piece_at(Vector2i(96, 100), Furnishing.Layer.THING)["id"] == &"lantern_post", "an older game's become lanterns")
	home.take_away(Vector3i(96, 100, Furnishing.Layer.THING), false)
	var lantern: HangingLantern = null
	for at: Vector2i in home.pieces.keys().map(func(k: Vector3i) -> Vector2i: return Vector2i(k.x, k.y)):
		var piece := home.piece_at(at, Furnishing.Layer.THING)
		if piece.get("id", &"") == &"lantern_post":
			lantern = piece["lamp"]
			break
	lantern._seen = true
	lantern._look = 5.0
	lantern.angle = 0.0
	lantern.knock(80.0)
	var widest := 0.0
	for i in 60:
		lantern._look = 5.0
		lantern._process(0.03)
		widest = maxf(widest, absf(lantern.angle))
	_check(widest > 6.0 and widest <= 24.0 and lantern.is_lit(), "a lantern swings on its chain (%.0f degrees)" % widest)


func _tap(code: Key, letter: String = "") -> void:
	for down: bool in [true, false]:
		var key := InputEventKey.new()
		key.keycode = code
		key.physical_keycode = code
		key.unicode = letter.unicode_at(0) if letter != "" and down else 0
		key.pressed = down
		Input.parse_input_event(key)
		await process_frame
		await process_frame


## Enter, words, Enter: said over his head and in the chat; his keys are letters meanwhile; the emotes.
func _test_chat(player: Player) -> void:
	var chat := ChatBox.of(self)
	for i in 40: # (he comes to a stop)
		await physics_frame
	var stance := player.combat_stance
	var from := player.global_position
	await _tap(KEY_ENTER)
	_check(ChatBox.typing and player.is_deaf() and not paused, "Enter opens the chat, the world goes on")
	for c in "wart":
		await _tap(OS.find_keycode_from_string(c.to_upper()), c)
	_check(chat._line.text == "wart" and player.combat_stance == stance and player.global_position.distance_to(from) < 1.0 and not Input.is_action_pressed(&"time_fast"), "the keys are letters now (%s)" % chat._line.text)
	await _tap(KEY_ENTER)
	var said := player.get_node_or_null(^"SpeechBubble") as SpeechBubble
	_check(not ChatBox.typing and not player.is_deaf() and said != null and said.text == "wart" and ChatBox._log[-1]["text"] == "wart", "Enter again says it, over his head and in the chat")
	await create_timer(0.5).timeout
	await _tap(KEY_B)
	_check(chat.picking and not player.is_deaf(), "B opens the emotes")
	var slot := player.inventory.selected
	await _tap(KEY_2)
	said = player.get_node_or_null(^"SpeechBubble") as SpeechBubble
	_check(not chat.picking and said != null and said.emote == "laugh" and said.text == "" and player.inventory.selected == slot, "2: he laughs, and holds what he held")
	_check(not chat.say("again"), "not two things in one breath")
	await create_timer(0.5).timeout
	await _tap(KEY_ENTER)
	chat._line.text = "/heart for you"
	chat._submit(chat._line.text)
	_check(ChatBox._log[-1]["text"] == "for you" and ChatBox._log[-1]["emote"] == "heart", "/heart for you")
	await _tap(KEY_ENTER)
	await _tap(KEY_ESCAPE)
	_check(not ChatBox.typing and not paused, "Esc closes the chat, not more")
	_check(ChatBox.clean("a\nb") == "a b" and ChatBox.clean("x".repeat(300)).length() <= ChatBox.LONGEST and SpeechBubble.fold(ChatBox.clean("W".repeat(300))).size() > 2, "what others send is cut to size")
	var fine := true
	for e: Array in ChatBox.EMOTES:
		fine = fine and SpeechBubble.EMOTES.has(e[0]) and (SpeechBubble.EMOTES[e[0]] as Array).all(func(row: String) -> bool: return row.length() == 9)
	_check(fine, "every emote has its picture")


## Crown & Conquest: Esc asks before it leaves.
func _test_leaving(player: Player) -> void:
	var board := ConquestScreen.of(self)
	board.open_test()
	for seats: int in [3, 4, 2]: # the test board: three or four, each alone, against the computer
		board.press("mode")
		_check(board.game.names.size() == seats and board._is_big() == (seats > 2), "a test game for %d" % seats)
		if seats > 2:
			board.press("auto")
			board.ready_up()
			board._t = 3.2
			for i in 3:
				await process_frame
			board.skip()
			_check(board.step == ConquestScreen.Step.DONE and board.game.result.places.size() == seats, "is played to its end")
			board.again()
	board.press("auto")
	await _tap(KEY_ESCAPE)
	_check(board.visible and board.asking, "Esc asks first")
	await _tap(KEY_ESCAPE)
	_check(board.visible and not board.asking and board.step == ConquestScreen.Step.SETUP and not board.box().army().units.is_empty(), "Esc again: he stays, his army too")
	board.ready_up()
	for i in 600: # (by time: frames run by faster than the countdown on a quiet machine)
		await create_timer(0.03).timeout
		if board.step == ConquestScreen.Step.FIGHT and board.game.fight.tick > 5:
			break
	await _tap(KEY_ESCAPE)
	var tick := board.game.fight.tick
	for i in 40:
		await process_frame
	_check(board.asking and board.step == ConquestScreen.Step.FIGHT and board.game.fight.tick == tick, "the fight waits for his answer (%d)" % tick)
	await _tap(KEY_F)
	_check(not board.visible and not board.asking and not player.talking, "F: he leaves")
	board.open_test()
	board.press("auto")
	board.ready_up()
	for i in 600: # (by time: frames run by faster than the countdown on a quiet machine)
		await create_timer(0.03).timeout
		if board.step == ConquestScreen.Step.FIGHT:
			break
	board.skip()
	await process_frame
	await _tap(KEY_ESCAPE)
	_check(not board.visible, "once it is over he isn't asked")
	for b in board.boxes: # as it was
		if b:
			b.set_army(ConquestArmy.new())


func _wheel_click(at: Vector2, down: bool, pull: Vector2 = Vector2.ZERO) -> void:
	if pull != Vector2.ZERO:
		var motion := InputEventMouseMotion.new()
		motion.position = root.get_final_transform() * (at + pull)
		motion.global_position = motion.position
		motion.button_mask = MOUSE_BUTTON_MASK_MIDDLE
		Input.parse_input_event(motion)
		await process_frame
		await process_frame
	var mb := InputEventMouseButton.new()
	mb.button_index = MOUSE_BUTTON_MIDDLE
	mb.pressed = down
	mb.position = root.get_final_transform() * (at + pull)
	mb.global_position = mb.position
	Input.parse_input_event(mb)
	await process_frame
	await process_frame


## Alt + left click: a mark for the others, or the wheel.
func _test_pings(player: Player) -> void:
	var pings := Pings.of(self)
	pings.marks.clear()
	var middle := root.get_visible_rect().size / 2.0 + Vector2(70, -40)
	var stance := player.combat_stance
	await _wheel_click(middle, true)
	_check(pings.picking and not Input.is_action_pressed(&"attack") and not player.is_using(), "a click on the wheel: he doesn't swing")
	await _wheel_click(middle, false)
	_check(pings.marks.size() == 1 and Pings.KINDS[pings.marks[0]["kind"]][0] == &"look" and (pings.marks[0]["at"] as Vector2).distance_to(pings._to_world(middle)) < 40.0, "a click marks the spot")
	_check(ChatBox._log[-1]["emote"] == "p_look", "and the chat says so (%s)" % ChatBox._log[-1]["text"])
	await _wheel_click(middle, true)
	await create_timer(0.3).timeout
	_check(pings._wheel.visible, "held, the wheel opens")
	await _wheel_click(middle, false, Vector2(45, 0))
	_check(not pings._wheel.visible and pings.marks.size() == 2 and Pings.KINDS[pings.marks[1]["kind"]][0] == &"onway" and ChatBox._log[-1]["text"].begins_with("I am on my way"), "pulled to the right: on my way")
	await _wheel_click(middle, true)
	await _tap(KEY_ESCAPE)
	await _wheel_click(middle, false)
	_check(pings.marks.size() == 2 and not paused and not pings.picking, "Esc takes it back")
	_check(player.combat_stance == stance, "his sword stays where it is")
	var wolf := (get_first_node_in_group(&"monster_spawner") as MonsterSpawner).spawn(load("res://data/monsters/wolf.tres") as MonsterData, player.global_position + Vector2(-60, 0))
	if wolf:
		wolf.set_physics_process(false)
		await process_frame
		var it := pings.what_is_at(wolf.hurt_box().get_center())
		_check(it["what"] == &"monster" and it["name"] == "the Forest Wolf", "what stands there is known (%s)" % it["name"])
		pings._left = 3.0
		pings.send(&"attack", it["at"], it)
		_check(ChatBox._log[-1]["text"] == "Attack the Forest Wolf!", "Attack the Forest Wolf!")
		wolf.position += Vector2(30, 0)
		await process_frame
		await process_frame
		_check((pings.marks[-1]["at"] as Vector2).distance_to(wolf.global_position) < 6.0, "the mark goes with it")
		wolf.queue_free()
	pings._left = 1.0
	_check(pings.send(&"help", player.global_position) and not pings.send(&"help", player.global_position), "not without end")
	_check(pings.marks.size() <= Pings.MOST, "three marks at most")
	var good := true
	for k: Array in Pings.KINDS:
		var rows: Array = SpeechBubble.EMOTES["p_" + String(k[0])]
		good = good and rows.size() == 11 and rows.all(func(r: String) -> bool: return r.length() == 11)
	_check(good, "every ping has its picture")
	_check(Pings.words(Pings.index_of(&"help"), &"hunter", "you") == "You need help!" and Pings.words(Pings.index_of(&"onway"), &"hunter", "Anna") == "I am coming to Anna.", "the words fit")
	pings.marks.clear()


## What he shows on his head, his chest and his legs.
func rig_wears(on: CharacterRig, head: String, chest: String, legs: String) -> bool:
	return on._of["helm"] == head and on._of["torso"] == chest and on._of["thigh_r"] == legs


## The goblins (docs/goblins.md): their skeletons, looks and moves, bands, camps, the warchief.
func _goblin_checks() -> void:
	var player := get_first_node_in_group(&"player") as Player
	var spawner := get_first_node_in_group(&"monster_spawner") as MonsterSpawner
	var hordes := GoblinHordes.of(self)
	var camps := GoblinCamps.of(self)
	var was := player.global_position
	var looks := {}
	for i in 40:
		var l := GoblinLook.of("grunt", i)
		looks[[l.row, l.arm]] = true
	_check(looks.size() == 9 and GoblinLook.of("grunt", 5).skin == GoblinLook.of("grunt", 5).skin and GoblinLook.of("grunt", 5).skin != GoblinLook.of("grunt", 6).skin,
		"nine kinds of grunt by body and weapon, each with a skin of his own")
	for b in hordes.bands:
		_check(not b.kinds.is_empty() and b.kinds.size() == b.least.size(), "the band %s" % b.id)
	var known := []
	for kind: String in ["grunt", "spearman", "archer", "shaman", "brute", "warchief"]:
		var d := load("res://data/monsters/goblin_%s.tres" % kind) as MonsterData
		known.append(d.moves.size())
		_check(d.moves.all(func(m: MonsterMove) -> bool: return GoblinMoves.has(d.body, m.clip)), "%s: every move has its clip" % kind)
	_check(known[0] == 2 and known[5] == 6, "the weak know little, the strong a lot %s" % str(known))
	# --- a fight
	hordes.set_process(false)
	for m in get_nodes_in_group(&"monster"):
		m.queue_free()
	player.global_position = Vector2(236, 158) * 16.0
	player.reset_physics_interpolation()
	for i in 12:
		await physics_frame
	var at := player.global_position
	var health := player.health
	player.max_health = 5000.0
	player.health = 5000.0
	var used := {}
	var band: Array[Goblin] = []
	for q: Array in [["grunt", 40, 30], ["grunt", -44, 20], ["spearman", 30, -40], ["archer", 100, 20], ["shaman", -110, -20], ["brute", 80, -50]]:
		var g := spawner.spawn(load("res://data/monsters/goblin_%s.tres" % q[0]), at + Vector2(q[1], q[2])) as Goblin
		g.band = 55
		g.provoke()
		band.append(g)
	for i in 1500:
		await physics_frame
		for g in band:
			if g._move and g._clock < 0.05:
				used[g._move.id] = true
	_check(used.has(&"chop") and used.has(&"thrust") or used.has(&"thrusts"), "grunts and spearmen strike (%s)" % str(used.keys()))
	_check(used.has(&"shoot") or used.has(&"volley"), "the archer shoots")
	_check(used.has(&"bolt") or used.has(&"witchfire"), "the shaman burns")
	_check(used.has(&"sweep") or used.has(&"slam") or used.has(&"charge"), "the brute swings his tree")
	_check(player.health < 5000.0, "and some of it hurts (%.0f)" % (5000.0 - player.health))
	# the shield, the healer, the dead who get up
	var spear := band[2]
	spear._interrupt()
	spear.state = Monster.State.CHASE
	spear._look_way = Vector2.RIGHT
	spear._open = 0.0
	var cut := DamageCalc.Hit.new()
	cut.health_damage = 10.0
	cut.by_type = {&"slash": 10.0}
	var before := spear.health
	spear.receive_hit(cut, spear.global_position + Vector2(20, 0))
	_check(before - spear.health < 5.0, "a spearman's shield stops a cut from the front (%.1f of 10)" % (before - spear.health))
	var blunt := DamageCalc.Hit.new()
	blunt.health_damage = 4.0
	blunt.by_type = {&"blunt": 4.0}
	spear.health = 26.0
	spear.state = Monster.State.CHASE
	spear._look_way = Vector2.RIGHT
	spear.receive_hit(blunt, spear.global_position + Vector2(20, 0))
	_check(spear._open > 0.0 and is_equal_approx(spear.health, 22.0), "a blunt one goes through and opens it")
	var shaman := band[4]
	shaman.global_position = spear.global_position + Vector2(40, 0)
	spear.health = 5.0
	_check(shaman._worst_hurt(140.0) == spear, "the shaman looks after the worst hurt")
	var grunt := band[0]
	grunt.take_hit(999.0, at)
	Goblin._dead[-1][4] = float(Goblin._dead[-1][4]) - 5.0
	_check(shaman._fallen_near(400.0).size() == 1, "and knows where a grunt fell")
	shaman._raise(shaman._fallen_near(400.0)[0])
	var risen := get_nodes_in_group(&"monster").filter(func(m: Node) -> bool: return m.has_meta(&"risen"))
	_check(risen.size() == 1 and (risen[0] as Goblin).number == grunt.number, "he gets up again, the same one")
	# a charge ends at a tree
	var brute := band[5]
	brute._interrupt()
	brute.state = Monster.State.CHASE
	for m in get_nodes_in_group(&"monster"):
		if m != brute:
			m.queue_free()
	var tree_ := Vector2.INF
	for h in _world_objects(player.get_parent()):
		if h is Harvestable and (h as Harvestable).tool == &"axe" and (h as Node2D).global_position.distance_to(at) < 700.0 and spawner.is_free((h as Node2D).global_position + Vector2(-90, -2)) \
				and brute._sees((h as Node2D).global_position):
			tree_ = (h as Node2D).global_position
			break
	if tree_ != Vector2.INF:
		brute.global_position = tree_ + Vector2(-90, -2)
		player.global_position = tree_ + Vector2(40, 60)
		brute.reset_physics_interpolation()
		await physics_frame
		brute._begin(2)
		brute._aim = Vector2.RIGHT
		for i in 200:
			await physics_frame
			brute._aim = Vector2.RIGHT if brute._running else brute._aim
			if brute.state == Monster.State.BROKEN:
				break
		_check(brute.state == Monster.State.BROKEN, "a brute who runs into a tree is dazed")
	brute.queue_free()
	# --- a camp
	_check(GoblinCamp.sites().size() > 40, "camps all over the wilds (%d)" % GoblinCamp.sites().size())
	for site: Dictionary in GoblinCamp.sites():
		if site["plan"] == "none": # (the knight in the old graveyard)
			continue
		var mid := Vector2(site["at"])
		if TownPlan.TOWN.grow(60).has_point(site["at"]) or Wilds.of(self).gen.shore(mid) < 10.0 or Wilds.of(self).gen.road(mid) < 10.0:
			_check(false, "a camp in a bad place %s" % str(site))
	var s: Dictionary = {}
	for q: Dictionary in GoblinCamp.sites():
		if q["plan"] == "large" and q["of"] == &"goblins" and (s.is_empty() or Vector2(q["at"]).distance_to(at / 16.0) < Vector2(s["at"]).distance_to(at / 16.0)):
			s = q
	var mid := GoblinCamp.middle(s)
	player.global_position = mid + Vector2(0, 400)
	player.reset_physics_interpolation()
	player.snap_camera()
	for i in 400:
		await process_frame
		if camps.at_home(s["i"]).size() > 0:
			break
	var home := camps.at_home(s["i"])
	_check(home.size() >= 9 and home.any(func(g: Goblin) -> bool: return g.duty == Goblin.Duty.SIT) and home.any(func(g: Goblin) -> bool: return g.duty == Goblin.Duty.ROUND),
		"its garrison is at home: some sit, some walk their round (%d)" % home.size())
	_check(Wilds.of(self).gen.chunk(Wilds.key_at(mid))["props"].any(func(p: Array) -> bool: return String(p[0]).begins_with("goblin_")), "tents and stakes stand in the land")
	(home[0] as Goblin).call_band()
	await create_timer(1.0).timeout
	_check(home.filter(func(g: Goblin) -> bool: return g.state == Monster.State.CHASE).size() >= home.size() - 2, "one yells, and all come")
	for g: Goblin in home:
		g.take_hit(9999.0, mid)
	for i in 240:
		await process_frame
		for g: Goblin in camps.at_home(s["i"]): # (more came running)
			g.take_hit(9999.0, mid)
		if camps.chief_of(s["i"]):
			break
	var chief := camps.chief_of(s["i"])
	_check(chief != null and chief.data.is_boss and GoblinCamps.called(chief.number) != "", "when they have fallen the warchief comes out (%s)" % (GoblinCamps.called(chief.number) if chief else ""))
	_check(not camps.interact(Vector2.ZERO), "his plunder isn't free yet")
	if chief:
		chief.take_hit(99999.0, mid)
	await process_frame
	_check(camps.has_fallen(s["i"]), "with him the camp falls")
	player.global_position = GoblinCamp.spot(s, "loot") + Vector2(0, 12)
	await create_timer(1.0).timeout
	var lying := get_nodes_in_group(&"pickup").size()
	_check(camps.interact(Vector2.ZERO) and get_nodes_in_group(&"pickup").size() > lying + 10 and not camps.interact(Vector2.ZERO), "F at the heap: the plunder is his, once")
	var kept := camps.save_state()
	_check(kept["fell"].has(s["i"]) and kept["looted"].has(s["i"]), "a fallen camp is saved")
	for m in get_nodes_in_group(&"monster") + get_nodes_in_group(&"pickup"):
		m.queue_free()
	player.max_health = 100.0
	player.health = minf(health, 100.0)
	player.global_position = was
	player.reset_physics_interpolation()
	player.snap_camera()
	for i in 30:
		await physics_frame
	hordes.set_process(true)
