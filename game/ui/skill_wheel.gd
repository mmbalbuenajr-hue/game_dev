class_name SkillWheel
extends Control
## Lower-right skill wheel (action-RPG style): a big button for the attack (left click: the item in
## hand) and small buttons curving around it: Dash (Space) lowest, then the Player's skills (Wide
## Slash on E, Piercing Thrust on R). A button on cooldown is darkened by a sweep that clears
## clockwise, with the seconds left; it flashes when ready again. A skill he can't afford (stamina, or
## nothing that hurts in hand) is dimmed red. Hover a button for its name; click it to use it.
## Art: assets/art/ui/skills/ (tools/make_skill_art.py).

const ART := "res://assets/art/ui/skills/"
const WHEEL := Vector2(80, 100)
const BIG := 42 # socket picture sizes
const SMALL := 30
const BIG_INNER := 14
const SMALL_INNER := 9
## Small buttons around the big one: distance between centres and angles (degrees, 0 = right,
## clockwise since y is down), lowest first: Dash, then each skill.
const RING := 38.0
const ANGLES := [155.0, 210.0, 265.0, 320.0]
const NAME_SECONDS := 1.5
const TEXT := Color("e8dcc0")
const KEY := Color("c9a35e")
const SHADE := Color(0.0, 0.0, 0.0, 0.7)
const SWEEP := Color(0.93, 0.8, 0.5, 0.75) # the bright edge of the cooldown sweep
const TIRED := Color(1.0, 0.45, 0.4, 0.55)

var _player: Player
var _tex := {}
var _font: Font
var _hover: int = -2 # -1 = the big button, 0 = dash, 1.. = skills; -2 = none
var _ready_flash: Array[float] = [] # per small button, seconds of the "ready" glow left
var _was_cooling: Array[bool] = []
var _pie: Array = [] # per pixel of a small button's inside: [Vector2i offset, clockwise angle 0..1]


func _ready() -> void:
	for n in ["socket_big", "socket_small", "icon_dash"]:
		_tex[n] = load(ART + n + ".png")
	custom_minimum_size = WHEEL
	size = WHEEL
	mouse_filter = Control.MOUSE_FILTER_STOP
	for y in SMALL:
		for x in SMALL:
			var d := Vector2(x + 0.5, y + 0.5) - Vector2(SMALL, SMALL) / 2.0
			if d.length() < SMALL_INNER - 0.5:
				_pie.append([Vector2i(x, y), fposmod(atan2(d.x, -d.y), TAU) / TAU])
	_bind.call_deferred()


func _bind() -> void:
	_player = get_tree().get_first_node_in_group(&"player") as Player
	var n := buttons()
	_ready_flash.resize(n)
	_ready_flash.fill(0.0)
	_was_cooling.resize(n)
	_was_cooling.fill(false)


## Small buttons: Dash plus one per skill (at most as many as ANGLES).
func buttons() -> int:
	return mini(1 + (_player.skills.size() if _player else 0), ANGLES.size())


func big_rect() -> Rect2:
	return Rect2(Vector2(size.x - BIG - 2, size.y - BIG - 15), Vector2(BIG, BIG))


func small_rect(i: int) -> Rect2:
	var centre := big_rect().get_center() + Vector2.RIGHT.rotated(deg_to_rad(ANGLES[i])) * RING
	return Rect2((centre - Vector2(SMALL, SMALL) / 2.0).round(), Vector2(SMALL, SMALL))


## Which button is at `pos` (local): -1 the big one, 0 dash, 1.. skills, -2 none.
func button_at(pos: Vector2) -> int:
	if pos.distance_to(big_rect().get_center()) <= BIG / 2.0:
		return -1
	for i in buttons():
		if pos.distance_to(small_rect(i).get_center()) <= SMALL / 2.0:
			return i
	return -2


## Clicks only land on the buttons; the rest of the wheel's box lets them through to the world.
func _has_point(point: Vector2) -> bool:
	return button_at(point) != -2


## Seconds of cooldown left and the full cooldown, for small button `i`.
func cooldown(i: int) -> Vector2:
	if _player == null:
		return Vector2.ZERO
	if i == 0:
		return Vector2(_player.dash_cooldown_left(), _player.dash_cooldown)
	var skill := _player.skills[i - 1]
	return Vector2(_player.skill_cooldown_left(i - 1), skill.cooldown if skill else 0.0)


func button_name(i: int) -> String:
	if i == -1:
		var item := _player.main_hand_item() if _player else null
		return "ATTACK" + ("  " + item.display_name.to_upper() if item else "")
	if i == 0:
		return "DASH"
	var skill := _player.skills[i - 1] if _player else null
	return skill.display_name.to_upper() if skill else ""


