class_name GoblinHordes
extends Node
## The hordes that roam the forest (GoblinBand, data/monsters/goblins/bands): `near` of them live round the players at a time, never close to the town, a camp
## or in anybody's sight when they come; those left far behind are let go, and a horde that was killed is followed by another after `after` s, somewhere else.
## Between them goblins go about alone or by twos (`alone` of them, strays): just past what he sees, all round him, so that whoever leaves the town meets
## something to fight before long.
## Group: goblin_hordes; made by Main. The host's only (a guest sees the host's goblins).

const FOLDER := "res://data/monsters/goblins/bands/"
const HIDDEN := 30.0 * 16.0 ## px: no horde comes up nearer than this

@export var near: int = 11
@export var after: float = 110.0
@export var alone: int = 16

## Strays: how far from a hunter they come up (px, first what he can't see), where they are let go, how far they keep from each other and from hordes.
const STRAY_RING := Vector2(400.0, 1050.0)
const STRAY_GONE := 1500.0
const STRAY_ROOM := 150.0
## Who goes alone, how readily, and only so many tiles from the town and further.
const STRAYS: Array[Array] = [["goblin_grunt", 5.0, 0.0], ["goblin_spearman", 2.0, 0.0], ["goblin_archer", 2.0, 0.0], ["goblin_shaman", 0.35, 110.0], ["goblin_brute", 0.45, 130.0]]

var bands: Array[GoblinBand] = []
var _rng := RandomNumberGenerator.new()
var _look: float = 3.0
var _next: int = 1
var _settled: bool = false
var _waits: Array[float] = [] ## s until a killed horde is made good


static func of(tree: SceneTree) -> GoblinHordes:
	return tree.get_first_node_in_group(&"goblin_hordes") as GoblinHordes


func _init() -> void:
	name = "GoblinHordes"
	add_to_group(&"goblin_hordes")
	_rng.randomize()
	for file in ResourceLoader.list_directory(FOLDER):
		if file.ends_with(".tres"):
			bands.append(load(FOLDER + file) as GoblinBand)
	bands.sort_custom(func(a: GoblinBand, b: GoblinBand) -> bool: return a.id < b.id)
	GoblinMoves.prepare()


func band_of(id: StringName) -> GoblinBand:
	for b in bands:
		if b.id == id:
			return b
	return null


func _process(delta: float) -> void:
	for i in range(_waits.size() - 1, -1, -1):
		_waits[i] -= delta
		if _waits[i] <= 0.0:
			_waits.remove_at(i)
	_look -= delta
	if Coop.guest():
		return
	_stray_look -= delta
	if _stray_look <= 0.0:
		_stray_look = 0.45
		_look_after_strays()
	if not _coming.is_empty(): # a horde that is on its way: one goblin a frame
		_one(_coming, _coming["at"], _coming["number"], true)
		if (_coming["kinds"] as Array).is_empty():
			_coming = {}
		return
	if _look > 0.0:
		return
	_look = 0.7 if _settled else 0.12 # (at the start they come quickly one after the other)
	var there := living()
	if there.size() + _waits.size() < near:
		_send()
	else:
		_settled = true


var _stray_look: float = 1.0


## The goblins that go alone.
func strays() -> Array[Goblin]:
	var out: Array[Goblin] = []
	for n in get_tree().get_nodes_in_group(&"monster"):
		var g := n as Goblin
		if g and g.has_meta(&"stray") and g.state != Monster.State.DEAD:
			out.append(g)
	return out


## Those left behind go, and one (or two) more comes up somewhere round the hunters, if there are too few.
func _look_after_strays() -> void:
	var folk := Coop.players(get_tree())
	var there := strays()
	for g in there:
		if folk.all(func(p: Player) -> bool: return p.global_position.distance_to(g.global_position) > STRAY_GONE):
			g.queue_free()
	if there.size() < alone + (alone / 2) * maxi(folk.size() - 1, 0):
		send_stray()


## A goblin by himself (now and then two), out of sight and outside the town. Returns them (none: no room there this time).
func send_stray() -> Array[Goblin]:
	var none: Array[Goblin] = []
	var spawner := get_tree().get_first_node_in_group(&"monster_spawner") as MonsterSpawner
	var folk := Coop.players(get_tree())
	if spawner == null or folk.is_empty():
		return none
	var wilds := Wilds.of(get_tree())
	var by := folk[_rng.randi() % folk.size()]
	var least := maxf(STRAY_RING.x, 400.0 * CameraZoom.wide())
	for attempt in 4:
		var at := by.global_position + Vector2.from_angle(_rng.randf() * TAU) * sqrt(_rng.randf_range(least * least, maxf(STRAY_RING.y, least * 1.6) ** 2.0))
		var cell := Vector2i((at / 16.0).floor())
		if TownPlan.TOWN.grow(7).has_point(cell) or not GoblinCamp.near(Vector2(cell)).is_empty() or folk.any(func(p: Player) -> bool: return p.global_position.distance_to(at) < least):
			continue
		if wilds and Wilds.is_wild(at) and not wilds.is_loaded(at) and not wilds.knows(Wilds.key_at(at)):
			return none # (asked for; another time)
		if Fort.enclosed(get_tree(), at) or not spawner.is_free(at):
			continue
		if get_tree().get_nodes_in_group(&"monster").any(func(m: Node) -> bool: return (m as Node2D).global_position.distance_to(at) < STRAY_ROOM):
			continue
		var off := Vector2(cell).distance_to(Rect2(TownPlan.TOWN).get_center())
		var kinds: Array[MonsterData] = []
		var weights := PackedFloat32Array()
		for row: Array in STRAYS:
			if off >= row[2]:
				kinds.append(load("res://data/monsters/%s.tres" % row[0]))
				weights.append(row[1])
		var job := {"kinds": [kinds[_rng.rand_weighted(weights)]], "had": 0}
		if _rng.randf() < 0.18:
			(job["kinds"] as Array).append(kinds[0])
		var number := _next
		_next += 1
		var out: Array[Goblin] = []
		while not (job["kinds"] as Array).is_empty():
			var g := _one(job, at, number, true)
			if g:
				g.set_meta(&"stray", true)
				out.append(g)
		return out
	return none


