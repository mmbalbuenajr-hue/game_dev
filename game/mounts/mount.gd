class_name Mount
extends CharacterBody2D
## An animal to ride (MountData; docs/mounts.md). Every player has one of his own; it lives by the town's stable
## (Stable) and stays where he leaves it. Group `mount` is this player's, `mounts` everyone's.
##
## F beside it: up. WASD rides, Shift gallops on the animal's own stamina (the stamina orb shows it meanwhile). F: down
## again (at a gate F opens the gate). Drawing his weapons he jumps off. A hard blow throws him, and the horse shies.
## It won't go into houses, up stairs or into water. H (`whistle`): it comes running from wherever it is.
##
## Drawing: the animal on a holder sorted just behind the rider, its head and neck (`_front`) just before him. He sits
## at the saddle's place in each frame (data/mounts/horse_sheet.json) through Player.sit_at.
## In co-op each player's own PC moves his mount and tells the others (`tell_state`, `follow`).

signal mounted
signal dismounted

enum Mind { STAND, STROLL, COME, SHY }

const VIEW := {&"south": 0, &"south_east": 1, &"east": 2, &"north_east": 3, &"north": 4, &"north_west": 3, &"west": 2, &"south_west": 1}
const LEFT: Array[StringName] = [&"north_west", &"west", &"south_west"]
const CLIPS: Array[StringName] = [&"idle", &"walk", &"gallop"]
const SPLAY := {&"south": 3.0, &"north": 3.0}
## The frames in which hooves come down.
const FALLS := {&"walk": [1, 3, 5, 7], &"gallop": [2, 4, 5]}
const HIP := 8.0 ## from his feet up to his seat

var data: MountData
var owner_knight: Player
var rider: Player
var remote: bool = false
var facing: StringName = &"east"
var clip: StringName = &"idle"
var frame: int = 0
var stamina: float = 100.0
var spent: bool = false
var mind: Mind = Mind.STAND
var home := Vector2.INF ## its place at the stable

var _phase: float = 0.0
var _sheet: Dictionary
var _art: Dictionary = {}
var _back: Sprite2D
var _front: Sprite2D
var _hint: Node2D
var _near: bool = false
var _mind_left: float = 2.0
var _to := Vector2.ZERO
var _stuck: float = 0.0
var _whistled: float = 0.0
var _goal := Vector2.INF
var _home_node: Home
var _grass: TallGrass
var _prints: Footprints


static func make(kind: MountData, knight: Player, at: Vector2) -> Mount:
	var m := Mount.new()
	m.data = kind
	m.owner_knight = knight
	m.remote = knight.remote
	m.home = at
	m.position = at
	m.stamina = kind.max_stamina
	m.name = "Mount%d" % knight.remote_peer if knight.remote else "Mount"
	return m


func _ready() -> void:
	add_to_group(&"mounts")
	if not remote:
		add_to_group(&"mount")
		add_to_group(&"map_icon")
		set_meta(&"map_icon", "horse")
	collision_layer = 0
	collision_mask = 1
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	var foot := CollisionShape2D.new()
	var round_ := CircleShape2D.new()
	round_.radius = 5.0
	foot.shape = round_
	add_child(foot)
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF if remote else Node.PHYSICS_INTERPOLATION_MODE_ON
	_sheet = JSON.parse_string(FileAccess.get_file_as_string(data.sheet))
	for c in CLIPS:
		_art[c] = [load("%s/%s.png" % [data.art, c]), load("%s/%s_front.png" % [data.art, c])]
	y_sort_enabled = true
	_back = _layer("Back", -1.0)
	_front = _layer("Front", 1.0)
	_front.visible = false
	_hint = WorldHint.attach(self, _draw_hint)
	_home_node = get_tree().get_first_node_in_group(&"home") as Home
	_grass = get_tree().get_first_node_in_group(&"tall_grass") as TallGrass
	_prints = get_tree().get_first_node_in_group(&"footprints") as Footprints
	_show()


func _layer(called: String, sort: float) -> Sprite2D:
	var holder := Node2D.new()
	holder.name = called
	holder.position.y = sort
	add_child(holder)
	if sort < 0.0:
		var shadow := Node2D.new()
		shadow.name = "Shadow"
		shadow.position.y = -sort
		shadow.draw.connect(func() -> void:
			var wide := 11.0 if facing in [&"south", &"north"] else 18.0
			shadow.draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.36))
			shadow.draw_circle(Vector2.ZERO, wide, Color(0, 0, 0, 0.28)))
		holder.add_child(shadow)
	var s := Sprite2D.new()
	s.centered = false
	s.region_enabled = true
	s.position.y = -sort
	holder.add_child(s)
	return s


