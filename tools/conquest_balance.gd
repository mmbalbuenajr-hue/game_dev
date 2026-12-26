extends SceneTree
## Weighs Crown & Conquest (docs/conquest.md). Thousands of fights between armies put together by chance:
##   godot --headless --path . --script res://tools/conquest_balance.gd -- [fights] [tune]
## `tune` moves each figurine toward the middle of its rarity (tools/conquest_tuning.json; then run the data builder with `-- force`).
## Then the kinds of army against each other, one rarity against another, and skill against skill.

const TUNING := "res://tools/conquest_tuning.json"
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
	_singles(fights, "tune" in args)
	if not "tune" in args:
		if not "short" in args:
			_rarities()
		_kinds()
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


func _singles(n: int, tune: bool) -> void:
	var rules := ConquestBook.rules()
	var from := randi()
	var jobs := []
	for i in n:
		jobs.append([ConquestRecruiter.army(from + i * 7, rules), ConquestRecruiter.army(from + i * 7 + 3, rules), i])
	var t := Time.get_ticks_msec()
	var results := _run(jobs)
	var wins := {}
	var seen := {}
	var secs := 0.0
	var late := 0
	var draws := 0
	for i in n:
		var r: ConquestResult = results[i]
		secs += r.seconds
		late += int(r.out_of_time)
		draws += int(r.winner < 0)
		for side in 2:
			for u: Dictionary in (jobs[i][side] as ConquestArmy).units:
				seen[u["id"]] = int(seen.get(u["id"], 0)) + 1
				wins[u["id"]] = float(wins.get(u["id"], 0.0)) + (1.0 if r.winner == side else (0.5 if r.winner < 0 else 0.0))
	print("%d fights, %.1f s each, %d out of time, %d draws, %.0f ms a fight" % [n, secs / n, late, draws, (Time.get_ticks_msec() - t) / float(n)])
	var tuned: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(TUNING)) if FileAccess.file_exists(TUNING) else {}
	for rarity in 6:
		var row := []
		var sum := 0.0
		var all := 0
		for d in ConquestBook.units():
			if d.rarity == rarity and seen.has(d.id):
				row.append([wins[d.id] / seen[d.id], d.id, seen[d.id]])
				sum += wins[d.id]
				all += seen[d.id]
		row.sort()
		var mean := sum / maxi(all, 1)
		print("%s: mean %.2f, %s" % [FigurineData.RARITY_NAMES[rarity], mean, ", ".join(row.map(func(x: Array) -> String: return "%s %.2f" % [x[1], x[0]]))])
		if tune:
			for x: Array in row:
				var trust := clampf(x[2] / 250.0, 0.2, 1.0)
				tuned[String(x[1])] = snappedf(clampf(float(tuned.get(String(x[1]), 1.0)) * (1.0 + (mean - float(x[0])) * 0.9 * trust), 0.6, 1.7), 0.001)
	if tune:
		var f := FileAccess.open(TUNING, FileAccess.WRITE)
		f.store_string(JSON.stringify(tuned, "\t", true) + "\n")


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


func _kinds() -> void:
	print("kinds of army against each other (row against column)")
	var rules := ConquestBook.rules()
	var names := KINDS.keys()
	var made := {}
	for k: String in names:
		made[k] = []
		for i in 60:
			made[k].append(ConquestRecruiter.army(i * 13 + 7, rules, KINDS[k], {}, 3))
	var sums := {}
	for a: String in names:
		for b: String in names:
			if names.find(a) < names.find(b):
				var x := _versus("", func(i: int) -> ConquestArmy: return made[a][i % 60], func(i: int) -> ConquestArmy: return made[b][i % 60], 60)
				sums[a] = float(sums.get(a, 0.0)) + x
				sums[b] = float(sums.get(b, 0.0)) + 1.0 - x
				if x < 0.25 or x > 0.75:
					print("    %s - %s %.2f" % [a, b, x])
	for a: String in names:
		print("  %s: %.2f" % [a, sums[a] / (names.size() - 1)])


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
