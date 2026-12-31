class_name HunterTalk
extends Conversation
## F beside another hunter (co-op): the same close view as with the townsfolk (Conversation), with what one hunter may ask another:
## a duel with steel (KnightDuels), a game of Crown & Conquest, wherever they stand, or to look on at his. The answer comes from the other PC (ConquestDuels).
## In the HUD, made by Main; group hunter_talk.

const REACH := 26.0 ## px

var peer: int = 0
var _waiting: bool = false
var _steel_waits: bool = false


static func of(tree: SceneTree) -> HunterTalk:
	return tree.get_first_node_in_group(&"hunter_talk") as HunterTalk


func _ready() -> void:
	super()
	name = "HunterTalk"
	remove_from_group(&"conversation")
	add_to_group(&"hunter_talk")


func _duels() -> ConquestDuels:
	return ConquestDuels.of(get_tree())


## The hunter within reach of him, null: none.
static func beside(player: Player) -> RemotePlayer:
	var best: RemotePlayer = null
	if not Coop.active() or player == null or player.on_boards or player.is_riding() or player.in_boat() or KnightDuels.fights(player):
		return null
	for row: Array in Coop.me.others():
		var b := row[3] as RemotePlayer
		if b.knight.visible and not b.knight.is_knocked_out() and b.knight.global_position.distance_to(player.global_position) < REACH \
				and (best == null or b.knight.global_position.distance_to(player.global_position) < best.knight.global_position.distance_to(player.global_position)):
			best = b
	return best


## Does he look at the hunter beside him?
static func is_faced(player: Player) -> bool:
	var other := beside(player)
	if other == null:
		return false
	var way := other.knight.global_position - player.global_position
	return [0.0, PI / 4.0, -PI / 4.0].any(func(a: float) -> bool: return Player.facing_from(way.rotated(a)) == player.facing)


func interact(player: Player) -> bool:
	var other := beside(player)
	if other == null or visible or player.talking:
		return false
	_player = player
	peer = other.peer
	_waiting = false
	_steel_waits = false
	_step_in(other.knight)
	visible = true
	_open_words()
	return true


func _open_words() -> void:
	if KnightDuels.now.asked_by == peer:
		_say("%s wants to fight a duel with you. Nobody dies: who is down first gives up." % _name_of())
		return
	var stage := _duels().stage_of(peer)
	if stage and _duels().asked_by != peer:
		_say(("%s is in the middle of a fight with %s!" if stage.is_fighting() else "%s and %s stand at the board.") % [_name_of(), _others_there(stage)])
		return
	_say(("%s wants to play Crown & Conquest with you." % _name_of() + ("" if int(_duels().plan["mode"]) == ConquestBook.Mode.DUEL else " It is a game of %s." % DuelLobby.in_words(_duels(), _duels().plan))) if _duels().asked_by == peer else "What do you want to say to %s?" % _name_of())


## Who stands at that table with him.
func _others_there(stage: DuelStage) -> String:
	var them := range(stage.names.size()).filter(func(i: int) -> bool: return i != stage.peers.find(peer)).map(func(i: int) -> String: return stage.names[i])
	return " and ".join(them) if them.size() < 3 else "%s and %s" % [", ".join(them.slice(0, -1)), them[-1]]


func _leave() -> void:
	super()
	peer = 0


func _partner() -> Player:
	var b := Coop.me.body(peer) if peer and Coop.active() else null
	return b.knight if b and is_instance_valid(b) else null


func _name_of() -> String:
	return _duels().name_of(peer)


func _ink() -> Color:
	return Coop.me.body(peer).color()


func _say(words: String) -> void:
	_line = words
	_folded = _fold(words, 470.0)
	_letters = 0.0
	_list = choices()
	_at = 0


func choices() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var d := _duels()
	if step == "bye":
		return out
	var steel := KnightDuels.now
	if steel.asked_by == peer:
		out.append(_say_this("fight_yes", "Yes, let's fight!", "sword", true))
		out.append(_say_this("fight_no", "Not now, sorry.", "cross"))
	elif steel.asking == peer:
		out.append(_say_this("fight_cancel", "Never mind.", "cross"))
	elif d.asked_by == peer:
		out.append(_say_this("accept", "Yes, let's play!", "crown", true))
		out.append(_say_this("refuse", "Not now, sorry.", "cross"))
	elif d.asking == peer:
		out.append(_say_this("cancel", "Never mind.", "cross"))
	else:
		var stage := d.stage_of(peer)
		if stage and not _his_match().is_empty() and stage.run.game:
			out.append(_say_this("watch", "Let me watch!", "crown", true))
		if stage:
			out.append(_say_this("score", "Who is winning?", "book"))
		elif d.asking == 0 and d.asked_by == 0:
			if steel.is_free(_player) and steel.asking == 0 and steel.asked_by == 0:
				out.append(_say_this("fight", "Let's fight a duel, one against one.", "sword"))
			out.append(_say_this("play", "Let's play Crown & Conquest.", "crown"))
			out.append(_say_this("more", "Let's play it with more people.", "crown"))
		if stage == null and not _his_match().is_empty():
			out.append(_say_this("watch", "Can I watch your game?", "book"))
	out.append(_say_this("bye", "Goodbye.", "wave"))
	return out


func _say_this(id: String, text: String, picture: String, main: bool = false) -> Dictionary:
	return {"id": id, "text": text, "picture": picture, "main": main, "off": false}


func _his_match() -> Dictionary:
	return _duels().match_of(peer)


func choose(id: String) -> void:
	var d := _duels()
	var steel := KnightDuels.now
	match id:
		"fight":
			steel.challenge(peer)
			_steel_waits = steel.asking == peer
			_say("You ask %s for a duel. Wait for the answer." % _name_of())
		"fight_yes":
			steel.reply(true)
			close()
		"fight_no":
			steel.reply(false)
			_say("Another time, then.")
		"fight_cancel":
			_steel_waits = false
			steel.cancel()
			_say("Another time, then.")
		"play":
			d.challenge(peer)
			_waiting = d.asking == peer
			_say("You ask %s for a game. Wait for the answer." % _name_of())
		"more":
			var with := peer
			close()
			DuelLobby.of(get_tree()).open_with(with)
		"accept":
			d.reply(true)
			close()
		"refuse":
			d.reply(false)
			_say("Maybe later, then.")
		"cancel":
			_waiting = false
			d.cancel()
			_say("Maybe later, then.")
		"score":
			var stage := d.stage_of(peer)
			_say(stage.how_it_stands(peer) if stage else "We are done.")
		"watch":
			var game := _his_match()
			close()
			if not game.is_empty():
				ConquestScreen.of(get_tree()).watch_duel(game)
		_:
			close()


func _go_on(_delta: float) -> void:
	var d := _duels()
	if _waiting and d.asking != peer: # (a yes opens the board, and that closes this)
		_waiting = false
		_say("%s can't play now." % _name_of())
	if _steel_waits and KnightDuels.now.asking != peer: # (a yes starts the duel, and that closes this)
		_steel_waits = false
		_say("%s does not want to fight now." % _name_of())
	var now := choices()
	if now.size() != _list.size() or now[0]["id"] != _list[0]["id"]: # he has asked, or is playing
		if _duels().asked_by == peer or KnightDuels.now.asked_by == peer:
			_open_words()
		_list = now
		_at = 0
