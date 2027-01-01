class_name WildBeast
extends Node2D
## A red deer, a hind or a fox of the forest (docs/critters.md "Of the forest"): it grazes, goes on, lifts its head when somebody is near, and bounds away long before he
## is there. Painted pictures on the mounts' skeleton (WildRig), on the goblins' stage. Nobody hunts it. Each player sees his own. Made by LandLife; group wild_beast.

enum State {REST, WALK, ALERT, FLEE}

var body: String = "stag"
var leader: WildBeast ## hinds keep near the stag
var state: State = State.REST
var velocity := Vector2.ZERO

var _rig: GoblinRig
var _look: GoblinLook
var _sprite := Sprite2D.new()
var _way: String = "east"
var _clip: String = "graze"
var _t: float = 0.0
var _left: float = 2.0
var _to := Vector2.ZERO
var _since: float = 0.0
var _gone: float = 0.0
var _steps: float = 0.0


static func make(body_: String, at: Vector2) -> WildBeast:
	var b := WildBeast.new()
	b.body = body_
	b.position = at
	return b


func _ready() -> void:
	name = "Wild%s" % body.capitalize()
	add_to_group(&"wild_beast")
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	GoblinMoves.prepare()
	_look = GoblinLook.new()
	_look.body = body
	_look.stance = body
	_look.size = randf_range(0.94, 1.06)
	_look.seed_ = randi() % 9999
	_look.tone = Color(randf_range(0.9, 1.05), randf_range(0.92, 1.0), randf_range(0.9, 1.0))
	_sprite.centered = false
	add_child(_sprite)
	modulate.a = 0.0
	create_tween().tween_property(self, ^"modulate:a", 1.0, 0.8)
	tree_exiting.connect(_leave)
	_rest()


func _leave() -> void:
	if _rig and is_instance_valid(_rig):
		var stage := get_tree().get_first_node_in_group(&"goblin_stage") as GoblinStage
		if stage:
			stage.leave(_rig)
	_rig = null


func _rest() -> void:
	state = State.REST
	_left = randf_range(4.0, 12.0) if body != "fox" else randf_range(1.5, 4.0)
	velocity = Vector2.ZERO


func _go_on() -> void:
	state = State.WALK
	var from := leader.global_position if leader and is_instance_valid(leader) else global_position
	for i in 8:
		_to = from + Vector2.from_angle(randf() * TAU) * randf_range(20.0, 70.0 if leader else 120.0)
		if _free(_to):
			break
	_left = 14.0


func _free(at: Vector2) -> bool:
	var q := PhysicsPointQueryParameters2D.new()
	q.position = at
	q.collision_mask = WaterRules.SOLID
	return get_world_2d().direct_space_state.intersect_point(q, 1).is_empty()


## Off it goes, and those with it.
func startle(from: Vector2, pass_on: bool = true) -> void:
	if state == State.FLEE:
		return
	state = State.FLEE
	_to = (global_position - from).normalized().rotated(randf_range(-0.35, 0.35))
	_left = randf_range(5.0, 7.0)
	if pass_on:
		for n in get_tree().get_nodes_in_group(&"wild_beast"):
			var b := n as WildBeast
			if b != self and b.body != "fox" and body != "fox" and b.global_position.distance_to(global_position) < 200.0:
				get_tree().create_timer(randf_range(0.05, 0.35), false).timeout.connect(func() -> void:
					if is_instance_valid(b):
						b.startle(from, false))
		if body == "stag":
			Sfx.play(self, &"stag_bell", global_position, -7.0, 1.0, 460.0)


