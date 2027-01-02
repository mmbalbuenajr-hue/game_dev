extends SceneTree
## What each weapon class really does in the hands (docs/weapons.md "Balance"): a hunter in knight's steel strikes dummies that stand still, for SECONDS each:
## plain blows on one; everything he has (skills as soon as they are ready, blows between) on one; the same on a horde of six. Harm and poise a second, and how long he stands
## planted in a blow. Numbers, not a verdict: who can stay at his distance, and who gets hit for it, only a fight shows.
##   godot --headless --fixed-fps 60 --path . --script res://tests/weapon_balance.gd [-- class]

const SECONDS := 20.0
const AT := {"sword_shield": 24.0, "greatsword": 38.0, "bow": 90.0, "staff": 85.0, "gauntlet": 20.0, "daggers": 20.0, "spear": 44.0, "battleaxe": 30.0} ## where he likes to stand
var player: Player
var dummies: Array[Monster] = []
var kind: MonsterData


func _initialize() -> void:
	seed(7)
	change_scene_to_file("res://game/main/main.tscn")
	_run.call_deferred()


func _run() -> void:
	await create_timer(1.5).timeout
	player = get_first_node_in_group(&"player") as Player
	for n in get_nodes_in_group(&"monster"):
		n.queue_free()
	for n in root.find_children("*", "GoblinHordes", true, false) + root.find_children("*", "MonsterSpawner", true, false):
		n.process_mode = Node.PROCESS_MODE_DISABLED
	for g: StringName in [&"townsfolk", &"critter", &"settlement", &"critter_spawner", &"livestock", &"weather", &"puddles"]: # (the rest of the world waits: it only takes time)
		for n in get_nodes_in_group(g):
			n.process_mode = Node.PROCESS_MODE_DISABLED
	player.face_mouse_on_guard = false
	kind = (load("res://data/monsters/slime.tres") as MonsterData).duplicate() as MonsterData
	kind.max_health = 9.0e6
	kind.max_poise = 9.0e6
	kind.armor = 0.0
	kind.multipliers = {}
	print("%-14s | blows on one      | all on one        | on a horde of six | planted" % "")
	var only := OS.get_cmdline_user_args()
	for c: String in AT:
		if not only.is_empty() and not only.has(c):
			continue
		var id := "knight_" + ("sword" if c == "sword_shield" else c)
		player.equipment.equip(load("res://data/items/%s.tres" % id))
		if c == "sword_shield":
			player.equipment.equip(load("res://data/items/knight_shield.tres"))
		var words := "%-14s" % c
		for mode in 3:
			var got := await _fight(float(AT[c]), 6 if mode == 2 else 1, mode > 0)
			words += " | %5.1f hp %5.1f po " % [got[0], got[1]]
			if mode == 2:
				words += " | %2d%%" % roundi(got[2] * 100.0)
		print(words)
	quit()


func _fight(far: float, many: int, skills: bool) -> Array:
	var spot := Vector2(153.5, 120.0) * 16.0
	player.set_combat_stance(true, false)
	player.rest_skills()
	player.boons.clear()
	var spawner := get_first_node_in_group(&"monster_spawner") as MonsterSpawner
	var harm := [0.0, 0.0]
	for i in many:
		var m := spawner.spawn(kind, spot + Vector2(far, 0) + ([Vector2.ZERO, Vector2(4, -14), Vector2(5, 14), Vector2(18, -7), Vector2(18, 8), Vector2(12, 24)][i] as Vector2))
		m.set_physics_process(false)
		m.set_meta(&"at", m.global_position)
		dummies.append(m)
	var t := 0.0
	var planted := 0.0
	var last: AttackData
	while t < SECONDS:
		player.health = player.max_health
		player.mana = player.max_mana
		if player.current_attack() != last or last == null: # (each blow carries him forward: back to his place for the next)
			last = player.current_attack()
			player.global_position = spot
			player.reset_physics_interpolation()
			for m in dummies:
				m.global_position = m.get_meta(&"at")
		var did := false
		if skills and player.current_attack() == null:
			for k: int in [7, 3, 1, 2, 0]:
				if player.can_use_skill(k):
					did = player.use_skill(k, dummies[0].global_position)
					break
		if not did and (player.current_attack() == null or player.current_attack().finisher_sequence == ""):
			player.combat_input(&"light", dummies[0].global_position)
		await physics_frame
		t += 1.0 / 60.0
		if player.current_attack():
			planted += 1.0 / 60.0
	for m in dummies:
		harm[0] += kind.max_health - m.health
		harm[1] += kind.max_poise - m.poise
		m.queue_free()
	dummies.clear()
	while player.current_attack():
		await physics_frame
	return [harm[0] / SECONDS, harm[1] / SECONDS, planted / SECONDS]
