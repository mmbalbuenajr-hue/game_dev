class_name Monster
extends CharacterBody2D
## A basic monster of the forest (stats, drops and looks in its MonsterData). It idles and wanders
## around where it spawned, notices the player within aggro_radius and hunts him, attacks in reach
## (a short tell, then the hit lands if he is still close), and gives up when he gets away or it is
## led too far from home. Hits knock it back, flash it and show its health bar; at 0 health it plays
## its death, scatters its drops (ItemPickup) and fades. Monsters far from the player sleep (no
## processing, hidden). Group: monster. Physics layer: enemies.

signal died(monster: Monster)

enum State { IDLE, WANDER, CHASE, ATTACK, HURT, DEAD }

const FONT := preload("res://assets/fonts/silkscreen.woff2")
const PICKUP := preload("res://game/items/item_pickup.gd")
## Only monsters this close to the player think and draw (pixels).
const ACTIVE_RANGE := 460.0
const HURT_TIME := 0.22
const BAR_TIME := 4.0
const LAYER_ENEMIES := 4 # physics layer 3
const MASK := 1 | 4 # world + other monsters

@export var data: MonsterData

var health: float = 1.0
var home: Vector2
var state: State = State.IDLE
var facing: StringName = &"south"

var _rng := RandomNumberGenerator.new()
var _sprite: AnimatedSprite2D
var _bar: Node2D
var _timer: float = 0.0
var _attack_cd: float = 0.0
var _hit_done: bool = false
var _wander_to: Vector2
var _knock: Vector2 = Vector2.ZERO
var _bar_left: float = 0.0
var _flash: float = 0.0
var _hop: float = 0.0
var _player: Player


func _ready() -> void:
	add_to_group(&"monster")
	# Moves in the physics step: interpolated so it doesn't shake against the smooth camera on screens
	# faster than 60 Hz (the rest of the world has interpolation off, see the build script).
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	reset_physics_interpolation.call_deferred()
	_rng.randomize()
	home = global_position
	health = data.max_health
	collision_layer = LAYER_ENEMIES
	collision_mask = MASK
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = data.body_radius
	shape.shape = circle
	add_child(shape)
	_sprite = AnimatedSprite2D.new()
	_sprite.name = "Sprite"
	_sprite.sprite_frames = data.frames
	_sprite.offset = data.sprite_offset
	_sprite.frame_changed.connect(_on_frame_changed)
	_sprite.animation_finished.connect(_on_animation_finished)
	add_child(_sprite)
	_bar = Node2D.new()
	_bar.name = "HealthBar"
	_bar.z_index = 20
	_bar.draw.connect(_draw_bar)
	add_child(_bar)
	_idle(randf_range(0.5, 3.0))
	_play(&"walk")
	_sprite.frame = _rng.randi_range(0, 3)


func _draw() -> void:
	# Soft shadow under the feet (drawn before the sprite).
	var w := data.shadow_width
	var pts := PackedVector2Array()
	for i in 16:
		var a := TAU * i / 16.0
		pts.append(Vector2(cos(a) * w / 2.0, sin(a) * w / 5.0 + 1.0))
	draw_colored_polygon(pts, Color(0, 0, 0, 0.28 * _sprite.modulate.a if _sprite else 0.28))


func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		return
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(&"player") as Player
	var near := _player != null and global_position.distance_to(_player.global_position) < ACTIVE_RANGE
	visible = near
	if not near:
		return # asleep while far away
	_attack_cd = maxf(_attack_cd - delta, 0.0)
	_timer -= delta
	_think()
	var want := Vector2.ZERO
	match state:
		State.WANDER:
			var to := _wander_to - global_position
			want = to.normalized() * data.wander_speed if to.length() > 3.0 else Vector2.ZERO
			if to.length() <= 3.0 or _timer <= 0.0:
				_idle(randf_range(1.0, 3.5))
		State.CHASE:
			want = (_player.global_position - global_position).normalized() * data.chase_speed
		State.ATTACK:
			if data.attack_hit_frame < 0 and not _hit_done and _timer <= 0.0:
				_land_hit()
			if _hit_done and _timer <= -0.35 and data.attack_hit_frame < 0:
				_end_attack()
		State.HURT:
			if _timer <= 0.0:
				state = State.CHASE
	velocity = want + _knock
	_knock = _knock.move_toward(Vector2.ZERO, 700.0 * delta)
	move_and_slide()
	if want.length() > 1.0 and state != State.ATTACK:
		_face(want)
	_animate(delta, want.length() > 1.0)
	if _bar_left > 0.0:
		_bar_left -= delta
		_bar.queue_redraw()
	if _flash > 0.0:
		_flash = maxf(_flash - delta * 6.0, 0.0)
		_sprite.modulate = Color(1, 1, 1).lerp(Color(2.2, 0.9, 0.9), _flash)


