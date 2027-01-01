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
	check(Gibberish.sentences("Good day. Did you see the great big wolf? ...I saw it, and it saw me!").size() == 3 and Gibberish.sentences("Stone. Stone. Gold!").size() == 1, "words come apart into sentences")
	var seen := {}
	var whole := true
	for m in town.men():
		var v := Gibberish.voice_of(m.data.id)
		var bank := Gibberish._bank_of(m.data.id)
		seen[str(v.get("voice"))] = true
		var said := Gibberish.lines_of("Good day to you, my friend, and welcome! Did you see it there in the forest? I saw the big one behind the old oak.", m.data.id, "laugh", bank) if bank else []
		whole = whole and said.size() == 4 and bank.end(said[0]["s"]) == "!" and bank.end(said[1]["s"]) == "?" and bank.end(said[2]["s"]) == "." and bank.end(said[3]["s"]) == "laugh" and said.all(func(b: Dictionary) -> bool: return bank.sound(b["s"]) != null)
	check(whole and seen.size() == town.men().size(), "everybody has a voice of his own, asks, calls and tells (%d)" % seen.size())
	var words_ := "I have been out in the fields all day long and now I am tired."
	var a1 := Gibberish.lines_of(words_, &"garrick", "", Gibberish._bank_of(&"garrick"))
	check(a1 == Gibberish.lines_of(words_, &"garrick", "", Gibberish._bank_of(&"garrick")) and a1.size() == 1 and Gibberish._bank_of(&"garrick").long(a1[0]["s"]) > 2.0, "the same words sound the same, long ones are long")
	check(Gibberish._bank_of(&"garrick").long(Gibberish.lines_of("Halt!", &"garrick", "", Gibberish._bank_of(&"garrick"), 1.6)[0]["s"]) < 2.2, "  and a short one is short")
	Settlement.at_work = false
	var hob := town.man(&"hob")
	hob.knight.global_position = p.global_position + Vector2(30, 0)
	await process_frame
	SpeechBubble.say(hob.knight, "Stone. Stone. Stone. Gold!", 36.0, 2.0)
	await create_timer(0.3).timeout
	check(Gibberish.is_speaking(hob.knight), "what stands over his head is said aloud")
	await create_timer(5.0).timeout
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
	# --- Wilkin
	var w := town.man(&"wilkin") as Drunkard
	check(w != null and town.relations.profiles.has(&"wilkin"), "Wilkin is there")
	clk.call("set_phase", &"day", 75.0 * 4.1)
	var fell := 0
	var places := {}
	var was_down := false
	for i in 260:
		clk.set("elapsed", 75.0 * 4.1) if clk.get("elapsed") > 75.0 * 6.0 else null
		await create_timer(1.0).timeout
		if w.is_dozing() and not was_down:
			fell += 1
			places[Home.tile_at(w.knight.position)] = true
		was_down = w.is_dozing()
	check(fell >= 1 and fell < 8, "by day his legs give in now and then (%d times, %s)" % [fell, places.keys()])
	var beds: Array[Vector2i] = []
	for night in 4:
		w.get_up()
		clk.call("set_phase", &"night", 5.0)
		w.role = &""
		for i in 90:
			clk.call("set_phase", &"night", 5.0) if i % 30 == 29 else null
			await create_timer(1.0).timeout
			if w.is_dozing():
				break
		check(w.is_dozing() and w._lying.visible and w.knight.rest.kind == RestPose.Kind.NONE and (w.knight.get_node(^"Sprite") as CanvasItem).self_modulate.a == 0.0, "  at night he lies on the ground")
		beds.append(Home.tile_at(w.knight.position))
	check(beds.size() == 4 and beds.any(func(t: Vector2i) -> bool: return t.distance_to(beds[0]) > 5.0), "  every night somewhere else %s" % [beds])
	var told := w.tell_state()
	check(told.size() == 7 and int(told[6]) == w.down and not w.free_to_talk(), "  guests are told, neighbours let him sleep")
	_go(w.knight.global_position + Vector2(20, 4))
	w.talk_with()
	await create_timer(0.2).timeout
	check(w.said in town.minds.said_by(&"wilkin", "talk", "woken") and not w.is_dozing() and (w.knight.get_node(^"Sprite") as CanvasItem).self_modulate.a == 1.0, "  F wakes him (%s)" % w.said)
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
	# --- a pickaxe breaks any wall, from outside too; the roof holds till half of them are gone
	var home := get_first_node_in_group(&"home") as Home
	var fort := get_first_node_in_group(&"fort") as Fort
	var axe := load("res://data/items/axe.tres") as ItemData
	var pick := load("res://data/items/pickaxe.tres") as ItemData
	var hit := func(tool_: ItemData, t: Vector2i, n: int) -> void:
		for i in n:
			home._on_tool_used(tool_, Vector2(t) * 16.0 + Vector2(8, 8))
	var r: Rect2i = TownPlan.BUILDINGS[&"smithy"]["rect"]
	var gap := r.position + Vector2i(0, 3)
	var walls: Array = home._at[Furnishing.Layer.WALL].keys().filter(func(t: Vector2i) -> bool: return r.has_point(t))
	_go(Vector2(gap + Vector2i(-1, 0)) * 16.0 + Vector2(8, 8))
	hit.call(axe, gap, Home.HITS + 2)
	check(home.wall_at(gap) != &"", "an axe does nothing to a wall")
	hit.call(pick, gap, Home.HITS)
	await create_timer(0.3).timeout
	check(home.wall_at(gap) == &"" and home.is_roofed(r.get_center()) and home.is_roofed(gap), "a pickaxe breaks it from outside, in any house; the roof stays")
	check(home.pieces.values().any(func(q: Dictionary) -> bool: return r.has_point(Vector2i(q["key"].x, q["key"].y)) and q["node"] != null and not (q["node"] as Node2D).visible), "  and hides what is in there")
	_go(Vector2(gap) * 16.0 + Vector2(8, 8))
	await create_timer(0.5).timeout
	check(home.house_cut(gap) > 0.9, "through the hole he walks in, and the roof opens for him")
	_go(Vector2(154, 113) * 16.0)
	await create_timer(0.5).timeout
	var kept := home.save_state()
	home.load_state(kept)
	check(home.wall_at(gap) == &"" and home.is_roofed(r.get_center()), "the same after loading")
	check(home.build(&"daub_wall", gap) or home.why_not(home.kind(&"daub_wall"), gap) == "", "a new wall fits into the hole")
	var n := 0
	for t: Vector2i in walls:
		if home.is_roofed(r.get_center()):
			hit.call(pick, t, Home.HITS + 1)
			n += 1
	check(n > walls.size() / 2 and n < walls.size() * 0.75 and not home.is_roofed(r.get_center()), "the roof falls in once more than half are gone (%d of %d)" % [n, walls.size()])
	check(home.pieces.values().all(func(q: Dictionary) -> bool: return q["node"] == null or not r.has_point(Vector2i(q["key"].x, q["key"].y)) or (q["node"] as Node2D).visible), "  then all that is in the house is seen")
	kept = home.save_state()
	kept.erase("holes")
	home.load_state(kept)
	check(home.is_roofed(r.get_center()), "the houses broken in older games are mended once")
	var cell: Vector2i = TownPlan.wall_cells()[3]
	_go(Fort.cell_center(cell) + Vector2(0, 60))
	for i in Fort.HITS:
		fort._on_tool_used(axe, Fort.cell_center(cell))
	check(fort.kind_at(cell) != &"", "the town's wall: not with an axe")
	for i in Fort.HITS:
		fort._on_tool_used(pick, Fort.cell_center(cell))
	check(fort.kind_at(cell) == &"", "  with a pickaxe")
	# --- what he carries on his back sits still on him
	var him := get_first_node_in_group(&"player") as Player
	_go(Vector2(154, 113) * 16.0)
	him.set_combat_stance(false, false)
	him.stamina = him.max_stamina
	Input.action_press(&"move_down")
	Input.action_press(&"sprint")
	await create_timer(0.3).timeout
	var spots := {}
	for i in 50:
		await process_frame
		spots[(him.rig.back_shield.transform.origin - CharacterRig.of(him).neck()).snappedf(0.01)] = true
	Input.action_release(&"move_down")
	Input.action_release(&"sprint")
	check(him.rig.back_shield.texture != null and spots.size() == 1, "the shield doesn't shake on his back while he runs (%d places)" % spots.size())
	print("FOLK TEST: %s" % ("PASS" if bad == 0 else "%d FAILED" % bad))
	quit(bad)
