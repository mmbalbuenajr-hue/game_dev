class_name MonsterSpawner
extends Node2D
## Scatters the forest's monsters over the map at the start (kinds and numbers in `species` /
## `counts`, wolves in small packs via `pack_sizes`), never near the camp, only on open ground
## (no tree, rock or plot on the tile). A monster that dies comes back somewhere else after
## respawn_seconds, out of the player's sight. Where there are seasons, kinds and numbers are the season's
## (SeasonData.monsters): when it turns, those that don't belong any more leave while nobody looks and the new
## ones come (`turn_over`). Monsters go into the y-sorted Entities node.

const MONSTER_SCRIPT := preload("res://game/monsters/monster.gd")

@export var species: Array[MonsterData] = []
## How many of each kind (index matches species).
@export var counts: PackedInt32Array = PackedInt32Array()
## Group size of each kind: 1 = alone, 3 = packs of 2..3.
@export var pack_sizes: PackedInt32Array = PackedInt32Array()
## No monster starts within this many pixels of the camp (the player's start).
@export var safe_radius: float = 22.0 * 16.0
@export var respawn_seconds: float = 120.0
## A respawned monster appears at least this far from the player (pixels).
@export var respawn_distance: float = 28.0 * 16.0
## 0 = a different layout every game.
@export var rng_seed: int = 0

const LIVING := Vector2(2432, 1616) ## px either way of a player: the size of the old map

var _rng := RandomNumberGenerator.new()
var _entities: Node2D
var _ground: TileMapLayer
var _camp: Vector2
var _cells: Rect2i
var _wait: float = 0.0
var _pending: int = 0 # deaths that are still to be made good


func _ready() -> void:
	add_to_group(&"monster_spawner")
	if rng_seed != 0:
		_rng.seed = rng_seed
	else:
		_rng.randomize()
	_spawn_all.call_deferred()


func _spawn_all() -> void:
	if Coop.guest():
		return # the host's monsters are the only ones
	await get_tree().physics_frame # the world's bodies are in the physics space from now on
	_entities = get_parent().get_node_or_null(^"Entities") as Node2D
	_ground = get_tree().get_first_node_in_group(&"world_ground") as TileMapLayer
	var player := get_tree().get_first_node_in_group(&"player") as Node2D
	if _entities == null or _ground == null:
		return
	_camp = player.global_position if player else Vector2.ZERO
	_cells = WildsGen.CORE if Wilds.of(get_tree()) else _ground.get_used_rect()
	_take_season()
	_wait = 5.0
	for i in species.size():
		var count := counts[i] if i < counts.size() else 0
		var pack := pack_sizes[i] if i < pack_sizes.size() else 1
		var placed := 0
		var tries := 0
		while placed < count and tries < count * 4: # give up on a crowded map rather than loop forever
			var size := mini(_rng.randi_range(maxi(1, pack - 1), pack), count - placed)
			placed += _spawn_pack(species[i], size, _camp, safe_radius)
			tries += 1


## Kinds and numbers of the season there is now.
func _take_season() -> void:
	var now := Seasons.now(get_tree())
	if now == null:
		return
	species = now.monsters.duplicate()
	counts = now.monster_counts.duplicate()
	pack_sizes = now.monster_packs.duplicate()


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0 or _entities == null or Coop.guest():
		return
	_wait = 1.0
	_take_season()
	_let_go()
	turn_over(4)


## The season's monsters at once (testing: Seasons.jump_to); those in sight stay.
func renew() -> void:
	_take_season()
	var hordes := GoblinHordes.of(get_tree())
	if hordes:
		hordes.renew()
	turn_over(1000) # those that don't belong go
	turn_over.call_deferred(1000)


## The land is wide: monsters live round the players only (as many as the old map held), and those left far
## behind are let go.
func _let_go() -> void:
	if Wilds.of(get_tree()) == null:
		return
	var folk := Coop.players(get_tree())
	for node in get_tree().get_nodes_in_group(&"monster"):
		var m := node as Monster
		if m and m.has_meta(&"wild") and not m.data.is_boss and folk.all(func(p: Player) -> bool:
				var d := (p.global_position - m.global_position).abs()
				return d.x > LIVING.x * 1.25 or d.y > LIVING.y * 1.25):
			m.queue_free()


## The land monsters may come up in now: round one of the players.
func _living_cells() -> Rect2i:
	var folk := Coop.players(get_tree())
	if Wilds.of(get_tree()) == null or folk.is_empty():
		return _cells
	var at := folk[_rng.randi() % folk.size()].global_position
	return Rect2i(Vector2i(((at - LIVING) / 16.0).floor()), Vector2i(LIVING / 8.0)).intersection(WildsGen.RECT)


## How many of each kind live now.
func census() -> Dictionary:
	var out := {}
	for node in get_tree().get_nodes_in_group(&"monster"):
		var m := node as Monster
		if m and m.state != Monster.State.DEAD:
			out[m.kin] = int(out.get(m.kin, 0)) + 1
	return out


