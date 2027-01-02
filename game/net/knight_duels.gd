class_name KnightDuels
extends Node
## A duel with steel between two hunters (co-op; docs/coop.md "Duels"): one asks the other (F beside him: HunterTalk), he says yes, a ring is drawn round
## the two, they count to three and fight with all they have: weapon, skills, shield, dash. Whoever is down to nothing gives up (nobody dies and nothing is
## lost: both get back the health they came with), and so does who stays out of the ring. No potions, no food.
## The two PCs settle it between themselves: each strikes at a KnightFoe that stands for the other, and the one who is struck decides what it did to him
## (Player.take_hit: shield, dash, armor), so what counts is always what he saw himself. Made by Main; KnightDuels.now.

signal changed

enum Phase { NONE, COUNT, FIGHT, OVER }

const ASK_FOR := 30.0 ## s a challenge stands
const COUNT := 3.0
const RING := 150.0 ## px, how far from the middle
const OUTSIDE := 4.0 ## s he may stay out of it
const FAR := 60.0 ## px: so near they stand when one asks the other to fight
const HARM := 1.2 ## of what the blow would do to a monster
const AFTER := 0.22 ## s nothing more gets through after a blow (monsters: Player.invulnerable_time)
const FLINCH_REST := 1.5 ## s: he isn't thrown out of what he does more often than this
const STUN := 0.7 ## how long a full stun keeps him on his knee; again and again it gets shorter, then he is free of it for a while (Player.control)
const SLOW := 1.2
const STUN_REST := 1.8 ## s at least from one to the next, so he can always get up and away
const HARD := 220.0 ## a blow with so much knockback (Shield Sweep) moves him a little

static var now: KnightDuels

var asked_by: int = 0
var asking: int = 0
var peer: int = 0 ## whom he fights
var phase: Phase = Phase.NONE
var mid: Vector2
var won: bool = false
var said: String = "" ## how it ended
var score: Dictionary = {} ## peer -> [won, lost], since they met
var out_left: float = OUTSIDE
var time: float = 0.0 ## s of this phase

var _left: float = 0.0
var _foe: KnightFoe
var _ring: DuelRing
var _before: float = 0.0
var _flinch: float = 0.0
var _stun: float = 0.0
var _others: Dictionary = {} ## rings of others: the one who told of it -> DuelRing


func _ready() -> void:
	name = "KnightDuels"
	now = self


func _exit_tree() -> void:
	if now == self:
		now = null


func _me() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


func name_of(who: int) -> String:
	return String(Coop.me.roster[who]["name"]).capitalize() if Coop.me.roster.has(who) else "Hunter"


func rival() -> RemotePlayer:
	var b := Coop.me.body(peer) if peer and Coop.active() else null
	return b if is_instance_valid(b) else null


## Is this knight in the middle of a duel (the count included)?
static func fights(p: Player) -> bool:
	return now != null and p != null and not p.remote and now.phase in [Phase.COUNT, Phase.FIGHT] and p == now._me()


## Do these two fight each other now?
func against(a: Player, b: Player) -> bool:
	if not phase in [Phase.COUNT, Phase.FIGHT] or rival() == null or a == b:
		return false
	var two: Array[Player] = [_me(), rival().knight]
	return a in two and b in two


func is_free(p: Player) -> bool:
	return phase in [Phase.NONE, Phase.OVER] and p != null and not (p.is_knocked_out() or p.is_swimming() or p.in_boat() or p.is_riding() or p.on_boards or p.is_resting() or p.fishing_lock)


# ---------------------------------------------------------------- asking

func challenge(who: int) -> void:
	if asking or asked_by or not Coop.active() or not Coop.me.roster.has(who) or not is_free(_me()):
		return
	asking = who
	_left = ASK_FOR
	_tell(who, "ask", [])
	changed.emit()


func cancel() -> void:
	if asking:
		_tell(asking, "cancel", [])
		asking = 0
		changed.emit()


func reply(yes: bool) -> void:
	var who := asked_by
	asked_by = 0
	if who == 0:
		return
	var b := Coop.me.body(who)
	if not yes or not is_instance_valid(b) or not is_free(_me()):
		_tell(who, "no", [])
	elif b.knight.global_position.distance_to(_me().global_position) > FAR * 3.0:
		_tell(who, "no", [])
		Coop.me.notice.emit("%s is too far away." % name_of(who))
	else:
		var at := ((b.knight.global_position + _me().global_position) / 2.0).round()
		_tell(who, "yes", [at])
		_begin(who, at)
	changed.emit()


