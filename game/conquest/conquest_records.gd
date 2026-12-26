class_name ConquestRecords
extends RefCounted
## What came of the matches: for every player ("me", a guest's id) and townsman, how often he played, won and lost, his row of
## wins, and against whom. Kept short: sums for good, only the last few matches one by one.

const RECENT := 12

var of: Dictionary = {} ## who -> {"n", "won", "lost", "drawn", "streak", "best", "seconds", "first": day of his first win, "against": {who: {"n", "won", "lost", "last" (1 won, -1 lost, 0 draw), "day"}}, "recent": [...]}


func book(who: String) -> Dictionary:
	if not of.has(who):
		of[who] = {"n": 0, "won": 0, "lost": 0, "drawn": 0, "streak": 0, "best": 0, "seconds": 0.0, "first": 0, "against": {}, "recent": []}
	return of[who]


func against(who: String, other: String) -> Dictionary:
	return (book(who)["against"] as Dictionary).get(other, {"n": 0, "won": 0, "lost": 0, "last": 0, "day": -99})


## A match is over: `winner` 0 the first, 1 the second, -1 nobody. `names`: how they are called in the book.
func note(first: String, second: String, winner: int, seconds: float, day: int, names: Array = []) -> void:
	for side in 2:
		var me: String = [first, second][side]
		var other: String = [second, first][side]
		var came := 0 if winner < 0 else (1 if winner == side else -1)
		var b := book(me)
		b["n"] += 1
		b[["lost", "drawn", "won"][came + 1]] += 1
		b["streak"] = int(b["streak"]) + 1 if came > 0 else 0
		b["best"] = maxi(b["best"], b["streak"])
		b["seconds"] = float(b["seconds"]) + seconds
		if came > 0 and int(b["first"]) == 0:
			b["first"] = day
		var a := against(me, other).duplicate()
		a["n"] += 1
		if came != 0:
			a["won" if came > 0 else "lost"] += 1
		a["last"] = came
		a["day"] = day
		b["against"][other] = a
		(b["recent"] as Array).push_front({"who": other, "name": names[1 - side] if names.size() == 2 else other, "came": came, "seconds": seconds, "day": day})
		if (b["recent"] as Array).size() > RECENT:
			(b["recent"] as Array).pop_back()


func win_rate(who: String) -> float:
	var b := book(who)
	return float(b["won"]) / maxi(int(b["n"]), 1)


## Whom he plays most, if they have met at least `least` times.
func rival(who: String, least: int = 4) -> String:
	var most := least - 1
	var out := ""
	for other: String in book(who)["against"]:
		if int(against(who, other)["n"]) > most:
			most = against(who, other)["n"]
			out = other
	return out