## Decides what to do: hunt the player when he is near (and it isn't too far from home), else roam.
func _think() -> void:
	if state in [State.ATTACK, State.HURT]:
		return
	var alive := _player.health > 0.0
	var d := global_position.distance_to(_player.global_position)
	var from_home := global_position.distance_to(home)
	if state == State.CHASE:
		if not alive or d > data.aggro_radius * 1.8 or from_home > data.leash_radius:
			_wander(home + Vector2(randf_range(-20, 20), randf_range(-20, 20)))
		elif d <= data.attack_range and _attack_cd <= 0.0:
			_start_attack()
	elif alive and d <= data.aggro_radius and from_home <= data.leash_radius:
		state = State.CHASE
	elif state == State.IDLE and _timer <= 0.0:
		var a := randf() * TAU
		_wander(home + Vector2(cos(a), sin(a)) * randf_range(16.0, 60.0))


func _idle(seconds: float) -> void:
	state = State.IDLE
	_timer = seconds


func _wander(to: Vector2) -> void:
	state = State.WANDER
	_wander_to = to
	_timer = 6.0


func _start_attack() -> void:
	state = State.ATTACK
	_hit_done = false
	_timer = data.attack_windup
	_face(_player.global_position - global_position)
	_play(&"attack", true)


## The moment the attack lands: a lunge, and the player is hurt if still within reach.
func _land_hit() -> void:
	_hit_done = true
	var to := _player.global_position - global_position
	if data.lunge_speed > 0.0:
		_knock = to.normalized() * data.lunge_speed
	if to.length() <= data.hit_reach and _player.health > 0.0:
		_player.take_hit(data.damage, global_position)


func _end_attack() -> void:
	_attack_cd = data.attack_cooldown
	state = State.CHASE
	_play(&"walk")


## Takes a hit: damage already multiplied for the element. Returns the damage dealt.
func take_hit(amount: float, from: Vector2) -> float:
	if state == State.DEAD:
		return 0.0
	health -= amount
	_bar_left = BAR_TIME
	_flash = 1.0
	_spawn_number(amount)
	var away := (global_position - from).normalized()
	_knock = away * data.knockback
	_bar.queue_redraw()
	if health <= 0.0:
		_die()
	else:
		state = State.HURT # a hit interrupts its attack
		_timer = HURT_TIME
		if _sprite.animation.begins_with("attack"):
			_play(&"walk")
	return amount


## Damage this monster would take from a hit with `item` (base damage x its element multiplier).
func damage_from(base_damage: float, element: StringName) -> float:
	return base_damage * data.multiplier(element)


func _die() -> void:
	state = State.DEAD
	health = 0.0
	velocity = Vector2.ZERO
	remove_from_group(&"monster")
	collision_layer = 0
	collision_mask = 0
	_bar_left = 0.0
	_bar.queue_redraw()
	_sprite.modulate = Color.WHITE
	_play(&"death", true)
	for drop: Array in data.roll_drops(_rng):
		for n in int(drop[1]):
			_drop(drop[0] as ItemData)
	died.emit(self)
	var t := create_tween()
	t.tween_interval(1.6)
	t.tween_property(_sprite, ^"modulate:a", 0.0, 0.6)
	t.tween_callback(queue_free)


