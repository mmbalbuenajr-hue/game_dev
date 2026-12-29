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
	ConquestBook.rules().all_figurines = false # (the real game; `_trial` looks at the other)
	_deployment()
	_more_than_two()
	_hexes()
	_ways()
	_bonuses()
	_fair()
	_roles()
	_abilities()
	_ends()
	_match()
	_special()
	_more()
	_powers()
	_wheel()
	_shows()
	_team_colours()
	_pairs()
	_sorting()
	_box()
	_trial()
	_records()
	_skills()
	await _card_words()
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


## Two against two, three and four each alone.
func _more_than_two() -> void:
	for mode: int in [ConquestBook.Mode.TEAMS, ConquestBook.Mode.THREE, ConquestBook.Mode.FOUR]:
		var r := ConquestBook.rules_for(mode)
		var used := {}
		var same := true
		for seat in r.teams.size():
			for y in r.deploy_rows:
				for x in r.width():
					var c := Vector2i(x, y)
					var t := ConquestDeployment.on_board(c, seat, r)
					same = same and Rect2i(Vector2i.ZERO, r.board).has_point(t) and not used.has(t) and ConquestDeployment.own_cell(t, seat, r) == c
					used[t] = true
					for o in [Vector2i(x + 1, y), Vector2i(x, y + 1), Vector2i(x + 1, y + 1)]: # beside each other for one: for all
						if ConquestDeployment.in_zone(o, r):
							same = same and ConquestHex.gap(t, ConquestDeployment.on_board(o, seat, r)) == ConquestHex.gap(ConquestDeployment.on_board(c, 0, r), ConquestDeployment.on_board(o, 0, r))
		_check(same and used.size() == r.teams.size() * 15, "%d players: everybody has the same place, only turned" % r.teams.size())
		var armies: Array = []
		for seat in r.teams.size():
			armies.append(ConquestRecruiter.army(seat * 31 + mode, r, {}, {}, 3))
		var a := ConquestMatch.between_all(armies, [1, 2, 3, 4].slice(0, armies.size()), r)
		var b := ConquestMatch.between_all(armies, [1, 2, 3, 4].slice(0, armies.size()), r)
		_check(a and a.digest == b.digest and a.places.size() == r.sides() and (a.winner < 0 or a.places[0] == a.winner), "the same fight twice, places %s" % [a.places])
	var box := FigurineBox.fresh()
	var large := box.army().units.size()
	box.with_band = true
	box.set_army(ConquestArmy.from_data([["militia", 1, 0], ["foot_archer", 1, 2]]))
	box.with_band = false
	var again := FigurineBox.new()
	again.load_state(box.save_state())
	_check(again.band.units.size() == 2 and again.army().units.size() == large, "the small army is kept beside the large ones")


func _deployment() -> void:
	print("setting up")
	var r := ConquestBook.rules()
	_check(r.board == Vector2i(8, 8) and r.deploy_rows == 3 and r.max_units == 12 and r.budget == 25, "8 x 8, three rows, 12 figurines, 25 points")
	_check(ConquestBook.units().size() >= 84 and FigurineData.Role.values().all(func(role: int) -> bool: return ConquestBook.units().any(func(d: FigurineData) -> bool: return d.role == role)),
		"figurines for all twelve roles (%d of them)" % ConquestBook.units().size())
	_check(ConquestBook.units().all(func(d: FigurineData) -> bool: return ResourceLoader.exists("res://assets/art/conquest/%s.png" % d.id) and ResourceLoader.exists("res://assets/art/conquest/%s_carved.png" % d.id)), "each has its pictures")
	var a := _army([["crownless_king", 3, 1]])
	_check(ConquestDeployment.why_not(a, &"militia", Vector2i(3, 0), r) == "", "one more may stand in his rows")
	_check(ConquestDeployment.why_not(a, &"militia", Vector2i(3, 3), r) != "" and ConquestDeployment.why_not(a, &"militia", Vector2i(8, 0), r) != "", "not outside them")
	_check(ConquestDeployment.why_not(a, &"militia", Vector2i(3, 1), r) != "", "nor where another stands")
	_check(ConquestDeployment.why_not(a, &"crownless_king", Vector2i(0, 0), r) != "", "only one king")
	_check(ConquestDeployment.why_not(a, &"called_bones", Vector2i(0, 0), r) != "", "called bones are nobody's figurine")
	_check(ConquestDeployment.why_not(a, &"militia", Vector2i(0, 0), r, {&"militia": 0, &"crownless_king": 1}) != "", "none he doesn't own")
	var many := _army([])
	for i in 12:
		many.units.append({"id": &"militia", "cell": Vector2i(i % 8, i / 8)})
	_check(ConquestDeployment.problems(many, r).is_empty() and ConquestDeployment.why_not(many, &"militia", Vector2i(7, 2), r) != "", "twelve are allowed, not thirteen")
	var dear := _army([["crownless_king", 0, 0], ["siege_brute", 1, 0], ["siege_brute", 2, 0], ["royal_cavalry", 3, 0], ["royal_cavalry", 4, 0], ["orc_warrior", 7, 0]])
	_check(ConquestDeployment.why_not(dear, &"battle_cleric", Vector2i(5, 0), r) == "" and dear.cost() == 22, "costs add up (22)")
	dear.units.append({"id": &"battle_cleric", "cell": Vector2i(5, 0)})
	_check(ConquestDeployment.why_not(dear, &"battle_cleric", Vector2i(6, 0), r).contains("points"), "25 points and no more")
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
	_check(n.steps_to(Vector2i(0, 0), Vector2i(5, 5), 0, 0) == ConquestHex.gap(Vector2i(0, 0), Vector2i(5, 5)), "straight at it")
	var at := Vector2i(0, 7)
	var steps := 0
	while at != Vector2i(7, 0) and steps < 40:
		at = n.step(at, Vector2i(7, 0), 0, 0)
		steps += 1
	_check(steps == ConquestHex.gap(Vector2i(0, 7), Vector2i(7, 0)), "step by step it takes no more (%d)" % steps)
	for y in 7:
		n.put(9, Vector2i(3, y))
	_check(n.steps_to(Vector2i(0, 0), Vector2i(7, 0), 1, 0) >= 12, "round a wall (%d steps)" % n.steps_to(Vector2i(0, 0), Vector2i(7, 0), 1, 0))
	n.put(9, Vector2i(3, 7))
	_check(n.steps_to(Vector2i(0, 0), Vector2i(7, 0), 1, 0) == 99 and n.step(Vector2i(0, 3), Vector2i(7, 3), 1, 0) != Vector2i(0, 3), "no way through: as near as it gets")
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
	var wall := _army([["foot_soldier", 2, 0], ["shield_bearer", 3, 0], ["pikeman", 4, 0], ["crownless_king", 3, 1], ["longbowman", 2, 1]])
	var found := {}
	for b in ConquestSynergies.of(wall):
		found[(b["synergy"] as FigurineSynergy).id] = b
	_check(found.has(&"shield_wall") and int(found[&"shield_wall"]["step"]) == 0, "three side by side: a shield wall")
	_check(found.has(&"bodyguard") and int(found[&"bodyguard"]["n"]) == 4, "the king with his men round him: a bodyguard")
	_check(int(found[&"kingdom"]["step"]) == 1, "five of the Crown")
	var broken := _army([["foot_soldier", 1, 0], ["shield_bearer", 3, 0], ["pikeman", 5, 0]])
	_check(not ConquestSynergies.of(broken).any(func(b: Dictionary) -> bool: return (b["synergy"] as FigurineSynergy).id == &"shield_wall"), "with gaps it is none")
	var pack := {}
	for b in ConquestSynergies.of(_army([["dire_wolf", 0, 0], ["dire_wolf", 1, 0], ["dire_wolf", 2, 0]])):
		pack[(b["synergy"] as FigurineSynergy).id] = b
	_check(int(pack[&"wildfolk"]["n"]) == 1 and int(pack[&"monster"]["n"]) == 1, "three of the same count as one")
	var more := ConquestSynergies.bonuses(wall)
	_check(float(more[1][&"armor"]) > float(more[4].get(&"armor", 0.0)), "they add up, and only for those they are for")
	var f := ConquestFight.between(wall, broken, 1)
	_check(f.units[1].armor > roundi(f.units[1].data.armor * 100.0) and f.units[1].most > roundi(f.units[1].data.health * 100.0), "and reach the fight")
	_check(f.powers.has[0].has(&"kingdom") and f.units[1].bonds.has(&"kingdom") and not f.units[1].bonds.has(&"goblinkin"), "so do the powers of a people")
	_check(ConquestSynergies.of(_army([["royal_cavalry", 3, 0], ["pikeman", 3, 1], ["pikeman", 4, 1]])).any(func(b: Dictionary) -> bool: return (b["synergy"] as FigurineSynergy).id == &"wedge"), "a wedge")
	_check(ConquestSynergies.of(_army([["longbowman", 3, 2], ["bone_archer", 4, 2], ["goblin_archer", 5, 2]])).any(func(b: Dictionary) -> bool: return (b["synergy"] as FigurineSynergy).id == &"bow_line" and int(b["step"]) == 0), "a line of bows")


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
	var none := _army([["siege_brute", 0, 0]])
	var least := [99]
	_play(_army([["longbowman", 4, 2]]), _army([["foot_soldier", 3, 2]]), func(f: ConquestFight, what: Array[Array]) -> bool:
		for e in what:
			if e[0] == "shot" and int(e[1]) == 0:
				least[0] = mini(least[0], ConquestHex.gap(f.units[0].cell, f.units[1].cell))
				return true
		return false)
	_check(least[0] >= 4, "an archer shoots from afar (%d tiles)" % least[0])
	var backs := [0]
	_play(_army([["longbowman", 4, 0]]), _army([["shield_bearer", 3, 0]]), func(f: ConquestFight, what: Array[Array]) -> bool:
		for e in what:
			if e[0] == "move" and int(e[1]) == 0 and ConquestHex.apart(e[3], f.units[1].cell) > ConquestHex.apart(e[2], f.units[1].cell):
				backs[0] += 1
		return false)
	_check(backs[0] > 0, "and steps back from somebody beside him (%d times)" % backs[0])
	var struck := [-1]
	var behind := _army([["pikeman", 3, 0], ["foot_soldier", 4, 0], ["battle_cleric", 3, 2]])
	_play(_army([["bandit_rogue", 4, 1], ["foot_soldier", 4, 0]]), behind, func(f: ConquestFight, what: Array[Array]) -> bool:
		for e in what:
			if e[0] == "strike" and int(e[1]) == 0 and struck[0] < 0:
				struck[0] = f.units[e[2]].data.role
		return struck[0] >= 0)
	_check(struck[0] == FigurineData.Role.HEALER, "(%s) an assassin goes for the one at the back" % struck[0])
	var seen := {}
	_play(_army([["royal_cavalry", 4, 2]]), _army([["foot_soldier", 3, 2]]), func(f: ConquestFight, what: Array[Array]) -> bool:
		for e in what:
			if e[0] == "state" and e[2] == "stun":
				seen["stunned"] = f.units[1].most - f.units[1].health
		return seen.has("stunned"))
	_check(int(seen.get("stunned", 0)) > 2500, "a rider charges and stuns (%d damage)" % (int(seen.get("stunned", 0)) / 100))
	var turned := [false]
	_play(_army([["royal_cavalry", 4, 2]]), _army([["spearman", 3, 2]]), func(_f: ConquestFight, what: Array[Array]) -> bool:
		turned[0] = turned[0] or what.any(func(e: Array) -> bool: return e[0] == "turned")
		return turned[0])
	_check(turned[0], "a pike stops him")
	var wins := 0
	for i in 40:
		wins += 1 if ConquestMatch.between_two(_army([["spearman", 3, 0], ["spearman", 4, 0], ["spearman", 5, 0]]), _army([["royal_cavalry", 3, 1]]), i).winner == 0 else 0
	_check(wins >= 28, "three spears beat a lancer of the same price (%d of 40)" % wins)
	var mended := ConquestMatch.between_two(_army([["shield_bearer", 3, 0], ["battle_cleric", 3, 2]]), _army([["foot_soldier", 3, 0], ["foot_soldier", 4, 0]]), 3)
	_check(mended.units[1]["healed"] > 15, "a healer heals the one in front (%d)" % mended.units[1]["healed"])
	var dared := [0]
	for i in 12:
		_play(ConquestRecruiter.army(i, ConquestBook.rules(), {&"guardian": 6.0}), ConquestRecruiter.army(i + 40, ConquestBook.rules()), func(f: ConquestFight, what: Array[Array]) -> bool:
			for e in what:
				if e[0] == "state" and e[2] == "taunt" and f.units[e[1]].alive and f.units[e[1]].has(&"taunt"):
					var u := f.units[e[1]]
					var by := f.units[int(u.states[&"taunt"][2])]
					if by.data.role == FigurineData.Role.GUARDIAN:
						dared[0] += 1 if u.target == by.id or not by.alive else -999
			return false, i)
	_check(dared[0] > 0, "a guardian draws them onto himself (%d)" % dared[0])
	# the leader stays with his men
	var ahead := [false]
	_play(_army([["crownless_king", 3, 2], ["foot_soldier", 3, 0], ["foot_soldier", 4, 0]]), none, func(f: ConquestFight, _what: Array[Array]) -> bool:
		ahead[0] = ahead[0] or (f.units[0].cell.y < f.units[1].cell.y and f.units[0].cell.y < f.units[2].cell.y and f.tick < 40)
		return f.tick > 40)
	_check(not ahead[0], "a king doesn't run ahead of them")
	# the controller holds the strongest
	var held := [&""]
	_play(_army([["frost_revenant", 3, 2], ["shield_bearer", 3, 0], ["shield_bearer", 4, 0]]), _army([["siege_brute", 3, 0], ["militia", 6, 0]]), func(f: ConquestFight, what: Array[Array]) -> bool:
		for e in what:
			if e[0] == "state" and e[2] in ["chill", "freeze"]:
				held[0] = f.units[e[1]].data.id
				return true
		return false)
	_check(held[0] == &"siege_brute", "a controller goes for the strongest")


