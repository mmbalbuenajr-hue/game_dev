class_name Campfire
extends Node2D
## The camp bonfire and its fuel. Groups: campfire, rest_point, item_use_handler, clickable.
##
## It has `fuel_slots` (6) fuel slots, filled with any item whose `burn_seconds` > 0: charcoal (480
## game s, a whole day) or logs (240 s: they go twice as fast). The first slot burns; when it is
## spent the next one catches. On game time (T speeds it up). It starts with `start_charcoal` charcoal.
## The fire itself shows its fuel: `strength()` (0..1, pieces left out of six) picks one of four flame
## sizes (`FLAMES`: small flames on the last piece, full ones with five or six) and scales the light's
## brightness and reach and the sparks. Exact fuel is only shown in its panel (FirePanel in the HUD),
## opened by clicking the fire or F beside it. With nothing left it goes out: the flames, light and
## sparks go, a cold burnt-out fire (bonfire_out.png) is left with a thin wisp of smoke, and it is no
## longer a rest point (no potion refills there) until new fuel relights it. Signals fuel_changed,
## went_out, relit.
##
## Charcoal comes from the charcoal kiln at the camp (CharcoalKiln), logs from felled trees.

signal fuel_changed
signal went_out
signal relit

const OUT_TEXTURE := "res://assets/art/environment/camp/bonfire_out.png"
const CHARCOAL := "res://data/items/charcoal.tres"
const LOGS := "res://data/items/logs.tres"
## Flame animations on the Fire sprite, weakest first: [animation, up to how many pieces, sparks].
const FLAMES: Array[Array] = [[&"low_1", 1.0, 2], [&"low_2", 2.5, 4], [&"low_3", 4.0, 7], [&"default", 99.0, 10]]

@export var day_energy: float = 0.35
@export var night_energy: float = 2.1 ## brighter than the torch (HeldLight) even on its last piece
## Standing this close (pixels) to the lit fire refills the player's potions.
@export var rest_radius: float = 40.0
@export_group("Fuel")
@export var fuel_slots: int = 6
@export var start_charcoal: int = 3
@export var reach: float = 34.0 ## px he can use it from (F)
@export var click_reach: float = 72.0 ## px he can open it from by clicking it

## The fuel in the fire, burning first.
var fuel: Array[ItemData] = []
## Game seconds left on the burning piece.
var burn_left: float = 0.0

var _t: float = 0.0
var _base_scale: float = 1.0
var _player: Node2D
var _near := false
var _hint: Node2D
var _out: Sprite2D
var _stage := -1
var _glow := 1.0 ## square root of strength(), eased, for the light

@onready var light: PointLight2D = $Light


func _ready() -> void:
	add_to_group(&"campfire")
	add_to_group(&"rest_point")
	add_to_group(&"item_use_handler")
	add_to_group(&"clickable")
	add_to_group(&"night_light")
	_base_scale = light.texture_scale
	_out = Sprite2D.new()
	_out.name = "Out"
	_out.texture = load(OUT_TEXTURE) as Texture2D
	_out.centered = false
	_out.offset = Vector2(-16, -27) # base point (16, 27), like the burning strip
	add_child(_out)
	_hint = WorldHint.attach(self, _draw_hint) # its own layer: not darkened at night
	var coal := load(CHARCOAL) as ItemData
	if coal:
		add_fuel(coal, start_charcoal)
	_show_lit(is_lit())


## What it clears of the night (NightVision): more with more fuel.
func night_light() -> Vector2:
	return Vector2(190.0 + 110.0 * strength(), 1.0) if is_lit() else Vector2.ZERO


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
	return t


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


## Flame size: -1 out, 0 the smallest .. 3 full.
func flame_stage() -> int:
	if not is_lit():
		return -1
	for i in FLAMES.size():
		if pieces() <= float(FLAMES[i][1]):
			return i
	return FLAMES.size() - 1


func _update_flames() -> void:
	var stage := flame_stage()
	if stage == _stage:
		return
	_stage = stage
	if stage < 0:
		return
	var flames := $Fire as AnimatedSprite2D
	var frame := flames.frame
	flames.play(FLAMES[stage][0])
	flames.frame = frame
	(get_node(^"Sparks") as CPUParticles2D).amount = int(FLAMES[stage][2])


## Puts up to `count` of a fuel item on the fire (relighting it if it was out). Returns how many went on.
func add_fuel(item: ItemData, count: int = 1) -> int:
	if not is_fuel(item):
		return 0
	var n := mini(count, room())
	if n <= 0:
		return 0
	if is_inside_tree() and is_node_ready():
		Coop.ask(&"fuel_add", [item.resource_path, n])
	var was_lit := is_lit()
	for i in n:
		fuel.append(item)
	if not was_lit:
		burn_left = fuel[0].burn_seconds
		_show_lit(true)
		relit.emit()
	fuel_changed.emit()
	return n


