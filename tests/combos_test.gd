extends SceneTree
## The four-blow combos of Sword & Shield, how fast he is on guard, the keys he chooses himself, and monsters seen through the trees.
## godot --headless --fixed-fps 60 --path . --script res://tests/combos_test.gd   (must print COMBOS TEST: PASS)

var _failed: int = 0
var player: Player


func _initialize() -> void:
	_go.call_deferred()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed += 1
	print("ok    " if ok else "FAIL  ", what)


func _go() -> void:
	change_scene_to_file("res://game/main/main.tscn")
	for i in 60:
		await process_frame
	player = get_first_node_in_group(&"player") as Player
	GoblinHordes.of(self).set_process(false)
	player.face_mouse_on_guard = false
	player.max_health = 1e6
	player.health = 1e6
	player.global_position = Vector2(236, 158) * 16.0
	player.reset_physics_interpolation()
	for m in get_nodes_in_group(&"monster"):
		m.queue_free()
	for i in 20:
		await physics_frame
	await _rows()
	await _pace()
	_keys()
	await _trees()
	await _blood()
	KeyMap.reset()
	print("COMBOS TEST: ", "PASS" if _failed == 0 else "%d FAILED" % _failed)
	quit(1 if _failed else 0)


func _rows() -> void:
	var wc := player.weapon_class()
	_check(wc.combo_length == 4 and not wc.finish_by_clicks and wc.blows.size() == 30, "four blows a row, every row its own (%d)" % wc.blows.size())
	var ends := {}
	for n in 16:
		var row := ""
		for i in 4:
			row += "H" if n & (8 >> i) else "L"
		for i in 4:
			var a := wc.blow_for(row.left(i + 1))
			var shield := a.source == AttackData.Source.SECONDARY
			if shield != (row[i] == "H") or not CharacterMoves.has(a.animation) or a.description == "" or a.hit_frames[0] >= roundi(CharacterMoves.length(a.animation)):
				_check(false, "%s, blow %d" % [row, i + 1])
		ends[wc.blow_for(row).id] = true
		_check(wc.blow_for(row).damage_scale * wc.blow_for(row).hit_frames.size() > wc.blow_for(row.left(3)).damage_scale, "%s ends in the strongest: %s" % [row, wc.blow_for(row).display_name])
	_check(ends.size() == 6, "six different ends")
	_check(wc.blow_for("LL") != wc.blow_for("HL") and wc.blow_for("LLL") != wc.blow_for("LHL") and wc.blow_for("LHL") != wc.blow_for("HHL"), "the same click does something else after other clicks")
	player.set_combat_stance(true, false)
	var spawner := get_first_node_in_group(&"monster_spawner") as MonsterSpawner
	for row: String in ["LLLL", "LLHL", "HHHH", "LHHL", "HLLL", "HHLH"]:
		await create_timer(0.8).timeout
		player.stamina = player.max_stamina
		player.mana = player.max_mana
		var d := (load("res://data/monsters/orc_warrior.tres") as MonsterData).duplicate() as MonsterData
		d.max_health = 1e5
		var foe := spawner.spawn(d, player.global_position + Vector2(24, 2))
		foe.set_physics_process(false)
		var seen: Array[StringName] = []
		var hears := func(a: AttackData, _s: String) -> void: seen.append(a.id)
		player.attack_started.connect(hears)
		var hurt: Array[float] = []
		foe.damaged.connect(func(_m: Monster, x: float) -> void: hurt.append(x))
		var from := Time.get_ticks_msec()
		var frames := 0
		for i in 4:
			_check(player.combat_input(&"light" if row[i] == "L" else &"heavy", foe.global_position + Vector2(0, -8)), "%s: click %d" % [row, i + 1])
			while player.current_attack() and (player.sprite.frame < player.current_attack().buffer_from_frame or seen.size() < i + 1) and frames < 900:
				await physics_frame
				frames += 1
			while i < 3 and player.is_attacking() and player.sprite.frame <= player._attack_hit_frames()[-1] and frames < 900:
				await physics_frame
				frames += 1
		while player.is_attacking() and frames < 900:
			await physics_frame
			frames += 1
		player.attack_started.disconnect(hears)
		var wanted: Array[StringName] = []
		for i in 4:
			wanted.append(wc.blow_for(row.left(i + 1)).id)
		_check(seen == wanted and hurt.size() >= 4, "%s: %s, %d hits, %.1f s" % [row, " > ".join(PackedStringArray(seen)), hurt.size(), frames / 60.0])
		_check(frames < 60 * 3 and player.combo_sequence() == "", "quick, and then the row is over")
		foe.queue_free()
		from = from
	# turning right round
	_check(CharacterRig.spun("whirl_cut", "south", 0.0) == "south" and CharacterRig.spun("whirl_cut", "south", 4.0) == "north" and CharacterRig.spun("whirl_cut", "south", 9.0) == "south" and CharacterRig.spun("back_cut", "east", 4.0) == "east", "the whirl shows him from all sides")


func _pace() -> void:
	var speeds: Array[float] = []
	for on: bool in [false, true]:
		player.set_combat_stance(on, false)
		player.global_position = Vector2(236, 158) * 16.0
		await create_timer(0.6).timeout
		Input.action_press(&"move_right")
		for i in 20:
			await physics_frame
		speeds.append(player.velocity.length())
		Input.action_release(&"move_right")
		for i in 10:
			await physics_frame
	_check(speeds[0] > 20.0 and is_equal_approx(speeds[0], speeds[1]), "as fast on guard as at ease (%.0f, %.0f)" % [speeds[0], speeds[1]])


