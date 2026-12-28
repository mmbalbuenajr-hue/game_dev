class_name Critter
extends Node2D
## An ambient critter (see CritterData for each kind's habits). Wanders round where it appeared,
## idles, and is startled by the player: then it runs, flies, climbs, hides or burrows, and leaves.
## The CritterSpawner (group critter_spawner) places them near the player and replaces the ones that
## left; a critter frees itself once gone, far from the player, or out of its hours.

enum State { IDLE, MOVE, FLEE, LEAVE, ARRIVE, HOP }

const NUTS := "res://data/items/nuts.tres"
const PICKUP := preload("res://game/items/item_pickup.gd")
const WORM_SIGHT := 130.0 ## px a crow spots a worm from

signal startled

var coat: Color = Color.WHITE ## a season's coat (CritterSpawner)
var data: CritterData
var nut_chance: float = 0.4 ## that a fleeing squirrel drops a nut
var state: State = State.IDLE
## Where it appeared; it wanders round here.
var home: Vector2
## How high it flies above its ground spot (butterflies, fireflies, a crow taking off).
var height: float = 0.0

var _sprite: AnimatedSprite2D
var _shadow: Sprite2D
var _player: Node2D
var _spawner: Node
var _target: Vector2
var _timer: float = 0.0
var _time: float = 0.0
var _phase: float = 0.0
var _flee_dir: Vector2 = Vector2.RIGHT
var _sound_wait: float = 0.0
var _life: float = INF # seconds before a worm burrows again
var _velocity: Vector2 = Vector2.ZERO # fish: they glide and turn rather than step
var _rise: float = 0.0 # fish: seconds until it next rises and rings the surface
var _meal: float = 0.0 # frogs: seconds until a fly comes by
var _prey: Critter # crows: the worm it is after
var seat_high: float = 0.0 ## crows: how high the wall is they sit on
var _dug: float = 0.0 # crows: seconds it has been pulling at it
var _seat := Vector2.INF # frogs: the stone it sits on
var _resting: bool = false # dragonflies: on a reed
var _jumping := false # fish: out of the water
var _in_air: Sprite2D # its picture while it is
var _pulse: float = 1.0 # fireflies: how bright now
var _rng := RandomNumberGenerator.new()

static var _dot: ImageTexture
static var _halo: GradientTexture2D


func _ready() -> void:
	add_to_group(&"critter")
	_rng.randomize()
	_phase = _rng.randf() * TAU
	home = global_position
	_player = get_tree().get_first_node_in_group(&"player") as Node2D
	_spawner = get_tree().get_first_node_in_group(&"critter_spawner")
	if _dot == null:
		var img := Image.create(1, 1, false, Image.FORMAT_RGBA8)
		img.fill(Color.WHITE)
		_dot = ImageTexture.create_from_image(img)
	if data.kind in [&"butterfly", &"firefly", &"dragonfly"]:
		height = _rng.randf_range(6.0, 14.0)
		if data.kind == &"butterfly":
			_shadow = Sprite2D.new()
			_shadow.texture = _dot
			_shadow.scale = Vector2(3, 1)
			_shadow.modulate = Color(0, 0, 0, 0.25)
			add_child(_shadow)
	elif not data.kind in [&"fish", &"worm", &"duck", &"heron", &"kingfisher", &"frog"]: # a little shade under it
		_shadow = Sprite2D.new()
		_shadow.texture = _dot
		var clip := data.frames.get_animation_names()[0]
		_shadow.scale = Vector2(maxf(roundf(data.frames.get_frame_texture(clip, 0).get_width() * 0.42), 2.0), 2.0 if data.kind in [&"rabbit", &"squirrel", &"crow", &"barn_owl"] else 1.0)
		_shadow.modulate = Color(0.02, 0.015, 0.01, 0.30)
		add_child(_shadow)
	if _shadow: # (a dot of one pixel has no middle to centre it by)
		_shadow.centered = false
		_shadow.position = Vector2(-floorf(_shadow.scale.x / 2.0), -1.0)
	_sprite = AnimatedSprite2D.new()
	_sprite.sprite_frames = data.frames
	_sprite.centered = true
	_sprite.offset = data.sprite_offset
	if not data.tints.is_empty():
		_sprite.modulate = data.tints[_rng.randi() % data.tints.size()]
	elif coat != Color.WHITE:
		_sprite.modulate = coat
	if data.glow:
		var add := CanvasItemMaterial.new()
		add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		_sprite.material = add
		var halo := Sprite2D.new() # a soft light round it
		halo.texture = _halo_texture()
		halo.material = add
		halo.modulate = Color(0.85, 1.0, 0.45, 0.3)
		_sprite.add_child(halo)
	add_child(_sprite)
	_meal = _rng.randf_range(4.0, 16.0)
	_sprite.flip_h = _rng.randf() < 0.5
	if data.kind == &"fish":
		_sprite.flip_h = false # turned to its heading instead
		_sprite.offset = Vector2.ZERO
		_velocity = Vector2.RIGHT.rotated(_rng.randf() * TAU) * 3.0
		_sprite.rotation = _velocity.angle()
		_rise = _rng.randf_range(3.0, 12.0)
	_sound_wait = _rng.randf_range(4.0, 14.0)
	if data.kind == &"worm":
		_sprite.scale.y = 0.0 # crawls up out of the soil
		create_tween().tween_property(_sprite, ^"scale:y", 1.0, 0.6)
		_life = _rng.randf_range(10.0, 22.0)
	else:
		modulate.a = 0.0 # fades in where it appeared
		create_tween().tween_property(self, ^"modulate:a", 1.0, 0.5)
	_idle()