func _abilities() -> void:
	print("abilities")
	var used := {}
	var states := {}
	var r := ConquestBook.rules()
	var early := [false]
	var many := [0]
	for i in 160:
		var last := {}
		_play(ConquestRecruiter.army(i, r), ConquestRecruiter.army(i + 177, r), func(f: ConquestFight, what: Array[Array]) -> bool:
			for e in what:
				if e[0] == "use" and not f.units[e[1]].ability.always_on():
					var u := f.units[e[1]]
					used[e[2]] = int(used.get(e[2], 0)) + 1
					early[0] = early[0] or f.tick - int(last.get(u.id, -9999)) < f.ticks(u.ability.cooldown)
					last[u.id] = f.tick
				elif e[0] == "state":
					states[e[2]] = int(states.get(e[2], 0)) + 1
				elif e[0] == "rise":
					states["rise"] = int(states.get("rise", 0)) + 1
			var by_whom := {}
			for u in f.units:
				if u.caller >= 0:
					by_whom[u.caller] = int(by_whom.get(u.caller, 0)) + 1
					many[0] = maxi(many[0], by_whom[u.caller])
			return false, i)
	for d in ConquestBook.units():
		if d.uses_energy():
			_check(used.has(String(d.ability.id)) or d.rarity >= FigurineData.Rarity.LEGENDARY and _alone(d), "%s is used (%d times)" % [d.ability.display_name, int(used.get(String(d.ability.id), 0))])
	var missing := (ConquestStatus.BAD + ConquestStatus.GOOD + [&"rise"]).filter(func(s: StringName) -> bool: return not states.has(String(s)))
	_check(missing.is_empty(), "every state happens in 160 fights %s" % [missing])
	_check(not early[0], "never before the cooldown is over")
	_check(many[0] > 0 and many[0] <= r.most_called, "nobody calls more than %d helpers (%d)" % [r.most_called, many[0]])
	# energy
	var f := ConquestFight.between(_army([["foot_soldier", 3, 0]]), _army([["siege_brute", 3, 0]]), 1)
	var u := f.units[0]
	_check(u.energy == roundi(u.data.energy_start * 100.0) and u.energy_max == roundi(u.data.energy_max * 100.0), "he begins with %d of %d energy" % [u.energy / 100, u.energy_max / 100])
	var had := u.energy
	f.strike(u, f.units[1])
	_check(u.energy == had + roundi(u.data.energy_per_attack * 100.0), "a blow gives %d" % u.data.energy_per_attack)
	had = u.energy
	f.hurt(f.units[1], u, u.most / 2, &"slash", true)
	_check(u.energy > had, "a wound too")
	_check(f.units[1].energy_max > 0 and ConquestFight.between(_army([["pikeman", 3, 0]]), _army([["siege_brute", 3, 0]]), 1).units[0].energy_max == 0, "who has an ability that always works needs none")
	# states
	f = ConquestFight.between(_army([["foot_soldier", 3, 0]]), _army([["foot_soldier", 3, 0], ["siege_brute", 4, 0], ["frost_revenant", 4, 2]]), 1)
	var a := f.units[0]
	var e := f.units[1]
	ConquestStatus.give(f, e, &"stun", 1.0, 0.0, a)
	_check(e.is_held() and int(e.states[&"stun"][0]) == 20, "a stun holds him a second")
	ConquestStatus.give(f, f.units[2], &"stun", 1.0, 0.0, a)
	_check(int(f.units[2].states[&"stun"][0]) < 20, "a siege brute not so long (status resistance)")
	ConquestStatus.end(f, e, &"stun")
	_check(not ConquestStatus.give(f, e, &"freeze", 1.0, 0.0, a) and not e.is_held(), "and nobody is held twice in a row")
	e.states.clear()
	for i in 6:
		ConquestStatus.give(f, e, &"poison", 3.0, 0.2, a)
	_check(e.strength_of(&"poison") == roundi(a.damage * 0.2) * 3, "poison adds up, three doses at most")
	e.health = e.most / 2
	f.heal(a, e, 1000)
	_check(e.health == e.most / 2 + 350, "the poisoned heal only a third")
	f.tick = f.ticks(f.rules.healing_tires + 10.0)
	e.states.clear()
	f.heal(a, e, 1000)
	_check(e.health == e.most / 2 + 850, "and late in a fight healing gets weak")
	f.tick = f.ticks(100.0)
	f.heal(a, e, 1000)
	_check(e.health == e.most / 2 + 850, "until there is none: no fight for ever")
	f.tick = 0
	ConquestStatus.give(f, e, &"freeze", 3.0, 0.0, a)
	ConquestStatus.give(f, e, &"burn", 3.0, 0.5, a)
	_check(not e.has(&"freeze") and e.has(&"burn"), "fire thaws ice")
	f = ConquestFight.between(_army([["foot_soldier", 3, 0]]), _army([["shield_bearer", 3, 0], ["slinger", 4, 0], ["frost_revenant", 4, 2]]), 1)
	a = f.units[0]
	var h := [f.units[1].health, f.units[2].health]
	f.hurt(a, f.units[1], 1000, &"slash")
	f.hurt(a, f.units[2], 1000, &"slash")
	_check(int(h[0]) - f.units[1].health < int(h[1]) - f.units[2].health, "armor stops steel (%d, %d)" % [int(h[0]) - f.units[1].health, int(h[1]) - f.units[2].health])
	h = [f.units[2].health, f.units[3].health]
	f.hurt(a, f.units[2], 1000, &"shock")
	f.hurt(a, f.units[3], 1000, &"shock")
	_check(int(h[0]) - f.units[2].health == 1000 and int(h[1]) - f.units[3].health < 1000, "magic resistance stops fire")
	f = ConquestFight.between(_army([["grave_knight", 3, 0]]), _army([["siege_brute", 3, 0]]), 1)
	f.hurt(f.units[1], f.units[0], 99999, &"blunt")
	f.step()
	_check(f.units[0].alive and f.units[0].has(&"undying") and not f.over, "a grave knight does not fall yet")
	f.hurt(f.units[1], f.units[0], 99999, &"blunt")
	f.step()
	_check(f.units[0].alive, "whatever hits him")
	for i in f.ticks(4.0):
		if not f.over:
			f.step()
	_check(not f.units[0].alive and f.over, "but some seconds later he does")
	var plain := ConquestRules.new()
	plain.crits = false
	var lucky := [0]
	_play(ConquestRecruiter.army(5, plain, {&"archer": 5.0}), ConquestRecruiter.army(6, plain), func(_g: ConquestFight, what: Array[Array]) -> bool:
		lucky[0] += what.filter(func(x: Array) -> bool: return x[0] == "hurt" and x[3]).size()
		return false, 5, plain)
	_check(lucky[0] == 0, "lucky blows can be switched off")


