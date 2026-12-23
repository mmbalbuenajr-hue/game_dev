class_name KilnPanel
extends StationPanel
## The charcoal kiln's panel (group kiln_panel), opened by clicking the kiln or F beside it: what it
## makes on top, below it the logs that go in -> the charcoal that comes out. The arrow fills with
## embers as the next piece burns. Mouse only, no labels:
##   the charcoal on top   click: puts in the logs for one (dim when he hasn't enough)
##   the log slot          click: puts in all the logs that fit; right-click: takes them back; or drag
##                         logs onto the panel from the hotbar or bag
##   the charcoal slot     click: takes what's ready

var kiln: CharcoalKiln:
	get: return anchor as CharcoalKiln
var _arrow: Texture2D
var _arrow_full: Texture2D


func _ready() -> void:
	super()
	add_to_group(&"kiln_panel")
	title = "KILN"
	body = Vector2(96, 78)
	lift = 64.0
	_arrow = load(ART + "station_arrow.png") as Texture2D
	_arrow_full = load(ART + "station_arrow_full.png") as Texture2D


func product_rect() -> Rect2:
	return row_rect(0, 1, 9.0)


func input_rect() -> Rect2:
	return row_rect(0, 2, 42.0, 46.0)


func output_rect() -> Rect2:
	return row_rect(1, 2, 42.0, 46.0)


## Puts up to `count` of his logs in. Returns how many went in.
func put_logs(count: int) -> int:
	if kiln == null or _player == null:
		return 0
	var have := _player.inventory.count_of(kiln.log_item())
	var n := kiln.load_logs(mini(count, have))
	_player.inventory.take(kiln.log_item(), n)
	return n


func put_logs_for_one() -> int:
	if kiln == null or _player == null or _player.inventory.count_of(kiln.log_item()) < kiln.logs_per_charcoal:
		return 0
	return put_logs(kiln.logs_per_charcoal)


## Takes the logs back out into his bag (what fits).
func take_logs() -> int:
	if kiln == null or _player == null:
		return 0
	var n := kiln.logs
	var left := _player.inventory.add(kiln.log_item(), n)
	kiln.logs = left
	return n - left


## Takes the ready charcoal into his bag (what doesn't fit stays in the kiln).
func take_charcoal() -> int:
	if kiln == null or _player == null:
		return 0
	var n := kiln.take_charcoal()
	var left := _player.inventory.add(kiln.charcoal_item(), n)
	kiln.charcoal = left
	return n - left


func _clicked(at: Vector2, right: bool) -> void:
	if kiln == null:
		return
	if input_rect().has_point(at):
		if right:
			take_logs()
		else:
			put_logs(kiln.log_capacity)
	elif output_rect().has_point(at):
		take_charcoal()
	elif product_rect().has_point(at) and not right:
		put_logs_for_one()


func _can_drop_data(at: Vector2, data: Variant) -> bool:
	_mouse = at
	var stack := dragged_stack(data)
	return stack != null and kiln != null and stack.item == kiln.log_item() and kiln.logs < kiln.log_capacity


func _drop_data(_at: Vector2, data: Variant) -> void:
	var stack := dragged_stack(data)
	if stack and kiln:
		_player.inventory.remove(int(data["inventory_slot"]), kiln.load_logs(stack.count))


func _draw_body() -> void:
	if kiln == null:
		return
	var top := product_rect()
	var can := _player != null and _player.inventory.count_of(kiln.log_item()) >= kiln.logs_per_charcoal \
		and kiln.logs + kiln.logs_per_charcoal <= kiln.log_capacity
	draw_item(top, kiln.charcoal_item(), 1, not can and not kiln.is_burning())
	draw_brackets(top)
	var a := input_rect()
	var b := output_rect()
	draw_slot(a)
	draw_item(a, kiln.log_item(), kiln.logs, kiln.logs == 0)
	draw_slot(b, kiln.charcoal > 0)
	draw_item(b, kiln.charcoal_item(), kiln.charcoal, kiln.charcoal == 0)
	var at := Vector2(roundf(body.x / 2.0) - 6.0, a.position.y + 6.0)
	draw_texture(_arrow, at)
	var fill := roundf(1.0 + 10.0 * kiln.progress) if kiln.is_burning() else 0.0
	if fill > 0.0:
		draw_texture_rect_region(_arrow_full, Rect2(at, Vector2(fill, 12)), Rect2(0, 0, fill, 12))