# ---------------------------------------------------------------- up and down

func is_near(p: Player) -> bool:
	return p.global_position.distance_to(global_position) <= data.reach


func why_not(p: Player) -> String:
	if rider != null or p.mount != null or p.in_boat() or p.on_boards or p.is_resting() or p.is_knocked_out() or p.fishing_lock or p.is_using():
		return "BUSY"
	return ""


func take_up(p: Player) -> bool:
	if why_not(p) != "":
		return false
	p.set_combat_stance(false, false)
	rider = p
	p.mount = self
	mind = Mind.STAND
	velocity = Vector2.ZERO
	p.velocity = Vector2.ZERO
	p.global_position = global_position
	p.facing = facing
	p.reset_physics_interpolation()
	p.snap_camera()
	_seat_him()
	p.refresh_held()
	p.play_sound(&"grass_rustle")
	mounted.emit()
	_look()
	return true


## Down on the ground beside it.
func set_down() -> bool:
	if rider == null:
		return false
	var p := rider
	_let_go()
	p.global_position = _beside(p)
	p.reset_physics_interpolation()
	p.snap_camera()
	p.play_sound(&"grass_rustle")
	return true


func _let_go() -> void:
	var p := rider
	rider = null
	if p:
		p.mount = null
		p.velocity = Vector2.ZERO
		p.sit_at(Vector2.INF)
		p.refresh_held()
		p.reset_idle_timer()
	velocity = Vector2.ZERO
	_mind(Mind.STAND, 4.0)
	_front.visible = false
	dismounted.emit()
	_look()


## A hard blow: he lands beside it and the horse shies away from whatever struck.
func throw_off(from: Vector2) -> void:
	set_down()
	owner_knight.play_sound(data.call_sound)
	_to = global_position + (global_position - from).normalized() * 130.0
	_mind(Mind.SHY, 1.1)


## He was knocked out in the saddle: it makes its own way home.
func lose_rider() -> void:
	if rider:
		_let_go()
	global_position = home
	facing = &"east"
	reset_physics_interpolation()


## A free spot beside it, rather to its left.
func _beside(p: Player) -> Vector2:
	var ahead := Player.facing_vector(facing)
	var query := PhysicsPointQueryParameters2D.new()
	query.collision_mask = 1
	for turn: float in [-90.0, 90.0, -135.0, 135.0, 180.0, 0.0]:
		var to := ahead.rotated(deg_to_rad(turn))
		var at := (p.global_position + Vector2(to.x * 17.0, to.y * 11.0)).round()
		var free := true
		for o: Vector2 in [Vector2.ZERO, Vector2(-5, 0), Vector2(5, 0), Vector2(0, -4), Vector2(0, 3)]:
			query.position = at + o
			free = free and get_world_2d().direct_space_state.intersect_point(query, 1).is_empty()
		if free:
			return at
	return p.global_position


# ---------------------------------------------------------------- ridden

## One physics step with him in the saddle: how fast they go. Player moves himself by it and then calls `keep_up`.
func ride(input: Vector2, hurry: bool, delta: float) -> Vector2:
	var going := input != Vector2.ZERO
	if spent and stamina >= data.fresh_again:
		spent = false
	var gallop := going and hurry and not spent and stamina > 0.0
	if gallop:
		stamina = maxf(stamina - data.gallop_cost * delta, 0.0)
		if stamina <= 0.0:
			spent = true
			rider.play_sound(data.rest_sound)
	else:
		_rest(delta)
	if going:
		var top := (data.gallop_speed if gallop else data.trot_speed) * _footing()
		velocity = velocity.move_toward(input.normalized() * top, (data.acceleration if velocity.length() <= top + 4.0 else data.braking) * delta)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, data.braking * delta)
	if _forbidden(rider.global_position + Vector2(velocity.x * delta + signf(velocity.x) * 7.0, 0)):
		velocity.x = 0.0
	if _forbidden(rider.global_position + Vector2(0, velocity.y * delta + signf(velocity.y) * 6.0)):
		velocity.y = 0.0
	if velocity.length() > 14.0:
		facing = Player.facing_from(velocity)
	return velocity


## Not into houses.
func _forbidden(at: Vector2) -> bool:
	if _home_node == null:
		return false
	var t := Home.tile_at(at)
	return _home_node.wall_at(t) == &"door" or _home_node.is_indoor(t)


func _footing() -> float:
	return 1.0 if _grass == null or not _grass.is_grass(global_position) else data.in_grass


