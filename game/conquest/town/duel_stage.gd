class_name DuelStage
extends Node2D
## What the others see of a match between two hunters (docs/conquest.md "Two hunters"): a table with the board appears, the two stand
## at either end of it in combat stance, the little figures fight on it, and the two throw words at each other. One on every PC, put
## there by the host's word (ConquestDuels "stage"); each plays the same match along, so all see and hear the same.
## Whoever stands by talks to one of the two (F, HunterTalk) and looks on.

signal said(side: int, words: String)

const LINES := "res://data/conquest/duel_banter.json"
const APART := 38.0 ## px from the middle of the table to each of the two
const NEAR := 110.0 ## closer than that they walk there, else they appear
const ROOM := [Vector2(-APART, 2), Vector2(APART, 2), Vector2(-20, 0), Vector2(20, 0), Vector2(0, 0), Vector2(0, 14)]
const TABLE := Rect2(246, 232, 48, 34) ## in home.png, without its stools
const REVEAL := 3.2 ## s from both armies on the table to the first blow (ConquestScreen._reveal)
const GAP := 2.4 ## s at least between two who begin to talk
const ANSWER := 1.9
const QUIET := 6.5 ## after so long without news they think of something

static var _lines: Dictionary = {}

var id: int = 0
var peers: Array = [0, 0]
var names: Array = ["", ""]
var run: ConquestTableGame ## the match, played along
var log: Array[Dictionary] = [] ## {"side", "text", "t" (ms), "end" (it tells how it ended)}
var here: Array[bool] = [true, true] ## who still stands there
var stand_ins: Dictionary = {} ## peer -> Player (tests)
var _view: ConquestTableView
var _rng := RandomNumberGenerator.new()
var _due: Array = [] # what they will say: [s (of `_t`), side, words, is it about the end]
var _t: float = 0.0
var _free_at: float = 0.0
var _news: Dictionary = {} # the best thing to talk about: {"kind", "side", "unit", "weight", "at"}
var _used: Dictionary = {}
var _leads: int = -1 # who was clearly ahead
var _was_close: bool = false
var _mute: bool = false # catching up
var _home := Vector2.INF # where he goes back to, if he was brought here
var _placed: bool = false
var _sat: bool = false # his board has been open
var _age: float = 0.0
var _body: StaticBody2D


static func make(id_: int, who: Array, called: Array, at: Vector2) -> DuelStage:
	var s := DuelStage.new()
	s.id = id_
	s.peers = who
	s.names = called
	s.position = at.round()
	return s


func _ready() -> void:
	name = "DuelStage%d" % id
	add_to_group(&"duel_stage")
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _lines.is_empty():
		_lines = JSON.parse_string(FileAccess.get_file_as_string(LINES))
	run = ConquestTableGame.new()
	run.copy = true
	run.ticked.connect(_on_ticked)
	_view = ConquestTableView.new()
	_view.g = run
	_view.position = Vector2(0, 0.4)
	add_child(_view)
	_appear()
	_take_place()
	set_up()


## They set up (a new game, or once more): the board is empty, and they warm up.
func set_up() -> void:
	run.game = null
	run.state = ConquestTableGame.State.COMING
	_due.clear()
	_news = {}
	_t = 0.0
	_leads = -1
	_was_close = false
	_mute = false
	_rng.seed = hash([id, "setup", _used.size()])
	var at := 2.2
	for i in 4: # not without end
		at = _talk("setup", _rng.randi_range(0, 1), "", at) + _rng.randf_range(7.0, 11.0)


## Both are ready (ConquestDuels "news"): `behind` s ago.
func fight(armies: Array, dice: Array, behind: float) -> void:
	run.game = ConquestMatch.make(names[0], names[1])
	for i in 2:
		run.armies[i] = ConquestArmy.from_data(armies[i])
		if not run.game.ready_up(i, run.armies[i], int(dice[i])).is_empty():
			run.game = null
			return
	run.state = ConquestTableGame.State.SETUP
	run.t = ConquestTableGame.SETUP - REVEAL
	run._ticks = 0.0
	_due.clear()
	_used.clear()
	_news = {}
	_leads = -1
	_was_close = false
	_t = -REVEAL
	_free_at = 0.0
	_rng.seed = hash([int(dice[0]), int(dice[1])])
	_talk("start", _rng.randi_range(0, 1), "", -0.6)
	_mute = true
	if behind > REVEAL:
		run.begin()
		_t = 0.0
		for i in int((behind - REVEAL) * _pace()):
			if run.state != ConquestTableGame.State.FIGHT:
				break
			run.step()
	else:
		run.t += behind
		_t += behind
	_mute = false


