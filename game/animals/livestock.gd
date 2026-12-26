class_name Livestock
extends Node
## The farm animals (docs/animals.md; group livestock; made by Main). Every animal house (Furnishing.use &"animals") that stands is
## the home of a herd: its beasts, the feed and the water in its pen, and what they have given and nobody has fetched yet.
## The pen is whatever a fence closes in round the house; without one they stay near it. Once a day they eat, give, grow
## and multiply (`day`). Nothing starves: a hungry beast is unhappy and gives nothing.
##
## The town's own (in TownPlan.PENS) are the herdsman's to look after (Herdsman); what he fetches is his trade. Anyone may
## feed them, only he takes from them. The player's are his: he looks after them himself.
##
## In co-op the host's days count; whoever does something with a herd tells the others how it stands now ("herd").

signal changed

const DIR := "res://data/animals/"
const STORE_DAYS := 4.0 ## days of feed a full trough holds
const WATER_DAYS := 3.0
const LOOSE := 6 ## tiles from their house they stray without a fence
const PEN_MAX := 320 ## tiles of ground a fence may close in
const READY_MAX := 3 ## times the herd's daily giving that waits to be fetched
const SEEN := 560.0 ## px from a player their pictures are shown
const FIRST := {&"cow": 3, &"sheep": 5, &"goat": 3, &"pig": 3, &"chicken": 7}
## How much they give by season.
const YIELD := {&"winter": 0.6, &"long_dusk": 0.35}


class Herd:
	extends RefCounted
	var key: Vector3i ## its house (a piece of Home)
	var data: AnimalData
	var town: bool = false
	var beasts: Array = [] ## {look, age, happy, wool, pets: the day he was last stroked}
	var feed: float = 0.0
	var water: float = 0.0
	var ready: Dictionary = {} ## item -> how many wait
	var part: Dictionary = {}
	var breed: float = 0.0
	var ground: Dictionary = {} ## tiles they walk on
	var area: Dictionary = {} ## the whole pen, with what stands in it
	var door: Vector2i ## the tile before the house
	var fenced: bool = false
	var shown: Array[FarmAnimal] = []

	func feed_max() -> float:
		return data.room * data.appetite * STORE_DAYS

	func is_grown(b: Dictionary) -> bool:
		return float(b["age"]) >= data.grow_days

	func grown() -> int:
		return beasts.filter(is_grown).size()

	func ready_count() -> int:
		var n := 0
		for id: StringName in ready:
			n += int(ready[id])
		return n

	func state() -> Dictionary:
		return {"kind": data.id, "town": town, "beasts": beasts.duplicate(true), "feed": feed, "water": water, "ready": ready.duplicate(), "part": part.duplicate(), "breed": breed}

	func take_state(s: Dictionary) -> void:
		beasts = (s.get("beasts", []) as Array).duplicate(true)
		feed = float(s.get("feed", 0.0))
		water = float(s.get("water", 0.0))
		ready = (s.get("ready", {}) as Dictionary).duplicate()
		part = (s.get("part", {}) as Dictionary).duplicate()
		breed = float(s.get("breed", 0.0))


var kinds: Dictionary = {} # id -> AnimalData
var herds: Dictionary = {} # Vector3i -> Herd
var home: Home
var _founded: Dictionary = {} # pens of the town that once got their first animals
var _dirty: bool = true
var _panel: AnimalPanel
var _entities: Node2D
var _clock: Node
var _look: float = 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	name = "Livestock"
	add_to_group(&"livestock")
	add_to_group(&"item_use_handler")
	_rng.randomize()
	_clock = get_node(^"/root/GameClock")
	for file in ResourceLoader.list_directory(DIR):
		var d := load(DIR + file) as AnimalData if file.ends_with(".tres") else null
		if d:
			kinds[d.id] = d
	home = get_tree().get_first_node_in_group(&"home") as Home
	_entities = get_tree().get_first_node_in_group(&"player").get_parent() as Node2D
	home.changed.connect(func() -> void: _dirty = true)
	_clock.connect(&"day_passed", func(_day: int) -> void: day())
	_clock.connect(&"segment_passed", func(_hour: int) -> void: _rain())
	var hud := get_tree().get_first_node_in_group(&"kiln_panel")
	if hud:
		_panel = AnimalPanel.new()
		_panel.farm = self
		hud.get_parent().add_child.call_deferred(_panel)


