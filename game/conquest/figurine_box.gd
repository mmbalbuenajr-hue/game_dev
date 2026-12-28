class_name FigurineBox
extends RefCounted
## Somebody's own figurines and the armies he has set up (Player.figurines; one for each townsman in ConquestClub). They are his
## for good: only selling or trading takes one away (`take`), never a match. A match lends those on the board, so that they can't
## stand on two at once. Every way to get one goes through `add` (`how`: &"starter", &"bought", &"traded"; later &"quest",
## &"chest", &"dungeon", &"boss", &"gift").

signal changed
## He got some: for the notice on the screen (FigurineNews).
signal gained(id: StringName, n: int, how: StringName, is_new: bool)

const MOST_ARMIES := 12
const REMEMBERS := 40 ## how many times getting something are kept
const STARTER := {&"militia": 3, &"shield_bearer": 2, &"foot_archer": 2, &"spearman": 2, &"recruit_knight": 1, &"scout": 1, &"axeman": 1}
const STARTER_ARMY := [["shield_bearer", 3, 0], ["shield_bearer", 4, 0], ["militia", 2, 0], ["militia", 5, 0], ["recruit_knight", 6, 0], ["axeman", 1, 0], ["militia", 4, 1], ["spearman", 3, 1],
	["spearman", 5, 1], ["scout", 7, 1], ["foot_archer", 3, 2], ["foot_archer", 4, 2]]

var owned: Dictionary = {} ## figurine id -> how many
var seen: Dictionary = {} ## figurine id -> true: he has met it (owned once, bought, fought against, looked at)
var favourites: Array[StringName] = []
var story: Array[Dictionary] = [] ## how he got them, newest first: {"id", "n", "how", "day"}
var armies: Array[Dictionary] = [] ## {"name": String, "army": ConquestArmy}
var chosen: int = 0
var band := ConquestArmy.new() ## his small army for battles of more than two (ConquestRules.is_big): other rows, fewer points
var with_band: bool = false ## that is the one he sets up now: `army` means it
var has_starter: bool = false
var _lent: Dictionary = {}
var _trial: Dictionary = {} # id -> how many of `owned` are only there for testing (ConquestRules.all_figurines)
var _trial_seen: Dictionary = {} # those he knows only because of that


## A player's box: with the free figurines everybody begins with.
static func fresh() -> FigurineBox:
	var b := FigurineBox.new()
	b.give_starter()
	b.lend_all()
	return b


## For testing: he can play with every figurine there is, three of each (one, if only one may stand in an army).
func lend_all() -> void:
	if not ConquestBook.rules().all_figurines:
		return
	for d in ConquestBook.units():
		var more := (1 if d.most_in_army == 1 else 3) - count(d.id)
		if more > 0:
			_trial[d.id] = int(_trial.get(d.id, 0)) + more
			owned[d.id] = count(d.id) + more
		if not seen.has(d.id):
			seen[d.id] = true
			_trial_seen[d.id] = true
	changed.emit()


## Some of everything (the test board).
static func full() -> FigurineBox:
	var b := FigurineBox.new()
	for d in ConquestBook.units():
		b.owned[d.id] = 1 if d.most_in_army == 1 else 3
		b.seen[d.id] = true
	for i in 3:
		b.armies.append({"name": "Test %d" % (i + 1), "army": ConquestArmy.new()})
	return b


## Once in a life.
func give_starter() -> bool:
	if has_starter:
		return false
	has_starter = true
	for id: StringName in STARTER:
		owned[id] = int(owned.get(id, 0)) + int(STARTER[id])
		seen[id] = true
	story.push_front({"id": &"militia", "n": 12, "how": &"starter", "day": 1})
	if armies.is_empty():
		armies.append({"name": "First army", "army": ConquestArmy.from_data(STARTER_ARMY)})
	changed.emit()
	return true


func count(id: StringName) -> int:
	return int(owned.get(id, 0))


func add(id: StringName, n: int = 1, how: StringName = &"bought", day: int = 0) -> void:
	if n <= 0 or ConquestBook.unit(id) == null:
		return
	var is_new := count(id) == int(_trial.get(id, 0)) and not story.any(func(s: Dictionary) -> bool: return s["id"] == id)
	owned[id] = count(id) + n
	see(id)
	story.push_front({"id": id, "n": n, "how": how, "day": day})
	if story.size() > REMEMBERS:
		story.pop_back()
	gained.emit(id, n, how, is_new)
	changed.emit()


## Gives some away for good. False (and nothing happens) if he hasn't that many to spare.
func take(id: StringName, n: int = 1) -> bool:
	if n <= 0 or int(mine().get(id, 0)) < n:
		return false
	owned[id] = count(id) - n
	if owned[id] == 0:
		owned.erase(id)
	changed.emit()
	return true


func see(id: StringName) -> void:
	if ConquestBook.unit(id):
		seen[id] = true
		_trial_seen.erase(id)


func toggle_favourite(id: StringName) -> void:
	if id in favourites:
		favourites.erase(id)
	else:
		favourites.append(id)
	changed.emit()