static func _halo_texture() -> Texture2D:
	if _halo == null:
		_halo = GradientTexture2D.new()
		_halo.width = 36
		_halo.height = 36
		_halo.fill = GradientTexture2D.FILL_RADIAL
		_halo.fill_from = Vector2(0.5, 0.5)
		_halo.fill_to = Vector2(1.0, 0.5)
		var g := Gradient.new()
		g.set_color(0, Color.WHITE)
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.35, Color(1, 1, 1, 0.35))
		_halo.gradient = g
	return _halo


## How bright a firefly glows now (NightVision).
func glow_now() -> float:
	return _pulse * modulate.a


func _play(anim: StringName, speed: float = 1.0) -> void:
	var clip := anim if data.frames.has_animation(anim) else &"idle"
	if _sprite.animation != clip:
		_sprite.play(clip)
		_sprite.frame = _rng.randi() % maxi(data.frames.get_frame_count(clip), 1)
	_sprite.speed_scale = speed


func _process(delta: float) -> void:
	_time += delta
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(&"player") as Node2D
		if _player == null:
			return
	var to_player := _player.global_position - global_position
	if to_player.length() > 640.0 * CameraZoom.wide():
		queue_free() # the spawner places new ones nearer him
		return
	if data.kind == &"fish":
		_swim(delta, to_player.length())
		return
	_life -= delta
	if state not in [State.LEAVE, State.FLEE, State.ARRIVE]:
		if (not _is_out() or _life <= 0.0) and _leave_quietly():
			return
		var startle := data.flee_radius
		if _player.has_method(&"is_sprinting") and (_player.call(&"is_sprinting") or _player.call(&"is_dashing")):
			startle *= 2.0
		if to_player.length() < startle:
			startle_away(_player.global_position)
	match state:
		State.IDLE:
			_timer -= delta
			_idle_sounds(delta, to_player.length())
			if data.kind == &"frog":
				_watch_flies(delta)
			elif _prey:
				_pull_worm(delta)
			if _timer <= 0.0:
				_wander()
		State.MOVE:
			_move_toward(_target, data.move_speed, delta)
			if global_position.distance_to(_target) < 1.5:
				_idle()
				if _prey:
					_timer = 3.0
				elif _resting:
					_timer = _rng.randf_range(2.5, 6.0)
		State.ARRIVE:
			_land(delta)
		State.FLEE:
			_flee(delta)
	_update_height(delta)


## Out in this part of the day.
func _is_out() -> bool:
	if data.kind == &"butterfly": # not one in a storm
		var weather := get_tree().get_first_node_in_group(&"weather")
		if weather and float(weather.get(&"rain")) > 0.55:
			return false
	return Critter.phase_now(self) in data.active


