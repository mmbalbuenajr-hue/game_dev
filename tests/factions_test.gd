extends SceneTree
## The peoples of the forest (docs/factions.md): data, whose land is whose, hordes, camps and what becomes of them, elites, giants, quarrels, water.
## godot --headless --fixed-fps 60 --path . --script res://tests/factions_test.gd   (must print FACTIONS TEST: PASS)

var _failed: int = 0
var player: Player
var spawner: MonsterSpawner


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
	spawner = get_first_node_in_group(&"monster_spawner") as MonsterSpawner
	GoblinHordes.of(self).set_process(false)
	GoblinCamps.of(self).set_process(false)
	root.get_node("GameClock").call(&"set_phase", &"day", 100.0)
	player.max_health = 1e7
	player.health = 1e7
	_data()
	_land()
	_lairland()
	await _life()
	await _clear()
	await _every_kind()
	await _elites()
	await _quarrel()
	await _water()
	await _troll()
	await _giants()
	await _camps()
	print("FACTIONS TEST: ", "PASS" if _failed == 0 else "%d FAILED" % _failed)
	quit(1 if _failed else 0)


## Nothing in rows round an arena, the old forest wilder the farther out, and animals at home in all of it.
func _life() -> void:
	for b: Dictionary in GoblinCamp._big:
		var rows := 0
		var rim: Array = GoblinCamp.things_of(b)
		rim = rim.filter(func(t: Array) -> bool: return not ("_low_" in t[0] or "_flat_" in t[0]))
		for a: Array in rim: # the same picture three times over at the same step: that is a stair
			for c: Array in rim:
				var step := (c[1] as Vector2) - (a[1] as Vector2)
				if a[0] == c[0] and step.length() > 8.0 and step.length() < 90.0:
					rows += 1 if rim.any(func(t: Array) -> bool: return t[0] == a[0] and (t[1] as Vector2).distance_to((c[1] as Vector2) + step) < 3.0) else 0
		_check(rim.size() > 30 and rows <= 2, "%s: what stands round him is not in rows (%d of %d)" % [b["boss"], rows, rim.size()])
	_check(Lairland.wild(Vector2(150, 110)) < 0.05, "the forest at the town is tame")
	var far := 0.0
	for k in 24:
		far = maxf(far, Lairland.wild(Vector2(150, 110) + Vector2.from_angle(TAU * k / 24.0) * 480.0))
	_check(far > 0.6, "far out it is old and wild (%.2f)" % far)
	var life := LandLife.of(self)
	_check(life != null, "the lands have their small animals")
	for kind: StringName in [&"spiderling", &"beetle", &"rat", &"crab", &"snake", &"toad", &"moth", &"fly", &"bat"]:
		life._add(kind, player.global_position + Vector2(40, 10), player.global_position)
	_check(life.small.size() >= 9 and life.small.size() <= LandLife.MOST, "every kind of them can be there")
	var deer: Array[WildBeast] = life.herd(player.global_position + Vector2(90, 0), false)
	_check(deer.size() >= 1, "deer come as a herd (%d)" % deer.size())
	if not deer.is_empty():
		deer[0].startle(player.global_position)
		for i in 40:
			await physics_frame
		_check(deer.all(func(d: WildBeast) -> bool: return not is_instance_valid(d) or d.state == WildBeast.State.FLEE), "one is startled, all of them know")
		for d in deer:
			if is_instance_valid(d):
				d.queue_free()
	life.small.clear()