## One of them has left before the end: the other has won.
func forfeit(winner: int) -> void:
	if run.state == ConquestTableGame.State.OVER or run.game == null and run.state == ConquestTableGame.State.COMING and _due.is_empty():
		return
	run.state = ConquestTableGame.State.OVER
	_due.clear()
	_talk("forfeit", winner, "", _t + 0.8, true)


func is_fighting() -> bool:
	return run.game != null and run.state in [ConquestTableGame.State.SETUP, ConquestTableGame.State.FIGHT]


func _pace() -> float: # steps of the match in a second
	return run.game.rules.ticks_per_second * run.game.rules.shown_at


# ---------------------------------------------------------------- the two

func knight_of(side: int) -> Player:
	var peer: int = peers[side]
	if stand_ins.has(peer):
		return stand_ins[peer]
	if peer == multiplayer.get_unique_id():
		return get_tree().get_first_node_in_group(&"player") as Player
	var body := Coop.me.body(peer) if Coop.active() else null
	return body.knight if is_instance_valid(body) else null


func place_of(side: int) -> Vector2:
	return position + (ROOM[side] as Vector2)


## This PC's side (-1: he only sees it).
func mine() -> int:
	return peers.find(multiplayer.get_unique_id())


## Is there room for a table and the two at `at`?
static func has_room(p: Player, at: Vector2) -> bool:
	return ROOM.all(func(o: Vector2) -> bool: return p.has_room(at + o))


## The free ground nearest to `near`, INF: none.
static func find_room(p: Player, near: Vector2) -> Vector2:
	for ring in 22:
		var n := maxi(ring * 5, 1)
		for i in n:
			var at := (near + Vector2.from_angle(TAU * i / n) * ring * 9.0).round()
			if has_room(p, at):
				return at
	return Vector2.INF


## He goes to his end of the table, or appears there if he was far away.
func _take_place() -> void:
	var side := mine()
	if side < 0:
		return
	var p := knight_of(side)
	if p.is_riding():
		p.mount.set_down()
	if p.is_resting():
		p.rest.get_up()
	if p.on_boards:
		p.leave_boards()
	if p.global_position.distance_to(place_of(side)) > NEAR:
		_home = p.global_position
		_puff(p.position)
		p.global_position = place_of(side)
		p.velocity = Vector2.ZERO
		p.reset_physics_interpolation()
		p.snap_camera()
		_puff.call_deferred(p.position)
	p.lead_to(place_of(side))


func _stand(p: Player, side: int) -> void:
	p.set_combat_stance(false, false)
	p.facing = &"east" if side == 0 else &"west"
	p.velocity = Vector2.ZERO
	p.set_combat_stance(true, true)


## The match is over for him: weapons away, and back where he came from.
func let_go() -> void:
	var side := mine()
	if side < 0 or not here[side]:
		return
	here[side] = false
	var p := knight_of(side)
	if p == null:
		return
	p.led = Vector2.INF
	p.set_combat_stance(false, true)
	if _home != Vector2.INF and not p.is_knocked_out():
		_puff(p.position)
		p.global_position = _home
		p.reset_physics_interpolation()
		p.snap_camera()
		_puff(p.position)
	_home = Vector2.INF


func _process(delta: float) -> void:
	_age += delta
	var side := mine()
	if side >= 0 and here[side]:
		var p := knight_of(side)
		if not _placed and p.led == Vector2.INF:
			_placed = true
			_stand(p, side)
		var screen := ConquestScreen.of(get_tree())
		if screen.kind == ConquestScreen.Kind.DUEL and screen.step != ConquestScreen.Step.OFF:
			_sat = true
		elif _sat or _age > 4.0:
			let_go()
	if _body == null and _age > 1.6:
		_make_solid()
	_t += delta
	if run.game and run.state in [ConquestTableGame.State.SETUP, ConquestTableGame.State.FIGHT]:
		run.go_on(minf(delta, 0.1))
	_speak(_t)