## One hardly ever drawn: he uses it in a fight of his own.
func _alone(d: FigurineData) -> bool:
	var got := [false]
	for i in 6:
		_play(_army([[String(d.id), 3, 0 if d.attack_range == 1 else 2], ["shield_bearer", 2, 0], ["shield_bearer", 4, 0]]), _army([["orc_warrior", 2, 0], ["foot_soldier", 3, 0], ["foot_soldier", 4, 0], ["foot_archer", 4, 2]]), func(_f: ConquestFight, what: Array[Array]) -> bool:
			got[0] = got[0] or what.any(func(e: Array) -> bool: return e[0] == "use" and String(e[2]) == String(d.ability.id))
			return got[0], i)
	return got[0]


func _ends() -> void:
	print("how it ends")
	var short := ConquestRules.new()
	short.time_limit = 3.0
	var r := ConquestMatch.between_two(_army([["shield_bearer", 3, 0], ["shield_bearer", 4, 0]]), _army([["shield_bearer", 3, 0], ["shield_bearer", 4, 0]]), 5, short)
	_check(r.out_of_time and r.winner == -1, "time is up and both are as strong: a draw")
	var f := ConquestFight.between(_army([["shield_bearer", 3, 0], ["shield_bearer", 4, 0]]), _army([["shield_bearer", 3, 0], ["shield_bearer", 4, 0]]), 5, short)
	f.units[2].health /= 3
	var early := f.run()
	_check(early.out_of_time and early.winner == 0 and early.strength[0] > early.strength[1], "time is up: the stronger army wins (%s)" % [early.strength])
	short.time_up = ConquestRules.TimeUp.DRAW
	f = ConquestFight.between(_army([["shield_bearer", 3, 0]]), _army([["shield_bearer", 3, 0]]), 5, short)
	f.units[1].health /= 3
	_check(f.run().winner == -1, "or it is a draw, if the rules say so")
	f = ConquestFight.between(_army([["pikeman", 3, 0]]), _army([["pikeman", 3, 0]]), 5)
	f.hurt(f.units[0], f.units[1], 99999, &"blunt")
	f.hurt(f.units[1], f.units[0], 99999, &"blunt")
	f.step()
	_check(f.over and f.winner == -1 and f.left_of(0) == 0 and f.left_of(1) == 0, "both fall at once: a draw")
	r = ConquestMatch.between_two(_army([["crownless_king", 3, 0]]), _army([["siege_brute", 3, 0], ["siege_brute", 4, 0], ["dire_wolf", 5, 0]]), 2)
	_check(r.winner == 1, "nobody left: beaten")
	var queenless := ConquestMatch.between_two(_army([["crownless_king", 3, 2], ["shield_bearer", 2, 0], ["foot_soldier", 3, 0], ["foot_soldier", 4, 0], ["longbowman", 4, 2]]), _army([["bandit_rogue", 3, 1], ["bandit_rogue", 4, 1], ["militia", 3, 0]]), 4)
	_check(queenless != null and queenless.units.size() == 8, "a match goes on whether the king stands or not")


func _match() -> void:
	print("a match")
	var m := ConquestMatch.make("Anna", "Bert")
	var a := _army([["militia", 3, 0], ["militia", 4, 0]])
	_check(not m.ready_up(0, _army([]), 1).is_empty() and not m.is_ready(0), "an empty army isn't ready")
	_check(m.ready_up(0, a, 11).is_empty() and m.is_ready(0) and m.army(0) == null, "his army is ready, and hidden")
	a.units.clear()
	_check(m.ready_up(1, _army([["dire_wolf", 3, 0]]), 22).is_empty() and m.phase == ConquestMatch.Phase.REVEAL and m.army(0).units.size() == 2, "both ready: both are shown, as they were set up")
	_check(not m.ready_up(0, _army([["crownless_king", 0, 0]]), 1).is_empty(), "nothing can be changed any more")
	m.begin()
	var steps := 0
	while m.phase == ConquestMatch.Phase.FIGHT:
		m.step()
		steps += 1
	_check(m.phase == ConquestMatch.Phase.DONE and m.result.units.size() == 3 and steps > 20, "it fights itself out (%d steps)" % steps)
	var again := m.rematch()
	_check(again.phase == ConquestMatch.Phase.DEPLOY and again.names == m.names, "and there can be another")
	again.ready_up(0, _army([["militia", 3, 0]]), 1)
	again.ready_up(1, _army([["siege_brute", 3, 0]]), 2)
	again.begin()
	again.step()
	again.give_up(1)
	_check(again.phase == ConquestMatch.Phase.DONE and again.result.winner == 0 and again.result.gave_up == 1, "who gives up has lost")


## Plays till something has happened; how often it did.
func _seen(a: Array, b: Array, what_: Callable, tries: int = 8, all: bool = false) -> int:
	var n := [0]
	for i in tries:
		_play(_army(a), _army(b), func(f: ConquestFight, what: Array[Array]) -> bool:
			for e in what:
				n[0] += 1 if what_.call(f, e) else 0
			return n[0] > 0 and not all, i)
	return n[0]


