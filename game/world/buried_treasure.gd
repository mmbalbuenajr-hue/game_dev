class_name BuriedTreasure
extends Node2D
## Buried chests: now and then an X appears on the map (the world map shows it even on ground he hasn't
## seen; the minimap when it is near) and a patch of disturbed earth lies there. `digs` strokes of the
## shovel bring up the chest; what is in it comes from `treasure` (TreasureData). At most `max_marks` at a
## time; each new day may bury another. Group: treasure. Made by Main. In co-op the host buries them; who
## digs one up gets what is in it.

const PICKUP := preload("res://game/items/item_pickup.gd")
const ART := "res://assets/art/environment/treasure/"
const DATA := "res://data/world/treasure.tres"

@export var max_marks: int = 2
@export var new_mark_chance: float = 0.5 ## each new day
@export var digs: int = 3
## Tiles from the camp.
@export var nearest: float = 38.0
@export var farthest: float = 260.0

var treasure: TreasureData
var marks: Array[Dictionary] = [] # {"at": Vector2, "left": int, "sprite": Sprite2D}

var _rng := RandomNumberGenerator.new()
var _ground: TileMapLayer
var _player: Player


func _ready() -> void:
	add_to_group(&"treasure")
	_rng.randomize()
	treasure = load(DATA) as TreasureData
	_setup.call_deferred()


func _setup() -> void:
	for i in 3:
		await get_tree().physics_frame # the world's bodies are in the physics space from now on
	_ground = get_tree().get_first_node_in_group(&"world_ground") as TileMapLayer
	_player = get_tree().get_first_node_in_group(&"player") as Player
	if _player:
		_player.tool_used.connect(_on_tool_used)
	var clock := get_node_or_null(^"/root/GameClock")
	if clock:
		clock.connect(&"day_passed", _on_day_passed)
	if marks.is_empty() and not Coop.guest():
		bury()


func _on_day_passed(_day: int) -> void:
	if not Coop.guest() and marks.size() < max_marks and _rng.randf() < new_mark_chance:
		bury()


## Buries a chest somewhere free and marks it. Its place, or INF if none was found.
func bury() -> Vector2:
	if _ground == null or _player == null:
		return Vector2.INF
	for attempt in 200:
		var at := _player.respawn_point + Vector2.RIGHT.rotated(_rng.randf() * TAU) * _rng.randf_range(nearest, farthest) * 16.0
		var cell := _ground.local_to_map(_ground.to_local(at))
		at = _ground.to_global(_ground.map_to_local(cell))
		var wilds := Wilds.of(get_tree())
		if (wilds.is_open(at) if wilds and not wilds.is_loaded(at) else _ground.get_cell_source_id(cell) >= 0 and _is_free(at)):
			mark(at)
			Coop.tell(&"mark", [at])
			return at
	return Vector2.INF


func _is_free(at: Vector2) -> bool:
	if TownPlan.TOWN.grow(2).has_point(Vector2i((at / 16.0).floor())):
		return false
	var grass := get_tree().get_first_node_in_group(&"tall_grass") as TallGrass
	if grass and grass.is_grass(at):
		return false
	var spawner := get_tree().get_first_node_in_group(&"critter_spawner") as CritterSpawner
	if spawner and spawner.is_water(at):
		return false
	var circle := CircleShape2D.new()
	circle.radius = 18.0
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = circle
	query.transform = Transform2D(0.0, at)
	query.collision_mask = WaterRules.SOLID | (1 << 6) # world, interactables
	query.collide_with_areas = true
	return get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()


## Puts an X at `at` (also told by the host, or from a save).
func mark(at: Vector2, left: int = -1) -> void:
	var s := Sprite2D.new()
	s.texture = load(ART + "x_mark.png")
	s.position = at
	add_child(s)
	marks.append({"at": at, "left": left if left > 0 else digs, "sprite": s})


## The buried chest within a shovel's reach of `at`: its index, or -1.
func mark_at(at: Vector2) -> int:
	for i in marks.size():
		if (marks[i]["at"] as Vector2).distance_to(at) < 15.0:
			return i
	return -1


func _on_tool_used(item: ItemData, at: Vector2) -> void:
	if item and item.tool == &"shovel":
		dig(at)


