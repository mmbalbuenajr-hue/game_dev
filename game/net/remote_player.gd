class_name RemotePlayer
extends Node
## Another player's knight in this world (co-op): a Player scene without input, camera, bag or physics
## (`Player.remote`), moved and posed from what his PC sends (Coop). Made by Coop; a child of the knight.
## His name and health float over his head in his colour.

const FONT := preload("res://assets/fonts/silkscreen.woff2")

var knight: Player
var peer: int = 0
var info: Dictionary = {}
var health_share: float = 1.0
var aboard: bool = false
var flash: float = 0.0
var beasts: Dictionary = {} ## id -> his mount as seen here

var _goal: Vector2
var _flags: int = 0
var _drawing: int = 0
var _drawn_frame: int = -1
var _ghost_left: float = 0.0
var _started: bool = false
var boat_id: int = 0
var _fade: float = 1.0
var _label: Node2D


static func make(parent: Node, who: Dictionary, peer_id: int) -> RemotePlayer:
	var knight_node := (load("res://game/player/player.tscn") as PackedScene).instantiate() as Player
	knight_node.remote = true
	knight_node.remote_peer = peer_id
	knight_node.name = "Remote%d" % peer_id
	knight_node.start_kit = null
	knight_node.get_node(^"Fishing").free() # his own PC fishes
	(knight_node.get_node(^"Camera2D") as Camera2D).enabled = false
	knight_node.collision_layer = 0
	knight_node.collision_mask = 0
	knight_node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var driver := RemotePlayer.new()
	driver.name = "Driver"
	driver.knight = knight_node
	driver.peer = peer_id
	driver.info = who
	knight_node.add_child(driver)
	knight_node.wading = Wading.make(knight_node)
	knight_node.visible = false # until he is first heard from
	parent.add_child(knight_node)
	driver._label = WorldHint.attach(knight_node, driver._draw_label)
	knight_node.sprite.frame_changed.connect(driver._on_frame)
	return driver


func color() -> Color:
	return Coop.COLORS[int(info.get("color", 1)) % Coop.COLORS.size()]


## News of him: see Coop._send_state for the order.
func heard(state: Array) -> void:
	_goal = state[0]
	if not _started or knight.global_position.distance_to(_goal) > 90.0: # first news, or he jumped (woke at camp)
		_started = true
		knight.global_position = _goal
		knight.visible = true
	knight.facing = state[4]
	var flags: int = state[5]
	var changed := (flags ^ _flags) & 3 != 0 or int(state[8]) != _drawing
	_flags = flags
	_drawing = state[8]
	knight.combat_stance = flags & 1 != 0
	knight._sprinting = flags & 2 != 0
	knight._dash_left = 0.1 if flags & 4 else 0.0
	knight._knocked_out = 1.0 if flags & 8 else 0.0
	knight.remote_boat = flags & 16 != 0
	knight._blocking = flags & 32 != 0
	knight._drawing = _drawing
	health_share = state[6]
	knight.health = maxf(health_share * knight.max_health, 0.0)
	knight.shield = float(state[7]) * knight.shield_max()
	_pose(state[1], state[2], state[3])
	if changed:
		knight._refresh_held()
	knight.on_boards = float(state[9]) > 0.0
	knight.set_lift(float(state[9]))
	knight.rest.follow(state[10])
	for id: StringName in beasts.keys(): # he has taken another one out of the stable
		if not (state[11] as Array).any(func(b: Array) -> bool: return b[0] == id):
			if is_instance_valid(beasts[id]) and knight.mount != beasts[id] and (beasts[id] as Mount).formed >= 1.0:
				(beasts[id] as Mount).vanish()
				beasts.erase(id)
	for b: Array in state[11]:
		if not beasts.has(b[0]):
			beasts[b[0]] = Mount.make(Stable.kind(b[0]), knight, b[1][0])
			knight.get_parent().add_child(beasts[b[0]])
		(beasts[b[0]] as Mount).follow(b[1])
	if state.size() >= 15:
		var boat := Boats.find(get_tree(), int(state[15]) if state.size() > 15 else 0)
		if boat:
			boat.taken = true
			boat.follow(state[12], state[13], state[14])
			aboard = true
			boat_id = boat.id
	elif aboard:
		aboard = false


