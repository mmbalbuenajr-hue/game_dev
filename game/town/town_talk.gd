class_name TownTalk
extends Node
## What the townsfolk say to each other and to themselves (docs/town.md). Every word is in data/town/talk.json: chats
## between two ("any" or a name; perhaps only in a season, a weather, at an hour or in the tavern), what each mutters
## at his work, greetings. Those who stand or sit near each other fall to talking: they turn to each other, speak in
## turn and laugh or grumble at the end. Only the host decides; the others are told (`say`). Child of Settlement.

const FILE := "res://data/town/talk.json"
const NEAR := 58.0 ## px: near enough to fall to talking
const EACH := 22.0 ## s before he talks with someone again
const PAIR := 75.0 ## s before the same two do
const MANY := 4 ## talks at once in the whole town

var town: Settlement
var chats: Array[Dictionary] = [] ## {"men": [a, b], "lines", "i", "left", "meet"}
var talked: int = 0 ## talks finished so far
var _words: Dictionary = {}
var _quiet: Dictionary = {} # townsman's id, or "a b" -> until when
var _lately: Array[int] = [] # the chats heard last
var _said: Array[String] = []
var _look: float = 0.0
var _t: float = 0.0
var _later: Array = [] # [when, townsman, words, emote]


func _ready() -> void:
	name = "TownTalk"
	_words = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	_watch_swings.call_deferred()


func _watch_swings() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player:
		player.swept.connect(func(_item: ItemData, from: Vector2, aim: Vector2, reach: float, _arc: float, _kind: Variant) -> void:
			for m in town.men():
				var to := m.knight.position - from
				if to.length() < reach + 10.0 and to.normalized().dot(aim.normalized()) > 0.3 and m.doing != Townsman.Do.LIE and _rested("ouch " + m.data.id):
					_hush("ouch " + m.data.id, 4.0)
					say(m, _one("ouch"), "", 1.4)
					town.minds.struck(m.person))


func _process(delta: float) -> void:
	if Coop.guest() or not Settlement.at_work:
		return
	_t += delta
	for c: Dictionary in chats.duplicate():
		_go_on(c, delta)
	for l: Array in _later.duplicate():
		if _t >= float(l[0]):
			_later.erase(l)
			say(l[1], l[2], l[3], 1.4 + String(l[2]).length() * 0.045)
	_look -= delta
	if _look <= 0.0:
		_look = 0.7
		_look_round()


# ---------------------------------------------------------------- who talks

func _look_round() -> void:
	var men := town.men()
	for i in men.size():
		var a := men[i]
		if a.doing == Townsman.Do.LIE:
			if a.knight.visible and _rested("z " + a.data.id):
				_hush("z " + a.data.id, randf_range(4.0, 9.0))
				say(a, "", "zzz", 1.6)
			continue
		for k in range(i + 1, men.size()):
			var b := men[k]
			var d := a.knight.position.distance_to(b.knight.position)
			if d > NEAR or b.doing == Townsman.Do.LIE or not _same_room(a, b):
				continue
			var pair := "%s %s" % [a.data.id, b.data.id]
			if a.free_to_talk() and b.free_to_talk() and not (a.doing == Townsman.Do.WORK and b.doing == Townsman.Do.WORK) and chats.size() < MANY and _rested(a.data.id) and _rested(b.data.id) and _rested(pair):
				start(a, b)
			elif d < 34.0 and not a.chatting and not b.chatting and Townsman.Do.WALK in [a.doing, b.doing] and a.knight.visible and _rested("hi " + pair) and not (a.role == &"tavern" and TownPlan.building_at(Home.tile_at(a.knight.position)) == &"tavern"):
				_hush("hi " + pair, 70.0)
				if randf() < 0.6:
					var swap := randf() < 0.5
					var first := b if swap else a
					var other := a if swap else b
					say(first, _one("greet_" + time_of_day(), first, other), "", 1.3)
					_later.append([_t + 1.0, other, _one("answer", other, first), ""])
		if not a.chatting and a.knight.visible:
			_alone(a)


## To the player who comes by, or to himself.
func _alone(m: Townsman) -> void:
	if m.sour > 0.0: # (he has just caught a thief: no friendly words)
		return
	var dozing := m is Idler and (m as Idler).asleep
	for p in Coop.players(get_tree()):
		if p.global_position.distance_to(m.knight.position) < 36.0 and _rested("hunter " + m.data.id) and not town.is_talking(m):
			_hush("hunter " + m.data.id, randf_range(80.0, 160.0))
			_hush("self " + m.data.id, 12.0)
			if dozing: # (he hardly opens an eye)
				if randf() < 0.5:
					return
				(m as Idler).wake()
			m.greet(p.global_position)
			say(m, town.minds.to_hunter(m) if randf() < 0.6 else _one("player_dusk" if time_of_day() in ["dusk", "night"] and randf() < 0.4 else "player", m), "", 2.6)
			return
	if m.role != &"sleep" and not dozing and _rested("self " + m.data.id) and _busy_bubbles(m) == 0:
		var first := not _quiet.has("self " + m.data.id)
		_hush("self " + m.data.id, randf_range(28.0, 75.0))
		if not first:
			var own := town.minds.alone(m) if randf() < 0.35 else ""
			say(m, own if own != "" else mutter(m), "note" if randf() < (0.6 if m.role == &"feast" else 0.1) else "", 2.0)


