class_name ConquestDuels
extends Node
## Matches between hunters in the same world (co-op; group conquest_duels, made by Main; docs/conquest.md "Two hunters" and "More
## than two"): one against one, two against two, three or four each for himself (ConquestBook.Mode). In a game of more than two,
## townsfolk may take the seats that are left; at least two hunters always play. A seat is a hunter (his peer, int) or a townsman
## (his id, String).
## Everything goes over the host: he passes on challenges, keeps the armies to himself till both are ready, checks each against his
## own copy of that hunter's box, gives the dice, works the match out himself and writes it down. The two PCs (and whoever looks on)
## play the same match with the same numbers; what the host's copy says is what counts.

signal changed

const ASK_FOR := 30.0 ## s a challenge stands
const LAG := 6.0 ## s more than the time to set up before the host calls it off

var asked_by: int = 0 ## somebody wants to play with this PC's hunter
var asking: int = 0 ## and he with somebody
var plan: Dictionary = {} ## the game he is asked to or asks for: {"mode", "peers"}
var running: Array[Dictionary] = [] ## matches going on, for those who want to look on: {"mode", "peers", "names", "armies", "dice", "since" (ms)}
var stages: Array[DuelStage] = [] ## what is seen of them in the world
var _left: float = 0.0
var _shown: Array[Dictionary] = [] # the host's: {"id", "mode", "peers", "at", "left": [by seat]}
var _last_id: int = 0
var _host: Array[Dictionary] = [] # the host's, all by seat: {"mode", "peers", "armies", "dice", "left", "again"}
var _asked: Array[Dictionary] = [] # the host's: games not everybody has said yes to: {"from", "mode", "peers", "yes": [peers]}


func _ready() -> void:
	name = "ConquestDuels"
	add_to_group(&"conquest_duels")


static func of(tree: SceneTree) -> ConquestDuels:
	return tree.get_first_node_in_group(&"conquest_duels") as ConquestDuels


func _me() -> int:
	return multiplayer.get_unique_id()


func name_of(who: Variant) -> String:
	if not who is int:
		var town := ConquestClub.of(get_tree()).town
		return town.minds.called(StringName(who)) if town.folk.has(StringName(who)) else "?"
	return String(Coop.me.roster[who]["name"]).capitalize() if Coop.me.roster.has(who) else "Hunter"


func names_of(who: Array) -> Array:
	return who.map(func(p: Variant) -> String: return name_of(p))


## The hunters among them.
static func hunters_in(who: Array) -> Array:
	return who.filter(func(p: Variant) -> bool: return p is int)


## Does he stand at a table of hunters?
func seats_him(npc: StringName) -> bool:
	return stages.any(func(s: DuelStage) -> bool: return is_instance_valid(s) and String(npc) in s.peers)


## May that townsman play now? ["" or why not in a few words]
func why_not(npc: StringName) -> String:
	var club := ConquestClub.of(get_tree())
	var m := club.town.man(npc)
	if m == null:
		return "He is not here."
	var said: Array = club.answer(m)
	return "" if said[0] else {"never": "Does not play this game.", "cold": "Does not want to play with you.", "at_table": "Plays with somebody already.", "night": "Is asleep."}.get(said[1], "Can not play now.")


func _screen() -> ConquestScreen:
	return ConquestScreen.of(get_tree())


func is_busy(peer: int) -> bool:
	return not _of(peer).is_empty()


# ---------------------------------------------------------------- what a hunter does

func challenge(peer: int) -> void:
	invite(ConquestBook.Mode.DUEL, [_me(), peer])


## Asks all the hunters among `who` (by seat; the first is he himself) for a game of that kind.
func invite(mode: int, who: Array) -> void:
	var others := hunters_in(who).filter(func(p: int) -> bool: return p != _me())
	if asking or not Coop.active() or others.is_empty() or not others.all(func(p: int) -> bool: return Coop.me.roster.has(p)):
		return
	asking = others[0]
	plan = {"mode": mode, "peers": who}
	_left = ASK_FOR
	_send("ask", [mode, who])
	changed.emit()


func cancel() -> void:
	if asking:
		_send("cancel", [])
		asking = 0
		changed.emit()


func reply(yes: bool) -> void:
	if asked_by:
		_send("yes" if yes else "no", [])
		asked_by = 0
		changed.emit()


func ready_up(army: ConquestArmy, dice: int) -> void:
	Coop.me.send_own_state()
	_send("ready", [army.to_data(), dice])


func leave() -> void:
	_send("leave", [])


