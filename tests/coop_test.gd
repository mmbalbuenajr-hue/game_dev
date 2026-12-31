extends SceneTree
## Co-op with two real games (docs/coop.md): python3 tests/run_coop_test.py starts this script twice, as the
## host and as a guest, over the loopback network. Each prints its checks and PASS or FAIL.

const PORT := 24777
var role: String = "host"
var failures: int = 0
var shots: bool = false


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a in ["host", "guest"]:
			role = a
		elif a == "shots":
			shots = true
	Settlement.at_work = false # until his own check
	SaveGame.file_name = "user://coop_test_%d.dat"
	var main := (load("res://game/main/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	current_scene = main
	_run()


func _check(ok: bool, what: String) -> void:
	print("%s  %s %s" % [role, "ok  " if ok else "FAIL", what])
	if not ok:
		failures += 1


func _until(what: Callable, seconds: float = 12.0) -> bool:
	var left := seconds
	while left > 0.0:
		if what.call():
			return true
		await create_timer(0.05).timeout
		left -= 0.05
	return false


func _player() -> Player:
	return get_first_node_in_group(&"player") as Player


func _coop() -> Coop:
	return Coop.me


func _shot(file: String) -> void:
	if shots:
		await process_frame
		root.get_texture().get_image().save_png("/tmp/coop_%s_%s.png" % [role, file])


func _run() -> void:
	for i in 30:
		await physics_frame
	root.get_node("GameClock").set("paused", false)
	_coop().set_player_name("Bram" if role == "host" else "Anna")
	((get_first_node_in_group(&"settlement") as Settlement).folk[&"jocelin"] as Settlement.Person).wares[&"sickle"] = 1 # (nobody in town wants it)
	if role == "host":
		await _host()
	else:
		await _guest()
	print("COOP TEST %s: %s" % [role.to_upper(), "PASS" if failures == 0 else "FAIL (%d)" % failures])
	quit(0 if failures == 0 else 1)


func _at(offset: Vector2) -> Vector2:
	return _player().respawn_point + offset


func _host() -> void:
	var p := _player()
	p.face_mouse_on_guard = false
	var clock := root.get_node("GameClock")
	clock.day = 4
	ConquestClub.of(self).stock.push_front({"id": &"militia", "n": 2})
	var farm := get_first_node_in_group(&"farm_land") as FarmLand
	var fire := get_first_node_in_group(&"campfire") as Campfire
	var spawner := get_first_node_in_group(&"monster_spawner") as MonsterSpawner
	_check(_coop().host(PORT), "opens his world")
	# a plot tilled before anyone joins: the guest must get it with the world
	var early := Vector2i((_at(Vector2(-70, 30)) / 16.0).floor())
	while not farm.can_till(early):
		early += Vector2i(1, 0)
	farm.till(early)
	root.set_meta(&"early", early)
	fire.show_pot(true)
	_check(await _until(func() -> bool: return _coop().others().size() == 1, 40.0), "a guest joins")
	_answers()
	var body := _coop().others()[0][3] as RemotePlayer
	_check(_coop().others()[0][0] == "ANNA", "with her name")
	_check(await _until(func() -> bool: return body.knight.visible and body.knight.global_position.distance_to(p.respawn_point) < 80.0),
		"she stands at the camp")
	_check(await _until(func() -> bool: return body.knight.equipment.get_item(ItemData.Slot.PRIMARY) != null), "wearing her gear")
	await create_timer(1.0).timeout
	# the clock
	clock.set_phase(&"dusk", 40.0)
	# till a plot, fell nothing yet
	var late := early + Vector2i(0, 1)
	while not farm.can_till(late):
		late += Vector2i(0, 1)
	farm.till(late)
	# the guest adds fuel and logs to the kiln
	var fuel := fire.fuel.size()
	_check(await _until(func() -> bool: return fire.fuel.size() == fuel + 1), "her log burns on the host's fire")
	var kiln := get_first_node_in_group(&"charcoal_kiln") as CharcoalKiln
	_check(await _until(func() -> bool: return kiln.logs == 4 or kiln.charcoal > 0), "her logs are in the kiln (%d)" % kiln.logs)
	# she cuts tall grass
	var grass := get_first_node_in_group(&"tall_grass") as TallGrass
	_check(await _until(func() -> bool: return grass.cut_count() > 0, 20.0), "the grass she cut is cut here (%d)" % grass.cut_count())
	# she breaks a thing in the forest
	var harvest := get_first_node_in_group(&"harvesting") as Harvesting
	_check(await _until(func() -> bool: return harvest._broken.size() > 0, 20.0), "what she broke is gone here")
	# a monster by her: she kills it
	_check(await _until(func() -> bool: return body.knight.combat_stance, 20.0), "she draws her sword")
	var slime := spawner.spawn(load("res://data/monsters/slime.tres") as MonsterData, body.knight.global_position + Vector2(26, 0))
	await _shot("fight")
	_check(await _until(func() -> bool: return not is_instance_valid(slime) or slime.state == Monster.State.DEAD, 20.0), "she kills the slime on the host's PC")
	# her Storm Slam: the field works on the host's monsters
	var wolf := spawner.spawn(load("res://data/monsters/wolf.tres") as MonsterData, body.knight.global_position + Vector2(22, 0))
	wolf.set_physics_process(false)
	wolf.health = 400.0
	_check(await _until(func() -> bool: return wolf.statuses.has(&"storm_slow"), 25.0), "her Storm Slam: the host slows the wolf in her field")
	var had := wolf.health
	await create_timer(2.6).timeout
	_check(had - wolf.health > 7.0 and had - wolf.health < 40.0, "and her lightning strikes it here (%.1f)" % (had - wolf.health))
	wolf.queue_free()
	# one that hits her
	await create_timer(1.0).timeout
	var root_m := spawner.spawn(load("res://data/monsters/goblin_brute.tres") as MonsterData, body.knight.global_position + Vector2(24, 0), 1234)
	_check(await _until(func() -> bool: return body.health_share < 0.99, 20.0), "a goblin brute goes for her and hurts her (%.2f)" % body.health_share)
	_check(root_m._player == body.knight, "it minds the nearest hunter")
	var crush := load("res://data/attacks/crushing_slash.tres") as AttackData
	AttackResolver.hit(root_m, crush, load("res://data/items/knight_sword.tres") as ItemData, p, p.global_position)
	_check(root_m.is_weakened(), "the host's Crushing Slash splits its armor, for her blows too")
	await create_timer(1.5).timeout
	root_m.take_hit(9999.0, p.global_position)
	# she blocks a blow
	_check(await _until(func() -> bool: return body.knight._blocking, 20.0), "she raises her shield")
	await create_timer(0.3).timeout
	var share := body.health_share
	body.knight.take_hit(10.0, body.knight.global_position + Player.facing_vector(body.knight.facing) * 20.0)
	_check(await _until(func() -> bool: return body.knight.shield_share() < 0.95), "a blow on her shield is worked out on her PC (%.2f)" % body.knight.shield_share())
	_check(body.health_share > share - 0.05, "and hardly hurts")
	await _shot("block")
	# the host attacks: the guest sees it
	p.set_combat_stance(true, false)
	await create_timer(0.4).timeout
	p.combat_input(&"light", p.global_position + Vector2(40, 0))
	# he raises a chest's X, and she digs it up; a tree of his grows
	var treasure := get_first_node_in_group(&"treasure") as BuriedTreasure
	var chest := p.respawn_point + Vector2(-40, 40)
	treasure.mark(chest)
	Coop.tell(&"mark", [chest])
	_check(await _until(func() -> bool: return treasure.mark_at(chest) < 0, 20.0), "the chest she dug up is gone here")
	(get_first_node_in_group(&"gravestones") as Gravestones)._on_knocked_out()
	var fort := get_first_node_in_group(&"fort") as Fort
	_check(await _until(func() -> bool: return fort.kind_at(Vector2i(77, 64)) == &"wall", 40.0), "the wall she built stands here")
	_check(await _until(func() -> bool: return not bool(fort.pieces[Vector2i(77, 82)]["open"]), 5.0), "the gate she shut is shut here")
	var home := get_first_node_in_group(&"home") as Home
	var crate := Vector3i(155, 125, Furnishing.Layer.THING)
	_check(await _until(func() -> bool: return home.pieces.has(crate) and (home.pieces[crate]["store"] as Inventory).slots[0].count == 3, 8.0), "her chest stands here with her three stones in it")
	_check(await _until(func() -> bool: return float((get_first_node_in_group(&"livestock") as Livestock).herd_of(&"pig", true).beasts[0]["age"]) >= 777.0, 12.0), "and what she did at the pigsty is so here too")
	var torch := home.pieces[Vector3i(152, 103, Furnishing.Layer.HUNG)]["lamp"] as Lamp
	var kitchen := home.pieces[Vector3i(146, 92, Furnishing.Layer.THING)]["lamp"] as Lamp
	_check(await _until(func() -> bool: return kitchen.cooker.jobs.has(&"pot"), 4.0), "her soup cooks in his kitchen")
	_check(await _until(func() -> bool: return torch.fuel.size() == 1, 8.0), "the piece she took out of the torch is gone here")
	_check(await _until(func() -> bool: return _coop().others().size() > 0 and (_coop().others()[0][3] as RemotePlayer).knight.rest.kind == RestPose.Kind.SIT, 8.0), "she is seen sitting on a chair")
	Settlement.at_work = true
	var shop: Settlement.Person = (get_first_node_in_group(&"settlement") as Settlement).folk[&"jocelin"]
	var rel := Relations.of(self)
	_check(await _until(func() -> bool: return rel.books.keys().any(func(k: String) -> bool: return k != Relations.ME and rel.score(&"hob", k) > 5.0), 25.0) and rel.score(&"hob") < 5.0, "the host keeps her friendships apart from his (%s)" % str(rel.books.keys().map(func(k: String) -> String: return "%s %.1f" % [k, rel.score(&"hob", k)])))
	_check(await _until(func() -> bool: return not shop.wares.has(&"sickle"), 25.0), "the sickle she bought is gone from the merchant's stall here (gold %d)" % shop.gold)
	_check(await _until(func() -> bool: return get_nodes_in_group(&"boat").size() == 2, 12.0), "her new boat lies on the river here too")
	_check(await _until(func() -> bool: return _coop().others().size() > 0 and (_coop().others()[0][3] as RemotePlayer).knight.lift == Fort.HEIGHT, 8.0), "she is seen up on the wall")
	_check(await _until(func() -> bool: return _coop().others().size() > 0 and (_coop().others()[0][3] as RemotePlayer).knight.is_riding(), 40.0), "she is seen on her horse")
	_check(await _until(func() -> bool: return _coop().others().size() > 0 and (_coop().others()[0][3] as RemotePlayer).knight.is_riding() and (_coop().others()[0][3] as RemotePlayer).knight.mount.data.id == &"wolf", 40.0), "then on the wolf she called")
	_check((_coop().others()[0][3] as RemotePlayer).knight.mount.formed < 1.0, "  it rises under her here too")
	_check(await _until(func() -> bool: return (_coop().others()[0][3] as RemotePlayer).beasts.size() == 2 and get_nodes_in_group(&"mounts").size() == 4, 6.0), "  and the horse she had is gone")
	_check(await _until(func() -> bool: return _coop().others().size() > 0 and (_coop().others()[0][3] as RemotePlayer).knight.is_flying(), 40.0), "and in the air on her griffin")
	# she rows the boat
	var boat := get_first_node_in_group(&"boat") as Boat
	var moored := boat.global_position
	_check(await _until(func() -> bool: return boat.taken and boat.global_position.distance_to(moored) > 20.0, 40.0), "she takes the boat out")
	_check(not boat.board(p) and p.boat == null, "nobody else can take it")
	_check(await _until(func() -> bool: return not boat.taken, 20.0), "until she lands")
	var landed := boat.global_position
	await create_timer(1.0).timeout
	_check(boat.global_position.distance_to(landed) < 2.0 and landed.distance_to(moored) > 20.0, "and it stays where she left it")
	# Crown & Conquest: she challenges him
	_check(Coop.me.roster.values().all(func(r: Dictionary) -> bool: return r["version"] == GameVersion.NUMBER) and Coop.me.roster.size() == 2, "both see that they have the same version (%s)" % GameVersion.NUMBER)
	var duels := ConquestDuels.of(self)
	var club := ConquestClub.of(self)
	var board := ConquestScreen.of(self)
	_check(await _until(func() -> bool: return duels.asked_by != 0, 30.0), "she asks him for a game")
	_check(HunterTalk.beside(p) != null and HunterTalk.beside(p).peer == duels.asked_by, "she stands beside him")
	var talk := HunterTalk.of(self)
	_check(talk.interact(p) and talk.choices()[0]["id"] == "accept", "he turns to her: yes or no")
	talk._letters = 999.0
	await create_timer(0.6).timeout
	await _shot("answer")
	talk.choose("accept")
	_check(await _until(func() -> bool: return board.visible and board.kind == ConquestScreen.Kind.DUEL, 5.0), "the board is there")
	await _at_the_table(1)
	if ConquestBook.rules().all_figurines: # one that is only lent to her for testing: the host lets it play
		p.figurines.set_army(ConquestArmy.from_data([["hollow_king", 3, 1], ["shield_bearer", 3, 0], ["shield_bearer", 4, 0]]))
	board.ready_up()
	_check(await _until(func() -> bool: return board.step == ConquestScreen.Step.FIGHT, 20.0), "both are ready (step %d, %s)" % [board.step, board._note])
	board.skip()
	print("  digest %d" % board.game.result.digest)
	_check(await _until(func() -> bool: return int(club.records.book("me")["n"]) == 1, 10.0), "the match stands in the book")
	board.close()
	_check(await _until(func() -> bool: return get_nodes_in_group(&"duel_stage").is_empty(), 20.0) and not p.combat_stance, "the table is gone when both have left")
	var town := club.town
	var g := ConquestTableGame.new()
	g.tables = club.tables
	g.key = club.tables.all_tables()[0]
	g.who = [&"godric", &"tam"]
	club.tables.games.append(g)
	g.think()
	_check(g.set_up(), "two of the townsfolk play")
	club.tables.tell(g)
	print("  table %s" % [g.dice])
	_check(await _until(func() -> bool: return int(club.records.book("bart")["n"]) == 1, 40.0), "she plays with Bart, and it is written down here")
	_check(await _until(func() -> bool: return club.stock.any(func(x: Dictionary) -> bool: return int(x["n"]) == 1 and x["id"] == &"militia"), 30.0), "what she bought is gone from the carver's shelf")
	_check(int(town.folk[&"ansel"].gold) > 0, "and he has her coin")
	g.leave()
	_check(await _until(func() -> bool: return _coop().others().is_empty(), 60.0), "she leaves")
	_check(_coop()._guests.size() == 1, "her knight is kept with his world")
	var kept: Dictionary = _coop()._guests.values()[0]
	kept["player"]["position"] = Vector2(150 * 16 + 8, 100 * 16) # (a wall has been built where she stood)
	kept["player"]["on_boards"] = true
	_check(kept["name"] == "ANNA" and not (kept["player"] as Dictionary).is_empty(), "under her name")
	_check(not paused, "and his game goes on")
	# she comes back
	var since := Time.get_ticks_msec()
	_check(await _until(func() -> bool: return _coop().others().size() == 1 and bool(_coop().roster.values()[-1]["here"]), 100.0),
		"she comes back (after %d s; %s %s)" % [(Time.get_ticks_msec() - since) / 1000, _coop().roster, _coop().others()])
	await create_timer(2.0).timeout
	_coop().leave()
	await create_timer(0.3).timeout
	_check(not Coop.active() and p.is_inside_tree(), "he closes his world")


## Her own keys move her on her PC, on free ground, near the fire.
func _walks(when: String) -> void:
	var p := _player()
	await create_timer(0.3).timeout
	var from := p.global_position
	var far := 0.0
	for way: StringName in [&"move_right", &"move_down", &"move_left", &"move_up"]:
		var start := p.global_position
		Input.action_press(way)
		await create_timer(0.35).timeout
		Input.action_release(way)
		far += p.global_position.distance_to(start)
	_check(far > 60.0 and not p.on_boards and from.distance_to(p.respawn_point) < 160.0, "%s and can walk (%d px, from %s)" % [when, far, from])


## The host hears her in the chat, and says something back.
func _answers() -> void:
	_check(await _until(func() -> bool: return ChatBox._log.any(func(l: Dictionary) -> bool: return l["text"] == "Hello there" and l["emote"] == "hello" and l["name"] == "Anna"), 40.0), "he reads what she says")
	_check((_coop().others()[0][3] as RemotePlayer).knight.get_node_or_null(^"SpeechBubble") != null, "over her head")
	_check(ChatBox.of(self).say("Welcome", "mug"), "and answers")
	var pings := Pings.of(self)
	_check(await _until(func() -> bool: return pings.marks.any(func(m: Dictionary) -> bool: return m["name"] == "Anna" and m["node"] == _player()), 20.0), "she marks him")
	_check(ChatBox._log.any(func(l: Dictionary) -> bool: return l["text"] == "I am coming to you." and l["emote"] == "p_onway"), "she is coming to him")


## The table stands in the world, the two face each other over it, ready to fight (`side`: this PC's).
func _at_the_table(side: int) -> void:
	var stage := ConquestDuels.of(self).stage_of(root.multiplayer.get_unique_id())
	_check(stage != null and stage.mine() == side, "a table appears between them")
	await create_timer(2.2).timeout
	var both := await _until(func() -> bool: return range(2).all(func(i: int) -> bool:
		var k := stage.knight_of(i)
		return k.global_position.distance_to(stage.place_of(i)) < 4.0 and k.facing == [&"east", &"west"][i] and k.combat_stance), 6.0)
	_check(both, "they face each other on guard (%s)" % [range(2).map(func(i: int) -> Array: return [stage.knight_of(i).global_position - stage.place_of(i), stage.knight_of(i).facing, stage.knight_of(i).combat_stance])])
	await create_timer(4.0).timeout
	_check(stage.log.is_empty() and stage._due.is_empty(), "and neither says a word by himself")


func _guest() -> void:
	await create_timer(1.0).timeout
	_check(_coop().join("127.0.0.1:%d" % PORT), "asks to join")
	_check(await _until(func() -> bool: return _coop().mode == Coop.Mode.GUEST, 40.0), "is let in (%s)" % _coop().status)
	var p := _player()
	p.face_mouse_on_guard = false
	var clock := root.get_node("GameClock")
	_check(clock.day == 4, "it is the host's day (%d)" % clock.day)
	var farm := get_first_node_in_group(&"farm_land") as FarmLand
	_check(farm.plots.size() == 1, "his fields are here (%d plots)" % farm.plots.size())
	_check(await _until(func() -> bool: return _coop().others().size() == 1 and (_coop().others()[0][3] as RemotePlayer).knight.visible), "she sees the host")
	_check(p.equipment.get_item(ItemData.Slot.PRIMARY) != null, "she still has her sword")
	var own := 0
	for m in get_nodes_in_group(&"monster"):
		own += 0 if (m as Monster).puppet else 1
	_check(own == 0, "no monsters of her own")
	_check(await _until(func() -> bool: return clock.phase() == &"dusk"), "the clock follows the host's")
	_check(await _until(func() -> bool: return farm.plots.size() == 2), "the plot he tills appears")
	await _walks("she comes in")
	(current_scene.get_node("HUD/SettingsMenu") as SettingsMenu).open_at(CoopPage)
	_check(p.is_deaf() and not paused, "with the menu open she stands still, the world doesn't")
	current_scene.get_node("HUD/SettingsMenu").visible = false # (gone without a word)
	p.talking = true
	await create_timer(0.8).timeout
	ChatBox.of(self).say("Hello there", "hello")
	_check(await _until(func() -> bool: return ChatBox._log[-1]["text"] == "Welcome", 20.0), "the host answers in the chat")
	_check(_coop().body(1).knight.get_node_or_null(^"SpeechBubble") != null and ChatBox._log[-1]["emote"] == "mug", "over his head, with a mug")
	var his_body := _coop().body(1)
	_check(Pings.of(self).send(&"onway", his_body.knight.global_position, {"what": &"hunter", "key": 1, "name": "Bram", "node": his_body.knight}), "she pings the host")
	_check(not p.is_deaf(), "once it is gone she hears her keys again")
	var was_at := p.global_position
	p.global_position = Vector2(108, 131.2) * 16.0
	await create_timer(1.5).timeout
	var ear := TownField.now.theft.ripe_at(p.global_position + Vector2(0, -2))
	_check(not ear.is_empty(), "ripe wheat before her")
	if not ear.is_empty():
		var had_wheat := p.inventory.count_of(Settlement.item(&"wheat"))
		Coop.ask(&"steal", [ear["bed"]["nr"], ear["row"], ear["k"]])
		_check(await _until(func() -> bool: return p.inventory.count_of(Settlement.item(&"wheat")) == had_wheat + 1 and (ear["bed"]["holes"] as Dictionary).size() > 0), "she takes a handful of the farmer's wheat, and the gap is there for both")
	p.global_position = was_at
	var fire := get_first_node_in_group(&"campfire") as Campfire
	var kiln := get_first_node_in_group(&"charcoal_kiln") as CharcoalKiln
	await create_timer(0.5).timeout
	fire.add_fuel(load("res://data/items/logs.tres") as ItemData, 1)
	kiln.load_logs(4)
	await create_timer(1.0).timeout
	_check(fire.fuel.size() == 4 and kiln.logs + kiln.charcoal * 2 == 4, "fire and kiln keep what she put in (%d, %d)" % [fire.fuel.size(), kiln.logs])
	# tall grass
	var grass := get_first_node_in_group(&"tall_grass") as TallGrass
	var meadow := grass.meadow_spot(2, p.global_position)
	grass.cut_arc(meadow, Vector2.RIGHT, 40.0, 360.0)
	# something breakable: found in the first chunk that has it
	var harvest := get_first_node_in_group(&"harvesting") as Harvesting
	var thing: Harvestable = null
	for c in p.get_parent().get_children():
		if thing == null and c.is_in_group(&"map_chunk"):
			for t in c.get_children():
				if t is Harvestable and (t as Harvestable).tool == &"any" and (t as Harvestable).has_node("HitArea"):
					thing = t
					break
	var home := p.global_position
	p.global_position = thing.global_position + Vector2(0, 14)
	p.facing = &"north"
	await physics_frame
	await physics_frame
	for i in 6:
		if is_instance_valid(thing) and not thing.is_breaking():
			harvest.hit_at(thing.global_position, &"weapon")
			await create_timer(0.15).timeout
	_check(harvest._broken.size() > 0, "she breaks a bush")
	p.global_position = home
	p.snap_camera()
	await create_timer(0.5).timeout
	# the slime the host puts beside her
	p.stamina = 100.0
	p.set_combat_stance(true, false)
	var near := func() -> Monster:
		for m in get_nodes_in_group(&"monster"):
			if (m as Monster).global_position.distance_to(p.global_position) < 60.0:
				return m
		return null
	_check(await _until(func() -> bool: return near.call() != null, 20.0), "a slime comes")
	var slime := near.call() as Monster
	_check(slime != null and slime.puppet and slime.data.id == &"slime", "it is the host's slime")
	var full := slime.health
	var died := [false]
	slime.died.connect(func(_m: Monster) -> void: died[0] = true)
	var hurt := false
	for i in 12:
		if not died[0] and is_instance_valid(slime):
			p.stamina = 100.0
			p.combat_input(&"light", slime.global_position + Vector2(0, -6))
			await create_timer(0.75).timeout
			hurt = hurt or not is_instance_valid(slime) or slime.health < full
	_check(hurt and died[0], "her sword kills it")
	_check((get_first_node_in_group(&"bestiary") as Bestiary).slain(&"slime") == 1, "it counts in her book")
	# the Storm Slam
	_check(await _until(func() -> bool: return get_nodes_in_group(&"monster").any(func(m: Monster) -> bool: return m.data.id == &"wolf" and m.global_position.distance_to(p.global_position) < 60.0), 20.0), "a wolf stands by her")
	var plain := p.equipment.get_item(ItemData.Slot.PRIMARY)
	p.equipment.equip(load("res://data/items/storm_sword.tres") as ItemData)
	await create_timer(1.5).timeout # (the host hears of the sword)
	p.set_combat_stance(true, false)
	_check(p.use_skill(1, p.global_position + Vector2(40, 0)), "key 2: her Storm Slam")
	_check(await _until(func() -> bool: return get_nodes_in_group(&"storm_slam").any(func(f: StormSlam) -> bool: return f.strikes == 3 and f.hits == 3), 8.0), "her field strikes three times")
	p.equipment.equip(plain)
	await create_timer(1.0).timeout
	# the rootling
	p.set_combat_stance(false, false)
	var before := p.health
	_check(await _until(func() -> bool: return get_nodes_in_group(&"monster").any(func(m: Monster) -> bool: return m is Goblin and m.puppet and (m as Goblin).number == 1234), 25.0), "a goblin brute comes, the same one the host sees")
	_check(await _until(func() -> bool: return get_nodes_in_group(&"monster").any(func(m: Monster) -> bool: return m is Goblin and m.puppet and (m as Goblin)._move != null), 25.0), "she sees him swing")
	_check(await _until(func() -> bool: return p.health < before, 25.0), "he hurts her (%.0f)" % p.health)
	_check(await _until(func() -> bool: return get_nodes_in_group(&"monster").any(func(m: Monster) -> bool: return m.puppet and m.is_weakened()), 6.0), "she sees that its armor is split")
	await create_timer(1.2).timeout
	p.set_combat_stance(true, false)
	Input.action_press(&"block")
	await create_timer(0.2).timeout
	var whole := p.shield
	_check(await _until(func() -> bool: return p.shield < whole, 15.0), "she blocks one")
	Input.action_release(&"block")
	var host_body := _coop().others()[0][3] as RemotePlayer
	_check(await _until(func() -> bool: return host_body.knight._attack != null or String(host_body.knight.sprite.animation).begins_with("sword_"), 15.0),
		"she sees the host swing his sword")
	await _shot("host_swing")
	# menus don't stop the world
	var menu := current_scene.get_node("HUD/SettingsMenu") as SettingsMenu
	menu.open()
	_check(not paused and Coop.busy, "the menu doesn't stop the world")
	menu.show_page(7)
	await create_timer(0.4).timeout
	await _shot("menu")
	menu.close()
	_check(not Coop.busy, "and lets her go when closed")
	_check((get_first_node_in_group(&"save_game") as SaveGame).blocked() != "", "only the host saves")
	var treasure := get_first_node_in_group(&"treasure") as BuriedTreasure
	var chest := p.respawn_point + Vector2(-40, 40)
	_check(await _until(func() -> bool: return treasure.mark_at(chest) >= 0, 20.0), "the X of the host's chest shows")
	_check(treasure.treasure.weights.size() == treasure.treasure.items.size() and treasure.treasure.items.size() > 5, "the loot table came through the export")
	for i in 3:
		treasure.dig(chest)
	_check(await _until(func() -> bool: return get_nodes_in_group(&"pickup").size() > 2), "she digs it up and it is hers")
	var graves := get_first_node_in_group(&"gravestones") as Gravestones
	_check(await _until(func() -> bool: return graves.graves.any(func(g: Dictionary) -> bool: return g["name"] == "BRAM")), "the host's gravestone stands here too")
	# the fort: she builds outside the walls, opens a gate, climbs
	var fort := get_first_node_in_group(&"fort") as Fort
	_check(fort.pieces.size() == 198, "the camp's walls stand in her world too (%d)" % fort.pieces.size())
	var spot := Vector2i(77, 64)
	fort.clear_ground(Fort.cell_rect(spot))
	p.global_position = Fort.cell_center(spot) + Vector2(50, 0)
	await create_timer(0.3).timeout
	_check(fort.build(&"wall", spot), "she builds a wall (%s)" % fort.why_not(&"wall", spot))
	_check(fort.toggle_gate(Vector2i(76, 82)), "and shuts the south gate")
	var house := get_first_node_in_group(&"home") as Home
	_check(house.is_indoor(Vector2i(154, 101)), "the house stands in her world too")
	_check((get_first_node_in_group(&"campfire") as Campfire).pot, "and the pot hangs over his bonfire")
	var kitchen := house.pieces[Vector3i(146, 92, Furnishing.Layer.THING)]["lamp"] as Lamp
	p.inventory.remove(38, 999)
	p.inventory.add(load("res://data/items/carrot.tres") as ItemData, 3)
	for r in kitchen.cooker.dishes(&"pot"):
		if r.id == &"food_carrot_soup":
			_check(kitchen.cooker.start(&"pot", r, p.inventory), "she puts a soup on in his kitchen")
	p.inventory.add(load(Home.ITEM % &"chest") as ItemData, 1)
	_check(house.build(&"chest", Vector2i(155, 125)), "she sets a crate down (%s)" % house.why_not(house.kind(&"chest"), Vector2i(155, 125)))
	var crate := Vector3i(155, 125, Furnishing.Layer.THING)
	house.open_store(crate)
	p.inventory.add(load("res://data/items/stones.tres") as ItemData, 3)
	for i in p.inventory.slots.size():
		if p.inventory.slots[i].item and p.inventory.slots[i].item.id == &"stones":
			house._panel.move(p.inventory, i, house._panel.store, 3)
			break
	house._panel.close()
	var pigs := (get_first_node_in_group(&"livestock") as Livestock).herd_of(&"pig", true)
	_check(pigs != null and pigs.beasts.size() >= 3, "the town's pigs are hers to see")
	pigs.beasts[0]["age"] = 777.0 # (a mark he can know her word by)
	(get_first_node_in_group(&"livestock") as Livestock).touched(pigs)
	var torch := house.pieces[Vector3i(152, 103, Furnishing.Layer.HUNG)]["lamp"] as Lamp
	_check(torch.fuel.size() == 2 and torch.take_fuel(1) != null, "she takes a piece of charcoal out of the wall torch")
	p.global_position = Vector2(153 * 16 + 8, 96 * 16 + 8)
	_check(p.rest.take(Vector3i(153, 97, Furnishing.Layer.THING)), "she sits down")
	var cutter := get_first_node_in_group(&"woodcutter") as Woodcutter
	var stood := cutter.knight.position
	_check(await _until(func() -> bool: return cutter.knight.position.distance_to(stood) > 20.0, 20.0), "she sees the woodcutter walk to his work")
	var town := get_first_node_in_group(&"settlement") as Settlement
	var shop: Settlement.Person = town.folk[&"jocelin"]
	p.inventory.remove(37, 999)
	p.inventory.add(Settlement.item(&"coin"), 200)
	var purse := shop.gold
	_check(town.men().size() == 19 and town.sell_to(p, shop, &"sickle", 1) == 1 and shop.gold == purse + Settlement.price(&"sickle"), "she buys a sickle from the merchant")
	var rel := town.relations
	rel.gift(&"hob", &"iron_ore")
	rel.happen(&"hob", &"protect")
	_check(await _until(func() -> bool: return rel.score(&"hob") > 5.0, 12.0), "what she did for the miner stands in her own book")
	p.rest.get_up()
	p.inventory.remove(0, 999)
	p.inventory.put(0, load(Boats.ITEM), 1)
	p.inventory.select(0)
	p.set_combat_stance(false, false)
	p.global_position = Vector2(80, 104) * 16
	_check((get_first_node_in_group(&"boats") as Boats).click_at(Vector2(84, 104) * 16) and get_nodes_in_group(&"boat").size() == 2, "she launches a boat of her own")
	p.global_position = Vector2(68 * 32 + 16, 25 * 32 + 18)
	p.enter_boards(Fort.HEIGHT)
	await create_timer(2.0).timeout
	p.leave_boards()
	# her horse
	p.set_combat_stance(false, false)
	var horse := get_first_node_in_group(&"mount") as Mount
	_check(horse.home == Stable.place(1), "her horse has a place of its own")
	p.global_position = horse.global_position
	_check(horse.take_up(p), "she mounts")
	await create_timer(2.0).timeout
	horse.set_down()
	_check(get_nodes_in_group(&"mounts").size() == 4, "both horses and both griffins are in the world")
	_check(MountCall.go(p, &"wolf"), "she calls the wolf")
	await create_timer(3.0).timeout
	_check(p.is_riding() and p.mount.data.id == &"wolf", "it comes")
	MountCall.go(p)
	await create_timer(1.0).timeout
	var griffin := get_first_node_in_group(&"mount_griffin") as Mount
	p.global_position = griffin.global_position
	_check(griffin.take_up(p) and griffin.leap(), "she flies off on hers")
	await create_timer(3.0).timeout
	griffin._ground(p)
	griffin.set_down()
	# the boat
	var boat := get_first_node_in_group(&"boat") as Boat
	p.global_position = boat.global_position
	_check(boat.board(p), "she boards the boat")
	for way: StringName in [&"move_right", &"move_down", &"move_up", &"move_left"]:
		var start := boat.global_position
		Input.action_press(way)
		await create_timer(1.6).timeout
		Input.action_release(way)
		if boat.global_position.distance_to(start) > 25.0:
			break
	boat.rider = null # ashore
	p.boat = null
	p.global_position = p.respawn_point
	await create_timer(1.5).timeout
	# Crown & Conquest: with the host, with Bart, and at the carver's
	var duels := ConquestDuels.of(self)
	var club := ConquestClub.of(self)
	var board := ConquestScreen.of(self)
	var his := _coop().body(1)
	p.global_position = his.knight.global_position + Vector2(16, 6)
	await create_timer(0.8).timeout
	_check(HunterTalk.beside(p) == his, "she stands beside the host")
	await _shot("key")
	p.facing = Player.facing_from(his.knight.global_position - p.global_position)
	_check(p.interact_ahead(), "F: a word with him")
	var talk := HunterTalk.of(self)
	talk._letters = 999.0
	_check(talk.visible and p.talking and talk.choices().any(func(c: Dictionary) -> bool: return c["id"] == "play"), "she may ask him for a game, right there")
	await create_timer(0.6).timeout
	await _shot("talk")
	talk.choose("play")
	_check(duels.asking == 1, "she asks")
	_check(await _until(func() -> bool: return board.visible and board.kind == ConquestScreen.Kind.DUEL, 20.0) and not talk.visible, "the host says yes")
	await _at_the_table(0)
	duels._send("ready", [[["goblin_grunt", 3, 0], ["goblin_grunt", 4, 0], ["goblin_grunt", 5, 0], ["goblin_grunt", 2, 0]], 1]) # (three she may have for testing, not four)
	await create_timer(1.0).timeout
	_check(board.step == ConquestScreen.Step.SETUP and board._note != "", "an army that isn't hers is sent back: %s" % board._note)
	if ConquestBook.rules().all_figurines: # one that is only lent to her for testing: the host lets it play
		p.figurines.set_army(ConquestArmy.from_data([["hollow_king", 3, 1], ["shield_bearer", 3, 0], ["shield_bearer", 4, 0]]))
	board.ready_up()
	_check(await _until(func() -> bool: return board.step == ConquestScreen.Step.FIGHT, 20.0), "both are ready (step %d, %s)" % [board.step, board._note])
	await create_timer(2.5).timeout # (he skips to the end and leaves; she looks on)
	_check(board.visible and board.step in [ConquestScreen.Step.FIGHT, ConquestScreen.Step.DONE], "he has gone, and she still sees the fight to its end")
	board.skip()
	print("  digest %d" % board.game.result.digest)
	_check(await _until(func() -> bool: return club.records.of.values().filter(func(b: Dictionary) -> bool: return int(b["n"]) == 1).size() >= 2, 10.0), "her book has the match, too")
	board.close()
	_check(await _until(func() -> bool: return not club.tables.games.is_empty(), 20.0) and club.tables.games[0].copy and club.tables.games[0].game != null, "she sees the townsfolk play")
	print("  table %s" % [club.tables.games[0].dice])
	var bart := town.man(&"bart")
	p.global_position = bart.knight.global_position + Vector2(12, 12)
	await create_timer(0.5).timeout
	board.play_with(bart)
	board.ready_up()
	_check(await _until(func() -> bool: return board.step == ConquestScreen.Step.FIGHT, 20.0), "the host has set up Bart's army for her")
	board.skip()
	await create_timer(1.0).timeout
	board.close()
	p.inventory.take(Settlement.item(&"coin"), 9999)
	p.inventory.add(Settlement.item(&"coin"), 100)
	var militia := p.figurines.count(&"militia")
	club.deal(&"buy", &"ansel", {}, {&"militia": 1}, 0, p)
	_check(await _until(func() -> bool: return p.figurines.count(&"militia") == militia + 1, 10.0) and p.inventory.count_of(Settlement.item(&"coin")) < 100, "she buys a figurine from the carver")
	await create_timer(1.5).timeout
	p.global_position = p.respawn_point
	p.inventory.add(load("res://data/items/stones.tres") as ItemData, 37)
	var stones := p.inventory.count_of(load("res://data/items/stones.tres") as ItemData)
	await _coop().leave()
	_check(not Coop.active(), "she leaves")
	await create_timer(4.0).timeout
	p = _player()
	await _until(func() -> bool: return get_nodes_in_group(&"monster").size() > 40, 25.0)
	_check(p != null and p.equipment.get_item(ItemData.Slot.PRIMARY) != null and get_nodes_in_group(&"monster").size() > 40,
		"and plays on alone in a copy of the world, with monsters of its own (%d)" % get_nodes_in_group(&"monster").size())
	_check((get_first_node_in_group(&"farm_land") as FarmLand).plots.size() == 2 and not paused, "with the same fields")
	# back again, her bag as she left it; then the host closes his world
	p.inventory.load_state({})
	_check(_coop().join("127.0.0.1:%d" % PORT), "asks to come back")
	_check(await _until(func() -> bool: return _coop().mode == Coop.Mode.GUEST, 100.0), "is let in again")
	await _walks("she is back")
	_check(_player().inventory.count_of(load("res://data/items/stones.tres") as ItemData) == stones and stones >= 37, "with the bag she left with, not the emptied one (%d stones)" % stones)
	_check(await _until(func() -> bool: return _coop().mode == Coop.Mode.OFF, 90.0), "the host closes his world")
	await create_timer(3.0).timeout
	_check(_player() != null and not paused and _player().is_physics_processing(), "and she plays on (%s)" % _coop().status)
