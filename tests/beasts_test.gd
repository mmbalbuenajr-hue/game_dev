extends SceneTree
## The beasts to ride (docs/mounts.md): every one comes out of the stable, carries him, does what its skill says and what it is always good for.
##   godot --headless --fixed-fps 60 --path . --script res://tests/beasts_test.gd      (BEASTS TEST: PASS)

var bad: int = 0
var p: Player
var st: Stable
var spawner: MonsterSpawner
var open: Vector2


func _initialize() -> void:
	seed(4)
	change_scene_to_file("res://game/main/main.tscn")
	_run.call_deferred()


func check(good: bool, what: String) -> void:
	print("  %s   %s" % ["ok  " if good else "FAIL", what])
	bad += 0 if good else 1


func _go(at: Vector2) -> void:
	p.global_position = at
	p.velocity = Vector2.ZERO
	p.reset_physics_interpolation()
	if p.mount:
		p.mount.global_position = at
		p.mount.velocity = Vector2.ZERO


func _hold(keys: Array, seconds: float) -> void:
	for k: String in keys:
		Input.action_press(k)
	await create_timer(seconds).timeout
	for k: String in keys:
		Input.action_release(k)


func _up(id: StringName) -> Beast:
	if p.mount:
		p.mount.set_down()
	st.choose(id)
	await process_frame
	var b := st.mine() as Beast
	b.global_position = p.global_position
	b.take_up(p)
	await create_timer(0.1).timeout
	return b


func _foe(at: Vector2, kind: String = "goblin_grunt") -> Monster:
	var m := spawner.spawn(load("res://data/monsters/%s.tres" % kind), at)
	m.data = m.data.duplicate()
	m.data.max_health = 500.0
	m.health = 500.0
	m.set_physics_process(false)
	return m