func _rest(delta: float) -> void:
	stamina = minf(stamina + data.recovery * delta, data.max_stamina)


## The rider has moved: under him again.
func keep_up(went: Vector2, delta: float) -> void:
	velocity = went # (what a wall left of it)
	global_position = rider.global_position
	_step_on(delta)
	_seat_him()


func _seat_him() -> void:
	rider.facing = facing
	rider.sit_at(seat() + Vector2(0, HIP), float(SPLAY.get(facing, 0.0)))
	_front.visible = true


## The saddle from the middle of its hooves, in the frame it is in.
func seat() -> Vector2:
	var s: Array = _sheet["clips"][String(clip)]["seat"][_sheet["views"][VIEW[facing]]][frame]
	return Vector2(-float(s[0]) if facing in LEFT else float(s[0]), float(s[1]))


# ---------------------------------------------------------------- on its own

func _mind(what: Mind, seconds: float) -> void:
	mind = what
	_mind_left = seconds
	_stuck = 0.0


func _physics_process(delta: float) -> void:
	if remote or rider:
		return
	_rest(delta)
	_whistled = maxf(_whistled - delta, 0.0)
	_mind_left -= delta
	var want := Vector2.ZERO
	match mind:
		Mind.STAND:
			if _mind_left <= 0.0:
				_mind(Mind.STROLL, randf_range(0.7, 1.6))
				var spot := home if global_position.distance_to(home) < 90.0 else global_position
				_to = spot + Vector2(randf_range(-26, 26), randf_range(-4, 12))
				if randf() < 0.25:
					owner_knight.play_sound(data.rest_sound) if is_near(owner_knight) else null
		Mind.STROLL:
			want = (_to - global_position).limit_length(1.0) * 34.0
			if _mind_left <= 0.0 or global_position.distance_to(_to) < 4.0:
				_mind(Mind.STAND, randf_range(5.0, 14.0))
		Mind.SHY:
			want = (_to - global_position).limit_length(1.0) * data.gallop_speed * 0.8
			if _mind_left <= 0.0 or global_position.distance_to(_to) < 8.0:
				_mind(Mind.STAND, 8.0)
		Mind.COME:
			var away := owner_knight.global_position - global_position
			if away.length() < 24.0 or owner_knight.is_knocked_out():
				_mind(Mind.STAND, 12.0)
			else:
				want = away.normalized() * (data.gallop_speed if away.length() > 90.0 else data.trot_speed)
				if velocity.length() < 25.0:
					_stuck += delta
					if _stuck > 0.9: # something is in the way: round it, out of sight
						_come_in()
				else:
					_stuck = 0.0
	velocity = velocity.move_toward(want, (data.acceleration if want != Vector2.ZERO else data.braking) * 1.4 * delta)
	if mind != Mind.COME and _forbidden(global_position + velocity * delta * 4.0):
		velocity = Vector2.ZERO
	if velocity != Vector2.ZERO:
		move_and_slide()
	if velocity.length() > 8.0:
		facing = Player.facing_from(velocity)
	_step_on(delta)


## He whistles. False when it can't come to him.
func whistle() -> bool:
	if rider or _whistled > 0.0 or owner_knight.in_boat() or owner_knight.is_knocked_out():
		return false
	_whistled = 1.2
	owner_knight.play_sound(&"whistle")
	if owner_knight.on_boards or _forbidden(owner_knight.global_position):
		SpeechBubble.say(owner_knight, "NOT IN HERE", 40.0, 1.4)
		return false
	if is_near(owner_knight):
		return true
	_mind(Mind.COME, 60.0)
	if global_position.distance_to(owner_knight.global_position) > data.hears or not _open(global_position, owner_knight.global_position):
		_come_in()
	var neigh := AudioStreamPlayer2D.new()
	neigh.stream = load("res://assets/audio/sfx/%s.tres" % data.call_sound)
	neigh.bus = &"SFX"
	neigh.max_distance = 900.0
	neigh.finished.connect(neigh.queue_free)
	add_child(neigh)
	neigh.play()
	return true


## To a spot he has a clear line to: just out of his sight if there is one, else as far off as may be.
func _come_in() -> void:
	_stuck = 0.0
	var him := owner_knight.global_position
	var out := get_viewport().get_canvas_transform().affine_inverse() * get_viewport_rect()
	var far := out.size.length() / 2.0 + 30.0
	for share: float in [1.0, 0.75, 0.5, 0.3, 0.18, 0.1]:
		var start := randf() * TAU
		for k in 16:
			var to := Vector2.RIGHT.rotated(start + k * TAU / 16.0)
			var at := him + Vector2(to.x, to.y * (0.7 if share == 1.0 else 1.0)) * far * share
			if _open(at, him) and not _forbidden(at):
				global_position = at
				velocity = Vector2.ZERO
				facing = Player.facing_from(him - at)
				reset_physics_interpolation()
				return
	global_position = _beside(owner_knight)
	reset_physics_interpolation()