## He has called one: it rises under him (MountCall). It may be news before his state tells of it.
func beast_comes(id: StringName, at: Vector2) -> void:
	if not beasts.has(id) or not is_instance_valid(beasts[id]):
		beasts[id] = Mount.make(Stable.kind(id), knight, at)
		knight.get_parent().add_child(beasts[id])
	var m := beasts[id] as Mount
	m.global_position = knight.global_position
	m._goal = Vector2.INF
	m.appear(knight._saddle)


## Plays his clip here, only stepping in when it has drifted from his by more than a frame.
func _pose(anim: StringName, frame: int, speed: float) -> void:
	var s := knight.sprite
	if not s.sprite_frames.has_animation(anim):
		return
	var count := s.sprite_frames.get_frame_count(anim)
	if s.animation != anim:
		s.play(anim)
		s.set_frame_and_progress(frame, 0.0)
	else:
		var off := absi(s.frame - frame)
		if s.sprite_frames.get_animation_loop(anim):
			off = mini(off, count - off)
		if off > 1:
			s.play(anim)
			s.set_frame_and_progress(frame, 0.0)
	s.speed_scale = speed


func wear(look: Dictionary) -> void:
	knight.equipment.load_state(look.get("gear", {}))
	var held := SaveGame.resource(String(look.get("held", ""))) as ItemData
	var slot := knight.inventory.slots[0]
	slot.item = held
	slot.count = 1 if held else 0
	knight._refresh_held()


## He started an attack: its trail, effect, sounds and callout are played here from the clip's frames.
func attack(data: AttackData, weapon: ItemData, aim: Vector2, at: float = 0.0) -> void:
	knight.remote_attack(data, weapon, aim, at)


func blocked(toward: Vector2, power: float, share: float, broken: bool) -> void:
	var hand := knight.rig.get_node_or_null(^"HandL") as Node2D
	ShieldImpact.spawn(knight, hand.global_position if hand else knight.global_position + Vector2(0, -10), toward, power, share, broken)
	knight._play_sound(&"shield_break" if broken else &"shield_block")


func _on_frame() -> void:
	knight.remote_frame()


func _process(delta: float) -> void:
	if not _started:
		return
	knight.global_position = knight.global_position.lerp(_goal, 1.0 - exp(-16.0 * delta))
	if knight.is_dashing():
		_ghost_left -= delta
		if _ghost_left <= 0.0:
			_ghost_left = knight.dash_ghost_interval
			knight._leave_ghost()
	if _drawing != 0 and knight.sprite.frame != _drawn_frame: # the weapons change hands during the draw
		_drawn_frame = knight.sprite.frame
		knight._refresh_held()
	flash = maxf(flash - delta * 5.0, 0.0)
	_fade = move_toward(_fade, 0.0 if knight.is_knocked_out() else 1.0, delta * 1.5)
	knight.modulate = Color.WHITE.lerp(Color(2.0, 0.7, 0.7), flash)
	knight.modulate.a = _fade if knight.rest.kind != RestPose.Kind.LIE else 0.0
	if _label:
		_label.queue_redraw()


func _draw_label() -> void:
	if not knight.visible or Coop.busy or _fade < 0.3:
		return
	var text := String(info.get("name", ""))
	var w := FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
	var at := Vector2(-w / 2.0, -37).round()
	_label.draw_string_outline(FONT, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, 2, Color(0, 0, 0, 0.8))
	_label.draw_string(FONT, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, color())
	var me := get_tree().get_first_node_in_group(&"player") as Player
	if me and not me.talking and KnightDuels.now.phase == KnightDuels.Phase.NONE and HunterTalk.beside(me) == self:
		WorldHint.draw_key(_label, Vector2(0, -46))
	if health_share < 0.995:
		_label.draw_rect(Rect2(-11, -35, 22, 4), Color(0.05, 0.04, 0.03, 0.9))
		_label.draw_rect(Rect2(-10, -34, roundf(20.0 * health_share), 2), Color(0.78, 0.2, 0.16))
