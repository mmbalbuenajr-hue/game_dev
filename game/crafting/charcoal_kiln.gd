class_name CharcoalKiln
extends Node2D
## The charcoal kiln at the camp: a stone tower kiln that slowly burns logs into charcoal, the
## bonfire's best fuel (Campfire). Groups: charcoal_kiln, item_use_handler, clickable, map_icon ("kiln").
##
## Clicking it or F beside it opens its panel (KilnPanel): the only place its logs and charcoal are
## shown. From outside you only see whether it burns: its mouth glows and flickers, a small warm light
## (brighter the more logs it holds) and smoke from the chimney. While it holds at least
## `logs_per_charcoal` logs (and has room for more charcoal, `charcoal_capacity`) it burns: every
## `seconds_per_charcoal` game seconds two logs become one charcoal. On game time (T speeds it up).
## Signal charcoal_made(ready).
##
## Art: assets/art/crafting/charcoal_kiln.png (a PixelLab tower kiln, frames by tools/make_kiln_art.py):
## 4 frames of 37x64 (cold, then 3 burning), base point (19, 61); the build adds the Sprite, Body,
## HitArea, Light and Smoke.

signal charcoal_made(ready: int)

const FRAME := Vector2i(37, 64)

@export var logs_per_charcoal: int = 2
@export var log_capacity: int = 12
@export var charcoal_capacity: int = 12
@export var seconds_per_charcoal: float = 40.0 ## game s to turn logs_per_charcoal logs into one charcoal
@export var reach: float = 34.0 ## px he can use it from (F)
@export var click_reach: float = 72.0 ## px he can open it from by clicking it
@export var log_item_path: String = "res://data/items/logs.tres"
@export var charcoal_item_path: String = "res://data/items/charcoal.tres"

var logs: int = 0 ## logs loaded
var charcoal: int = 0 ## charcoal ready to take
var progress: float = 0.0 ## 0..1 toward the next charcoal

var _t := 0.0
var _player: Node2D
var _near := false
var _shown := false ## smoke and light are on
var _hint: Node2D
var _log_item: ItemData
var _charcoal_item: ItemData


func _ready() -> void:
	(get_node(^"Light") as PointLight2D).range_item_cull_mask = 1 | Roof.LAYER
	add_to_group(&"charcoal_kiln")
	add_to_group(&"item_use_handler")
	add_to_group(&"clickable")
	add_to_group(&"night_light")
	add_to_group(&"map_icon")
	set_meta(&"map_icon", "kiln")
	_hint = WorldHint.attach(self, _draw_hint) # its own layer: not darkened at night
	_show(false)


func log_item() -> ItemData:
	if _log_item == null:
		_log_item = load(log_item_path) as ItemData
	return _log_item


func charcoal_item() -> ItemData:
	if _charcoal_item == null:
		_charcoal_item = load(charcoal_item_path) as ItemData
	return _charcoal_item


## What its mouth clears of the night (NightVision).
func night_light() -> Vector2:
	return Vector2(80.0, 0.9) if is_burning() else Vector2.ZERO


func is_burning() -> bool:
	return logs >= logs_per_charcoal and charcoal < charcoal_capacity


## Loads up to `count` logs. Returns how many went in.
func load_logs(count: int) -> int:
	var n := clampi(count, 0, log_capacity - logs)
	logs += n
	return n


## Takes out the charcoal that's ready (all of it). Returns how many.
func take_charcoal() -> int:
	var n := charcoal
	charcoal = 0
	return n


## Burns `seconds` of game time.
func advance(seconds: float) -> void:
	if not is_burning():
		progress = 0.0
		return
	progress += seconds / maxf(seconds_per_charcoal, 0.01)
	if Coop.guest():
		progress = minf(progress, 0.99) # the host says when one is done
		return
	while progress >= 1.0 and is_burning():
		progress -= 1.0
		logs -= logs_per_charcoal
		charcoal += 1
		charcoal_made.emit(charcoal)
	if not is_burning():
		progress = 0.0


## F beside it: opens its panel (or closes it again).
func interact(_at: Vector2) -> bool:
	var p := _find_player()
	if p == null or p.global_position.distance_to(global_position) > reach:
		return false
	return open_panel(true)


## A left click on the kiln (the player asks group clickable before swinging): opens its panel.
func click_at(world: Vector2) -> bool:
	if not Rect2(global_position + Vector2(-16, -60), Vector2(32, 62)).has_point(world):
		return false
	var p := _find_player()
	if p == null or p.global_position.distance_to(global_position) > click_reach:
		return false
	return open_panel()


func open_panel(toggle: bool = false) -> bool:
	var panel := get_tree().get_first_node_in_group(&"kiln_panel") as StationPanel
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


func _show(burning: bool) -> void:
	_shown = burning
	var smoke := get_node_or_null(^"Smoke") as CPUParticles2D
	if smoke:
		smoke.emitting = burning
	var light := get_node_or_null(^"Light") as PointLight2D
	if light:
		light.visible = burning


func _process(delta: float) -> void:
	var speed := 1.0
	var clock := get_node_or_null(^"/root/GameClock")
	if clock:
		speed = float(clock.get(&"time_scale"))
		if InputMap.has_action(&"time_fast") and Input.is_action_pressed(&"time_fast"):
			speed *= float(clock.get(&"fast_forward"))
	advance(delta * speed)
	var burning := is_burning()
	if burning != _shown: # however it started: logs come in from the panel, between frames
		_show(burning)
	_t += delta
	var sprite := get_node_or_null(^"Sprite") as Sprite2D
	if sprite:
		var f := (1 + int(_t * 7.0) % 3) if burning else 0
		sprite.region_rect = Rect2(Vector2(f * FRAME.x, 0), Vector2(FRAME))
	var light := get_node_or_null(^"Light") as PointLight2D
	if light and burning:
		var dark: float = clock.call(&"darkness") if clock else 0.0
		light.energy = lerpf(0.25, 0.7, dark) * lerpf(0.6, 1.0, float(logs) / log_capacity) * (1.0 + 0.1 * sin(_t * 11.0) + 0.06 * sin(_t * 27.0))
	var p := _find_player()
	var near := p != null and p.global_position.distance_to(global_position) <= reach \
		and not StationPanel.open_on(self)
	if near != _near:
		_near = near
		_hint.queue_redraw()


## Only the F key while he's in reach.
func _draw_hint() -> void:
	if _near:
		WorldHint.draw_key(_hint, Vector2(-17, -44)) # beside the chimney, clear of its smoke


# ---------------------------------------------------------------- saving (SaveGame)


func save_state() -> Dictionary:
	return {"logs": logs, "charcoal": charcoal, "progress": progress}


func load_state(state: Dictionary) -> void:
	logs = int(state.get("logs", 0))
	charcoal = int(state.get("charcoal", 0))
	progress = float(state.get("progress", 0.0))
