class_name ConquestDuels
extends Node
## Matches between two hunters in the same world (co-op; group conquest_duels, made by Main; docs/conquest.md "Two hunters").
## Everything goes over the host: he passes on challenges, keeps the armies to himself till both are ready, checks each against his
## own copy of that hunter's box, gives the dice, works the match out himself and writes it down. The two PCs (and whoever looks on)
## play the same match with the same numbers; what the host's copy says is what counts.

signal changed

const ASK_FOR := 30.0 ## s a challenge stands
const LAG := 6.0 ## s more than the time to set up before the host calls it off

var asked_by: int = 0 ## somebody wants to play with this PC's hunter
var asking: int = 0 ## and he with somebody
var running: Array[Dictionary] = [] ## matches going on, for those who want to look on: {"a", "b" (peers), "names", "armies", "dice", "since" (ms)}
var stages: Array[DuelStage] = [] ## what is seen of them in the world
var _left: float = 0.0
var _shown: Array[Dictionary] = [] # the host's: {"id", "peers", "at", "left": [false, false]}
var _last_id: int = 0
var _host: Array[Dictionary] = [] # the host's: {"peers": [a, b], "armies": [null, null], "dice", "left", "ready", "again": [false, false]}


func _ready() -> void:
	name = "ConquestDuels"
	add_to_group(&"conquest_duels")


static func of(tree: SceneTree) -> ConquestDuels:
	return tree.get_first_node_in_group(&"conquest_duels") as ConquestDuels


func _me() -> int:
	return multiplayer.get_unique_id()


func name_of(peer: int) -> String:
	return String(Coop.me.roster[peer]["name"]).capitalize() if Coop.me.roster.has(peer) else "Hunter"


func _screen() -> ConquestScreen:
	return ConquestScreen.of(get_tree())


func is_busy(peer: int) -> bool:
	return _host.any(func(d: Dictionary) -> bool: return peer in d["peers"])


# ---------------------------------------------------------------- what a hunter does

func challenge(peer: int) -> void:
	if asking or not Coop.active() or not Coop.me.roster.has(peer):
		return
	asking = peer
	_left = ASK_FOR
	_send("ask", [peer])
	changed.emit()


func cancel() -> void:
	if asking:
		_send("cancel", [asking])
		asking = 0
		changed.emit()


func reply(yes: bool) -> void:
	if asked_by:
		_send("yes" if yes else "no", [asked_by])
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


## A table for the two: between them, or by the one who asked if they are far from each other.
func _show(peers: Array) -> void:
	for s: Dictionary in _shown.duplicate():
		if s["peers"] == peers and not s["left"][0] and not s["left"][1]: # once more
			_tell_all("stage", [s["id"], peers, [name_of(peers[0]), name_of(peers[1])], s["at"]])
			return
		if peers.any(func(p: int) -> bool: return p in s["peers"]):
			_clear(s)
	var p := get_tree().get_first_node_in_group(&"player") as Player
	var spots: Array[Vector2] = []
	for peer: int in peers:
		var body := Coop.me.body(peer) if peer != _me() else null
		if peer != _me() and not is_instance_valid(body):
			return
		spots.append(p.global_position if peer == _me() else body.knight.global_position)
	var at := DuelStage.find_room(p, (spots[0] + spots[1]) / 2.0 if spots[0].distance_to(spots[1]) < DuelStage.NEAR else spots[0])
	if at == Vector2.INF:
		return
	_last_id = randi() & 0xffffff # (their first words follow from it)
	_shown.append({"id": _last_id, "peers": peers, "at": at, "left": [false, false]})
	_tell_all("stage", [_last_id, peers, [name_of(peers[0]), name_of(peers[1])], at])


func _clear(s: Dictionary) -> void:
	_shown.erase(s)
	_tell_all("unstage", [s["id"]])


func _went(peer: int) -> void:
	for s: Dictionary in _shown.duplicate():
		var i: int = (s["peers"] as Array).find(peer)
		if i >= 0:
			s["left"][i] = true
			if s["left"][0] and s["left"][1]:
				_clear(s)


