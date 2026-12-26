class_name Forage
extends Node
## Wild plants, mushrooms, nuts and berries to gather with F: each season has its own (SeasonData.forage).
## Group: forage; a child of Seasons. They lie on free ground all over the forest and are laid out afresh every
## `days` days and with each season. Where they lie comes from the day alone, so everyone in a co-op game has
## the same ones, and what one player picks goes for all (Harvesting tells it).

const ART := "res://assets/art/seasons/forage/%s.png"
## Item -> its picture on the ground, where that isn't the item's own name.
const PICTURE := {&"nuts": "hazelnuts"}
const CLEAR_OF_CAMP := 330.0

@export var days: int = 5

var _wave := Vector2i(-1, -1)
var _things: Array[Node] = []
var _picked: Array[Vector2] = []
var _watch: float = 0.0


func _init() -> void:
	name = "Forage"


func _ready() -> void:
	add_to_group(&"forage")
	_bind.call_deferred()


func _bind() -> void:
	var wilds := Wilds.of(get_tree())
	if wilds:
		wilds.chunk_loaded.connect(_on_chunk_loaded)


## A piece of the wilds: its share of the season's plants, laid out from the day and the place alone.
func _on_chunk_loaded(key: Vector2i, chunk: Node2D) -> void:
	_things = _things.filter(func(t: Variant) -> bool: return is_instance_valid(t))
	var data := (get_parent() as Seasons).data
	if data == null or _wave.x < 0:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([_wave, key])
	var wilds := Wilds.of(get_tree())
	for i in data.forage.size():
		var want := float(data.forage_counts[i] if i < data.forage_counts.size() else 30) * WildsGen.CHUNK * WildsGen.CHUNK / WildsGen.CORE.get_area()
		var n := int(want) + (1 if rng.randf() < fposmod(want, 1.0) else 0)
		var item := data.forage[i]
		for k in n:
			var cell := key * WildsGen.CHUNK + Vector2i(rng.randi_range(1, WildsGen.CHUNK - 1), rng.randi_range(1, WildsGen.CHUNK - 1))
			var at := Vector2(cell) * 16.0 + Vector2(8, 11)
			if not Wilds.is_wild(at) or not wilds.is_open(at) or Fort.enclosed(get_tree(), at) or _picked.any(func(p: Vector2) -> bool: return p.distance_to(at) < 1.0):
				continue
			var thing := _make(item, load(ART % PICTURE.get(item.id, item.id)) as Texture2D, at)
			chunk.add_child(thing)
			_things.append(thing)


func new_day() -> void:
	refresh()


func _now() -> Vector2i:
	var clock := get_node(^"/root/GameClock")
	var into := int(clock.get(&"day_in_season")) - 1
	return Vector2i(int(clock.get(&"day")) - into, into / days)


func _process(delta: float) -> void:
	_watch -= delta
	if _watch <= 0.0:
		_watch = 0.35
		_open_and_shut()
	if get_tree().get_first_node_in_group(&"fishing_waters") and _wave != _now():
		refresh()


## Plants with a picture "<name>_shut" bloom only in the dark: near a light they close, and can't be picked.
func _open_and_shut() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Node2D
	if player == null:
		return
	for t in _things:
		if not is_instance_valid(t) or not t.has_meta(&"shut") or (t as Node2D).global_position.distance_to(player.global_position) > 420.0:
			continue
		var h := t as Harvestable
		var shut := NightVision.lit(get_tree(), h.global_position)
		h.tool = &"none" if shut else &"hand"
		(h.get_node(^"Sprite") as Sprite2D).texture = h.get_meta(&"shut" if shut else &"open")


func count() -> int:
	var n := 0
	for t in _things:
		if is_instance_valid(t) and not t.is_queued_for_deletion():
			n += 1
	return n


## Where they stand now (tests).
func places(item: StringName = &"") -> Array[Vector2]:
	var out: Array[Vector2] = []
	for t in _things:
		if is_instance_valid(t) and not t.is_queued_for_deletion() and (item == &"" or (t as Harvestable).drop_items[0] == item):
			out.append((t as Node2D).global_position)
	return out


