class_name FuelFire
extends Node2D
## A fire that burns fuel: the bonfire (Campfire) and every hearth, torch, candle and lantern (Lamp).
## It has `fuel_slots` slots for any item with `burn_seconds` > 0 (charcoal 1200 game s, logs 600). The first
## burns, the next one catches from it, and with none left the fire goes out until someone feeds it. Small
## flames make a piece last: it burns `thrift` times as long. On game time (T speeds it up). FirePanel is
## where fuel goes in and out; the woodcutter (Woodcutter) feeds every fire in town by himself.
##
## In co-op each PC burns its own; the host says when a piece is spent. A subclass overrides _show_lit,
## _added and _taken (how the others hear of it).

signal fuel_changed
signal went_out
signal relit

const CHARCOAL := "res://data/items/charcoal.tres"
const LOGS := "res://data/items/logs.tres"

@export_group("Fuel")
@export var fuel_slots: int = 6
@export var thrift: float = 1.0 ## how many times longer than in the bonfire a piece lasts

## The fuel in the fire, burning first.
var fuel: Array[ItemData] = []
## Seconds left on the burning piece (of its burn_seconds).
var burn_left: float = 0.0


func is_lit() -> bool:
	return not fuel.is_empty()


static func is_fuel(item: ItemData) -> bool:
	return item != null and item.burn_seconds > 0.0


## Empty fuel slots.
func room() -> int:
	return maxi(fuel_slots - fuel.size(), 0)


## Game seconds until it goes out, as it stands.
func time_left() -> float:
	var t := burn_left
	for i in range(1, fuel.size()):
		t += fuel[i].burn_seconds
	return t * thrift


## How much of the burning piece is left (0..1).
func burning_fraction() -> float:
	if fuel.is_empty():
		return 0.0
	return clampf(burn_left / maxf(fuel[0].burn_seconds, 0.01), 0.0, 1.0)


## Pieces of fuel left, the burning one counted by what's left of it (0..fuel_slots).
func pieces() -> float:
	return maxf(fuel.size() - 1, 0.0) + burning_fraction()


## How strongly it burns, 0 (out) .. 1 (full of fuel).
func strength() -> float:
	return clampf(pieces() / maxf(fuel_slots, 1), 0.0, 1.0)


## Puts up to `count` of a fuel item on the fire (relighting it if it was out). Returns how many went on.
func add_fuel(item: ItemData, count: int = 1) -> int:
	if not is_fuel(item):
		return 0
	var n := mini(count, room())
	if n <= 0:
		return 0
	var was_lit := is_lit()
	for i in n:
		fuel.append(item)
	if not was_lit:
		burn_left = fuel[0].burn_seconds
		_show_lit(true)
		relit.emit()
	fuel_changed.emit()
	if is_inside_tree() and is_node_ready():
		_added(item, n)
	return n


## Takes back a piece not yet burning (slot 1..); null for the burning one or an empty slot.
func take_fuel(slot: int) -> ItemData:
	if slot <= 0 or slot >= fuel.size():
		return null
	var item: ItemData = fuel[slot]
	fuel.remove_at(slot)
	fuel_changed.emit()
	_taken(slot)
	return item


## Burns `seconds` of game time.
func burn(seconds: float) -> void:
	if fuel.is_empty():
		return
	burn_left -= seconds / maxf(thrift, 0.01)
	if Coop.guest():
		burn_left = maxf(burn_left, 0.1) # the host says when a piece is spent
		return
	var changed := false
	while burn_left <= 0.0 and not fuel.is_empty():
		fuel.pop_front()
		changed = true
		if not fuel.is_empty():
			burn_left += fuel[0].burn_seconds
	if fuel.is_empty():
		burn_left = 0.0
		_show_lit(false)
		went_out.emit()
	if changed:
		fuel_changed.emit()
		_spent()


## Seconds of game time that pass in `delta` (T: fast forward).
func game_time(delta: float) -> float:
	var clock := get_node_or_null(^"/root/GameClock")
	if clock == null:
		return delta
	var speed := float(clock.get(&"time_scale"))
	if InputMap.has_action(&"time_fast") and Input.is_action_pressed(&"time_fast"):
		speed *= float(clock.get(&"fast_forward"))
	return delta * speed


# ---------------------------------------------------------------- for the subclasses

func _show_lit(_on: bool) -> void:
	pass


## Someone here put fuel in / took a piece back / a piece burned away (host).
func _added(_item: ItemData, _count: int) -> void:
	pass


func _taken(_slot: int) -> void:
	pass


func _spent() -> void:
	pass


# ---------------------------------------------------------------- saving (SaveGame, Home, Fort)


func save_state() -> Dictionary:
	return {"fuel": fuel.map(func(item: ItemData) -> String: return item.resource_path), "burn_left": burn_left}


func load_state(state: Dictionary) -> void:
	fuel.clear()
	for path: String in state.get("fuel", []):
		var item := SaveGame.resource(path) as ItemData
		if item:
			fuel.append(item)
	burn_left = float(state.get("burn_left", 0.0)) if is_lit() else 0.0
	_show_lit(is_lit())
	fuel_changed.emit()
