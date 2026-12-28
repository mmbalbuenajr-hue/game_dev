class_name WaterBird
extends Critter
## The birds of the rivers and ponds (docs/rivers.md, "Alive"), by CritterData.kind:
##   duck       - swims up or down the stream with its family behind it, feeds tail up; swims off when he comes, flies when he is close
##   heron      - comes down in the shallows, stands, stalks, stabs at fish; flies long before he is near
##   kingfisher - sits on a rock, a log or a reed by the water, dives for fish and comes back with it

enum Doing { SIT, GO, STRIKE, COME, AWAY }

var doing: Doing = Doing.SIT
var leader: WaterBird ## a duck's: whom it follows
var place: int = 4 ## how far back in its wake (steps of 4 px)
var caught: int = 0
var _rivers: Rivers
var _speed := Vector2.ZERO
var _look := Vector2.RIGHT
var _stay: float = 60.0
var _next: float = 6.0
var _sits: Dictionary = {}
var _trail: PackedVector2Array = PackedVector2Array() # where it has swum: the family follows
var _dipping: float = 0.0
var _busy: Tween


func _ready() -> void:
	super()
	_rivers = Rivers.of(get_tree())
	_sprite.flip_h = false
	_stay = _rng.randf_range(45.0, 110.0)
	_next = _rng.randf_range(3.0, 8.0)
	_timer = _rng.randf_range(1.0, 4.0)
	_sprite.animation_finished.connect(_clip_done)


func _flow() -> Vector2:
	return _rivers.flow_at(global_position) if _rivers else Vector2.ZERO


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
	_idle_sounds(delta, far)
	var startle := data.flee_radius * (1.6 if _player.has_method(&"is_sprinting") and (_player.call(&"is_sprinting") or _player.call(&"is_dashing")) else 1.0)
	match data.kind:
		&"duck":
			_duck(delta, far, startle)
		&"heron":
			_heron(delta, far < startle)
		&"kingfisher":
			_kingfisher(delta, far < startle)
	_sprite.position.y = -roundf(height)


# ---------------------------------------------------------------- flying

## Off it goes, away from `from`.
func startle_away(from: Vector2) -> void:
	if doing == Doing.AWAY or state == State.LEAVE:
		return
	doing = Doing.AWAY
	if _busy:
		_busy.kill()
	visible = true
	_flee_dir = (global_position - from).normalized().rotated(_rng.randf_range(-0.4, 0.4))
	if absf(_flee_dir.x) < 0.45: # (it is drawn from the side)
		_flee_dir = Vector2(0.6 * (1.0 if _flee_dir.x >= 0.0 else -1.0), _flee_dir.y).normalized()
	_timer = 0.0
	startled.emit()
	if data.flee_sound != &"":
		_play_sound(data.flee_sound)
	_play_sound(&"wings_flap")
	if _in_water(global_position) and height < 3.0:
		Wading.spray(get_parent(), position, 0.45)
		_ring(16.0)
	_play(&"flee", 1.3)


func _fly_off(delta: float) -> void:
	_timer += delta
	_speed = _speed.move_toward(_flee_dir * data.flee_speed, data.flee_speed * 2.5 * delta)
	global_position += _speed * delta
	if data.kind == &"kingfisher": # low and straight over the water
		height = lerpf(height, 12.0, delta * 3.0)
	else:
		height = minf(height + 40.0 * delta * minf(_timer * 2.0, 1.0), 110.0)
	_sprite.flip_h = _flee_dir.x < 0.0
	if _timer > 2.6:
		_vanish()


## In from the side to `spot`, `high` px up.
func fly_in(spot: Vector2, _high: float = 0.0) -> void:
	doing = Doing.COME
	_target = spot
	home = spot
	var side := -1.0 if _rng.randf() < 0.5 else 1.0
	var from := spot + Vector2(side * 380.0, _rng.randf_range(-90.0, 60.0))
	var top := 100.0 if data.kind == &"heron" else 24.0
	var end: float = _sits.get("high", 0.0)
	global_position = from
	height = top
	_play(&"flee")
	_sprite.flip_h = side > 0.0
	if _busy:
		_busy.kill()
	_busy = create_tween()
	_busy.tween_method(func(k: float) -> void:
		global_position = from.lerp(spot, k)
		height = lerpf(top, end, smoothstep(0.45, 1.0, k)), 0.0, 1.0, 380.0 / data.flee_speed)
	_busy.tween_callback(func() -> void:
		doing = Doing.SIT
		_timer = _rng.randf_range(2.0, 4.0)
		_play(&"idle")
		if data.kind == &"heron":
			_play_sound(&"wings_flap")
			_ring(16.0))


# ---------------------------------------------------------------- ducks