## Nothing solid there, and nothing between there and him.
func _open(at: Vector2, him: Vector2) -> bool:
	var space := get_world_2d().direct_space_state
	var shape := PhysicsShapeQueryParameters2D.new()
	var round_ := CircleShape2D.new()
	round_.radius = 6.0
	shape.shape = round_
	shape.collision_mask = 1
	shape.transform = Transform2D(0.0, at)
	if not space.intersect_shape(shape, 1).is_empty():
		return false
	shape.motion = him - at
	return space.cast_motion(shape)[0] >= 1.0


# ---------------------------------------------------------------- its steps

func _step_on(delta: float) -> void:
	var speed := velocity.length()
	var now: StringName = &"idle" if speed < 8.0 else (&"gallop" if speed > (data.trot_speed + data.gallop_speed) / 2.0 else &"walk")
	if now != clip:
		clip = now
		_phase = 0.0
	var count := int(_sheet["clips"][String(clip)]["frames"])
	_phase = fposmod(_phase + delta * (4.5 if clip == &"idle" else (3.0 + speed / 11.0 if clip == &"walk" else speed / 14.5)), count)
	if int(_phase) != frame:
		frame = int(_phase)
		_on_frame()
	_show()


func _on_frame() -> void:
	if remote or not frame in FALLS.get(clip, []):
		return
	if _prints:
		var side := Vector2(-velocity.y, velocity.x).normalized() * (3.0 if frame % 4 == 1 else -3.0)
		_prints.stamp(global_position + side, posmod(roundi(velocity.angle() / (PI / 4.0)), 8), 2)
	var him := rider if rider else owner_knight
	if rider or is_near(owner_knight) or global_position.distance_to(owner_knight.global_position) < 200.0:
		him.play_sound(data.hoof_sound)
	if clip == &"gallop" and rider and frame == 4:
		rider._kick_dust(5, 0.5)


func _show() -> void:
	var cell := int(_sheet["cell"])
	var foot := Vector2(_sheet["foot"][0], _sheet["foot"][1])
	var flip := facing in LEFT
	var region := Rect2(frame * cell, int(VIEW[facing]) * cell, cell, cell)
	for i in 2:
		var s := _back if i == 0 else _front
		s.texture = _art[clip][i]
		s.region_rect = region
		s.flip_h = flip
		s.offset = Vector2(-(cell - 1 - foot.x) if flip else -foot.x, -foot.y)
	(_back.get_parent().get_child(0) as Node2D).queue_redraw()


func _process(delta: float) -> void:
	if remote:
		if not is_instance_valid(owner_knight):
			queue_free()
			return
		if rider:
			global_position = rider.global_position
			_seat_him()
		elif _goal != Vector2.INF:
			global_position = global_position.lerp(_goal, 1.0 - exp(-14.0 * delta)) if global_position.distance_to(_goal) < 90.0 else _goal
		_show()
		return
	_look()


func _look() -> void:
	var near := rider == null and owner_knight.mount == null and is_near(owner_knight) and why_not(owner_knight) == "" and not owner_knight.combat_stance
	if near != _near:
		_near = near
		_hint.queue_redraw()


func _draw_hint() -> void:
	if _near:
		WorldHint.draw_key(_hint, Vector2(0, -52))


# ---------------------------------------------------------------- co-op and saving

func tell_state() -> Array:
	return [global_position.round(), facing, CLIPS.find(clip), frame, rider != null]


func follow(state: Array) -> void:
	facing = state[1]
	clip = CLIPS[state[2]]
	frame = state[3]
	if bool(state[4]) != (rider != null):
		if state[4]:
			rider = owner_knight
			rider.mount = self
		else:
			rider.mount = null
			rider.sit_at(Vector2.INF)
			rider = null
			_front.visible = false
		owner_knight.refresh_held()
	if _goal == Vector2.INF:
		global_position = state[0]
	_goal = state[0]


func save_state() -> Dictionary:
	return {"position": global_position, "stamina": stamina, "facing": facing}


func load_state(state: Dictionary) -> void:
	if rider:
		_let_go()
	global_position = state.get("position", home)
	stamina = float(state.get("stamina", data.max_stamina))
	facing = state.get("facing", &"east")
	reset_physics_interpolation()
