extends SceneTree
## Weighs Crown & Conquest (docs/conquest.md). Thousands of fights between armies put together by chance:
##   godot --headless --path . --script res://tools/conquest_balance.gd -- [fights] [tune] [short] [numbers]
## `tune` moves each figurine toward the middle of its rarity (never a whole rarity: look at `_rarities` for that) (tools/conquest_tuning.json; then run the data builder with `-- force`).
## `numbers` writes everything about every figurine, people and class to tools/conquest_report.md. Without either: the kinds of army against
## each other, one rarity against another, skill against skill, and the questions of who should beat whom (`_questions`).

const TUNING := "res://tools/conquest_tuning.json"
const VERSUS := "res://tools/conquest_wheel.json"
const WHEEL: Array[String] = ["forsaken", "goblinkin", "wildfolk", "ancient", "elemental", "undead", "woodland", "kingdom"] ## each is good against the next two
const REPORT := "res://docs/conquest_report.md"
const R := FigurineData.Role
const KINDS := { # what each kind of army likes
	"heavy front": {"guardian": 9.0, "warrior": 4.0, "healer": 2.0}, "ranged": {"archer": 12.0, "guardian": 5.0}, "assassins": {"assassin": 14.0, "warrior": 2.0},
	"cavalry": {"cavalry": 14.0, "warrior": 3.0, "archer": 2.0}, "healing": {"healer": 14.0, "guardian": 6.0, "support": 5.0}, "summoners": {"summoner": 20.0, "guardian": 5.0},
	"control": {"controller": 14.0, "guardian": 4.0, "archer": 2.0}, "monsters": {"monster": 12.0}, "spears": {"spearman": 12.0, "archer": 3.0}, "balanced": {},
}

var _out: Array = []


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var fights := int(args[0]) if args.size() > 0 else 1500
	ConquestBook.units()
	ConquestBook.synergies()
	for a in ConquestBook.units():
		for b in ConquestBook.units():
			ConquestLore.together(a, b) # (looked up from many threads later)
	if "wheel" in args:
		_wheel(fights, "tune" in args)
		quit()
		return
	if "archetypes" in args:
		_archetypes(fights, not "short" in args)
		quit()
		return
	if "counters" in args:
		_counterplay(fights)
		quit()
		return
	if "rarities" in args:
		_rarities()
		quit()
		return
	_singles(fights, "tune" in args, "numbers" in args)
	if not "tune" in args and not "numbers" in args:
		if not "short" in args:
			_rarities()
			_questions()
		_peoples()
		_kinds()
		if not "short" in args:
			_skills()
	quit()


## Plays them on all cores: jobs [[first, second, seed]] -> results in order.
func _run(jobs: Array) -> Array:
	_out = []
	_out.resize(jobs.size())
	var id := WorkerThreadPool.add_group_task(func(i: int) -> void:
		_out[i] = ConquestMatch.between_two(jobs[i][0], jobs[i][1], jobs[i][2]), jobs.size(), -1, true)
	WorkerThreadPool.wait_for_group_task_completion(id)
	return _out


