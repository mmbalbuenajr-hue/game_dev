class_name GoblinCamps
extends Node
## What goes on at the camps of the forest's peoples (GoblinCamp says where they are, whose, and what stands there). When a hunter comes near, the garrison is
## at home: some sit round the pot, some stand guard, some walk round the walls. Whoever sees him wakes the rest; from a large camp (tier 4 and up) more come
## running out. When all of them have fallen their leader comes out of his tent (LEADERS); when he has, too, the camp is the hunter's: F at the heap of plunder.
## Then it lies empty, and after one to three days others move in, never while anybody is near. A giant's lair has its giant (`boss`), who stays away longer.
## `state_of` says how a camp is. Group: goblin_camps, item_use_handler; saved. Host only; guests are told. docs/factions.md "Camps"

const NEAR := 780.0 ## px: from here on they are at home (out of anybody's sight)
const FAR := 1500.0
const REACH := 34.0
const KIND := "res://data/monsters/%s.tres"
## Who comes out at the end: of a small camp, of a large one.
const LEADERS := {&"goblins": ["goblin_captain", "goblin_warchief"], &"dead": ["skeleton_knight", "undead_champion"], &"orcs": ["orc_berserker", "orc_warlord"], &"nature": ["bramble_beast", "corrupted_guardian"],
	&"mire": ["mire_brute", "mireborn_chieftain"], &"beasts": ["dire_wolf", "alpha_wolf"], &"spiders": ["armored_spider", "giant_venom_spider"]}
const TITLES := {&"goblins": "Goblin camp", &"dead": "Restless graves", &"orcs": "Orc camp", &"nature": "Sick grove", &"mire": "Mireborn village", &"beasts": "Wolf den", &"spiders": "Spider nest"}
const LAIRS := {&"spider_broodmother": "The Broodmother's nest", &"ancient_treant": "The Ancient Treant's grove", &"ancient_grizzly": "The Ancient Grizzly's valley", &"ancient_shellback": "The Shellback's bank", &"drowned_king": "The Drowned King's shore", &"orc_overlord": "The Overlord's war camp", &"forgotten_knight": "The Forgotten Knight"}
enum State { OCCUPIED, ALERTED, ENGAGED, CLEARED, ABANDONED }
const FIRST: Array[String] = ["Grashk", "Urgan", "Mokka", "Skarn", "Drozh", "Vulgrim", "Rakk", "Bolg", "Snaga", "Zhurr", "Krull", "Gorrod"]
const LAST: Array[String] = ["One Tusk", "Bone Eater", "the Red", "Skull Cutter", "Iron Belly", "the Hungry", "Knight Breaker", "Black Tooth", "the Loud", "Two Axes", "the Unwashed", "Tree Feller"]
## The heap: [item, weight, least, most]. Things the goblins hunted, stole or found.
const PLUNDER := [["wolf_pelt", 3.0, 1, 3], ["wolf_fang", 3.0, 2, 4], ["spider_silk", 3.0, 2, 4], ["boar_hide", 2.5, 1, 3], ["boar_tusk", 2.0, 1, 2], ["leather", 2.0, 1, 3], ["iron_ingot", 2.0, 1, 3], ["crude_iron", 3.0, 3, 6],
	["slime_gel", 2.0, 2, 5], ["slime_core", 1.0, 1, 2], ["heartwood", 1.2, 1, 2], ["living_bark", 1.5, 1, 3], ["root_fiber", 1.5, 2, 4], ["amber_bark", 0.8, 1, 1], ["mossback_hide", 0.5, 1, 1], ["frost_fang", 0.5, 1, 2], ["wisp_essence", 0.6, 1, 2],
	["toxic_silk", 0.6, 1, 2], ["dusk_shard", 0.7, 1, 2], ["duskwood", 0.4, 1, 1], ["dusk_heart", 0.15, 1, 1], ["frozen_gel", 0.6, 1, 2], ["frostbound_leather", 0.5, 1, 1], ["witch_ember", 1.0, 1, 2]]
## What the others have besides: each people's own things, always some of them.
const OWN := {&"goblins": [["crude_iron", 2, 4], ["goblin_tooth", 2, 4]], &"dead": [["grave_iron", 2, 4], ["old_bone", 3, 6], ["ghost_dust", 1, 2]], &"orcs": [["orc_iron", 3, 6], ["boar_hide", 1, 3]], &"nature": [["weeping_sap", 1, 3], ["foul_spore", 1, 3], ["living_bark", 2, 4]],
	&"mire": [["mire_scale", 3, 6], ["bog_pearl", 1, 1]], &"beasts": [["wolf_pelt", 2, 4], ["bear_pelt", 1, 1], ["wolf_fang", 2, 4]], &"spiders": [["spider_silk", 4, 7], ["chitin_plate", 1, 2], ["venom_gland", 1, 2]]}

