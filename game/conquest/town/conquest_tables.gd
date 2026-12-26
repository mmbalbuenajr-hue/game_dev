class_name ConquestTables
extends Node
## The tables for Crown & Conquest (furniture with the use &"conquest"; child of ConquestClub): who sits at which, and the matches
## the townsfolk play in their free time. Any number of tables, one match at each, and nobody at two. A tavern to come needs only
## tables in it: `place_for` prefers tables under a roof in rain, cold and the Long Dusk, and in the building he spends his evening in.

const NEAR := 420.0 ## px: nearer than that to a player the figures are drawn and every step is played one by one
const FAR_STEP := 1.0 ## s between two bundles of steps where nobody sees them
const FREE: Array[StringName] = [&"tavern", &"social", &"home", &"stroll", &"shop"]

var club: ConquestClub
var games: Array[ConquestTableGame] = []
var played: int = 0 ## matches finished
var _left: Dictionary = {} # townsman's id -> s till he thinks of playing
var _view: Dictionary = {} # game -> ConquestTableView
var _late: Dictionary = {} # game -> s not yet played (nobody near)
var _tell_left: float = 0.0


func _ready() -> void:
	name = "ConquestTables"


func game_of(m: Townsman) -> ConquestTableGame:
	return m.table_game


func game_at(key: Vector3i) -> ConquestTableGame:
	for g in games:
		if g.key == key:
			return g
	return null


func all_tables() -> Array[Vector3i]:
	var out: Array[Vector3i] = []
	var home := club.town.home
	for key: Vector3i in home.pieces if home else {}:
		if (home.pieces[key]["data"] as Furnishing).use == &"conquest":
			out.append(key)
	return out


## Nobody sits there and nobody is on his way.
func is_free(key: Vector3i) -> bool:
	return game_at(key) == null and club.town.home.sitter(key, 0) == null and club.town.home.sitter(key, 1) == null


## The best free table for two, &"" indoors: where the evening is spent. MAX: none.
func place_for(a: Townsman, b: Townsman) -> Vector3i:
	var town := club.town
	var rough := town.talk.is_wet() or town.season() in [&"winter", &"long_dusk"]
	var best := Vector3i.MAX
	var least := INF
	for key in all_tables():
		var tile := Vector2i(key.x, key.y)
		if not is_free(key) or not TownPlan.TOWN.has_point(tile):
			continue
		var house := TownPlan.building_at(tile)
		var inside := town.home.is_indoor(tile)
		if (rough and not inside) or (house != &"" and house != &"tavern" and not house in [a.data.home, b.data.home]) or (house == &"" and inside):
			continue
		var at := Vector2(tile) * 16.0
		var far := a.knight.position.distance_to(at) + b.knight.position.distance_to(at)
		far -= 700.0 if inside and (a.role == &"tavern" or b.role == &"tavern") else 0.0
		if far < least and far < 2600.0:
			least = far
			best = key
	return best


# ---------------------------------------------------------------- they think of it themselves

func _process(delta: float) -> void:
	var town := club.town
	for g: ConquestTableGame in games.duplicate():
		var near := _seen(g)
		_show(g, near)
		if near or g.state != ConquestTableGame.State.FIGHT:
			g.go_on(delta + float(_late.get(g, 0.0)))
			_late.erase(g)
		else:
			_late[g] = float(_late.get(g, 0.0)) + delta
			if _late[g] >= FAR_STEP:
				g.go_on(_late[g])
				_late.erase(g)
		if g.state != ConquestTableGame.State.GONE and not town.home.pieces.has(g.key): # somebody took the table away
			g.stop()
		elif not g.copy:
			_chat(g, delta)
	if Coop.guest() or not Settlement.at_work:
		return
	if Coop.hosting():
		_tell_left -= delta
		if _tell_left <= 0.0:
			_tell_left = 4.0
			for g in games:
				tell(g)
	for m in town.men():
		var id := m.data.id
		if not _left.has(id):
			_left[id] = randf_range(5.0, club.rules.table_wait.y)
		_left[id] -= delta
		if _left[id] <= 0.0:
			_left[id] = randf_range(club.rules.table_wait.x, club.rules.table_wait.y)
			if could_play(m) and randf() < club.profile(id).interest:
				invite(m)


## Has he the time and the mind for it?
func could_play(m: Townsman) -> bool:
	var p := club.profile(m.data.id)
	if p == null or p.interest <= 0.0 or not m.role in FREE or not m.free_to_talk() or m.person.energy < 15.0 or m.person.fed < 0.8 or not m.errand.is_empty() or _left.is_empty():
		return false
	var clock := get_node(^"/root/GameClock")
	var left := GameClock.SEGMENT_SECONDS - fmod(float(clock.get(&"elapsed")), GameClock.SEGMENT_SECONDS)
	return left > 55.0 or m.town.role(m.person, int(clock.call(&"segment")) + 1) in FREE