func _singles(n: int, tune: bool, report: bool) -> void:
	var rules := ConquestBook.rules()
	var from := randi()
	var jobs := []
	for i in n: # every third army leans to one people, so that all bonuses are seen
		var lean := {String(FigurineData.FACTIONS.keys()[i % 8]): 6.0} if i % 3 == 0 else {}
		jobs.append([ConquestRecruiter.army(from + i * 7, rules, lean), ConquestRecruiter.army(from + i * 7 + 3, rules), i])
	var t := Time.get_ticks_msec()
	var results := _run(jobs)
	var took := Time.get_ticks_msec() - t
	var sums := {} # id -> {what: sum}
	var secs := 0.0
	var late := 0
	var draws := 0
	var add := func(id: String, key: String, x: float) -> void:
		if not sums.has(id):
			sums[id] = {}
		sums[id][key] = float(sums[id].get(key, 0.0)) + x
	for i in n:
		var r: ConquestResult = results[i]
		secs += r.seconds
		late += int(r.out_of_time)
		draws += int(r.winner < 0)
		for side in 2:
			var won := 1.0 if r.winner == side else (0.5 if r.winner < 0 else 0.0)
			for b in ConquestSynergies.of(jobs[i][side]):
				if int(b["step"]) >= 0:
					var key := "%s %d" % [b["synergy"].id, b["synergy"].steps[b["step"]]]
					add.call(key, "n", 1.0)
					add.call(key, "won", won)
		for u in r.units:
			var id := String(u["id"])
			add.call(id, "n", 1.0)
			add.call(id, "won", 1.0 if r.winner == u["side"] else (0.5 if r.winner < 0 else 0.0))
			for k: String in ["dealt", "taken", "healed", "saved", "uses", "held", "lived", "kills"]:
				add.call(id, k, float(u[k]))
			add.call(id, "risen", 1.0 if u["risen"] else 0.0)
	print("%d fights, %.1f s each, %d out of time, %d draws, %.0f ms a fight" % [n, secs / n, late, draws, took / float(n)])
	var tuned: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(TUNING)) if FileAccess.file_exists(TUNING) else {}
	for rarity in 6:
		var row := []
		var sum := 0.0
		var all := 0.0
		for d in ConquestBook.units():
			var id := String(d.id)
			if d.rarity == rarity and sums.has(id):
				row.append([sums[id]["won"] / sums[id]["n"], id, sums[id]["n"]])
				sum += sums[id]["won"]
				all += sums[id]["n"]
		row.sort()
		var mean := sum / maxf(all, 1.0)
		print("%s: mean %.2f, %s" % [FigurineData.RARITY_NAMES[rarity], mean, ", ".join(row.map(func(x: Array) -> String: return "%s %.2f" % [x[1], x[0]]))])
		if tune:
			for x: Array in row:
				var trust := clampf(x[2] / 250.0, 0.15, 1.0)
				tuned[String(x[1])] = snappedf(clampf(float(tuned.get(String(x[1]), 1.0)) * (1.0 + (mean - float(x[0])) * 0.9 * trust), 0.55, 1.8), 0.001)
	print("bonuses: ", ", ".join(ConquestBook.synergies().map(func(s: FigurineSynergy) -> String:
		var parts := []
		for k in s.steps:
			var key := "%s %d" % [s.id, k]
			parts.append("%.2f" % (sums[key]["won"] / sums[key]["n"]) if sums.has(key) and sums[key]["n"] >= 12 else "-")
		return "%s %s" % [s.id, "/".join(parts)])))
	if tune:
		var f := FileAccess.open(TUNING, FileAccess.WRITE)
		f.store_string(JSON.stringify(tuned, "\t", true) + "\n")
	if report:
		_report(n, secs / n, sums)


