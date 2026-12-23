class_name Campfire
extends Node2D
## The camp bonfire and its fuel. Groups: campfire, rest_point, item_use_handler, clickable.
##
## It has `fuel_slots` (6) fuel slots, filled with any item whose `burn_seconds` > 0: charcoal (240
## game s, half a day) or logs (80 s: they go three times as fast). The first slot burns; when it is
## spent the next one catches. On game time (T speeds it up). It starts with `start_charcoal` charcoal.
## Clicking the fire or F beside it opens the fire's panel (FirePanel in the HUD: its slots, buttons to
## add charcoal or a log, and items dragged from the hotbar or bag); a gauge of six pips above it (dark
## orange charcoal, brown logs, the burning one part full) shows the fuel while he is near. While the
## last piece burns its light dims. With nothing left it goes out: the flames, light and sparks go, a
## cold burnt-out fire (bonfire_out.png) is left with a thin wisp of smoke, and it is no longer a rest
## point (no potion refills there) until new fuel relights it. Signals fuel_changed, went_out, relit.
##
## Charcoal comes from the charcoal kiln at the camp (CharcoalKiln), logs from felled trees.

signal fuel_changed
signal went_out
signal relit

const FONT := preload("res://assets/fonts/silkscreen.woff2")
const OUT_TEXTURE := "res://assets/art/environment/camp/bonfire_out.png"
const CHARCOAL := "res://data/items/charcoal.tres"
const LOGS := "res://data/items/logs.tres"

@export var day_energy: float = 0.35
@export var night_energy: float = 1.15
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
var _hint_left := 0.0
var _flash := ""
var _flash_left := 0.0
var _out: Sprite2D

@onready var light: PointLight2D = $Light


func _ready() -> void:
	add_to_group(&"campfire")
	add_to_group(&"rest_point")
	add_to_group(&"item_use_handler")
	add_to_group(&"clickable")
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
	_hint.queue_redraw()
	return n


## Takes back a piece not yet burning (slot 1..); null for the burning one or an empty slot.
func take_fuel(slot: int) -> ItemData:
	if slot <= 0 or slot >= fuel.size():
		return null
	var item: ItemData = fuel[slot]
	fuel.remove_at(slot)
	fuel_changed.emit()
	_hint.queue_redraw()
	return item


## Burns `seconds` of game time.
func burn(seconds: float) -> void:
	if fuel.is_empty():
		return
	burn_left -= seconds
	var changed := false
	while burn_left <= 0.0 and not fuel.is_empty():
		fuel.pop_front()
		changed = true
		if not fuel.is_empty():
			burn_left += fuel[0].burn_seconds
	if changed:
		fuel_changed.emit()
		_hint.queue_redraw()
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


## F beside it: opens its panel.
func interact(_at: Vector2) -> bool:
	var p := _find_player()
	if p == null or p.global_position.distance_to(global_position) > reach:
		return false
	return open_panel()


## A left click on the fire (the player asks group clickable before swinging): opens its panel.
func click_at(world: Vector2) -> bool:
	if not Rect2(global_position + Vector2(-17, -30), Vector2(34, 34)).has_point(world):
		return false
	var p := _find_player()
	if p and p.global_position.distance_to(global_position) > click_reach:
		_say("TOO FAR")
		return true
	return open_panel()


func open_panel() -> bool:
	var panel := get_tree().get_first_node_in_group(&"fire_panel")
	if panel == null:
		return false
	panel.call(&"open", self)
	return true


func handle_item_use(_slot: int, _at: Vector2) -> StringName:
	return &""


func _find_player() -> Node2D:
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(&"player") as Node2D
	return _player


func _say(text: String) -> void:
	_flash = text
	_flash_left = 1.6
	_hint.queue_redraw()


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
		var last := burning_fraction() if fuel.size() == 1 else 1.0 # the last piece: the light dims
		light.energy = lerpf(day_energy, night_energy, dark) * flicker * lerpf(0.55, 1.0, last)
		light.texture_scale = _base_scale * (1.0 + 0.03 * sin(_t * 6.7)) * lerpf(0.8, 1.0, last)
	var p := _find_player()
	var near := p != null and p.global_position.distance_to(global_position) <= reach + 16.0
	if _flash_left > 0.0:
		_flash_left -= delta
		if _flash_left <= 0.0:
			_hint.queue_redraw()
	_hint_left -= delta
	if near != _near or (near and _hint_left <= 0.0):
		_near = near
		_hint_left = 0.5
		_hint.queue_redraw()


## The pip colour for a fuel item: dark orange for charcoal, brown-orange for logs.
static func pip_color(item: ItemData) -> Color:
	return Color("e8792a") if item.id == &"charcoal" else Color("a0612e")


func _draw_hint() -> void:
	if not _near and _flash_left <= 0.0:
		return
	var y := -40.0
	if _near:
		var x0 := -float(fuel_slots * 6 - 1) / 2.0
		_hint.draw_rect(Rect2(Vector2(x0 - 2, y - 2), Vector2(fuel_slots * 6 + 3, 9)), Color(0.05, 0.06, 0.08, 0.75))
		for i in fuel_slots:
			var r := Rect2(Vector2(roundf(x0 + i * 6), y), Vector2(5, 5))
			_hint.draw_rect(r, Color(0.16, 0.13, 0.11))
			if i < fuel.size():
				var f := burning_fraction() if i == 0 else 1.0
				_hint.draw_rect(Rect2(r.position, Vector2(maxf(1.0, roundf(5.0 * f)), 5)), pip_color(fuel[i]))
		y -= 6.0
	var text := _flash if _flash_left > 0.0 else ""
	if text == "" and _near:
		text = "F  FUEL" if is_lit() else "THE FIRE IS OUT  F  FUEL"
	if text == "":
		return
	var w := FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
	var at := Vector2(-w / 2.0, y).floor()
	_hint.draw_rect(Rect2(at + Vector2(-3, -8), Vector2(w + 6, 11)), Color(0.05, 0.06, 0.08, 0.75))
	_hint.draw_string(FONT, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("e8dcc0"))
