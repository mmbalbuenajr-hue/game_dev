class_name Campfire
extends FuelFire
## The camp bonfire and its fuel. Groups: campfire, rest_point, item_use_handler, clickable.
##
## It has `fuel_slots` (6) fuel slots, filled with any item whose `burn_seconds` > 0: charcoal (1200
## game s, a whole day) or logs (600 s: they go twice as fast). The first slot burns; when it is
## spent the next one catches. On game time (T speeds it up). It starts with `start_charcoal` charcoal.
## The fire itself shows its fuel: `strength()` (0..1, pieces left out of six) picks one of four flame
## sizes (`FLAMES`: small flames on the last piece, full ones with five or six) and scales the light's
## brightness and reach and the sparks. Exact fuel is only shown in its panel (FirePanel in the HUD),
## opened by clicking the fire or F beside it. With nothing left it goes out: the flames, light and
## sparks go, a cold burnt-out fire (bonfire_out.png) is left with a thin wisp of smoke, and it is no
## longer a rest point (no potion refills there) until new fuel relights it. Signals fuel_changed,
## went_out, relit.
##
## A cooking pot (item cooking_pot) can be hung over it: click the fire with it in hand, drag it onto the fire's
## panel, or click its slot there. Then F or a click opens the pot (KitchenPanel, basic dishes; its flame mark
## leads to the fuel), and a right click on the pot in the fuel panel takes it down again.
##
## Charcoal comes from the charcoal kiln at the camp (CharcoalKiln), logs from felled trees.

const POT := "res://data/items/cooking_pot.tres"
const POT_ART := "res://assets/art/environment/camp/cooking_pot.png"
const OUT_TEXTURE := "res://assets/art/environment/camp/bonfire_out.png"
## Flame animations on the Fire sprite, weakest first: [animation, up to how many pieces, sparks].
const FLAMES: Array[Array] = [[&"low_1", 1.0, 2], [&"low_2", 2.5, 4], [&"low_3", 4.0, 7], [&"default", 99.0, 10]]

@export var day_energy: float = 0.35
@export var night_energy: float = 2.1 ## brighter than the torch (HeldLight) even on its last piece
## Standing this close (pixels) to the lit fire refills the player's potions.
@export var rest_radius: float = 40.0
@export_group("Fuel")
@export var start_charcoal: int = 3
@export var reach: float = 34.0 ## px he can use it from (F)
@export var click_reach: float = 72.0 ## px he can open it from by clicking it

var pot: bool = false ## the cooking pot hangs over it
var cooker: Cooker

var _t: float = 0.0
var _stand: Sprite2D
var _base_scale: float = 1.0
var _player: Node2D
var _near := false
var _hint: Node2D
var _out: Sprite2D
var _stage := -1
var _glow := 1.0 ## square root of strength(), eased, for the light

@onready var light: PointLight2D = $Light


func _ready() -> void:
	(get_node(^"Light") as PointLight2D).range_item_cull_mask = 1 | Roof.LAYER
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
	_stand = Sprite2D.new()
	_stand.name = "Pot"
	_stand.texture = load(POT_ART) as Texture2D
	_stand.centered = false
	_stand.offset = Vector2(-18, -44)
	_stand.visible = false
	add_child(_stand)
	cooker = Cooker.new()
	cooker.name = "Cooker"
	cooker.fire = self
	cooker.spots = {&"pot": Vector2(0, -28)}
	cooker.tell = _tell_cook
	add_child(cooker)
	_hint = WorldHint.attach(self, _draw_hint) # its own layer: not darkened at night
	var coal := load(CHARCOAL) as ItemData
	if coal:
		add_fuel(coal, start_charcoal)
	_show_lit(is_lit())


## Hangs the pot from his bag over the fire.
func hang_pot(from: Inventory) -> bool:
	if pot or from.take(load(POT) as ItemData, 1) < 1:
		return false
	show_pot(true)
	_tell_cook()
	return true


## Takes it down again (not while something is in it).
func take_pot(into: Inventory) -> bool:
	if not pot or not cooker.is_empty() or not into.has_room(load(POT) as ItemData, 1):
		return false
	into.add(load(POT) as ItemData, 1)
	show_pot(false)
	_tell_cook()
	return true


func show_pot(on: bool) -> void:
	pot = on
	_stand.visible = on
	fuel_changed.emit()


func _tell_cook() -> void:
	Coop.tell(&"camp_cook", [pot, cooker.save_state()])


## Another player hung the pot, or cooked something (co-op).
func take_cook(hangs: bool, cooking: Dictionary) -> void:
	show_pot(hangs)
	cooker.load_state(cooking)


func save_state() -> Dictionary:
	var out := super()
	out["pot"] = pot
	out["cook"] = cooker.save_state()
	return out


## What it clears of the night (NightVision): more with more fuel.
func night_light() -> Vector2:
	return Vector2(190.0 + 110.0 * strength(), 1.0) if is_lit() else Vector2.ZERO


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


func _added(item: ItemData, count: int) -> void:
	Coop.ask(&"fuel_add", [item.resource_path, count])


func _taken(slot: int) -> void:
	Coop.ask(&"fuel_take", [slot])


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
	if not Rect2(global_position + Vector2(-17, -42 if pot else -30), Vector2(34, 46 if pot else 34)).has_point(world):
		return false
	var p := _find_player()
	if p == null or p.global_position.distance_to(global_position) > click_reach:
		return false
	return open_panel()


func open_panel(toggle: bool = false) -> bool:
	var him := _find_player() as Player
	var held := him.inventory.selected_item() if him else null
	if held and held.resource_path == POT and not him.combat_stance:
		hang_pot(him.inventory)
	if pot:
		var kitchen := get_tree().get_first_node_in_group(&"kitchen_panel") as KitchenPanel
		if kitchen:
			var fuel_panel := get_tree().get_first_node_in_group(&"fire_panel") as StationPanel
			if toggle and (kitchen.is_open_for(self) or (fuel_panel and fuel_panel.is_open_for(self))):
				kitchen.close()
				fuel_panel.close()
			else:
				kitchen.open_kitchen(self, cooker, false)
			return true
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
	var clock := get_node_or_null(^"/root/GameClock")
	burn(game_time(delta))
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
		WorldHint.draw_key(_hint, Vector2(0, -48 if pot else -34))


# ---------------------------------------------------------------- saving (SaveGame)


func load_state(state: Dictionary) -> void:
	_stage = -2 # redraw the flames whatever they were
	super(state)
	show_pot(bool(state.get("pot", false)))
	cooker.load_state(state.get("cook", {}))
	_update_flames()