# ---------------------------------------------------------------- what they say

func _speak(until: float) -> void:
	while not _due.is_empty() and float(_due[0][0]) <= until:
		var d: Array = _due.pop_front()
		_say(d[1], d[2], d[3])


func _say(side: int, words: String, end: bool) -> void:
	log.append({"side": side, "text": words, "t": Time.get_ticks_msec(), "end": end})
	if log.size() > 30:
		log.pop_front()
	said.emit(side, words)
	if _mute:
		return
	var p := knight_of(side)
	if p and p.global_position.distance_to(place_of(side)) < 16.0:
		SpeechBubble.say(p, words, 38.0, 1.6 + words.length() * 0.045).lean = -1.0 if side == 0 else 1.0


## `side` begins, the other may answer. Returns when they are done.
func _talk(kind: String, side: int, unit: String, at: float, end: bool = false) -> float:
	var all: Array = _lines[kind]
	var fresh := range(all.size()).filter(func(i: int) -> bool: return not _used.has("%s%d" % [kind, i]))
	if fresh.is_empty():
		for i in all.size():
			_used.erase("%s%d" % [kind, i])
		fresh = range(all.size())
	var pick: int = fresh[_rng.randi_range(0, fresh.size() - 1)]
	_used["%s%d" % [kind, pick]] = true
	var words: Array = all[pick]
	for i in words.size():
		var who := side if i % 2 == 0 else 1 - side
		_due.append([at, who, fill(words[i], names[1 - who], unit), end])
		at += ANSWER + String(words[i]).length() * 0.012
	_free_at = at + GAP - ANSWER
	return at


## The {foe} and the {unit} ("the Last Marshal", never "the The").
static func fill(words: String, foe: String, unit: String) -> String:
	return words.replace("{foe}", foe).replace("{unit}", unit.trim_prefix("The "))


func _heard(kind: String, side: int, unit: ConquestUnit, weight: int) -> void:
	if _news.is_empty() or weight > int(_news["weight"]):
		_news = {"kind": kind, "side": side, "unit": unit.data.display_name if unit else "", "weight": weight, "at": _now()}


## By the match's own clock, so that it is the same on every PC.
func _now() -> float:
	return run.game.fight.tick / _pace()


func _on_ticked(what: Array[Array]) -> void:
	var f := run.game.fight
	for e in what:
		match String(e[0]):
			"fall":
				var u := f.units[e[1]]
				if not u.called and not u.illusion:
					if u.data.rarity >= FigurineData.Rarity.EPIC:
						_heard("lost_dear", u.side, u, 5)
					elif u.id % 2 == 0:
						_heard("lost", u.side, u, 2)
					else:
						_heard("kill", 1 - u.side, u, 2)
			"use":
				var u := f.units[e[1]]
				if u.data.rarity == FigurineData.Rarity.MYTHIC:
					_heard("mythic", u.side, u, 7)
				elif u.data.rarity >= FigurineData.Rarity.EPIC:
					_heard("great", u.side, u, 4)
			"leap":
				if f.units[e[1]].data.role == FigurineData.Role.ASSASSIN:
					_heard("assassin", f.units[e[1]].side, f.units[e[1]], 3)
			"push":
				_heard("push", 1 - f.units[e[1]].side, f.units[e[1]], 1)
			"guarded":
				_heard("guarded", f.units[e[1]].side, f.units[e[1]], 2)
			"undying":
				_heard("undying", f.units[e[1]].side, f.units[e[1]], 6)
			"rise":
				_heard("raise", f.units[e[1]].side, f.units[e[1]], 6)
	var now := _now()
	if run.game.phase == ConquestMatch.Phase.DONE:
		_t = maxf(_t, now)
		_due.clear()
		var w := run.game.result.winner
		_talk("draw" if w < 0 else "win", maxi(w, 0), "", _t + 1.2, true)
		return
	if f.tick % f.rules.ticks_per_second == 0: # how it stands
		var gap := f.strength(0) - f.strength(1)
		if absi(gap) > 260:
			var first := 0 if gap > 0 else 1
			if first != _leads:
				_heard("ahead" if _leads < 0 else "turned", first, null, 4 if _leads < 0 else 8)
				_leads = first
		if not _was_close and absi(gap) < 160 and f.strength(0) < 380 and f.strength(1) < 380:
			_was_close = true
			_heard("close", f.tick % 2, null, 8)
	if not _news.is_empty() and now - float(_news["at"]) > 3.0: # old news
		_news = {}
	if now >= _free_at and _due.is_empty():
		if not _news.is_empty():
			_talk(_news["kind"], _news["side"], _news["unit"], now)
			_news = {}
		elif now >= _free_at + QUIET - GAP:
			_talk("taunt", _rng.randi_range(0, 1), "", now)
	if _mute:
		_speak(now)
		_t = now