## He looks for somebody to play with: a friend or a rival rather than just anybody.
func invite(m: Townsman) -> ConquestTableGame:
	var can: Array[Townsman] = []
	var weights := PackedFloat32Array()
	for o in club.town.men():
		if o != m and could_play(o) and o.knight.position.distance_to(m.knight.position) < 1300.0:
			var bond := club.town.minds.bond(m.person, o.data.id)
			var met := int(club.records.against(String(m.data.id), String(o.data.id))["n"])
			can.append(o)
			weights.append((0.2 + bond / 100.0 + minf(met * 0.08, 0.8)) * club.profile(o.data.id).interest)
	if can.is_empty():
		return null
	var o := can[_pick(weights)]
	var key := place_for(m, o)
	return sit_down(m, o, key) if key != Vector3i.MAX else null


func _pick(weights: PackedFloat32Array) -> int:
	var dice := RandomNumberGenerator.new()
	dice.randomize()
	return maxi(dice.rand_weighted(weights), 0)


## The two agree: the table is theirs.
func sit_down(a: Townsman, b: Townsman, key: Vector3i) -> ConquestTableGame:
	if a == b or a.table_game or b.table_game or not is_free(key):
		return null
	var g := ConquestTableGame.new()
	g.tables = self
	g.key = key
	g.who = [a.data.id, b.data.id]
	games.append(g)
	for m: Townsman in [a, b]:
		m.table_game = g
		club.town.talk.leave(m)
		if m.is_seated():
			m._get_up()
		m._path = PackedVector2Array()
		m.doing = Townsman.Do.THINK
		m._wait = 0.4
	g.think()
	club.town.talk.say(a, club.line("t_ask", a.data.id, b.data.id), "", 2.2)
	get_tree().create_timer(1.9).timeout.connect(func() -> void:
		if g.state == ConquestTableGame.State.COMING:
			club.town.talk.say(b, club.line("t_yes", b.data.id, a.data.id), "", 2.0))
	return g


# ---------------------------------------------------------------- how it ends

func over(g: ConquestTableGame) -> void:
	played += 1
	var r := g.game.result
	var town := club.town
	var a: Settlement.Person = town.folk[g.who[0]]
	var b: Settlement.Person = town.folk[g.who[1]]
	var first_today := int(club.records.against(String(g.who[0]), String(g.who[1]))["day"]) != club.day()
	club.records.note(String(g.who[0]), String(g.who[1]), r.winner, r.seconds, club.day(), g.game.names)
	if first_today: # (once a day: friendship takes time)
		town.minds.grow(a, b, 1.2)
	for i in 2:
		var p := club.profile(g.who[i])
		var me: Settlement.Person = [a, b][i]
		var lost := r.winner == 1 - i
		me.happy = clampf(me.happy + (-1.0 if lost and p.temper == ConquestProfile.Temper.PROUD else 1.0), 0.0, 100.0)
		me.dull = 0
	if r.winner >= 0:
		town.minds.remember([a, b][r.winner], {"what": "match", "who": g.who[r.winner], "with": g.who[1 - r.winner]})
		for m in town.men(): # who sat near saw it
			if not m.data.id in g.who and m.knight.position.distance_to(Vector2(g.key.x, g.key.y) * 16.0) < 90.0:
				town.minds.remember(m.person, {"what": "match", "who": g.who[r.winner], "with": g.who[1 - r.winner]})
	var men := g.men()
	if r.winner < 0:
		town.talk.say(men[0], club.line("t_draw"), "", 2.0)
	else:
		var w := men[r.winner]
		var l := men[1 - r.winner]
		town.talk.say(w, club.line("t_won", w.data.id, l.data.id), "laugh", 2.4)
		_hop(w)
		get_tree().create_timer(2.6).timeout.connect(func() -> void:
			if l.table_game == g:
				var proud := club.profile(l.data.id).temper == ConquestProfile.Temper.PROUD
				town.talk.say(l, club.line("t_lost_proud" if proud else "t_lost", l.data.id, w.data.id), "anger" if proud else "", 2.2))
	club._touch()
	tell(g)


## He can't keep still on his stool.
func _hop(m: Townsman) -> void:
	var s := m.knight.sprite
	var t := s.create_tween()
	for i in 3:
		t.tween_property(s, ^"offset:y", s.offset.y - 3.0, 0.1)
		t.tween_property(s, ^"offset:y", s.offset.y, 0.12)


func stopped(g: ConquestTableGame) -> void:
	if g.holds() and not g.copy:
		var m := g.men()[0]
		if m and m.is_seated():
			club.town.talk.say(m, club.line("t_stop"), "", 1.8)