## Somebody has just come into the world: what is going on.
func welcome(peer: int) -> void:
	for s in _shown:
		_tell(peer, "stage", [s["id"], s["peers"], [name_of(s["peers"][0]), name_of(s["peers"][1])], s["at"]])
	for d in running:
		_tell(peer, "news", [d["peers"], d["names"], d["armies"], d["dice"], Time.get_ticks_msec() - int(d["since"])])


## The table at which that hunter stands now, null: none.
func stage_of(peer: int) -> DuelStage:
	for s in stages:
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
		if peer in d["peers"]:
			return d
	return {}


func _box(peer: int) -> FigurineBox:
	return (get_tree().get_first_node_in_group(&"player") as Player).figurines if peer == _me() else ConquestClub.of(get_tree()).guest_box(peer)


func _at_host(from: int, what: String, more: Array) -> void:
	if not Coop.me.roster.has(from):
		return
	var d := _of(from)
	var other := 0
	if not d.is_empty():
		other = d["peers"][1 - (d["peers"] as Array).find(from)]
	match what:
		"ask":
			var to := int(more[0])
			if not Coop.me.roster.has(to) or to == from or not bool(Coop.me.roster[to]["here"]) or is_busy(to) or is_busy(from):
				_tell(from, "no", ["busy"])
			else:
				_tell(to, "ask", [from])
		"cancel":
			_tell(int(more[0]), "cancel", [from])
		"no":
			_tell(int(more[0]), "no", ["no"])
		"yes":
			var to := int(more[0])
			if not Coop.me.roster.has(to) or is_busy(to) or is_busy(from):
				_tell(from, "no", ["busy"])
				return
			d = {"peers": [to, from]}
			_host.append(d)
			_fresh(d)
		"ready": # [army, dice]
			if d.is_empty() or d["running"]:
				return
			var side: int = (d["peers"] as Array).find(from)
			var army := ConquestArmy.from_data(more[0])
			var wrong := ConquestDeployment.problems(army, ConquestBook.rules(), _box(from).owned)
			if not wrong.is_empty():
				_tell(from, "wrong", [wrong[0]])
				return
			d["armies"][side] = army
			d["dice"][side] = int(more[1]) ^ (randi() & 0x3fffffff) # (the host's own on top: nobody chooses them)
			_tell(other, "is_ready", [])
			if d["armies"][0] and d["armies"][1]:
				_run(d)
		"not_ready":
			if not d.is_empty() and not d["running"]:
				d["armies"][(d["peers"] as Array).find(from)] = null
				_tell(other, "not_ready", [])
		"leave":
			_went(from)
			if not d.is_empty():
				var seen_it: bool = d["noted"] # he has seen the end: the other may go on watching
				if d["running"] and not d["noted"]: # he gives up
					_note(d, 1 - (d["peers"] as Array).find(from))
					_tell_all("forfeit", [d["peers"], 1 - (d["peers"] as Array).find(from)])
				_tell(other, "gone", ["went" if seen_it else "left"])
				_drop(d)
		"done": # [digest]
			if not d.is_empty() and d["running"]:
				_note(d, (d["result"] as ConquestResult).winner)
				if int(more[0]) != 0 and int(more[0]) != (d["result"] as ConquestResult).digest: # his PC saw another fight: the host's is the right one
					_tell(from, "result", [(d["result"] as ConquestResult).winner])
		"again":
			if not d.is_empty() and d["running"]:
				d["again"][(d["peers"] as Array).find(from)] = true
				if d["again"][0] and d["again"][1]:
					_fresh(d)
				else:
					_tell(other, "again", [])


func _fresh(d: Dictionary) -> void:
	d.merge({"armies": [null, null], "dice": [0, 0], "again": [false, false], "running": false, "noted": false, "left": ConquestBook.rules().ready_time + LAG}, true)
	_show(d["peers"])
	for i in 2:
		_tell(d["peers"][i], "begin", [d["peers"][1 - i], i, ConquestBook.rules().ready_time])


func _run(d: Dictionary) -> void:
	d["running"] = true
	d["result"] = ConquestMatch.between_two(d["armies"][0], d["armies"][1], d["dice"][0], null, d["dice"][1])
	var armies := [(d["armies"][0] as ConquestArmy).to_data(), (d["armies"][1] as ConquestArmy).to_data()]
	for i in 2:
		_tell(d["peers"][i], "fight", [armies, d["dice"]])
	var news := [d["peers"], [name_of(d["peers"][0]), name_of(d["peers"][1])], armies, d["dice"]]
	_at_hunter("news", news)
	Coop.tell(&"duel", ["news", news])