func _press(key: Key, alt: bool = false, shift: bool = false) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = key
	e.keycode = key
	e.alt_pressed = alt
	e.shift_pressed = shift
	e.pressed = true
	return e


func _keys() -> void:
	KeyMap.reset()
	_check(KeyMap.skill_of(_press(KEY_1)) == 0 and KeyMap.skill_of(_press(KEY_4)) == 3 and KeyMap.skill_of(_press(KEY_1, true)) == 4 and KeyMap.skill_of(_press(KEY_4, true)) == 7, "1 to 4, Alt + 1 to 4")
	_check(KeyMap.skill_of(_press(KEY_5)) == -1 and KeyMap.skill_of(_press(KEY_5, true)) == -1 and KeyMap.skill_of(_press(KEY_0)) == -1, "5 to 0 are no skills any more")
	_check(KeyMap.skill_of(_press(KEY_2, false, true)) == 1, "also while he holds Shift to block")
	_check(KeyMap.label(&"skill_6") == "Alt+2" and KeyMap.label(&"ping") == "Wheel", "their names")
	_check(KeyMap.bind(&"skill_5", _press(KEY_Z)) == &"" and KeyMap.skill_of(_press(KEY_Z)) == 4 and KeyMap.skill_of(_press(KEY_1, true)) == -1, "a key he chose")
	_check(KeyMap.bind(&"skill_1", _press(KEY_2)) == &"skill_2" and KeyMap.skill_of(_press(KEY_2)) == 0 and KeyMap.skill_of(_press(KEY_1)) == 1, "two change places")
	KeyMap.load_and_apply()
	_check(KeyMap.skill_of(_press(KEY_Z)) == 4, "kept for the next time")
	_check(not KeyMap.fits(_press(KEY_ALT)) and not KeyMap.fits(_press(KEY_ESCAPE)) and KeyMap.fits(_press(KEY_G)), "not every key will do")
	KeyMap.reset()
	player.set_combat_stance(true, false)
	player.cancel_attack()
	player.rest_skills()
	player._reacting = 0.0
	player._unhandled_input(_press(KEY_1, true))
	_check(player.current_attack() == player.skills()[4], "Alt + 1 on guard: skill 5")
	player.cancel_attack()
	var page: KeysPage = null
	for p in (root.find_child("SettingsMenu", true, false) as SettingsMenu).pages:
		if p is KeysPage:
			page = p
	_check(page != null and page.title() == "Keys", "a page of the menu for them")


func _trees() -> void:
	player.set_combat_stance(false, false)
	player.rest_skills()
	var spawner := get_first_node_in_group(&"monster_spawner") as MonsterSpawner
	var crown: CanopyFader = null
	for h in get_nodes_in_group(&"map_chunk"):
		for t in h.get_children():
			if t.has_node(^"Canopy") and t.name.begins_with("Oak") and (crown == null or (t as Node2D).global_position.distance_to(player.global_position) < crown.global_position.distance_to(player.global_position)):
				crown = t.get_node(^"Canopy") as CanopyFader
	player.global_position = crown.global_position + Vector2(0, 40)
	player.reset_physics_interpolation()
	player.snap_camera()
	for i in 20:
		await physics_frame
	var sprite := crown.get_parent().get_node(^"Sprite") as CanvasItem
	_check(sprite.self_modulate.a > 0.95, "a tree nobody is behind stands whole")
	var m := spawner.spawn(load("res://data/monsters/orc_warrior.tres"), crown.global_position + Vector2(8, -26))
	m.set_physics_process(false)
	await create_timer(0.8).timeout
	_check(sprite.self_modulate.a < 0.6, "one behind it: it goes thin (%.2f)" % sprite.self_modulate.a)
	_check(SeeThrough.of(self).lost.has(m) and (m.get_node(^"SeenThrough") as Sprite2D).visible, "and his outline shows")
	m.global_position = crown.global_position + Vector2(8, 26)
	await create_timer(1.2).timeout
	_check(sprite.self_modulate.a > 0.95, "in front of it the tree is whole again")
	m.queue_free()


func _blood() -> void:
	var spawner := get_first_node_in_group(&"monster_spawner") as MonsterSpawner
	var had := GoblinBlood.marks()
	var m := spawner.spawn(load("res://data/monsters/orc_warrior.tres"), player.global_position + Vector2(30, 0))
	await create_timer(0.3).timeout
	GoblinFx.blood(m.get_parent(), m.global_position, Vector2.RIGHT)
	GoblinFx.blood(m.get_parent(), m.global_position, Vector2.RIGHT, 1.0, &"bone")
	_check(GoblinBlood.marks() == had + 2, "a burst leaves its mark")
	var pool := GoblinBlood._all[-2]
	await create_timer(3.5).timeout
	_check(pool.spread == 1.0 and pool._seen.size() > 150 and pool._done == pool.RINGS and GoblinBlood._all[-1]._seen.is_empty(), "a pool spreads, but not under bones")
	_check(GoblinBlood._air == 0, "nothing is left in the air")
	pool._t = 40.0
	await create_timer(0.2).timeout
	_check(is_instance_valid(pool) and pool.modulate.a == 1.0, "after forty seconds it still lies there")
	pool._t = GoblinBlood.STAYS + GoblinBlood.FADES
	await create_timer(0.2).timeout
	_check(not is_instance_valid(pool), "in the end it goes")
	for i in GoblinBlood.MOST + 6:
		GoblinFx.blood(m.get_parent(), m.global_position, Vector2.LEFT)
	await create_timer(GoblinBlood.FADES + 1.0).timeout
	_check(GoblinBlood.marks() <= GoblinBlood.MOST, "never too many (%d)" % GoblinBlood.marks())
	m.queue_free()