## The day phase (&"day", &"dusk", &"night") from the GameClock autoload (reached by path, so this
## script also compiles in tools and tests, which load before autoloads).
static func phase_now(from: Node) -> StringName:
	var clock := from.get_node_or_null(^"/root/GameClock")
	return clock.call(&"phase") if clock else &"day"


## Leaves the way its kind does when its hours end: butterflies flutter off, fireflies fade, worms
## burrow; the rest fade where they are. True if it started leaving.
func _leave_quietly() -> bool:
	state = State.LEAVE
	var t := create_tween()
	if data.kind == &"worm":
		t.tween_property(_sprite, ^"scale:y", 0.0, 0.6)
	else:
		t.tween_property(self, ^"modulate:a", 0.0, 1.2)
	t.tween_callback(queue_free)
	return true


## Bolts out of the tall grass he walks through.
func burst_out(from: Vector2) -> void:
	modulate.a = 1.0
	startle_away(from)
	_play_sound(&"grass_rustle")


# ---------------------------------------------------------------- crows and worms, frogs and flies

## A crow comes down out of the sky to `spot`.
func fly_in(spot: Vector2, high: float = 0.0) -> void:
	state = State.ARRIVE
	seat_high = high
	_target = spot + (Vector2(6.0 if _rng.randf() < 0.5 else -6.0, 2.0) if high <= 0.0 else Vector2.ZERO)
	home = _target
	var side := -1.0 if _rng.randf() < 0.5 else 1.0
	global_position = _target + Vector2(side * 150.0, -20.0)
	height = 90.0
	_play(&"flee", 1.0)


func _land(delta: float) -> void:
	var left := global_position.distance_to(_target)
	_face(_target.x - global_position.x)
	global_position = global_position.move_toward(_target, 105.0 * delta)
	height = lerpf(seat_high, 90.0, clampf(left / 150.0, 0.0, 1.0))
	if left < 1.5:
		height = seat_high
		_play_sound(&"wings_flap")
		_idle()
		_timer = 0.8


## The nearest worm a crow can see, or null.
func _worm_in_sight() -> Critter:
	var best: Critter = null
	for node in get_tree().get_nodes_in_group(&"critter"):
		var c := node as Critter
		if c and c.data.kind == &"worm" and c.state != State.LEAVE:
			var d := c.global_position.distance_to(global_position)
			if d < (best.global_position.distance_to(global_position) if best else WORM_SIGHT):
				best = c
	return best


## Pecks at the worm, then pulls it out and swallows it.
func _pull_worm(delta: float) -> void:
	if not is_instance_valid(_prey) or _prey.state == State.LEAVE:
		_prey = null
		return
	_face(_prey.global_position.x - global_position.x)
	_dug += delta
	if _dug > 1.5:
		_prey.eaten()
		_prey = null
		_dug = 0.0
		_timer = 1.2


## A crow got this worm.
func eaten() -> void:
	state = State.LEAVE
	_play_sound(&"pluck")
	var t := create_tween()
	t.tween_property(_sprite, ^"scale", Vector2(0.7, 1.9), 0.22)
	t.tween_property(_sprite, ^"scale", Vector2.ZERO, 0.08)
	t.tween_callback(queue_free)


## Now and then a fly comes by a resting frog, and it gets it with its tongue.
func _watch_flies(delta: float) -> void:
	_meal -= delta
	if _meal > 0.0:
		return
	_meal = _rng.randf_range(9.0, 26.0)
	catch_fly()


func catch_fly() -> FrogMeal:
	var meal := FrogMeal.new()
	meal.side = -1.0 if _sprite.flip_h else 1.0
	meal.position.y = -roundf(height)
	add_child(meal)
	_timer = maxf(_timer, 2.4) # sits still for it
	return meal


## A squirrel in a hurry drops a nut.
func _drop_nut() -> void:
	var pickup := Node2D.new()
	pickup.set_script(PICKUP)
	pickup.set(&"item", load(NUTS))
	pickup.position = position + Vector2(0, -2)
	get_parent().add_child(pickup)
	pickup.call(&"pop", Vector2(_rng.randf_range(-8, 8), _rng.randf_range(3, 8)))


