class_name CharcoalKiln
extends Node2D
## The charcoal kiln at the camp: a stone beehive kiln that slowly burns logs into charcoal, the
## bonfire's fuel (Campfire). Groups: charcoal_kiln, item_use_handler, map_icon ("kiln").
##
## F beside it (within `reach`) first takes out any charcoal that's ready, then loads all the logs he
## carries that fit (`log_capacity`). While it holds at least `logs_per_charcoal` logs (and has room for
## more charcoal, `charcoal_capacity`) it burns: every `seconds_per_charcoal` game seconds two logs
## become one charcoal. On game time (T speeds it up). Burning, its mouth glows and flickers, a small
## warm light shines from it and smoke rises from the chimney. When he is near, a label shows what F
## does, what it holds and a bar for the charcoal being made. Signal charcoal_made(ready).
##
## Art: assets/art/crafting/charcoal_kiln.png (a PixelLab tower kiln, frames by tools/make_kiln_art.py):
## 4 frames of 37x64 (cold, then 3 burning), base point (19, 61); the build adds the Sprite, Body,
## HitArea, Light and Smoke. Clicking it (group clickable, click_at) does what F does.

signal charcoal_made(ready: int)

const FONT := preload("res://assets/fonts/silkscreen.woff2")
const FRAME := Vector2i(37, 64)

@export var logs_per_charcoal: int = 2
@export var log_capacity: int = 12
@export var charcoal_capacity: int = 12
@export var seconds_per_charcoal: float = 40.0 ## game s to turn logs_per_charcoal logs into one charcoal
@export var reach: float = 34.0 ## px he can use it from
@export var log_item_path: String = "res://data/items/logs.tres"
@export var charcoal_item_path: String = "res://data/items/charcoal.tres"

var logs: int = 0 ## logs loaded
var charcoal: int = 0 ## charcoal ready to take
var progress: float = 0.0 ## 0..1 toward the next charcoal

var _t := 0.0
var _player: Node2D
var _near := false
var _hint: Node2D
var _hint_left := 0.0
var _flash := ""
var _flash_left := 0.0
var _log_item: ItemData
var _charcoal_item: ItemData


func _ready() -> void:
	add_to_group(&"charcoal_kiln")
	add_to_group(&"item_use_handler")
	add_to_group(&"clickable")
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


func is_burning() -> bool:
	return logs >= logs_per_charcoal and charcoal < charcoal_capacity


## Loads up to `count` logs. Returns how many went in.
func load_logs(count: int) -> int:
	var n := clampi(count, 0, log_capacity - logs)
	logs += n
	_hint.queue_redraw()
	return n


## Takes out the charcoal that's ready (all of it). Returns how many.
func take_charcoal() -> int:
	var n := charcoal
	charcoal = 0
	_hint.queue_redraw()
	return n


## Burns `seconds` of game time.
func advance(seconds: float) -> void:
	if not is_burning():
		progress = 0.0
		return
	progress += seconds / maxf(seconds_per_charcoal, 0.01)
	while progress >= 1.0 and is_burning():
		progress -= 1.0
		logs -= logs_per_charcoal
		charcoal += 1
		charcoal_made.emit(charcoal)
		_hint.queue_redraw()
	if not is_burning():
		progress = 0.0


## F beside it: takes out the ready charcoal, then loads his logs.
func interact(_at: Vector2) -> bool:
	var p := _find_player()
	if p == null or p.global_position.distance_to(global_position) > reach:
		return false
	var inv: Inventory = p.get(&"inventory")
	if inv == null:
		return false
	var said: PackedStringArray = []
	if charcoal > 0:
		var n := take_charcoal()
		var left := inv.add(charcoal_item(), n)
		charcoal = left # what didn't fit in the bag stays in the kiln
		if n - left > 0:
			said.append("+%d CHARCOAL" % (n - left))
		if left > 0:
			said.append("BAG FULL")
	var have := inv.count_of(log_item())
	if have > 0 and logs < log_capacity:
		var loaded := load_logs(inv.take(log_item(), mini(have, log_capacity - logs)))
		said.append(("%d LOGS IN" if loaded != 1 else "%d LOG IN") % loaded)
	if said.is_empty():
		said.append("KILN IS FULL" if logs >= log_capacity else "NEED LOGS")
	_say("  ".join(said))
	return true


## A left click on the kiln (the player asks group clickable before swinging): F's job, from closer.
func click_at(world: Vector2) -> bool:
	if not Rect2(global_position + Vector2(-16, -60), Vector2(32, 62)).has_point(world):
		return false
	var p := _find_player()
	if p and p.global_position.distance_to(global_position) > reach:
		_say("TOO FAR")
		return true
	interact(world)
	return true


func handle_item_use(_slot: int, _at: Vector2) -> StringName:
	return &""


func _find_player() -> Node2D:
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(&"player") as Node2D
	return _player


func _say(text: String) -> void:
	_flash = text
	_flash_left = 1.8
	_hint.queue_redraw()


func _show(burning: bool) -> void:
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
	var was := is_burning()
	advance(delta * speed)
	var burning := is_burning()
	if burning != was:
		_show(burning)
	_t += delta
	var sprite := get_node_or_null(^"Sprite") as Sprite2D
	if sprite:
		var f := (1 + int(_t * 7.0) % 3) if burning else 0
		sprite.region_rect = Rect2(Vector2(f * FRAME.x, 0), Vector2(FRAME))
	var light := get_node_or_null(^"Light") as PointLight2D
	if light and burning:
		var dark: float = clock.call(&"darkness") if clock else 0.0
		light.energy = lerpf(0.25, 0.7, dark) * (1.0 + 0.1 * sin(_t * 11.0) + 0.06 * sin(_t * 27.0))
	var p := _find_player()
	var near := p != null and p.global_position.distance_to(global_position) <= reach + 16.0
	if _flash_left > 0.0:
		_flash_left -= delta
		if _flash_left <= 0.0:
			_hint.queue_redraw()
	_hint_left -= delta
	if near != _near or (near and _hint_left <= 0.0):
		_near = near
		_hint_left = 0.25
		_hint.queue_redraw()


func _label(text: String, y: float, colour: Color) -> void:
	var w := FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
	var at := Vector2(-w / 2.0, y).floor()
	_hint.draw_rect(Rect2(at + Vector2(-3, -8), Vector2(w + 6, 11)), Color(0.05, 0.06, 0.08, 0.75))
	_hint.draw_string(FONT, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, colour)


func _draw_hint() -> void:
	if not _near and _flash_left <= 0.0:
		return
	var y := -70.0
	if _near:
		_label("LOGS %d/%d   CHARCOAL %d" % [logs, log_capacity, charcoal], y, Color("b0abb3"))
		if is_burning():
			var bar := Rect2(Vector2(-16, y + 4), Vector2(32, 3))
			_hint.draw_rect(bar.grow(1.0), Color(0.05, 0.06, 0.08, 0.75))
			_hint.draw_rect(Rect2(bar.position, Vector2(roundf(32.0 * progress), 3)), Color("e8792a"))
		y -= 12.0
	var text := _flash if _flash_left > 0.0 else ""
	if text == "" and _near:
		var p := _find_player()
		var inv: Inventory = p.get(&"inventory") if p else null
		if charcoal > 0:
			text = "F  TAKE CHARCOAL"
		elif inv and inv.count_of(log_item()) > 0 and logs < log_capacity:
			text = "F  LOAD LOGS"
	if text != "":
		_label(text, y, Color("e8dcc0"))