func _busy_bubbles(m: Townsman) -> int:
	var n := 0
	for c in chats:
		for other: Townsman in c["men"]:
			n += 1 if other.knight.position.distance_to(m.knight.position) < 90.0 else 0
	return n


func _same_room(a: Townsman, b: Townsman) -> bool:
	var at := Home.tile_at(a.knight.position)
	var bt := Home.tile_at(b.knight.position)
	var indoors := town.home != null and town.home.is_indoor(at)
	return indoors == (town.home != null and town.home.is_indoor(bt)) and (not indoors or TownPlan.building_at(at) == TownPlan.building_at(bt))


func _rested(what: String) -> bool:
	return _t >= float(_quiet.get(what, 0.0))


func _hush(what: String, seconds: float) -> void:
	_quiet[what] = _t + seconds


# ---------------------------------------------------------------- a talk

## The two fall to talking. `a` goes up to `b` when both are on their feet.
func start(a: Townsman, b: Townsman) -> void:
	if randf() < 0.6: # of their own lives
		var own := town.minds.small_talk(a, b)
		if not own.is_empty() and hold(a, b, own["lines"], own["then"]):
			return
	var n := _pick(a, b)
	if n < 0:
		return
	var chat: Dictionary = _words["chats"][n]
	_lately.append(n)
	if _lately.size() > 24:
		_lately.pop_front()
	var men := [a, b] if _fits(chat["who"], a, b) and (not _fits(chat["who"], b, a) or randf() < 0.5) else [b, a]
	_begin(men, chat["lines"], a, b, Callable())


## `a` says these lines with `b`; `then` is done at the line marked *.
func hold(a: Townsman, b: Townsman, lines: Array, then: Callable) -> bool:
	if not a.knight or not b.knight or b.chatting or a.chatting:
		return false
	_begin([a, b], lines, a, b, then)
	return true


func _begin(men: Array, lines: Array, a: Townsman, b: Townsman, then: Callable) -> void:
	a.chatting = true
	b.chatting = true
	var apart := a.knight.position - b.knight.position
	var meet := (apart.length() > 30.0 or absf(apart.x) < 11.0) and not a.is_seated() and not b.is_seated() and a.walk_to(b)
	_later = _later.filter(func(l: Array) -> bool: return not l[1] in men)
	b.listen_to(a)
	if not meet:
		a.listen_to(b)
	chats.append({"men": men, "lines": lines, "then": then, "i": 0, "left": 0.4, "meet": 6.0 if meet else 0.0})


func _go_on(c: Dictionary, delta: float) -> void:
	var men: Array = c["men"]
	if men.any(func(m: Townsman) -> bool: return not m.chatting or town.is_talking(m)): # called away
		_end(c)
		return
	if float(c["meet"]) > 0.0:
		c["meet"] = float(c["meet"]) - delta
		if men.any(func(m: Townsman) -> bool: return m.doing == Townsman.Do.WALK):
			if float(c["meet"]) <= 0.0:
				_end(c)
			return
		c["meet"] = 0.0
		(men[0] as Townsman).listen_to(men[1])
		(men[1] as Townsman).listen_to(men[0])
	c["left"] = float(c["left"]) - delta
	if float(c["left"]) > 0.0:
		return
	var lines: Array = c["lines"]
	var i := int(c["i"])
	if i >= lines.size():
		talked += 1
		for m: Townsman in men:
			m.person.happy = minf(m.person.happy + 0.4, 100.0)
		town.minds.grow((men[0] as Townsman).person, (men[1] as Townsman).person, 0.5)
		_end(c)
		return
	var line: Array = lines[i]
	var speaker: Townsman = men[int(line[0])]
	var other: Townsman = men[1 - int(line[0])]
	var spoken := String(line[1])
	if spoken.begins_with("*"):
		spoken = spoken.substr(1)
		if (c["then"] as Callable).is_valid():
			(c["then"] as Callable).call()
	var hold := 1.3 + spoken.length() * 0.05
	say(speaker, spoken.format([(men[0] as Townsman).data.display_name, (men[1] as Townsman).data.display_name]), "", hold)
	if line.size() > 2:
		_later.append([_t + hold * 0.75, other, "", String(line[2])])
	c["i"] = i + 1
	c["left"] = hold + 0.45


func _end(c: Dictionary) -> void:
	chats.erase(c)
	var men: Array = c["men"]
	for m: Townsman in men:
		m.talk_over()
		_hush(m.data.id, EACH + randf() * EACH)
	for pair: String in ["%s %s" % [men[0].data.id, men[1].data.id], "%s %s" % [men[1].data.id, men[0].data.id]]:
		_hush(pair, PAIR)
		_hush("hi " + pair, PAIR)


