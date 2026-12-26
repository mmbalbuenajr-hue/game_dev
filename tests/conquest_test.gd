extends SceneTree
## The rules of Crown & Conquest without the game around them (docs/conquest.md):
## godot --headless --path . --script res://tests/conquest_test.gd   (must print CONQUEST TEST: PASS)

var _bad: int = 0


func _check(ok: bool, what: String) -> void:
	print("  ok   " if ok else "  FAIL ", what)
	_bad += 0 if ok else 1


func _army(list: Array) -> ConquestArmy:
	return ConquestArmy.from_data(list)


func _initialize() -> void:
	_deployment()
	_hexes()
	_ways()
	_bonuses()
	_fair()
	_roles()
	_abilities()
	_ends()
	_match()
	print("CONQUEST TEST: %s" % ("PASS" if _bad == 0 else "FAIL (%d)" % _bad))
	quit(_bad)


## Runs it, `each` is asked after every step; stops when it says so. Returns the fight.
func _play(a: ConquestArmy, b: ConquestArmy, each: Callable, seed_: int = 1, rules: ConquestRules = null) -> ConquestFight:
	var f := ConquestFight.between(a, b, seed_, rules)
	while not f.over:
		var what := f.step()
		if each.is_valid() and bool(each.call(f, what)):
			break
	return f


func _deployment() -> void:
	print("setting up")
	var r := ConquestBook.rules()
	_check(r.board == Vector2i(8, 8) and r.deploy_rows == 3 and r.max_units == 12 and r.budget == 25, "8 x 8, three rows, 12 figurines, 25 points")
	_check(ConquestBook.units().size() >= 12 and FigurineData.Role.values().all(func(role: int) -> bool: return ConquestBook.units().any(func(d: FigurineData) -> bool: return d.role == role)),
		"figurines for all twelve roles (%d of them)" % ConquestBook.units().size())
	_check(ConquestBook.units().all(func(d: FigurineData) -> bool: return ResourceLoader.exists("res://assets/art/conquest/%s.png" % d.id) and ResourceLoader.exists("res://assets/art/conquest/%s_carved.png" % d.id)), "each has its pictures")
	var a := _army([["king", 3, 1]])
	_check(ConquestDeployment.why_not(a, &"bone_soldier", Vector2i(3, 0), r) == "", "one more may stand in his rows")
	_check(ConquestDeployment.why_not(a, &"bone_soldier", Vector2i(3, 3), r) != "" and ConquestDeployment.why_not(a, &"bone_soldier", Vector2i(8, 0), r) != "", "not outside them")
	_check(ConquestDeployment.why_not(a, &"bone_soldier", Vector2i(3, 1), r) != "", "nor where another stands")
	_check(ConquestDeployment.why_not(a, &"king", Vector2i(0, 0), r) != "", "only one king")
	_check(ConquestDeployment.why_not(a, &"called_bones", Vector2i(0, 0), r) != "", "a called wolf is nobody's figurine")
	_check(ConquestDeployment.why_not(a, &"bone_soldier", Vector2i(0, 0), r, {&"bone_soldier": 0, &"king": 1}) != "", "none he doesn't own")
	var many := _army([])
	for i in 12:
		many.units.append({"id": &"bone_soldier", "cell": Vector2i(i % 8, i / 8)})
	_check(ConquestDeployment.problems(many, r).is_empty() and ConquestDeployment.why_not(many, &"bone_soldier", Vector2i(7, 2), r) != "", "twelve are allowed, not thirteen")
	var dear := _army([["king", 0, 0], ["ogre", 1, 0], ["ogre", 2, 0], ["lancer", 3, 0], ["lancer", 4, 0]])
	_check(ConquestDeployment.why_not(dear, &"monk", Vector2i(5, 0), r) == "" and dear.cost() == 22, "costs add up (22)")
	dear.units.append({"id": &"monk", "cell": Vector2i(5, 0)})
	_check(ConquestDeployment.why_not(dear, &"bone_soldier", Vector2i(6, 0), r).contains("points"), "25 points and no more")
	_check(not ConquestDeployment.problems(_army([]), r).is_empty() and not ConquestDeployment.problems(_army([["pikeman", 1, 1], ["pikeman", 1, 1]]), r).is_empty(), "a whole army is checked too")
	_check(ConquestDeployment.on_board(Vector2i(0, 0), 0, r) == Vector2i(0, 5) and ConquestDeployment.on_board(Vector2i(0, 0), 1, r) == Vector2i(7, 2)
		and ConquestDeployment.own_cell(Vector2i(7, 2), 1, r) == Vector2i(0, 0) and ConquestDeployment.own_cell(Vector2i(7, 3), 1, r).x < 0, "the other side stands opposite, turned round")
	var small := ConquestRules.new()
	small.board = Vector2i(6, 7)
	small.deploy_rows = 2
	small.budget = 9
	small.max_units = 4
	var got := ConquestRecruiter.army(3, small)
	_check(ConquestDeployment.problems(got, small).is_empty() and got.cost() <= 9 and got.units.size() <= 4 and ConquestMatch.between_two(got, got, 4, small) != null, "all of it can be changed: a 6 x 7 board with 9 points plays")


