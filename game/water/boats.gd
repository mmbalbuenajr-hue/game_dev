class_name Boats
extends Node2D
## All the rowboats (docs/rivers.md; group boats; made by Main): the one moored on the lake, and those he makes at the
## workbench. A boat in hand (item `rowboat`) shows where it would float; a click on the water puts it there. An axe
## takes an empty one apart into the item again. They stay where they are left, are saved, and told to the others.

const ITEM := "res://data/items/rowboat.tres"
const REACH := 74.0

var _ghost: Node2D
var _plan: Dictionary = {}
var _art: Texture2D = preload("res://assets/art/fishing/boat.png")


func _ready() -> void:
	name = "Boats"
	for g: StringName in [&"boats", &"clickable"]:
		add_to_group(g)
	var him := _him()
	him.tool_used.connect(_on_tool)
	_ghost = WorldHint.attach(him.get_parent() as Node2D, _draw_ghost)


func _him() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


## The boat with this number (0: the lake's own), null if it is gone.
static func find(tree: SceneTree, id: int) -> Boat:
	for b: Boat in tree.get_nodes_in_group(&"boat"):
		if b.id == id and not b.is_queued_for_deletion():
			return b
	return null


func launch(at: Vector2, heading: int, id: int = 0) -> Boat:
	var b := Boat.new()
	b.id = id if id != 0 else randi_range(1, 1 << 30)
	b.name = "Boat%d" % b.id
	b.heading = heading
	b.position = at
	_him().get_parent().add_child(b)
	return b


func take_out(b: Boat) -> void:
	b.remove_from_group(&"boat")
	b.queue_free()


# ---------------------------------------------------------------- putting one down

func _holds() -> bool:
	var him := _him()
	if him == null or him.talking or him.is_knocked_out() or him.in_boat() or him.is_riding() or him.combat_stance or him.on_boards:
		return false
	var item := him.inventory.selected_item()
	return item != null and item.id == &"rowboat"


## Where it would lie: with the current if it fits so, else any way that does.
func plan_at(at: Vector2) -> Dictionary:
	var waters := get_tree().get_first_node_in_group(&"fishing_waters") as FishingWaters
	var spot := at.round()
	if waters == null or not waters.can_float(spot):
		return {"at": spot, "heading": 0, "why": "NEEDS WATER"}
	if at.distance_to(_him().global_position) > REACH:
		return {"at": spot, "heading": 0, "why": "TOO FAR"}
	if Seasons.of(get_tree()) and Seasons.of(get_tree()).frozen_at(spot) and Seasons.of(get_tree()).ice >= 0.5:
		return {"at": spot, "heading": 0, "why": "FROZEN OVER"}
	var rivers := Rivers.of(get_tree())
	var flow := rivers.flow_at(spot) if rivers else Vector2.ZERO
	var first := Boat.heading_for(flow) if flow != Vector2.ZERO else 0
	for turn: int in [0, 1, 7, 2, 6, 3, 5, 4]:
		var dir := posmod(first + turn, 8)
		if Boat.floats(waters, spot, dir) and not get_tree().get_nodes_in_group(&"boat").any(func(b: Boat) -> bool: return b.global_position.distance_to(spot) < 34.0):
			return {"at": spot, "heading": dir, "why": ""}
	return {"at": spot, "heading": first, "why": "NO ROOM"}


func click_at(world: Vector2) -> bool:
	if not _holds():
		return false
	var plan := plan_at(world)
	if plan["why"] != "":
		_him().play_sound(&"tool_clink")
		return true
	if _him().inventory.take(load(ITEM) as ItemData, 1) < 1:
		return false
	var b := launch(plan["at"], plan["heading"])
	Coop.tell(&"boat_new", [b.id, b.position, b.heading])
	Wading.spray(b.get_parent(), b.position, 1.0)
	_him().play_sound(&"water_plop")
	return true


func _on_tool(item: ItemData, at: Vector2) -> void:
	if item.tool != &"axe":
		return
	for b: Boat in get_tree().get_nodes_in_group(&"boat"):
		if b.id == 0 or b.is_boarded() or b.global_position.distance_to(at) > 24.0:
			continue
		b.hits -= 1
		_him().play_sound(&"axe_chop")
		if b.hits <= 0:
			Coop.tell(&"boat_gone", [b.id])
			take_out(b)
			_him().inventory.add(load(ITEM) as ItemData, 1)
		return


func _process(_delta: float) -> void:
	var was := _plan
	_plan = plan_at(get_global_mouse_position()) if _holds() else {}
	if not _plan.is_empty() or not was.is_empty():
		_ghost.queue_redraw()


func _draw_ghost() -> void:
	if _plan.is_empty():
		return
	var cell := Vector2(Boat.CELL)
	_ghost.draw_texture_rect_region(_art, Rect2((_plan["at"] as Vector2) - (_him().get_parent() as Node2D).global_position - cell / 2.0, cell), Rect2(Vector2(0, int(_plan["heading"]) * cell.y), cell),
		Home.GOOD if _plan["why"] == "" else Home.BAD)


# ---------------------------------------------------------------- co-op and saving

func remote(event: StringName, args: Array) -> void:
	match event:
		&"boat_new":
			if find(get_tree(), args[0]) == null:
				launch(args[1], args[2], args[0])
		&"boat_gone":
			if find(get_tree(), args[0]):
				take_out(find(get_tree(), args[0]))


func save_state() -> Dictionary:
	return {"boats": get_tree().get_nodes_in_group(&"boat").map(func(b: Boat) -> Array: return [b.id, b.position, b.heading])}


func load_state(state: Dictionary) -> void:
	for b: Boat in get_tree().get_nodes_in_group(&"boat"):
		if b.id != 0:
			take_out(b)
	var waters := get_tree().get_first_node_in_group(&"fishing_waters") as FishingWaters
	for row: Array in state.get("boats", []):
		if int(row[0]) != 0 and waters and WildsGen.CORE.has_point(Vector2i(((row[1] as Vector2) / 16.0).floor())) and not waters.can_float(row[1]):
			_him().inventory.add(load(ITEM) as ItemData, 1) # (the river ran here in an older game: back into his bag)
		elif int(row[0]) != 0:
			launch(row[1], row[2], row[0])
		elif find(get_tree(), 0):
			find(get_tree(), 0).follow(row[1], row[2], 0)