func _process(delta: float) -> void:
	if _dirty:
		sync()
	_look -= delta
	if _look <= 0.0:
		_look = 0.12
		_gates()
		_show_near()


# ---------------------------------------------------------------- houses and pens

## Which kind lives in a house (or null).
func kind_of(house: StringName) -> AnimalData:
	for id: StringName in kinds:
		if (kinds[id] as AnimalData).house == house:
			return kinds[id]
	return null


## Every animal house has its herd, every herd its pen.
func sync() -> void:
	_dirty = false
	for key: Vector3i in herds.keys():
		if not home.pieces.has(key) or (home.pieces[key]["data"] as Furnishing).id != (herds[key] as Herd).data.house:
			_disband(herds[key])
	for key: Vector3i in home.pieces:
		var data: Furnishing = home.pieces[key]["data"]
		if data.use != &"animals":
			continue
		if not herds.has(key):
			var h := Herd.new()
			h.key = key
			h.data = kind_of(data.id)
			if h.data == null:
				continue
			h.town = _is_towns(key, h.data.id)
			herds[key] = h
			if h.town and not _founded.has(h.data.id) and not Coop.guest():
				_founded[h.data.id] = true
				_found(h)
		_find_pen(herds[key])
	for key: Vector3i in herds:
		_show_troughs(herds[key])
	changed.emit()


func _is_towns(key: Vector3i, kind: StringName) -> bool:
	return TownPlan.PENS.has(kind) and (TownPlan.PENS[kind]["things"] as Array)[0][1] == Vector2i(key.x, key.y)


## The town's animals of the first day.
func _found(h: Herd) -> void:
	for i in int(FIRST.get(h.data.id, 3)):
		h.beasts.append(_beast(h.data, h.data.grow_days + 1.0 if i < 4 else _rng.randf_range(0.0, h.data.grow_days), i))
	h.feed = h.feed_max() * 0.6
	h.water = 1.0


func _beast(d: AnimalData, age: float, n: int = -1) -> Dictionary:
	return {"look": (n if n >= 0 else _rng.randi()) % d.looks.size(), "age": age, "happy": 0.8, "wool": d.fleece, "pets": -1}


## The house is gone: his beasts stand about to be picked up again.
func _disband(h: Herd) -> void:
	if not h.town and not Coop.guest() and h.data.live:
		for i in h.beasts.size():
			var p := ItemPickup.new()
			p.item = h.data.live
			p.position = Vector2(h.key.x * 16 + 8, h.key.y * 16 + 24)
			_entities.add_child(p)
			p.pop(Vector2(_rng.randf_range(-18, 18), _rng.randf_range(4, 16)))
	for a in h.shown:
		a.queue_free()
	herds.erase(h.key)


func _thing(t: Vector2i) -> Furnishing:
	var p := home.piece_at(t, Furnishing.Layer.THING)
	return p["data"] if not p.is_empty() else null


func _is_fence(t: Vector2i) -> bool:
	var d := _thing(t)
	return (d != null and d.use in [&"fence", &"pen_gate"]) or home.wall_at(t) != &""