func _hexes() -> void:
	print("hexagons")
	var ok := true
	for y in 8:
		for x in 8:
			var c := Vector2i(x, y)
			ok = ok and ConquestHex.to_tile(ConquestHex.to_axial(c)) == c
			var near := ConquestHex.round_(c)
			ok = ok and near.size() == 6 and near.all(func(n: Vector2i) -> bool: return ConquestHex.gap(c, n) == 1 and ConquestHex.apart(c, n) == 4)
	_check(ok, "every tile has six neighbours, one step away")
	_check(ConquestHex.gap(Vector2i(0, 0), Vector2i(7, 0)) == 7 and ConquestHex.gap(Vector2i(0, 0), Vector2i(0, 7)) == 7 and ConquestHex.gap(Vector2i(0, 0), Vector2i(7, 7)) == 11, "distances (7, 7, 11)")
	for board: Vector2i in [Vector2i(8, 8), Vector2i(7, 7), Vector2i(6, 9)]:
		var same := true
		for i in 60:
			var a := Vector2i(i % board.x, (i * 5) % board.y)
			var b := Vector2i((i * 3) % board.x, (i * 7) % board.y)
			var a2 := ConquestHex.opposite(a, board)
			same = same and ConquestHex.gap(a, b) == ConquestHex.gap(a2, ConquestHex.opposite(b, board)) and ConquestHex.opposite(a2, board) == a
		_check(same, "both sides of a %d x %d board are twins" % [board.x, board.y])


func _ways() -> void:
	print("finding the way")
	var n := ConquestNav.new(Vector2i(8, 8))
	_check(n.steps_to(Vector2i(0, 0), Vector2i(5, 5), 0) == ConquestHex.gap(Vector2i(0, 0), Vector2i(5, 5)), "straight at it")
	var at := Vector2i(0, 7)
	var steps := 0
	while at != Vector2i(7, 0) and steps < 40:
		at = n.step(at, Vector2i(7, 0), 0, 0)
		steps += 1
	_check(steps == ConquestHex.gap(Vector2i(0, 7), Vector2i(7, 0)), "step by step it takes no more (%d)" % steps)
	for y in 7:
		n.put(9, Vector2i(3, y))
	_check(n.steps_to(Vector2i(0, 0), Vector2i(7, 0), 1) >= 12, "round a wall (%d steps)" % n.steps_to(Vector2i(0, 0), Vector2i(7, 0), 1))
	n.put(9, Vector2i(3, 7))
	_check(n.steps_to(Vector2i(0, 0), Vector2i(7, 0), 1) == 99 and n.step(Vector2i(0, 3), Vector2i(7, 3), 1, 0) != Vector2i(0, 3), "no way through: as near as it gets")
	var near := n.free_by(Vector2i(3, 3), Vector2i(0, 3), 0)
	_check(ConquestHex.gap(near, Vector2i(3, 3)) == 1 and n.is_free(near) and near.x < 3, "a free tile beside somebody %s" % near)
	var two := false
	for i in 25:
		var f := ConquestFight.between(ConquestRecruiter.army(i, ConquestBook.rules()), ConquestRecruiter.army(i + 60, ConquestBook.rules()), i)
		while not f.over:
			f.step()
			var taken := {}
			for u in f.units:
				if u.alive:
					two = two or taken.has(u.cell) or f.nav.who(u.cell) != u.id
					taken[u.cell] = true
	_check(not two, "never two on one tile, in 25 whole fights")