func _note(d: Dictionary, winner: int) -> void:
	if d["noted"]:
		return
	d["noted"] = true
	var club := ConquestClub.of(get_tree())
	var keys: Array = (d["peers"] as Array).map(func(p: int) -> String: return Relations.ME if p == _me() else String(Coop.me.roster[p]["id"]) if Coop.me.roster.has(p) else "gone")
	club.records.note(keys[0], keys[1], winner, (d["result"] as ConquestResult).seconds, club.day(), [name_of(d["peers"][0]), name_of(d["peers"][1])])
	club._touch()


func _drop(d: Dictionary) -> void:
	_host.erase(d)


func _process(delta: float) -> void:
	if not Coop.active():
		if asking or asked_by or not _host.is_empty() or not running.is_empty():
			asking = 0
			asked_by = 0
			_host.clear()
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
		if Time.get_ticks_msec() - int(running[i]["since"]) > 130000 or not running[i]["peers"].any(func(p: int) -> bool: return Coop.me.roster.has(p)):
			running.remove_at(i)
			changed.emit()
	if not Coop.hosting():
		return
	for s: Dictionary in _shown.duplicate():
		for peer: int in s["peers"]:
			if not Coop.me.roster.has(peer):
				_went(peer)
	for d: Dictionary in _host.duplicate():
		var gone := -1
		for i in 2:
			if not Coop.me.roster.has(d["peers"][i]):
				gone = i
		if gone >= 0: # his line is dead: whoever is left has not lost
			if d["running"] and not d["noted"]:
				_note(d, (d["result"] as ConquestResult).winner)
			_tell(d["peers"][1 - gone], "gone", ["lost"])
			_drop(d)
		elif not d["running"] and ConquestBook.rules().ready_time > 0.0:
			d["left"] = float(d["left"]) - delta
			if float(d["left"]) <= 0.0:
				for i in 2:
					_tell(d["peers"][i], "gone", ["late"])
				_drop(d)


# ---------------------------------------------------------------- what a hunter hears

func _at_hunter(what: String, more: Array) -> void:
	var screen := _screen()
	match what:
		"ask":
			if screen.visible or asked_by or asking or (get_tree().get_first_node_in_group(&"player") as Player).is_knocked_out():
				_send("no", [more[0]])
				return
			asked_by = int(more[0])
			_left = ASK_FOR
			(get_tree().get_first_node_in_group(&"player") as Player).play_sound(&"pluck")
		"cancel":
			asked_by = 0
		"no":
			if asking:
				Coop.me.notice.emit("%s CAN'T PLAY NOW" % name_of(asking).to_upper())
			asking = 0
		"begin": # [with whom, his side, s to set up]
			asking = 0
			asked_by = 0
			get_tree().call_group(&"hunter_talk", &"close")
			get_tree().call_group(&"conversation", &"close")
			screen.duel(int(more[0]), int(more[1]), float(more[2]))
		"news":
			running.append({"peers": more[0], "names": more[1], "armies": more[2], "dice": more[3], "since": Time.get_ticks_msec() - (int(more[4]) if more.size() > 4 else 0)})
			for s in stages:
				if is_instance_valid(s) and s.peers == more[0]:
					s.fight(more[2], more[3], (Time.get_ticks_msec() - int(running[-1]["since"])) / 1000.0)
			screen.next_match(running[-1])
		"stage": # [its number, who, their names, where]
			for s in stages:
				if is_instance_valid(s) and s.id == int(more[0]):
					s.set_up()
					changed.emit()
					return
			var stage := DuelStage.make(int(more[0]), more[1], more[2], more[3])
			stages.append(stage)
			(get_tree().get_first_node_in_group(&"player") as Player).get_parent().add_child(stage)
			if stage.mine() < 0:
				Coop.me.notice.emit(("%s AND %s FIGHT AT THE BOARD" % more[2]).to_upper())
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