func _report(n: int, secs: float, sums: Dictionary) -> void:
	var f := FileAccess.open(REPORT, FileAccess.WRITE)
	f.store_line("# Crown & Conquest in numbers\n\n%d fights between armies put together by chance, %.1f s each on average. Written by `tools/conquest_balance.gd -- %d numbers`; for each figurine, per fight." % [n, secs, n])
	var head := "| | Won | Damage | Taken | Healed | Kept off others | Ability | Held (s) | Lived (s) | Kills | Got up | Damage a point |\n|---|---|---|---|---|---|---|---|---|---|---|---|"
	var line := func(name_: String, x: Dictionary, cost: float) -> String:
		var k: float = x["n"]
		return "| %s | %d%% | %d | %d | %d | %d | %.1f | %.1f | %.0f | %.1f | %d%% | %d |" % [name_, roundi(x["won"] / k * 100), x["dealt"] / k, x["taken"] / k, x["healed"] / k, x["saved"] / k, x["uses"] / k, x["held"] / k, x["lived"] / k, x["kills"] / k, roundi(x["risen"] / k * 100), (x["dealt"] + x["healed"] + x["saved"]) / k / maxf(cost, 1.0)]
	var join := func(who: Array) -> Dictionary:
		var out := {}
		for id: String in who:
			for key: String in sums.get(id, {}):
				out[key] = float(out.get(key, 0.0)) + float(sums[id][key])
		return out
	for group: Array in [["By rarity", FigurineData.RARITY_NAMES, func(d: FigurineData) -> Array: return [d.rarity_name()]], ["By people", FigurineData.FACTIONS.values(), func(d: FigurineData) -> Array: return d.factions().map(func(p: StringName) -> String: return FigurineData.FACTIONS[p])],
			["By class", FigurineData.ROLE_NAMES, func(d: FigurineData) -> Array: return [d.role_name()]]]:
		f.store_line("\n## %s\n\n%s" % [group[0], head])
		for g: String in group[1]:
			var who := []
			var cost := 0.0
			for d in ConquestBook.units():
				if g in group[2].call(d):
					who.append(String(d.id))
					cost += d.cost
			var x: Dictionary = join.call(who)
			if not x.is_empty():
				f.store_line(line.call(g, x, cost / who.size()))
	f.store_line("\n## Bonuses\n\n| | Reached | Won |\n|---|---|---|")
	for s in ConquestBook.synergies():
		for k in s.steps:
			var key := "%s %d" % [s.id, k]
			if sums.has(key):
				f.store_line("| %s (%d) | %d | %d%% |" % [s.display_name, k, sums[key]["n"], roundi(sums[key]["won"] / sums[key]["n"] * 100)])
	f.store_line("\n## Every figurine\n\n%s" % head)
	for d in ConquestBook.units():
		if sums.has(String(d.id)):
			f.store_line(line.call(d.display_name, sums[String(d.id)], d.cost))


func _versus(name_: String, a: Callable, b: Callable, n: int = 80) -> float:
	var jobs := []
	for i in n:
		jobs.append([a.call(i), b.call(i + 5000), i] if i % 2 == 0 else [b.call(i + 5000), a.call(i), i])
	var got := 0.0
	var results := _run(jobs)
	for i in n:
		var w: int = (results[i] as ConquestResult).winner
		got += 0.5 if w < 0 else (1.0 if w == i % 2 else 0.0)
	if name_ != "":
		print("  %s: %.2f" % [name_, got / n])
	return got / n


## Everybody may take only these rarities.
func _box(rarities: Array, n: int = 4) -> Dictionary:
	var out := {}
	for d in ConquestBook.units():
		if d.rarity in rarities:
			out[d.id] = n
	return out


func _rarities() -> void:
	print("one rarity against a mixed army of the same skill")
	var rules := ConquestBook.rules()
	var mixed := func(i: int) -> ConquestArmy: return ConquestRecruiter.army(i, rules)
	for rarity in 6:
		var box := _box([rarity])
		_versus("only " + FigurineData.RARITY_NAMES[rarity], func(i: int) -> ConquestArmy: return ConquestRecruiter.army(i, rules, {}, box), mixed)
	var common := _box([0])
	var high := _box([3, 4, 5])
	_versus("good common army against a badly placed legendary one", func(i: int) -> ConquestArmy: return ConquestRecruiter.army(i, rules, {}, common, 5), func(i: int) -> ConquestArmy: return ConquestRecruiter.army(i, rules, {}, high, 0))
	_versus("good common army against a good legendary one", func(i: int) -> ConquestArmy: return ConquestRecruiter.army(i, rules, {}, common, 5), func(i: int) -> ConquestArmy: return ConquestRecruiter.army(i, rules, {}, high, 5))


## An army that likes something, and may only take what `box` says.
func _likes(taste: Dictionary, box: Dictionary = {}) -> Callable:
	return func(i: int) -> ConquestArmy: return ConquestRecruiter.army(i * 13 + 7, ConquestBook.rules(), taste, box, 3)