func _bonuses() -> void:
	print("bonuses")
	var wall := _army([["man_at_arms", 2, 0], ["shield_warden", 3, 0], ["pikeman", 4, 0], ["king", 3, 1], ["longbowman", 2, 1]])
	var found := {}
	for b in ConquestSynergies.of(wall):
		found[(b["synergy"] as FigurineSynergy).id] = b
	_check(found.has(&"shield_wall") and int(found[&"shield_wall"]["step"]) == 0, "three side by side: a shield wall")
	_check(found.has(&"bodyguard") and int(found[&"bodyguard"]["n"]) == 4, "the king with his men round him: a bodyguard")
	_check(int(found[&"crown"]["step"]) == 1, "five of the Crown")
	var broken := _army([["man_at_arms", 1, 0], ["shield_warden", 3, 0], ["pikeman", 5, 0]])
	_check(not ConquestSynergies.of(broken).any(func(b: Dictionary) -> bool: return (b["synergy"] as FigurineSynergy).id == &"shield_wall"), "with gaps it is none")
	var pack := {}
	for b in ConquestSynergies.of(_army([["werewolf", 0, 0], ["werewolf", 1, 0], ["werewolf", 2, 0]])):
		pack[(b["synergy"] as FigurineSynergy).id] = b
	_check(int(pack[&"wilds"]["n"]) == 1 and int(pack[&"monster"]["n"]) == 3, "the same figurine counts once for its people, each time for its trade")
	var more := ConquestSynergies.bonuses(wall)
	_check(float(more[1][&"armor"]) > float(more[4].get(&"armor", 0.0)), "they add up, and only for those they are for")
	var f := ConquestFight.between(wall, broken, 1)
	_check(f.units[1].armor > roundi(f.units[1].data.armor * 100.0) and f.units[1].most > roundi(f.units[1].data.health * 100.0), "and reach the fight")
	_check(ConquestSynergies.of(_army([["lancer", 3, 0], ["pikeman", 3, 1], ["pikeman", 4, 1]])).any(func(b: Dictionary) -> bool: return (b["synergy"] as FigurineSynergy).id == &"wedge"), "a wedge")
	_check(ConquestSynergies.of(_army([["longbowman", 3, 2], ["bone_archer", 4, 2], ["fire_brewer", 5, 2]])).any(func(b: Dictionary) -> bool: return (b["synergy"] as FigurineSynergy).id == &"bow_line" and int(b["step"]) == 0), "a line of bows")


func _fair() -> void:
	print("the same every time, and fair")
	var r := ConquestBook.rules()
	var same := true
	var differ := false
	var wrong := 0
	for i in 40:
		var a := ConquestRecruiter.army(i, r)
		var b := ConquestRecruiter.army(i + 500, r)
		wrong += ConquestDeployment.problems(a, r).size()
		var one := ConquestMatch.between_two(a, b, i)
		var two := ConquestMatch.between_two(ConquestArmy.from_data(a.to_data()), b.copy(), i)
		same = same and one.digest == two.digest and one.winner == two.winner and one.seconds == two.seconds
		differ = differ or ConquestMatch.between_two(a, b, i + 9999).digest != one.digest
	_check(wrong == 0, "the recruiter's armies keep the rules")
	_check(same, "same armies, same seed: the same fight, blow for blow")
	_check(differ, "another seed: another fight")
	var wins := [0, 0, 0]
	for i in 160:
		var a := ConquestRecruiter.army(i * 3, r)
		wins[ConquestMatch.between_two(a, a, i).winner] += 1
	_check(absi(wins[0] - wins[1]) < 45, "an army against itself: neither side of the board is better (%d : %d, %d draws)" % [wins[0], wins[1], wins[2]])