## How many different ones he has: of all, or of those `which` says yes to. [has, there are]
func progress(which: Callable = Callable()) -> Vector2i:
	var out := Vector2i.ZERO
	for d in ConquestBook.units():
		if not which.is_valid() or which.call(d):
			out += Vector2i(1 if count(d.id) > 0 else 0, 1)
	return out


# ---------------------------------------------------------------- armies

func army() -> ConquestArmy:
	if with_band:
		return band
	if armies.is_empty():
		armies.append({"name": "Army 1", "army": ConquestArmy.new()})
	chosen = clampi(chosen, 0, armies.size() - 1)
	return armies[chosen]["army"]


func set_army(a: ConquestArmy) -> void:
	if with_band:
		band = a
		changed.emit()
		return
	army()
	armies[chosen]["army"] = a
	changed.emit()


func new_army(name_: String = "", like: ConquestArmy = null) -> bool:
	if armies.size() >= MOST_ARMIES:
		return false
	armies.append({"name": name_ if name_ != "" else "Army %d" % (armies.size() + 1), "army": like.copy() if like else ConquestArmy.new()})
	chosen = armies.size() - 1
	changed.emit()
	return true


func delete_army() -> void:
	if not armies.is_empty():
		armies.remove_at(chosen)
	army()
	changed.emit()


func rename_army(name_: String) -> void:
	army()
	armies[chosen]["name"] = clean(name_)
	changed.emit()


static func clean(name_: String) -> String:
	var out := ""
	for c in name_.strip_edges().left(18):
		if c.unicode_at(0) >= 32 and c.unicode_at(0) < 127:
			out += c
	return out if out != "" else "Army"


## What is wrong with one of his armies now (he may have sold one that stood in it); empty: it may fight.
func problems(i: int = -1) -> Array[String]:
	army()
	return ConquestDeployment.problems(armies[chosen if i < 0 else i]["army"], ConquestBook.rules(), spare())


## How many of each he can sell or swap now: not those on a board, nor those that are only there for testing.
func mine() -> Dictionary:
	var out := spare()
	for id: StringName in _trial:
		out[id] = mini(int(out[id]), count(id) - int(_trial[id]))
	return out


## How many of each he can put on a board now.
func spare() -> Dictionary:
	var out := {}
	for d in ConquestBook.units():
		out[d.id] = count(d.id) - int(_lent.get(d.id, 0))
	return out


func lend(a: ConquestArmy) -> void:
	for u in a.units:
		_lent[u["id"]] = int(_lent.get(u["id"], 0)) + 1


func give_back() -> void:
	_lent.clear()


# ---------------------------------------------------------------- saving

func save_state() -> Dictionary:
	var had := {}
	for id: StringName in owned:
		if count(id) > int(_trial.get(id, 0)):
			had[String(id)] = count(id) - int(_trial.get(id, 0))
	return {"owned": had, "seen": seen.keys().filter(func(k: StringName) -> bool: return not _trial_seen.has(k)).map(func(k: StringName) -> String: return String(k)), "favourites": favourites.map(func(k: StringName) -> String: return String(k)),
		"story": story.map(func(s: Dictionary) -> Array: return [String(s["id"]), s["n"], String(s["how"]), s["day"]]), "chosen": chosen, "band": band.to_data(), "starter": has_starter,
		"armies": armies.map(func(a: Dictionary) -> Array: return [a["name"], (a["army"] as ConquestArmy).to_data()])}


## A player's from a save. One from before there were figurines gets the free ones now.
func load_state(state: Dictionary, a_players: bool = true) -> void:
	_lent.clear()
	_trial.clear()
	_trial_seen.clear()
	owned.clear()
	seen.clear()
	favourites.clear()
	story.clear()
	armies.clear()
	for id: Variant in state.get("owned", {}):
		var n := int(state["owned"][id])
		if ConquestBook.unit(StringName(str(id))) and n > 0:
			owned[StringName(str(id))] = mini(n, 9999)
			seen[StringName(str(id))] = true
	for id: Variant in state.get("seen", []):
		see(StringName(str(id)))
	for id: Variant in state.get("favourites", []):
		if ConquestBook.unit(StringName(str(id))):
			favourites.append(StringName(str(id)))
	for s: Variant in state.get("story", []):
		if s is Array and (s as Array).size() == 4:
			story.append({"id": StringName(str(s[0])), "n": int(s[1]), "how": StringName(str(s[2])), "day": int(s[3])})
	for a: Variant in state.get("armies", []):
		if a is Array and (a as Array).size() == 2 and a[1] is Array and armies.size() < MOST_ARMIES:
			armies.append({"name": clean(str(a[0])), "army": ConquestArmy.from_data(a[1])})
	chosen = int(state.get("chosen", 0))
	band = ConquestArmy.from_data(state["band"]) if state.get("band") is Array else ConquestArmy.new()
	with_band = false
	has_starter = bool(state.get("starter", false))
	if a_players:
		give_starter()
		lend_all()
	changed.emit()