func _duck(delta: float, far: float, startle: float) -> void:
	if doing == Doing.AWAY:
		if data.id == &"duckling":
			_dive_away()
		else:
			_fly_off(delta)
		return
	var chief := leader if leader and is_instance_valid(leader) else null
	if far < startle * 0.55 or (chief and chief.doing == Doing.AWAY and _rng.randf() < delta * 6.0):
		startle_away(_player.global_position)
		return
	var flow := _flow()
	var want := flow * 0.35 # it lets itself drift
	var quick := data.move_speed
	if far < startle: # off, but no need to fly yet
		quick = data.move_speed * 2.4
		_dipping = 0.0
		want = (global_position - _player.global_position).normalized() * quick
		if chief == null and _sound_wait > 1.5:
			_sound_wait = 0.4
	elif chief:
		var spot := chief.behind(place)
		var gap := spot - global_position
		if gap.length() > 5.0:
			want = gap.normalized() * clampf(gap.length() * 1.6, 4.0, quick * 1.9)
	elif doing == Doing.GO:
		want = (_target - global_position).normalized() * quick
		if global_position.distance_to(_target) < 6.0 or _timer <= 0.0:
			doing = Doing.SIT
			_timer = _rng.randf_range(data.idle_time.x, data.idle_time.y)
	elif _timer <= 0.0:
		_target = _along()
		doing = Doing.GO
		_timer = 12.0
	_timer -= delta
	if _dipping > 0.0:
		_dipping -= delta
		want = flow * 0.15
	elif data.frames.has_animation(&"dip") and doing == Doing.SIT and far > startle * 1.3 and _rng.randf() < delta * 0.16:
		_dipping = _rng.randf_range(1.6, 3.4)
		_ring(12.0)
	_speed = _speed.lerp(want, 1.0 - exp(-2.6 * delta))
	_paddle(delta)
	_show_duck()
	if _trail.is_empty() or _trail[-1].distance_to(global_position) > 4.0:
		_trail.append(global_position)
		if _trail.size() > 48:
			_trail.remove_at(0)
	if _rivers:
		var by := flow - _speed
		if by.length() > 5.0 and _dipping <= 0.0:
			_rivers.things.wake(global_position + Vector2(0, -1), by * 0.4, 2.0 if data.id == &"duckling" else 3.5)


## `n` steps (4 px each) back in its wake.
func behind(n: int) -> Vector2:
	return _trail[maxi(_trail.size() - 1 - n, 0)] if not _trail.is_empty() else global_position + Vector2(-9 * n, 4)


## A place further up or down the stream (over a pond: anywhere).
func _along() -> Vector2:
	var way := _flow().normalized()
	if way == Vector2.ZERO:
		return _water_spot()
	way *= 1.0 if _rng.randf() < 0.5 else -1.0
	for i in 12:
		var at := global_position + way.rotated(_rng.randf_range(-0.5, 0.5)) * _rng.randf_range(40.0, 130.0)
		if _open(at):
			return at
	return _water_spot()


func _open(at: Vector2) -> bool:
	if not _in_water(at) or not _in_water(at + Vector2(7, 0)) or not _in_water(at - Vector2(7, 0)):
		return false
	return _rivers == null or not (_rivers.bank_at(at) > -0.25 or _rivers.things.blocked(at, 6.0))


func _paddle(delta: float) -> void:
	var step := _speed * delta
	if _open(global_position + step + _speed.normalized() * 5.0) or not _open(global_position):
		global_position += step
		return
	for turn: float in [0.7, -0.7, 1.4, -1.4]: # along the bank or round the rock
		var other := step.rotated(turn)
		if _open(global_position + other + other.normalized() * 5.0):
			global_position += other
			return
	_speed *= 0.5
	if doing == Doing.GO and leader == null:
		_target = _along()


func _show_duck() -> void:
	if _dipping > 0.0:
		_play(&"dip", 0.8)
		return
	var fast := _speed.length()
	if fast > 5.0:
		_look = _speed
	var clip := &"move"
	if absf(_look.y) > absf(_look.x) * 1.15:
		clip = &"move_s" if _look.y > 0.0 else &"move_n"
	elif fast < 6.0:
		clip = &"idle"
	_play(clip, clampf(fast / 16.0, 0.35, 2.4) if clip != &"idle" else 1.0)
	_sprite.flip_h = _look.x < 0.0 if clip in [&"move", &"idle"] else false


## Ducklings can't fly: they go under and are gone.
func _dive_away() -> void:
	state = State.LEAVE
	_ring(12.0)
	_drops()
	var t := create_tween()
	t.tween_property(_sprite, ^"scale", Vector2(0.6, 0.1), 0.15)
	t.tween_callback(queue_free)


# ---------------------------------------------------------------- the heron

func _heron(delta: float, near: bool) -> void:
	if doing == Doing.AWAY:
		_fly_off(delta)
		return
	if near and doing != Doing.COME:
		startle_away(_player.global_position)
		return
	if doing == Doing.COME:
		return
	_stay -= delta
	if _stay <= 0.0 and doing == Doing.SIT:
		startle_away(global_position + Vector2(_rng.randf_range(-1, 1), 1.0))
		return
	if _rivers:
		_rivers.things.wake(global_position + Vector2(0, -1), _flow() - _speed, 2.0)
	_timer -= delta
	match doing:
		Doing.SIT:
			_speed = Vector2.ZERO
			if _timer <= 0.0:
				if _rng.randf() < 0.45:
					_strike()
				else:
					_target = _shallows(global_position, 34.0)
					doing = Doing.GO
					_timer = 6.0
					_play(&"move", 0.8)
		Doing.GO:
			_speed = (_target - global_position).limit_length(1.0) * data.move_speed
			global_position += _speed * delta
			_face(_speed.x)
			if global_position.distance_to(_target) < 1.5 or _timer <= 0.0:
				doing = Doing.SIT
				_timer = _rng.randf_range(data.idle_time.x, data.idle_time.y)
				_play(&"idle")