## Brings the forest nearer to its season, `steps` monsters at a time, never in anyone's sight.
func turn_over(steps: int) -> void:
	var there := census()
	var total := 0
	var want := 0
	for d: MonsterData in there:
		total += int(there[d])
	for i in counts.size():
		want += counts[i]
	for node in get_tree().get_nodes_in_group(&"monster"):
		if steps <= 0:
			break
		var m := node as Monster
		if m == null or m.state == Monster.State.DEAD or not m.has_meta(&"wild"):
			continue
		var i := species.find(m.kin)
		var most := counts[i] if i >= 0 else 0
		if int(there.get(m.kin, 0)) > most and not _seen(m.global_position):
			there[m.kin] = int(there[m.kin]) - 1
			total -= 1
			steps -= 1
			m.queue_free()
	# newcomers, the kind that is missing most; those killed lately are waited for
	var player := get_tree().get_first_node_in_group(&"player") as Node2D
	while steps > 0 and total + _pending < want:
		var i := _scarcest(there)
		if i < 0:
			return
		var n := _spawn_pack(species[i], mini(maxi(pack_sizes[i], 1), counts[i] - int(there.get(species[i], 0))),
			player.global_position if player else _camp, respawn_distance * CameraZoom.wide())
		if n == 0:
			return
		there[species[i]] = int(there.get(species[i], 0)) + n
		total += n
		steps -= n


## The kind that is furthest below its number (-1: none is).
func _scarcest(there: Dictionary) -> int:
	var best := -1
	var least := 1.0
	for i in species.size():
		var share := float(there.get(species[i], 0)) / maxf(counts[i], 1.0)
		if counts[i] > 0 and share < least:
			least = share
			best = i
	return best


func _seen(at: Vector2) -> bool:
	for p in Coop.players(get_tree()):
		if p.global_position.distance_to(at) < Monster.ACTIVE_RANGE / CameraZoom.FARTHEST:
			return true
	return false


## Puts `size` monsters together on a free spot at least `away` pixels from `from`. Returns how many.
func _spawn_pack(data: MonsterData, size: int, from: Vector2, away: float) -> int:
	var cells := _living_cells()
	for attempt in 40:
		var cell := Vector2i(_rng.randi_range(cells.position.x + 3, cells.end.x - 4),
			_rng.randi_range(cells.position.y + 3, cells.end.y - 4))
		var at := _ground.map_to_local(cell)
		if Fort.enclosed(get_tree(), at):
			continue # walled land is his
		if TownPlan.TOWN.grow(14).has_point(cell):
			continue
		if at.distance_to(from) < away or at.distance_to(_camp) < safe_radius or not is_free(at):
			continue
		var n := 0
		for k in size:
			var spot := at if k == 0 else at + Vector2(_rng.randf_range(-24, 24), _rng.randf_range(-24, 24))
			if k == 0 or is_free(spot):
				spawn(data, spot).set_meta(&"wild", true)
				n += 1
		return n
	return 0


## True if nothing solid (trees, rocks, the camp) is on that spot.
func is_free(at: Vector2) -> bool:
	var wilds := Wilds.of(get_tree())
	if wilds and not wilds.is_loaded(at):
		return wilds.is_open(at)
	var query := PhysicsPointQueryParameters2D.new()
	query.position = at
	query.collision_mask = WaterRules.SOLID
	query.collide_with_areas = false
	return get_world_2d().direct_space_state.intersect_point(query, 1).is_empty()


## `number`: which one of its kind (a goblin's look is drawn from it); -1 = any. `elite`: Elites.ALL.
func spawn(data: MonsterData, at: Vector2, number: int = -1, elite: int = 0) -> Monster:
	var m := CharacterBody2D.new()
	m.name = String(data.id).capitalize().replace(" ", "")
	m.set_script(data.brain if data.brain else MONSTER_SCRIPT)
	m.set(&"data", data)
	m.set_meta(&"number", number if number >= 0 else _rng.randi() % 60000)
	if elite > 0:
		m.set_meta(&"elite", elite)
	m.position = at
	_entities.add_child(m, true)
	(m as Monster).died.connect(_on_died)
	return m as Monster


func _on_died(monster: Monster) -> void:
	if not monster.has_meta(&"wild"):
		return
	_pending += 1
	var data := monster.kin
	get_tree().create_timer(respawn_seconds, false).timeout.connect(func() -> void:
		_pending -= 1
		var there := census()
		var i := species.find(data)
		if i < 0 or int(there.get(data, 0)) >= counts[i]: # the season has moved on
			i = _scarcest(there)
		var player := get_tree().get_first_node_in_group(&"player") as Node2D
		if i >= 0:
			_spawn_pack(species[i], 1, player.global_position if player else _camp, respawn_distance * CameraZoom.wide()))
