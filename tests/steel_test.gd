extends SceneTree
## A duel with steel between two real games (docs/coop.md): python3 tests/run_coop_test.py steel starts this script twice, as the
## host and as a guest, over the loopback network. Each prints its checks and PASS or FAIL.

const PORT := 24779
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
	SaveGame.file_name = "user://steel_test_%d.dat"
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
		root.get_texture().get_image().save_png("/tmp/steel_%s_%s.png" % [role, file])


func _run() -> void:
	for i in 30:
		await physics_frame
	_coop().set_player_name("Bram" if role == "host" else "Anna")
	for h in root.find_children("*", "GoblinHordes", true, false):
		h.process_mode = Node.PROCESS_MODE_DISABLED
	_player().face_mouse_on_guard = false
	if role == "host":
		await _host()
	else:
		await _guest()
	print("STEEL TEST %s: %s" % [role.to_upper(), "PASS" if failures == 0 else "FAIL (%d)" % failures])
	quit(0 if failures == 0 else 1)


func _wear(set_: String) -> void:
	for id: String in ["helm", "plate", "greaves", "sword", "shield"]:
		_player().equipment.equip(load("res://data/items/%s_%s.tres" % [set_, id]))


func _go(at: Vector2) -> void:
	_player().global_position = at
	_player().velocity = Vector2.ZERO
	_player().reset_physics_interpolation()


func _spot() -> Vector2:
	return Vector2(157.0, 118.0) * 16.0


func _phase(p: int) -> Callable:
	return func() -> bool: return KnightDuels.now.phase == p


func _host() -> void:
	var p := _player()
	var d := KnightDuels.now
	_check(_coop().host(PORT), "opens his world")
	_check(await _until(func() -> bool: return _coop().others().size() == 1, 60.0), "a guest joins")
	var body := _coop().others()[0][3] as RemotePlayer
	_go(_spot())
	p.facing = &"east"
	p.health = 60.0
	_check(await _until(func() -> bool: return body.knight.visible and body.knight.global_position.distance_to(_spot() + Vector2(22, 0)) < 3.0, 20.0), "she stands beside him")
	await create_timer(0.5).timeout
	var talk := HunterTalk.of(self)
	# first she says no
	_check(talk.interact(p) and talk.visible, "he speaks to her")
	_check(talk.choices().any(func(c: Dictionary) -> bool: return c["id"] == "fight"), "he may ask for a duel")
	await create_timer(1.2).timeout
	await _shot("talk")
	talk.choose("fight")
	_check(d.asking == body.peer, "he asks")
	_check(await _until(func() -> bool: return d.asking == 0, 15.0) and d.phase == KnightDuels.Phase.NONE, "she says no: no duel")
	await create_timer(1.0).timeout
	talk.close()
	await create_timer(1.0).timeout
	d.challenge(body.peer)
	_check(await _until(_phase(KnightDuels.Phase.COUNT), 15.0), "then she says yes: they count")
	_check(p.health == p.max_health and p.combat_stance, "he is hale, his sword drawn")
	_go(_spot())
	await create_timer(1.0).timeout
	await _shot("count")
	p.combat_input(&"light", _spot() + Vector2(30, 0))
	await create_timer(0.8).timeout
	_check(body.health_share > 0.99, "a blow while they count does nothing")
	_check(await _until(_phase(KnightDuels.Phase.FIGHT), 5.0), "they fight")
	_check(p.drink_potion(0) == false, "no potions")
	# he strikes until she is down to a half; her shield is up at first
	await _until(func() -> bool: return body.knight._blocking, 5.0)
	await create_timer(0.3).timeout
	var had := body.health_share
	p.combat_input(&"light", _spot() + Vector2(30, 0))
	await create_timer(0.9).timeout
	var blocked := had - body.health_share
	_check(await _until(func() -> bool: return not body.knight._blocking, 10.0), "she lowers her shield")
	had = body.health_share
	p.combat_input(&"light", body.knight.global_position + (body.knight.global_position - p.global_position).normalized() * 20.0) # (his first cut may have carried him past her)
	await create_timer(0.9).timeout
	var open := had - body.health_share
	_check(open > 0.02 and open < 0.3 and blocked < open * 0.6, "a cut costs her %.0f%%, into her shield %.0f%%" % [open * 100.0, blocked * 100.0])
	var her := body.knight.global_position
	for slot in 8:
		if d.phase != KnightDuels.Phase.FIGHT:
			break
		had = body.health_share
		_go(body.knight.global_position + Vector2(-22, 0))
		await create_timer(0.15).timeout
		p.use_skill(slot, body.knight.global_position)
		await create_timer(0.35).timeout
		await _shot("skill%d" % slot)
		await _until(func() -> bool: return not p.is_attacking(), 4.0)
		await create_timer(0.4).timeout
		print("host       skill %d: %.0f%%, she is at %s" % [slot + 1, (had - body.health_share) * 100.0, (body.knight.global_position - her).round()])
		p.stamina = p.max_stamina
		p.mana = p.max_mana
		p.velocity = Vector2.ZERO
	var t0 := Time.get_ticks_msec()
	while d.phase == KnightDuels.Phase.FIGHT and Time.get_ticks_msec() - t0 < 40000:
		p.stamina = p.max_stamina
		p.mana = p.max_mana
		p.combat_input(&"light", body.knight.global_position)
		await create_timer(0.2).timeout
	_check(d.phase == KnightDuels.Phase.OVER and d.won, "she gives up: he has won (%s)" % d.said)
	await create_timer(0.7).timeout
	await _shot("won")
	_check(absf(p.health - 60.0) < 12.0, "he has the health he came with (%.0f)" % p.health)
	_check(get_nodes_in_group(AttackResolver.KNIGHTS).is_empty(), "nobody is a foe any more")
	had = body.health_share
	# once more; this time he walks away
	_check(await _until(_phase(KnightDuels.Phase.NONE), 8.0), "it is over")
	d.challenge(body.peer)
	_check(await _until(_phase(KnightDuels.Phase.FIGHT), 20.0), "once more")
	await _all_weapons(p, body)
	_go(_spot() + Vector2(0, 190))
	await create_timer(1.5).timeout
	await _shot("outside")
	_check(await _until(_phase(KnightDuels.Phase.OVER), 8.0) and not d.won, "he stays out of the ring: she wins")
	_check(d.score[body.peer] == [1, 1], "one each")
	_check(p._using == null and not p.is_knocked_out(), "he is on his feet")
	await create_timer(3.0).timeout