func _special() -> void:
	print("abilities of their own")
	var units := ConquestBook.units()
	var own := {}
	for d in units:
		own[d.ability.id] = true
	_check(own.size() == units.size(), "no two have the same (%d)" % own.size())
	_check(units.all(func(d: FigurineData) -> bool: return not d.ability.tags.is_empty() and d.ability.tags.all(func(t: StringName) -> bool: return ConquestLore.TAGS.has(t)) and ConquestSpells.has(d.ability.look) or d.ability.look in [&"arrow", &"bolt_shot", &"dragon"]), "each has a picture, and says what it is good for")
	_check(units.all(func(d: FigurineData) -> bool: return ConquestLore.partners(d).size() >= 3 and ConquestLore.counters(d).size() >= 3), "everybody has friends, and somebody who is bad for him")
	for z: Array in [[&"web", 3], [&"nothing", 0]]:
		_check((ConquestBook.zone(z[0]) != null) == (z[1] > 0), "ground: %s" % z[0])
	var use := func(id: String) -> Callable: return func(f: ConquestFight, e: Array) -> bool: return e[0] == "use" and String(f.units[e[1]].data.id) == id
	var line := [["foot_soldier", 3, 0], ["foot_soldier", 4, 0], ["foot_archer", 3, 2]]
	for t: Array in [["mercenary", 0, [["militia", 3, 0], ["militia", 5, 0]]], ["peasant_levy", 0, [["orc_warrior", 3, 0]]], ["swordsman", 0, line], ["goblin_spearman", 0, [["militia", 2, 0], ["militia", 3, 1], ["militia", 4, 0], ["scout", 5, 0]]], ["grave_knight", 0, [["orc_warrior", 3, 0], ["orc_warrior", 4, 0]]]]:
		_check(_seen([[t[0], 3, t[1]], ["shield_bearer", 4, 0]] if t[0] != "grave_knight" else [[t[0], 3, 0]], t[2], use.call(t[0])) > 0, "%s: at its moment" % ConquestBook.unit(StringName(t[0])).ability.display_name)
	_check(_seen([["watchman", 3, 1], ["foot_archer", 4, 2], ["battle_cleric", 3, 2]], [["bandit_rogue", 3, 0], ["bandit_rogue", 4, 0]], use.call("watchman")) > 0, "a watchman sees who jumps at his friends")
	_check(_seen([["royal_guard", 3, 1], ["foot_archer", 4, 2]], [["foot_archer", 3, 2], ["longbowman", 4, 2], ["foot_soldier", 3, 0]], func(_f: ConquestFight, e: Array) -> bool: return e[0] == "guarded" and int(e[1]) == 0) > 0, "a royal guard takes the arrow for him")
	_check(_seen([["stone_golem", 3, 0], ["shield_bearer", 4, 0]], line, func(_f: ConquestFight, e: Array) -> bool: return e[0] == "push") > 0, "a golem throws them back")
	_check(_seen([["goblin_trickster", 3, 1]], [["foot_soldier", 3, 0], ["foot_soldier", 4, 0]], func(f: ConquestFight, e: Array) -> bool: return e[0] == "called" and f.units[e[1]].data.id == &"called_doll") > 0, "a trickster leaves a doll")
	_check(_seen([["wraith", 3, 0]], [["foot_soldier", 3, 0], ["foot_soldier", 4, 0], ["foot_soldier", 2, 0]], func(f: ConquestFight, e: Array) -> bool: return e[0] == "leap" and ConquestHex.gap(e[2], e[3]) >= 2) > 0, "a wraith goes right through them")
	_check(_seen([["crownless_king", 3, 1], ["militia", 3, 0], ["militia", 4, 0], ["militia", 2, 0], ["foot_archer", 3, 2]], [["orc_warrior", 3, 0], ["orc_warrior", 4, 0], ["orc_warrior", 2, 0]], use.call("crownless_king"), 6, true) in range(1, 7), "the king calls them together once, no more")
	_check(_seen([["bone_sovereign", 3, 2], ["militia", 3, 0], ["militia", 4, 0], ["militia", 5, 0]], [["orc_warrior", 3, 0], ["orc_warrior", 4, 0]], func(_f: ConquestFight, e: Array) -> bool: return e[0] == "rise") > 0, "a sovereign raises the fallen")
	var f: ConquestFight = ConquestFight.between(_army([["bone_sovereign", 3, 2], ["militia", 3, 0]]), _army([["grave_digger", 3, 0]]), 1)
	var man := f.units[1]
	ConquestStatus.give(f, man, &"laid", 5.0, 0.0, f.units[2])
	f.hurt(f.units[2], man, 99999, &"blunt")
	f.step()
	_check(not man.alive and f.fallen(0).is_empty() and not f.units[0].risen, "whom a grave digger has struck stays down")
	f = ConquestFight.between(_army([["militia", 3, 0], ["shield_bearer", 0, 0]]), _army([["siege_brute", 3, 0]]), 1)
	man = f.units[0]
	f.hurt(f.units[2], man, 99999, &"blunt")
	f.step()
	_check(f.raise(man, 40) and man.alive and man.health < man.most / 2, "raised, and weaker")
	f.hurt(f.units[2], man, 99999, &"blunt")
	f.step()
	_check(not man.alive and not f.raise(man, 40) and f.fallen(0).is_empty(), "but only once")
	f = ConquestFight.between(_army([["witch_hunter", 3, 2]]), _army([["royal_guard", 3, 0]]), 1)
	var g := f.units[1]
	g.shield = 5000
	ConquestStatus.give(f, g, &"might", 5.0, 0.3, g)
	ConquestStatus.purge(f, g)
	_check(g.shield == 0 and not g.has(&"might"), "a witch hunter breaks shields and good magic")
	ConquestStatus.give(f, g, &"stun", 2.0)
	ConquestStatus.give(f, g, &"weak", 2.0, 0.2)
	_check(ConquestStatus.cleanse(f, g) == 2 and not g.is_held() and g.has(&"steady"), "a draught takes away what is bad")
	# nobody is thrown about, or held, for ever
	var was := g.cell
	_check(f.shove(g, g.cell + Vector2i(0, 1), 1, true) and g.cell != was and not f.shove(g, g.cell + Vector2i(0, 1), 1, true), "pushed once, he stands firm")
	for state: StringName in ConquestStatus.FREE_AFTER:
		g.states.clear()
		ConquestStatus.give(f, g, state, 1.0, 0.0, f.units[0])
		ConquestStatus.end(f, g, state)
		_check(not ConquestStatus.give(f, g, state, 1.0, 0.0, f.units[0]), "%s: not twice in a row" % state)
	g.states.clear()
	for i in 3:
		ConquestStatus.give(f, g, &"chill", 4.0, 0.2, f.units[0])
	_check(g.has(&"freeze"), "three times cold: frozen")
	var worst := 0.0
	var longest := 0.0
	var backs := 0
	for i in 40:
		var res := ConquestMatch.between_two(ConquestRecruiter.army(i, ConquestBook.rules(), {"controller": 14.0, "monster": 3.0}), ConquestRecruiter.army(i + 50, ConquestBook.rules(), {"undead": 8.0, "summoner": 5.0}), i)
		longest = maxf(longest, res.seconds)
		var up := 0
		for u in res.units:
			worst = maxf(worst, float(u["held"]) / maxf(float(u["lived"]), 8.0))
			up += 1 if u["risen"] else 0
		backs = maxi(backs, up)
	_check(worst < 0.6, "nobody is held most of a fight, even by many controllers (%d%% at the worst)" % roundi(worst * 100))
	_check(longest <= ConquestBook.rules().time_limit + 0.1 and backs <= 9, "and no fight goes on for ever (%d s, %d got up at most)" % [roundi(longest), backs])
	var drunk := _seen([["blood_reaver", 3, 0]], [["shield_bearer", 3, 0], ["shield_bearer", 4, 0]], func(_f: ConquestFight, e: Array) -> bool: return e[0] == "heal" and e[1] == 0, 2, true)
	_check(drunk > 1, "a blood reaver lives on what he hits (%d)" % drunk)
	var struck := {}
	_play(_army([["thunder_shaman", 3, 2], ["shield_bearer", 3, 0], ["shield_bearer", 4, 0]]), _army([["militia", 3, 0], ["militia", 4, 0], ["militia", 5, 0]]), func(_f: ConquestFight, what: Array[Array]) -> bool:
		for e in what:
			if e[0] == "use" and e[1] == 0:
				struck["on"] = true
			elif e[0] == "hurt" and e[4] == 0 and struck.has("on") and e[5] == "shock":
				struck[e[1]] = true
		return struck.size() > 3)
	_check(struck.size() > 2, "lightning jumps from one to the next (%d)" % (struck.size() - 1))
	var blows := []
	for share: int in [100, 25]:
		f = ConquestFight.between(_army([["royal_executioner", 3, 0]]), _army([["elder_treant", 3, 0]]), 1)
		f.units[1].health = f.units[1].most * share / 100
		f.deliver(f.units[0], f.units[0].ability.effects, 1, f.units[1].cell, 0, 0, 0)
		for k in 3:
			for e in f.step():
				if e[0] == "hurt" and e[1] == 1:
					blows.append(e[2])
	_check(blows.size() >= 2 and blows[1] > blows[0], "the executioner hits the dying harder %s" % [blows])
	f = ConquestFight.between(_army([["axeman", 3, 0]]), _army([["shield_bearer", 3, 0]]), 1)
	var h := f.units[1].health
	f.hurt(f.units[0], f.units[1], 1000, &"slash")
	var first := h - f.units[1].health
	ConquestStatus.give(f, f.units[1], &"broken", 5.0, 2.0, f.units[0])
	h = f.units[1].health
	f.hurt(f.units[0], f.units[1], 1000, &"slash")
	_check(h - f.units[1].health > first, "broken armor stops less")
	_check(ConquestBook.units().all(func(d: FigurineData) -> bool: return d.cost == ConquestBook.rules().rarity_cost[d.rarity] or d.own_cost > 0), "points by rarity")
	_check(ConquestBook.units().all(func(d: FigurineData) -> bool: return d.display_name != "" and d.lore != "" and d.words != "" and d.ability != null and d.ability.words != "" and not d.factions().is_empty() and d.strengths() != "" and d.weaknesses() != ""), "every one has a name, a story, an ability, a people, strengths and weaknesses")