func _roles() -> void:
	print("each in his own way")
	var none := _army([["ogre", 0, 0]])
	var least := [99]
	_play(_army([["longbowman", 4, 2]]), _army([["man_at_arms", 3, 2]]), func(f: ConquestFight, what: Array[Array]) -> bool:
		for e in what:
			if e[0] == "shot" and int(e[1]) == 0:
				least[0] = mini(least[0], ConquestHex.gap(f.units[0].cell, f.units[1].cell))
				return true
		return false)
	_check(least[0] >= 4, "an archer shoots from afar (%d tiles)" % least[0])
	var backs := [0]
	_play(_army([["longbowman", 4, 0]]), _army([["shield_warden", 3, 0]]), func(f: ConquestFight, what: Array[Array]) -> bool:
		for e in what:
			if e[0] == "move" and int(e[1]) == 0 and ConquestHex.apart(e[3], f.units[1].cell) > ConquestHex.apart(e[2], f.units[1].cell):
				backs[0] += 1
		return false)
	_check(backs[0] > 0, "and steps back from somebody beside him (%d times)" % backs[0])
	var struck := [-1]
	var behind := _army([["pikeman", 3, 0], ["man_at_arms", 4, 0], ["monk", 3, 2]])
	_play(_army([["goblin_knife", 4, 1], ["man_at_arms", 4, 0]]), behind, func(f: ConquestFight, what: Array[Array]) -> bool:
		for e in what:
			if e[0] == "strike" and int(e[1]) == 0 and struck[0] < 0:
				struck[0] = f.units[e[2]].data.role
		return struck[0] >= 0)
	_check(struck[0] == FigurineData.Role.HEALER, "an assassin goes for the one at the back")
	var seen := {}
	_play(_army([["lancer", 4, 2]]), _army([["man_at_arms", 3, 2]]), func(f: ConquestFight, what: Array[Array]) -> bool:
		for e in what:
			if e[0] == "state" and e[2] == "stun":
				seen["stunned"] = f.units[1].most - f.units[1].health
		return seen.has("stunned"))
	_check(int(seen.get("stunned", 0)) > 2500, "a rider charges and stuns (%d damage)" % (int(seen.get("stunned", 0)) / 100))
	var turned := [false]
	_play(_army([["lancer", 4, 2]]), _army([["pikeman", 3, 2]]), func(_f: ConquestFight, what: Array[Array]) -> bool:
		turned[0] = turned[0] or what.any(func(e: Array) -> bool: return e[0] == "turned")
		return turned[0])
	_check(turned[0], "a pike stops him")
	var wins := 0
	for i in 40:
		wins += 1 if ConquestMatch.between_two(_army([["pikeman", 3, 0], ["pikeman", 4, 0]]), _army([["lancer", 3, 1]]), i).winner == 0 else 0
	_check(wins >= 28, "two pikes beat a lancer of the same price (%d of 40)" % wins)
	var mended := ConquestMatch.between_two(_army([["shield_warden", 3, 0], ["monk", 3, 2]]), _army([["man_at_arms", 3, 0], ["man_at_arms", 4, 0]]), 3)
	_check(mended.units[1]["healed"] > 30, "a healer heals the one in front (%d)" % mended.units[1]["healed"])
	var dared := [0]
	for i in 12:
		_play(ConquestRecruiter.army(i, ConquestBook.rules(), {&"tank": 6.0}), ConquestRecruiter.army(i + 40, ConquestBook.rules()), func(f: ConquestFight, what: Array[Array]) -> bool:
			for e in what:
				if e[0] == "state" and e[2] == "taunt" and f.units[e[1]].alive and f.units[e[1]].has(&"taunt"):
					var u := f.units[e[1]]
					dared[0] += 1 if u.target == int(u.states[&"taunt"][2]) and f.units[u.target].data.role == FigurineData.Role.TANK else -999
			return false, i)
	_check(dared[0] > 0, "a tank draws them onto himself (%d)" % dared[0])
	# the leader stays with his men
	var ahead := [false]
	_play(_army([["king", 3, 2], ["man_at_arms", 3, 0], ["man_at_arms", 4, 0]]), none, func(f: ConquestFight, _what: Array[Array]) -> bool:
		ahead[0] = ahead[0] or (f.units[0].cell.y < f.units[1].cell.y and f.units[0].cell.y < f.units[2].cell.y and f.tick < 40)
		return f.tick > 40)
	_check(not ahead[0], "a king doesn't run ahead of them")
	# the controller holds the strongest
	var held := [&""]
	_play(_army([["frost_scholar", 3, 2], ["shield_warden", 3, 0], ["shield_warden", 4, 0]]), _army([["ogre", 3, 0], ["bone_soldier", 6, 0]]), func(f: ConquestFight, what: Array[Array]) -> bool:
		for e in what:
			if e[0] == "state" and e[2] == "freeze":
				held[0] = f.units[e[1]].data.id
				return true
		return false)
	_check(held[0] == &"ogre", "a controller holds the strongest")


