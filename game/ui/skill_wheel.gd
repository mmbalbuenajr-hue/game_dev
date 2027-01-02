class_name SkillWheel
extends Control
## Lower-right combat wheel (action-RPG style). The big button is the left click: in combat stance the
## left-click attack of his weapon class (Sword & Shield: the sword), otherwise the item in hand. Small
## buttons curve around it: Dash (Space, with its cooldown sweep), the right-click attack (the shield)
## and Block (Shift, lit while the shield is up, the seconds left while the shield is broken). Each attack button shows
## the icon of the weapon its next attack uses. Over the big
## button, pips show the combo so far (L / H letters), the last pip gold for the finisher slot. A button
## he can't afford (stamina) is dimmed red. Hover a button for its name; click it to use it.
## Art: assets/art/ui/skills/ (tools/make_skill_art.py).

const ART := "res://assets/art/ui/skills/"
const WHEEL := Vector2(90, 108)
const BIG := 48 # socket picture sizes
const SMALL := 30
const BIG_INNER := 16
const SMALL_INNER := 11
## Small buttons around the big one: distance between centres and angles (degrees, 0 = right,
## clockwise since y is down), lowest first: Dash, Heavy, Block.
const RING := 41.0
const ANGLES := [155.0, 210.0, 265.0]
const DASH := 0
const HEAVY := 1
const BLOCK := 2
const TEXT := Color("e8dcc0")
const TIRED := Color(1.0, 0.45, 0.4, 0.55)
const PIP := Color("c9a35e")
const PIP_DIM := Color(0.2, 0.17, 0.12, 0.8)

var _player: Player
var _ring: Texture2D
var _layer: Node2D # the painted part, under what is drawn here
var _font: Font
const WEAPONS: Array[String] = ["greatsword", "bow", "staff", "gauntlet", "daggers", "spear", "battleaxe"] ## as they stand in weapons.png

var _hover: int = -2 # -1 = the big button, 0.. = small buttons; -2 = none
var _ready_flash: float = 0.0
var _was_cooling: bool = false


func _ready() -> void:
	_ring = HudArt.tex("ring")
	var socket := load("res://assets/art/ui/hud/frame/socket.png") as Texture2D
	_layer = RoundButton.painted(self, func(on: Node2D) -> void:
		for i in buttons():
			on.draw_texture_rect(socket, small_rect(i), false)
		on.draw_texture_rect(_ring, big_rect().grow(1.0), false)
		if _player:
			_paint_icons(on))
	custom_minimum_size = WHEEL
	size = WHEEL
	mouse_filter = Control.MOUSE_FILTER_STOP
	_bind.call_deferred()


func _bind() -> void:
	_player = get_tree().get_first_node_in_group(&"player") as Player


func buttons() -> int:
	return ANGLES.size()


func big_rect() -> Rect2:
	return Rect2(Vector2(size.x - BIG - 2, size.y - BIG - 15), Vector2(BIG, BIG))


func small_rect(i: int) -> Rect2:
	var centre := big_rect().get_center() + Vector2.RIGHT.rotated(deg_to_rad(ANGLES[i])) * RING
	return Rect2((centre - Vector2(SMALL, SMALL) / 2.0).round(), Vector2(SMALL, SMALL))


## Which button is at `pos` (local): -1 the big one, 0.. the small ones, -2 none.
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


## Seconds of cooldown left and the full cooldown, for small button `i` (Dash, and Block while the shield is broken).
func cooldown(i: int) -> Vector2:
	if _player == null:
		return Vector2.ZERO
	if i == BLOCK:
		var wc := _player.weapon_class()
		return Vector2(_player.shield_broken_left(), wc.shield_break_seconds if wc else 5.0)
	if i != DASH:
		return Vector2.ZERO
	var beast := _player.mount as Beast # in the saddle Space is what his beast can do
	if beast:
		return Vector2(beast.rests, beast.data.skill_time + beast.data.skill_rest)
	return Vector2(_player.dash_cooldown_left(), _player.dash_cooldown)


## The attack the light / heavy input would do next (null when out of combat or no weapon class).
func next_attack(input: StringName) -> AttackData:
	if _player == null:
		return null
	var wc := _player.weapon_class()
	if wc == null:
		return null
	var pos := _player.combo_sequence().length()
	if pos >= wc.combo_length:
		pos = 0
	return wc.attack_for(input, pos)