## One stroke of the shovel. True if there is something buried there.
func dig(at: Vector2) -> bool:
	var i := mark_at(at)
	if i < 0:
		return false
	var m := marks[i]
	m["left"] = int(m["left"]) - 1
	_earth(m["at"], 12)
	_play(&"puddle_step" if int(m["left"]) > 0 else &"wood_break", m["at"])
	if int(m["left"]) > 0:
		var s := m["sprite"] as Sprite2D
		s.texture = load(ART + "x_dug.png")
		return true
	Coop.tell(&"treasure", [m["at"]])
	unearth(m["at"], true)
	return true


## The chest comes up and opens; with `loot` what is in it pops out for him.
func unearth(at: Vector2, loot: bool) -> void:
	var i := mark_at(at)
	if i < 0:
		return
	var spot: Vector2 = marks[i]["at"]
	(marks[i]["sprite"] as Sprite2D).texture = load(ART + "hole.png")
	var hole := marks[i]["sprite"] as Sprite2D
	marks.remove_at(i)
	var entities := _player.get_parent()
	var chest := Sprite2D.new()
	chest.texture = load(ART + "chest.png")
	chest.position = spot + Vector2(0, 5)
	chest.offset = Vector2(0, -chest.texture.get_height() / 2.0)
	chest.scale = Vector2(1.0, 0.2)
	entities.add_child(chest)
	var t := chest.create_tween()
	t.tween_property(chest, ^"scale", Vector2(0.9, 1.2), 0.16).set_ease(Tween.EASE_OUT)
	t.tween_property(chest, ^"scale", Vector2.ONE, 0.12)
	t.tween_interval(0.35)
	t.tween_callback(func() -> void:
		chest.texture = load(ART + "chest_open.png")
		chest.offset = Vector2(0, -chest.texture.get_height() / 2.0)
		_glitter(spot)
		_play(&"fish_catch", spot)
		if loot:
			_spill(entities, spot))
	t.tween_interval(8.0)
	t.tween_property(chest, ^"modulate:a", 0.0, 1.0)
	t.parallel().tween_property(hole, ^"modulate:a", 0.0, 1.0)
	t.tween_callback(hole.queue_free)
	t.tween_callback(chest.queue_free)


func _spill(entities: Node, spot: Vector2) -> void:
	var drops := treasure.roll(_rng) if treasure else {}
	var all: Array[ItemData] = []
	for item: ItemData in drops:
		for n in int(drops[item]):
			all.append(item)
	for k in all.size():
		var pickup := Node2D.new()
		pickup.set_script(PICKUP)
		pickup.set(&"item", all[k])
		pickup.position = spot + Vector2(0, -4)
		entities.add_child(pickup)
		var a := TAU * k / all.size() + _rng.randf_range(-0.2, 0.2)
		pickup.call(&"pop", Vector2(cos(a) * 24.0, 8.0 + sin(a) * 14.0) * _rng.randf_range(0.8, 1.1))


func _earth(at: Vector2, amount: int) -> void:
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = amount
	p.lifetime = 0.6
	p.direction = Vector2.UP
	p.spread = 50.0
	p.initial_velocity_min = 25.0
	p.initial_velocity_max = 60.0
	p.gravity = Vector2(0, 190)
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.0
	p.color = Color("4d311f")
	p.z_index = 1
	p.position = at
	p.finished.connect(p.queue_free)
	add_child(p)
	p.emitting = true


func _glitter(at: Vector2) -> void:
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.explosiveness = 0.5
	p.amount = 18
	p.lifetime = 0.9
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(8, 3)
	p.direction = Vector2.UP
	p.spread = 30.0
	p.initial_velocity_min = 14.0
	p.initial_velocity_max = 36.0
	p.gravity = Vector2(0, 10)
	p.color = Color("ecd08f")
	p.z_index = 2
	p.position = at + Vector2(0, -8)
	p.finished.connect(p.queue_free)
	add_child(p)
	p.emitting = true


func _play(set_name: StringName, at: Vector2) -> void:
	var p := AudioStreamPlayer2D.new()
	p.stream = load("res://assets/audio/sfx/%s.tres" % set_name)
	p.bus = &"SFX"
	p.max_distance = 400.0
	p.position = at
	p.finished.connect(p.queue_free)
	add_child(p)
	p.play()


# ---------------------------------------------------------------- saving (SaveGame)

func save_state() -> Dictionary:
	return {"marks": marks.map(func(m: Dictionary) -> Array: return [m["at"], m["left"]])}


func load_state(state: Dictionary) -> void:
	for m in marks:
		(m["sprite"] as Sprite2D).queue_free()
	marks.clear()
	for m: Array in state.get("marks", []):
		mark(m[0], int(m[1]))
