class_name Bestiary
extends Node
## What he knows of the forest's monsters (the Book of Monsters in the menu). Group: bestiary; made by
## Main. A monster is entered when he meets one: it comes within `meet_radius` px, or he hurts it. Its page
## then shows its lore, strength and what hurts it; what it drops is written down after the first kill.

signal met(data: MonsterData)

const FOLDER := "res://data/monsters/"

@export var meet_radius: float = 130.0

## Every kind there is, by `book_order`.
var kinds: Array[MonsterData] = []
var item_book := ItemBook.new() ## what he knows of things; saved in here too
var _seen: Dictionary = {} # monster id -> day he first met it
var _slain: Dictionary = {} # monster id -> how many he has killed
var _watched: Dictionary = {} # instance ids whose death is counted
var _next_look: float = 0.0


func _ready() -> void:
	add_to_group(&"bestiary")
	add_child(item_book)
	for file in ResourceLoader.list_directory(FOLDER):
		var data := load(FOLDER + file) as MonsterData if file.ends_with(".tres") else null
		if data:
			kinds.append(data)
	kinds.sort_custom(func(a: MonsterData, b: MonsterData) -> bool: return a.book_order < b.book_order)


## The pages of the book: what lives in the forest now, and after it what he met in former days.
func pages() -> Array[MonsterData]:
	var out := kinds.filter(func(d: MonsterData) -> bool: return not d.gone and (d.body == "" or not d.moves.is_empty()))
	out.append_array(kinds.filter(func(d: MonsterData) -> bool: return d.gone and _seen.has(d.id)))
	return out


func is_known(id: StringName) -> bool:
	return _seen.has(id)


func slain(id: StringName) -> int:
	return int(_slain.get(id, 0))


func first_met(id: StringName) -> int:
	return int(_seen.get(id, 0))


func known_count() -> int:
	return _seen.size()


func meet(data: MonsterData) -> void:
	if data == null or _seen.has(data.id):
		return
	var clock := get_node_or_null(^"/root/GameClock")
	_seen[data.id] = int(clock.get(&"day")) if clock else 1
	met.emit(data)


func _process(delta: float) -> void:
	_next_look -= delta
	if _next_look > 0.0:
		return
	_next_look = 0.25
	var player := get_tree().get_first_node_in_group(&"player") as Node2D
	if player == null:
		return
	for node in get_tree().get_nodes_in_group(&"monster"):
		var m := node as Monster
		if m == null or m.data == null or m.global_position.distance_to(player.global_position) > meet_radius:
			continue
		meet(m.kin)
		if not _watched.has(m.get_instance_id()):
			_watched[m.get_instance_id()] = true
			m.died.connect(_on_died)


func _on_died(monster: Monster) -> void:
	_watched.erase(monster.get_instance_id())
	if monster.has_meta(&"feud"):
		return # (another monster killed it)
	meet(monster.kin)
	_slain[monster.data.id] = slain(monster.data.id) + 1


func save_state() -> Dictionary:
	return {"seen": _seen.duplicate(), "slain": _slain.duplicate(), "items": item_book.save_state()}


func load_state(state: Dictionary) -> void:
	_seen = (state.get("seen", {}) as Dictionary).duplicate()
	_slain = (state.get("slain", {}) as Dictionary).duplicate()
	item_book.load_state(state.get("items", []))
