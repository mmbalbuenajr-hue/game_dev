class_name GoblinHordes
extends Node
## The hordes that roam the forest (GoblinBand, data/monsters/goblins/bands): `near` of them live round the players at a time, never close to the town, a camp
## or in anybody's sight when they come; those left far behind are let go, and a horde that was killed is followed by another after `after` s, somewhere else.
## Group: goblin_hordes; made by Main. The host's only (a guest sees the host's goblins).

const FOLDER := "res://data/monsters/goblins/bands/"
const HIDDEN := 30.0 * 16.0 ## px: no horde comes up nearer than this

@export var near: int = 11
@export var after: float = 110.0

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
	if _look > 0.0 or Coop.guest():
		return
	_look = 0.7 if _settled else 0.12 # (at the start they come quickly one after the other)
	var there := living()
	if there.size() + _waits.size() < near:
		come_up()
	else:
		_settled = true


## Which hordes there are now: number -> how many of it live.
func living() -> Dictionary:
	var out := {}
	for n in get_tree().get_nodes_in_group(&"monster"):
		var g := n as Goblin
		if g and g.has_meta(&"wild"):
			out[g.band] = int(out.get(g.band, 0)) + 1
	return out


## One more horde, out of sight somewhere round the players. Returns it (empty: no room found this time).
func come_up() -> Array[Goblin]:
	var spawner := get_tree().get_first_node_in_group(&"monster_spawner") as MonsterSpawner
	var none: Array[Goblin] = []
	var players := Coop.players(get_tree())
	if spawner == null or players.is_empty():
		return none
	var cells := spawner._living_cells()
	for attempt in 24:
		var cell := Vector2i(_rng.randi_range(cells.position.x + 4, cells.end.x - 5), _rng.randi_range(cells.position.y + 4, cells.end.y - 5))
		var at := Vector2(cell * 16) + Vector2(8, 8)
		var off := Vector2(cell).distance_to(Rect2(TownPlan.TOWN).get_center())
		if TownPlan.TOWN.grow(16).has_point(cell) or Fort.enclosed(get_tree(), at) or not spawner.is_free(at):
			continue
		if players.any(func(p: Player) -> bool: return p.global_position.distance_to(at) < HIDDEN * CameraZoom.wide()) or not GoblinCamp.near(Vector2(cell)).is_empty():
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
		return put(fits[_rng.rand_weighted(weights)], at)
	return none


## A band at a place, everybody on free ground round it.
func put(b: GoblinBand, at: Vector2, wild: bool = true) -> Array[Goblin]:
	var spawner := get_tree().get_first_node_in_group(&"monster_spawner") as MonsterSpawner
	var out: Array[Goblin] = []
	var number := _next
	_next += 1
	for kind in b.roll(_rng):
		for tries in 12:
			var spot := at + Vector2.from_angle(_rng.randf() * TAU) * Vector2(1.0, 0.75) * _rng.randf_range(4.0, 26.0 + 5.0 * out.size())
			if spawner.is_free(spot) and spawner.is_free(spot + Vector2(0, -6)):
				var g := spawner.spawn(kind, spot) as Goblin
				g.band = number
				if wild:
					g.set_meta(&"wild", true)
				g.died.connect(_fell)
				out.append(g)
				break
	return out


func _fell(m: Monster) -> void:
	var g := m as Goblin
	if g and g.has_meta(&"wild") and not living().has(g.band):
		_waits.append(after)


## All that roam go at once, and new ones come (a new season, tests).
func renew() -> void:
	for n in get_tree().get_nodes_in_group(&"monster"):
		if n is Goblin and n.has_meta(&"wild"):
			n.queue_free()
	_waits.clear()