## Something startled it (the player came close, a crow of its flock took off).
func startle_away(from: Vector2) -> void:
	if state == State.FLEE or state == State.LEAVE:
		return
	state = State.FLEE
	_prey = null
	_flee_dir = (global_position - from).normalized()
	if _flee_dir == Vector2.ZERO:
		_flee_dir = Vector2.RIGHT.rotated(_rng.randf() * TAU)
	_timer = 0.0
	startled.emit()
	if data.flee_sound != &"":
		_play_sound(data.flee_sound)
	match data.kind:
		&"squirrel":
			_target = _spot(&"tree", 140.0, from)
			_play(&"flee" if data.frames.has_animation(&"flee") else &"move", 1.4)
		&"rabbit":
			_target = _spot(&"plant", 150.0, from)
			_play(&"move", 1.7)
		&"frog":
			_target = _spot(&"water", 160.0, from)
			_play(&"move", 1.5)
		&"crow":
			_play(&"flee")
			# the rest of the flock goes too, a moment later
			for other: Node in get_tree().get_nodes_in_group(&"critter"):
				var c := other as Critter
				if c and c != self and c.data == data and c.global_position.distance_to(global_position) < 70.0:
					get_tree().create_timer(_rng.randf_range(0.05, 0.35)).timeout.connect(func() -> void:
						if is_instance_valid(c):
							c.startle_away(from))
		&"worm":
			_leave_quietly()
		_:
			_play(&"move", 1.6)


func _flee(delta: float) -> void:
	_timer += delta
	match data.kind:
		&"squirrel", &"rabbit":
			if _target == Vector2.INF:
				_move_toward(global_position + _flee_dir * 40.0, data.flee_speed, delta)
				if _timer > 1.2:
					_vanish()
			else:
				_move_toward(_target, data.flee_speed, delta)
				if global_position.distance_to(_target) < 2.0 or _timer > 3.0:
					if data.kind == &"squirrel":
						_climb()
					else:
						_vanish(true)
		&"frog":
			# leaps for the pond and plops in
			var to := _target if _target != Vector2.INF else global_position + _flee_dir * 40.0
			_move_toward(to, data.flee_speed, delta)
			height = move_toward(height, 0.0, 34.0 * delta)
			var in_water := _spawner != null and _spawner.has_method(&"is_water") and bool(_spawner.call(&"is_water", global_position))
			if (in_water and height <= 1.0 and _timer > 0.25) or global_position.distance_to(to) < 3.0 or _timer > 1.6:
				_splash()
		&"crow":
			# takes off: away from the player, climbing, then gone
			global_position += _flee_dir * data.flee_speed * delta
			height = minf(height + 55.0 * delta, 90.0)
			_face(_flee_dir.x)
			if _timer > 1.4:
				_vanish()
		_:
			# butterflies and fireflies flit away a little, then carry on
			global_position += _flee_dir * data.flee_speed * delta
			_face(_flee_dir.x)
			if _timer > 0.8:
				state = State.IDLE
				home = global_position
				_idle()


## Runs up the tree trunk (turned upright) and is lost in the leaves.
func _climb() -> void:
	state = State.LEAVE
	if _rng.randf() < nut_chance:
		_drop_nut()
	_sprite.rotation = deg_to_rad(90.0 if _sprite.flip_h else -90.0)
	_play(&"move", 1.6)
	var t := create_tween()
	t.tween_property(self, ^"position:y", position.y - 34.0, 0.9)
	t.parallel().tween_property(self, ^"modulate:a", 0.0, 0.35).set_delay(0.55)
	t.tween_callback(queue_free)