func _strike() -> void:
	doing = Doing.STRIKE
	var hit := _rng.randf() < 0.6
	caught += 1 if hit else 0
	_sprite.play(&"strike" if hit else &"miss")
	_sprite.speed_scale = 1.0
	get_tree().create_timer(0.36).timeout.connect(func() -> void:
		if is_instance_valid(self) and doing == Doing.STRIKE:
			var at := position + Vector2(-8.0 if _sprite.flip_h else 8.0, 0)
			Wading.spray(get_parent(), at, 0.3)
			_ring(13.0, at - position)
			_play_sound(&"water_plop"))


func _clip_done() -> void:
	if doing == Doing.STRIKE and _sprite.animation in [&"strike", &"miss"]:
		doing = Doing.SIT
		_timer = _rng.randf_range(2.5, 6.0)
		_play(&"idle")


## A place it can stand near `at`: by the bank, in water to its knees.
func _shallows(at: Vector2, reach: float) -> Vector2:
	for i in 14:
		var spot := at + Vector2.RIGHT.rotated(_rng.randf() * TAU) * _rng.randf_range(reach * 0.3, reach)
		if WaterBird.stands(_rivers, spot):
			return spot
	return global_position


static func stands(rivers: Rivers, at: Vector2) -> bool:
	if rivers == null:
		return false
	var b := rivers.bank_at(at)
	return b < -0.3 and b > -1.25 and not rivers.things.blocked(at, 8.0)


# ---------------------------------------------------------------- the kingfisher

## Its seat: {"at", "high"} (RiverThings.perch).
func sit_on(seat: Dictionary) -> void:
	_sits = seat
	fly_in(seat["at"])


func _kingfisher(delta: float, near: bool) -> void:
	if doing == Doing.AWAY:
		_fly_off(delta)
		return
	if near and doing == Doing.SIT:
		startle_away(_player.global_position)
		return
	if doing != Doing.SIT:
		return
	_stay -= delta
	_next -= delta
	if _stay <= 0.0:
		startle_away(global_position + Vector2(_rng.randf_range(-1, 1), 0.4))
	elif _next <= 0.0:
		_next = _rng.randf_range(7.0, 16.0)
		dive()


## Down into the water and back to its seat, often with a fish. False if there is no water to dive into.
func dive() -> bool:
	var spot := Vector2.INF
	for i in 14:
		var at := home + Vector2.RIGHT.rotated(_rng.randf() * TAU) * _rng.randf_range(18.0, 48.0)
		if _open(at):
			spot = at
			break
	if spot == Vector2.INF:
		return false
	doing = Doing.STRIKE
	var from := home
	var high: float = _sits.get("high", 8.0)
	var over := from.lerp(spot, 0.8)
	var hit := _rng.randf() < 0.65
	_play(&"move", 1.6)
	_face(spot.x - from.x)
	_busy = create_tween()
	_busy.tween_method(func(k: float) -> void:
		global_position = from.lerp(over, k)
		height = lerpf(high, 34.0, sin(k * PI / 2.0)), 0.0, 1.0, 0.45)
	_busy.tween_interval(0.35) # it hangs in the air and looks
	_busy.tween_callback(func() -> void: _play(&"dive"))
	_busy.tween_method(func(k: float) -> void:
		global_position = over.lerp(spot, k)
		height = 34.0 * (1.0 - k * k), 0.0, 1.0, 0.22)
	_busy.tween_callback(func() -> void:
		visible = false
		Wading.spray(get_parent(), position, 0.4)
		_ring(17.0)
		_play_sound(&"water_plop"))
	_busy.tween_interval(0.4)
	_busy.tween_callback(func() -> void:
		visible = true
		Wading.spray(get_parent(), position, 0.25)
		_play(&"move", 1.6)
		_face(from.x - spot.x))
	_busy.tween_method(func(k: float) -> void:
		global_position = spot.lerp(from, k)
		height = lerpf(0.0, high, k) + 12.0 * sin(k * PI), 0.0, 1.0, 0.6)
	_busy.tween_callback(func() -> void:
		doing = Doing.SIT
		caught += 1 if hit else 0
		_play(&"fish" if hit else &"idle"))
	if hit:
		_busy.tween_interval(2.6)
		_busy.tween_callback(func() -> void: _play(&"idle"))
	return true


func _ring(size: float, off: Vector2 = Vector2.ZERO) -> void:
	if _rivers:
		_rivers.things.ring(global_position + off, size)
	else:
		_ripple()