## The land turns toward a giant's lair (Lairland): more of it the nearer, his people in it, every picture there.
func _lairland() -> void:
	for prop in Lairland.props():
		if not ResourceLoader.exists("res://game/world/props/%s.tscn" % prop):
			_check(false, "%s has a scene" % prop)
	var gen := Wilds.of(self).gen
	var lairs := 0
	for s: Dictionary in GoblinCamp.sites():
		if not s.has("boss"):
			continue
		lairs += 1
		var mid := Vector2(s["at"])
		var id := "land_%s_" % Lairland.LANDS[s["boss"]]["id"]
		var share: Array = []
		var stage: Array = []
		for ring: Vector2 in [Vector2(32, 52), Vector2(60, 84), Vector2(96, 124)]:
			ring *= (Lairland.REACH.get(s["boss"], Vector2(Lairland.FAR, 0)) as Vector2).x / Lairland.FAR
			var his := 0.0
			var all := 0.0
			var how := 0.0
			for y in range(floori((mid.y - ring.y) / 24.0), ceili((mid.y + ring.y) / 24.0)):
				for x in range(floori((mid.x - ring.y) / 24.0), ceili((mid.x + ring.y) / 24.0)):
					if not Wilds._has_wild(Vector2i(x, y)):
						continue
					for q: Array in Wilds.of(self).data(Vector2i(x, y))["props"]:
						var d := (q[1] as Vector2 / 16.0).distance_to(mid)
						if d > ring.x and d < ring.y and WildsGen.is_tree(q[0]):
							all += 1.0
							if (q[0] as String).begins_with(id):
								his += 1.0
								how += float(Lairland.STAGES[Lairland.LANDS[s["boss"]]["id"]][int((q[0] as String).trim_suffix("_b").right(1)) - 1])
			share.append(his / maxf(all, 1.0))
			stage.append(how / maxf(his, 1.0))
		_check((share[0] > 0.75 and share[0] > share[1] or s["boss"] == &"forgotten_knight") and share[1] > share[2] and share[2] > 0.01, "%s: its trees grow thicker toward the lair (%.2f %.2f %.2f)" % [s["boss"], share[2], share[1], share[0]])
		# (the old graveyard keeps the trees it has)
		_check(stage[0] > stage[1] and stage[1] > stage[2], "and stranger (%.1f %.1f %.1f)" % [stage[2], stage[1], stage[0]])
		_check(Lairland.strength(mid) > 0.99 and Territory.people(mid + Vector2(16, 0)) == s["of"], "all of it is his there")
	_check(lairs == 7 and Lairland.withers().size() == 7, "seven lairs have a land")
	for b: Dictionary in GoblinCamp._big:
		var free := 0
		for k in 60: # there is room to fight him
			var spot := Vector2(b["at"]) + Vector2.from_angle(TAU * k / 20.0) * GoblinCamp.ARENA * (0.25 + 0.27 * (k / 20))
			free += 1 if gen.shore(spot) > 0.0 and not GoblinCamp.things_of(b).any(func(t: Array) -> bool: return not ("_low_" in t[0] or "_flat_" in t[0]) and (t[1] as Vector2 / 16.0).distance_to(spot) < 1.5) else 0
		_check(free >= 54, "%s has a wide place of his own (%d of 60)" % [b["boss"], free])
		_check(Lairland.depth(Vector2(b["at"])) == 3 and GoblinHordes.danger(Vector2(b["at"])) == 4, "the middle of it is the most dangerous")
	var weak := load("res://data/monsters/skeleton.tres") as MonsterData
	_check(Elites.lift(weak, 0, 3).max_health > weak.max_health * 1.8 and Elites.lift(weak, 0, 3).display_name.begins_with("Dread") and Elites.lift(weak, 0, 0) == weak, "deep in it they are harder")
	_check(Elites.code(6, 3) & 31 == 6 and Elites.code(6, 3) >> 5 == 3, "both travel in one number")
	_check(Lairland.strength(Vector2(136, 108)) == 0.0 and Lairland.tinted(Vector2(136, 108)) == Color.WHITE, "the town is as it always was")
	_check(gen.chunk(Vector2i(9, 21))["props"].size() == gen.chunk(Vector2i(9, 21))["props"].size(), "and it is the same each time")


func _clear(at: Vector2 = Vector2(236, 158) * 16.0) -> void:
	for m in get_nodes_in_group(&"monster") + get_nodes_in_group(&"pickup"):
		m.queue_free()
	player.global_position = at
	player.reset_physics_interpolation()
	player.snap_camera()
	for i in 12:
		await physics_frame


func _all() -> Array[MonsterData]:
	var out: Array[MonsterData] = []
	for f in ResourceLoader.list_directory("res://data/monsters/"):
		if f.ends_with(".tres"):
			var d := load("res://data/monsters/" + f) as MonsterData
			if d.body != "":
				out.append(d)
	return out


func _data() -> void:
	var peoples := {}
	for d in _all():
		peoples[d.faction] = int(peoples.get(d.faction, 0)) + 1
		while not GoblinMoves.fetch(d):
			pass
		var stance := d.stance if d.stance != "" else d.body
		var wrong := d.moves.filter(func(m: MonsterMove) -> bool: return not GoblinMoves.has(stance, m.clip) or (m.kind not in [MonsterMove.Kind.CHARGE, MonsterMove.Kind.HOP, MonsterMove.Kind.SPIN] and GoblinMoves.clip(stance, m.clip).hits.is_empty()))
		var fine := wrong.is_empty() and d.multipliers.size() >= 15 and d.hurt_side.size.x > 0.0 and d.bar_height > 0.0
		for clip: String in ["idle", "walk", "run", "hurt", "death"]:
			fine = fine and GoblinMoves.has(stance, clip)
		for next: MonsterMove in d.moves:
			for id in next.next:
				fine = fine and d.moves.any(func(m: MonsterMove) -> bool: return m.id == id)
		if not fine or d.id != &"spider_egg" and (d.lore == "" or d.advice == ""):
			_check(false, "%s is whole (%s)" % [d.id, str(wrong.map(func(m: MonsterMove) -> String: return m.clip))])
		for it in d.drop_items:
			if it == null or it.icon == null or it.description == "":
				_check(false, "%s leaves something real" % d.id)
	_check(peoples.size() == 7, "seven peoples %s" % str(peoples))


