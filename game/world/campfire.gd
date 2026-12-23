class_name Campfire
extends Node2D
## The camp bonfire, fuelled with charcoal. Groups: campfire, rest_point, item_use_handler.
##
## It holds up to `max_fuel` (6) charcoal and burns one every `seconds_per_charcoal` game seconds (240
## = half a day, so a full fire lasts three days), on game time (T speeds it up). It starts with
## `start_fuel`. F beside it (within `reach`) feeds it all the charcoal he carries that fits ("F  ADD
## CHARCOAL"); a gauge of six pips above it shows the fuel while he is near. During the last charcoal
## its light dims. With no fuel it goes out: the flames, light and sparks go, a cold burnt-out fire
## (bonfire_out.png) is left with a thin wisp of smoke, and it is no longer a rest point (no potion
## refills there) until charcoal relights it. Signals fuel_changed(fuel), went_out, relit.
##
## Charcoal comes from the charcoal kiln at the camp (CharcoalKiln, game/crafting/charcoal_kiln.gd).

signal fuel_changed(fuel: float)
signal went_out
signal relit

const FONT := preload("res://assets/fonts/silkscreen.woff2")
const OUT_TEXTURE := "res://assets/art/environment/camp/bonfire_out.png"

@export var day_energy: float = 0.35
@export var night_energy: float = 1.15
## Standing this close (pixels) to the lit fire refills the player's potions.
@export var rest_radius: float = 40.0
@export_group("Fuel")
@export var max_fuel: float = 6.0 ## charcoal it holds
@export var start_fuel: float = 3.0
@export var seconds_per_charcoal: float = 240.0 ## game s one charcoal burns
@export var reach: float = 34.0 ## px he can feed it from
@export var fuel_item_path: String = "res://data/items/charcoal.tres"

var fuel: float = 0.0

var _t: float = 0.0
var _base_scale: float = 1.0
var _player: Node2D
var _near := false
var _hint: Node2D
var _hint_left := 0.0
var _flash := ""
var _flash_left := 0.0
var _out: Sprite2D
var _fuel_item: ItemData

@onready var light: PointLight2D = $Light


func _ready() -> void:
	add_to_group(&"campfire")
	add_to_group(&"rest_point")
	add_to_group(&"item_use_handler")
	_base_scale = light.texture_scale
	_out = Sprite2D.new()
	_out.name = "Out"
	_out.texture = load(OUT_TEXTURE) as Texture2D
	_out.centered = false
	_out.offset = Vector2(-16, -27) # base point (16, 27), like the burning strip
	add_child(_out)
	_hint = WorldHint.attach(self, _draw_hint) # its own layer: not darkened at night
	fuel = clampf(start_fuel, 0.0, max_fuel)
	_show_lit(is_lit())


func fuel_item() -> ItemData:
	if _fuel_item == null:
		_fuel_item = load(fuel_item_path) as ItemData
	return _fuel_item


func is_lit() -> bool:
	return fuel > 0.0


## How many whole charcoal still fit.
func room() -> int:
	return int(floor(max_fuel - fuel + 0.001))


## Puts up to `count` charcoal on the fire (relighting it if it was out). Returns how many went on.
func add_fuel(count: int) -> int:
	var n := mini(count, room())
	if n <= 0:
		return 0
	var was_lit := is_lit()
	fuel += n
	fuel_changed.emit(fuel)
	if not was_lit:
		_show_lit(true)
		relit.emit()
	_hint.queue_redraw()
	return n


## Burns `seconds` of game time.
func burn(seconds: float) -> void:
	if fuel <= 0.0:
		return
	fuel = maxf(fuel - seconds / maxf(seconds_per_charcoal, 0.01), 0.0)
	if fuel <= 0.0:
		_show_lit(false)
		went_out.emit()
		fuel_changed.emit(fuel)
		_hint.queue_redraw()


func _show_lit(on: bool) -> void:
	$Fire.visible = on
	light.visible = on
	(get_node(^"Sparks") as CPUParticles2D).emitting = on
	var smoke := get_node(^"Smoke") as CPUParticles2D
	smoke.modulate.a = 1.0 if on else 0.45 # a thin wisp from the cold ashes
	_out.visible = not on


## F beside it: feeds it the charcoal he carries.
func interact(_at: Vector2) -> bool:
	var p := _find_player()
	if p == null or p.global_position.distance_to(global_position) > reach:
		return false
	var inv: Inventory = p.get(&"inventory")
	var have := inv.count_of(fuel_item()) if inv else 0
	if have <= 0:
		_say("NEED CHARCOAL" if room() > 0 else "THE FIRE IS FULL")
		return true
	if room() <= 0:
		_say("THE FIRE IS FULL")
		return true
	var was_lit := is_lit()
	var put := add_fuel(inv.take(fuel_item(), mini(have, room())))
	_say(("+%d CHARCOAL" % put) if was_lit else "THE FIRE IS LIT")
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
		var dying := lerpf(0.55, 1.0, clampf(fuel, 0.0, 1.0)) # the last charcoal: the light dims
		light.energy = lerpf(day_energy, night_energy, dark) * flicker * dying
		light.texture_scale = _base_scale * (1.0 + 0.03 * sin(_t * 6.7)) * lerpf(0.8, 1.0, clampf(fuel, 0.0, 1.0))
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


func _draw_hint() -> void:
	if not _near and _flash_left <= 0.0:
		return
	var y := -40.0
	if _near:
		# the fuel gauge: one pip per charcoal, the burning one part full
		var n := int(max_fuel)
		var x0 := -float(n * 6 - 1) / 2.0
		_hint.draw_rect(Rect2(Vector2(x0 - 2, y - 2), Vector2(n * 6 + 3, 9)), Color(0.05, 0.06, 0.08, 0.75))
		for i in n:
			var r := Rect2(Vector2(roundf(x0 + i * 6), y), Vector2(5, 5))
			_hint.draw_rect(r, Color(0.16, 0.13, 0.11))
			var f := clampf(fuel - i, 0.0, 1.0)
			if f > 0.0:
				var fill := Rect2(r.position, Vector2(maxf(1.0, roundf(5.0 * f)), 5))
				_hint.draw_rect(fill, Color("f6b347") if f >= 1.0 else Color("c4461b"))
		y -= 6.0
	var text := _flash if _flash_left > 0.0 else ""
	if text == "" and _near:
		var p := _find_player()
		var inv: Inventory = p.get(&"inventory") if p else null
		var have := inv.count_of(fuel_item()) if inv else 0
		if have > 0 and room() > 0:
			text = "F  ADD CHARCOAL" if is_lit() else "F  RELIGHT WITH CHARCOAL"
		elif not is_lit():
			text = "THE FIRE IS OUT"
	if text == "":
		return
	var w := FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
	var at := Vector2(-w / 2.0, y).floor()
	_hint.draw_rect(Rect2(at + Vector2(-3, -8), Vector2(w + 6, 11)), Color(0.05, 0.06, 0.08, 0.75))
	_hint.draw_string(FONT, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("e8dcc0"))