## A fish under the water: glides toward spots in its pond, turning smoothly, rests drifting, now and
## then rises and rings the surface; darts off when he comes to the edge near it. It never leaves the
## water (each step is checked with the spawner's is_water, a little ahead of its nose).
func _swim(delta: float, player_distance: float) -> void:
	if _jumping:
		return
	var startle := data.flee_radius
	if _player.has_method(&"is_sprinting") and (_player.call(&"is_sprinting") or _player.call(&"is_dashing")):
		startle *= 1.6
	if player_distance < startle and state != State.FLEE:
		state = State.FLEE
		_timer = 0.9
		var away := (global_position - _player.global_position).normalized()
		_velocity = away.rotated(_rng.randf_range(-0.6, 0.6)) * data.flee_speed
		_ripple()
	match state:
		State.FLEE:
			_timer -= delta
			_velocity = _velocity.move_toward(Vector2.ZERO, data.flee_speed * 0.9 * delta)
			if _timer <= 0.0:
				_idle()
		State.IDLE:
			_timer -= delta
			_velocity = _velocity.move_toward(Vector2.ZERO, 3.0 * delta) # drifts to a stop
			if _timer <= 0.0:
				_target = _water_spot()
				state = State.MOVE
		State.MOVE:
			var want := (_target - global_position).limit_length(1.0) * data.move_speed
			_velocity = _velocity.lerp(want, clampf(delta * 1.6, 0.0, 1.0))
			if global_position.distance_to(_target) < 3.0:
				_idle()
	var stream := _stream()
	if stream != Vector2.ZERO and state == State.IDLE: # it holds its place, now slipping back a little, now pulling up
		_velocity = _velocity.lerp(stream.normalized() * sin(_time * 0.9 + _phase) * 3.0, clampf(delta, 0.0, 1.0))
	var ahead := _velocity.normalized() * 5.0
	var step := _velocity * delta
	if _velocity.length() > 0.1 and not _in_water(global_position + step + ahead):
		_velocity = -_velocity * 0.4 # bumped the bank: turn back
		_target = _water_spot()
		state = State.MOVE
	else:
		global_position += step
	var heading := _velocity - stream # through the water: its nose to the current
	if heading.length() > 0.6:
		_sprite.rotation = lerp_angle(_sprite.rotation, heading.angle(), clampf(delta * 6.0, 0.0, 1.0))
	_sprite.speed_scale = 0.4 + heading.length() / 14.0
	_rise -= delta
	if _rise <= 0.0:
		_rise = _rng.randf_range(7.0, 18.0)
		if state != State.FLEE and _rng.randf() < 0.3 and leap():
			return
		_ripple()


## The current where it is.
func _stream() -> Vector2:
	var rivers := Rivers.of(get_tree())
	return rivers.flow_at(global_position) if rivers else Vector2.ZERO


## Jumps clear of the water in an arc and drops back in with a splash. False if there is no room for it.
func leap() -> bool:
	var side := -1.0 if _rng.randf() < 0.5 else 1.0
	var to := global_position + Vector2(side * _rng.randf_range(13.0, 20.0), _rng.randf_range(-3.0, 3.0))
	if not _in_water(to) or not _in_water(to + Vector2(side * 5.0, 0)):
		return false
	_jumping = true
	_drops()
	_ripple()
	_play_sound(&"water_plop")
	visible = false # the shape under the water is the fish in the air now
	var fish := Sprite2D.new()
	_in_air = fish
	fish.texture = load("res://assets/art/items/%s.png" % (["mud_carp", "silver_roach", "reed_perch"][_rng.randi() % 3]))
	fish.flip_h = side < 0.0
	fish.z_index = 3
	fish.scale = Vector2(0.75, 0.75)
	get_parent().add_child(fish)
	var from := position
	var t := create_tween()
	t.tween_method(func(k: float) -> void:
		fish.position = (from.lerp(from + to - global_position, k) + Vector2(0, -19.0 * 4.0 * k * (1.0 - k))).round()
		fish.rotation = side * (k - 0.5) * 1.9, 0.0, 1.0, 0.62)
	t.tween_callback(func() -> void:
		fish.queue_free()
		global_position = to
		_velocity = Vector2(side * 14.0, 0)
		visible = true
		_jumping = false
		_drops()
		_ripple()
		_play_sound(&"water_plop"))
	return true


func _exit_tree() -> void:
	if is_instance_valid(_in_air):
		_in_air.queue_free()


func _in_water(at: Vector2) -> bool:
	return _spawner != null and _spawner.has_method(&"is_water") and bool(_spawner.call(&"is_water", at))