func _land() -> void:
	var town := Rect2(TownPlan.TOWN).get_center()
	_check(Territory.zone(town) == 0, "the town is safe")
	var hordes := GoblinHordes.of(self)
	var seen := {}
	var zones := {}
	var empty := 0
	for y in range(-350, 540, 14):
		for x in range(-520, 830, 14):
			var at := Vector2(x, y)
			var z := Territory.zone(at)
			var who := Territory.people(at)
			seen[who] = int(seen.get(who, 0)) + 1
			zones[z] = int(zones.get(z, 0)) + 1
			if z > 0 and hordes.fitting(at).is_empty():
				empty += 1
	_check(seen.size() == 7 and zones.size() == 5, "every people has land, every zone is there %s %s" % [str(seen), str(zones)])
	_check(empty == 0, "somebody roams everywhere (%d empty)" % empty)
	var lairs := {}
	var camps := {}
	for s: Dictionary in GoblinCamp.sites():
		camps[s["of"]] = int(camps.get(s["of"], 0)) + 1
		if s.has("boss"):
			lairs[s["boss"]] = s["zone"]
	_check(lairs.size() == 7, "seven giants have a place %s" % str(lairs))
	_check(camps.size() == 7, "every people has camps %s" % str(camps))
	for b in hordes.bands:
		if b.kinds.any(func(k: MonsterData) -> bool: return k == null or k.faction != b.faction) or b.least.size() != b.kinds.size():
			_check(false, "band %s is of one people" % b.id)


## Each kind stands before him for a while: it must do something, be hit, and die.
func _every_kind() -> void:
	var idle: Array = []
	var stuck: Array = []
	for d in _all():
		if d.bulk == 2 or d.id == &"spider_egg":
			continue
		var at := player.global_position
		var g := spawner.spawn(d, at + Vector2(46, 12)) as Goblin
		g.provoke()
		var used := {}
		for i in 480:
			await physics_frame
			if g._move:
				used[g._move.id] = true
				if i > 200 and used.size() > 1:
					break
		if used.is_empty():
			idle.append(d.id)
		g.take_hit(1e8, at)
		await physics_frame
		if g.state != Monster.State.DEAD:
			stuck.append(d.id)
		g.queue_free()
		for m in get_nodes_in_group(&"monster") + get_nodes_in_group(&"pickup"):
			m.queue_free()
		player.health = 1e7
	_check(idle.is_empty(), "every kind attacks %s" % str(idle))
	_check(stuck.is_empty(), "every kind can die %s" % str(stuck))


func _elites() -> void:
	await _clear()
	var at := player.global_position
	for i in range(1, Elites.ALL.size()):
		var g := spawner.spawn(load("res://data/monsters/skeleton.tres"), at + Vector2(50, 0), -1, i) as Goblin
		g.provoke()
		for n in 90:
			await physics_frame
		if g.data.max_health <= g.kin.max_health or not g.data.display_name.begins_with(Elites.ALL[i]["name"]) or g.kin.id != &"skeleton":
			_check(false, "elite %s" % Elites.ALL[i]["name"])
		g.take_hit(1e8, at)
	_check(true, "fourteen sorts of elites")
	for n in 80:
		await physics_frame
	await _clear()


## Two peoples that hate each other meet, and nobody looks.
func _quarrel() -> void:
	await _clear()
	var at := player.global_position + Vector2(300, 0)
	var all: Array[Goblin] = []
	for i in 3:
		all.append(spawner.spawn(load("res://data/monsters/goblin_grunt.tres"), at + Vector2(-40, i * 16)) as Goblin)
		all.append(spawner.spawn(load("res://data/monsters/skeleton.tres"), at + Vector2(40, i * 16)) as Goblin)
	for i in 1200:
		await physics_frame
	var dead := all.filter(func(g: Variant) -> bool: return not is_instance_valid(g) or (g as Goblin).state == Monster.State.DEAD).size()
	_check(dead >= 2, "goblins and the dead fight each other (%d fell)" % dead)
	_check(get_nodes_in_group(&"pickup").is_empty(), "and leave nothing for him")