## The 36 that came later: each thing they can do, one by one.
func _more() -> void:
	print("the newer ones")
	var units := ConquestBook.units()
	var by := range(6).map(func(r: int) -> int: return units.filter(func(d: FigurineData) -> bool: return d.rarity == r).size())
	_check(units.size() >= 120 and by[0] >= 27 and by[5] >= 7, "%d figurines %s" % [units.size(), by])
	for p: StringName in FigurineData.FACTIONS:
		var cheap := units.filter(func(d: FigurineData) -> bool: return p in d.factions() and d.rarity <= FigurineData.Rarity.RARE)
		_check(cheap.size() >= 2, "%s: its first bonus needs nobody dear (%d up to rare)" % [p, cheap.size()])
	var fight := func(a: Array, b: Array) -> ConquestFight: return ConquestFight.between(_army(a), _army(b), 1)
	var after := func(f: ConquestFight, n: int) -> Array:
		var out := []
		for i in n:
			out.append_array(f.step())
		return out
	# walls
	var f: ConquestFight = fight.call([["skeletal_pikeman", 3, 0]], [["foot_soldier", 3, 0], ["foot_archer", 0, 2]])
	var u := f.units[0]
	var foe := f.units[1]
	var tile: Vector2i = f.nav.ways(u.cell, foe.cell, 0)[0]
	f.zones.lay(f, &"pikes", u, tile, 0, 60)
	_check(f.nav.is_free(tile, 0) and not f.nav.is_free(tile, 1) and f.nav.is_free(tile), "a wall keeps the enemies off, not the friends")
	f.zones.cut_down(f, 1, tile, 1)
	_check(f.nav.is_free(tile, 1) and f.zones.list.is_empty(), "an axe cuts it down")
	f.zones.lay(f, &"pikes", u, tile, 0, 3)
	after.call(f, 4)
	_check(not f.nav.is_shut(tile, 1), "and it goes by itself")
	var shut_in := 0
	var walls := 0
	for i in 30:
		f = ConquestFight.between(ConquestRecruiter.army(i, ConquestBook.rules(), {"thorn_matriarch": 60.0, "skeletal_pikeman": 60.0, "the_nameless_colossus": 60.0, "bone_servant": 20.0}), ConquestRecruiter.army(i + 90, ConquestBook.rules(), {"warrior": 9.0}), i)
		while not f.over:
			var had := {}
			for e in f.units:
				had[e.id] = e.alive and ConquestAbilities._has_way(f, e)
			var laid := f.step().filter(func(e: Array) -> bool: return e[0] == "zone" and e[2] in ["hedge", "pikes", "pillar"])
			walls += laid.size()
			if not laid.is_empty() and not f.events.any(func(e: Array) -> bool: return e[0] in ["move", "leap", "called", "rise", "push", "up"]): # (else a friend may have taken the last free tile in the same moment)
				for e in f.units:
					if had.get(e.id, false) and e.alive and not ConquestAbilities._has_way(f, e) and _alone_by_walls(f, e):
						shut_in += 1
	_check(walls > 40 and shut_in == 0, "walls alone never shut anybody in (%d walls, %d shut in)" % [walls, shut_in])
	# fire and poison, fire and the burning hand, cold and a heavy hit
	f = fight.call([["goblin_alchemist", 3, 2], ["fire_acolyte", 4, 2]], [["shield_bearer", 3, 0]])
	f.zones.lay(f, &"acid", f.units[0], f.units[2].cell, 1, 80)
	f.zones.lay(f, &"fire", f.units[1], f.units[2].cell, 1, 80)
	_check(f.zones.list.any(func(z: ConquestZones.Zone) -> bool: return z.data.id == &"cloud") and not f.zones.list.any(func(z: ConquestZones.Zone) -> bool: return z.data.id == &"acid"), "fire and acid: a hot cloud")
	f = fight.call([["ember_monk", 3, 0]], [["shield_bearer", 3, 0], ["shield_bearer", 4, 0]])
	ConquestStatus.give(f, f.units[1], &"ember", 6.0, 1.5, f.units[0])
	var health := f.units[2].health
	f.hurt(f.units[0], f.units[1], f.units[0].damage * 3, &"fire")
	_check(f.units[2].health < health and not f.units[1].has(&"ember"), "the burning mark bursts, and it hurts who stands beside")
	f = fight.call([["siege_brute", 3, 0]], [["ironclad_guardian", 3, 0]])
	var plain := f.hurt(f.units[0], f.units[1], f.units[1].most / 5, &"blunt")
	ConquestStatus.give(f, f.units[1], &"chill", 5.0, 0.3, f.units[0])
	_check(f.hurt(f.units[0], f.units[1], f.units[1].most / 5, &"blunt") > plain, "a heavy hit cracks who is very cold")
	f = fight.call([["trapper", 3, 2]], [["light_cavalry", 3, 0], ["foot_soldier", 5, 0]])
	for k in [1, 2]:
		f.zones.lay(f, &"roots", f.units[0], f.units[k].cell, 0, 40)
		f.zones._work(f, f.zones.list[-1])
	_check(f.units[1].states.get(&"root", [0])[0] < f.units[2].states.get(&"root", [0])[0], "quick feet get out of bad ground sooner")
	# magic and steel
	f = fight.call([["stone_scribe", 3, 2], ["militia", 3, 0]], [["fire_acolyte", 3, 2]])
	var got := [f.hurt(f.units[2], f.units[1], 1000, &"fire"), f.hurt(f.units[2], f.units[1], 1000, &"slash")]
	ConquestStatus.give(f, f.units[1], &"runed", 5.0, 0.5, f.units[0])
	_check(f.hurt(f.units[2], f.units[1], 1000, &"fire") < got[0] and f.hurt(f.units[2], f.units[1], 1000, &"slash") == got[1], "a rune stops magic, not steel")
	f.units[1].rune = 3000
	health = f.units[1].health
	f.hurt(f.units[2], f.units[1], 800, &"slash")
	_check(f.units[1].rune == 3000 and f.units[1].health < health, "a relic's shield, too")
	# held, thrown, scared
	f = fight.call([["royal_standard_bearer", 3, 0]], [["siege_brute", 3, 0]])
	u = f.units[0]
	ConquestStatus.give(f, u, &"defiant", 5.0, 0.0, u)
	ConquestStatus.give(f, u, &"stun", 2.0, 0.0, f.units[1])
	_check(int(u.states[&"stun"][0]) <= f.ticks(1.0) and not f.shove(u, f.units[1].cell, 1, true), "at the king's banner nobody is thrown, or held for long")
	ConquestStatus.give(f, u, &"clear", 5.0, 0.0, u)
	_check(not ConquestStatus.give(f, u, &"blind", 3.0, 0.5, f.units[1]) and not ConquestStatus.give(f, u, &"taunt", 3.0, 0.0, f.units[1]), "by candle light nobody is blinded or lured")
	# pain that somebody else carries, a hit turned round
	f = fight.call([["cursed_pilgrim", 3, 2], ["militia", 3, 0]], [["siege_brute", 3, 0]])
	plain = f.hurt(f.units[2], f.units[1], 800, &"blunt")
	health = f.units[0].health
	ConquestStatus.give(f, f.units[1], &"burden", 5.0, 0.45, f.units[0])
	_check(f.hurt(f.units[2], f.units[1], 800, &"blunt") < plain and f.units[0].health < health, "a pilgrim carries a part of it")
	f.units[0].health = f.units[0].most / 10
	health = f.units[0].health
	f.hurt(f.units[2], f.units[1], 800, &"blunt")
	_check(f.units[0].health == health, "but not when he is nearly dead himself")
	# the fallen
	f = fight.call([["the_bone_colossus", 3, 0], ["militia", 3, 1], ["militia", 4, 1], ["foot_archer", 4, 2]], [["siege_brute", 3, 0]])
	f.units[1].health = 0
	f.units[2].health = 0
	f.units[2].states[&"laid"] = [99, 0, 4]
	f.step()
	_check(ConquestAbilities.bones_near(f, f.units[0], 3).size() == 1, "whom a grave digger has laid to rest is left in peace")
	ConquestAbilities._use_bones(f, f.units[0], f.units[4], f.units[0].ability)
	f.units[0].waited = 999
	ConquestAbilities._use_bones(f, f.units[0], f.units[4], f.units[0].ability)
	_check(f.units[1].eaten and f.fallen(0).is_empty() and not f.raise(f.units[1], 50) and f.units[0].has(&"bones") and ConquestAbilities.bones_near(f, f.units[0], 3).is_empty(), "bones are used once, and then nobody gets up from them")
	for i in 9:
		ConquestStatus.give(f, f.units[0], &"bones", 5.0, 0.12, f.units[0])
	_check(f.units[0].strength_of(&"bones") <= 48, "his armor of bones has an end (%d%%)" % f.units[0].strength_of(&"bones"))
	# copies and machines
	f = fight.call([["mirror_witch", 3, 2], ["foot_archer", 4, 2]], [["foot_soldier", 3, 0], ["foot_soldier", 4, 0]])
	var c := f.copy_of(f.units[1], Vector2i(5, 5), 0, 1.0, 40)
	_check(c.illusion and c.ability == null and c.most < f.units[1].most and f.left_of(0) == 2, "a false copy is weak, and doesn't count")
	after.call(f, f.ticks(1.2))
	_check(not c.alive, "and gone after a moment")
	f = fight.call([["goblin_war_engineer", 3, 2]], [["foot_soldier", 3, 0]])
	var b := f.call_in(ConquestBook.unit(&"called_ballista"), 0, Vector2i(5, 6), 0, 60.0)
	var stood := b.cell
	f.hurt(f.units[1], f.units[0], 999999, &"slash")
	after.call(f, 40)
	_check(f.over and f.winner == 1 and b.cell == stood, "a ballista alone wins nothing, and does not walk")
	# under the ground
	f = fight.call([["the_blackwood_wyrm", 3, 0]], [["shield_bearer", 3, 0], ["shield_bearer", 4, 0], ["foot_archer", 4, 2]])
	u = f.units[0]
	u.energy = u.energy_max
	u.target = 1
	var said := {}
	for i in 200:
		for e in f.step():
			if e[0] == "under" and not said.has("under"):
				said["under"] = f.tick
				health = u.health
				f.hurt(f.units[1], u, 5000, &"blunt")
				said["safe"] = u.health == health and not f.shove(u, f.units[1].cell, 1, true)
			elif e[0] == "zone" and e[2] == "tremor" and not said.has("seen"):
				said["seen"] = f.tick
			elif e[0] == "up" and not said.has("up"):
				said["up"] = f.tick
	_check(said.get("safe", false) and said.has("up") and int(said["up"]) - int(said["seen"]) >= f.ticks(1.0), "the wyrm: nobody can hit it down there, and everybody sees a second before where it will come up")
	f = fight.call([["the_blackwood_wyrm", 3, 0]], [["shield_bearer", 3, 0]])
	f.units[0].energy = f.units[0].energy_max
	f.units[0].target = 1
	ConquestAbilities.use(f, f.units[0])
	ConquestStatus.give(f, f.units[0], &"stun", 3.0, 0.0, f.units[1])
	_check((after.call(f, 30) as Array).all(func(e: Array) -> bool: return e[0] != "under"), "and who stuns it in time stops it")
	# moving ground, traps, those who go on when friends fall
	f = fight.call([["white_stag", 0, 2], ["militia", 6, 0]], [["foot_soldier", 6, 0]])
	f.units[1].health /= 3
	f.zones.lay(f, &"sanctuary", f.units[0], f.units[0].cell, 1, 140)
	var from := f.zones.list[0].tile
	after.call(f, 60)
	_check(f.zones.list.any(func(z: ConquestZones.Zone) -> bool: return z.data.id == &"sanctuary" and f.nav.gap(z.tile, f.units[1].cell) < f.nav.gap(from, f.units[1].cell)), "holy ground walks to who is hurt")
	_check(_seen([["goblin_sapper", 3, 2], ["shield_bearer", 3, 0]], [["foot_soldier", 3, 0], ["foot_soldier", 4, 0], ["foot_soldier", 2, 0]], func(_f: ConquestFight, e: Array) -> bool: return e[0] == "fell_down" and e[2] == "charge") > 0, "a buried charge goes off")
	_check(_seen([["the_last_marshal", 3, 1], ["militia", 1, 0], ["militia", 4, 0], ["militia", 6, 0], ["foot_archer", 3, 2]], [["orc_warrior", 3, 0], ["orc_warrior", 4, 0], ["orc_warrior", 2, 0]], func(g: ConquestFight, e: Array) -> bool: return e[0] == "use" and g.units[e[1]].data.id == &"the_last_marshal", 6, true) in range(1, 7), "the last marshal calls them once, no more")
	for t: Array in [["the_weeping_witch", 4], ["the_bone_colossus", 4]]:
		_check(ConquestBook.unit(StringName(t[0])).ability.most_uses == t[1], "%s: %d times at most" % [t[0], t[1]])
	_check(units.all(func(d: FigurineData) -> bool: return d.ability.cooldown >= 0.5), "nothing without a pause")