func _process(delta: float) -> void:
	_since += delta
	var near: Player = null
	var d := INF
	for p in Coop.players(get_tree()):
		if not p.is_flying() and p.global_position.distance_to(global_position) < d:
			d = p.global_position.distance_to(global_position)
			near = p
	if near == null or d > 760.0 * CameraZoom.wide():
		_gone += delta
		if _gone > 2.0:
			queue_free()
		return
	_gone = 0.0
	var loud := 1.5 if near.is_sprinting() or near.is_dashing() or near.is_riding() else 1.0
	var bolts := (86.0 if body != "fox" else 72.0) * loud
	if state != State.FLEE:
		if d < bolts:
			startle(near.global_position)
		elif d < bolts * 1.9 and state != State.ALERT:
			state = State.ALERT
			_left = randf_range(1.6, 3.4)
			velocity = Vector2.ZERO
			_turn(near.global_position - global_position)
		elif _since > 0.5:
			_since = 0.0
			for m in Monster.awake(): # and from monsters
				if is_instance_valid(m) and m.global_position.distance_to(global_position) < 80.0:
					startle(m.global_position)
					break
	_left -= delta
	match state:
		State.REST:
			if _left <= 0.0:
				_go_on()
		State.ALERT:
			if _left <= 0.0:
				_go_on() if randf() < 0.5 else _rest()
		State.WALK:
			var to := _to - global_position
			if to.length() < 6.0 or _left <= 0.0:
				_rest()
			else:
				_move(to.normalized() * (17.0 if body != "fox" else 30.0), delta)
		State.FLEE:
			_move(_to * (150.0 if body != "fox" else 125.0), delta)
			if _left <= 0.0:
				queue_free() if d > 330.0 * CameraZoom.wide() else _rest()
	_show(delta)


func _move(want: Vector2, delta: float) -> void:
	velocity = velocity.lerp(want, 1.0 - exp(-5.0 * delta))
	var ahead := global_position + velocity.normalized() * 15.0
	if not _free(ahead): # round whatever stands there
		for turn: float in [0.7, -0.7, 1.4, -1.4]:
			if _free(global_position + velocity.normalized().rotated(turn) * 17.0):
				velocity = velocity.rotated(turn * minf(delta * 9.0, 1.0))
				if state == State.FLEE:
					_to = velocity.normalized()
				break
	global_position += velocity * delta
	_turn(velocity)


func _turn(way: Vector2) -> void:
	if way.length() > 1.0:
		_way = GoblinMoves.side(way, _way)


func _show(delta: float) -> void:
	var seen := Rect2(Vector2.ZERO, get_viewport_rect().size).grow(70.0).has_point(get_global_transform_with_canvas().origin)
	if not seen:
		_leave()
		_sprite.visible = false
		return
	if _rig == null:
		_rig = GoblinStage.of(get_tree()).claim(body == "stag", body)
		if _rig == null:
			return
		_rig.wear(_look)
		_sprite.texture = GoblinStage.of(get_tree()).picture(_rig)
		_sprite.offset = -_rig.feet()
		_sprite.visible = true
	var v := velocity.length()
	var clip := "run" if v > 60.0 else "walk" if v > 4.0 else "alert" if state == State.ALERT or body == "fox" else "graze"
	if body == "fox" and clip == "alert":
		clip = "idle"
	if clip != _clip:
		_clip = clip
		_t = 0.0
	var c := GoblinMoves.clip(body, clip)
	_t += v * delta / (c.carries * _look.size) * c.long if c.carries > 0.0 else delta
	_steps += delta
	if _steps < (0.016 if v > 60.0 else 0.033):
		return
	_rig.clip = clip
	_rig.time = _t
	_rig.facing = _way
	_rig.pose_now(_steps)
	_steps = 0.0
	GoblinStage.of(get_tree()).touch()
	queue_redraw()


func _draw() -> void: # its shadow
	var w := 15.0 if body != "fox" else 8.0
	var pts := PackedVector2Array()
	for i in 14:
		var a := TAU * i / 14.0
		pts.append(Vector2(cos(a) * w * (1.0 if _way not in ["south", "north"] else 0.55), sin(a) * w * 0.26))
	draw_colored_polygon(pts, Color(0, 0, 0, 0.26))