## Takes back a piece not yet burning (slot 1..); null for the burning one or an empty slot.
func take_fuel(slot: int) -> ItemData:
	if slot <= 0 or slot >= fuel.size():
		return null
	var item: ItemData = fuel[slot]
	Coop.ask(&"fuel_take", [slot])
	fuel.remove_at(slot)
	fuel_changed.emit()
	return item


## Burns `seconds` of game time.
func burn(seconds: float) -> void:
	if fuel.is_empty():
		return
	burn_left -= seconds
	if Coop.guest():
		burn_left = maxf(burn_left, 0.1) # the host says when a piece is spent
		return
	var changed := false
	while burn_left <= 0.0 and not fuel.is_empty():
		fuel.pop_front()
		changed = true
		if not fuel.is_empty():
			burn_left += fuel[0].burn_seconds
	if changed:
		fuel_changed.emit()
	if fuel.is_empty():
		burn_left = 0.0
		_show_lit(false)
		went_out.emit()


func _show_lit(on: bool) -> void:
	$Fire.visible = on
	light.visible = on
	(get_node(^"Sparks") as CPUParticles2D).emitting = on
	var smoke := get_node(^"Smoke") as CPUParticles2D
	smoke.modulate.a = 1.0 if on else 0.45 # a thin wisp from the cold ashes
	_out.visible = not on


## F beside it: opens its panel (or closes it again).
func interact(_at: Vector2) -> bool:
	var p := _find_player()
	if p == null or p.global_position.distance_to(global_position) > reach:
		return false
	return open_panel(true)


## A left click on the fire (the player asks group clickable before swinging): opens its panel.
func click_at(world: Vector2) -> bool:
	if not Rect2(global_position + Vector2(-17, -30), Vector2(34, 34)).has_point(world):
		return false
	var p := _find_player()
	if p == null or p.global_position.distance_to(global_position) > click_reach:
		return false
	return open_panel()


func open_panel(toggle: bool = false) -> bool:
	var panel := get_tree().get_first_node_in_group(&"fire_panel") as StationPanel
	if panel == null:
		return false
	if toggle and panel.is_open_for(self):
		panel.close()
	else:
		panel.open_at(self)
	return true


func handle_item_use(_slot: int, _at: Vector2) -> StringName:
	return &""


func _find_player() -> Node2D:
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(&"player") as Node2D
	return _player


func _process(delta: float) -> void:
	var speed := 1.0
	var clock := get_node_or_null(^"/root/GameClock")
	if clock:
		speed = float(clock.get(&"time_scale"))
		if InputMap.has_action(&"time_fast") and Input.is_action_pressed(&"time_fast"):
			speed *= float(clock.get(&"fast_forward"))
	burn(delta * speed)
	if is_lit():
		_t += delta
		var flicker := 1.0 + 0.08 * sin(_t * 9.3) + 0.05 * sin(_t * 23.1 + 1.7) + 0.04 * sin(_t * 4.1)
		var dark: float = clock.call(&"darkness") if clock else 0.0
		_glow = lerpf(_glow, sqrt(strength()), 1.0 - exp(-3.0 * delta))
		light.energy = lerpf(day_energy, night_energy, dark) * flicker * lerpf(0.6, 1.0, _glow)
		light.texture_scale = _base_scale * (1.0 + 0.03 * sin(_t * 6.7)) * lerpf(0.65, 1.0, _glow)
	_update_flames()
	var p := _find_player()
	var near := p != null and p.global_position.distance_to(global_position) <= reach \
		and not StationPanel.open_on(self)
	if near != _near:
		_near = near
		_hint.queue_redraw()


## Only the F key while he's in reach.
func _draw_hint() -> void:
	if _near:
		WorldHint.draw_key(_hint, Vector2(0, -34))


# ---------------------------------------------------------------- saving (SaveGame)


func save_state() -> Dictionary:
	return {"fuel": fuel.map(func(item: ItemData) -> String: return item.resource_path), "burn_left": burn_left}


func load_state(state: Dictionary) -> void:
	fuel.clear()
	for path: String in state.get("fuel", []):
		var item := SaveGame.resource(path) as ItemData
		if item:
			fuel.append(item)
	burn_left = float(state.get("burn_left", 0.0)) if is_lit() else 0.0
	_stage = -2 # redraw the flames whatever they were
	_show_lit(is_lit())
	_update_flames()
	fuel_changed.emit()