@export var days: int = 3 ## at most: one to so many
@export var giant_days: int = 6

var fell: Dictionary = {} ## camp -> the day it fell
var looted: Dictionary = {} ## camp -> true
var heard_of: Dictionary = {} ## camp -> true: somebody told him of the giant there (Rumours)
var _helped: Dictionary = {} ## camp -> more have come running already
var _home: Dictionary = {} ## camp -> Array[Goblin]: who is at home now
var _chief: Dictionary = {} ## camp -> its warchief, once he is out
var _fires: Dictionary = {} ## camp -> Node2D at the pot
var _look: float = 1.0
var _rng := RandomNumberGenerator.new()
var _by: int = -1 ## the camp whose heap he stands at
var _heap: Node2D
var _pen: Node2D


static func of(tree: SceneTree) -> GoblinCamps:
	return tree.get_first_node_in_group(&"goblin_camps") as GoblinCamps


func _init() -> void:
	name = "GoblinCamps"
	add_to_group(&"goblin_camps")
	add_to_group(&"item_use_handler")
	_rng.randomize()


func _ready() -> void:
	_bind.call_deferred()


func _bind() -> void:
	if Wilds.of(get_tree()) == null:
		set_process(false)
		return
	_heap = Node2D.new()
	_heap.name = "PlunderHint"
	(get_tree().get_first_node_in_group(&"player") as Node2D).get_parent().add_child(_heap)
	_pen = WorldHint.attach(_heap, func() -> void:
		if _by >= 0:
			WorldHint.draw_key(_pen, Vector2(0, -34), "F"))


func _today() -> int:
	return int(get_node(^"/root/GameClock").get(&"day"))


func has_fallen(i: int) -> bool:
	return fell.has(i)


func at_home(i: int) -> Array:
	return (_home.get(i, []) as Array).filter(func(g: Variant) -> bool: return is_instance_valid(g) and (g as Goblin).state != Monster.State.DEAD)


## How a camp is now.
func state_of(i: int) -> State:
	if fell.has(i):
		return State.CLEARED if _today() == int(fell[i]) else State.ABANDONED
	var folk := at_home(i)
	if chief_of(i):
		folk.append(chief_of(i))
	var woke := folk.any(func(g: Goblin) -> bool: return g.state in [Monster.State.CHASE, Monster.State.ATTACK])
	if not woke:
		return State.OCCUPIED
	return State.ENGAGED if folk.any(func(g: Goblin) -> bool: return g.health < g.data.max_health) else State.ALERTED


static func title_of(s: Dictionary) -> String:
	return LAIRS.get(s.get("boss", &""), TITLES[s["of"]])


## The day others move in (the same however often one asks).
func _back_on(s: Dictionary) -> int:
	var since := int(fell[s["i"]])
	return since + (giant_days if s.has("boss") else 1 + absi(hash([s["i"], since])) % days)


func chief_of(i: int) -> Goblin:
	return _chief[i] as Goblin if _chief.has(i) and is_instance_valid(_chief[i]) else null


func _process(delta: float) -> void:
	_look -= delta
	if _look > 0.0:
		return
	_look = 0.4
	var folk := Coop.players(get_tree())
	var me := get_tree().get_first_node_in_group(&"player") as Player
	_by = -1
	for s: Dictionary in GoblinCamp.sites():
		var i: int = s["i"]
		var at := GoblinCamp.middle(s)
		_burn(s, i, at, me != null and me.global_position.distance_to(at) < 900.0)
		if me and fell.has(i) and not looted.has(i):
			var heap := GoblinCamp.spot(s, "loot")
			if me.global_position.distance_to(heap + Vector2(0, 4)) < REACH:
				_by = i
				_heap.global_position = heap
		if Coop.guest():
			continue
		var d := INF
		for p in folk:
			d = minf(d, p.global_position.distance_to(at))
		if fell.has(i):
			if _today() >= _back_on(s) and d > FAR:
				_tell(i, -1)
			continue
		if d < NEAR and not _home.has(i) and Wilds.of(get_tree()).is_loaded(at):
			_move_in(s)
		elif d > FAR and _home.has(i):
			for g: Goblin in at_home(i):
				g.queue_free()
			if chief_of(i):
				chief_of(i).queue_free()
			_home.erase(i)
			_chief.erase(i)
			_helped.erase(i)
		elif _home.has(i) and not _chief.has(i) and at_home(i).is_empty():
			_come_out(s)
		elif _home.has(i) and int(s["tier"]) >= 4 and not s.has("boss") and not _helped.has(i) and state_of(i) == State.ENGAGED:
			_more_come(s)
	_pen.queue_redraw()