## From the tile before the house outward to the fence; no fence, then only a few tiles.
func _find_pen(h: Herd) -> void:
	var data: Furnishing = home.pieces[h.key]["data"]
	h.door = Vector2i(h.key.x + data.size.x / 2, h.key.y + data.size.y)
	h.area = _flood(h.door, PEN_MAX)
	h.fenced = h.area.size() < PEN_MAX
	if not h.fenced:
		var near := {}
		for t: Vector2i in h.area:
			if Vector2(t - h.door).length() <= LOOSE and t.y >= h.key.y:
				near[t] = true
		h.area = near
	h.ground = {}
	var fort := get_tree().get_first_node_in_group(&"fort") as Fort
	for t: Vector2i in h.area:
		var d := _thing(t)
		if (d == null or not d.solid) and not (fort and fort.is_taken(t)) and not _in_the_way(t):
			h.ground[t] = true


## A tree, a rock or water there?
func _in_the_way(t: Vector2i) -> bool:
	var q := PhysicsPointQueryParameters2D.new()
	q.collision_mask = WaterRules.SOLID
	q.position = Vector2(t * 16) + Vector2(8, 10)
	return not get_viewport().get_world_2d().direct_space_state.intersect_point(q, 1).is_empty()


func _flood(from: Vector2i, most: int) -> Dictionary:
	var out := {from: true}
	var next: Array[Vector2i] = [from]
	while not next.is_empty() and out.size() < most:
		var t: Vector2i = next.pop_front()
		for d: Vector2i in [Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP]:
			if not out.has(t + d) and not _is_fence(t + d):
				out[t + d] = true
				next.append(t + d)
	return out


## The herd whose pen this tile is in.
func herd_at(t: Vector2i) -> Herd:
	for key: Vector3i in herds:
		if (herds[key] as Herd).area.has(t):
			return herds[key]
	return null


func herd_of(kind: StringName, of_town: bool) -> Herd:
	for key: Vector3i in herds:
		var h: Herd = herds[key]
		if h.data.id == kind and h.town == of_town:
			return h
	return null


## Full or empty, as they are.
func _show_troughs(h: Herd) -> void:
	for t: Vector2i in h.area:
		var p := home.piece_at(t, Furnishing.Layer.THING)
		if p.is_empty() or not (p["data"] as Furnishing).use in [&"feed", &"water"]:
			continue
		var full := h.water > 0.05 if (p["data"] as Furnishing).use == &"water" else h.feed > 0.05
		if bool(p["open"]) != full:
			p["open"] = full
			(p["node"] as Node2D).queue_redraw()


## Gates swing open for whoever comes, and shut behind him.
func _gates() -> void:
	var folk: Array[Vector2] = []
	for p in Coop.players(get_tree()):
		folk.append(p.global_position)
	for m in get_tree().get_nodes_in_group(&"townsfolk"):
		folk.append((m as Node2D).global_position)
	for h: Herd in herds.values():
		for t: Vector2i in _gates_of(h):
			var p := home.piece_at(t, Furnishing.Layer.THING)
			var at := Vector2(t * 16) + Vector2(8, 10)
			var open := folk.any(func(f: Vector2) -> bool: return f.distance_to(at) < 24.0)
			if bool(p["open"]) != open:
				p["open"] = open
				(p["node"] as Node2D).queue_redraw()


func _gates_of(h: Herd) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if not h.fenced:
		return out
	for t: Vector2i in h.area:
		for d: Vector2i in [Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP]:
			var f := _thing(t + d) if not h.area.has(t + d) else null
			if f and f.use == &"pen_gate" and not (t + d) in out:
				out.append(t + d)
	return out


# ---------------------------------------------------------------- the days

func season() -> StringName:
	var seasons := Seasons.of(get_tree())
	return seasons.season if seasons else StringName(_clock.get(&"season"))


## Do they find their own food outside?
func grazing(h: Herd) -> bool:
	return h.data.grazes and h.ground.size() >= 6 and season() in [&"spring", &"summer", &"autumn"]


func _rain() -> void:
	var weather := get_tree().get_first_node_in_group(&"weather") as Weather
	if Coop.guest() or weather == null or not weather.is_raining():
		return
	for h: Herd in herds.values():
		h.water = WATER_DAYS
		_show_troughs(h)


