class_name PotionSlot
extends Control
## A potion button beside an orb of the action bar: the flask in a round iron socket, its charges ("4/5") over it and
## its key (Q / E) under it. Darkened by a sweep while on cooldown, greyed when empty,
## flashes when refilled at the bonfire. Hover for its name; click to drink.
## Art: assets/art/ui/hud/frame/socket.png, assets/art/ui/potions/ (tools/make_skill_art.py).

const SOCKET := 30
const INNER := 11
const EMPTY := Color(0.45, 0.45, 0.45, 0.8)

## Which of the Player's potions (0 = health, 1 = stamina).
@export var index: int = 0
## On the right side of the bar (kept for the scene).
@export var text_right: bool = false

var _player: Player
var _socket: Texture2D
var _layer: Node2D
var _shown: int = -1 # charges as painted
var _flash: float = 0.0
var _hover: bool = false


func _ready() -> void:
	_socket = load("res://assets/art/ui/hud/frame/socket.png")
	_layer = RoundButton.painted(self, func(on: Node2D) -> void:
		on.draw_texture_rect(_socket, socket_rect(), false)
		if potion():
			HudArt.icon(on, StringName(potion().action), socket_rect().grow(-3.5), Color(1.5, 1.45, 1.4) if _player.potion_charges(index) > 0 else EMPTY))
	custom_minimum_size = Vector2(SOCKET, SOCKET + 22)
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
	return Rect2(Vector2(0, 11), Vector2(SOCKET, SOCKET))


func _has_point(point: Vector2) -> bool:
	return point.distance_to(socket_rect().get_center()) <= SOCKET / 2.0


var _beat: float = 0.0


func _process(delta: float) -> void:
	_flash = maxf(_flash - delta, 0.0)
	_beat -= delta
	if _beat <= 0.0: # (its cooldown: 30 times a second is enough)
		_beat = maxf(_beat + 1.0 / 30.0, 0.0)
		queue_redraw()
	if _player and _shown != _player.potion_charges(index):
		_shown = _player.potion_charges(index)
		_layer.queue_redraw()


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
	var r := socket_rect()
	var charges := _player.potion_charges(index)
	if p.cooldown > 0.0:
		RoundButton.cooldown_sweep(self, r.position, SOCKET, INNER, _player.potion_cooldown_left(index) / p.cooldown)
	if _flash > 0.0:
		draw_arc(r.get_center(), INNER + 1.5, 0.0, TAU, 32, Color(1.0, 0.95, 0.8, _flash / 0.5), 1.0, true)
	var key := RoundButton.key_label(p.action)
	var font := get_theme_default_font()
	RoundButton.badge(self, font, Vector2(r.get_center().x - HudArt.plaque_size(font, key).x / 2.0, r.end.y - 1), key)
	_mid(Vector2(r.get_center().x, r.position.y - 1), p.display_name if _hover else "%d/%d" % [charges, p.max_charges], 11 if _hover else 10,
		Hotbar.TEXT if charges > 0 else Color(0.85, 0.42, 0.36))


func _mid(at: Vector2, words: String, big: int, color: Color) -> void:
	Hotbar._word(self, Vector2(at.x - Hotbar.HAND.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x / 2.0, at.y), words, big, color)
