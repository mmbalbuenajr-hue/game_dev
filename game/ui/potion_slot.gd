class_name PotionSlot
extends Control
## A potion button beside an orb (Diablo 4 style): the flask in a round socket, its charges ("4/5")
## and its key (Q / E) on the outer side. Darkened by a sweep while on cooldown, greyed when empty,
## flashes when refilled at the bonfire. Hover for its name; click to drink.
## Art: assets/art/ui/skills/socket_small.png, assets/art/ui/potions/ (tools/make_skill_art.py).

const SOCKET := 30
const INNER := 9
const TEXT_W := 24
const EMPTY := Color(0.45, 0.45, 0.45, 0.8)

## Which of the Player's potions (0 = health, 1 = stamina).
@export var index: int = 0
## Charges and key on the right of the socket (the stamina orb's side) instead of the left.
@export var text_right: bool = false

var _player: Player
var _socket: Texture2D
var _flash: float = 0.0
var _hover: bool = false


func _ready() -> void:
	_socket = load("res://assets/art/ui/skills/socket_small.png")
	custom_minimum_size = Vector2(SOCKET + TEXT_W, SOCKET + 10)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_STOP
	_bind.call_deferred()


func _bind() -> void:
	_player = get_tree().get_first_node_in_group(&"player") as Player
	if _player:
		_player.potions_changed.connect(func(refilled: bool) -> void:
			if refilled:
				_flash = 0.5)


func potion() -> PotionData:
	return _player.potions[index] if _player and index < _player.potions.size() else null


func socket_rect() -> Rect2:
	return Rect2(Vector2(0.0 if text_right else TEXT_W, 10), Vector2(SOCKET, SOCKET))


func _has_point(point: Vector2) -> bool:
	return point.distance_to(socket_rect().get_center()) <= SOCKET / 2.0


func _process(delta: float) -> void:
	_flash = maxf(_flash - delta, 0.0)
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_hover = true
	var mb := event as InputEventMouseButton
	if mb and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and _player:
		_player.drink_potion(index)
		accept_event()


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT:
		_hover = false


func _draw() -> void:
	var p := potion()
	if p == null:
		return
	var font := get_theme_default_font()
	var r := socket_rect()
	draw_texture(_socket, r.position)
	var charges := _player.potion_charges(index)
	if p.icon:
		draw_texture(p.icon, r.position + Vector2(7, 7), Color.WHITE if charges > 0 else EMPTY)
	if p.cooldown > 0.0:
		RoundButton.cooldown_sweep(self, r.position, SOCKET, INNER, _player.potion_cooldown_left(index) / p.cooldown)
	if _flash > 0.0:
		draw_arc(r.get_center(), INNER + 0.5, 0.0, TAU, 24, Color(1.0, 0.95, 0.8, _flash / 0.5), 1.0)
	# charges and key on the outer side
	var count := "%d/%d" % [charges, p.max_charges]
	var cw := font.get_string_size(count, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
	var key := RoundButton.key_label(p.action)
	var kw := ceilf(font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x) + 4
	var x_count := r.end.x + 2 if text_right else r.position.x - 2 - cw
	var x_key := r.end.x + 2 if text_right else r.position.x - 2 - kw
	RoundButton.text(self, font, Vector2(x_count, r.position.y + 12), count,
		RoundButton.TEXT if charges > 0 else Color(0.8, 0.4, 0.35))
	RoundButton.badge(self, font, Vector2(x_key, r.position.y + 16), key)
	if _hover:
		var title := p.display_name.to_upper()
		var tw := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
		var x := r.position.x if text_right else r.end.x - tw
		RoundButton.text(self, font, Vector2(x, 7), title)