func _abilities() -> void:
	print("abilities")
	var used := {}
	var states := {}
	var r := ConquestBook.rules()
	var early := [false]
	var many := [0]
	for i in 100:
		var last := {}
		_play(ConquestRecruiter.army(i, r), ConquestRecruiter.army(i + 177, r), func(f: ConquestFight, what: Array[Array]) -> bool:
			for e in what:
				if e[0] == "use":
					var u := f.units[e[1]]
					used[e[2]] = int(used.get(e[2], 0)) + 1
					early[0] = early[0] or f.tick - int(last.get(u.id, -9999)) < f.ticks(u.ability.cooldown)
					last[u.id] = f.tick
				elif e[0] == "state":
					states[e[2]] = int(states.get(e[2], 0)) + 1
				elif e[0] == "rise":
					states["rise"] = int(states.get("rise", 0)) + 1
			many[0] = maxi(many[0], f.units.filter(func(u: ConquestUnit) -> bool: return u.caller >= 0 and u.caller == f.units.filter(func(o: ConquestUnit) -> bool: return o.called)[0].caller).size())
			return false, i)
	for d in ConquestBook.units():
		if d.uses_energy():
			_check(used.has(String(d.ability.id)), "%s is used (%d times)" % [d.ability.display_name, int(used.get(String(d.ability.id), 0))])
	for s: StringName in ConquestStatus.BAD + ConquestStatus.GOOD + [&"rise"]:
		_check(states.has(String(s)), "%s happens (%d times)" % [s, int(states.get(String(s), 0))])
	_check(not early[0], "never before the cooldown is over")
	_check(many[0] > 0 and many[0] <= r.most_called, "nobody calls more than %d helpers (%d)" % [r.most_called, many[0]])
	# energy
	var f := ConquestFight.between(_army([["man_at_arms", 3, 0]]), _army([["ogre", 3, 0]]), 1)
	var u := f.units[0]
	_check(u.energy == 1000 and u.energy_max == 5000, "he begins with 10 of 50 energy")
	f.strike(u, f.units[1])
	_check(u.energy == 2000, "a blow gives 10")
	f.hurt(f.units[1], u, u.most / 2, &"slash", true)
	_check(u.energy > 4500, "a wound too")
	_check(f.units[1].energy_max > 0 and ConquestFight.between(_army([["pikeman", 3, 0]]), _army([["ogre", 3, 0]]), 1).units[0].energy_max == 0, "who has an ability that always works needs none")
	# states
	f = ConquestFight.between(_army([["man_at_arms", 3, 0]]), _army([["man_at_arms", 3, 0], ["ogre", 4, 0], ["frost_scholar", 4, 2]]), 1)
	var a := f.units[0]
	var e := f.units[1]
	ConquestStatus.give(f, e, &"stun", 1.0, 0.0, a)
	_check(e.is_held() and int(e.states[&"stun"][0]) == 20, "a stun holds him a second")
	ConquestStatus.give(f, f.units[2], &"stun", 1.0, 0.0, a)
	_check(int(f.units[2].states[&"stun"][0]) == 14, "an ogre not so long (status resistance)")
	ConquestStatus.end(f, e, &"stun")
	_check(not ConquestStatus.give(f, e, &"freeze", 1.0, 0.0, a) and not e.is_held(), "and nobody is held twice in a row")
	e.states.clear()
	for i in 6:
		ConquestStatus.give(f, e, &"poison", 3.0, 0.2, a)
	_check(e.strength_of(&"poison") == roundi(a.damage * 0.2) * 3, "poison adds up, three doses at most")
	e.health = e.most / 2
	f.heal(a, e, 1000)
	_check(e.health == e.most / 2 + 500, "the poisoned heal half as much")
	f.tick = f.ticks(f.rules.healing_tires + 10.0)
	e.states.clear()
	f.heal(a, e, 1000)
	_check(e.health == e.most / 2 + 1000, "and late in a fight healing gets weak")
	f.tick = f.ticks(100.0)
	f.heal(a, e, 1000)
	_check(e.health == e.most / 2 + 1000, "until there is none: no fight for ever")
	f.tick = 0
	ConquestStatus.give(f, e, &"freeze", 3.0, 0.0, a)
	ConquestStatus.give(f, e, &"burn", 3.0, 0.5, a)
	_check(not e.has(&"freeze") and e.has(&"burn"), "fire thaws ice")
	var h := [f.units[1].health, f.units[3].health]
	f.hurt(a, f.units[1], 1000, &"slash")
	f.hurt(a, f.units[3], 1000, &"slash")
	_check(int(h[0]) - f.units[1].health < 1000 and int(h[1]) - f.units[3].health == 1000, "armor stops steel")
	h = [f.units[1].health, f.units[3].health]
	f.hurt(a, f.units[1], 1000, &"fire")
	f.hurt(a, f.units[3], 1000, &"fire")
	_check(int(h[0]) - f.units[1].health == 1000 and int(h[1]) - f.units[3].health < 1000, "magic resistance stops fire")
	f = ConquestFight.between(_army([["bone_soldier", 3, 0]]), _army([["ogre", 3, 0]]), 1)
	f.hurt(f.units[1], f.units[0], 99999, &"blunt")
	f.step()
	_check(f.units[0].alive and f.units[0].health > 0 and not f.over, "a bone soldier gets up again")
	f.hurt(f.units[1], f.units[0], 99999, &"blunt")
	f.step()
	_check(not f.units[0].alive and f.over, "once")
	var plain := ConquestRules.new()
	plain.crits = false
	var lucky := [0]
	_play(ConquestRecruiter.army(5, plain, {&"archer": 5.0}), ConquestRecruiter.army(6, plain), func(_g: ConquestFight, what: Array[Array]) -> bool:
		lucky[0] += what.filter(func(x: Array) -> bool: return x[0] == "hurt" and x[3]).size()
		return false, 5, plain)
	_check(lucky[0] == 0, "lucky blows can be switched off")


