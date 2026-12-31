extends SceneTree
## The townsfolk's voices, Barnaby who sleeps, and the rain that soaks everybody (docs/town.md, docs/rivers.md).
##   godot --headless --fixed-fps 60 --path . --script res://tests/folk_test.gd        must print FOLK TEST: PASS

var bad: int = 0
var p: Player
var town: Settlement


func _initialize() -> void:
	change_scene_to_file("res://game/main/main.tscn")
	_run.call_deferred()


func check(good: bool, what: String) -> void:
	print("  %s %s" % ["ok    " if good else "FAIL  ", what])
	bad += 0 if good else 1


func _go(at: Vector2) -> void:
	p.global_position = at
	p.velocity = Vector2.ZERO
	p.reset_physics_interpolation()
	p.snap_camera()


func _pace() -> float:
	Input.action_press("move_right")
	await create_timer(0.8).timeout
	var v := p.velocity.length()
	Input.action_release("move_right")
	await create_timer(0.2).timeout
	return v


func _run() -> void:
	await create_timer(4.0).timeout
	p = get_first_node_in_group(&"player") as Player
	p.face_mouse_on_guard = false
	town = get_first_node_in_group(&"settlement") as Settlement
	var weather := get_first_node_in_group(&"weather") as Weather
	var clk := root.get_node("GameClock")
	GoblinHordes.of(self).process_mode = Node.PROCESS_MODE_DISABLED
	weather.set_weather(&"clear", true, 40)
	# --- voices
	check(AudioServer.get_bus_index(&"Voices") > 0 and &"Voices" in GameSettings.VOLUME_BUSES, "voices have a volume of their own")
	check(Gibberish.syllables("hunter") == PackedStringArray(["ho", "me"]) and Gibberish.syllables("bake") == PackedStringArray(["ba"]) and Gibberish.syllables("Zz") == PackedStringArray(["se"]), "words come apart into syllables %s" % [Gibberish.syllables("hunter")])
	var seen := {}
	var whole := true
	for m in town.men():
		var v := Gibberish.voice_of(m.data.id)
		var bank := Gibberish._bank_of(m.data.id)
		seen["%s %s %s" % [v.get("f0"), v.get("speed"), v.get("way")]] = true
		var said := Gibberish.beats_of("Good day, hunter! Did you see it? I saw the big one.", v, m.data.id, "laugh", bank.sounds) if bank else []
		whole = whole and said.size() > 12 and said.all(func(b: Dictionary) -> bool: return bank.sound(b["s"]) != null and float(b["pitch"]) > 0.5 and float(b["pitch"]) < 2.0)
	check(whole and seen.size() == town.men().size(), "everybody has a voice, and no two the same (%d)" % seen.size())
	var how_long := func(id: StringName) -> float:
		var t := 0.0
		for b: Dictionary in Gibberish.beats_of("one two three four five", Gibberish.voice_of(id), id, "", {}):
			t += float(b["wait"])
		return t
	check(how_long.call(&"barnaby") > 2.0 * how_long.call(&"oswin"), "Barnaby is slow, Oswin quick (%.1f s, %.1f s)" % [how_long.call(&"barnaby"), how_long.call(&"oswin")])
	var asked := Gibberish.beats_of("Is it you?", Gibberish.voice_of(&"garrick"), &"garrick", "", {})
	var told := Gibberish.beats_of("It is you.", Gibberish.voice_of(&"garrick"), &"garrick", "", {})
	check(float(asked[-1]["pitch"]) > float(told[-1]["pitch"]) + 0.15, "a question goes up at its end")
	Settlement.at_work = false
	var hob := town.man(&"hob")
	hob.knight.global_position = p.global_position + Vector2(30, 0)
	await process_frame
	SpeechBubble.say(hob.knight, "Stone. Stone. Stone. Gold!", 36.0, 2.0)
	await create_timer(0.3).timeout
	check(Gibberish.is_speaking(hob.knight), "what stands over his head is said aloud")
	await create_timer(3.5).timeout
	check(not Gibberish.is_speaking(hob.knight) and not hob.knight.has_node(^"Voice"), "  and he comes to an end")
	SpeechBubble.say(p, "Hello!")
	await process_frame
	check(not p.has_node(^"Voice"), "a hunter has none")
	for m: StringName in [&"osric", &"edith", &"wat", &"tam", &"lucan"]:
		town.man(m).knight.global_position = p.global_position + Vector2(40, 0)
		SpeechBubble.say(town.man(m).knight, "Good day to you, my friend!", 36.0, 2.0)
	check(Gibberish._speaking.size() == Gibberish.MANY, "not more than %d at once" % Gibberish.MANY)
	await create_timer(3.5).timeout
	hob.knight.global_position = p.global_position + Vector2(900, 0)
	check(Gibberish.speak(hob.knight, "Hello there!", 2.0) == null, "nobody is heard from far away")
	hob.knight.global_position = p.global_position + Vector2(18, 0)
	Settlement.at_work = true
	hob.talk_with()
	await create_timer(0.3).timeout
	check((get_first_node_in_group(&"conversation") as Conversation).visible and Gibberish.is_speaking(hob.knight), "on the talk screen he speaks, too")
	(get_first_node_in_group(&"conversation") as Conversation).close()
	await create_timer(0.2).timeout
	check(not Gibberish.is_speaking(hob.knight), "  till it is closed")
	# --- Barnaby
	var b := town.man(&"barnaby") as Idler
	check(b != null and b.data.home == &"garrick" and town.relations.profiles.has(&"barnaby"), "Barnaby lives with Garrick")
	clk.call("set_phase", &"day", 75.0 * 1.2)
	await create_timer(1.0).timeout
	check(town.role(b.person) == &"sleep" and town.role(town.folk[&"garrick"]) == &"work", "he sleeps in, Garrick is at work")
	for i in 60:
		await create_timer(1.0).timeout
		if b.doing == Townsman.Do.LIE and b.knight.rest.kind == RestPose.Kind.LIE:
			break
	check(b.knight.rest.kind == RestPose.Kind.LIE and (b.knight.get_node(^"Sprite") as CanvasItem).self_modulate.a == 0.0, "  in his bunk")
	check((load("res://data/home/bunk_bed.tres") as Furnishing).places.size() == 2, "  which has two beds")
	clk.call("set_phase", &"day", 75.0 * 4.1)
	var slept := 0
	var outside := 0
	for i in 150:
		clk.set("elapsed", 75.0 * 4.1) if clk.get("elapsed") > 75.0 * 6.0 else null
		await create_timer(1.0).timeout
		if b.asleep:
			slept += 1
			outside += 0 if town.home.is_indoor(Home.tile_at(b.knight.position)) else 1
	check(b.knight.rest.kind != RestPose.Kind.LIE and slept > 40 and outside > 20, "by day he naps wherever he comes to rest (%d of 150 s, %d of them in the open)" % [slept, outside])
	check(b.pace() < 40.0 and town.man(&"hob").pace() > 50.0, "nobody walks so slowly")
	b.asleep = true
	b._still = 60.0
	_go(b.knight.global_position + Vector2(18, 4))
	b.talk_with()
	await create_timer(0.2).timeout
	check(b.said in town.minds.said_by(&"barnaby", "talk", "woken") and not b.asleep, "woken, he says so (%s)" % b.said)
	(get_first_node_in_group(&"conversation") as Conversation).close()
	await create_timer(0.3).timeout
	# --- rain
	Settlement.at_work = false
	var open := Vector2(149, 114) * 16.0
	_go(open)
	var wet := p.wading.soaking
	wet.amount = 0.0
	wet.line = 0.0
	var dry_pace := await _pace()
	_go(open)
	hob._get_up()
	hob.knight.global_position = open + Vector2(20, 20)
	for f in get_nodes_in_group(&"rest_point"): # (no fire near)
		f.remove_from_group(&"rest_point")
	weather.set_weather(&"light_rain", true, 40)
	await create_timer(12.0).timeout
	check(wet.amount > 0.08 and wet.amount < 0.45, "light rain wets him slowly (%.2f)" % wet.amount)
	await create_timer(60.0).timeout
	check(wet.amount > 0.55 and wet.amount < 0.72, "  and never all through (%.2f)" % wet.amount)
	weather.set_weather(&"heavy_rain", true, 40)
	await create_timer(20.0).timeout
	check(wet.amount > 0.95 and wet.line > 30.0 and p.sprite.material == wet._mat, "pouring rain soaks him (%.2f)" % wet.amount)
	check(hob.knight.wading.soaking.amount > 0.6 and hob.pace() < Townsman.SPEED * 0.96, "the townsfolk, too (%.2f)" % hob.knight.wading.soaking.amount)
	var badge := root.find_child("BoonBadge", true, false) as BoonBadge
	check(badge != null and badge._wet == 1.0, "\"Soaked\" stands at the top left")
	_go(open)
	var wet_pace := await _pace()
	check(wet_pace < dry_pace * 0.93 and wet_pace > dry_pace * 0.87, "wet clothes are heavy: %.0f instead of %.0f px/s" % [wet_pace, dry_pace])
	weather.set_weather(&"clear", true, 40)
	await create_timer(50.0).timeout
	check(wet.amount == 0.0 and badge._wet == 0.0 and wet.speed_scale() == 1.0, "dry again after a while (%.2f)" % wet.amount)
	print("FOLK TEST: %s" % ("PASS" if bad == 0 else "%d FAILED" % bad))
	quit(bad)
