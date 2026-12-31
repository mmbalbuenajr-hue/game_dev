class_name GoblinHordes
extends Node
## The hordes that roam the forest (GoblinBand, data/monsters/goblins/bands), every people's: whose land it is (Territory) says who comes, how dangerous it is
## there says how strong they are. `near` of them live round the players at a time, never close to the town, a camp or in anybody's sight when they come; those left far behind are let go, and a horde that was killed is followed by another after `after` s, somewhere else.
## Between them goblins go about alone or by twos (`alone` of them, strays): just past what he sees, all round him, so that whoever leaves the town meets
## something to fight before long.
## In a giant's land (Lairland) there are more of them and stronger ones the nearer his lair (`deep`): `more` hordes, closer together, bigger, of the kinds that
## elsewhere live farther out, hardened, with more elites.
## Group: goblin_hordes; made by Main. The host's only (a guest sees the host's goblins).

const FOLDER := "res://data/monsters/goblins/bands/"
const HIDDEN := 30.0 * 16.0 ## px: no horde comes up nearer than this

@export var near: int = 11
@export var after: float = 110.0
@export var alone: int = 16
@export var more: Vector2i = Vector2i(7, 8) ## by the lair: so many more hordes, so many more alone

## Strays: how far from a hunter they come up (px, first what he can't see), where they are let go, how far they keep from each other and from hordes.
const STRAY_RING := Vector2(400.0, 1050.0)
const STRAY_GONE := 1500.0
const STRAY_ROOM := 150.0
## Who goes alone on whose land: [kind, how readily, from which zone on]. ANIMALS live everywhere.
const STRAYS := {
	&"goblins": [["goblin_grunt", 5.0, 1], ["goblin_spearman", 2.0, 1], ["goblin_archer", 2.0, 1], ["goblin_scout", 1.5, 1], ["goblin_shieldbearer", 1.2, 2], ["goblin_shaman", 0.4, 2], ["goblin_assassin", 0.6, 2], ["goblin_brute", 0.5, 3]],
	&"dead": [["skeleton", 5.0, 1], ["skeleton_archer", 2.0, 1], ["rotting_corpse", 2.5, 1], ["forest_wraith", 0.6, 2], ["skeleton_knight", 0.7, 3]],
	&"spiders": [["spiderling", 4.0, 1], ["woodland_spider", 4.0, 1], ["venom_spider", 1.0, 2], ["webspinner", 0.7, 3], ["armored_spider", 0.6, 3]],
	&"nature": [["rootling_wild", 4.0, 1], ["thornling", 2.0, 1], ["spore_crawler", 2.4, 1], ["corrupted_bloom", 2.0, 2], ["bramble_beast", 0.5, 3], ["corrupted_treant", 0.3, 4]],
	&"orcs": [["orc_warrior", 4.0, 1], ["war_boar", 1.0, 2], ["orc_berserker", 1.0, 3], ["ogre", 0.5, 4], ["forest_troll", 0.5, 3]],
	&"mire": [["mire_hopper", 4.0, 1], ["blood_leech", 2.0, 1], ["mire_spearman", 2.0, 1], ["venom_toad", 1.0, 2], ["river_stalker", 1.2, 2]],
	&"beasts": [["wild_boar", 3.0, 1], ["wild_wolf", 3.0, 1], ["grizzly", 0.8, 2], ["dire_wolf", 0.8, 3]],
}
## How likely the next of a band is an elite, by zone (until there is one).
const ELITES := [0.0, 0.01, 0.035, 0.06, 0.10]
const ANIMALS := 0.2 ## of all who go alone are animals, whose land it may be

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


## How much of the land where the hunters are is a giant's, 0..1 (the deepest of them counts).
func deep() -> float:
	var out := 0.0
	for p in Coop.players(get_tree()):
		if not p.is_flying():
			out = maxf(out, Lairland.strength(p.global_position / 16.0))
	return out