func _tell(who: int, what: String, more: Array) -> void:
	Coop.tell_to(who, &"spar", [what, more])


func hear(sender: int, what: String, more: Array) -> void:
	match what:
		"ask":
			if asked_by or asking or not is_free(_me()):
				_tell(sender, "no", [])
			else:
				asked_by = sender
				_left = ASK_FOR
				changed.emit()
		"cancel":
			if asked_by == sender:
				asked_by = 0
				changed.emit()
		"no":
			if asking == sender:
				asking = 0
				Coop.me.notice.emit("%s does not want to fight now." % name_of(sender))
				changed.emit()
		"yes":
			if asking == sender and is_free(_me()) and more.size() == 1 and more[0] is Vector2:
				asking = 0
				_begin(sender, more[0])
				changed.emit()
			else:
				_tell(sender, "off", [])
		"hit":
			if sender == peer and phase == Phase.FIGHT and more.size() == 3 and more[0] is float and more[1] is Vector2 and more[2] is Dictionary:
				_struck(more[0], more[1], more[2])
		"took":
			if sender == peer and is_instance_valid(_foe) and float(more[0]) > 0.0:
				_foe.show_harm(more[0], more[1])
		"yield": # he gave up: how
			if sender == peer and phase in [Phase.COUNT, Phase.FIGHT]:
				_end(true, String(more[0]))
		"off":
			if sender == peer and phase in [Phase.COUNT, Phase.FIGHT]:
				_end(false, "off")
		"ring": # two others fight there
			if _others.has(sender) and is_instance_valid(_others[sender]):
				(_others[sender] as DuelRing).go()
			_others.erase(sender)
			if more.size() == 2 and Coop.me.roster.has(int(more[1])):
				_others[sender] = DuelRing.lay(_me(), more[0], Coop.COLORS[int(Coop.me.roster[sender]["color"]) % Coop.COLORS.size()], Coop.COLORS[int(Coop.me.roster[int(more[1])]["color"]) % Coop.COLORS.size()])
		"result":
			if more.size() == 2:
				Coop.me.notice.emit("%s has won a duel against %s!" % [more[0], more[1]])


# ---------------------------------------------------------------- the fight

func _begin(who: int, at: Vector2) -> void:
	_clear()
	var p := _me()
	peer = who
	mid = at
	phase = Phase.COUNT
	time = 0.0
	won = false
	out_left = OUTSIDE
	_flinch = 0.0
	_stun = 0.0
	_before = p.health
	p.health = p.max_health
	p.stamina = p.max_stamina
	p.mana = p.max_mana
	p.restore_shield()
	p.boons.clear()
	p._restoring.clear()
	p.rest_skills()
	p.vitals_changed.emit()
	var talk := HunterTalk.of(get_tree())
	if talk and talk.visible:
		talk.close()
	p.set_combat_stance(true)
	var b := rival()
	if b:
		_foe = KnightFoe.make(b)
		p.get_parent().add_child(_foe)
	_ring = DuelRing.lay(p, mid, _color(multiplayer.get_unique_id()), _color(who))
	if multiplayer.get_unique_id() < who: # (one of the two tells the rest)
		for other: int in Coop.me.roster:
			if other != who and other != multiplayer.get_unique_id():
				_tell(other, "ring", [mid, who])


func _color(who: int) -> Color:
	return Coop.COLORS[int(Coop.me.roster[who]["color"]) % Coop.COLORS.size()] if Coop.me.roster.has(who) else Color.WHITE


func _process(delta: float) -> void:
	if asking or asked_by:
		_left -= delta
		if _left <= 0.0 or not Coop.active() or not Coop.me.roster.has(asking if asking else asked_by):
			asking = 0
			asked_by = 0
			changed.emit()
	if phase == Phase.NONE:
		return
	time += delta
	if phase == Phase.OVER:
		if time > 4.0:
			_clear()
		return
	var p := _me()
	if p == null or not Coop.active() or rival() == null or not Coop.me.roster.has(peer):
		_end(false, "off")
		return
	if phase == Phase.COUNT:
		p.boons.clear()
		if time >= COUNT:
			phase = Phase.FIGHT
			time = 0.0
			p._play_sound(&"guard_clash")
		return
	_flinch -= delta
	_stun -= delta
	if p.is_knocked_out():
		yield_up("down")
	elif p.global_position.distance_to(mid) > RING + 6.0:
		out_left -= delta
		if out_left <= 0.0:
			yield_up("ring")
	else:
		out_left = minf(out_left + delta * 0.5, OUTSIDE)