func _questions() -> void:
	print("who should beat whom (more than half: the first one does)")
	_versus("spears against cavalry", _likes(KINDS["spears"]), _likes(KINDS["cavalry"]))
	_versus("bare archers against assassins", _likes({"archer": 40.0}), _likes(KINDS["assassins"]))
	_versus("one people against a mixed army", func(i: int) -> ConquestArmy: return ConquestRecruiter.army(i, ConquestBook.rules(), {String(FigurineData.FACTIONS.keys()[i % 8]): 30.0}, {}, 3), _likes({}))
	_versus("a careful army against a wild one", _likes({"guardian": 8.0, "healer": 6.0, "archer": 4.0}), _likes({"warrior": 8.0, "monster": 6.0, "assassin": 4.0}))
	print("the same mixed army without them, and with up to three of them in it")
	_helps("spears against cavalry", [&"spearman", &"iron_spearman", &"goblin_spearman", &"halberdier", &"dragon_warden"], KINDS["cavalry"])
	_helps("watchman, iron hound and guards against assassins", [&"watchman", &"iron_hound", &"royal_guard"], KINDS["assassins"])
	_helps("those who hit many against summoners", [&"axeman", &"longswordsman", &"longbowman", &"thunder_shaman"], KINDS["summoners"])
	_helps("poison and sickness against healers", [&"goblin_archer", &"plague_rat", &"venom_witch"], KINDS["healing"])
	_helps("grave diggers and holy light against the undead", [&"grave_digger", &"witch_hunter", &"battle_cleric"], {"undead": 30.0})
	_helps("grave hounds and grave diggers against the undead", [&"grave_digger", &"grave_hound"], {"undead": 30.0})
	_helps("nets and pikes against riders and beasts", [&"goblin_netter", &"skeletal_pikeman"], {"cavalry": 10.0, "monster": 8.0})
	_helps("those who break summons against summoners", [&"candle_keeper", &"ancient_sentinel"], KINDS["summoners"])
	_helps("old stones against magic", [&"stone_scribe", &"relic_guardian", &"ancient_sentinel"], {"controller": 10.0, "elemental": 12.0})
	_helps("town sentry and shieldmaiden against assassins", [&"town_sentry", &"shieldmaiden"], KINDS["assassins"])
	_helps("axes, acid and traps against a wall of shields", [&"woodcutter", &"goblin_alchemist", &"goblin_sapper"], {"guardian": 14.0, "spearman": 6.0})
	_helps("the king's banner against controllers", [&"royal_standard_bearer", &"candle_keeper"], KINDS["control"])
	_helps("witch hunters against guardians and banners", [&"witch_hunter", &"oathbreaker"], {"guardian": 12.0, "support": 10.0, "commander": 6.0})


func _helps(name_: String, who: Array, foe: Dictionary) -> void:
	var bare := func(i: int, more: bool) -> ConquestArmy:
		var a: ConquestArmy = ConquestRecruiter.army(i * 13 + 7, ConquestBook.rules(), {}, {}, 2)
		var put := 0
		for k in a.units.size(): # each of them takes the place of somebody who costs as much and stands as he does
			var was := ConquestBook.unit(a.units[k]["id"])
			if not was.id in who and not more: # (without: nobody of theirs is in it)
				continue
			for id: StringName in who:
				var d := ConquestBook.unit(id)
				if more and put < 3 and not was.id in who and d.cost == was.cost and ConquestRecruiter.behind(d) == ConquestRecruiter.behind(was) and a.count_of(id) < (d.most_in_army if d.most_in_army > 0 else 2):
					a.units[k] = {"id": id, "cell": a.units[k]["cell"]}
					put += 1
					break
			if not more:
				for o in ConquestBook.units():
					if o.cost == was.cost and o.role == FigurineData.Role.WARRIOR and not o.id in who and o.most_in_army == 0:
						a.units[k] = {"id": o.id, "cell": a.units[k]["cell"]}
						break
		return a
	var x := _versus("", func(i: int) -> ConquestArmy: return bare.call(i, false), _likes(foe), 160)
	var y := _versus("", func(i: int) -> ConquestArmy: return bare.call(i, true), _likes(foe), 160)
	print("  %s: %.2f -> %.2f" % [name_, x, y])