## A day has passed for all of them.
func day() -> void:
	if Coop.guest():
		return
	for h: Herd in herds.values():
		day_of(h)
		touched(h)


func day_of(h: Herd) -> void:
	if h.beasts.is_empty():
		return
	var need := 0.0
	for b: Dictionary in h.beasts:
		need += h.data.appetite * (1.0 if h.is_grown(b) else 0.5)
	if grazing(h):
		need *= 0.0 if season() != &"autumn" else 0.35
	var fed := 1.0 if need <= 0.0 else clampf(h.feed / need, 0.0, 1.0)
	h.feed = maxf(h.feed - need, 0.0)
	var watered := clampf(h.water, 0.0, 1.0)
	h.water = maxf(h.water - 1.0, 0.0)
	var now := season()
	var well := 0.0
	for b: Dictionary in h.beasts:
		b["happy"] = clampf(lerpf(float(b["happy"]), 0.7 * fed + 0.3 * watered, 0.45), 0.0, 1.0)
		b["age"] = float(b["age"]) + 0.4 + 0.6 * fed
		b["wool"] = minf(float(b["wool"]) + 0.3 + 0.7 * fed, h.data.fleece)
		well += float(b["happy"])
		if not h.is_grown(b) or float(b["happy"]) < 0.4:
			continue
		for g: Dictionary in h.data.gives:
			var id: StringName = g["item"]
			var when: Array = g.get("seasons", [])
			if (not when.is_empty() and not now in when) or int(h.ready.get(id, 0)) >= maxi(ceili(h.data.room * float(g["count"]) * READY_MAX), 4):
				continue
			var n := float(h.part.get(id, 0.0)) + float(g["count"]) / float(g["days"]) * float(b["happy"]) * float(YIELD.get(now, 1.0))
			h.part[id] = fposmod(n, 1.0)
			if int(n) > 0:
				h.ready[id] = int(h.ready.get(id, 0)) + int(n)
	well /= h.beasts.size()
	if h.grown() >= 2 and h.beasts.size() < h.data.room and well > 0.6 and now in h.data.breed_seasons:
		h.breed += 1.0
		if h.breed >= h.data.breed_days:
			h.breed = 0.0
			h.beasts.append(_beast(h.data, 0.0))


## Something of a herd has changed: everyone sees it.
func touched(h: Herd) -> void:
	_show_troughs(h)
	Coop.tell(&"herd", [h.key, h.state()])
	changed.emit()


## Co-op: how a herd stands now.
func remote(key: Vector3i, state: Dictionary) -> void:
	if _dirty:
		sync()
	if herds.has(key):
		(herds[key] as Herd).take_state(state)
		_show_troughs(herds[key])
		changed.emit()


# ---------------------------------------------------------------- what is done with them

## Can this be their feed? How much one is worth.
func worth(h: Herd, item: ItemData) -> float:
	return float(h.data.eats.get(item.id, 0.0)) if item else 0.0


## Up to `count` of it into the trough. Returns how many went in.
func give_feed(h: Herd, item: ItemData, count: int) -> int:
	var each := worth(h, item)
	if each <= 0.0:
		return 0
	var n := clampi(ceili((h.feed_max() - h.feed) / each - 0.01), 0, count)
	if n > 0:
		h.feed = minf(h.feed + n * each, h.feed_max())
		touched(h)
	return n


func give_water(h: Herd) -> bool:
	if h.water > WATER_DAYS - 0.5:
		return false
	h.water = WATER_DAYS
	touched(h)
	return true


## Everything of one kind that waits. Returns how many.
func collect(h: Herd, id: StringName, most: int = 9999) -> int:
	var n := mini(int(h.ready.get(id, 0)), most)
	if n <= 0:
		return 0
	h.ready[id] = int(h.ready[id]) - n
	if int(h.ready[id]) <= 0:
		h.ready.erase(id)
	touched(h)
	return n