func again() -> void:
	_send("again", [])


func done(digest: int) -> void:
	_send("done", [digest])


## To the host (who may be this PC).
func _send(what: String, more: Array) -> void:
	if Coop.hosting():
		_at_host(_me(), what, more)
	else:
		Coop.ask(&"duel", [what, more])


func _tell(peer: int, what: String, more: Array) -> void:
	if peer == _me():
		_at_hunter(what, more)
	else:
		Coop.tell_to(peer, &"duel", [what, more])


func hear(sender: int, what: String, more: Array) -> void:
	if Coop.hosting():
		_at_host(sender, what, more)
	elif sender == 1:
		_at_hunter(what, more)


# ---------------------------------------------------------------- the host

## To everybody in the world.
func _tell_all(what: String, more: Array) -> void:
	_at_hunter(what, more)
	Coop.tell(&"duel", [what, more])


## A table for them: between them, or by the one who asked if they are far from each other.
func _show(mode: int, peers: Array) -> void:
	for s: Dictionary in _shown.duplicate():
		if s["peers"] == peers and s["mode"] == mode and not hunters_in(peers).any(func(p: int) -> bool: return s["left"][peers.find(p)]): # once more
			_tell_all("stage", [s["id"], mode, peers, names_of(peers), s["at"]])
			return
		if peers.any(func(p: Variant) -> bool: return p in s["peers"] and not s["left"][(s["peers"] as Array).find(p)]):
			_clear(s)
	var p := get_tree().get_first_node_in_group(&"player") as Player
	var spots: Array[Vector2] = []
	for peer: int in hunters_in(peers):
		var body := Coop.me.body(peer) if peer != _me() else null
		if peer != _me() and not is_instance_valid(body):
			return
		spots.append(p.global_position if peer == _me() else body.knight.global_position)
	var near := spots[0]
	if spots.all(func(o: Vector2) -> bool: return o.distance_to(spots[0]) < DuelStage.NEAR):
		near = spots.reduce(func(sum: Vector2, o: Vector2) -> Vector2: return sum + o, Vector2.ZERO) / spots.size()
	var at := DuelStage.find_room(p, near, mode)
	if at == Vector2.INF:
		return
	_last_id = randi() & 0xffffff # (their first words follow from it)
	_shown.append({"id": _last_id, "mode": mode, "peers": peers, "at": at, "left": peers.map(func(o: Variant) -> bool: return not o is int)})
	_tell_all("stage", [_last_id, mode, peers, names_of(peers), at])


func _clear(s: Dictionary) -> void:
	_shown.erase(s)
	_tell_all("unstage", [s["id"]])


func _went(peer: int) -> void:
	for s: Dictionary in _shown.duplicate():
		var i: int = (s["peers"] as Array).find(peer)
		if i >= 0:
			s["left"][i] = true
			if not false in s["left"]:
				_clear(s)


## Somebody has just come into the world: what is going on.
func welcome(peer: int) -> void:
	for s in _shown:
		_tell(peer, "stage", [s["id"], s["mode"], s["peers"], names_of(s["peers"]), s["at"]])
	for d in running:
		_tell(peer, "news", [d["mode"], d["peers"], d["names"], d["armies"], d["dice"], Time.get_ticks_msec() - int(d["since"])])


## The table at which that hunter stands now, null: none.
func stage_of(peer: int) -> DuelStage:
	for i in range(stages.size() - 1, -1, -1):
		var s := stages[i]
		if is_instance_valid(s) and peer in s.peers and s.here[s.peers.find(peer)]:
			return s
	return null


## The last match of that hunter which can still be looked at.
func match_of(peer: int) -> Dictionary:
	for i in range(running.size() - 1, -1, -1):
		if peer in running[i]["peers"]:
			return running[i]
	return {}


func _of(peer: int) -> Dictionary:
	for d in _host:
		if peer in d["peers"] and not peer in d["gone"]: # (whoever has left is free for another game, while his army fights on)
			return d
	return {}


func _box(peer: int) -> FigurineBox:
	return (get_tree().get_first_node_in_group(&"player") as Player).figurines if peer == _me() else ConquestClub.of(get_tree()).guest_box(peer)


## To all the other hunters of a game.
func _tell_others(d: Dictionary, but: int, what: String, more: Array) -> void:
	for p: int in hunters_in(d["peers"]):
		if p != but:
			_tell(p, what, more)


func _invitation(peer: int) -> Dictionary:
	for q in _asked:
		if peer in q["peers"]:
			return q
	return {}