## Each people against all others, as many of them as can be.
func _peoples() -> void:
	print("one people against another")
	var names := FigurineData.FACTIONS.keys()
	var sums := {}
	for a in names.size():
		for b in range(a + 1, names.size()):
			var x := _versus("", _likes({String(names[a]): 30.0}), _likes({String(names[b]): 30.0}), 24)
			sums[names[a]] = float(sums.get(names[a], 0.0)) + x
			sums[names[b]] = float(sums.get(names[b], 0.0)) + 1.0 - x
	print("  ", ", ".join(names.map(func(p: StringName) -> String: return "%s %.2f" % [p, sums[p] / (names.size() - 1)])))


func _kinds() -> void:
	print("kinds of army against each other (row against column)")
	var names := KINDS.keys()
	var made := {}
	for k: String in names:
		made[k] = []
		for i in 60:
			made[k].append(_likes(KINDS[k]).call(i))
	var sums := {}
	for a: String in names:
		for b: String in names:
			if names.find(a) < names.find(b):
				var x := _versus("", func(i: int) -> ConquestArmy: return made[a][i % 60], func(i: int) -> ConquestArmy: return made[b][i % 60], 40)
				sums[a] = float(sums.get(a, 0.0)) + x
				sums[b] = float(sums.get(b, 0.0)) + 1.0 - x
				if x < 0.22 or x > 0.78:
					print("    %s - %s %.2f" % [a, b, x])
	print("  ", ", ".join(names.map(func(a: String) -> String: return "%s %.2f" % [a, sums[a] / (names.size() - 1)])))


## Armies of one people (its last bonus), of two (four and more of one, two and more of the other) and free companies: none should be the best way.
func _made(kind: String, n: int, skill: int = 3) -> Array:
	var out := []
	var i := 0
	while out.size() < n and i < n * 40:
		var p := WHEEL[i % 8]
		var q := WHEEL[(i / 8 + i % 8 + 1) % 8]
		var taste: Dictionary = {"mix": 1.0} if kind == "balanced" else ({p: 60.0} if kind == "specialized" else {p: 14.0, q: 14.0})
		var a := ConquestRecruiter.army(i * 31 + 11, ConquestBook.rules(), taste, {}, skill)
		i += 1
		var steps := []
		var free := false
		var allied := false
		for b in ConquestSynergies.of(a):
			if b["synergy"].kind == FigurineSynergy.Kind.FACTION and int(b["step"]) >= 0:
				steps.append(int(b["step"]))
			free = free or b["synergy"].id == &"free_company" and int(b["step"]) >= 0
			allied = allied or b["synergy"].id == &"alliance" and int(b["step"]) >= 0
		steps.sort()
		var is_: bool = free if kind == "balanced" else (not steps.is_empty() and steps[-1] == 2 if kind == "specialized" else allied)
		if is_:
			out.append(a)
	return out


