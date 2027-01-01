class_name Shrines
extends Node
## The old shrines of The Long Dusk. Group: shrines (and item_use_handler); a child of Seasons. They stand in the
## forest only while its SeasonData has `shrines`, in places that come from the year alone (the same for everyone
## in a co-op game). F at one with COST dusk shards kindles it: it heals him, fills his flasks, and burns until
## the season is over, a light the corrupted shy from. When WAKE of them burn, the Duskwarden comes up beside the
## last one. Who has kindled what, and whether the Warden is slain, is saved.

signal kindled(count: int)

const COST := 3
const WAKE := 4
const SHARD := "res://data/items/dusk_shard.tres"
const WARDEN := "res://data/monsters/goblin_warchief.tres"
const APART := 520.0
const FROM_CAMP := 560.0
const REACH := 34.0

var stones: Array[Shrine] = []
var lit: Array[int] = []
var warden_slain: bool = false
var warden: Monster
var _year: int = -1


func _init() -> void:
	name = "Shrines"


func _ready() -> void:
	add_to_group(&"shrines")
	add_to_group(&"item_use_handler")


func _process(_delta: float) -> void:
	if get_tree().get_first_node_in_group(&"fishing_waters"):
		refresh()


func refresh() -> void:
	var data := (get_parent() as Seasons).data
	var clock := get_node(^"/root/GameClock")
	var now := int(clock.get(&"day")) - int(clock.get(&"day_in_season")) if data and data.shrines > 0 else -1
	if now == _year:
		return
	var player := get_tree().get_first_node_in_group(&"player") as Player
	var ground := get_tree().get_first_node_in_group(&"world_ground") as TileMapLayer
	if player == null or ground == null:
		return
	_year = now
	for s in stones:
		s.queue_free()
	stones.clear()
	lit.clear()
	warden_slain = false
	if is_instance_valid(warden) and not Coop.guest():
		warden.queue_free() # the season is over
	warden = null
	if now < 0:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([now, "shrines"])
	var land := (WildsGen.CORE if Wilds.of(get_tree()) else ground.get_used_rect()).grow(-8)
	var water := get_tree().get_first_node_in_group(&"world_water") as TileMapLayer
	var tries := 0
	while stones.size() < data.shrines and tries < 6000:
		tries += 1
		var cell := Vector2i(rng.randi_range(land.position.x, land.end.x - 1), rng.randi_range(land.position.y, land.end.y - 1))
		var at := Vector2(cell * 16) + Vector2(8, 12)
		if at.distance_to(player.respawn_point) < FROM_CAMP or stones.any(func(s: Shrine) -> bool: return s.position.distance_to(at) < APART):
			continue
		if TownPlan.TOWN.grow(8).has_point(cell):
			continue
		if water and range(-3, 4).any(func(x: int) -> bool: return water.get_cell_source_id(cell + Vector2i(x, 0)) >= 0):
			continue
		if not _room(at):
			continue
		var stone := Shrine.new()
		stone.index = stones.size()
		stone.position = at
		player.get_parent().add_child(stone)
		stones.append(stone)
	var map := get_tree().get_first_node_in_group(&"minimap") as Minimap
	if map:
		map.queue_redraw()


func _room(at: Vector2) -> bool:
	var shape := RectangleShape2D.new()
	shape.size = Vector2(52, 34)
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.transform = Transform2D(0.0, at + Vector2(0, -4))
	query.collision_mask = WaterRules.SOLID
	return get_viewport().get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()


## The shrine he stands at (its index), or -1.
func near(at: Vector2) -> int:
	for s in stones:
		if s.global_position.distance_to(at) < REACH:
			return s.index
	return -1


func interact(_at: Vector2) -> bool:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	var i := near(player.global_position)
	if i < 0 or i in lit:
		return false
	var shard := load(SHARD) as ItemData
	if player.inventory.count_of(shard) < COST:
		SpeechBubble.say(player, "%d DUSK SHARDS" % COST, 36.0, 1.6)
		return true
	player.inventory.take(shard, COST)
	player.heal(player.max_health)
	player.stamina = player.max_stamina
	player.mana = player.max_mana
	player.refill_potions()
	kindle(i)
	Coop.tell(&"shrine", [i])
	return true


func handle_item_use(_slot: int, _at: Vector2) -> StringName:
	return &""


## Shrine `i` burns from now on. The fourth wakes the Warden (on the host).
func kindle(i: int, quietly: bool = false) -> void:
	if i in lit or i >= stones.size():
		return
	lit.append(i)
	stones[i].kindle(quietly)
	kindled.emit(lit.size())
	if lit.size() >= WAKE and not warden_slain and not quietly:
		_wake(stones[i].global_position)


func _wake(at: Vector2) -> void:
	SeasonCard.announce(get_tree(), "A Warchief Comes", "Four shrines burn. He has seen them", Color("d86a4a"), null, true)
	if Coop.guest() or is_instance_valid(warden):
		return
	var spawner := get_tree().get_first_node_in_group(&"monster_spawner") as MonsterSpawner
	if spawner == null:
		return
	var spot := at + Vector2(0, 90)
	for a in 16: # open ground near by
		var try_at := at + Vector2.RIGHT.rotated(TAU * a / 16.0) * 92.0
		if spawner.is_free(try_at) and spawner.is_free(try_at + Vector2(16, 0)) and spawner.is_free(try_at - Vector2(16, 0)):
			spot = try_at
			break
	warden = spawner.spawn(load(WARDEN) as MonsterData, spot)
	warden.provoke()
	warden.died.connect(func(_m: Monster) -> void: warden_slain = true)


# ---------------------------------------------------------------- saving (SaveGame)

func save_state() -> Dictionary:
	return {"year": _year, "lit": lit.duplicate(), "slain": warden_slain}


func load_state(state: Dictionary) -> void:
	refresh()
	if int(state.get("year", -2)) != _year:
		return
	for i: int in state.get("lit", []):
		kindle(i, true)
	warden_slain = bool(state.get("slain", false))
	if lit.size() >= WAKE and not warden_slain and not Coop.guest(): # it still walks
		_wake(stones[lit.back()].global_position)
