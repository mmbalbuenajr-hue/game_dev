extends SceneTree
## Battles of more than two (docs/conquest.md): has everybody the same chance, whatever his seat? `-- 300` battles of each kind.

func _initialize() -> void:
	var n := int(OS.get_cmdline_user_args()[0]) if not OS.get_cmdline_user_args().is_empty() else 200
	for mode: int in [ConquestBook.Mode.TEAMS, ConquestBook.Mode.THREE, ConquestBook.Mode.FOUR]:
		var r := ConquestBook.rules_for(mode)
		var won: Array[int] = []
		won.resize(r.sides() + 1)
		var last: Array[int] = []
		last.resize(r.sides())
		var time := 0.0
		var late := 0
		var pieces := 0
		var began := Time.get_ticks_msec()
		for i in n:
			var armies: Array = []
			var dice: Array = []
			for seat in r.teams.size():
				armies.append(ConquestRecruiter.army(hash([i, seat, mode]), r, {}, {}, 3))
				pieces += armies[-1].units.size()
				dice.append(i * 7 + seat)
			var x := ConquestMatch.between_all(armies, dice, r)
			if x == null:
				print("a bad army")
				continue
			won[x.winner] += 1 # (-1: the last one, a draw)
			last[x.places[-1]] += 1
			time += x.seconds
			late += 1 if x.out_of_time else 0
		print("> mode %d: won by side %s, last %s, draws %d | %.0f s each, %d out of time, %.1f figurines an army | %d ms a battle" % [mode, won.slice(0, -1), last, won[-1], time / n, late, float(pieces) / n / r.teams.size(), (Time.get_ticks_msec() - began) / n])
	quit()