func _archetypes(n: int, all: bool = true) -> void:
	print("three ways to build an army")
	var made := {}
	for k: String in ["specialized", "hybrid", "balanced"]:
		made[k] = _made(k, 120)
		print("  %s: %d armies, %.1f figurines, %.1f points" % [k, made[k].size(), made[k].reduce(func(s: float, a: ConquestArmy) -> float: return s + a.units.size(), 0.0) / made[k].size(), made[k].reduce(func(s: float, a: ConquestArmy) -> float: return s + a.cost(), 0.0) / made[k].size()])
	for pair: Array in [["specialized", "hybrid"], ["hybrid", "balanced"], ["specialized", "balanced"]]:
		_versus("%s against %s" % pair, func(i: int) -> ConquestArmy: return made[pair[0]][i * 7 % made[pair[0]].size()], func(i: int) -> ConquestArmy: return made[pair[1]][i * 11 % made[pair[1]].size()], n)
	var rules := ConquestBook.rules()
	if not all:
		_small(n)
		return
	print("where they stand")
	var dice := RandomNumberGenerator.new()
	var who := func(i: int) -> Array[FigurineData]:
		var out: Array[FigurineData] = []
		for u in (made[["specialized", "hybrid", "balanced"][i % 3]][i * 7 % made["hybrid"].size()] as ConquestArmy).units:
			out.append(ConquestBook.unit(u["id"]))
		return out
	_versus("the same army, well placed against anyhow", func(i: int) -> ConquestArmy:
		dice.seed = i
		return ConquestRecruiter.place(who.call(i), rules, dice, 0), func(i: int) -> ConquestArmy:
		dice.seed = i
		return ConquestRecruiter._anywhere(who.call(i - 5000), rules, dice), n)
	# a bad matchup: the best of a dozen ways to stand against this very army (nobody can know it; it shows how much there is in it)
	var won := [0.0, 0.0]
	var jobs := []
	for i in mini(n / 4, 60):
		var p := i % 8
		var bad: ConquestArmy = ConquestRecruiter.army(i * 13 + 7, rules, {WHEEL[(p + 1) % 8]: 60.0}, {}, 3)
		var foe: ConquestArmy = ConquestRecruiter.army(i * 17 + 7, rules, {WHEEL[p]: 60.0}, {}, 3)
		var list: Array[FigurineData] = []
		for u in bad.units:
			list.append(ConquestBook.unit(u["id"]))
		dice.seed = i
		for k in 12:
			var one := ConquestRecruiter.place(list, rules, dice, k)
			for s in 3:
				jobs.append([one, foe, s])
	var results := _run(jobs)
	for i in jobs.size() / 36:
		var best := 0.0
		var sum := 0.0
		for k in 12:
			var w := 0.0
			for s in 3:
				w += 1.0 / 3.0 if (results[i * 36 + k * 3 + s] as ConquestResult).winner == 0 else 0.0
			best = maxf(best, w)
			sum += w / 12.0
		won[0] += sum
		won[1] += best
	print("  a bad matchup, placed anyhow well: %.2f; in the best of 12 ways: %.2f" % [won[0] / (jobs.size() / 36), won[1] / (jobs.size() / 36)])
	_small(n)


func _small(n: int) -> void:
	var rules := ConquestBook.rules()
	print("small boxes against big ones, same skill")
	var few := _box([0, 1], 2)
	var some := _box([0, 1, 2], 2)
	_versus("only common and uncommon against everything", func(i: int) -> ConquestArmy: return ConquestRecruiter.army(i * 7, rules, {}, few, 4), func(i: int) -> ConquestArmy: return ConquestRecruiter.army(i * 7, rules, {}, {}, 4), n)
	_versus("up to rare against everything", func(i: int) -> ConquestArmy: return ConquestRecruiter.army(i * 7, rules, {}, some, 4), func(i: int) -> ConquestArmy: return ConquestRecruiter.army(i * 7, rules, {}, {}, 4), n)