## Which hordes there are now: number -> how many of it live.
func living() -> Dictionary:
	var out := {}
	for n in get_tree().get_nodes_in_group(&"monster"):
		var g := n as Goblin
		if g and g.has_meta(&"wild") and not g.has_meta(&"stray"):
			out[g.band] = int(out.get(g.band, 0)) + 1
	return out


var _coming: Dictionary = {} ## {"kinds" still to come, "at", "number", "had" how many are there}


## One more horde, a goblin a frame.
func _send() -> void:
	var found := _find(5)
	if not found.is_empty():
		_coming = {"kinds": (found[0] as GoblinBand).roll(_rng), "at": found[1], "number": _next, "had": 0}
		_next += 1


## One more horde at once, out of sight somewhere round the players. Returns it (empty: no room found this time).
func come_up() -> Array[Goblin]:
	var found := _find(24, true)
	var none: Array[Goblin] = []
	return none if found.is_empty() else put(found[0], found[1])


## [band, place] for one more. Land that isn't known yet is asked for (Wilds works it out beside the game) and passed over this time, unless it is `now`.
func _find(tries: int, now: bool = false) -> Array:
	var spawner := get_tree().get_first_node_in_group(&"monster_spawner") as MonsterSpawner
	var players := Coop.players(get_tree())
	if spawner == null or players.is_empty():
		return []
	var wilds := Wilds.of(get_tree())
	var cells := spawner._living_cells()
	for attempt in tries:
		var cell := Vector2i(_rng.randi_range(cells.position.x + 4, cells.end.x - 5), _rng.randi_range(cells.position.y + 4, cells.end.y - 5))
		var at := Vector2(cell * 16) + Vector2(8, 8)
		var off := Vector2(cell).distance_to(Rect2(TownPlan.TOWN).get_center())
		if TownPlan.TOWN.grow(16).has_point(cell) or players.any(func(p: Player) -> bool: return p.global_position.distance_to(at) < HIDDEN * CameraZoom.wide()) or not GoblinCamp.near(Vector2(cell)).is_empty():
			continue
		if not now and wilds and Wilds.is_wild(at) and not wilds.is_loaded(at) and not wilds.knows(Wilds.key_at(at)):
			return [] # (ask for one piece of land at a time)
		if Fort.enclosed(get_tree(), at) or not spawner.is_free(at):
			continue
		if get_tree().get_nodes_in_group(&"monster").any(func(m: Node) -> bool: return (m as Node2D).global_position.distance_to(at) < 260.0):
			continue
		var fits: Array[GoblinBand] = []
		var weights := PackedFloat32Array()
		for b in bands:
			if not b.camp and off >= b.from_town + 60.0:
				fits.append(b)
				weights.append(b.weight)
		if fits.is_empty():
			for b in bands:
				if not b.camp and b.from_town <= 0.0:
					fits.append(b)
					weights.append(b.weight)
		return [fits[_rng.rand_weighted(weights)], at]
	return []


## A band at a place, everybody on free ground round it.
func put(b: GoblinBand, at: Vector2, wild: bool = true) -> Array[Goblin]:
	var out: Array[Goblin] = []
	var job := {"kinds": b.roll(_rng), "had": 0}
	var number := _next
	_next += 1
	while not (job["kinds"] as Array).is_empty():
		var g := _one(job, at, number, wild)
		if g:
			out.append(g)
	return out


## The next goblin of a band, on free ground near `at` (null: there was none).
func _one(job: Dictionary, at: Vector2, number: int, wild: bool) -> Goblin:
	var spawner := get_tree().get_first_node_in_group(&"monster_spawner") as MonsterSpawner
	var kind: MonsterData = (job["kinds"] as Array).pop_front()
	for tries in 12:
		var spot := at + Vector2.from_angle(_rng.randf() * TAU) * Vector2(1.0, 0.75) * _rng.randf_range(4.0, 26.0 + 5.0 * int(job["had"]))
		if spawner.is_free(spot) and spawner.is_free(spot + Vector2(0, -6)):
			var g := spawner.spawn(kind, spot) as Goblin
			g.band = number
			if wild:
				g.set_meta(&"wild", true)
			g.died.connect(_fell)
			job["had"] = int(job["had"]) + 1
			return g
	return null


func _fell(m: Monster) -> void:
	var g := m as Goblin
	if g and g.has_meta(&"wild") and not g.has_meta(&"stray") and not living().has(g.band):
		_waits.append(after)


## All that roam go at once, and new ones come (a new season, tests).
func renew() -> void:
	for n in get_tree().get_nodes_in_group(&"monster"):
		if n is Goblin and n.has_meta(&"wild"):
			n.queue_free()
	_waits.clear()
	_coming = {}
