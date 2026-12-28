class_name Routine
extends RefCounted
## How the town's day runs, season by season (data/town/routine.json, designer-editable; docs/town.md):
##   home: hours at home after dawn; meal: noon at "home" or "outside"; together: a job the able ones share, `hours`
##   long, before the market; evening: hours of leisure (Settlement.evening_odds); feast: the day of the season spent round the fire;
##   work: what someone does instead of (or besides, "own") his usual work, one job picked each time.
## The day is an hour at home, work with a noon meal, the market, the evening, the way home, then bed at nightfall.
## How long day, dusk and night are comes from GameClock.

const FILE := "res://data/town/routine.json"
const NO_MARKET: Array[StringName] = [&"jocelin"] ## he is the market
const COOK := &"bart" ## up first to bake, and serves at noon and in the evening

static var _all: Dictionary = {}


static func of(season: StringName) -> Dictionary:
	if _all.is_empty():
		_all = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	return _all.get(String(season), _all["spring"])


static func evening(season: StringName, night: int) -> int:
	return maxi(home_again(night) - int(of(season)["evening"]), 1)


## The last hour before night: everyone goes home.
static func home_again(night: int) -> int:
	return night - 1


static func market(season: StringName, night: int) -> int:
	return evening(season, night) - 1


static func noon(season: StringName, night: int) -> int:
	return (int(of(season)["home"]) + market(season, night) - int(of(season)["together"]["hours"])) / 2


static func is_feast(season: StringName, day: int) -> bool:
	return of(season).has("feast") and int(of(season)["feast"]["day"]) == day


## What someone does at an hour: sleep, home, work, meal, together, market, evening or feast.
static func role(who: StringName, hour: int, night: int, season: StringName, day: int) -> StringName:
	var r := of(season)
	if hour >= night:
		return &"sleep"
	if hour >= evening(season, night):
		if is_feast(season, day):
			return &"feast"
		if who == COOK:
			return &"work"
		return &"home" if hour >= home_again(night) else &"evening"
	if who == COOK and hour != market(season, night):
		return &"work"
	if hour < int(r["home"]):
		return &"home"
	if hour == market(season, night):
		return &"market" if not who in NO_MARKET else &"work"
	if hour == noon(season, night):
		return &"meal"
	if hour >= market(season, night) - int(r["together"]["hours"]) and String(who) in r["together"]["who"]:
		return &"together"
	return &"work"


## What he works at now: {label, tool, clip, outdoors, at: [tiles]} or {.., place, pieces}.
static func job(d: TownsmanData, season: StringName, shared: bool) -> Dictionary:
	if shared:
		var t: Dictionary = of(season)["together"]
		if t["at"] is String:
			var task := _in_the_fields()
			if not task.is_empty():
				return task
			t = of(&"winter")["together"]
		return {"label": t["name"], "tool": Settlement.item(StringName(t["tool"])), "clip": t["clip"], "outdoors": true, "at": t["at"]}
	var jobs: Array = of(season)["work"].get(String(d.id), ["own"])
	var pick: Variant = jobs[randi() % jobs.size()]
	if pick is Dictionary:
		var out: Dictionary = (pick as Dictionary).duplicate()
		if out.get("at") is String: # "fields": whatever there is to do today
			out = _in_the_fields()
			if out.is_empty():
				return job(d, season, false) if jobs.size() > 1 else {"label": "COUNTING THE STORES", "tool": null, "clip": "", "outdoors": false, "place": "granary", "pieces": ["grain_bin"]}
			return out
		out["tool"] = Settlement.item(StringName(out["tool"])) if out["tool"] != "" else null
		return out
	var at: Array = []
	for s in d.spots:
		at.append([s.x, s.y])
	var own := {"label": "AT WORK", "tool": d.tool, "clip": d.work_clip, "outdoors": d.outdoors, "at": at}
	if at.is_empty():
		own.erase("at")
		own["place"] = d.workplace
		own["pieces"] = d.works_at
	return own


static func _in_the_fields() -> Dictionary:
	var task := TownField.now.work() if TownField.now else {}
	if not task.is_empty():
		task["outdoors"] = true
		task["tool"] = Settlement.item(task["tool"]) if task["tool"] != &"" else null
	return task


## Would a storm keep him in? (When all he could do is out of doors.)
static func outdoors(d: TownsmanData, season: StringName) -> bool:
	return (of(season)["work"].get(String(d.id), ["own"]) as Array).all(func(j: Variant) -> bool: return bool(j["outdoors"]) if j is Dictionary else d.outdoors)