## What should help against what (soft: some more wins than against everybody, never sure ones). An army that leans to the first, against
## one that leans to the second, and against free companies.
const COUNTERPLAY := [
	["spears against riders", {"spearman": 14.0, "skeletal_pikeman": 14.0}, {"cavalry": 40.0}],
	["assassins against a bare back line", {"assassin": 40.0}, {"archer": 40.0, "controller": 10.0}],
	["guards against assassins", {"guardian": 12.0, "watchman": 20.0, "town_sentry": 20.0, "iron_hound": 20.0, "royal_guard": 20.0}, {"assassin": 40.0}],
	["blows that hit many against a tight wall", {"longbowman": 30.0, "fire_acolyte": 30.0, "axeman": 20.0, "longswordsman": 20.0, "thunder_shaman": 20.0, "goblin_sapper": 20.0}, {"guardian": 30.0, "spearman": 12.0}],
	["fast ones against bad ground", {"cavalry": 16.0, "assassin": 10.0, "wolf": 20.0, "dire_wolf": 20.0}, {"trapper": 40.0, "woodland_spider": 40.0, "giant_spider": 40.0, "fire_acolyte": 40.0, "goblin_alchemist": 40.0, "bog_crawler": 30.0, "thorn_matriarch": 40.0, "goblin_sapper": 40.0, "the_verdant_hunter": 40.0}],
	["holding against wild fighters", {"controller": 24.0, "guardian": 6.0}, {"warrior": 20.0, "monster": 20.0}],
	["old stones against elements", {"stone_scribe": 40.0, "relic_guardian": 40.0, "ancient_sentinel": 40.0, "witch_hunter": 10.0}, {"elemental": 60.0}],
	["steel against runes and relics", {"warrior": 20.0, "spearman": 10.0}, {"ancient": 60.0}],
	["poison and sickness against healers", {"goblin_archer": 30.0, "plague_rat": 30.0, "venom_witch": 30.0, "grave_hound": 30.0}, {"healer": 40.0, "guardian": 6.0}],
	["what keeps the dead down against the undead", {"grave_digger": 60.0, "grave_hound": 60.0, "battle_cleric": 30.0, "witch_hunter": 30.0}, {"undead": 60.0}],
	["what breaks helpers against summoners", {"candle_keeper": 50.0, "ancient_sentinel": 50.0, "longswordsman": 20.0, "axeman": 20.0}, {"summoner": 60.0}],
	["pushing against formations", {"stone_golem": 40.0, "siege_brute": 40.0, "bear_rider": 40.0, "goblin_sapper": 40.0, "foot_soldier": 20.0}, {"guardian": 20.0, "commander": 14.0, "support": 14.0}],
	["all at one against a few dear ones", {"commander": 14.0, "scout": 40.0, "falconer": 40.0, "huntsman": 30.0, "archer": 10.0}, {"crownless_king": 40.0, "elder_treant": 40.0, "ember_knight": 40.0, "hollow_king": 40.0, "abyssal_behemoth": 40.0, "moonfang": 40.0}],
]


func _counterplay(n: int) -> void:
	print("what helps against what: won against it, expected (from how both do against free companies), how much it helps")
	var mix := _made("balanced", 80)
	for c: Array in COUNTERPLAY:
		if OS.get_cmdline_user_args().size() > 2 and not String(c[0]).contains(OS.get_cmdline_user_args()[2]):
			continue
		var x := _versus("", _likes(c[1]), _likes(c[2]), n)
		var y := _versus("", _likes(c[1]), func(i: int) -> ConquestArmy: return mix[i * 11 % mix.size()], n)
		var z := _versus("", _likes(c[2]), func(i: int) -> ConquestArmy: return mix[i * 11 % mix.size()], n)
		var a := clampf(y, 0.04, 0.96)
		var b := clampf(z, 0.04, 0.96)
		var want := a * (1.0 - b) / (a * (1.0 - b) + b * (1.0 - a))
		print("  %-46s %.2f  %.2f  %+.2f" % [c[0], x, want, x - want])