func _ends() -> void:
	print("how it ends")
	var short := ConquestRules.new()
	short.time_limit = 3.0
	var r := ConquestMatch.between_two(_army([["shield_warden", 3, 0], ["shield_warden", 4, 0]]), _army([["shield_warden", 3, 0], ["shield_warden", 4, 0]]), 5, short)
	_check(r.out_of_time and r.winner == -1, "time is up and both are as strong: a draw")
	var f := ConquestFight.between(_army([["shield_warden", 3, 0], ["shield_warden", 4, 0]]), _army([["shield_warden", 3, 0], ["shield_warden", 4, 0]]), 5, short)
	f.units[2].health /= 3
	var early := f.run()
	_check(early.out_of_time and early.winner == 0 and early.strength[0] > early.strength[1], "time is up: the stronger army wins (%s)" % [early.strength])
	short.time_up = ConquestRules.TimeUp.DRAW
	f = ConquestFight.between(_army([["shield_warden", 3, 0]]), _army([["shield_warden", 3, 0]]), 5, short)
	f.units[1].health /= 3
	_check(f.run().winner == -1, "or it is a draw, if the rules say so")
	f = ConquestFight.between(_army([["pikeman", 3, 0]]), _army([["pikeman", 3, 0]]), 5)
	f.hurt(f.units[0], f.units[1], 99999, &"blunt")
	f.hurt(f.units[1], f.units[0], 99999, &"blunt")
	f.step()
	_check(f.over and f.winner == -1 and f.left_of(0) == 0 and f.left_of(1) == 0, "both fall at once: a draw")
	r = ConquestMatch.between_two(_army([["king", 3, 0]]), _army([["ogre", 3, 0], ["ogre", 4, 0], ["werewolf", 5, 0]]), 2)
	_check(r.winner == 1, "nobody left: beaten")
	var queenless := ConquestMatch.between_two(_army([["king", 3, 2], ["shield_warden", 2, 0], ["man_at_arms", 3, 0], ["man_at_arms", 4, 0], ["longbowman", 4, 2]]), _army([["goblin_knife", 3, 1], ["goblin_knife", 4, 1], ["bone_soldier", 3, 0]]), 4)
	_check(queenless != null and queenless.units.size() == 8, "a match goes on whether the king stands or not")