## Is he shut in by walls, not only by those who stand round him?
func _alone_by_walls(f: ConquestFight, e: ConquestUnit) -> bool:
	return f.nav.ways(e.cell, e.cell, e.side).any(func(c: Vector2i) -> bool: return f.nav.is_free(c)) and not f.nav.ways(e.cell, e.cell, e.side).any(func(c: Vector2i) -> bool: return f.nav.is_free(c, e.side))


## Every people and every class does something of its own, and it shows.
func _powers() -> void:
	print("what they do together")
	var foes := ConquestRecruiter.army(77, ConquestBook.rules(), {}, {}, 3)
	for s in ConquestBook.synergies():
		if s.kind == FigurineSynergy.Kind.FORMATION:
			continue
		foes = ConquestRecruiter.army(77, ConquestBook.rules(), {"assassin": 9.0, "cavalry": 4.0} if s.id == &"spearman" else ({"archer": 9.0, "healer": 5.0} if s.id == &"assassin" else {}), {}, 3)
		_check(s.powers.size() == s.steps.size() and s.step_words.size() == s.steps.size() and s.plan != "" and ConquestSpells.BONDS.has(s.id), "%s: a power and words for each step" % s.display_name)
		for step in s.steps.size():
			var who := ConquestBook.units().filter(func(d: FigurineData) -> bool: return s.key in d.factions() if s.kind == FigurineSynergy.Kind.FACTION else d.role_name().to_lower() == String(s.key))
			_check(who.size() >= s.steps[step], "%d of them can be had (%d)" % [s.steps[step], who.size()])
			var a := ConquestArmy.new()
			for i in s.steps[step]:
				a.units.append({"id": who[i].id, "cell": Vector2i(1 + i % 6, 2 if ConquestRecruiter.behind(who[i]) else i / 6)})
			for x: Array in [[&"shield_bearer", 0], [&"foot_soldier", 7], [&"shield_captain", 3], [&"longbowman", 19], [&"battle_cleric", 20]]: # (others stand with them, or they fall too soon)
				var at := Vector2i(int(x[1]) % 8, int(x[1]) / 8)
				if a.units.size() < 12 and a.at(at) < 0 and a.count_of(x[0]) == 0:
					a.units.append({"id": x[0], "cell": at})
			var shown := 0
			var hits := 0
			for i in 6:
				var f := ConquestFight.between(a, foes, i)
				while not f.over:
					for e in f.step():
						shown += 1 if e[0] == "power" and e[2] == String(s.id) and int(e[1]) == 0 else 0
						hits += 1 if e[0] in ["guarded", "soul"] or (e[0] == "hurt" and s.id == &"kingdom") or (e[0] == "called" and s.id == &"summoner") else 0
			_check(shown > 0 or hits > 0, "  %d of them: it shows (%d times in 6 fights)" % [s.steps[step], shown])
	# each in its own way
	var f := ConquestFight.between(_army([["militia", 3, 0], ["foot_soldier", 4, 0]]), _army([["siege_brute", 3, 0]]), 1)
	var had := f.units[1].health
	f.hurt(f.units[2], f.units[0], 4000, &"blunt")
	_check(f.units[1].health < had, "Kingdom: the one beside him takes a part of the hit")
	f = ConquestFight.between(_army([["frost_knight", 3, 0], ["fire_acolyte", 3, 2]]), _army([["shield_bearer", 3, 0], ["shield_bearer", 4, 0]]), 1)
	ConquestStatus.give(f, f.units[2], &"chill", 5.0, 0.3, f.units[0])
	f.powers.struck(f.units[1], f.units[2], 100, true)
	_check(f.events.any(func(e: Array) -> bool: return e[0] == "react" and e[1] == "steam") and not f.units[2].has(&"chill"), "Elemental: fire on ice makes steam")
	f = ConquestFight.between(_army([["mercenary", 3, 0], ["bandit_rogue", 4, 1]]), _army([["shield_bearer", 3, 0]]), 1)
	var plain := f.powers.weigh(f.units[0], f.units[2], 1000)
	f.units[0].health = f.units[0].most / 3
	var before := f.units[0].health
	_check(f.powers.weigh(f.units[0], f.units[2], 1000) > plain and f.units[0].health < before, "Forsaken: harder when hurt, and it costs them blood")
	f = ConquestFight.between(_army([["scout", 3, 0], ["bandit_rogue", 4, 0]]), _army([["foot_archer", 3, 2], ["foot_archer", 5, 2], ["shield_bearer", 0, 0]]), 1)
	f.units[2].slain_by = 0
	f.units[2].health = 0
	f.step()
	_check(f.units[0].has(&"hidden") and f.units[0].target == 3, "Assassins: after a kill, on to the next")
	f = ConquestFight.between(_army([["stone_golem", 3, 0], ["ancient_huntress", 3, 2]]), _army([["shield_bearer", 3, 0]]), 1)
	f.powers._mem[0][&"relic"] = 400
	_check(f.powers.used(f.units[0]) > 100 and f.powers.used(f.units[0]) == 100, "Ancient: a full relic makes one ability stronger, once")
	var goblins := _army([["goblin_grunt", 2, 0], ["goblin_archer", 3, 2], ["goblin_spearman", 3, 0], ["orc_warrior", 4, 0], ["drummer", 4, 1], ["goblin_trickster", 5, 1], ["goblin_warlord", 5, 0]])
	var came := 0
	for i in 8:
		var g := ConquestFight.between(goblins, _army([["militia", 2, 0], ["militia", 3, 0], ["militia", 4, 0], ["scout", 5, 0], ["scout", 1, 0], ["slinger", 3, 2], ["slinger", 4, 2], ["foot_archer", 5, 2]]), i)
		g.run()
		came = maxi(came, g.units.filter(func(u: ConquestUnit) -> bool: return u.called and u.data.id == &"goblin_grunt").size())
	_check(came > 0 and came <= 3, "Goblins: more come running, three at most (%d)" % came)


