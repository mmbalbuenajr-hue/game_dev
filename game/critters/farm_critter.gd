class_name FarmCritter
extends Critter
## The small ones of the farm (docs/critters.md), by CritterData.kind; FarmLife brings them and knows the places:
##   sparrow     - a flock sits and hops along fences and walls, comes down to spilled grain, and is up and gone together
##   field_mouse - out of the grain, across to the hay, nibbles, back again; the stalks stir where it runs
##   barn_owl    - sleeps on the barn's ridge by day; at night it watches, and drops on a mouse
##   bee         - from the hive to what is in flower and home again
##   ladybird    - crawls over leaves; flies when touched
##   snail       - out after rain; draws in when somebody comes near
##   grasshopper - springs out of the crop before his feet, twice or three times

var life: FarmLife
var seat: Dictionary = {} ## where it sits: {at, high, tile}
var carries: bool = false ## the owl: a mouse
var _hop: Tween
var _load: int = 0 # bees: flowers visited
var _prey_mouse: FarmCritter
var _next: float = 0.0


func _ready() -> void:
	super()
	_sprite.position.y = -roundf(height)
	_next = _rng.randf_range(0.6, 3.0)
	match data.kind:
		&"bee", &"grasshopper":
			modulate.a = 1.0
		&"barn_owl":
			_next = _rng.randf_range(8.0, 20.0)
			if phase_now(self) == &"day":
				_play(&"sleep")


func _process(delta: float) -> void:
	_time += delta
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(&"player") as Node2D
		if _player == null:
			return
	var far := _player.global_position.distance_to(global_position)
	if far > 640.0 * CameraZoom.wide():
		queue_free()
		return
	if state == State.LEAVE:
		return
	_next -= delta
	_sound_wait -= delta
	if _sound_wait <= 0.0 and data.idle_sound != &"" and far < 230.0:
		_sound_wait = _rng.randf_range(7.0, 20.0)
		if data.kind != &"barn_owl" or _dark():
			_play_sound(data.idle_sound)
	var fast := bool(_player.call(&"is_sprinting")) or bool(_player.call(&"is_dashing")) if _player is Player else false
	var startled_ := far < data.flee_radius * (1.7 if fast else 1.0) and not (_player is Player and (_player as Player).is_flying())
	match data.kind:
		&"sparrow":
			_sparrow(startled_)
		&"field_mouse":
			_mouse(delta, startled_)
		&"barn_owl":
			_owl(startled_)
		&"bee":
			_bee(delta)
		&"ladybird":
			_ladybird(delta, startled_)
		&"snail":
			_snail(delta, startled_)
	_sprite.position.y = -roundf(height)
	_shade()


func _shade() -> void:
	if _shadow:
		_shadow.visible = height < 50.0 and (state == State.HOP or state == State.FLEE or seat.is_empty()) and not (data.kind in [&"barn_owl", &"ladybird"] and state != State.HOP)


func _dark() -> bool:
	return phase_now(self) != &"day"


func startle_away(from: Vector2) -> void:
	if data.kind == &"sparrow":
		_burst(from)
	elif data.kind == &"field_mouse":
		_bolt()


## Off through the air in an arc: from where it is to `to`, `high` px up there. `then` when it has landed.
func fly_to(to: Vector2, high: float, speed: float, bow: float, clip: StringName, then: Callable) -> void:
	state = State.HOP
	if _hop:
		_hop.kill()
	var from := global_position
	var was := height
	_face(to.x - from.x)
	_play(clip)
	_hop = create_tween()
	_hop.tween_method(func(k: float) -> void:
		global_position = from.lerp(to, k)
		height = lerpf(was, high, k) + bow * 4.0 * k * (1.0 - k)
		_sprite.position.y = -roundf(height), 0.0, 1.0, maxf(from.distance_to(to) / speed, 0.12))
	_hop.tween_callback(func() -> void:
		state = State.IDLE
		home = to
		then.call())


# ---------------------------------------------------------------- sparrows

func _sparrow(startled_: bool) -> void:
	if startled_ and state != State.FLEE and height < 40.0:
		_burst(_player.global_position)
		return
	if state != State.IDLE or _next > 0.0:
		return
	if not _is_out() or life.stormy():
		_burst(global_position + Vector2(_rng.randf_range(-20, 20), 10))
		return
	var on_fence := not seat.is_empty()
	if on_fence and _rng.randf() < 0.62: # a hop or two along the rail
		var beside := life.perch_beside(seat, self)
		if beside.is_empty():
			_next = _rng.randf_range(0.8, 2.5)
			return
		seat = beside
		fly_to(beside["at"], beside["high"], 46.0, 4.0, &"move", _settle)
		return
	if on_fence or _rng.randf() < 0.18:
		var grain := life.grain_near(global_position, 190.0) if on_fence else Vector2.INF
		if grain != Vector2.INF:
			seat = {}
			fly_to(grain + Vector2(_rng.randf_range(-11, 11), _rng.randf_range(-6, 6)), 0.0, 85.0, 14.0, &"flee", _settle)
			return
		var up := life.perch_near(global_position, 170.0, _player.global_position, self)
		if not up.is_empty():
			seat = up
			fly_to(up["at"], up["high"], 85.0, 16.0, &"flee", _settle)
			return
	# on the ground: pecks, and hops on
	if _sprite.animation == &"peck" or on_fence:
		fly_to(global_position + Vector2(_rng.randf_range(-9, 9), _rng.randf_range(-5, 5)), height, 40.0, 3.0, &"move", _settle)
	else:
		_play(&"peck")
		_next = _rng.randf_range(1.2, 3.0)