func _match() -> void:
	print("a match")
	var m := ConquestMatch.make("Anna", "Bert")
	var a := _army([["bone_soldier", 3, 0], ["bone_soldier", 4, 0]])
	_check(not m.ready_up(0, _army([]), 1).is_empty() and not m.is_ready(0), "an empty army isn't ready")
	_check(m.ready_up(0, a, 11).is_empty() and m.is_ready(0) and m.army(0) == null, "his army is ready, and hidden")
	a.units.clear()
	_check(m.ready_up(1, _army([["werewolf", 3, 0]]), 22).is_empty() and m.phase == ConquestMatch.Phase.REVEAL and m.army(0).units.size() == 2, "both ready: both are shown, as they were set up")
	_check(not m.ready_up(0, _army([["king", 0, 0]]), 1).is_empty(), "nothing can be changed any more")
	m.begin()
	var steps := 0
	while m.phase == ConquestMatch.Phase.FIGHT:
		m.step()
		steps += 1
	_check(m.phase == ConquestMatch.Phase.DONE and m.result.units.size() == 3 and steps > 20, "it fights itself out (%d steps)" % steps)
	var again := m.rematch()
	_check(again.phase == ConquestMatch.Phase.DEPLOY and again.names == m.names, "and there can be another")
	again.ready_up(0, _army([["bone_soldier", 3, 0]]), 1)
	again.ready_up(1, _army([["ogre", 3, 0]]), 2)
	again.begin()
	again.step()
	again.give_up(1)
	_check(again.phase == ConquestMatch.Phase.DONE and again.result.winner == 0 and again.result.gave_up == 1, "who gives up has lost")
	var b := FigurineBox.new()
	var had := b.owned.duplicate()
	var army := _army([["bone_soldier", 3, 0], ["bone_soldier", 4, 0]])
	b.lend(army)
	_check(int(b.spare()[&"bone_soldier"]) == int(had[&"bone_soldier"]) - 2, "those on the board can't stand on another")
	b.give_back()
	_check(b.owned == had and b.spare() == had, "and all come home, whoever won")
	b.armies[1] = army
	b.chosen = 1
	var c := FigurineBox.new()
	c.load_state(JSON.parse_string(JSON.stringify(b.save_state())))
	_check(c.chosen == 1 and c.army().to_data() == army.to_data() and int(c.owned[&"bone_soldier"]) == int(had[&"bone_soldier"]), "his box and his armies are saved")