## He is wanted elsewhere: whatever he is in the middle of saying, he leaves.
func leave(m: Townsman) -> void:
	for c: Dictionary in chats.duplicate():
		if m in c["men"]:
			_end(c)


func _fits(who: Array, a: Townsman, b: Townsman) -> bool:
	return who[0] in ["any", String(a.data.id)] and who[1] in ["any", String(b.data.id)]


## Something for these two to talk about, here and now: rather what is only for them, never what was heard lately.
func _pick(a: Townsman, b: Townsman) -> int:
	var now := weather()
	var place := TownPlan.building_at(Home.tile_at(a.knight.position))
	var time := time_of_day()
	var worth := {}
	var sum := 0.0
	var all: Array = _words["chats"]
	for i in all.size():
		var c: Dictionary = all[i]
		if not (_fits(c["who"], a, b) or _fits(c["who"], b, a)) or i in _lately:
			continue
		if c.get("place", place) != place or c.get("weather", now) != now or not time in String(c.get("time", time)) or c.get("season", String(town.season())) != String(town.season()):
			continue
		if c.has("feast") and a.role != &"feast":
			continue
		var w := 1.0 + (4.0 if (c["who"] as Array).count("any") == 0 else 0.0) + (3.0 if c.size() > 2 else 0.0)
		worth[i] = w
		sum += w
	var at := randf() * sum
	for i: int in worth:
		at -= float(worth[i])
		if at <= 0.0:
			return i
	return -1


## "rain", "snow", "fog", "storm" or "".
func weather() -> String:
	var w := get_tree().get_first_node_in_group(&"weather") as Weather
	if w == null or w.current == null:
		return ""
	return {&"light_rain": "rain", &"heavy_rain": "rain", &"thunderstorm": "storm", &"blizzard": "storm", &"snow": "snow", &"fog": "fog"}.get(w.current.id, "")


## Lines of a kind, in his own words if he has a voice of his own.
func _of(m: Townsman, kind: String) -> Array:
	var his: Array = town.minds.said_by(m.data.id, "self", kind) if m else []
	return his if not his.is_empty() else _words[kind]


func _one(kind: String, me: Townsman = null, you: Townsman = null) -> String:
	var all := _of(me, kind)
	return _fresh(all).format([me.data.display_name if me else "", you.data.display_name if you else ""])


## "morning" (the first hours after dawn), "day", or "dusk" (the evening).
func time_of_day() -> String:
	var clock := get_node(^"/root/GameClock")
	if int(clock.call(&"segment")) <= 2:
		return "morning"
	var hour := int(clock.call(&"segment"))
	if hour >= town._night_from():
		return "night"
	return "day" if hour < Routine.evening(town.season(), town._night_from()) else "dusk"


## Rain, snow or worse is falling.
func is_wet() -> bool:
	return weather() in ["rain", "snow", "storm"]


## One of these, rather not what was said a moment ago.
func _fresh(all: Array) -> String:
	var words: String = all[randi() % all.size()]
	for tries in 6:
		if not words in _said:
			break
		words = all[randi() % all.size()]
	_said.append(words)
	if _said.size() > 8:
		_said.pop_front()
	return words


## What he says to himself (or to the player who asks): of his trade while he is at it, else of the evening or his
## house; of the sky only when he is under it.
func mutter(m: Townsman) -> String:
	var pool: Array = []
	match m.role:
		&"tavern":
			pool.append_array(_of(m, "tavern_self"))
		&"home":
			pool.append_array(_of(m, "home_self"))
		&"social", &"shop", &"stroll":
			pool.append_array(_of(m, "%s_self" % m.role))
		&"meal":
			pool.append_array(_of(m, "meal_self"))
		&"feast":
			return _one("feast_self", m)
		&"together":
			pool.append_array(_words["together"][String(town.season())])
		_:
			pool.append_array(Array(m.data.lines))
			pool.append_array(town.minds.said_by(m.data.id, "self", "work") if m.role == &"work" else [])
			pool.append_array((_words["solo"] as Dictionary).get(String(m.data.id), []) if m.role == &"work" else [])
	if town.home and not town.home.is_indoor(Home.tile_at(m.knight.position)):
		pool.append_array(_words.get(weather(), []))
		pool.append_array(_words.get(String(town.season()), []))
		pool.append_array(town.minds.said_by(m.data.id, "season", String(town.season())))
	return _fresh(pool)


# ---------------------------------------------------------------- saying it

## In a moment.
func later(seconds: float, m: Townsman, words: String) -> void:
	_later.append([_t + seconds, m, words, ""])


## Over his head, here and in every player's world.
func say(m: Townsman, words: String, emote: String = "", hold: float = 1.2) -> void:
	if not m.knight.visible:
		return
	show_words(m, words, emote, hold)
	Coop.tell(&"say", [m.data.id, words, emote, hold])


func show_words(m: Townsman, words: String, emote: String, hold: float) -> void:
	if town.is_talking(m): # the talk screen shows it
		m.said = words
		return
	SpeechBubble.say(m.knight, words, 24.0 if m.is_seated() else 36.0, hold, emote)