func gone(g: ConquestTableGame) -> void:
	games.erase(g)
	_late.erase(g)
	if _view.has(g):
		(_view[g] as Node).queue_free()
		_view.erase(g)
	if not g.copy:
		Coop.tell(&"club", ["table", {"key": g.key, "gone": true}])


func clear() -> void:
	for g: ConquestTableGame in games.duplicate():
		g.stop()


# ---------------------------------------------------------------- what they say while they play

func _chat(g: ConquestTableGame, delta: float) -> void:
	if not g.state in [ConquestTableGame.State.SETUP, ConquestTableGame.State.FIGHT] or not g.are_seated():
		return
	g.chat_left -= delta
	if g.chat_left > 0.0:
		return
	g.chat_left = randf_range(club.rules.table_chat.x, club.rules.table_chat.y)
	var men := g.men()
	if men.any(func(m: Townsman) -> bool: return m.knight.has_node(^"SpeechBubble") or club.town.is_talking(m)):
		return
	var i := randi() % 2
	var kind := "t_any"
	if g.state == ConquestTableGame.State.SETUP:
		kind = "t_setup_rival" if int(club.records.against(String(g.who[0]), String(g.who[1]))["n"]) >= 3 and randf() < 0.6 else "t_setup"
	elif g.t < 3.0:
		kind = "t_start"
	else: # of what has just happened, else of how it stands
		var newest := 0
		for k: String in g.happened:
			var e: Array = g.happened[k]
			if Time.get_ticks_msec() - int(e[0]) < 3500 and int(e[0]) > newest:
				newest = e[0]
				i = int(k.right(1))
				kind = {"kill": "t_kill", "assassin": "t_assassin", "charge": "t_charge"}.get(e[1], "t_lost_" + String(e[1]))
		if newest == 0 and randf() < 0.6:
			var lead := g.game.fight.strength(i) - g.game.fight.strength(1 - i)
			if absi(lead) > 180:
				kind = "t_winning" if lead > 0 else "t_losing"
	var emote := {"t_kill": "laugh", "t_winning": "laugh", "t_losing": "sweat", "t_lost_dear": "sweat"}.get(kind, "") as String
	club.town.talk.say(men[i], club.line(kind, men[i].data.id, men[1 - i].data.id), emote, 1.8)


# ---------------------------------------------------------------- to be seen

func _seen(g: ConquestTableGame) -> bool:
	var at := Vector2(g.key.x, g.key.y) * 16.0
	return Coop.players(get_tree()).any(func(p: Player) -> bool: return p.global_position.distance_to(at) < NEAR * CameraZoom.wide())


func _show(g: ConquestTableGame, on: bool) -> void:
	if on and not _view.has(g) and g.game != null and club.town.home.pieces.has(g.key):
		var v := ConquestTableView.new()
		v.g = g
		var node: Node2D = club.town.home.pieces[g.key]["node"]
		v.position = node.position + Vector2(0, 0.4) # (over the table, behind whoever sits before it)
		node.get_parent().add_child(v)
		_view[g] = v
	elif not on and _view.has(g):
		(_view[g] as Node).queue_free()
		_view.erase(g)


## F at a table: watch, or open the book.
func use(key: Vector3i) -> bool:
	var g := game_at(key)
	var screen := ConquestScreen.of(get_tree())
	if g and g.game and screen:
		screen.watch(g)
	else:
		var book := ConquestBookScreen.of(get_tree())
		if book:
			book.open()
	return true


# ---------------------------------------------------------------- co-op

func tell(g: ConquestTableGame) -> void:
	if Coop.hosting() and g.game:
		Coop.tell(&"club", ["table", {"key": g.key, "who": g.who, "armies": [(g.armies[0] as ConquestArmy).to_data(), (g.armies[1] as ConquestArmy).to_data()], "dice": g.dice, "state": g.state, "t": g.t,
			"tick": g.game.fight.tick if g.game.fight else 0}])


## A guest hears of a match: he plays the same one along, and catches up if he is behind.
func remote(what: Dictionary) -> void:
	var g := game_at(what["key"])
	if what.has("gone"):
		if g:
			g.leave()
		return
	if g and (g.who != what["who"] or g.dice != what["dice"]):
		g.leave()
		g = null
	if g == null:
		g = ConquestTableGame.new()
		g.tables = self
		g.copy = true
		g.key = what["key"]
		g.who.assign(what["who"])
		g.armies = [ConquestArmy.from_data(what["armies"][0]), ConquestArmy.from_data(what["armies"][1])]
		g.dice.assign(what["dice"])
		games.append(g)
		if not g.set_up():
			g.leave()
			return
		g.t = float(what["t"])
	if int(what["state"]) >= ConquestTableGame.State.FIGHT and g.state == ConquestTableGame.State.SETUP:
		g.begin()
	while g.state == ConquestTableGame.State.FIGHT and g.game.fight.tick < int(what["tick"]) - 8:
		g.step()