func _run() -> void:
	await create_timer(4.0).timeout
	p = get_first_node_in_group(&"player") as Player
	p.face_mouse_on_guard = false
	st = Stable.of(self)
	spawner = get_first_node_in_group(&"monster_spawner") as MonsterSpawner
	GoblinHordes.of(self).process_mode = Node.PROCESS_MODE_DISABLED
	root.find_children("*", "GoblinCamps", true, false)[0].process_mode = Node.PROCESS_MODE_DISABLED
	for m in get_nodes_in_group(&"monster"):
		m.free()
	# the board
	_go(st.position + Stable.BOARD + Vector2(0, 14))
	p.facing = &"north"
	await create_timer(0.3).timeout
	check(p.interact_ahead() and MountPanel.of(self).visible, "F at the board opens the stable")
	await create_timer(0.5).timeout
	MountPanel.of(self).looked = &"pig"
	MountPanel.of(self)._bring()
	await process_frame
	check(st.mine().data.id == &"pig" and not MountPanel.of(self).visible and get_nodes_in_group(&"mount_ground").size() == 1, "the pig comes out, the horse goes in")
	# open ground outside the town
	open = Vector2(100, 232) * 16.0 + Vector2(-60, 200)
	_go(open)
	await create_timer(3.0).timeout
	open = spawner_free(open)
	for id: StringName in Stable.CHOICE.slice(1):
		BeastRig.book(id)
	await create_timer(0.5).timeout
	for id: StringName in Stable.CHOICE:
		if id == &"horse":
			continue
		_go(open)
		var b := await _up(id)
		check(p.is_riding() and b.data.id == id and b.data.skill_name != "" and b.data.trait_text != "" and b.data.about != "", "%s: he is up" % id)
		var from := p.global_position
		await _hold(["move_right"], 1.0)
		var went := p.global_position.distance_to(from)
		check(went > 55.0, "  it carries him (%d px in a second)" % went)
		check(p.global_position.distance_to(b.global_position) < 2.0 and b.rig.seat.y < -6.0, "  he sits in the saddle (%s)" % b.rig.seat.round())
	# --- skills
	var b := await _up(&"stag")
	_go(open)
	b._dir = Vector2.LEFT
	b.facing = &"west"
	b.leap()
	await _hold(["move_left"], 1.0)
	check(b.act == &"sprint" and b.velocity.length() > 250.0 and b.stamina == b.data.max_stamina, "Graceful Sprint: fast, and it does not tire (%d px/s)" % b.velocity.length())
	check(not b.leap(), "  only one at a time")
	b = await _up(&"lizard")
	_go(open)
	b.facing = &"east"
	var x := p.global_position.x
	b.leap()
	await create_timer(0.7).timeout
	check(p.global_position.x - x > 110.0 and b.act == &"", "Quick Dash (%d px)" % (p.global_position.x - x))
	check(b.rests > 1.0 and not b.leap(), "  then it rests")
	var ground := get_first_node_in_group(&"puddles") as Puddles
	var dry := b._footing()
	ground.set_wetness(1.0)
	check(b._footing() > dry * 1.2, "  faster on mud")
	ground.set_wetness(0.0)
	for row: Array in [[&"ram", "Headbutt"], [&"boar", "Rampage"], [&"hedgehog", "Spike Roll"]]:
		b = await _up(row[0])
		_go(open)
		b.facing = &"east"
		var foe := _foe(open + Vector2(70, 0))
		b.leap()
		await create_timer(minf(b.data.skill_time, 0.9)).timeout
		check(foe.health < 500.0, "%s hits who is in the way (%.0f)" % [row[1], 500.0 - foe.health])
		foe.free()
		await create_timer(b.data.skill_time + 0.2).timeout
		check(b.act == &"" and b.rig.balled == 0.0, "  and it ends")
	p.max_health = 1000.0
	p.health = 1000.0
	p._invulnerable = 0.0
	var plain := p._softened(10.0)
	var got := p.take_hit(10.0, open + Vector2(20, 0))
	check(got < plain * 0.7, "in the hedgehog's saddle blows hurt less (%.1f, not %.1f)" % [got, plain])
	b = await _up(&"bear")
	_go(open)
	var near := _foe(open + Vector2(60, 20))
	near.data.is_boss = false
	b.leap()
	await create_timer(0.9).timeout
	check(near.state in [Monster.State.STUNNED, Monster.State.BROKEN], "Mighty Roar: they stand still with fear (%d)" % near.state)
	near.free()
	p.inventory.add(load("res://data/items/truffle.tres"), 3)
	SaddlebagPanel.toggle(p)
	var bags := get_first_node_in_group(&"saddlebag_panel") as SaddlebagPanel
	check(bags.visible and bags.store == p.bags() and p.bags().slots.size() == 20, "V opens the bear's bags")
	for i in p.inventory.slots.size():
		if p.inventory.slots[i].item and p.inventory.slots[i].item.id == &"truffle":
			bags.move(p.inventory, i, p.bags(), 99)
	check(p.bags().count_of(load("res://data/items/truffle.tres")) == 3, "  it carries three truffles")
	var kept := p.save_state()
	p.bags().remove(0, 3)
	p.bags().load_state(kept["saddlebags"])
	check(p.bags().count_of(load("res://data/items/truffle.tres")) == 3, "  and they are saved")
	bags.close()
	b = await _up(&"wolf")
	_go(open)
	var far := _foe(open + Vector2(500, 100))
	b.leap()
	await create_timer(1.3).timeout
	check(far in BeastSense.of(p).foes(), "Predator's Sense finds who is out of sight")
	far.free()
	# --- over a rock
	b = await _up(&"goat")
	_go(open)
	b.facing = &"east"
	var wall := StaticBody2D.new()
	wall.collision_layer = 1
	var box := CollisionShape2D.new()
	box.shape = RectangleShape2D.new()
	(box.shape as RectangleShape2D).size = Vector2(16, 120)
	wall.add_child(box)
	wall.position = open + Vector2(45, 0)
	p.get_parent().add_child(wall)
	await create_timer(0.2).timeout
	await _hold(["move_right"], 0.7)
	check(p.global_position.x < wall.position.x, "a wall stops the goat")
	b.leap()
	await create_timer(0.3).timeout
	check(b.is_airborne() and b.height() > 15.0 and p.take_hit(10.0, open) == 0.0, "Cliff Jump: high in the air (%d px)" % b.height())
	await create_timer(0.6).timeout
	check(p.global_position.x > wall.position.x + 8.0 and not b.is_airborne(), "  and over it")
	wall.free()
	check(is_equal_approx(b.data.in_grass, 1.0), "  grass does not slow it")
	# --- water
	var wet := Vector2.INF
	for r in range(4, 120):
		for k in 24:
			var at := Vector2(84, 100) * 16.0 + Vector2.from_angle(TAU * k / 24.0) * r * 16.0
			if wet == Vector2.INF and [Vector2.ZERO, Vector2(14, 0), Vector2(-14, 0), Vector2(0, 14), Vector2(0, -14)].all(func(o: Vector2) -> bool: return p.wading.depth_at(at + o) == Wading.SWIMMING):
				wet = at
	check(wet != Vector2.INF, "medium deep water at %s" % (wet / 16.0).round())
	b = await _up(&"frog")
	_go(wet)
	await create_timer(0.5).timeout
	from_water(b, wet)
	await _hold(["move_left"], 0.4)
	await _hold(["move_right"], 0.5)
	check(p.global_position.distance_to(wet) > 3.0 and p.is_riding() and p.wading.depth_at(p.global_position) > Wading.DRY, "the frog swims (%.0f px)" % p.global_position.distance_to(wet))
	b = await _up(&"ram")
	check(p.wading.hold_back(Vector2(0, 0), 0.1) == Vector2.ZERO, "  the ram would not go in")
	# --- the pig
	_go(open)
	b = await _up(&"pig")
	_go(open)
	(get_first_node_in_group(&"treasure") as BuriedTreasure).marks.clear()
	b.leap()
	await create_timer(1.7).timeout
	var spots := Truffles.of(self).spots
	check(spots.size() == 1 and spots[0].distance_to(open) < 300.0, "Treasure Sniff: it smells a truffle")
	if not spots.is_empty():
		var had := p.inventory.count_of(load("res://data/items/truffle.tres"))
		_go(spots[0] + Vector2(3, 2))
		await create_timer(4.0).timeout
		check(Truffles.of(self).spots.is_empty() and p.inventory.count_of(load("res://data/items/truffle.tres")) > had, "  and digs it up")
	var chests := get_first_node_in_group(&"treasure") as BuriedTreasure
	chests.mark(open + Vector2(60, 0))
	b.rests = 0.0
	b.leap()
	await create_timer(1.7).timeout
	check(BeastSense.of(p)._to == open + Vector2(60, 0), "  a chest too")
	_go(open + Vector2(60, 3))
	await create_timer(3.0).timeout
	check(chests.marks.is_empty(), "  and digs that up without a shovel")
	chests.mark(open + Vector2(400, 0))
	b.rests = 0.0
	b.leap()
	await create_timer(1.7).timeout
	var smelt := BeastSense.of(p)._left > 5.0
	await _up(&"stag")
	await create_timer(0.6).timeout
	check(smelt and BeastSense.of(p)._left <= 0.0, "  on another beast he smells nothing any more")
	chests.marks.clear()
	b = await _up(&"pig")
	# --- H: there at once, home again, another one while he rides
	p.mount.set_down()
	_go(open)
	await create_timer(0.5).timeout
	st.mine().global_position = open + Vector2(900, 0)
	MountWheel.of(self).press() # (tapped: H isn't down any more)
	await create_timer(0.15).timeout
	check(p.beckoning, "H: he whistles")
	await create_timer(0.9).timeout
	check(p.is_riding() and p.mount.data.id == &"pig" and not p.beckoning and p.global_position.distance_to(open) < 4.0, "  and sits on it, from far off")
	check(p.mount.formed == 1.0 and p.mount._back.material == null and get_nodes_in_group(&"mount_ground").size() == 1, "  all of it is there, once")
	p.mount.stamina = 41.0
	(p.mount as Beast).rests = 5.0
	Input.action_press("move_right")
	Input.action_press("sprint")
	await create_timer(0.7).timeout
	var fast := p.velocity.length()
	check(MountCall.go(p, &"stag") and p.mount.data.id == &"stag" and p.velocity.length() > fast * 0.95, "another one in the middle of a gallop (%d px/s)" % fast)
	await create_timer(0.7).timeout
	check(MountCall.go(p, &"griffin") and p.mount.data.id == &"griffin" and st.called == &"griffin", "  the griffin too")
	check(not MountCall.go(p, &"griffin"), "  not the one he sits on")
	await create_timer(0.7).timeout
	MountCall.go(p, &"pig")
	check(p.mount.stamina < 80.0 and (p.mount as Beast).rests > 2.0, "changing about doesn't rest them (%d, %.1f s)" % [p.mount.stamina, (p.mount as Beast).rests])
	Input.action_release("move_right")
	Input.action_release("sprint")
	await create_timer(1.2).timeout
	check(get_nodes_in_group(&"mount_griffin").size() == 1 and (get_first_node_in_group(&"mount_griffin") as Mount).global_position.distance_to(Stable.place(0, &"griffin")) < 60.0, "  the griffin is back at its nest")
	MountCall.go(p)
	await create_timer(1.1).timeout
	check(not p.is_riding() and st.mine().global_position.distance_to(st.mine().home) < 60.0, "H in the saddle: down, and it goes home")
	MountCall.go(p, &"wolf")
	await create_timer(0.15).timeout
	p._invulnerable = 0.0
	p.take_hit(6.0, p.global_position + Vector2(20, 0))
	await create_timer(0.8).timeout
	check(not p.is_riding() and not p.beckoning, "a blow breaks the call off")
	p.health = p.max_health
	p._reacting = 0.0
	var shore := p.global_position
	_go(wet)
	await create_timer(0.4).timeout
	check(not MountCall.go(p, &"wolf") and MountCall.go(p, &"frog"), "in the water only the frog comes")
	await create_timer(1.0).timeout
	check(p.is_riding() and p.mount.data.id == &"frog", "  and carries him")
	check(not MountCall.go(p, &"bear") and p.is_riding(), "  no bear there")
	p.mount.set_down()
	_go(Vector2(HomeStarter.DOORS[0]) * 16.0 + Vector2(16, -40))
	await create_timer(0.3).timeout
	check(not MountCall.go(p, &"wolf"), "not in a house")
	_go(shore)
	Input.action_press("whistle")
	MountWheel.of(self).press()
	await create_timer(0.35).timeout
	var wheel := MountWheel.of(self)
	check(wheel.open and MountWheel.all().size() == 12, "H held: the wheel, all twelve")
	wheel.on = MountWheel.all().find(&"pig")
	Input.action_release("whistle")
	await create_timer(1.2).timeout
	check(not wheel.open and p.is_riding() and p.mount.data.id == &"pig", "  let go on the pig: there it is")
	# --- called, saved
	p.mount.set_down()
	b = st.mine() as Beast
	b.global_position = open + Vector2(200, 0)
	b.reset_physics_interpolation()
	b.whistle()
	await create_timer(4.0).timeout
	check(b.global_position.distance_to(p.global_position) < 60.0, "it comes when he whistles (%d px)" % b.global_position.distance_to(p.global_position))
	var saved := st.save_state()
	st.choose(&"horse")
	await process_frame
	st.load_state(saved)
	await process_frame
	check(st.mine().data.id == &"pig", "the stable remembers which one he chose")
	st.load_state({"position": open, "stamina": 50.0, "facing": &"east"})
	check(st.mine() != null, "an old save is read too")
	print("BEASTS TEST: %s" % ("PASS" if bad == 0 else "FAIL (%d)" % bad))
	quit()


func from_water(b: Beast, _at: Vector2) -> void:
	check(b._sunk > 4.0, "the frog lies in the water (%.1f)" % b._sunk)


## Ground with nothing solid for 300 px to the right.
func spawner_free(round_: Vector2) -> Vector2:
	for r in 60:
		for k in 12:
			var at := (round_ + Vector2.from_angle(TAU * k / 12.0) * r * 16.0).round()
			var free := true
			for i in range(-10, 30):
				for y: float in [-16.0, -8.0, 0.0, 8.0, 16.0]:
					free = free and spawner.is_free(at + Vector2(i * 12.0, y)) and p.wading.depth_at(at + Vector2(i * 12.0, y)) == Wading.DRY
				if not free:
					break
			if free:
				return at
	return round_
