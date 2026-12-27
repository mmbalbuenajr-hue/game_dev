class_name ConquestResult
extends RefCounted
## How a match came out.

var winner: int = -1 ## 0, 1, or -1: a draw
var out_of_time: bool = false
var gave_up: int = -1 ## the side that did
var seconds: float = 0.0
var strength: Array[int] = [0, 0] ## what is left of each army, of a thousand
var left: Array[int] = [0, 0]
var units: Array[Dictionary] = [] ## {"id", "side", "alive", "called", "dealt", "healed", "kills"}
var seed_used: int = 0
var digest: int = 0


static func of(f: ConquestFight) -> ConquestResult:
	var r := ConquestResult.new()
	r.winner = f.winner
	r.out_of_time = f.out_of_time
	r.gave_up = f.gave_up
	r.seconds = float(f.tick) / f.rules.ticks_per_second
	r.seed_used = f.seed_used
	r.digest = f.digest
	for side in 2:
		r.strength[side] = f.strength(side)
		r.left[side] = f.left_of(side)
	for u in f.units:
		if u.illusion:
			continue
		r.units.append({"id": u.data.id, "side": u.side, "alive": u.alive, "called": u.called, "dealt": u.dealt / 100, "healed": u.healed / 100, "kills": u.kills,
			"taken": u.taken / 100, "saved": u.saved / 100, "uses": u.uses, "held": float(u.held) / f.rules.ticks_per_second, "lived": float(u.fell_at if u.fell_at >= 0 and not u.alive else f.tick) / f.rules.ticks_per_second, "risen": u.risen})
	return r


## His side's figurine who did the most, {} if nobody did anything.
func best_of(side: int) -> Dictionary:
	var best := {}
	for u in units:
		if u["side"] == side and int(u["dealt"]) + int(u["healed"]) > (int(best["dealt"]) + int(best["healed"]) if not best.is_empty() else 0):
			best = u
	return best