func _settle() -> void:
	_play(&"idle" if height > 2.0 or _rng.randf() < 0.3 else &"peck")
	_next = _rng.randf_range(0.7, 2.8)


## Up and away; the whole flock with it.
func _burst(from: Vector2) -> void:
	if state == State.FLEE:
		return
	state = State.FLEE
	seat = {}
	if _hop:
		_hop.kill()
	if _rng.randf() < 0.5:
		_play_sound(data.flee_sound)
	_play_sound(&"wings_flap")
	for n in get_tree().get_nodes_in_group(&"farm_critter"):
		var mate := n as FarmCritter
		if mate != self and mate.data == data and mate.state != State.FLEE and mate.global_position.distance_to(global_position) < 80.0:
			get_tree().create_timer(_rng.randf_range(0.03, 0.28)).timeout.connect(func() -> void:
				if is_instance_valid(mate):
					mate._burst(from))
	var away := (global_position - from).normalized().rotated(_rng.randf_range(-0.7, 0.7))
	if absf(away.x) < 0.4:
		away.x = 0.4 * (1.0 if _rng.randf() < 0.5 else -1.0)
	var again := life.perch_near(global_position + away * 150.0, 110.0, _player.global_position, self) if not life.stormy() and _is_out() and _rng.randf() < 0.75 else {}
	if not again.is_empty() and (again["at"] as Vector2).distance_to(_player.global_position) > 90.0:
		seat = again
		fly_to(again["at"], again["high"], data.flee_speed, 26.0, &"flee", _settle)
		return
	fly_to(global_position + away * 230.0, 90.0, data.flee_speed, 6.0, &"flee", queue_free)
	state = State.FLEE
	create_tween().tween_property(self, ^"modulate:a", 0.0, 0.5).set_delay(1.5)


# ---------------------------------------------------------------- the mouse and the owl

## Sent on its way by FarmLife: from the field to the hay, or home.
func scurry(to: Vector2) -> void:
	_target = to
	state = State.MOVE
	_play(&"move")


func _mouse(delta: float, startled_: bool) -> void:
	if startled_ and state != State.FLEE:
		_bolt()
	match state:
		State.MOVE, State.FLEE:
			var speed := data.flee_speed if state == State.FLEE else data.move_speed
			_move_toward(_target, speed, delta)
			_sprite.speed_scale = 1.5 if state == State.FLEE else 1.0
			if global_position.distance_to(_target) < 2.0:
				if state == State.FLEE or _load >= 2 or life.hides(global_position):
					_vanish()
					return
				state = State.IDLE
				_load += 1
				_play(&"idle")
				_next = _rng.randf_range(1.6, 4.5)
			elif state == State.MOVE and _next <= 0.0: # stops dead, listens, runs on
				_next = _rng.randf_range(1.0, 2.4)
				if _rng.randf() < 0.35:
					state = State.IDLE
					_play(&"idle")
					_next = _rng.randf_range(0.4, 1.3)
					_load -= 1
		State.IDLE:
			if _next <= 0.0:
				_load += 1
				scurry(_target if global_position.distance_to(_target) > 4.0 else life.mouse_hole(global_position, 220.0, true))
	# half hidden while it is among the stalks
	var cover := TownField.now != null and TownField.now.crop_at(global_position) != ""
	_sprite.modulate.a = move_toward(_sprite.modulate.a, 0.35 if cover else 1.0, delta * 4.0)


func _bolt() -> void:
	state = State.FLEE
	_target = life.mouse_hole(global_position, 260.0, true)
	_play_sound(data.flee_sound)
	_play(&"move")


## The owl has it.
func taken() -> void:
	state = State.LEAVE
	_play_sound(&"mouse_squeak")
	queue_free()


func _owl(startled_: bool) -> void:
	if state != State.IDLE:
		return
	var night := _dark()
	_play(&"idle" if night or startled_ else &"sleep") # (it opens an eye for him)
	if not night or _next > 0.0:
		return
	_next = _rng.randf_range(9.0, 22.0)
	var mouse := life.mouse_for(global_position)
	if mouse:
		_strike(mouse)
	elif _rng.randf() < 0.35: # a round over the fields
		var at := global_position
		var high := height
		var there := life.over_fields()
		fly_to(there, 46.0, data.move_speed, 0.0, &"move", func() -> void:
			fly_to(at, high, data.move_speed, 6.0, &"move", _perch_again))