func _water() -> void:
	var waters := get_first_node_in_group(&"fishing_waters") as FishingWaters
	var lake := Vector2.INF
	for m in get_nodes_in_group(&"pond"):
		if m.name == "Lake":
			lake = (m as Node2D).global_position
	_check(lake != Vector2.INF and waters.can_float(lake), "the lake is there")
	await _clear(lake + Vector2(0, 260))
	var g := spawner.spawn(load("res://data/monsters/mire_spearman.tres"), lake) as Goblin
	var dry := spawner.spawn(load("res://data/monsters/goblin_grunt.tres"), lake + Vector2(0, 230)) as Goblin
	g.provoke()
	var wet := 0
	var under := 0.0
	for i in 400:
		await physics_frame
		wet = maxi(wet, g._wet)
		under = maxf(under, g._dived)
	_check(wet >= 2 and under > 0.8, "a Mireborn swims under the water (%d, %.1f)" % [wet, under])
	_check(g.global_position.distance_to(lake) > 60.0, "and comes through it")
	_check(dry._wet == 0 and (dry.collision_mask & WaterRules.LAYER) != 0, "a goblin doesn't")


func _troll() -> void:
	await _clear()
	var g := spawner.spawn(load("res://data/monsters/forest_troll.tres"), player.global_position + Vector2(60, 0)) as Goblin
	await physics_frame
	g.health = 100.0
	for i in 120:
		await physics_frame
	var grown := g.health
	_check(grown > 104.0, "a troll grows together again (%.0f)" % grown)
	var burn := DamageCalc.Hit.new()
	burn.health_damage = 1.0
	burn.by_type = {&"fire": 1.0}
	g.receive_hit(burn, player.global_position)
	var after := g.health
	for i in 100:
		await physics_frame
	_check(g.health <= after + 0.01, "but not where fire was")


func _giants() -> void:
	for id: String in OS.get_cmdline_user_args() if not OS.get_cmdline_user_args().is_empty() else ["forgotten_knight", "orc_overlord", "ancient_treant", "spider_broodmother", "ancient_grizzly", "ancient_shellback", "drowned_king"]:
		await _clear()
		var d := load("res://data/monsters/%s.tres" % id) as MonsterData
		var at := player.global_position
		var g := spawner.spawn(d, at + Vector2(0, -60)) as Giant
		var fell := [false]
		g.fallen.connect(func(_w: Giant) -> void: fell[0] = true)
		var used := {}
		var phases := {}
		for i in 5400:
			await physics_frame
			if g._move:
				used[g._move.id] = true
			phases[g.phase] = true
			player.health = 1e7
			if i == 1500:
				g.health = d.max_health * 0.6
			elif i == 3300:
				g.health = d.max_health * 0.3
			if i % 200 == 199: # (he is thrown about, and comes back)
				player.global_position = at + Vector2.from_angle(i) * 60.0
		_check(phases.size() == 3 and used.has(g.opens[2]) and used.has(g.opens[3]) and used.size() >= d.moves.size() - 2, "%s: three phases, %d of %d moves %s" % [d.display_name, used.size(), d.moves.size(), str(used.keys())])
		_check(g.global_position.distance_to(g.home) < 760.0, "it stays about (%.0f from its place, he is %.0f away from it, state %d)" % [g.global_position.distance_to(g.home), g.global_position.distance_to(player.global_position), g.state])
		g.take_hit(1e8, at)
		for i in 10:
			await physics_frame
		_check(fell[0] and get_nodes_in_group(&"pickup").size() > 5, "it falls and leaves what it had")


func _camps() -> void:
	var camps := GoblinCamps.of(self)
	camps.set_process(true)
	for who: StringName in GoblinCamp.PREFIX:
		var s: Dictionary = {}
		for q: Dictionary in GoblinCamp.sites():
			if q["of"] == who and not q.has("boss") and (s.is_empty() or int(q["size"]) == 2):
				s = q
		var mid := GoblinCamp.middle(s)
		await _clear(mid + Vector2(0, 420))
		for i in 900:
			await process_frame
			if camps.at_home(s["i"]).size() > 0:
				break
		var folk := camps.at_home(s["i"]).size()
		_check(folk >= 5 and camps.state_of(s["i"]) in [GoblinCamps.State.OCCUPIED, GoblinCamps.State.ALERTED], "%s: %d at home" % [GoblinCamps.title_of(s), folk])
		for n in 300:
			for g: Goblin in camps.at_home(s["i"]):
				g.take_hit(1e8, mid)
			await process_frame
			if camps.chief_of(s["i"]):
				break
		var chief := camps.chief_of(s["i"])
		_check(chief != null and chief.data.faction == who, "its leader comes out (%s)" % (chief.title() if chief else "nobody"))
		if chief:
			chief.take_hit(1e8, mid)
		await process_frame
		_check(camps.state_of(s["i"]) == GoblinCamps.State.CLEARED, "and with him it falls")
		var today: int = camps._today()
		camps.fell[s["i"]] = today - 4
		for i in 60:
			await process_frame
		_check(camps.has_fallen(s["i"]), "nobody comes back while he is near")
		player.global_position = mid + Vector2(0, 2600)
		for i in 60:
			await process_frame
		_check(not camps.has_fallen(s["i"]), "when he is away others move in")