## The wool of all that have theirs (kept in `ready` like the rest; they are bare for a while).
func shear(h: Herd) -> int:
	var n := 0
	if h.data.fleece > 0.0 and season() in [&"spring", &"summer", &"autumn"]:
		for b: Dictionary in h.beasts:
			if h.is_grown(b) and float(b["wool"]) >= h.data.fleece:
				b["wool"] = 0.0
				n += 3
	if n > 0:
		h.ready[&"wool"] = int(h.ready.get(&"wool", 0)) + n
		touched(h)
	return n


func wool_waits(h: Herd) -> bool:
	return h.data.fleece > 0.0 and season() in [&"spring", &"summer", &"autumn"] and h.beasts.any(func(b: Dictionary) -> bool: return h.is_grown(b) and float(b["wool"]) >= h.data.fleece)


## One from the bag moves in. (Hens come grown, the rest as young ones.)
func add_beast(h: Herd) -> bool:
	if h.beasts.size() >= h.data.room:
		return false
	h.beasts.append(_beast(h.data, h.data.grow_days if h.data.id == &"chicken" else h.data.grow_days * 0.4))
	touched(h)
	return true


## One of them is slaughtered: what it gives. A young one gives nothing and stays.
func butcher(h: Herd, i: int) -> Dictionary:
	if i < 0 or i >= h.beasts.size() or not h.is_grown(h.beasts[i]):
		return {}
	h.beasts.remove_at(i)
	touched(h)
	return h.data.butcher


## The herdsman's care of one herd: fed, watered, shorn, everything fetched; one slaughtered when the house is full. What he
## feeds comes from his own hay first, then from the town's stores. Returns true if there was anything to do.
func tend(h: Herd, p: Settlement.Person, town: Settlement) -> bool:
	var did := false
	for id: StringName in h.data.eats:
		if h.feed > h.feed_max() * 0.75:
			break
		var it := Settlement.item(id)
		var want := ceili((h.feed_max() - h.feed) / float(h.data.eats[id]))
		var own := mini(p.has(id), want)
		if own > 0:
			p.give(id, -give_feed(h, it, own))
			did = true
		want -= own
		var spare := town.stored(id) - (6 if town.store_for(id) == &"granary" else 0) # (people come first)
		if want > 0 and spare > 0:
			give_feed(h, it, town.draw(id, mini(want, spare)))
			did = true
	did = give_water(h) or did
	did = shear(h) > 0 or did
	for id: StringName in h.ready.keys():
		var n := collect(h, id)
		p.give(id, n)
		p.made_today[id] = int(p.made_today.get(id, 0)) + n
		did = true
	if h.beasts.size() >= h.data.room and h.grown() > 3:
		for i in h.beasts.size():
			var got := butcher(h, i)
			if not got.is_empty():
				for id: StringName in got:
					p.give(id, int(got[id]))
					p.made_today[id] = int(p.made_today.get(id, 0)) + int(got[id])
				did = true
				break
	return did


## Which of the town's herds wants him most (or null).
func neediest(least: float = 0.25) -> Herd:
	var best: Herd = null
	for h: Herd in herds.values():
		if h.town and not h.beasts.is_empty() and want_of(h) > least:
			if best == null or want_of(h) > want_of(best):
				best = h
	return best


func want_of(h: Herd) -> float:
	var dry := 1.0 - h.water / WATER_DAYS
	var empty := 1.0 - h.feed / h.feed_max()
	return maxf(maxf(dry, empty * (0.4 if grazing(h) else 1.0)), minf(h.ready_count() / 8.0, 1.0) + (0.5 if wool_waits(h) else 0.0))


# ---------------------------------------------------------------- the player at a pen

## F at a house or a trough (Home), or at one of them.
func open_panel(h: Herd, at: Node2D) -> bool:
	if _panel == null:
		return false
	if _panel.is_open_for(at):
		_panel.close()
	else:
		_panel.open_for(h, at)
	return true