## Who is at home, and what each does.
func _move_in(s: Dictionary) -> void:
	var i: int = s["i"]
	var hordes := GoblinHordes.of(get_tree())
	var spawner := get_tree().get_first_node_in_group(&"monster_spawner") as MonsterSpawner
	if hordes == null or spawner == null:
		return
	var folk: Array[MonsterData] = []
	if s["plan"] not in ["lair", "none"]:
		folk = _garrison(s).roll(_rng)
	for kind in folk:
		if not GoblinMoves.fetch(kind):
			return # (their pictures first, one a time)
	if s.has("boss"):
		var lord := load(KIND % s["boss"]) as MonsterData
		if not GoblinMoves.fetch(lord):
			return
		_lord(s, lord, spawner)
		if s["plan"] in ["lair", "none"]:
			_home[i] = []
			return
	var at := GoblinCamp.middle(s)
	var pot := GoblinCamp.spot(s, "pot")
	var seats: Array = []
	for k in 7:
		var a := PI * (0.08 + 0.84 * k / 6.0) + (0.0 if k % 2 else 0.04)
		seats.append(pot + Vector2(cos(a) * 47.0, sin(a) * 31.0 - 3.0))
	seats.shuffle()
	var side := -1.0 if s["turned"] else 1.0
	var posts: Array = [Vector2(-96 * side, 112), Vector2(70 * side, 112), Vector2(-236 * side, 44), Vector2(236 * side, 40), Vector2(-14, 128), Vector2(-170 * side, 96), Vector2(172 * side, 96)]
	var round_ := PackedVector2Array([at + Vector2(-215, 100), at + Vector2(0, 146), at + Vector2(215, 104), at + Vector2(150, 30), at + Vector2(-60, 50)])
	var out: Array[Goblin] = []
	var walkers := 0
	for kind in folk:
		var spot := Vector2.INF
		var duty := Goblin.Duty.GUARD
		var watch := Vector2.DOWN
		match _place(kind):
			&"seat":
				if not seats.is_empty():
					spot = seats.pop_back()
					duty = Goblin.Duty.SIT
					watch = pot - spot
			&"round":
				if walkers < 2:
					duty = Goblin.Duty.ROUND
					spot = round_[walkers * 2]
					walkers += 1
			&"holy":
				spot = (GoblinCamp.spot(s, "totem") if GoblinCamp.spot(s, "totem") != Vector2.INF else pot) + Vector2(_rng.randf_range(-16, 16), 22)
			&"tent":
				var door := GoblinCamp.spot(s, "tent")
				spot = (door if door != Vector2.INF else GoblinCamp.spot(s, "lean")) + Vector2(-34 * side, 26)
		if spot == Vector2.INF and not posts.is_empty():
			spot = at + (posts.pop_front() as Vector2)
			watch = (spot - at).normalized()
		if spot == Vector2.INF or not spawner.is_free(spot):
			for n in 14:
				spot = at + Vector2(_rng.randf_range(-150, 150), _rng.randf_range(20, 110))
				if spawner.is_free(spot):
					break
		var special := Elites.any(_rng, s["zone"]) if out.size() < 6 and _rng.randf() < 0.05 * float(s["tier"]) and not out.any(func(o: Goblin) -> bool: return o.elite > 0) else 0
		var g := spawner.spawn(kind, spot, -1, Elites.code(special, Lairland.depth(spot / 16.0))) as Goblin
		g.band = 100000 + i
		g.duty = duty
		g.post = spot
		g.watch = watch.normalized()
		g.home = at + Vector2(0, 20)
		if duty == Goblin.Duty.ROUND:
			g.round_way = round_
			g._leg = (walkers - 1) * 2
		g._go_about()
		out.append(g)
	_home[i] = out


func _garrison(s: Dictionary) -> GoblinBand:
	var hordes := GoblinHordes.of(get_tree())
	var big := int(s["size"]) == 2
	var short: String = {&"goblins": "", &"spiders": "spider_", &"beasts": "beast_", &"orcs": "orc_"}.get(s["of"], String(s["of"]) + "_")
	return hordes.band_of(StringName(short + ("camp_large" if big else "camp_small")))


