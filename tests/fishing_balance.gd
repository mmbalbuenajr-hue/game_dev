extends SceneTree
## Balancing check for the reeling minigame: plays every species many times with the pretend angler
## (FishingAutoPlayer: skilled ~35 ms timing spread, clumsy ~75 ms, perfect) on each rod, and prints
## win rates, successful reels per catch and fight lengths. PASS when a skilled angler (willow rod up
## to rare, ironwood rod for epic and legendary) needs the target number of successful reels per
## rarity on average and wins most fights, a clumsy one still lands common fish, and epic and
## legendary fish beat a clumsy angler often enough to be a challenge.
## Run: godot --headless --path . --script res://tests/fishing_balance.gd

const TARGETS := [Vector2(3, 5), Vector2(4, 6), Vector2(5, 8), Vector2(6, 10), Vector2(8, 12)]
const MIN_WIN := [0.95, 0.9, 0.8, 0.7, 0.6]
## A clumsy angler with the right rod should not land these this often (rare fish must take skill).
const MAX_CLUMSY_WIN := [1.0, 1.0, 1.0, 0.85, 0.65]
const RUNS := 40
const STEP := 1.0 / 60.0


func _initialize() -> void:
	var rules := load("res://data/fishing/rules.tres") as FishingRules
	var rods := [load("res://data/fishing/rods/willow_rod.tres"), load("res://data/fishing/rods/ironwood_rod.tres")]
	var ok := true
	var by_rarity := {}
	print("fish                rarity     rod       skilled: win reels  time | clumsy: win reels | perfect reels")
	for path in DirAccess.get_files_at("res://data/fishing/fish/"):
		if not path.ends_with(".tres"):
			continue
		var fish := load("res://data/fishing/fish/" + path) as FishData
		for r in rods.size():
			var rod := rods[r] as FishingRodData
			var skilled := _play(fish, rules, rod, FishingAutoPlayer.Skill.SKILLED)
			var clumsy := _play(fish, rules, rod, FishingAutoPlayer.Skill.CLUMSY)
			var perfect := _play(fish, rules, rod, FishingAutoPlayer.Skill.PERFECT)
			print("%-19s %-10s %-9s %5.0f%% %5.1f %5.1fs | %5.0f%% %5.1f | %5.1f" % [fish.display_name,
				fish.rarity_name(), String(rod.id).replace("_rod", ""), skilled[0] * 100.0, skilled[1], skilled[2],
				clumsy[0] * 100.0, clumsy[1], perfect[1]])
			# Rarities are measured with the rod meant for them: willow up to rare, ironwood for deep water.
			if r == (1 if fish.rarity >= FishData.Rarity.EPIC else 0):
				if not by_rarity.has(fish.rarity):
					by_rarity[fish.rarity] = []
				(by_rarity[fish.rarity] as Array).append(skilled)
				if clumsy[0] > MAX_CLUMSY_WIN[fish.rarity]:
					print("  too easy for a clumsy angler: %s (%.0f%%, max %.0f%%)" % [fish.display_name, clumsy[0] * 100.0,
						MAX_CLUMSY_WIN[fish.rarity] * 100.0])
					ok = false
			if fish.rarity == FishData.Rarity.COMMON and r == 0 and clumsy[0] < 0.9:
				print("  a clumsy angler should still land a %s (%.0f%%)" % [fish.display_name, clumsy[0] * 100.0])
				ok = false
	for rarity: int in by_rarity:
		var rows: Array = by_rarity[rarity]
		var reels := 0.0
		var win := 1.0
		for row: Array in rows:
			reels += float(row[1])
			win = minf(win, float(row[0]))
		reels /= rows.size()
		var target: Vector2 = TARGETS[rarity]
		var inside: bool = reels >= target.x and reels <= target.y and win >= MIN_WIN[rarity]
		print("%-10s %4.1f successful reels (target %d-%d), lowest skilled win %3.0f%% (min %3.0f%%)  %s" % [
			FishData.RARITY_NAMES[rarity], reels, target.x, target.y, win * 100.0, MIN_WIN[rarity] * 100.0,
			"ok" if inside else "OUT"])
		ok = ok and inside
	print("FISHING BALANCE: ", "PASS" if ok else "FAIL")
	quit(0 if ok else 1)


## [share won, mean successful reels in won fights, mean seconds of won fights]
func _play(fish: FishData, rules: FishingRules, rod: FishingRodData, skill: FishingAutoPlayer.Skill) -> Array:
	var wins := 0
	var reels := 0.0
	var secs := 0.0
	for i in RUNS:
		var enc := FishingEncounter.new()
		enc.start(fish, rules, rod, 1000 + i)
		var bot := FishingAutoPlayer.new(skill, 77 + i)
		var guard := 0
		while not enc.is_over() and guard < 60 * 180:
			enc.step(STEP)
			if bot.decide(enc, STEP):
				enc.reel()
			guard += 1
		if enc.result == FishingEncounter.Result.CAUGHT:
			wins += 1
			reels += enc.successes
			secs += enc.time
	return [float(wins) / RUNS, reels / maxi(wins, 1), secs / maxi(wins, 1)]