## As dangerous as a spot really is: a giant's land counts for more.
static func danger(tile: Vector2) -> int:
	return clampi(Territory.zone(tile) + Lairland.depth(tile), 1, 4)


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
	if there.size() + _waits.size() < near + roundi(more.x * deep()):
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
	if there.size() < alone + roundi(more.y * deep()) + (alone / 2) * maxi(folk.size() - 1, 0):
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
		if get_tree().get_nodes_in_group(&"monster").any(func(m: Node) -> bool: return (m as Node2D).global_position.distance_to(at) < STRAY_ROOM * lerpf(1.0, 0.65, Lairland.strength(at / 16.0))):
			continue
		var zone := danger(Vector2(cell))
		var kinds: Array[MonsterData] = []
		var weights := PackedFloat32Array()
		for row: Array in STRAYS[&"beasts" if _rng.randf() < ANIMALS else Territory.people(Vector2(cell))]:
			if zone >= int(row[2]):
				kinds.append(load("res://data/monsters/%s.tres" % row[0]))
				weights.append(row[1])
		var job := {"kinds": [kinds[_rng.rand_weighted(weights)]], "had": 0}
		if _rng.randf() < 0.18 or job["kinds"][0].id == &"spiderling":
			(job["kinds"] as Array).append(kinds[0])
		if not GoblinMoves.fetch(job["kinds"][0]):
			return none # (its pictures first; another time)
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
		for kind in (found[0] as GoblinBand).kinds: # (their pictures first, one a time: a big sheet takes a moment to load)
			if not GoblinMoves.fetch(kind):
				_look = 0.1
				return
		_coming = {"kinds": _rolled(found[0], found[1]), "at": found[1], "number": _next, "had": 0}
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
	if _rng.randf() < deep(): # (his own are never far)
		var by := Vector2i(players[_rng.randi() % players.size()].global_position / 16.0)
		cells = Rect2i(by - Vector2i(88, 62), Vector2i(176, 124)).intersection(cells)
		if cells.size.x < 20 or cells.size.y < 20:
			return []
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
		if get_tree().get_nodes_in_group(&"monster").any(func(m: Node) -> bool: return (m as Node2D).global_position.distance_to(at) < lerpf(260.0, 190.0, Lairland.strength(at / 16.0))):
			continue
		var fits := fitting(Vector2(cell))
		if fits.is_empty():
			continue
		var weights := PackedFloat32Array()
		for b in fits:
			weights.append(b.weight * _hour(b))
		return [fits[_rng.rand_weighted(weights)], at]
	return []


## The bands that live at a tile.
func fitting(tile: Vector2) -> Array[GoblinBand]:
	var who := Territory.people(tile)
	var zone := danger(tile) if Territory.zone(tile) > 0 else 0
	var off := tile.distance_to(Rect2(TownPlan.TOWN).get_center())
	var out: Array[GoblinBand] = []
	for b in bands:
		if not b.camp and b.faction == who and zone >= b.zones.x and zone <= b.zones.y and off >= b.from_town + (60.0 if b.from_town > 0.0 else 0.0):
			out.append(b)
	return out


## Some like the night, some the rain.
func _hour(b: GoblinBand) -> float:
	var clock := get_node_or_null(^"/root/GameClock")
	var dark := float(clock.call(&"darkness")) if clock else 0.0
	var w := get_tree().get_first_node_in_group(&"weather") as Weather
	return lerpf(1.0, b.night, dark) * lerpf(1.0, b.rain, clampf(w.rain, 0.0, 1.0) if w else 0.0)


## A band at a place, everybody on free ground round it.
func put(b: GoblinBand, at: Vector2, wild: bool = true) -> Array[Goblin]:
	var out: Array[Goblin] = []
	var job := {"kinds": _rolled(b, at) if wild else b.roll(_rng), "had": 0}
	var number := _next
	_next += 1
	while not (job["kinds"] as Array).is_empty():
		var g := _one(job, at, number, wild)
		if g:
			out.append(g)
	return out


## Who comes: one more of its commonest for each step into a giant's land.
func _rolled(b: GoblinBand, at: Vector2) -> Array[MonsterData]:
	var out := b.roll(_rng)
	var most := 0
	for i in b.kinds.size():
		if b.most[i] > b.most[most]:
			most = i
	for n in Lairland.depth(at / 16.0):
		out.append(b.kinds[most])
	return out


## The next goblin of a band, on free ground near `at` (null: there was none).
func _one(job: Dictionary, at: Vector2, number: int, wild: bool) -> Goblin:
	var spawner := get_tree().get_first_node_in_group(&"monster_spawner") as MonsterSpawner
	var kind: MonsterData = (job["kinds"] as Array).pop_front()
	for tries in 12:
		var spot := at + Vector2.from_angle(_rng.randf() * TAU) * Vector2(1.0, 0.75) * _rng.randf_range(4.0, 26.0 + 5.0 * int(job["had"]))
		if spawner.is_free(spot) and spawner.is_free(spot + Vector2(0, -6)):
			var zone := danger(spot / 16.0) if wild else 0
			var steps := Lairland.depth(spot / 16.0) if wild and not kind.is_boss else 0
			var elite := 0
			if wild and not kind.is_boss and kind.id != &"spiderling" and not job.has("elite") and _rng.randf() < float(ELITES[zone]) * (1.0 + 0.6 * steps):
				elite = Elites.any(_rng, zone)
				job["elite"] = true # (one in a band)
			var g := spawner.spawn(kind, spot, -1, Elites.code(elite, steps)) as Goblin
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