## What somebody of this kind does at home.
static func _place(kind: MonsterData) -> StringName:
	if kind.body == "spear" or kind.stance in ["skeleton", "orc", "mireman", "woodland"] and hash(kind.id) % 2 == 0 or kind.id == &"dire_wolf":
		return &"round"
	if kind.body == "shaman" or kind.leads and kind.keeps_off.y > 0.0:
		return &"holy"
	if kind.body == "brute" or kind.leads:
		return &"tent"
	if kind.body == "grunt" or kind.stance in ["skeleton", "orc", "mireman", "rootling", "wildwolf", "hopper", "woodland", "corpse"]:
		return &"seat"
	return &"post"


## A lair's giant: there before anybody comes, waiting.
func _lord(s: Dictionary, d: MonsterData, spawner: MonsterSpawner) -> void:
	var i: int = s["i"]
	var at := GoblinCamp.middle(s) + Vector2(0, 20 if s["plan"] == "warcamp" else 6 if s["plan"] == "lair" else 0)
	var g := spawner.spawn(d, at) as Goblin
	g.band = 100000 + i
	g.home = at
	g.post = at
	_chief[i] = g
	g.died.connect(func(_m: Monster) -> void: _tell(i, _today()))


## The horn, the drum: more come running out of the tents of a large camp, once.
func _more_come(s: Dictionary) -> void:
	var i: int = s["i"]
	_helped[i] = true
	var spawner := get_tree().get_first_node_in_group(&"monster_spawner") as MonsterSpawner
	var door := GoblinCamp.spot(s, "tent")
	var kinds := _garrison(s).kinds
	GoblinFx.sound(self, &"war_drum" if s["of"] in [&"orcs", &"goblins", &"mire"] else StringName(kinds[0].sounds + "_roar"), door)
	for n in 2 + int(s["tier"]) - 3:
		get_tree().create_timer(0.7 + 0.6 * n, false).timeout.connect(func() -> void:
			if not is_instance_valid(spawner) or fell.has(i) or not _home.has(i):
				return
			var g := spawner.spawn(kinds[0], door + Vector2(_rng.randf_range(-22, 22), _rng.randf_range(12, 26))) as Goblin
			g.band = 100000 + i
			g.home = GoblinCamp.middle(s) + Vector2(0, 20)
			g.provoke()
			(_home[i] as Array).append(g))


## The last of them has fallen: the flap of the big tent opens.
func _come_out(s: Dictionary) -> void:
	var i: int = s["i"]
	var spawner := get_tree().get_first_node_in_group(&"monster_spawner") as MonsterSpawner
	var tent := GoblinCamp.spot(s, "tent")
	if tent == Vector2.INF:
		tent = GoblinCamp.spot(s, "lean")
	var kind := load(KIND % LEADERS[s["of"]][1 if int(s["size"]) == 2 else 0]) as MonsterData
	if not GoblinMoves.fetch(kind):
		return
	var g := spawner.spawn(kind, tent + Vector2(0, 12), -1, 0 if kind.is_boss else Elites.code(Elites.any(_rng), Lairland.depth(tent / 16.0))) as Goblin
	g.band = 100000 + i
	g.home = GoblinCamp.middle(s) + Vector2(0, 20)
	_chief[i] = g
	g.died.connect(func(_m: Monster) -> void: _tell(i, _today()))
	g._player = g._nearest_player()
	g.provoke()
	for k in g.data.moves.size(): # he shows himself first
		if g.data.moves[k].kind == MonsterMove.Kind.CALL:
			g._begin(k)
			g._landed = 1 # (alone, for now)
			g.say(&"goblin_roar")
			break
	announce(g.title())
	Coop.tell(&"gcamp", [&"chief", g.title()])


## A warchief's name, the same on every PC.
static func called(number: int) -> String:
	return "%s %s" % [FIRST[number % FIRST.size()], LAST[number / FIRST.size() % LAST.size()]]


func announce(name_: String) -> void:
	SeasonCard.announce(get_tree(), name_, "Leader of this camp", Color("d86a4a"), null, true)


## A camp falls (its day), or is lived in again (-1): here and with the mates.
func _tell(i: int, day: int) -> void:
	_set_fallen(i, day)
	Coop.tell(&"gcamp", [&"fell", i, day])


func _set_fallen(i: int, day: int) -> void:
	if day < 0:
		fell.erase(i)
		looted.erase(i)
		_helped.erase(i)
		_home.erase(i)
		_chief.erase(i)
		return
	fell[i] = day
	looted.erase(i)
	var me := get_tree().get_first_node_in_group(&"player") as Player
	if me and me.global_position.distance_to(GoblinCamp.middle(GoblinCamp.sites()[i])) < 700.0:
		var s: Dictionary = GoblinCamp.sites()[i]
		if s["plan"] == "none":
			return
		SeasonCard.announce(get_tree(), "The Camp Is Yours" if not s.has("boss") else "The Giant Has Fallen", "Look at the heap of plunder", Color("e0b860"), null, true)


