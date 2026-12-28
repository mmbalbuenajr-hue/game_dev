class_name ConquestResult
extends RefCounted
## How a match came out.

var winner: int = -1 ## the side, or -1: a draw
var places: Array[int] = [] ## the sides, the best first (more than two)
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
	r.strength.resize(f.sides)
	r.left.resize(f.sides)
	for side in f.sides:
		r.strength[side] = f.strength(side)
		r.left[side] = f.left_of(side)
		r.places.append(side)
	r.places.sort_custom(func(a: int, b: int) -> bool: # who stood longer; of those who still stand the stronger
		var ta := f.beaten_at[a] if f.beaten_at[a] >= 0 else 1 << 30
		var tb := f.beaten_at[b] if f.beaten_at[b] >= 0 else 1 << 30
		return ta > tb if ta != tb else (r.strength[a] > r.strength[b] if r.strength[a] != r.strength[b] else a < b))
	for u in f.units:
		if u.illusion:
			continue
		r.units.append({"id": u.data.id, "side": u.side, "seat": u.seat, "alive": u.alive, "called": u.called, "dealt": u.dealt / 100, "healed": u.healed / 100, "kills": u.kills,
			"taken": u.taken / 100, "saved": u.saved / 100, "uses": u.uses, "held": float(u.held) / f.rules.ticks_per_second, "lived": float(u.fell_at if u.fell_at >= 0 and not u.alive else f.tick) / f.rules.ticks_per_second, "risen": u.risen})
	return r


## The figurine of that player who did the most, {} if nobody did anything.
func best_of(seat: int) -> Dictionary:
	var best := {}
	for u in units:
		if u["seat"] == seat and int(u["dealt"]) + int(u["healed"]) > (int(best["dealt"]) + int(best["healed"]) if not best.is_empty() else 0):
			best = u
	return best