## F at a piece of the pens.
func use_piece(key: Vector3i) -> bool:
	if _dirty:
		sync()
	var h: Herd = herds.get(key) if herds.has(key) else herd_at(Vector2i(key.x, key.y))
	return h != null and open_panel(h, home.pieces[key]["node"])


## A pat for the one beside him.
func interact(_at: Vector2) -> bool:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	var best: FarmAnimal = null
	for h: Herd in herds.values():
		for a in h.shown:
			if a.visible and a.position.distance_to(player.global_position) < 20.0 and (best == null or a.position.distance_to(player.global_position) < best.position.distance_to(player.global_position)):
				best = a
	if best == null:
		return false
	best.pat(player)
	var b := best.beast()
	var today := int(_clock.get(&"day"))
	if not b.is_empty() and int(b["pets"]) != today:
		b["pets"] = today
		b["happy"] = minf(float(b["happy"]) + 0.15, 1.0)
		touched(best.herd)
	return true


## The bucket at a water trough, feed at a rack or trough.
func handle_item_use(slot: int, at: Vector2) -> StringName:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	var stack := player.inventory.get_stack(slot)
	if stack.is_empty():
		return &""
	for d: Vector2i in [Vector2i.ZERO, Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		var t := Home.tile_at(at) + d
		var f := _thing(t)
		var h := herd_at(t) if f and f.use in [&"feed", &"water"] else null
		if h == null:
			continue
		if f.use == &"water" and stack.item.water_capacity > 0:
			if stack.water <= 0:
				return &"empty"
			if give_water(h):
				player.inventory.set_water(slot, stack.water - 1)
				return &"poured"
		elif f.use == &"feed" and worth(h, stack.item) > 0.0:
			var n := give_feed(h, stack.item, stack.count)
			if n > 0:
				player.inventory.remove(slot, n)
				player.play_sound(&"grass_rustle")
				return &"fed"
	return &""


# ---------------------------------------------------------------- on their feet

func _show_near() -> void:
	var players := Coop.players(get_tree())
	for h: Herd in herds.values():
		var at := Vector2(h.door * 16)
		var near := players.any(func(p: Player) -> bool: return p.global_position.distance_to(at) < SEEN * CameraZoom.wide())
		var want := h.beasts.size() if near else 0
		while h.shown.size() > want:
			(h.shown.pop_back() as FarmAnimal).queue_free()
		while h.shown.size() < want:
			var a := FarmAnimal.new()
			a.setup(self, h, h.shown.size())
			h.shown.append(a)
			_entities.add_child(a)


## Time for them to be under their roof: dusk's end, night, and storms.
func bedtime() -> bool:
	var weather := get_tree().get_first_node_in_group(&"weather") as Weather
	return float(_clock.call(&"darkness")) > 0.75 or (weather != null and weather.current != null and weather.current.id in [&"blizzard", &"thunderstorm"])


# ---------------------------------------------------------------- saving

func save_state() -> Dictionary:
	var list: Array = []
	for key: Vector3i in herds:
		list.append([key, (herds[key] as Herd).state()])
	return {"herds": list, "founded": _founded.keys(), "town": TownPlan.VERSION}


func load_state(state: Dictionary) -> void:
	for h: Herd in herds.values():
		for a in h.shown:
			a.queue_free()
	herds.clear()
	_founded.clear()
	if int(state.get("town", 0)) == TownPlan.VERSION:
		for id: Variant in state.get("founded", []):
			_founded[StringName(id)] = true
	sync()
	for row: Array in state.get("herds", []):
		if herds.has(row[0]) and (herds[row[0]] as Herd).data.id == StringName(row[1]["kind"]):
			(herds[row[0]] as Herd).take_state(row[1])
			_show_troughs(herds[row[0]])
	changed.emit()