func _strike(mouse: FarmCritter) -> void:
	var at := global_position
	var high := height
	_prey_mouse = mouse
	fly_to(mouse.global_position, 3.0, data.move_speed * 1.6, 0.0, &"move", func() -> void:
		if is_instance_valid(_prey_mouse) and _prey_mouse.state != State.LEAVE and _prey_mouse.global_position.distance_to(global_position) < 34.0:
			global_position = _prey_mouse.global_position
			_prey_mouse.taken()
			carries = true
			queue_redraw()
		_prey_mouse = null
		fly_to(at, high, data.move_speed, 14.0, &"move", _perch_again))


func _perch_again() -> void:
	carries = false
	queue_redraw()
	_play(&"idle")
	_next = _rng.randf_range(14.0, 30.0)


func _draw() -> void:
	if carries: # what hangs from its claws
		draw_rect(Rect2(-2, -roundf(height) + 1, 4, 2), Color("5c4230"))
		draw_rect(Rect2(2, -roundf(height) + 2, 2, 1), Color("8c5a52"))


# ---------------------------------------------------------------- bees, ladybirds, snails, grasshoppers

func _bee(delta: float) -> void:
	if carries and state != State.HOP:
		queue_redraw()
	match state:
		State.IDLE: # at a flower
			height = maxf(height + sin(_time * 5.0 + _phase) * 6.0 * delta, 3.0)
			_play(&"idle" if fmod(_time + _phase, 2.0) < 1.2 else &"move")
			if _next > 0.0:
				return
			_load += 1
			var home_now := _load > 4 or life.raining() or not _is_out()
			var to := life.hive() if home_now else life.blossom(global_position, 130.0)
			if to.is_empty():
				to = life.hive()
			if to.is_empty():
				_vanish()
				return
			_target = to["at"]
			_dug = float(to["high"])
			_prey = null
			_resting = home_now or to == life.hive()
			state = State.MOVE
			_play(&"move")
		State.MOVE:
			var step := _target - global_position
			var side := step.orthogonal().normalized() * (sin(_time * 4.3 + _phase) * 0.75 + sin(_time * 9.1) * 0.3)
			_face(step.x)
			global_position += (step.normalized() + side * clampf(step.length() / 26.0, 0.0, 1.0)) * data.move_speed * delta
			height = lerpf(height, _dug + 5.0 + sin(_time * 6.0 + _phase) * 2.5, delta * 2.2)
			if step.length() < 3.0:
				if _resting:
					_vanish()
					return
				state = State.IDLE
				height = _dug
				_next = _rng.randf_range(1.6, 4.0)


func _ladybird(delta: float, startled_: bool) -> void:
	if startled_ and state != State.HOP:
		var to := life.leaf(global_position, 90.0)
		if to == Vector2.INF:
			_vanish()
			return
		fly_to(to, height, data.flee_speed, 12.0, &"flee", func() -> void: _next = 1.0)
		return
	if state == State.IDLE and _next <= 0.0:
		_target = home + Vector2(_rng.randf_range(-6, 6), 0)
		_dug = clampf(height + _rng.randf_range(-3, 3), 2.0, 8.0)
		state = State.MOVE
		_play(&"move")
	elif state == State.MOVE:
		_move_toward(_target, data.move_speed, delta)
		height = move_toward(height, _dug, delta * 1.5)
		if global_position.distance_to(_target) < 0.5:
			state = State.IDLE
			_play(&"idle")
			_next = _rng.randf_range(1.0, 4.0)


func _snail(delta: float, startled_: bool) -> void:
	if startled_:
		_play(&"hide")
		_next = _rng.randf_range(2.5, 5.0)
		state = State.IDLE
		return
	if state == State.IDLE:
		if _next > 0.0:
			return
		if life.dry():
			_vanish()
			return
		_target = home + Vector2(_rng.randf_range(-16, 16), _rng.randf_range(-4, 4))
		_next = _rng.randf_range(8.0, 20.0)
		state = State.MOVE
		_play(&"move")
	else:
		_move_toward(_target, data.move_speed, delta)
		if global_position.distance_to(_target) < 0.5 or _next <= 0.0:
			state = State.IDLE
			_play(&"idle")
			_next = _rng.randf_range(2.0, 6.0)


## Away from `from` in two or three springs, then lost in the stalks.
func spring(from: Vector2, more: int = -1) -> void:
	if more < 0:
		more = _rng.randi_range(1, 2)
	var away := (global_position - from).normalized().rotated(_rng.randf_range(-0.8, 0.8))
	if away == Vector2.ZERO:
		away = Vector2.RIGHT.rotated(_rng.randf() * TAU)
	fly_to(global_position + away * _rng.randf_range(20.0, 38.0), 1.0, data.flee_speed, _rng.randf_range(9.0, 15.0), &"move", func() -> void:
		_play(&"idle")
		if more <= 0:
			create_tween().tween_property(self, ^"modulate:a", 0.0, 0.8).set_delay(_rng.randf_range(0.6, 2.5)).finished.connect(queue_free)
			return
		get_tree().create_timer(_rng.randf_range(0.15, 0.6)).timeout.connect(func() -> void:
			if is_instance_valid(self):
				spring(from, more - 1)))