## Each people is good against two others, and two are good against it; a mixed army has no weak side.
func _wheel() -> void:
	print("the wheel")
	var peoples := ConquestBook.synergies().filter(func(s: FigurineSynergy) -> bool: return s.kind == FigurineSynergy.Kind.FACTION)
	_check(peoples.all(func(s: FigurineSynergy) -> bool: return s.beats.size() == 2 and s.beats_why.size() == 2 and ConquestBook.hunters(s.key).size() == 2 and not s.beats.any(func(p: StringName) -> bool: return s.key in ConquestBook.synergy(p).beats)), "every people beats two and fears two others")
	var f := ConquestFight.between(_army([["town_sentry", 3, 0], ["militia", 4, 0]]), _army([["goblin_grunt", 3, 0], ["orc_warrior", 4, 0]]), 1)
	f.powers.struck(f.units[0], f.units[2], 100, true)
	_check(f.events.any(func(e: Array) -> bool: return e[0] == "counter") and f.units[0].shield > 0, "Kingdom against goblins: they close their shields")
	var free := [["goblin_grunt", 2, 0], ["orc_warrior", 3, 0], ["militia", 4, 0], ["wolf", 5, 0], ["bone_servant", 6, 0], ["ember_monk", 1, 0]]
	var has := func(a: Array) -> int:
		for b in ConquestSynergies.of(_army(a)):
			if b["synergy"].id == &"free_company":
				return b["step"]
		return -1
	_check(has.call(free) == 0 and has.call(free + [["drummer", 3, 1], ["goblin_netter", 4, 1]]) == -1 and has.call(free.slice(0, 4)) == -1, "a free company: five peoples, and no more than three of one")
	f = ConquestFight.between(_army([["town_sentry", 3, 0], ["militia", 4, 0]]), _army(free), 1)
	_check(range(2, f.units.size()).all(func(i: int) -> bool: return f.powers.edge(f.units[0], f.units[i]) == 0), "nobody is prepared for it")
	var won := {}
	for pair: Array in [["kingdom", "goblinkin"], ["elemental", "woodland"], ["wildfolk", "ancient"], ["forsaken", "wildfolk"]]:
		won[pair[0]] = 0
		for i in 30:
			var a := ConquestRecruiter.army(i * 13 + 5, ConquestBook.rules(), {pair[0]: 60.0}, {}, 3)
			var b := ConquestRecruiter.army(i * 17 + 9, ConquestBook.rules(), {pair[1]: 60.0}, {}, 3)
			won[pair[0]] += 1 if ConquestMatch.between_two(a, b, i).winner == 0 else 0
	_check(won.values().all(func(n: int) -> bool: return n >= 14 and n <= 28), "and it shows, but nothing is sure (of 30: %s)" % won)


## The book's little shows: what they are about must happen before they begin again.
## Every figurine has cloth to be painted, in every frame and on the board of wood, and every player a colour of his own.
func _team_colours() -> void:
	var bare: Array[String] = []
	for d in ConquestBook.units():
		var path := "res://assets/art/conquest/%s_team.png" % d.id
		var img := (load(path) as Texture2D).get_image() if ResourceLoader.exists(path) else null
		if img == null or img.get_width() != 17 * 60 + 40:
			bare.append(String(d.id))
			continue
		for i in 17:
			if img.get_region(Rect2i(i * 60, 0, 60, 40)).get_used_rect().get_area() < 8:
				bare.append("%s %d" % [d.id, i])
	_check(bare.is_empty(), "every figurine wears his side's colour in every frame (%s)" % str(bare))
	for mode: int in [ConquestBook.Mode.DUEL, ConquestBook.Mode.TEAMS, ConquestBook.Mode.THREE, ConquestBook.Mode.FOUR]:
		var inks := ConquestBoardView.palette(ConquestBook.rules_for(mode), 0).map(func(c: Color) -> Color: return ConquestBoardView.dyed(c))
		var apart := true
		for i in inks.size():
			for j in i:
				var turn := absf(inks[i].h - inks[j].h)
				apart = apart and minf(turn, 1.0 - turn) > 0.07
		_check(apart, "mode %d: the players' colours are far apart" % mode)


func _shows() -> void:
	print("shown in the book")
	var demo := ConquestDemo.new()
	var steps := int((ConquestDemo.LASTS - 0.4) * ConquestDemo.rules().ticks_per_second * 0.75)
	var dull: Array[String] = []
	for d in ConquestBook.units():
		if d.ability.aim in [FigurineAbility.Aim.ON_HIT, FigurineAbility.Aim.BESIDE, FigurineAbility.Aim.MOMENTUM, FigurineAbility.Aim.BRACE]:
			continue
		var seen := 0
		for k in 3:
			demo._seed = 3 + k
			demo._ability(d)
			for i in steps:
				if not demo.fight.over and demo.fight.step().any(func(e: Array) -> bool: return e[0] == "use" and int(e[1]) == 0):
					seen += 1
					break
		if seen < 2:
			dull.append("%s %d" % [d.id, seen])
	_check(dull.is_empty(), "every ability is really seen %s" % [dull])
	dull.clear()
	for s in ConquestBook.synergies():
		if s.kind == FigurineSynergy.Kind.FORMATION:
			continue
		var seen := 0
		for k in 3:
			demo._seed = 3 + k
			demo._bonus(s)
			for i in steps:
				if not demo.fight.over and demo.fight.step().any(func(e: Array) -> bool: return e[0] in ["power"] and e[2] == String(s.id) and int(e[1]) == 0 or e[0] == "hurt" and s.id == &"kingdom"):
					seen += 1
					break
		if seen < 2:
			dull.append("%s %d" % [s.id, seen])
	_check(dull.is_empty(), "and every bonus %s" % [dull])


## The card beside the board: whatever it says, its words stay on the parchment.
func _card_words() -> void:
	var page := Control.new()
	root.add_child(page)
	var over: Array = []
	page.draw.connect(func() -> void:
		var r := ConquestScreen.CARD
		for d in ConquestBook.units():
			if ConquestScreen.write_figurine(page, r, d) > r.end.y - 4.0:
				over.append(d.id)
		for s in ConquestBook.synergies():
			for at in range(-1, s.steps.size()):
				if ConquestScreen.write_bonus(page, r, s, at) > r.end.y - 4.0:
					over.append("%s %d" % [s.id, at])
		page.set_meta(&"drawn", true))
	for i in 10:
		await process_frame
		if page.has_meta(&"drawn"):
			break
	_check(page.has_meta(&"drawn") and over.is_empty(), "no words over the edge of the card %s" % [over])
	page.queue_free()


func _sorting() -> void:
	print("the box in order")
	var all := ConquestBook.units()
	var pairs := ConquestPairs.new(_army([["militia", 2, 0], ["goblin_grunt", 5, 0]]))
	var good := func(key: Callable) -> bool:
		var l := FigurineSort.sorted(all, pairs)
		return l.size() == all.size() and range(1, l.size()).all(func(i: int) -> bool: return key.call(l[i - 1]) <= key.call(l[i]))
	FigurineSort.by = FigurineSort.By.PEOPLE
	FigurineSort.choose(FigurineSort.By.POINTS)
	_check(good.call(func(d: FigurineData) -> int: return d.cost), "by points")
	FigurineSort.choose(FigurineSort.By.POINTS)
	_check(good.call(func(d: FigurineData) -> int: return -d.cost), "the same again: the dear ones first")
	FigurineSort.choose(FigurineSort.By.PEOPLE)
	_check(good.call(func(d: FigurineData) -> int: return FigurineData.FACTIONS.keys().find(d.faction)), "by people")
	FigurineSort.choose(FigurineSort.By.CLASS)
	_check(good.call(func(d: FigurineData) -> int: return d.role), "by class")
	FigurineSort.choose(FigurineSort.By.FITS)
	var first := FigurineSort.sorted(all, pairs)[0]
	_check(ConquestPairs.of_unit(first).any(func(s: FigurineSynergy) -> bool: return pairs.gain(first, s) == ConquestPairs.Gain.COMPLETES), "who brings a bonus now stands first (%s)" % first.display_name)
	FigurineSort.choose(FigurineSort.By.POINTS)


