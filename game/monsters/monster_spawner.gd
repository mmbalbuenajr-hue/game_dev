class_name MonsterSpawner
extends Node2D
## Scatters the forest's monsters over the map at the start (kinds and numbers in `species` /
## `counts`, wolves in small packs via `pack_sizes`), never near the camp, only on open ground
## (no tree, rock or plot on the tile). A monster that dies comes back somewhere else after
## respawn_seconds, out of the player's sight. Monsters go into the y-sorted Entities node.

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

var _rng := RandomNumberGenerator.new()
var _entities: Node2D
var _ground: TileMapLayer
var _camp: Vector2
var _cells: Rect2i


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
	_cells = _ground.get_used_rect()
	for i in species.size():
		var count := counts[i] if i < counts.size() else 0
		var pack := pack_sizes[i] if i < pack_sizes.size() else 1
		var placed := 0
		var tries := 0
		while placed < count and tries < count * 4: # give up on a crowded map rather than loop forever
			var size := mini(_rng.randi_range(maxi(1, pack - 1), pack), count - placed)
			placed += _spawn_pack(species[i], size, _camp, safe_radius)
			tries += 1


## Puts `size` monsters together on a free spot at least `away` pixels from `from`. Returns how many.
func _spawn_pack(data: MonsterData, size: int, from: Vector2, away: float) -> int:
	for attempt in 40:
		var cell := Vector2i(_rng.randi_range(_cells.position.x + 3, _cells.end.x - 4),
			_rng.randi_range(_cells.position.y + 3, _cells.end.y - 4))
		var at := _ground.map_to_local(cell)
		if at.distance_to(from) < away or not is_free(at):
			continue
		var n := 0
		for k in size:
			var spot := at if k == 0 else at + Vector2(_rng.randf_range(-24, 24), _rng.randf_range(-24, 24))
			if k == 0 or is_free(spot):
				spawn(data, spot)
				n += 1
		return n
	return 0


## True if nothing solid (trees, rocks, the camp) is on that spot.
func is_free(at: Vector2) -> bool:
	var query := PhysicsPointQueryParameters2D.new()
	query.position = at
	query.collision_mask = 1 # world
	query.collide_with_areas = false
	return get_world_2d().direct_space_state.intersect_point(query, 1).is_empty()


func spawn(data: MonsterData, at: Vector2) -> Monster:
	var m := CharacterBody2D.new()
	m.name = String(data.id).capitalize().replace(" ", "")
	m.set_script(MONSTER_SCRIPT)
	m.set(&"data", data)
	m.position = at
	_entities.add_child(m, true)
	(m as Monster).died.connect(_on_died)
	return m as Monster


func _on_died(monster: Monster) -> void:
	var data := monster.data
	get_tree().create_timer(respawn_seconds, false).timeout.connect(func() -> void:
		var player := get_tree().get_first_node_in_group(&"player") as Node2D
		_spawn_pack(data, 1, player.global_position if player else _camp, respawn_distance * CameraZoom.wide()))