## A spot in the water near where it lives (or where it is, if none is found).
func _water_spot() -> Vector2:
	var stream := _stream()
	if stream != Vector2.ZERO and _rng.randf() < 0.6: # upstream
		var up := global_position - stream.normalized().rotated(_rng.randf_range(-0.5, 0.5)) * _rng.randf_range(12.0, 40.0)
		if up.distance_to(home) < data.wander_radius * 2.5 and _in_water(up) and _in_water(up + Vector2(5, 0)) and _in_water(up - Vector2(5, 0)):
			return up
	for i in 10:
		var at := home + Vector2.RIGHT.rotated(_rng.randf() * TAU) * _rng.randf_range(4.0, data.wander_radius)
		if _in_water(at) and _in_water(at + Vector2(5, 0)) and _in_water(at - Vector2(5, 0)):
			return at
	return global_position


func _ripple() -> void:
	if _spawner and _spawner.has_method(&"ripple"):
		_spawner.call(&"ripple", global_position)


## Plops into the water: a ring of droplets, a splash, gone.
func _splash() -> void:
	state = State.LEAVE
	_play_sound(&"water_plop")
	_ripple()
	_drops()
	var t := create_tween()
	t.tween_property(_sprite, ^"scale", Vector2(0.4, 0.4), 0.12)
	t.parallel().tween_property(self, ^"modulate:a", 0.0, 0.12)
	t.tween_callback(queue_free)


## A spray of water thrown up where it is.
func _drops() -> void:
	var drops := CPUParticles2D.new()
	drops.position = position
	drops.one_shot = true
	drops.explosiveness = 0.95
	drops.amount = 10
	drops.lifetime = 0.45
	drops.direction = Vector2.UP
	drops.spread = 70.0
	drops.initial_velocity_min = 18.0
	drops.initial_velocity_max = 34.0
	drops.gravity = Vector2(0, 120)
	drops.color = Color("8fa39d")
	drops.z_index = 1
	drops.finished.connect(drops.queue_free)
	get_parent().add_child(drops)
	drops.emitting = true


## Fades out (into a bush: shrinking into it).
func _vanish(into_bush: bool = false) -> void:
	state = State.LEAVE
	var t := create_tween()
	t.tween_property(self, ^"modulate:a", 0.0, 0.3)
	if into_bush:
		t.parallel().tween_property(_sprite, ^"scale", Vector2(0.6, 0.6), 0.3)
	t.tween_callback(queue_free)


func _idle() -> void:
	state = State.IDLE
	_timer = _rng.randf_range(data.idle_time.x, data.idle_time.y)
	if data.kind in [&"butterfly", &"firefly", &"worm", &"dragonfly"]:
		_timer *= 0.3 # always a little on the move
	_play(&"idle")


func _wander() -> void:
	if data.kind == &"frog" and _hop_on():
		return
	if seat_high > 0.0: # on a wall: it stays a while, then drops down to the field
		if _rng.randf() < 0.7:
			_sprite.flip_h = not _sprite.flip_h
			_idle()
			return
		seat_high = 0.0
		hop_to(global_position + Vector2(_rng.randf_range(-16, 16), 14.0), 0.0)
		return
	_resting = false
	if data.kind == &"butterfly" and TownField.now: # from flower to flower
		var flower := TownField.now.blossom_near(global_position, 70.0, _rng)
		if not flower.is_empty() and _rng.randf() < 0.8:
			home = flower["at"]
			_target = home
			state = State.MOVE
			_play(&"move")
			return
	if data.kind == &"dragonfly" and _rng.randf() < 0.4: # to the reeds, to sit a while
		var reed: Vector2 = _spot(&"pond", 110.0, global_position + Vector2(_rng.randf_range(-9, 9), _rng.randf_range(-9, 9)))
		if reed != Vector2.INF:
			_target = reed + Vector2(_rng.randf_range(-4, 4), 1)
			_resting = true
			state = State.MOVE
			_play(&"move")
			return
	var reach := data.wander_radius
	_target = home + Vector2.RIGHT.rotated(_rng.randf() * TAU) * _rng.randf_range(reach * 0.3, reach)
	if data.kind in [&"crow", &"rabbit", &"frog"]:
		_target = global_position + (_target - global_position).limit_length(18.0) # short hops
	if data.kind == &"crow":
		_prey = _worm_in_sight()
		if _prey: # hops over to it
			_dug = 0.0
			_target = _prey.global_position + Vector2(5.0 if global_position.x > _prey.global_position.x else -5.0, 1.0)
	state = State.MOVE
	_play(&"move")