## News in co-op.
func heard(what: StringName, a: Variant, b: Variant = null) -> void:
	match what:
		&"chief":
			var me := get_tree().get_first_node_in_group(&"player") as Player
			if GoblinCamp.sites().any(func(s: Dictionary) -> bool: return me != null and me.global_position.distance_to(GoblinCamp.middle(s)) < 700.0):
				announce(a)
		&"fell":
			_set_fallen(a, b)
		&"heard":
			heard_of[a] = true
		&"loot":
			looted[a] = true
			if not Coop.guest():
				_spill(a)
				Coop.tell(&"gcamp", [&"loot", a])


# ---------------------------------------------------------------- the heap (group item_use_handler)

func handle_item_use(_slot: int, _at: Vector2) -> StringName:
	return &""


func interact(_at: Vector2) -> bool:
	if _by < 0 or looted.has(_by) or not fell.has(_by):
		return false
	var i := _by
	_by = -1
	looted[i] = true
	GoblinFx.sound(self, &"wood_break", _heap.global_position, 0.9)
	if Coop.guest():
		Coop.ask(&"gcamp", [&"loot", i])
	else:
		_spill(i)
		Coop.tell(&"gcamp", [&"loot", i])
	return true


## What a heap holds: coins, and a few sorts of things. [[ItemData, count], ...]
func roll_plunder(large: bool, whose: StringName = &"goblins", tier: int = 2) -> Array:
	var out: Array = [[load("res://data/items/coin.tres"), _rng.randi_range(18, 34) * (2 if large else 1) + 8 * tier]]
	for q: Array in OWN[whose]:
		out.append([load("res://data/items/%s.tres" % q[0]), _rng.randi_range(q[1], q[2])])
	if tier >= 4:
		out.append([load("res://data/items/blood_shard.tres"), tier - 3])
	var weights := PackedFloat32Array(PLUNDER.map(func(q: Array) -> float: return q[1]))
	for n in 5 if large else 3:
		var k := _rng.rand_weighted(weights)
		weights[k] = 0.0
		var q: Array = PLUNDER[k]
		out.append([load("res://data/items/%s.tres" % q[0]), _rng.randi_range(q[2], q[3])])
	return out


func _spill(i: int) -> void:
	var s: Dictionary = GoblinCamp.sites()[i]
	var at := GoblinCamp.spot(s, "loot") + Vector2(0, 8)
	var world := (get_tree().get_first_node_in_group(&"player") as Node2D).get_parent()
	for q: Array in roll_plunder(int(s["size"]) == 2, s["of"], s["tier"]):
		for n in int(q[1]):
			var pickup := Node2D.new()
			pickup.set_script(Monster.PICKUP)
			pickup.set(&"item", q[0])
			pickup.position = at
			world.add_child(pickup)
			pickup.call(&"pop", Vector2.from_angle(_rng.randf_range(0.1, PI - 0.1)) * _rng.randf_range(12.0, 36.0))


# ---------------------------------------------------------------- the pot's fire

func _burn(s: Dictionary, i: int, _at: Vector2, near_: bool) -> void:
	var on: bool = near_ and not fell.has(i) and s["of"] in [&"goblins", &"orcs", &"dead"] and GoblinCamp.spot(s, "pot") != Vector2.INF
	if on == _fires.has(i):
		return
	if not on:
		(_fires[i] as Node).queue_free()
		_fires.erase(i)
		return
	var f := GoblinFire.new()
	f.cold = s["of"] == &"dead"
	(get_tree().get_first_node_in_group(&"player") as Node2D).get_parent().add_child(f)
	f.global_position = GoblinCamp.spot(s, "pot") + Vector2(0, -3)
	f.set_meta(&"map_icon", "den")
	f.add_to_group(&"map_icon")
	_fires[i] = f


# ---------------------------------------------------------------- saving

func save_state() -> Dictionary:
	return {"fell": fell.duplicate(), "looted": looted.duplicate(), "heard": heard_of.duplicate()}


func load_state(state: Dictionary) -> void:
	fell = (state.get("fell", {}) as Dictionary).duplicate()
	looted = (state.get("looted", {}) as Dictionary).duplicate()
	heard_of = (state.get("heard", {}) as Dictionary).duplicate()
	for i: int in fell:
		for g: Goblin in at_home(i):
			g.queue_free()
		_home.erase(i)
