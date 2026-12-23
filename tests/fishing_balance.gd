extends SceneTree
## Balancing check for the fishing minigame: plays every species many times with the auto angler
## (FishingAutoPlayer) on each rod, in open water, and prints how long the fights last and how often
## they are won, against the target ranges per rarity. Prints PASS when the skilled angler lands every
## rarity within its range on average (willow rod up to rare, ironwood rod for epic and legendary).
## Run: godot --headless --path . --script res://tests/fishing_balance.gd

const TARGETS := [Vector2(3, 6), Vector2(5, 10), Vector2(10, 15), Vector2(15, 25), Vector2(25, 40)]
const RUNS := 24
const STEP := 1.0 / 60.0


func _initialize() -> void:
	var rules := load("res://data/fishing/rules.tres") as FishingRules
	var rods := [load("res://data/fishing/rods/willow_rod.tres"), load("res://data/fishing/rods/ironwood_rod.tres")]
	var ok := true
	var by_rarity := {}
	print("fish                rarity      rod        skilled: win  time   | clumsy: win  time | perfect time")
	for path in DirAccess.get_files_at("res://data/fishing/fish/"):
		if not path.ends_with(".tres"):
			continue
		var fish := load("res://data/fishing/fish/" + path) as FishData
		for r in rods.size():
			var rod := rods[r] as FishingRodData
			var skilled := _play(fish, rules, rod, FishingAutoPlayer.Skill.SKILLED)
			var clumsy := _play(fish, rules, rod, FishingAutoPlayer.Skill.CLUMSY)
			var perfect := _play(fish, rules, rod, FishingAutoPlayer.Skill.PERFECT)
			print("%-19s %-10s  %-9s  %5.0f%% %5.1fs   |  %5.0f%% %5.1fs  |  %5.1fs" % [fish.display_name,
				fish.rarity_name(), String(rod.id).replace("_rod", ""), skilled.x * 100.0, skilled.y,
				clumsy.x * 100.0, clumsy.y, perfect.y])
			# Rarities measured with the rod meant for them: the willow rod for the shallows and middle
			# waters (common to rare), the ironwood rod for deep water (epic, legendary).
			if r == (1 if fish.rarity >= FishData.Rarity.EPIC else 0):
				if not by_rarity.has(fish.rarity):
					by_rarity[fish.rarity] = []
				(by_rarity[fish.rarity] as Array).append(skilled.y)
	for rarity: int in by_rarity:
		var times: Array = by_rarity[rarity]
		var mean := 0.0
		for v: float in times:
			mean += v
		mean /= times.size()
		var target: Vector2 = TARGETS[rarity]
		var inside := mean >= target.x * 0.9 and mean <= target.y * 1.1
		print("%-10s mean %5.1fs  target %d-%ds  %s" % [FishData.RARITY_NAMES[rarity], mean, target.x, target.y,
			"ok" if inside else "OUT"])
		ok = ok and inside
	print("FISHING BALANCE: ", "PASS" if ok else "FAIL")
	quit(0 if ok else 1)


## (share won, mean seconds of the won fights)
func _play(fish: FishData, rules: FishingRules, rod: FishingRodData, skill: FishingAutoPlayer.Skill) -> Vector2:
	var wins := 0
	var total := 0.0
	for i in RUNS:
		var enc := FishingEncounter.new()
		enc.start(fish, rules, rod, Vector2(70, 0), Vector2.ZERO, Callable(), 1000 + i)
		var bot := FishingAutoPlayer.new(skill, 77 + i)
		var guard := 0
		while not enc.is_over() and guard < 60 * 180:
			var act := bot.decide(enc, STEP)
			enc.step(STEP, act["counter"], act["reel"])
			guard += 1
		if enc.result == FishingEncounter.Result.CAUGHT:
			wins += 1
			total += enc.time
	return Vector2(float(wins) / RUNS, total / maxi(wins, 1))