## From stone to stone along the river, or off the bank onto one. False if there is none near, or it stays on land.
func _hop_on() -> bool:
	var rivers := Rivers.of(get_tree())
	if rivers == null or _rng.randf() > (0.85 if _seat != Vector2.INF else 0.6):
		return _seat != Vector2.INF and _stay_put()
	var next := rivers.things.perch(global_position, 50.0, _rng, _seat, true)
	if next.is_empty():
		return _seat != Vector2.INF and _stay_put()
	hop_to(next["at"], next["high"])
	_seat = next["of"]
	return true


func _stay_put() -> bool:
	_idle()
	return true


## One leap to `to`, `high` px above the water there.
func hop_to(to: Vector2, high: float) -> void:
	state = State.HOP
	_face(to.x - global_position.x)
	_play(&"move", 1.3)
	var from := global_position
	var was := height
	var t := create_tween()
	t.tween_method(func(k: float) -> void:
		if state == State.HOP:
			global_position = from.lerp(to, k)
			height = lerpf(was, high, k) + (6.0 + from.distance_to(to) * 0.22) * 4.0 * k * (1.0 - k), 0.0, 1.0, 0.32 + from.distance_to(to) / 160.0)
	t.tween_callback(func() -> void:
		if state == State.HOP:
			home = to
			_idle())


func _move_toward(to: Vector2, speed: float, delta: float) -> void:
	var step := to - global_position
	if data.kind == &"butterfly":
		step += Vector2(sin(_time * 7.0 + _phase), cos(_time * 5.0 + _phase)) * 6.0 # fluttering
	elif data.kind == &"firefly":
		step += Vector2(sin(_time * 1.7 + _phase), cos(_time * 1.3 + _phase)) * 4.0
	_face(step.x)
	global_position += step.limit_length(speed * delta)


func _face(dx: float) -> void:
	if absf(dx) > 0.2:
		_sprite.flip_h = dx < 0.0 # drawn facing east


func _update_height(_delta: float) -> void:
	if data.kind == &"butterfly":
		height = 10.0 + sin(_time * 3.0 + _phase) * 3.0
	elif data.kind == &"dragonfly":
		height = lerpf(height, 17.0 if _resting and state == State.IDLE else 9.0 + sin(_time * 5.0 + _phase) * 1.0, 0.12) # hovers, then darts (fast moves, short rests)
	elif data.kind == &"firefly":
		height = 12.0 + sin(_time * 0.9 + _phase) * 5.0
		# blinks: a slow pulse with dark spells
		var glow := clampf(0.55 + 0.45 * sin(_time * 2.2 + _phase), 0.0, 1.0)
		if sin(_time * 0.37 + _phase * 2.0) > 0.75:
			glow *= 0.15
		_sprite.modulate.a = glow
		_pulse = glow
	_sprite.position.y = -roundf(height)
	_shade()


## Its shade lies on the ground under it; none while it sits up on something.
func _shade() -> void:
	if _shadow:
		_shadow.visible = seat_high <= 0.0 and height < 60.0 and (data.kind != &"butterfly" or height > 1.0)


func _idle_sounds(delta: float, player_distance: float) -> void:
	if data.idle_sound == &"" or player_distance > 260.0:
		return
	_sound_wait -= delta
	if _sound_wait <= 0.0:
		_sound_wait = _rng.randf_range(7.0, 18.0)
		_play_sound(data.idle_sound)


## A spot of `habitat` within `radius`, away from `from` if it can (the spawner's index); INF if none.
func _spot(habitat: StringName, radius: float, from: Vector2) -> Vector2:
	if _spawner and _spawner.has_method(&"refuge"):
		return _spawner.call(&"refuge", habitat, global_position, radius, from)
	return Vector2.INF


func _play_sound(set_name: StringName) -> void:
	var path := "res://assets/audio/sfx/%s.tres" % set_name
	if not ResourceLoader.exists(path):
		return
	var p := AudioStreamPlayer2D.new()
	p.stream = load(path)
	p.bus = &"SFX"
	p.max_distance = 360.0
	p.volume_db = -6.0
	p.finished.connect(p.queue_free)
	add_child(p)
	p.play()