func button_name(i: int) -> String:
	if _player == null:
		return ""
	match i:
		-1:
			var light := next_attack(&"light")
			if _player.combat_stance and light:
				return light.display_name.to_upper()
			var item := _player.main_hand_item()
			return "USE" + ("  " + item.display_name.to_upper() if item else "")
		DASH:
			return (_player.mount as Beast).data.skill_name.to_upper() if _player.mount is Beast else "DASH"
		HEAVY:
			var heavy := next_attack(&"heavy")
			return heavy.display_name.to_upper() if heavy else ""
		BLOCK:
			return "BLOCK"
	return ""


func key_label(i: int) -> String:
	match i:
		-1:
			return "LMB"
		DASH:
			return RoundButton.key_label(&"dash")
		HEAVY:
			return "RMB"
		BLOCK:
			return RoundButton.key_label(&"block")
	return ""


func _process(delta: float) -> void:
	if _player == null:
		return
	var cooling := cooldown(DASH).x > 0.0
	if _was_cooling and not cooling:
		_ready_flash = 0.35
	_was_cooling = cooling
	_ready_flash = maxf(_ready_flash - delta, 0.0)
	_beat -= delta
	if _beat <= 0.0: # (30 times a second is enough)
		_beat = maxf(_beat + 1.0 / 30.0, 0.0)
		queue_redraw()
		_layer.queue_redraw()


