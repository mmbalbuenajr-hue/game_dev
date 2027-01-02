class_name SaveGame
extends CanvasLayer
## Saved games: SLOTS slots, user://save_1.dat ... (binary Variants, no objects). Made by Main (main.gd),
## group save_game; the Save Data page of the menu uses it.
##
## What is saved: him (place, health, stamina, shield, potions, bag, equipment), the clock, the weather and
## how wet the ground is, the farm, the bonfire's fuel, the kiln, everything broken or picked up, cut tall
## grass, the explored map and the book of monsters. Each of these has save_state() -> Dictionary and
## load_state(Dictionary); PARTS says where they are found. Not saved: monsters and critters (they are
## scattered afresh), things lying on the ground, footprints.
##
## Loading restarts the scene (so everything broken since stands again) behind a black screen, then hands
## each part its state.

signal saved(slot: int)
signal loaded

const SLOTS := 3
const VERSION := 2 ## (2: the land is 20 times as wide and the town was built anew)
## Key in the file -> group of the node, in the order they are given their state.
const PARTS := {"harvesting": &"harvesting", "farm": &"farm_land", "fire": &"campfire", "kiln": &"charcoal_kiln",
	"weather": &"weather", "puddles": &"puddles", "grass": &"tall_grass", "map": &"minimap", "bestiary": &"bestiary",
	"treasure": &"treasure", "graves": &"gravestones", "fort": &"fort", "home": &"home", "boats": &"boats", "herds": &"livestock", "forage": &"forage", "shrines": &"shrines", "camps": &"goblin_camps", "town": &"settlement", "player": &"player", "mount": &"stable", "griffin": &"mount_griffin", "coop": &"coop"}
const SETTLE_FRAMES := 6 ## physics frames the new world gets to build itself (tall grass, minimap, plots)

## State waiting for the scene that is starting up.
static var pending: Dictionary = {}
static var play_seconds: float = 0.0
static var file_name: String = "user://save_%d.dat" ## tests write elsewhere

var _cover: ColorRect


func _ready() -> void:
	add_to_group(&"save_game")
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_cover = ColorRect.new()
	_cover.color = Color("07090b")
	_cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cover.visible = not pending.is_empty()
	add_child(_cover)
	if not pending.is_empty():
		_start_loaded.call_deferred()


func _process(delta: float) -> void:
	if not get_tree().paused:
		play_seconds += delta


# ---------------------------------------------------------------- files

static func path(slot: int) -> String:
	return file_name % slot


## A slot's whole contents, or {} if it is empty or can't be read.
static func read(slot: int) -> Dictionary:
	if not FileAccess.file_exists(path(slot)):
		return {}
	var file := FileAccess.open(path(slot), FileAccess.READ)
	if file == null or file.get_length() < 8:
		return {}
	var data: Variant = file.get_var(false)
	if not data is Dictionary or int((data as Dictionary).get("version", 0)) != VERSION:
		return {}
	return data


## What the menu shows of a slot: {} if empty, else day, season, phase, place, play_seconds, saved_at, gear.
static func summary(slot: int) -> Dictionary:
	return read(slot).get("summary", {})


## Why he can't save right now ("" if he can).
func blocked() -> String:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null or player.is_knocked_out():
		return "NOT WHILE KNOCKED OUT"
	if Coop.guest():
		return "ONLY THE HOST SAVES THIS WORLD"
	if player.in_boat():
		return "GO ASHORE FIRST"
	if player.mount and player.mount.is_airborne():
		return "COME DOWN FIRST"
	return ""


## Saves the game into a slot. True if it was written.
func save(slot: int) -> bool:
	if blocked() != "":
		return false
	var data := capture()
	# written beside the old save first, so a failed write doesn't lose it
	var temp := path(slot) + ".new"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		return false
	file.store_var(data, false)
	var fine := file.get_error() == OK
	file.close()
	if not fine or DirAccess.rename_absolute(temp, path(slot)) != OK:
		return false
	saved.emit(slot)
	return true


## Restarts the world from a slot. False if there is nothing in it.
func load_slot(slot: int) -> bool:
	var data := read(slot)
	if data.is_empty() or Coop.active():
		return false
	start(data)
	return true


## Restarts the world as `data` has it (a save, or the host's world in co-op).
func start(data: Dictionary) -> void:
	pending = data
	_cover.visible = true
	_cover.modulate.a = 1.0
	get_tree().paused = false
	get_tree().reload_current_scene.call_deferred()


# ---------------------------------------------------------------- the world's state

func capture() -> Dictionary:
	var data := {"version": VERSION, "clock": _clock().call(&"save_state")}
	for key: String in PARTS:
		var node := get_tree().get_first_node_in_group(PARTS[key])
		if node:
			data[key] = node.call(&"save_state")
	data["summary"] = _summary()
	return data


func apply(data: Dictionary) -> void:
	_clock().call(&"load_state", data.get("clock", {}))
	for key: String in PARTS:
		var node := get_tree().get_first_node_in_group(PARTS[key])
		if node and data.has(key):
			node.call(&"load_state", data[key])
	(get_tree().get_first_node_in_group(&"farm_land") as FarmLand).settle_town() # a save from before the town was laid out anew
	play_seconds = float((data.get("summary", {}) as Dictionary).get("play_seconds", 0.0))


func _clock() -> Node:
	return get_node(^"/root/GameClock")


func _summary() -> Dictionary:
	var clock := _clock()
	var player := get_tree().get_first_node_in_group(&"player") as Player
	var map := get_tree().get_first_node_in_group(&"minimap") as Minimap
	var gear: Array[String] = []
	for slot in Equipment.SLOTS:
		var item := player.equipment.get_item(slot)
		if item:
			gear.append(item.resource_path)
	return {"day": clock.get(&"day"), "season": clock.get(&"season"), "phase": clock.call(&"phase"),
		"place": map.place_name() if map else "", "play_seconds": play_seconds,
		"saved_at": Time.get_datetime_string_from_system(false, true), "gear": gear,
		"health": player.health / player.max_health}


func _start_loaded() -> void:
	for i in SETTLE_FRAMES:
		await get_tree().physics_frame
	var data := pending
	pending = {}
	apply(data)
	await get_tree().physics_frame
	if Wilds.of(get_tree()):
		Wilds.of(get_tree()).settle()
	await get_tree().physics_frame
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player and player.is_stuck():
		player.step_free(player.global_position)
	loaded.emit()
	if Coop.me:
		Coop.me.world_ready()
	var t := create_tween()
	t.tween_property(_cover, ^"modulate:a", 0.0, 0.5)
	t.tween_callback(_cover.hide)


## A resource a save names by path (null if it is gone; only game data can be named).
static func resource(res_path: String) -> Resource:
	if res_path.contains("@"): # (an attack's form for an element has no file: WeaponForms)
		return WeaponForms.named(res_path)
	if not res_path.begins_with("res://data/") or not ResourceLoader.exists(res_path):
		return null
	return load(res_path)
