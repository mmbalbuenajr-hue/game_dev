extends SceneTree
## Crown & Conquest between three hunters (docs/conquest.md "More than two"): python3 tests/run_duel_many_test.py starts this script
## three times, as the host, Anna and Cole. Four each for himself with a townsman, then two against two; whoever leaves in the middle.

const PORT := 24779
var role: String = "host"
var failures: int = 0
var shots: bool = false


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a in ["host", "anna", "cole"]:
			role = a
		elif a == "shots":
			shots = true
	SaveGame.file_name = "user://many_test_%d.dat"
	var main := (load("res://game/main/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	current_scene = main
	_run()


func _check(ok: bool, what: String) -> void:
	print("%s  %s %s" % [role, "ok  " if ok else "FAIL", what])
	if not ok:
		failures += 1


func _until(what: Callable, seconds: float = 25.0) -> bool:
	var till := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < till:
		if what.call():
			return true
		await create_timer(0.05).timeout
	return false


func _key(code: Key, letter: String = "") -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.unicode = letter.unicode_at(0) if letter != "" and down else 0
		e.pressed = down
		Input.parse_input_event(e)
		await process_frame
		await process_frame


func _shot(file: String) -> void:
	if shots:
		await process_frame
		await process_frame
		root.get_texture().get_image().save_png("/tmp/many_%s_%s.png" % [role, file])


func _run() -> void:
	for i in 30:
		await physics_frame
	Coop.me.set_player_name({"host": "Bram", "anna": "Anna", "cole": "Cole"}[role])
	if role == "host":
		Coop.me.host(PORT)
	else:
		Coop.me.join("127.0.0.1:%d" % PORT)
	_check(await _until(func() -> bool: return Coop.me.roster.size() == 3 and Coop.me.roster.values().all(func(r: Dictionary) -> bool: return r["here"]) and Coop.me.others().size() == 2, 90.0), "three hunters in one world")
	await create_timer(2.0).timeout
	var board := ConquestScreen.of(self)
	var duels := ConquestDuels.of(self)
	var me := root.multiplayer.get_unique_id()
	# four, each alone: three hunters and Bart
	if role == "host":
		var lobby := DuelLobby.of(self)
		lobby.open_with(_peer("Anna"))
		_check(lobby.visible and lobby.seats.size() == 4 and not null in lobby.seats, "two against two: all seats are taken at once %s" % [lobby.seats])
		await create_timer(0.3).timeout
		await _shot("lobby_teams")
		lobby.choose_mode(ConquestBook.Mode.DUEL)
		_check(lobby.seats.size() == 2 and lobby.why_not("bart") != "", "one against one: hunters only")
		lobby.choose_mode(ConquestBook.Mode.FOUR)
		_check(ConquestDuels.hunters_in(lobby.seats).size() == 3, "four: all three hunters, and one of the townsfolk")
		lobby.chosen = 3
		lobby.sit("bart")
		_check(lobby.seats[3] == "bart", "he chooses Bart")
		lobby._mouse = lobby._faces()[5][1].get_center()
		await create_timer(0.3).timeout
		await _shot("lobby_four")
		lobby.ask()
		_check(duels.asking != 0 and not lobby.visible, "he asks them")
		await create_timer(0.4).timeout
		await _shot("asking")
	else:
		_check(await _until(func() -> bool: return duels.asked_by == 1), "%s is asked" % role)
		_check(DuelLobby.in_words(duels, duels.plan).contains("Bart"), "for a game of %s" % DuelLobby.in_words(duels, duels.plan))
		await create_timer(1.0 if role == "anna" else 1.8).timeout
		duels.reply(true)
	_check(await _until(func() -> bool: return board.visible and board.step == ConquestScreen.Step.SETUP), "the board is there")
	_check(board._is_big() and board.game.names.size() == 4 and board.game.names[board.side] == "You", "for four %s" % [board.game.names])
	var stage := duels.stage_of(me)
	_check(stage != null and stage.peers.size() == 4, "a table for four")
	await create_timer(1.5).timeout
	board.press("auto")
	_check(ConquestDeployment.problems(board.box().army(), board.game.rules).is_empty() and board.box().army() == board.box().band, "his small army stands (%d figurines, %d points)" % [board.box().band.units.size(), board.box().band.cost()])
	_check(board.box().armies[0]["army"].units.size() == 12, "his large one is untouched")
	if role == "anna": # she writes in the match (real keys)
		await _key(KEY_ENTER)
		_check(board.is_writing() and board.step == ConquestScreen.Step.SETUP and not board.game.is_ready(board.side), "Enter opens the line, it doesn't say Ready")
		for c in "Go fast":
			await _key(KEY_SPACE if c == " " else OS.find_keycode_from_string(c.to_upper()), c)
		_check(board._line.text == "Go fast" and board.step == ConquestScreen.Step.SETUP and board.visible and not board.asking, "the keys are letters: %s" % board._line.text)
		await _shot("writes")
		await _key(KEY_ENTER)
		_check(not board.is_writing() and board._all_words().any(func(l: Dictionary) -> bool: return l["name"] == "You" and l["text"] == "Go fast"), "Enter says it")
		await _key(KEY_ENTER)
		await _key(KEY_ESCAPE)
		_check(not board.is_writing() and not board.asking and board.visible, "Esc only closes the line")
	else:
		_check(await _until(func() -> bool: return board._all_words().any(func(l: Dictionary) -> bool: return l["name"] == "Anna" and l["text"] == "Go fast")), "what she writes stands on the parchment")
		await create_timer(0.5).timeout
		if role == "host":
			ChatBox.of(self).say("You will lose this one, my friends. I have a very good plan.", "laugh")
	await create_timer(1.6).timeout
	await _shot("setup")
	var bart := ConquestClub.of(self).town.man(&"bart")
	_check(bart.knight.global_position.distance_to(stage.place_of(3)) < 4.0, "Bart stands at the table")
	board.ready_up()
	_check(await _until(func() -> bool: return board.step == ConquestScreen.Step.REVEAL), "all are ready")
	await create_timer(1.6).timeout
	await _shot("reveal")
	_check(await _until(func() -> bool: return board.step == ConquestScreen.Step.FIGHT), "they fight")
	await create_timer(4.0).timeout
	await _shot("fight")
	if role == "cole": # he leaves in the middle: his army fights on
		board.close()
		await create_timer(1.0).timeout
		_check(duels.stage_of(1) != null, "the others are still at it")
		var running := duels.match_of(1)
		board.watch_duel(running)
		_check(board.visible and board.kind == ConquestScreen.Kind.WATCH and board._is_big(), "he may look on")
		await create_timer(2.0).timeout
		await _shot("watch")
	else:
		if role == "anna": # she looks at the table in the world
			board.visible = true
		await create_timer(4.0).timeout
		await _shot("fight2")
	board.skip()
	print("    %s digest %d places %s" % [role, board.game.result.digest, board.game.result.places])
	await create_timer(1.2).timeout
	await _shot("result")
	if role == "host":
		_check(await _until(func() -> bool: return int(ConquestClub.of(self).records.book("me")["n"]) == 3), "written down: he against each of the three (%s)" % [ConquestClub.of(self).records.of.keys().map(func(k: String) -> Array: return [k, ConquestClub.of(self).records.book(k)["n"]])])
		await create_timer(1.0).timeout
	board.close()
	await create_timer(2.0).timeout
	_check(await _until(func() -> bool: return get_nodes_in_group(&"duel_stage").is_empty()), "the table is gone")
	if role == "host":
		_check(bart.at_board == null and bart.knight.global_position.distance_to(stage.position if is_instance_valid(stage) else Vector2.ZERO) > 5.0, "Bart goes back to his day")
	await create_timer(1.5).timeout
	# two against two: Bram and Edith against Anna and Rowan; Cole looks on in the world
	if role == "host":
		var ask := ["edith", "rowan"].map(func(id: String) -> String: return id if duels.why_not(StringName(id)) == "" else "")
		var free := DuelLobby.of(self).folk().filter(func(m: Townsman) -> bool: return duels.why_not(m.data.id) == "").map(func(m: Townsman) -> String: return String(m.data.id))
		for i in 2:
			if ask[i] == "":
				ask[i] = free.filter(func(id: String) -> bool: return not id in ask)[0]
		duels.invite(ConquestBook.Mode.TEAMS, [me, ask[0], _peer("Anna"), ask[1]])
	elif role == "anna":
		_check(await _until(func() -> bool: return duels.asked_by == 1), "she is asked for two against two")
		duels.reply(true)
	if role == "cole":
		_check(await _until(func() -> bool: return not duels.stages.is_empty()), "he sees their table")
		var s := duels.stages[0]
		var p := get_first_node_in_group(&"player") as Player
		p.global_position = s.position + Vector2(8, 62)
		p.reset_physics_interpolation()
		p.snap_camera()
		_check(await _until(func() -> bool: return s.run.game != null and s.run.state == ConquestTableGame.State.FIGHT, 40.0), "the little figures fight")
		await create_timer(5.0).timeout
		await _shot("world")
		_check(not s.log.is_empty() and s.log.all(func(l: Dictionary) -> bool: return not s.peers[l["side"]] is int), "only the townsfolk talk: %s" % [s.log.map(func(l: Dictionary) -> String: return "%s: %s" % [s.names[l["side"]], l["text"]])])
		_check(HunterTalk.of(self)._duels().stage_of(1).how_it_stands(1) != "", "he may ask who is winning")
		await create_timer(3.0).timeout
	else:
		_check(await _until(func() -> bool: return board.visible and board.step == ConquestScreen.Step.SETUP), "the board is there again")
		board.press("auto")
		await create_timer(0.5).timeout
		await _shot("setup_teams")
		board.ready_up()
		_check(await _until(func() -> bool: return board.step == ConquestScreen.Step.FIGHT), "they fight side by side")
		await create_timer(7.0).timeout
		await _shot("fight_teams")
		board.skip()
		print("    %s digest %d winner %d" % [role, board.game.result.digest, board.game.result.winner])
		await create_timer(1.2).timeout
		await _shot("result_teams")
		board.again()
		_check(await _until(func() -> bool: return board.step == ConquestScreen.Step.SETUP, 10.0), "once more")
		if role == "anna":
			await create_timer(0.5).timeout
			board.close()
		else:
			_check(await _until(func() -> bool: return not board.visible, 15.0), "she leaves while they set up: the game is off")
	await create_timer(4.0).timeout
	print("MANY TEST %s: %s" % [role.to_upper(), "PASS" if failures == 0 else "FAIL (%d)" % failures])
	quit(0 if failures == 0 else 1)


func _peer(called: String) -> int:
	for peer: int in Coop.me.roster:
		if String(Coop.me.roster[peer]["name"]).to_lower() == called.to_lower():
			return peer
	return 0