var _beat: float = 0.0


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_hover = button_at((event as InputEventMouseMotion).position)
	var mb := event as InputEventMouseButton
	if mb == null or not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT or _player == null:
		return
	match button_at(mb.position):
		-1:
			if _player.combat_stance:
				_player.combat_input(&"light")
			else:
				# Used from the wheel, he acts toward where he faces (the mouse is down here on the HUD).
				_player.use_held_item(_player.global_position + Player.facing_vector(_player.facing) * 24.0)
		DASH when _player.mount is Beast:
			(_player.mount as Beast).leap()
		DASH:
			_player.dash(Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down"))
		HEAVY:
			_player.combat_input(&"heavy")
	accept_event()


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT:
		_hover = -2


func _icon(i: int) -> Texture2D:
	match i:
		-1:
			if _player.combat_stance and next_attack(&"light"):
				return null # (painted: _paint_icons)
			var item := _player.main_hand_item()
			return item.icon if item else null
	return null


## The painted icons: his sword on guard (the light of its element behind it), the running boot, his shield, the raised shield.
func _paint_icons(on: Node2D) -> void:
	var big := big_rect()
	if _player.combat_stance and next_attack(&"light"):
		var element := Elements.of_item(_player.equipment.get_item(ItemData.Slot.PRIMARY))
		if element != &"":
			on.draw_texture_rect(LivingArmor._softness(), big.grow(-6.0), false, Color(Elements.color(element), 0.55))
		if not _weapon(on, big.get_center(), 27.0, Color.WHITE if _affordable(-1) else TIRED):
			HudArt.icon(on, &"sword", Rect2(big.get_center() - Vector2(13, 13), Vector2(26, 26)), Color.WHITE if _affordable(-1) else TIRED)
	for i in buttons():
		if i != DASH and _weapon(on, small_rect(i).get_center(), small_rect(i).size.x - 10.0, Color(1.2, 1.17, 1.12) if _affordable(i) else TIRED, i == HEAVY, i == BLOCK):
			continue
		HudArt.icon(on, [&"dash", &"shield", &"block"][i], small_rect(i).grow(-5.0), Color(1.3, 1.27, 1.22) if _affordable(i) else TIRED)


## A later class's weapon, painted (tools/make_wheel_weapons.py); `over`: the other way round, `across`: held across, to guard. False: he has sword and shield.
func _weapon(on: Node2D, at: Vector2, big: float, tint: Color, over: bool = false, across: bool = false) -> bool:
	var wc := _player.weapon_class()
	var k := WEAPONS.find(wc.resource_path.get_file().get_basename()) if wc else -1
	if k < 0:
		return false
	on.draw_set_transform(at, deg_to_rad(45.0) if across else 0.0, Vector2(-1.0 if over else 1.0, 1.0))
	on.draw_texture_rect_region(HudArt.tex("weapons"), Rect2(-big / 2.0, -big / 2.0, big, big), Rect2(k * 96, 0, 96, 96), tint)
	on.draw_set_transform(Vector2.ZERO)
	return true


func _affordable(i: int) -> bool:
	match i:
		-1:
			var light := next_attack(&"light")
			return not _player.combat_stance or light != null
		DASH:
			return true
		HEAVY:
			var heavy := next_attack(&"heavy")
			return heavy != null and not (heavy.source == AttackData.Source.SECONDARY and _player.is_shield_broken())
		BLOCK:
			return _player.combat_stance and not _player.is_shield_broken()
	return true


func _draw() -> void:
	if _player == null:
		return
	_font = get_theme_default_font()
	# the big button: light attack on guard, the item in hand otherwise
	var big := big_rect()
	var icon := _icon(-1)
	if icon:
		draw_texture(icon, (big.get_center() - icon.get_size() / 2.0).round(), Color.WHITE if _affordable(-1) else TIRED)
	var current := _player.current_attack()
	if _player.is_using() and (current == null or current.input == &"light"):
		draw_arc(big.get_center(), BIG_INNER + 1.0, 0.0, TAU, 32, Color(1.0, 0.85, 0.5, 0.5), 1.0)
	_badge(big.position + Vector2(BIG - 13, BIG - 7), key_label(-1))
	# small buttons
	for i in buttons():
		var r := small_rect(i)
		var cd := cooldown(i)
		if cd.x > 0.0 and cd.y > 0.0:
			RoundButton.cooldown_sweep(self, r.position, SMALL, SMALL_INNER, cd.x / cd.y)
			if cd.x >= 0.95:
				_centred(r.get_center() + Vector2(0, 3), str(ceili(cd.x)), TEXT)
		if i == DASH and _ready_flash > 0.0:
			draw_arc(r.get_center(), SMALL_INNER + 0.5, 0.0, TAU, 24, Color(1.0, 0.95, 0.8, _ready_flash / 0.35), 1.0)
		if i == BLOCK and _player.is_blocking():
			draw_arc(r.get_center(), SMALL_INNER + 0.5, 0.0, TAU, 24, Color(0.62, 0.8, 1.0, 0.9), 1.0)
		if i == HEAVY and current and current.input == &"heavy":
			draw_arc(r.get_center(), SMALL_INNER + 0.5, 0.0, TAU, 24, Color(1.0, 0.85, 0.5, 0.6), 1.0)
		_badge(Vector2(r.get_center().x, r.end.y - 4), key_label(i))
	_draw_combo(big)
	# hovered button's name, above the wheel
	if _hover != -2:
		var text := button_name(_hover)
		var w := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
		var x := clampf(size.x - w - 2, -60.0, size.x - w)
		draw_string_outline(_font, Vector2(x, 7), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, 2, Color(0, 0, 0, 0.8))
		draw_string(_font, Vector2(x, 7), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, TEXT)


## Combo pips over the big button: one per combo position, lit with the letter of each hit so far.
func _draw_combo(big: Rect2) -> void:
	var wc := _player.weapon_class()
	if wc == null or not _player.combat_stance or not wc.finish_by_clicks:
		return
	var seq := _player.combo_sequence()
	var n := wc.combo_length
	var w := 9.0
	var x0 := big.get_center().x - w * n / 2.0
	var y := big.position.y - 9.0
	for i in n:
		var r := Rect2(Vector2(x0 + i * w + 1, y), Vector2(w - 2, 8))
		var finisher := i == n - 1
		draw_rect(r, PIP_DIM)
		draw_rect(r, (Color(1.0, 0.85, 0.35) if finisher else PIP) * Color(1, 1, 1, 0.9), false, 1.0)
		if i < seq.length():
			draw_rect(r.grow(-1), Color(0.55, 0.38, 0.12, 0.9))
			_centred(r.get_center() + Vector2(0.5, 3.5), seq.substr(i, 1), TEXT)


## A small dark key plate centred on x at `at`.
func _badge(at: Vector2, text: String) -> void:
	RoundButton.badge(self, _font, Vector2(at.x - HudArt.plaque_size(_font, text).x / 2.0, at.y), text)


func _centred(at: Vector2, text: String, color: Color) -> void:
	var w := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
	RoundButton.text(self, _font, Vector2(roundf(at.x - w / 2.0), at.y), text, color)