## May they play that? The seats are as many as the game has, the hunters are here and free, and so are the townsfolk.
func _may(from: int, mode: int, who: Array) -> bool:
	if mode < 0 or mode > ConquestBook.Mode.FOUR or who.size() != ConquestBook.rules_for(mode).teams.size() or not from in who:
		return false
	var hunters := hunters_in(who)
	if hunters.size() < 2 or mode == ConquestBook.Mode.DUEL and hunters.size() != 2:
		return false # (with the townsfolk alone he plays one against one, by talking to them)
	for i in who.size():
		if who.find(who[i]) != i:
			return false
		if who[i] is int:
			if not Coop.me.roster.has(who[i]) or not bool(Coop.me.roster[who[i]]["here"]) or is_busy(who[i]) or not _invitation(who[i]).is_empty():
				return false
		elif why_not(StringName(who[i])) != "":
			return false
	return true


func _at_host(from: int, what: String, more: Array) -> void:
	if not Coop.me.roster.has(from):
		return
	var d := _of(from)
	var seat: int = (d["peers"] as Array).find(from) if not d.is_empty() else -1
	var asked := _invitation(from)
	match what:
		"ask": # [mode, who by seat]
			var who: Array = more[1]
			if not _may(from, int(more[0]), who):
				_tell(from, "no", ["busy"])
				return
			asked = {"from": from, "mode": int(more[0]), "peers": who, "yes": [from], "left": ASK_FOR + LAG}
			_asked.append(asked)
			_tell_others(asked, from, "ask", [from, asked["mode"], who])
		"cancel", "no":
			if asked.is_empty() or (what == "cancel") != (asked["from"] == from):
				return
			_asked.erase(asked)
			for p: int in hunters_in(asked["peers"]):
				if p == asked["from"] and p != from:
					_tell(p, "no", [name_of(from)])
				elif p != from:
					_tell(p, "cancel", [])
		"yes":
			if asked.is_empty() or from in asked["yes"]:
				return
			asked["yes"].append(from)
			if asked["yes"].size() < hunters_in(asked["peers"]).size():
				return
			_asked.erase(asked)
			if not _may(asked["from"], asked["mode"], asked["peers"]):
				_tell(asked["from"], "no", ["busy"])
				_tell_others(asked, asked["from"], "cancel", [])
				return
			d = {"mode": asked["mode"], "peers": asked["peers"], "gone": []}
			_host.append(d)
			_fresh(d)
		"ready": # [army, dice]
			if d.is_empty() or d["running"]:
				return
			var army := ConquestArmy.from_data(more[0])
			var wrong := ConquestDeployment.problems(army, ConquestBook.rules_for(d["mode"]), _box(from).owned)
			if not wrong.is_empty():
				_tell(from, "wrong", [wrong[0]])
				return
			d["armies"][seat] = army
			d["dice"][seat] = int(more[1]) ^ (randi() & 0x3fffffff) # (the host's own on top: nobody chooses them)
			_tell_others(d, from, "is_ready", [seat])
			if not null in d["armies"]:
				_run(d)
		"not_ready":
			if not d.is_empty() and not d["running"]:
				d["armies"][seat] = null
				_tell_others(d, from, "not_ready", [seat])
		"leave":
			_went(from)
			if d.is_empty():
				return
			var seen_it: bool = d["noted"] # he has seen the end: the other may go on watching
			if d["mode"] != ConquestBook.Mode.DUEL and d["running"]: # his army fights on without him
				_tell_others(d, from, "gone", ["went", seat])
				d["gone"].append(from)
				if hunters_in(d["peers"]).all(func(p: int) -> bool: return p in d["gone"]):
					_note(d, _result(d).winner)
					_drop(d)
				return
			if d["running"] and not d["noted"]: # he gives up
				_note(d, 1 - seat)
				_tell_all("forfeit", [d["peers"], 1 - seat])
			_tell_others(d, from, "gone", ["went" if seen_it else "left", seat])
			_drop(d)
		"done": # [digest]
			if not d.is_empty() and d["running"]:
				_note(d, _result(d).winner)
				if int(more[0]) != 0 and int(more[0]) != _result(d).digest: # his PC saw another fight: the host's is the right one
					_tell(from, "result", [_result(d).winner])
		"again":
			if not d.is_empty() and d["running"] and d["gone"].is_empty():
				d["again"][seat] = true
				if hunters_in(d["peers"]).all(func(p: int) -> bool: return d["again"][d["peers"].find(p)]):
					_fresh(d)
				else:
					_tell_others(d, from, "again", [seat])