## Every people (as many of them as can be) against every other, and against free companies. Wanted: 0.63 against the next two of the
## wheel, 0.37 against the two before, 0.5 against the rest and against a free company. `tune` moves FigurineSynergy.versus (tools/conquest_wheel.json).
func _wheel(n: int, tune: bool) -> void:
	var from := randi() % 100000
	var all: Array[String] = WHEEL + (["mix"] as Array[String])
	var made := {}
	for p in all:
		made[p] = []
		var i := 0
		while made[p].size() < 80 and i < 900:
			var a := ConquestRecruiter.army(from + i * 13, ConquestBook.rules(), {p: 60.0} if p != "mix" else {"mix": 1.0}, {}, 3)
			i += 1
			if p == "mix" and not ConquestSynergies.of(a).any(func(b: Dictionary) -> bool: return b["synergy"].id == &"free_company" and int(b["step"]) >= 0):
				continue
			made[p].append(a)
	var jobs := []
	var keys := []
	for x in all.size():
		for y in range(x + 1, all.size()):
			for i in n:
				var a: ConquestArmy = made[all[x]][(i * 7) % 80]
				var b: ConquestArmy = made[all[y]][(i * 11 + 3) % 80]
				jobs.append([a, b, from + i] if i % 2 == 0 else [b, a, from + i])
				keys.append([x, y, i % 2])
	var results := _run(jobs)
	var got := {}
	for i in results.size():
		var w: int = (results[i] as ConquestResult).winner
		var k: Array = keys[i]
		var v := 0.5 if w < 0 else (1.0 if w == k[2] else 0.0)
		got[Vector2i(k[0], k[1])] = float(got.get(Vector2i(k[0], k[1]), 0.0)) + v / n
		got[Vector2i(k[1], k[0])] = float(got.get(Vector2i(k[1], k[0]), 0.0)) + (1.0 - v) / n
	print("            ", " ".join(all.map(func(s: String) -> String: return s.left(6).rpad(6))))
	var versus: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(VERSUS)) if FileAccess.file_exists(VERSUS) else {}
	var off := 0.0
	for x in all.size():
		var row := []
		var sum := 0.0
		for y in all.size():
			if x == y:
				row.append("  -   ")
				continue
			var v: float = got[Vector2i(x, y)]
			var ahead := posmod(y - x, 8) if x < 8 and y < 8 else 4
			var want: float = 0.63 if ahead <= 2 else (0.37 if ahead >= 6 else 0.5)
			row.append("%.2f%s " % [v, "+" if ahead <= 2 else ("-" if ahead >= 6 else " ")])
			sum += v
			if x < 8 and y < 8:
				off += absf(v - want) / 56.0
				if tune:
					if not versus.has(all[x]):
						versus[all[x]] = {}
					versus[all[x]][all[y]] = clampf(snappedf(float(versus[all[x]].get(all[y], 0.0)) + (want - v) * 26.0, 0.1), -20.0, 20.0)
		print(all[x].rpad(12), " ".join(row), " mean %.2f" % (sum / 8.0))
	print("off by %.3f on the average" % off)
	if tune:
		var file := FileAccess.open(VERSUS, FileAccess.WRITE)
		file.store_string(JSON.stringify(versus, "\t", true) + "\n")


func _skills() -> void:
	print("skill against skill, same box")
	var rules := ConquestBook.rules()
	var box := _box([0, 1, 2, 3], 2)
	for s in 5:
		_versus("%s against %s" % [ConquestRecruiter.SKILL_NAMES[s + 1], ConquestRecruiter.SKILL_NAMES[s]],
			func(i: int) -> ConquestArmy: return ConquestRecruiter.army(i, rules, {}, box, s + 1), func(i: int) -> ConquestArmy: return ConquestRecruiter.army(i, rules, {}, box, s), 120)
	var tried := []
	tried.resize(24)
	var id := WorkerThreadPool.add_group_task(func(i: int) -> void: tried[i] = ConquestRecruiter.practised(i * 977, rules, {}, box, 8), 24, -1, true)
	WorkerThreadPool.wait_for_group_task_completion(id)
	_versus("Master who has practised against Experienced", func(i: int) -> ConquestArmy: return tried[i % 24], func(i: int) -> ConquestArmy: return ConquestRecruiter.army(i + 5000, rules, {}, box, 3), 120)
	_versus("Master against Beginner", func(i: int) -> ConquestArmy: return ConquestRecruiter.army(i, rules, {}, box, 5), func(i: int) -> ConquestArmy: return ConquestRecruiter.army(i, rules, {}, box, 0))