func _box() -> void:
	print("his box")
	var b := FigurineBox.fresh()
	var n := 0
	for id: StringName in b.owned:
		n += b.owned[id]
	_check(n == 12 and b.count(&"militia") == 3 and b.problems().is_empty() and b.army().units.size() == 12, "twelve to begin with, and an army that may play")
	_check(not b.give_starter() and b.count(&"militia") == 3, "once in a life")
	var had := b.owned.duplicate()
	b.lend(b.army())
	_check(int(b.spare()[&"militia"]) == 0 and not b.take(&"militia"), "those on the board can't stand on another, nor be sold")
	b.give_back()
	_check(b.owned == had and int(b.spare()[&"militia"]) == 3, "all come home, whoever won")
	var told := []
	b.gained.connect(func(id: StringName, k: int, how: StringName, new_: bool) -> void: told.append([id, k, how, new_]))
	b.add(&"wolf", 2, &"quest", 4)
	b.add(&"wolf", 1, &"chest", 5)
	b.add(&"no_such_thing", 1)
	_check(told == [[&"wolf", 2, &"quest", true], [&"wolf", 1, &"chest", false]] and b.count(&"wolf") == 3 and b.story[0]["how"] == &"chest", "whatever way he gets one, it goes the same way")
	b.toggle_favourite(&"wolf")
	b.new_army("Wolves  ", b.army())
	b.rename_army("My long long long long name")
	_check(b.armies.size() == 2 and b.chosen == 1 and String(b.armies[1]["name"]).length() <= 18, "a copy of an army, with a name")
	b.take(&"scout")
	_check(not b.problems().is_empty() and b.problems()[0] != "", "an army with a sold figurine in it can't play: %s" % b.problems()[0])
	var c := FigurineBox.new()
	c.load_state(JSON.parse_string(JSON.stringify(b.save_state())))
	_check(c.owned.size() == b.owned.size() and c.count(&"wolf") == 3 and c.favourites == b.favourites and c.armies.size() == 2 and c.chosen == 1 and c.army().to_data() == b.army().to_data() and c.count(&"militia") == 3 and c.story.size() == b.story.size(), "box, armies and favourites are saved, the free ones don't come again")
	var old := FigurineBox.new()
	old.load_state({})
	_check(old.count(&"militia") == 3 and old.problems().is_empty(), "somebody from an older game gets the free ones, too")
	var odd := FigurineBox.new()
	odd.load_state({"owned": {"gone_figurine": 4, "wolf": -3, "scout": 2}, "armies": [["Old", [["gone_figurine", 1, 1], ["scout", 2, 1]]]], "chosen": 9, "starter": true})
	_check(odd.owned.keys() == [&"scout"] and odd.army() != null, "a figurine that is no more does no harm")
	while b.new_army():
		pass
	_check(b.armies.size() == FigurineBox.MOST_ARMIES, "a dozen armies at most")
	while b.armies.size() > 1:
		b.delete_army()
	b.delete_army()
	_check(b.armies.size() == 1, "and there is always one")


## For testing every hunter has them all, but they are not his.
func _trial() -> void:
	print("all of them, for testing")
	ConquestBook.rules().all_figurines = true
	var b := FigurineBox.fresh()
	_check(ConquestBook.units().all(func(d: FigurineData) -> bool: return b.count(d.id) >= (1 if d.most_in_army == 1 else 3)), "a hunter has every figurine there is")
	b.set_army(_army([["hollow_king", 3, 1], ["dragon_warden", 3, 0], ["stone_golem", 4, 0]]))
	_check(b.problems().is_empty(), "and may play with them")
	_check(not b.take(&"hollow_king") and b.take(&"militia"), "but sell only his own")
	b.add(&"hollow_king", 1)
	_check(int(b.mine()[&"hollow_king"]) == 1 and b.count(&"hollow_king") == 2, "one he buys is his")
	var state: Dictionary = JSON.parse_string(JSON.stringify(b.save_state()))
	_check(int(state["owned"]["hollow_king"]) == 1 and int(state["owned"]["militia"]) == 2 and not state["owned"].has("dragon_warden") and not "dragon_warden" in state["seen"], "only his own are saved")
	var c := FigurineBox.new()
	c.load_state(state)
	_check(c.count(&"dragon_warden") == 1 and c.count(&"militia") == 3 and int(c.mine()[&"militia"]) == 2 and c.problems().is_empty(), "an older game gets them all, too")
	var his := FigurineBox.new()
	his.load_state(state, false)
	_check(his.count(&"dragon_warden") == 0, "the townsfolk have only theirs")
	ConquestBook.rules().all_figurines = false
	c.load_state(state)
	_check(c.count(&"dragon_warden") == 0 and c.count(&"hollow_king") == 1 and not c.problems().is_empty(), "switched off, everybody has what is his")


func _records() -> void:
	print("the book of matches")
	var r := ConquestRecords.new()
	r.note("me", "bart", 0, 20.0, 3)
	r.note("me", "bart", 0, 20.0, 3)
	r.note("bart", "me", 0, 30.0, 4)
	r.note("me", "bart", -1, 80.0, 5)
	var b := r.book("me")
	_check(b["n"] == 4 and b["won"] == 2 and b["lost"] == 1 and b["drawn"] == 1 and b["best"] == 2 and b["streak"] == 0 and b["first"] == 3 and r.win_rate("me") == 0.5, "won, lost, drawn, the best row")
	_check(int(r.against("bart", "me")["won"]) == 1 and int(r.against("me", "bart")["last"]) == 0 and r.rival("me") == "bart", "and against whom")
	for i in 40:
		r.note("me", "hob", i % 3 - 1, 10.0, 6)
	_check((r.book("me")["recent"] as Array).size() == ConquestRecords.RECENT and r.book("me")["n"] == 44, "it stays small")


func _skills() -> void:
	print("who plays well")
	var r := ConquestBook.rules()
	var box := {}
	for d in ConquestBook.units():
		if d.rarity <= FigurineData.Rarity.EPIC:
			box[d.id] = 2
	var wins := 0
	for i in 60:
		var a := ConquestRecruiter.army(i, r, {}, box, ConquestRecruiter.Skill.MASTER)
		if i < 12:
			_bad += ConquestDeployment.problems(a, r, box).size()
		wins += 1 if ConquestMatch.between_two(a, ConquestRecruiter.army(i + 300, r, {}, box, ConquestRecruiter.Skill.BEGINNER), i).winner == 0 else 0
	_check(wins >= 40, "a master beats a beginner with the same box (%d of 60)" % wins)
	wins = 0
	for k in 3:
		var tried := ConquestRecruiter.practised(5 + k * 1000, r, {}, box, 6)
		_bad += ConquestDeployment.problems(tried, r, box).size()
		for i in 20:
			wins += 1 if ConquestMatch.between_two(tried, ConquestRecruiter.army(i + 300, r, {}, box, ConquestRecruiter.Skill.EXPERIENCED), i).winner == 0 else 0
	_check(wins >= 33, "and practice helps (%d of 60 against the experienced)" % wins)
	var free := FigurineBox.fresh()
	wins = 0
	for i in 40:
		var his := ConquestRecruiter.army(i, r, {}, {&"militia": 3, &"spearman": 2, &"foot_archer": 2, &"wolf": 2, &"slinger": 2, &"axeman": 2, &"halberdier": 1, &"peasant_levy": 2, &"battle_cleric": 1, &"wild_boar": 2}, ConquestRecruiter.Skill.BEGINNER)
		wins += 1 if ConquestMatch.between_two(free.army(), his, i).winner == 0 else 0
	_check(wins >= 8, "the free army has a chance against a beginner (%d of 40)" % wins)
	var good := 0
	for i in 40:
		var commons := {}
		var kings := {}
		for d in ConquestBook.units():
			if d.rarity == FigurineData.Rarity.COMMON:
				commons[d.id] = 3
			elif d.rarity >= FigurineData.Rarity.LEGENDARY:
				kings[d.id] = 1
		good += 1 if ConquestMatch.between_two(ConquestRecruiter.army(i, r, {}, commons, 4), ConquestRecruiter.army(i, r, {}, kings, 0), i).winner == 0 else 0
	_check(good >= 11, "a good common army beats many a badly made legendary one (%d of 40)" % good)


func _pairs() -> void:
	print("who goes with whom")
	var p := ConquestPairs.new(_army([["militia", 2, 0], ["shield_bearer", 3, 0], ["goblin_grunt", 5, 0], ["dire_wolf", 6, 1]]))
	var by := {}
	for s in ConquestBook.synergies():
		by[s.id] = s
	var axeman := ConquestBook.unit(&"axeman")
	_check(ConquestPairs.of_unit(axeman).map(func(s: FigurineSynergy) -> StringName: return s.id) == [&"wildfolk", &"warrior"], "his people, then his class")
	_check(p.gain(axeman, by[&"wildfolk"]) == ConquestPairs.Gain.COMPLETES and p.gain(axeman, by[&"warrior"]) == ConquestPairs.Gain.ADDS, "one fills a step, the other counts on")
	_check(p.gain(ConquestBook.unit(&"militia"), by[&"kingdom"]) == ConquestPairs.Gain.NONE, "a second of the same brings nothing")
	_check(p.gain(ConquestBook.unit(&"bone_archer"), by[&"undead"]) == ConquestPairs.Gain.STARTS, "the first of a people")
	_check(p.good_spots(&"axeman", [Vector2i(4, 0), Vector2i(1, 0), Vector2i(0, 2)] as Array[Vector2i]) == [Vector2i(4, 0), Vector2i(1, 0)], "beside the others he makes a shield wall")
	var then := p.with(&"axeman", Vector2i(4, 0))
	_check(then.step_of(&"wildfolk") == 0 and then.step_of(&"shield_wall") == 0 and p.step_of(&"shield_wall") == -1 and p.army.units.size() == 4, "looking ahead changes nothing")
	_check(p.found.all(func(f: Dictionary) -> bool: return p.found.find(f) == 0 or int(p.found[p.found.find(f) - 1]["step"]) >= int(f["step"])), "those he has stand first")
	var units := ConquestBook.units()
	_check(units.all(func(d: FigurineData) -> bool: return ConquestPairs.of_unit(d).size() == d.factions().size() + 1) and ConquestBook.synergies().all(func(s: FigurineSynergy) -> bool: return s.id in FigurineArt.EMBLEMS), "every figurine and every bonus has its coats of arms")
	_check(units.all(func(d: FigurineData) -> bool: return ConquestSynergies.of(p.with(d.id).army).all(func(f: Dictionary) -> bool: return p.with(d.id).n_of((f["synergy"] as FigurineSynergy).id) == int(f["n"]))), "and it counts as the fight does")