func _fresh(d: Dictionary) -> void:
	var n: int = d["peers"].size()
	var rules := ConquestBook.rules_for(d["mode"])
	var none: Array = []
	none.resize(n)
	d.merge({"armies": none, "dice": none.map(func(_x: Variant) -> int: return 0), "again": none.map(func(_x: Variant) -> bool: return false), "running": false, "noted": false, "gone": [], "left": rules.ready_time + LAG}, true)
	var club := ConquestClub.of(get_tree())
	for i in n:
		if not d["peers"][i] is int: # a townsman: he has made up his mind at once
			d["dice"][i] = randi() & 0x3fffffff
			d["armies"][i] = club.army_for(StringName(d["peers"][i]), "", d["dice"][i], rules)
	_show(d["mode"], d["peers"])
	for i in n:
		if d["peers"][i] is int:
			_tell(d["peers"][i], "begin", [d["mode"], d["peers"], names_of(d["peers"]), i, rules.ready_time])


func _run(d: Dictionary) -> void:
	d["running"] = true
	var fighting: Array = d["armies"].duplicate()
	var dice: Array = d["dice"].duplicate()
	var rules := ConquestBook.rules_for(d["mode"])
	d["task"] = WorkerThreadPool.add_task(func() -> void: d["result"] = ConquestMatch.between_all(fighting, dice, rules)) # (it takes a while)
	var armies: Array = fighting.map(func(a: ConquestArmy) -> Array: return a.to_data())
	for p: int in hunters_in(d["peers"]):
		_tell(p, "fight", [armies, dice])
	_tell_all("news", [d["mode"], d["peers"], names_of(d["peers"]), armies, dice])


## How it ends, as the host has worked it out.
func _result(d: Dictionary) -> ConquestResult:
	if d.has("task"):
		WorkerThreadPool.wait_for_task_completion(d["task"])
		d.erase("task")
	return d["result"]


func _note(d: Dictionary, winner: int) -> void:
	if d["noted"]:
		return
	d["noted"] = true
	var club := ConquestClub.of(get_tree())
	var who: Array = d["peers"]
	var keys: Array = who.map(func(p: Variant) -> String: return String(p) if not p is int else Relations.ME if p == _me() else String(Coop.me.roster[p]["id"]) if Coop.me.roster.has(p) else "gone")
	var r := _result(d)
	if d["mode"] == ConquestBook.Mode.DUEL:
		club.records.note(keys[0], keys[1], winner, r.seconds, club.day(), names_of(who))
	else: # each hunter against each of the others who wasn't on his side: whoever lasted longer
		var teams := ConquestBook.rules_for(d["mode"]).teams
		for i in who.size():
			for k in range(i + 1, who.size()):
				if teams[i] == teams[k] or not (who[i] is int or who[k] is int):
					continue
				var better := -1 if winner < 0 and r.places.find(teams[i]) < 2 and r.places.find(teams[k]) < 2 else (0 if r.places.find(teams[i]) < r.places.find(teams[k]) else 1)
				club.records.note(keys[i], keys[k], better, r.seconds, club.day(), [name_of(who[i]), name_of(who[k])])
		for i in who.size():
			if not who[i] is int:
				club.sat_with(StringName(who[i]), range(who.size()).filter(func(k: int) -> bool: return who[k] is int and keys[k] != "gone").map(func(k: int) -> String: return keys[k]))
	club._touch()


func _drop(d: Dictionary) -> void:
	if d["running"]:
		_result(d)
	_host.erase(d)