func key_label(i: int) -> String:
	if i == -1:
		return "LMB"
	var action := &"dash" if i == 0 else (_player.skills[i - 1].action if _player and _player.skills[i - 1] else &"")
	for ev: InputEvent in (InputMap.action_get_events(action) if InputMap.has_action(action) else []):
		if ev is InputEventKey:
			var code := (ev as InputEventKey).physical_keycode
			return "SPC" if code == KEY_SPACE else OS.get_keycode_string(code).to_upper()
	return ""


func _process(delta: float) -> void:
	if _player == null:
		return
	for i in buttons():
		var cooling := cooldown(i).x > 0.0
		if _was_cooling[i] and not cooling:
			_ready_flash[i] = 0.35
		_was_cooling[i] = cooling
		_ready_flash[i] = maxf(_ready_flash[i] - delta, 0.0)
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_hover = button_at((event as InputEventMouseMotion).position)
	var mb := event as InputEventMouseButton
	if mb == null or not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT or _player == null:
		return
	# Used from the wheel, he acts toward where he faces (the mouse is down here on the HUD).
	var ahead := _player.global_position + Player.facing_vector(_player.facing) * 24.0
	match button_at(mb.position):
		-1:
			_player.use_held_item(ahead)
		0:
			_player.dash(Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down"))
		var i when i > 0:
			_player.use_skill(i - 1, ahead)
	accept_event()


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT:
		_hover = -2


func _draw() -> void:
	if _player == null:
		return
	_font = get_theme_default_font()
	# the big attack button: the item in hand
	var big := big_rect()
	draw_texture(_tex["socket_big"], big.position)
	var item := _player.main_hand_item()
	if item and item.icon:
		draw_texture(item.icon, big.position + Vector2(13, 13))
	if _player.is_using():
		draw_arc(big.get_center(), BIG_INNER + 1.0, 0.0, TAU, 32, Color(1.0, 0.85, 0.5, 0.5), 1.0)
	_badge(big.position + Vector2(BIG - 13, BIG - 7), key_label(-1))
	# small buttons
	for i in buttons():
		var r := small_rect(i)
		draw_texture(_tex["socket_small"], r.position)
		var icon: Texture2D = _tex["icon_dash"] if i == 0 else (_player.skills[i - 1].icon if _player.skills[i - 1] else null)
		var afford := true if i == 0 else _player.can_afford_skill(i - 1)
		if i == 0:
			afford = _player.stamina >= _player.dash_stamina_cost
		if icon:
			draw_texture(icon, r.position + Vector2(7, 7), Color.WHITE if afford else TIRED)
		var cd := cooldown(i)
		if cd.x > 0.0 and cd.y > 0.0:
			var left := clampf(cd.x / cd.y, 0.0, 1.0)
			var edge := 1.0 - left
			for p: Array in _pie:
				var a := float(p[1])
				if a >= edge:
					draw_rect(Rect2(r.position + Vector2(p[0]), Vector2.ONE), SHADE)
				var off: Vector2i = p[0]
				var d := Vector2(off) + Vector2(0.5, 0.5) - Vector2(SMALL, SMALL) / 2.0
				if absf(a - edge) * TAU * d.length() < 0.6: # the line from the centre at the sweep's angle
					draw_rect(Rect2(r.position + Vector2(off), Vector2.ONE), SWEEP)
			if cd.x >= 0.95:
				_centred(r.get_center() + Vector2(0, 3), str(ceili(cd.x)), TEXT)
		if _ready_flash[i] > 0.0:
			draw_arc(r.get_center(), SMALL_INNER + 0.5, 0.0, TAU, 24, Color(1.0, 0.95, 0.8, _ready_flash[i] / 0.35), 1.0)
		_badge(Vector2(r.get_center().x, r.end.y - 4), key_label(i))
	# hovered button's name, above the wheel
	if _hover != -2:
		var text := button_name(_hover)
		var w := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
		var x := clampf(size.x - w - 2, 0.0, size.x - w)
		draw_string_outline(_font, Vector2(x, 7), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, 2, Color(0, 0, 0, 0.8))
		draw_string(_font, Vector2(x, 7), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, TEXT)


## A small dark key plate centred on x at `at`.
func _badge(at: Vector2, text: String) -> void:
	if text.is_empty():
		return
	var w := ceilf(_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x)
	var plate := Rect2(Vector2(roundf(at.x - w / 2.0) - 2, at.y), Vector2(w + 4, 8))
	draw_rect(plate, Color("0a0908"))
	draw_rect(plate.grow(-1), Color("1d1915"))
	draw_string(_font, plate.position + Vector2(2, 7), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, KEY)


func _centred(at: Vector2, text: String, color: Color) -> void:
	var w := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
	var pos := Vector2(roundf(at.x - w / 2.0), at.y)
	draw_string_outline(_font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, 2, Color(0, 0, 0, 0.9))
	draw_string(_font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, color)