## Lays out this season's plants if the time has come.
func refresh() -> void:
	var data := (get_parent() as Seasons).data
	if _wave == _now() or data == null:
		return
	var player := get_tree().get_first_node_in_group(&"player") as Player
	var ground := get_tree().get_first_node_in_group(&"world_ground") as TileMapLayer
	var harvesting := get_tree().get_first_node_in_group(&"harvesting") as Harvesting
	if player == null or ground == null or harvesting == null:
		return
	_wave = _now()
	_picked.clear()
	for t in _things:
		if is_instance_valid(t):
			t.queue_free()
	_things.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(_wave)
	var wilds := Wilds.of(get_tree())
	var land := (WildsGen.CORE if wilds else ground.get_used_rect()).grow(-3)
	var water := get_tree().get_first_node_in_group(&"world_water") as TileMapLayer
	var chunks := {}
	for n in player.get_parent().get_children():
		if n.is_in_group(&"map_chunk") and not n.has_meta(&"wild"):
			chunks[n] = n.get_meta(&"chunk_rect")
	for i in data.forage.size():
		var item := data.forage[i]
		var art := load(ART % PICTURE.get(item.id, item.id)) as Texture2D
		var want := data.forage_counts[i] if i < data.forage_counts.size() else 30
		var tries := 0
		while want > 0 and tries < 4000:
			tries += 1
			# a few of a kind together
			var middle := Vector2i(rng.randi_range(land.position.x, land.end.x - 1), rng.randi_range(land.position.y, land.end.y - 1))
			for k in rng.randi_range(1, 3):
				var cell := middle + Vector2i(rng.randi_range(-2, 2), rng.randi_range(-2, 2))
				var at := (Vector2(cell) * 16.0 + Vector2(8, 11) + Vector2(rng.randi_range(-2, 2), rng.randi_range(-2, 2)))
				if want <= 0 or not land.has_point(cell) or at.distance_to(player.respawn_point) < CLEAR_OF_CAMP \
						or Fort.enclosed(get_tree(), at) or (water and water.get_cell_source_id(cell) >= 0) or not _free(at):
					continue
				var holder: Node = player.get_parent()
				for c: Node in chunks:
					if (chunks[c] as Rect2).has_point(at):
						holder = c
						break
				var thing := _make(item, art, at)
				holder.add_child(thing)
				_things.append(thing)
				want -= 1
	if wilds:
		for key: Vector2i in wilds.chunks():
			_on_chunk_loaded(key, wilds.chunks()[key])


func _free(at: Vector2) -> bool:
	var query := PhysicsPointQueryParameters2D.new()
	query.position = at
	query.collision_mask = WaterRules.SOLID
	return get_viewport().get_world_2d().direct_space_state.intersect_point(query, 1).is_empty()


func _make(item: ItemData, art: Texture2D, at: Vector2) -> Harvestable:
	var h := Harvestable.new()
	h.tool = &"hand"
	h.fx = &"leaf"
	h.height = 12.0
	h.drop_items = [item.id]
	h.drop_min = PackedInt32Array([1])
	h.drop_max = PackedInt32Array([2])
	h.set_meta(&"forage", true)
	h.position = at
	var s := Sprite2D.new()
	s.name = "Sprite"
	s.texture = art
	s.centered = false
	s.offset = Vector2(-floorf(art.get_width() / 2.0), 2.0 - art.get_height())
	h.add_child(s)
	var area := Area2D.new()
	area.name = "HitArea"
	area.collision_layer = 1 << 6 # interactables
	area.collision_mask = 0
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(12, 9)
	shape.shape = box
	shape.position = Vector2(0, -4)
	area.add_child(shape)
	h.add_child(area)
	var closed := ART % ("%s_shut" % item.id)
	if ResourceLoader.exists(closed):
		h.set_meta(&"open", art)
		h.set_meta(&"shut", load(closed))
	h.harvested.connect(func(_drops: Dictionary) -> void: _picked.append(at))
	return h


# ---------------------------------------------------------------- saving (SaveGame)

func save_state() -> Dictionary:
	return {"wave": _wave, "picked": PackedVector2Array(_picked)}


func load_state(state: Dictionary) -> void:
	refresh()
	if state.get("wave", Vector2i.ZERO) != _wave:
		return
	for at: Vector2 in state.get("picked", PackedVector2Array()):
		if Wilds.is_wild(at):
			_picked.append(at)
		for t in _things:
			if is_instance_valid(t) and (t as Node2D).position.distance_to(at) < 1.0:
				if not at in _picked:
					_picked.append(at)
				t.queue_free()