func _process(delta: float) -> void:
	if not Coop.active():
		if asking or asked_by or not _host.is_empty() or not _asked.is_empty() or not running.is_empty():
			asking = 0
			asked_by = 0
			for d: Dictionary in _host.duplicate():
				_drop(d)
			_asked.clear()
			running.clear()
			_shown.clear()
			for s in stages:
				if is_instance_valid(s):
					s.vanish()
			stages.clear()
			changed.emit()
		return
	if asking or asked_by:
		_left -= delta
		if _left <= 0.0 or not Coop.me.roster.has(asking if asking else asked_by):
			if asked_by:
				reply(false)
			else:
				cancel()
	for i in range(running.size() - 1, -1, -1):
		if Time.get_ticks_msec() - int(running[i]["since"]) > 130000 or not hunters_in(running[i]["peers"]).any(func(p: int) -> bool: return Coop.me.roster.has(p)):
			running.remove_at(i)
			changed.emit()
	if not Coop.hosting():
		return
	for s: Dictionary in _shown.duplicate():
		for peer: int in hunters_in(s["peers"]):
			if not Coop.me.roster.has(peer):
				_went(peer)
	for q: Dictionary in _asked.duplicate():
		q["left"] = float(q["left"]) - delta
		if float(q["left"]) <= 0.0 or not hunters_in(q["peers"]).all(func(p: int) -> bool: return Coop.me.roster.has(p)):
			_asked.erase(q)
			for p: int in hunters_in(q["peers"]):
				if Coop.me.roster.has(p):
					_tell(p, "no" if p == q["from"] else "cancel", ["busy"])
	for d: Dictionary in _host.duplicate():
		var gone := -1
		for p: int in hunters_in(d["peers"]):
			if not Coop.me.roster.has(p) and not p in d["gone"]:
				gone = p
		if gone >= 0: # his line is dead: whoever is left has not lost
			var seat: int = d["peers"].find(gone)
			if d["mode"] != ConquestBook.Mode.DUEL and d["running"]:
				d["gone"].append(gone)
				_tell_others(d, gone, "gone", ["went", seat])
				if hunters_in(d["peers"]).all(func(p: int) -> bool: return p in d["gone"]):
					_drop(d)
				continue
			if d["running"] and not d["noted"]:
				_note(d, _result(d).winner)
			_tell_others(d, gone, "gone", ["lost", seat])
			_drop(d)
		elif not d["running"] and ConquestBook.rules().ready_time > 0.0:
			d["left"] = float(d["left"]) - delta
			if float(d["left"]) <= 0.0:
				_tell_others(d, 0, "gone", ["late", 0])
				_drop(d)


# ---------------------------------------------------------------- what a hunter hears

func _at_hunter(what: String, more: Array) -> void:
	var screen := _screen()
	match what:
		"ask":
			if screen.visible or asked_by or asking or (get_tree().get_first_node_in_group(&"player") as Player).is_knocked_out():
				_send("no", [])
				return
			asked_by = int(more[0])
			plan = {"mode": int(more[1]), "peers": more[2]}
			_left = ASK_FOR
			(get_tree().get_first_node_in_group(&"player") as Player).play_sound(&"pluck")
		"cancel":
			asked_by = 0
		"no":
			if asking:
				Coop.me.notice.emit("%s CAN'T PLAY NOW" % (name_of(asking) if more[0] == "busy" else String(more[0])).to_upper() if plan["mode"] == ConquestBook.Mode.DUEL or more[0] != "busy" else "SOMEBODY CAN'T PLAY NOW")
			asking = 0
		"begin": # [kind of game, who by seat, their names, his seat, s to set up]
			asking = 0
			asked_by = 0
			get_tree().call_group(&"hunter_talk", &"close")
			get_tree().call_group(&"conversation", &"close")
			screen.duel(int(more[0]), more[1], more[2], int(more[3]), float(more[4]))
		"news":
			running.append({"mode": int(more[0]), "peers": more[1], "names": more[2], "armies": more[3], "dice": more[4], "since": Time.get_ticks_msec() - (int(more[5]) if more.size() > 5 else 0)})
			for s in stages:
				if is_instance_valid(s) and s.peers == more[1]:
					s.fight(more[3], more[4], (Time.get_ticks_msec() - int(running[-1]["since"])) / 1000.0)
			screen.next_match(running[-1])
		"stage": # [its number, kind of game, who, their names, where]
			for s in stages:
				if is_instance_valid(s) and s.id == int(more[0]):
					s.set_up()
					changed.emit()
					return
			var stage := DuelStage.make(int(more[0]), int(more[1]), more[2], more[3], more[4])
			stages.append(stage)
			(get_tree().get_first_node_in_group(&"player") as Player).get_parent().add_child(stage)
			if stage.mine() < 0:
				Coop.me.notice.emit(("%s AND %s FIGHT AT THE BOARD" % [", ".join(more[3].slice(0, -1)), more[3][-1]]).to_upper())
		"unstage":
			for s: DuelStage in stages.duplicate():
				if not is_instance_valid(s) or s.id == int(more[0]):
					stages.erase(s)
					if is_instance_valid(s):
						s.vanish()
		"forfeit": # [who, who has won]
			for s in stages:
				if is_instance_valid(s) and s.peers == more[0]:
					s.forfeit(int(more[1]))
		_:
			screen.hear(what, more)
	changed.emit()