## This PC's blow meets the other (KnightFoe).
func strike(harm: float, from: Vector2, how: Dictionary) -> void:
	if phase == Phase.FIGHT:
		_tell(peer, "hit", [harm, from, how])


## The other's blow meets him.
func _struck(harm: float, from: Vector2, how: Dictionary) -> void:
	var p := _me()
	harm = clampf(harm, 0.0, 400.0) * HARM
	if bool(how.get("tick", false)):
		_tell(peer, "took", [harm, false])
		p.take_damage(harm)
		return
	if harm > 0.0:
		var had := p._invulnerable
		var kneeling := p.is_guard_broken()
		var took := p.take_hit(harm, from, _foe)
		if took <= 0.0:
			return
		p._invulnerable = maxf(had, AFTER)
		if phase != Phase.FIGHT:
			return
		_tell(peer, "took", [took, bool(how.get("crit", false))])
		if p.is_blocking() or (p.is_guard_broken() and not kneeling): # it went into his shield
			return
		if float(how.get("push", 0.0)) >= HARD:
			p.shove((p.global_position - from).normalized() * 190.0)
	elif p.is_dashing() or p.is_blocking():
		return
	if bool(how.get("stun", false)) and _stun <= 0.0:
		_stun = STUN_REST
		var down := p.control.apply(&"stun", STUN * float(how.get("much", 1.0)), Time.get_ticks_msec() / 1000.0)
		if down > 0.0:
			p.fall_to_knee(down)
	if bool(how.get("slow", false)):
		p.chill(p.control.apply(&"slow", SLOW * float(how.get("much", 1.0)), Time.get_ticks_msec() / 1000.0))


## Does a blow throw him out of what he does? Not every one: two blades would take turns at holding each other still.
func flinches() -> bool:
	if _flinch > 0.0:
		return false
	_flinch = FLINCH_REST
	return true


## He gives up: "down" (nothing left), "ring" (stayed outside).
func yield_up(how: String) -> void:
	if phase in [Phase.COUNT, Phase.FIGHT]:
		_tell(peer, "yield", [how])
		_end(false, how)


func _end(win: bool, how: String) -> void:
	var p := _me()
	var other := name_of(peer)
	phase = Phase.OVER
	time = 0.0
	won = win
	if how == "off":
		said = "The duel is over."
	elif win:
		said = "You win the duel!" if how == "down" else "%s left the ring. You win!" % other
	else:
		said = "%s wins the duel." % other if how == "down" else "You left the ring. %s wins." % other
	if how != "off":
		var s: Array = score.get(peer, [0, 0])
		s[0 if win else 1] += 1
		score[peer] = s
		if win:
			for who: int in Coop.me.roster:
				if who != peer and who != multiplayer.get_unique_id():
					_tell(who, "result", [name_of(multiplayer.get_unique_id()), other])
	if is_instance_valid(_foe):
		_foe.queue_free()
	_foe = null
	if is_instance_valid(_ring):
		_ring.go()
	_ring = null
	if Coop.active() and multiplayer.get_unique_id() < peer:
		for who: int in Coop.me.roster:
			if who != peer and who != multiplayer.get_unique_id():
				_tell(who, "ring", [])
	if p and not p.is_knocked_out():
		if not win and how == "down":
			p.fall_to_knee(1.6)
			SpeechBubble.say(p, "I give up! Well fought.")
			Coop.tell(&"chat", ["I give up! Well fought.", ""])
		p.boons.clear()
		p.health = clampf(_before, 1.0, p.max_health)
		p._poison = 0.0
		p.restore_shield()
		p._invulnerable = 2.0
		p.vitals_changed.emit()
		p._play_sound(&"shield_ready" if win else &"trunk_knock")
	changed.emit()


func _clear() -> void:
	phase = Phase.NONE
	peer = 0
	if is_instance_valid(_foe):
		_foe.queue_free()
	if is_instance_valid(_ring):
		_ring.go()
	_foe = null
	_ring = null