## Every later weapon class, its four attacks: each must reach her, none may end it in one blow. (She is healed between them.)
func _all_weapons(p: Player, body: RemotePlayer) -> void:
	for c: String in ["greatsword", "bow", "staff", "gauntlet", "daggers", "spear", "battleaxe"]:
		p.equipment.equip(load("res://data/items/storm_%s.tres" % c))
		p.set_combat_stance(true, false)
		var far := 70.0 if c in ["bow", "staff"] else 20.0 if c in ["gauntlet", "daggers"] else 30.0
		var words := ""
		var good := true
		for slot in 4:
			await _until(func() -> bool: return body.health_share > 0.97, 4.0)
			p.rest_skills()
			p.mana = p.max_mana
			p.health = p.max_health
			_go(_spot() + Vector2(22.0 - far, 0))
			await create_timer(0.25).timeout
			p.use_skill(slot, body.knight.global_position)
			var low := [1.0]
			await _until(func() -> bool:
				low[0] = minf(low[0], body.health_share)
				return false, 2.3)
			words += " %.0f%%" % ((1.0 - low[0]) * 100.0)
			good = good and low[0] < 0.985 and low[0] > 0.3
		_check(good, "%s:%s of her health" % [c, words])


func _guest() -> void:
	var p := _player()
	_check(await _until(func() -> bool:
		if not _coop().is_joining() and not Coop.active():
			_coop().join("127.0.0.1:%d" % PORT)
		return Coop.active() and Coop.me._in_world and Coop.guest() and _coop().others().size() == 1 and (_coop().others()[0][3] as RemotePlayer).knight.visible, 90.0), "joins")
	await create_timer(3.0).timeout
	p = _player()
	p.face_mouse_on_guard = false
	var d := KnightDuels.now
	if shots:
		_wear("tide")
	_go(_spot() + Vector2(22, 0))
	p.facing = &"west"
	_check(await _until(func() -> bool: return d.asked_by != 0, 60.0), "she is asked")
	await create_timer(0.5).timeout
	await _shot("asked")
	d.reply(false)
	_check(await _until(func() -> bool: return d.asked_by != 0, 20.0), "she is asked again")
	p.health = 70.0
	d.reply(true)
	_check(d.phase == KnightDuels.Phase.COUNT and p.health == p.max_health, "she says yes")
	p.facing = &"west"
	Input.action_press(&"block")
	_check(await _until(_phase(KnightDuels.Phase.FIGHT), 8.0), "they fight")
	var full := p.health
	await _until(func() -> bool: return p.health < full, 10.0)
	_check(p.health < full, "his cut meets her shield (%.1f through)" % (full - p.health))
	await create_timer(0.6).timeout
	Input.action_release(&"block")
	await create_timer(1.5).timeout
	await _shot("struck")
	var hers := false
	var low := p.health
	while d.phase == KnightDuels.Phase.FIGHT:
		await physics_frame
		low = minf(low, p.health)
		if not hers and p.health < p.max_health * 0.5:
			hers = p.combat_input(&"light", _spot())
	_check(low >= 1.0 and not d.won and not p.is_knocked_out(), "down to nothing she gives up, and lives")
	await create_timer(0.7).timeout
	await _shot("lost")
	_check(p.is_kneeling(), "on her knee")
	_check(absf(p.health - 70.0) < 12.0, "she has the health she came with (%.0f)" % p.health)
	_check(await _until(func() -> bool: return d.asked_by != 0, 20.0), "once more")
	_go(_spot() + Vector2(22, 0))
	d.reply(true)
	var hurt_for := [0.0]
	_check(await _until(func() -> bool:
		if d.phase == KnightDuels.Phase.FIGHT: # (his weapons are tried on her: she is healed again and again, and stands still)
			hurt_for[0] = hurt_for[0] + 0.05 if p.health < p.max_health else 0.0
			if hurt_for[0] > 2.2:
				p.health = p.max_health
				_go(_spot() + Vector2(22, 0))
		return d.phase == KnightDuels.Phase.OVER, 180.0) and d.won, "he left the ring: she has won")
	await create_timer(1.0).timeout
	Input.action_press(&"move_right")
	var x := p.global_position.x
	await create_timer(1.0).timeout
	Input.action_release(&"move_right")
	_check(p.global_position.x > x + 20.0, "she can walk again")
	await create_timer(1.0).timeout
