extends SceneTree
## The frenzy by night: monsters turn at nightfall, are stronger until dawn, and their eyes burn red.
## godot --headless --fixed-fps 60 --path . --script res://tests/frenzy_test.gd   (must print FRENZY TEST: PASS)

var _failed: int = 0
var player: Player
var clock: Node


func _initialize() -> void:
	_go.call_deferred()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed += 1
	print("ok    " if ok else "FAIL  ", what)


func _steps(n: int) -> void:
	for i in n:
		await physics_frame


func _go() -> void:
	change_scene_to_file("res://game/main/main.tscn")
	await _wait_scene()
	clock = root.get_node("GameClock")
	player = get_first_node_in_group(&"player") as Player
	GoblinHordes.of(self).set_process(false)
	player.max_health = 1e6
	player.health = 1e6
	player.global_position = Vector2(236, 158) * 16.0
	player.reset_physics_interpolation()
	for m in get_nodes_in_group(&"monster"):
		m.queue_free()
	clock.call("set_phase", &"day", 100.0)
	await _steps(20)
	var spawner := get_first_node_in_group(&"monster_spawner") as MonsterSpawner
	var orc := spawner.spawn(load("res://data/monsters/orc_warrior.tres"), player.global_position + Vector2(70, 0)) as Goblin
	var boss := spawner.spawn(load("res://data/monsters/orc_overlord.tres"), player.global_position + Vector2(-150, -90)) as Goblin
	await _steps(60)
	var eyes := root.find_child("FrenzyEyes", true, false) as FrenzyEyes
	var by_day := orc.data
	_check(not orc.frenzied and eyes.burning() == 0, "calm by day")
	orc.health = by_day.max_health * 0.5
	player._invulnerable = 0.0
	var soft := player.take_hit(100.0, orc.global_position, orc)
	clock.call("set_phase", &"night", 0.0)
	await _steps(int((Frenzy.SPREAD + 1.0) * 60.0))
	_check(orc.frenzied and boss.frenzied, "they turn at nightfall")
	_check(is_equal_approx(orc.data.max_health, by_day.max_health * Frenzy.HEALTH) and orc.data.chase_speed > by_day.chase_speed and orc.data.aggro_radius > by_day.aggro_radius, "tougher, faster, sees further")
	_check(orc.kin.id == &"orc_warrior" and orc.health > by_day.max_health * 0.5 and orc.health <= orc.data.max_health * 0.52, "its wounds stay in proportion")
	_check(boss.data.max_health / boss.calm.max_health < Frenzy.HEALTH and Frenzy.harm(boss) < Frenzy.harm(orc), "giants a little less")
	player._invulnerable = 0.0
	var hard := player.take_hit(100.0, orc.global_position, orc)
	_check(absf(hard / soft - Frenzy.HARM) < 0.02, "it strikes harder (%.2f x)" % (hard / soft))
	_check(eyes.burning() >= 1, "eyes burn (%d)" % eyes.burning())
	orc._way = "south"
	orc.set_physics_process(false)
	await _wait(12)
	_check(eyes.eyes_of(orc).size() == 2 and absf(eyes.eyes_of(orc)[0].x - orc.global_position.x) < 14.0 and eyes.eyes_of(orc)[0].y < orc.global_position.y - 14.0, "two eyes in its head")
	orc._way = "north"
	await _wait(12)
	_check(eyes.eyes_of(orc).is_empty(), "none from behind")
	orc.set_physics_process(true)
	clock.call("set_phase", &"day", 100.0)
	await _steps(40)
	_check(not orc.frenzied and orc.data == by_day and orc.health <= by_day.max_health, "calm again at dawn")
	await _steps(60)
	_check(eyes.burning() == 0, "the eyes go out")
	orc.queue_free()
	boss.queue_free()
	var without: Array[String] = []
	for f in DirAccess.get_files_at("res://data/monsters"):
		if f.ends_with(".tres"):
			var d := load("res://data/monsters/" + f) as MonsterData
			if d and not d.gone and d.body not in ["", "egg", "leech", "bloom"] and GoblinRig.eye_spots(d.body, 0, "south").is_empty():
				without.append(d.body)
	_check(without.is_empty(), "every kind has eyes %s" % [without])
	print("FRENZY TEST: ", "PASS" if _failed == 0 else "%d FAILED" % _failed)
	quit(_failed)


func _wait_scene() -> void:
	await _wait(60)


func _wait(n: int) -> void:
	for i in n:
		await process_frame