func _drop(item: ItemData) -> void:
	var pickup := Node2D.new()
	pickup.set_script(PICKUP)
	pickup.set(&"item", item)
	pickup.position = position
	get_parent().add_child(pickup)
	var a := randf() * TAU
	pickup.call(&"pop", Vector2(cos(a), sin(a)) * randf_range(10.0, 22.0))


# ---------------------------------------------------------------- look

func _face(dir: Vector2) -> void:
	if absf(dir.x) > absf(dir.y) * 0.8:
		facing = &"east" if dir.x > 0.0 else &"west"
	else:
		facing = &"south" if dir.y > 0.0 else &"north"


## Plays "<anim>_<facing>" (west mirrored from east if needed), or plain "<anim>" for one-view monsters.
func _play(anim: StringName, restart: bool = false) -> void:
	var frames := _sprite.sprite_frames
	var f := facing
	var flip := false
	if f == &"west" and data.mirror_west:
		f = &"east"
		flip = true
	var full := StringName("%s_%s" % [anim, f])
	var anim_name := full if frames.has_animation(full) else anim
	if not frames.has_animation(anim_name):
		return
	_sprite.flip_h = flip
	if _sprite.animation != anim_name or restart:
		_sprite.play(anim_name)
		if restart:
			_sprite.frame = 0


func _animate(delta: float, moving: bool) -> void:
	if state == State.ATTACK:
		_play(&"attack")
		return
	_play(&"walk")
	_sprite.speed_scale = 1.0 if moving else 0.35 # a slow shuffle / breath when standing
	if data.bouncy:
		_hop += delta * (9.0 if moving else 3.0)
		var s := sin(_hop)
		if moving:
			_sprite.position = Vector2(0, -absf(s) * 3.0)
			_sprite.scale = Vector2(1.0 - 0.1 * absf(s), 1.0 + 0.12 * absf(s))
		else:
			_sprite.position = Vector2.ZERO
			_sprite.scale = Vector2(1.0 + 0.05 * s, 1.0 - 0.05 * s)


func _on_frame_changed() -> void:
	if state == State.ATTACK and data.attack_hit_frame >= 0 and not _hit_done \
			and _sprite.frame == data.attack_hit_frame:
		_land_hit()


func _on_animation_finished() -> void:
	if state == State.ATTACK and _sprite.animation.begins_with("attack"):
		if not _hit_done:
			_land_hit()
		_end_attack()


func _draw_bar() -> void:
	if _bar_left <= 0.0 or state == State.DEAD:
		return
	var w := 18.0
	var at := Vector2(-w / 2.0, -data.bar_height)
	var a := clampf(_bar_left, 0.0, 1.0)
	_bar.draw_rect(Rect2(at - Vector2(1, 1), Vector2(w + 2, 4)), Color(0.05, 0.04, 0.03, 0.85 * a))
	_bar.draw_rect(Rect2(at, Vector2(w * clampf(health / data.max_health, 0.0, 1.0), 2)), Color(0.78, 0.2, 0.16, a))


func _spawn_number(amount: float) -> void:
	var n := Node2D.new()
	n.z_index = 30
	n.position = position + Vector2(randf_range(-4, 4), -data.bar_height - 4)
	var text := str(roundi(amount)) if amount >= 1.0 else str(snappedf(amount, 0.1))
	var life := [0.0]
	n.draw.connect(func() -> void:
		var a := clampf(1.4 - life[0] * 1.6, 0.0, 1.0)
		n.draw_string_outline(FONT, Vector2(-8, 0), text, HORIZONTAL_ALIGNMENT_CENTER, 16, 8, 2, Color(0.1, 0.05, 0.04, a))
		n.draw_string(FONT, Vector2(-8, 0), text, HORIZONTAL_ALIGNMENT_CENTER, 16, 8, Color(1.0, 0.88, 0.55, a)))
	get_parent().add_child(n)
	var t := n.create_tween()
	t.tween_method(func(v: float) -> void:
		life[0] = v
		n.position.y -= 0.35
		n.queue_redraw(), 0.0, 0.9, 0.9)
	t.tween_callback(n.queue_free)