## The last words, for the parchment on the board's screen. `ended`: how it ended may be read, too.
func last_words(ended: bool) -> Array[Dictionary]:
	return log.filter(func(l: Dictionary) -> bool: return ended or not l["end"])


## "Who is winning?"
func how_it_stands(peer: int) -> String:
	if run.game == null:
		return "Nobody yet. We still set up our armies."
	if run.game.fight == null:
		return "It begins right now! Look!"
	if run.game.phase == ConquestMatch.Phase.DONE:
		var w := run.game.result.winner
		return "Nobody! We both lost everything." if w < 0 else ("I won! Did you see it?" if peers[w] == peer else "%s won. This time." % names[w])
	var side := peers.find(peer)
	var gap := run.game.fight.strength(side) - run.game.fight.strength(1 - side)
	if absi(gap) < 120:
		return "Nobody knows! Do not talk to me now!"
	return ("Me, of course! Look at my army!" if gap > 400 else "Me! But only a little.") if gap > 0 else ("Shh. I am thinking." if gap < -400 else "%s. But not for long!" % names[1 - side])


# ---------------------------------------------------------------- the table

func _appear() -> void:
	var to := position
	_puff(to)
	scale = Vector2(0.2, 0.2)
	var t := create_tween()
	t.tween_property(self, ^"scale", Vector2(1.08, 1.08), 0.16).set_ease(Tween.EASE_OUT)
	t.tween_property(self, ^"scale", Vector2.ONE, 0.08)
	var p := AudioStreamPlayer2D.new()
	p.stream = load("res://assets/audio/sfx/trunk_knock.tres")
	p.bus = &"SFX"
	p.finished.connect(p.queue_free)
	add_child(p)
	p.play()


## Everybody has gone: so does the table.
func vanish() -> void:
	let_go()
	_puff(position)
	queue_free()


func _puff(at: Vector2) -> void:
	var p := CPUParticles2D.new()
	p.texture = preload("res://assets/art/environment/forest/fx_dust.png")
	p.position = at + Vector2(0, -4)
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = 16
	p.lifetime = 0.6
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(16, 6)
	p.spread = 180.0
	p.gravity = Vector2(0, -12)
	p.initial_velocity_min = 8.0
	p.initial_velocity_max = 26.0
	p.finished.connect(p.queue_free)
	get_parent().add_child(p)
	p.emitting = true


func _make_solid() -> void:
	_body = StaticBody2D.new()
	_body.collision_layer = 1
	_body.collision_mask = 0
	var shape := CollisionShape2D.new()
	var form := RectangleShape2D.new()
	form.size = Vector2(44, 10)
	shape.shape = form
	shape.position = Vector2(0, -5)
	_body.add_child(shape)
	add_child(_body)
	var p := get_tree().get_first_node_in_group(&"player") as Player
	var off := p.global_position - position
	if mine() < 0 and absf(off.x) < 28.0 and off.y > -14.0 and off.y < 6.0: # he stood where it is now
		p.step_free(position + Vector2(off.x, 14))


func _draw() -> void:
	draw_rect(Rect2(-23, -3, 46, 4), Color(0.02, 0.015, 0.01, 0.3))
	draw_texture_rect_region(Cooker.ART, Rect2(Vector2(-24, -34), TABLE.size), TABLE)
