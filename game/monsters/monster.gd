class_name Monster
extends CharacterBody2D
## A basic monster of the forest (stats, drops and looks in its MonsterData). It idles and wanders
## around where it spawned, notices the player within aggro_radius and hunts him, attacks in reach
## (a short tell, then the hit lands if he is still close), and gives up when he gets away or it is
## led too far from home. Hits knock it back, flash it and show its health bar; at 0 health it plays
## its death, scatters its drops (ItemPickup) and fades. Monsters far from the player sleep (no
## processing, hidden). Group: monster. Physics layer: enemies.
## Combat (docs/combat.md): receive_hit() takes a DamageCalc hit: health, poise (a break interrupts it
## and leaves it vulnerable, shown procedurally: wobble, tilt, flashing outline, dizzy stars), a
## stagger only if the attack is strong enough for its stagger / interruption resistance, crowd control
## through diminishing returns (CrowdControlRules), status effects (StatusEffects child) and hitstop.

signal died(monster: Monster)
## Its poise ran out (it is interrupted and vulnerable for data.vulnerable_time).
signal poise_broken(monster: Monster)
## Its armor was weakened (or weakened anew) for `seconds`.
signal armor_weakened(monster: Monster, seconds: float)
signal status_shown(monster: Monster, look: StringName, seconds: float)
## Any damage taken (after mitigation).
signal damaged(monster: Monster, amount: float)

enum State { IDLE, WANDER, CHASE, ATTACK, HURT, DEAD, BROKEN, STUNNED }

const FONT := preload("res://assets/fonts/silkscreen.woff2")
const PICKUP := preload("res://game/items/item_pickup.gd")
## Only monsters this close to the player think and draw (pixels).
const ACTIVE_RANGE := 460.0
const BAR_TIME := 4.0
const STRIKE_TIME := 0.14 ## s an attack can connect from its hit frame (it covers the lunge)
const STRIKE_ARC := 65.0 ## degrees either side of its aim
const TURN_LIMIT := 35.0 ## degrees it can still correct its aim when the blow lands
const PLAYER_RADIUS := 6.0 ## attack_range and hit_reach are centre to centre for a body of body_radius + this
const PLAYER_GROUND := Vector2(7.0, 5.0) ## the ground he takes up (half width, half depth)
const COVER := 0.35 ## standing in front of him (south) it keeps this much of its height further off, so he shows
const PUSH_SPEED := 150.0 ## px/s it is shoved out of the player's space
const PACK_PUSH := 70.0 ## px/s monsters shove each other apart
const PACK_DEPTH := 5.0 ## extra depth between two monsters, so one isn't drawn over the other
const DARK_BONUS := 1.3 ## the corrupted hit this much harder in the dark
const LIGHT_WOUND := 0.3 ## and take this much more harm in the light
const ANGER_TIME := 6.0
const ATTACK_LIMIT := 3.0 ## s: no attack lasts longer (a safety net)
const CLIMB := 10.0 ## px up a fort's stairs it can still reach him
const LAYER_ENEMIES := 4 # physics layer 3
const MASK := WaterRules.SOLID | 128 # world, stairs (monsters keep off each other in _keep_apart)
const CC_RULES_PATH := "res://data/combat/crowd_control.tres"

@export var data: MonsterData
var kin: MonsterData ## its kind (an elite's `data` is his own: Elites.lift)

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
var _going: Vector2 = Vector2.ZERO ## its own speed; on ice it trails behind what it wants
var _bar_left: float = 0.0
var _flash: float = 0.0
var _hop: float = 0.0
## F3 (debug_skeleton): draws every monster's hit area, and its reach while it attacks.
static var show_hit_areas: bool = false
var _areas_drawn: bool = false
var _aim := Vector2.DOWN # the direction its attack is committed to
var _strike_left: float = 0.0 # seconds its bite / blow stays dangerous
var _anger: float = 0.0 # seconds it keeps after whoever hurt it, however far from home
var _player: Player # the knight it minds: the nearest one
var _look_left: float = 0.0
## Co-op: its number in the session, and whether it only mirrors the host's monster (Coop).
var net_id: int = 0
var puppet: bool = false
var _goal: Vector2
var frenzied: bool = false ## it is night (Frenzy); `calm`: its numbers by day
var calm: MonsterData
var _rage_look: float = 0.0
## Poise left (refills to data.max_poise after a break).
var poise: float = 1.0
var statuses: StatusEffects
var _cc: CrowdControlRules.Tracker
var _poise_wait: float = 0.0 # seconds before poise regenerates
var _hitstop: float = 0.0
var _fx: Node2D # dizzy stars over its head while broken / stunned
var _fx_time: float = 0.0
var _weak_left: float = 0.0 # seconds its cracked-armor mark still shows


func _ready() -> void:
	if kin == null:
		kin = data
	add_to_group(&"monster")
	# Moves in the physics step: interpolated so it doesn't shake against the smooth camera on screens
	# faster than 60 Hz (the rest of the world has interpolation off, see the build script).
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	reset_physics_interpolation.call_deferred()
	_rng.randomize()
	home = global_position
	health = data.max_health
	poise = data.max_poise
	var rules := load(CC_RULES_PATH) as CrowdControlRules if ResourceLoader.exists(CC_RULES_PATH) else null
	_cc = CrowdControlRules.Tracker.new(rules if rules else CrowdControlRules.new())
	statuses = StatusEffects.new()
	statuses.name = "Statuses"
	statuses.owner_target = self
	statuses.resistances = data.status_resistances
	add_child(statuses)
	statuses.effect_added.connect(_on_status)
	statuses.effect_refreshed.connect(_on_status)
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
	if data.corrupted:
		_sprite.self_modulate = Color(1.45, 1.25, 1.6) # a glimmer of its own in the dark
	_bar = Node2D.new()
	_bar.name = "HealthBar"
	_bar.z_index = 20
	_bar.draw.connect(_draw_bar)
	add_child(_bar)
	_fx = Node2D.new()
	_fx.name = "StatusFX"
	_fx.z_index = 21
	_fx.draw.connect(_draw_fx)
	add_child(_fx)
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
	if show_hit_areas or _areas_drawn:
		_areas_drawn = show_hit_areas
		_fx.queue_redraw()
	if state == State.DEAD:
		return
	_rage_look -= delta
	if _rage_look <= 0.0:
		_rage_look = 0.5
		if visible or frenzied:
			Frenzy.mind(self)
	if puppet:
		_mirror(delta)
		return
	_look_left -= delta
	if _asleep and _look_left > 0.0 and is_instance_valid(_player):
		return # (looked a moment ago: nobody near)
	if _look_left <= 0.0 or not is_instance_valid(_player):
		_look_left = 0.4
		_player = _nearest_player()
	_step += 1
	if _asleep or _step % 4 == 0: # (every step would be a waste)
		var awake := ACTIVE_RANGE * (1.0 / CameraZoom.FARTHEST if Coop.active() else CameraZoom.wide()) # a mate may have zoomed out
		var near := _player != null and global_position.distance_to(_player.global_position) < awake
		var own := get_tree().get_first_node_in_group(&"player") as Player if Coop.active() else _player
		visible = near and own != null and global_position.distance_to(own.global_position) < awake and not (Wilds.is_flat(get_tree()) and Wilds.is_wild(global_position))
		_asleep = not near
		if not near:
			_look_left = minf(_look_left, 0.15)
			return # asleep while far away
	_awake_now()
	if state in [State.IDLE, State.WANDER] and _knock == Vector2.ZERO and _step % 4 != 0 and not _heeds() and not _on_screen(40.0):
		return # (about its own business, and nobody sees it)
	if _hitstop > 0.0: # frozen for a moment by a heavy hit (weight)
		_hitstop -= delta
		_sprite.speed_scale = 0.0
		return
	_update_poise(delta)
	_attack_cd = maxf(_attack_cd - delta, 0.0)
	_anger = maxf(_anger - delta, 0.0)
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
			want = _chase_way(delta)
		State.ATTACK:
			_attacking(delta)
		State.HURT, State.STUNNED:
			if _timer <= 0.0:
				state = State.CHASE
		State.BROKEN:
			if _timer <= 0.0:
				_recover_from_break()
	want *= _speed_factor()
	var ice := not data.sure_on_ice and Seasons.slippery(get_tree(), global_position)
	_going = _going.move_toward(want, 110.0 * delta) if ice else want # on ice it slides past him
	velocity = _keep_apart(_going + _knock, delta)
	_knock = _knock.move_toward(Vector2.ZERO, (260.0 if ice else 700.0) * delta)
	_go(delta)
	if want.length() > 1.0 and state != State.ATTACK:
		_face(want)
	_animate(delta, want.length() > 1.0)
	_fade_marks(delta)
	_animate_dazed(delta)


## One step of the way. On open ground (nothing solid near: looked at a few times a second) it just goes there; feeling its way along things
## (move_and_slide) is by far the dearest part of a monster, and a horde has twenty of them.
func _go(delta: float) -> void:
	if velocity.length_squared() < 0.04:
		_went = Vector2.ZERO
		return
	_open_left -= delta
	if _open_left <= 0.0:
		_open_left = 0.18
		var q := PhysicsShapeQueryParameters2D.new()
		if _feeler == null:
			_feeler = CircleShape2D.new()
		_feeler.radius = data.body_radius + 8.0 + maxf(velocity.length(), data.chase_speed) * 0.2
		q.shape = _feeler
		q.transform = Transform2D(0.0, global_position)
		q.collision_mask = collision_mask
		q.exclude = [get_rid()]
		_open_ground = get_world_2d().direct_space_state.intersect_shape(q, 1).is_empty()
	if _open_ground and velocity.length() < 260.0:
		global_position += velocity * delta
		_went = velocity
	else:
		move_and_slide()
		_went = get_real_velocity()


var _step: int = randi() % 4
var _open_ground: bool = false
var _open_left: float = 0.0
var _feeler: CircleShape2D
var _went := Vector2.ZERO ## how fast it really got on


## It has just noticed something and needs every step, seen or not.
func _heeds() -> bool:
	return false


func _on_screen(more: float) -> bool:
	return visible and Rect2(Vector2.ZERO, get_viewport_rect().size).grow(more * CameraZoom.now).has_point(get_global_transform_with_canvas().origin)


## Those that stand within 80 px of it (looked up a few times a second).
func close_ones() -> Array[Monster]:
	var step := Engine.get_physics_frames()
	if step - _close_at >= 6:
		_close_at = step
		_close.clear()
		for other in awake():
			if is_instance_valid(other) and other != self and absf(other.global_position.x - global_position.x) < 80.0 and absf(other.global_position.y - global_position.y) < 80.0:
				_close.append(other)
	return _close


var _close: Array[Monster] = []
var _close_at: int = -100 + randi() % 6


## Where it wants to go while it is after him, px a second.
func _chase_way(_delta: float) -> Vector2:
	var to := _player.global_position - global_position
	if room_to_player() > _from_edge(data.attack_range) * 0.6:
		return to.normalized() * data.chase_speed
	_face(to) # close enough: it squares up instead of walking into him
	return Vector2.ZERO


func _attacking(delta: float) -> void:
	if data.attack_hit_frame < 0 and not _hit_done and _timer <= 0.0:
		_land_hit()
	if _hit_done and _timer <= -0.35 and data.attack_hit_frame < 0:
		_end_attack()
	elif _timer < -ATTACK_LIMIT:
		_end_attack()
	_strike(delta)


## What a mate's copy has to know of its clip (Coop), and which of its kind it is (its look is drawn from that number).
func net_frame() -> int:
	return _sprite.frame


func look_number() -> int:
	return 0


## The bars and the red flash wear off.
func _fade_marks(delta: float) -> void:
	if _bar_left > 0.0:
		_bar_left -= delta
		_bar.queue_redraw()
	if _flash > 0.0:
		_flash = maxf(_flash - delta * 6.0, 0.0)
		_sprite.modulate = Color(1, 1, 1).lerp(Color(2.2, 0.9, 0.9), _flash)
	if _weak_left > 0.0:
		_weak_left -= delta
		if _weak_left < 1.1:
			_fx.queue_redraw()


var _asleep: bool = false
static var _awake: Array[Monster] = []
static var _awake_before: Array[Monster] = []
static var _awake_step: int = -1


func _awake_now() -> void:
	var step := Engine.get_physics_frames()
	if step != _awake_step:
		if step - _awake_step > 1:
			_awake.clear()
		_awake_step = step
		_awake_before = _awake
		_awake = []
	_awake.append(self)


## Those that were awake a step ago: all that can stand in each other's way. (Looking through every monster of the forest for each one was dear.)
static func awake() -> Array[Monster]:
	return _awake_before


## Monsters stand neither inside him nor inside each other: movement into that space slides along its
## edge, and one already in it is shoved out (he can walk into them and dash through; they never block him).
func _keep_apart(v: Vector2, delta: float) -> Vector2:
	var step := maxf(delta, 0.001)
	if state != State.ATTACK: # an attacker holds its ground; the others make way
		for other in close_ones():
			if not is_instance_valid(other) or other.state == State.DEAD or absf(other.global_position.x - global_position.x) > 60.0 \
					or absf(other.global_position.y - global_position.y) > 60.0:
				continue
			var size := data.ground(facing) + other.data.ground(other.facing) + Vector2(0, PACK_DEPTH)
			var away := global_position - other.global_position
			if away.length() < 0.5:
				away = Vector2.RIGHT.rotated(float(get_instance_id() % 628) / 100.0)
			var room := away.length() - _edge(size, away)
			if room > 1.0:
				continue
			var out := (away / (size * size)).normalized()
			var into := minf(v.dot(out), 0.0)
			v -= out * into
			if into < -1.0 and state == State.CHASE: # someone in the way: go round
				var side := out.orthogonal()
				var turn := side.dot(_player.global_position - global_position)
				if absf(turn) < 4.0:
					turn = 1.0 if get_instance_id() % 2 == 0 else -1.0
				v += side * signf(turn) * -into * 0.8
			if room < 0.0:
				v += out * minf(-room * 0.5 / step, PACK_PUSH)
	for who in Coop.players(get_tree()):
		v = _keep_off(who, v, step)
	return v


func _keep_off(who: Player, v: Vector2, step: float) -> Vector2:
	if who.is_knocked_out() or who.in_boat() or who.is_dashing() or who.is_flying() or who.on_boards:
		return v
	var space := _player_space(who)
	var from_him := global_position - who.global_position
	if from_him.length() < 0.5:
		from_him = -_aim
	var gap := from_him.length() - _edge(space, from_him)
	if gap > 1.0:
		return v
	var normal := (from_him / (space * space)).normalized()
	v -= normal * minf(v.dot(normal), 0.0)
	if gap < 0.0:
		v += normal * minf(-gap / step, PUSH_SPEED)
	return v


## Distance from an ellipse's middle to its edge toward `dir` (`half`: half width and half depth).
static func _edge(half: Vector2, dir: Vector2) -> float:
	var d := dir.normalized()
	return 1.0 / maxf((d / half).length(), 0.001)


## The space round his feet that it stays out of (half width, half depth), for how it faces and whether it
## stands in front of him, where its body would hide him.
func _player_space(who: Player) -> Vector2:
	var space := data.ground(facing) + PLAYER_GROUND
	if global_position.y > who.global_position.y:
		space.y += data.hurt_box(facing).size.y * COVER
	return space


## Pixels between its body and his (0 = touching), whichever way its body lies.
func room_to_player() -> float:
	var away := global_position - _player.global_position
	return away.length() - _edge(_player_space(_player), away) if away.length() > 0.5 else -PLAYER_RADIUS


## attack_range / hit_reach (between centres) as a distance from the edge of its body.
func _from_edge(distance: float) -> float:
	return maxf(distance - data.body_radius - PLAYER_RADIUS, 2.0)


## Its hit area in the world now (see MonsterData.hurt_side / hurt_front).
func hurt_box() -> Rect2:
	var box := data.hurt_box(facing)
	box.position += global_position
	return box


## The knight to mind: the nearest one on his feet, but it stays with the one it is after unless another is
## clearly nearer.
func _nearest_player() -> Player:
	var best: Player = null
	var best_d := INF
	for who in Coop.players(get_tree()):
		var d := global_position.distance_to(who.global_position)
		if who.is_knocked_out() or who.health <= 0.0 or who.is_flying() or who.unseen > 0.0:
			d += 5000.0
		elif who == _player and state in [State.CHASE, State.ATTACK]:
			d -= 30.0
		if d < best_d:
			best_d = d
			best = who
	return best


# ---------------------------------------------------------------- co-op: mirroring the host's monster

## News from the host (Coop._monster_news).
func heard(at: Vector2, new_state: int, new_facing: StringName, aim: Vector2, new_health: float, new_poise: float, frame: int) -> void:
	if state == State.DEAD:
		return
	_goal = at
	if global_position.distance_to(at) > 80.0:
		global_position = at
		reset_physics_interpolation()
	var before := state
	state = new_state as State
	facing = new_facing
	_aim = aim
	health = new_health
	poise = new_poise
	if state == State.ATTACK and (before != State.ATTACK or frame < _sprite.frame - 3):
		_sprite.position = Vector2.ZERO
		_sprite.scale = Vector2.ONE
		_play(&"attack", true)
		_sprite.frame = frame
	elif state == State.BROKEN and before != State.BROKEN:
		_fx_time = 0.0
		_timer = data.vulnerable_time


func _mirror(delta: float) -> void:
	_player = get_tree().get_first_node_in_group(&"player") as Player
	if _hitstop > 0.0:
		_hitstop -= delta
		_sprite.speed_scale = 0.0
		return
	_timer -= delta
	var before := global_position
	global_position = global_position.lerp(_goal, 1.0 - exp(-14.0 * delta))
	_animate(delta, before.distance_to(global_position) > 0.12)
	_fade_marks(delta)
	_animate_dazed(delta)


## A hit the host counted: the number, the flash and the bars.
func show_damage(amount: float) -> void:
	_bar_left = BAR_TIME
	_flash = 1.0
	_spawn_number(amount)
	_bar.queue_redraw()


## Decides what to do: hunt the player when he is near (and it isn't too far from home), else roam.
func _think() -> void:
	if state in [State.ATTACK, State.HURT, State.BROKEN, State.STUNNED]:
		return
	var alive := _player.health > 0.0
	var d := global_position.distance_to(_player.global_position)
	var from_home := global_position.distance_to(home)
	if state == State.CHASE:
		if not alive or (_anger <= 0.0 and (d > data.aggro_radius * 1.8 or from_home > data.leash_radius)):
			_wander(home + Vector2(randf_range(-20, 20), randf_range(-20, 20)))
		elif room_to_player() <= _from_edge(data.attack_range) and _attack_cd <= 0.0 and _player.lift <= CLIMB:
			_start_attack()
	elif alive and d <= data.aggro_radius and from_home <= data.leash_radius:
		state = State.CHASE
	elif state == State.IDLE and _timer <= 0.0:
		var a := randf() * TAU
		_wander(home + Vector2(cos(a), sin(a)) * randf_range(16.0, 60.0))


## It goes for whoever is nearest at once.
func provoke() -> void:
	_anger = ANGER_TIME * 3.0
	state = State.CHASE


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
	_strike_left = 0.0
	_aim = (_player.global_position - global_position).normalized()
	_face(_aim)
	_sprite.scale = Vector2.ONE
	_sprite.position = Vector2.ZERO
	_play(&"attack", true)


## The moment the attack lands: it lunges where it aimed (corrected a little toward him) and is
## dangerous for STRIKE_TIME; he is hurt once if he is in reach in front of it (_strike).
func _land_hit() -> void:
	_hit_done = true
	var to := _player.global_position - global_position
	if to.length() > 0.5:
		var turn := deg_to_rad(TURN_LIMIT)
		_aim = _aim.rotated(clampf(_aim.angle_to(to), -turn, turn))
	if data.lunge_speed > 0.0:
		_knock = _aim * data.lunge_speed
	_strike_left = STRIKE_TIME
	_strike(0.0)


func _strike(delta: float) -> void:
	if _strike_left <= 0.0:
		return
	_strike_left -= delta
	if _player.health > 0.0 and can_reach_player():
		_strike_left = 0.0 # one hit an attack (a dash or a block uses it up too)
		_player.take_hit(data.damage * (DARK_BONUS if data.corrupted and not NightVision.lit(get_tree(), _player.global_position) else 1.0), global_position, self)


## Is he within hit_reach and in front of its aim?
func can_reach_player() -> bool:
	if _player.lift > CLIMB:
		return false # up on a wall
	var to := _player.global_position - global_position
	var d := to.length()
	return room_to_player() <= _from_edge(data.hit_reach) and (d <= data.body_radius + 2.0 or rad_to_deg(absf(_aim.angle_to(to))) <= STRIKE_ARC)


func _end_attack() -> void:
	_attack_cd = data.attack_cooldown
	state = State.CHASE
	_play(&"walk")


## Takes plain damage (already final: no poise, armor or statuses; used by old callers and tests):
## knocks it back and staggers it like a light hit. Returns the damage dealt.
func take_hit(amount: float, from: Vector2) -> float:
	if state == State.DEAD:
		return 0.0
	_apply_damage(amount)
	if state != State.DEAD:
		_knockback(from, data.knockback)
		_try_stagger(1.0)
	return amount


## Takes a hit from an attack, already worked out by DamageCalc against defense(): health, poise,
## stagger, knockback, crowd control and status effects, and a short hitstop. Returns the damage dealt.
func receive_hit(hit: DamageCalc.Hit, from: Vector2) -> float:
	if state == State.DEAD:
		return 0.0
	if puppet: # the host works it out; here only the blow is felt
		_flash = 1.0
		if hit.attack:
			_hitstop = maxf(_hitstop, hit.attack.hitstop)
		Coop.me.hit_monster(self, hit, from)
		return hit.health_damage
	var attack := hit.attack
	var was_attacking := state == State.ATTACK # winding up or swinging: interrupt bonuses apply
	_apply_damage(hit.health_damage, hit.crit)
	if state == State.DEAD:
		return hit.health_damage
	if attack:
		if attack.hitstop > 0.0:
			_hitstop = maxf(_hitstop, attack.hitstop * (0.4 if hit.again else 1.0))
		if hit.again:
			return hit.health_damage
		if attack.draws > 0.0:
			_drag(from, attack.draws)
		else:
			_knockback(from, attack.knockback * data.knockback / 120.0, attack.knock_category)
		if attack.launch > 0.0:
			throw_up(attack.launch)
		var dominant := _dominant_type(hit.by_type)
		for i in attack.status_effects.size():
			statuses.apply(attack.status_effects[i], attack.status_amount(i), hit.source, dominant, hit.health_damage)
		if attack.crowd_control != &"" and attack.cc_duration > 0.0:
			apply_crowd_control(attack.crowd_control, attack.cc_duration, hit.source)
	var poise_damage := hit.poise_damage
	if attack and was_attacking:
		poise_damage *= 1.0 + attack.interrupt_poise_bonus
	_take_poise(poise_damage)
	if state not in [State.BROKEN, State.STUNNED, State.DEAD] and attack:
		_try_stagger(attack.stagger_power)
	return hit.health_damage


## What its defences are right now (data, plus statuses, plus the vulnerable bonus while broken).
func defense() -> DamageCalc.Defense:
	var d := DamageCalc.Defense.new()
	d.multipliers = data.multipliers
	d.armor = data.armor + statuses.modifier(&"armor")
	d.armor_reduction = statuses.modifier(&"armor_reduction")
	d.armor_weakened = statuses.modifier(&"armor_weakened")
	d.damage_taken = statuses.modifier(&"damage_taken") + (data.vulnerable_damage_bonus if state == State.BROKEN else 0.0) \
		+ (LIGHT_WOUND if data.corrupted and NightVision.lit(get_tree(), global_position) else 0.0)
	d.poise_resistance = data.poise_resistance
	d.poise_taken = statuses.modifier(&"poise_taken")
	d.poise_broken = state == State.BROKEN
	return d


## Applies crowd control of `category` (stun, freeze, root, slow...) for up to `duration` seconds,
## shortened by its resistance and diminishing returns. Returns the seconds actually applied.
func apply_crowd_control(category: StringName, duration: float, _source: Node = null) -> float:
	if state == State.DEAD:
		return 0.0
	if data.is_boss and category in [&"stun", &"freeze"]:
		return 0.0 # bosses are never stunned outright: they only take the hit's poise damage
	var got := _cc.apply(category, duration, _now(), data.resists(category))
	if got <= 0.0:
		return 0.0
	if category in [&"stun", &"freeze"] and state != State.BROKEN:
		_interrupt()
		state = State.STUNNED
		_timer = got
	return got


func _on_status(effect: StatusEffectData) -> void:
	if effect.stat == &"armor_weakened" and state != State.DEAD:
		show_weakened(effect.duration)
		armor_weakened.emit(self, effect.duration)
	if effect.look != &"" and state != State.DEAD:
		show_status(effect.look, effect.duration)
		status_shown.emit(self, effect.look, effect.duration)


## Shows that its armor is weakened: chips fly, and a cracked shield stands by its health bar for `seconds`. (A
## creature without armor has none to lose.) In co-op a guest's copy is told by the host.
func show_weakened(seconds: float) -> void:
	if data.armor <= 0.0:
		return
	_weak_left = seconds
	ImpactFx.spawn(get_parent(), hurt_box().get_center(), Vector2.UP, &"sunder", 1.0)
	_fx.queue_redraw()


## Specks of an element play on it while it burns, freezes, bleeds ... (StatusEffectData.look). In co-op a guest's copy is told by the host.
func show_status(look: StringName, seconds: float) -> void:
	StatusLook.put(self, look, seconds)


func is_weakened() -> bool:
	return _weak_left > 0.0


## A damage-over-time tick from one of its status effects.
func receive_status_tick(effect: StatusEffectData, by_type: Dictionary, _source: Node) -> void:
	if state == State.DEAD:
		return
	var hit := DamageCalc.resolve_tick(by_type, defense(), effect.dot_uses_armor)
	_apply_damage(hit.health_damage)


func crowd_control_tracker() -> CrowdControlRules.Tracker:
	return _cc


## Freezes it in place for `seconds` (hit weight).
func hitstop(seconds: float) -> void:
	_hitstop = maxf(_hitstop, seconds)
	if puppet:
		Coop.ask(&"stop", [net_id, seconds])


## Poise damage from outside an attack (his shield turning a blow).
func take_poise(amount: float) -> void:
	if puppet:
		Coop.ask(&"poise", [net_id, amount])
		return
	if state != State.DEAD:
		_take_poise(amount * clampf(1.0 - data.poise_resistance, 0.0, 1.0))


## Whoever strikes a hunter under a boon may get something back (Iron Bulwark): `effect` on it, and a push of `push` away from `from`.
func be_marked(effect: StatusEffectData, push: float, from: Vector2) -> void:
	if puppet:
		Coop.ask(&"mark", [net_id, effect.resource_path if effect else "", push, from])
		return
	if state == State.DEAD:
		return
	if effect:
		statuses.apply(effect)
	if push > 0.0:
		_knockback(from, push * data.knockback / 120.0)


func is_broken() -> bool:
	return state == State.BROKEN


## Damage this monster would take from a hit with `item` (base damage x its element multiplier).
func damage_from(base_damage: float, element: StringName) -> float:
	return base_damage * data.multiplier(element)


func _apply_damage(amount: float, crit: bool = false) -> void:
	if amount <= 0.0:
		return
	health -= amount
	_anger = ANGER_TIME
	_bar_left = BAR_TIME
	_flash = 1.0
	_spawn_number(amount, crit)
	_bar.queue_redraw()
	damaged.emit(self, amount)
	if health <= 0.0:
		_die()


func _knockback(from: Vector2, strength: float, category: StringName = &"knockback") -> void:
	var k := _cc.apply(category, strength, _now(), data.resists(category))
	if k > 0.0:
		_knock = (global_position - from).normalized() * k


## Dragged toward him (a hooked axe), never past him; the heavy ones hardly move.
func _drag(to: Vector2, strength: float) -> void:
	if data.is_boss:
		return
	var k := _cc.apply(&"pull", strength, _now(), data.resists(&"pull")) * clampf(data.knockback / 120.0, 0.0, 1.0)
	if k > 0.0 and global_position.distance_to(to) > 20.0:
		_knock = (to - global_position).normalized() * k


## Off its feet and down again (Rising Judgment, Rising Knuckle): only what is light enough; the others just take the blow.
func throw_up(height: float) -> void:
	if data.is_boss or data.stagger_resistance > 2.0:
		return
	var s := _cc.apply(&"launch", 1.0, _now(), data.resists(&"launch"))
	if s <= 0.0:
		return
	var high := height * s * clampf(1.6 - data.max_health / 90.0, 0.35, 1.0)
	var up := 0.11 + high * 0.006
	apply_crowd_control(&"stun", up * 2.0 + 0.15)
	rise(high, up)
	thrown_up.emit(self, high, up)


## Only how it looks (told to the others in co-op).
func rise(high: float, up: float) -> void:
	for node in get_children():
		if node is CanvasItem and not node is CollisionShape2D and (node is Sprite2D or node is AnimatedSprite2D or node.has_meta(&"body")):
			var n := node as Node2D
			if n.has_meta(&"up"):
				continue
			n.set_meta(&"up", true)
			var at := n.position.y
			var tw := n.create_tween()
			tw.tween_property(n, "position:y", at - high, up).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
			tw.tween_property(n, "position:y", at, up * 1.1).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
			tw.tween_callback(func() -> void: n.remove_meta(&"up"))


signal thrown_up(who: Monster, high: float, up: float)


## Which way it looks, and how it moves, px a second (attacks from behind, or against one that comes).
func looks() -> Vector2:
	return _aim if state == State.ATTACK else Player.facing_vector(facing)


func going() -> Vector2:
	return velocity


## A hit interrupts it only if strong enough (bosses only by poise breaks); diminishing returns
## shorten repeated staggers, so fast weapons can't lock it.
func _try_stagger(power: float) -> void:
	if data.is_boss:
		return
	var need := data.interrupt_resistance if state == State.ATTACK else data.stagger_resistance
	if power < need:
		return
	var t := _cc.apply(&"stagger", data.stagger_time, _now(), data.resists(&"stagger"))
	if t <= 0.0:
		return
	_interrupt()
	state = State.HURT
	_timer = t


func _take_poise(amount: float) -> void:
	if amount <= 0.0 or state == State.BROKEN:
		return
	poise -= amount
	_poise_wait = data.poise_regen_delay
	if poise <= 0.0:
		_break_poise()


func _break_poise() -> void:
	poise = 0.0
	_interrupt()
	state = State.BROKEN
	_timer = data.vulnerable_time
	_fx_time = 0.0
	poise_broken.emit(self)


func _recover_from_break() -> void:
	poise = data.max_poise
	state = State.CHASE
	_sprite.rotation = 0.0
	_sprite.position = Vector2.ZERO
	_sprite.modulate = Color.WHITE
	_fx.queue_redraw()


func _update_poise(delta: float) -> void:
	if state == State.BROKEN:
		return
	if _poise_wait > 0.0:
		_poise_wait -= delta
	elif poise < data.max_poise:
		poise = minf(poise + data.poise_regen * delta, data.max_poise)


func _interrupt() -> void:
	_strike_left = 0.0
	if _sprite.animation.begins_with("attack"):
		_play(&"walk")
	if state == State.ATTACK:
		_attack_cd = data.attack_cooldown * 0.5
	if state == State.STUNNED:
		_sprite.rotation = 0.0


func _speed_factor() -> float:
	if state in [State.BROKEN, State.STUNNED] or statuses.has(&"root"):
		return 0.0
	var more := statuses.modifier(&"speed")
	return maxf(1.0 + (more * (1.0 - data.resists(&"slow")) if more < 0.0 else more), 0.1) # (what can't be held can't be slowed much either)


func _dominant_type(by_type: Dictionary) -> StringName:
	var best := &""
	var most := -1.0
	for t: StringName in by_type:
		if float(by_type[t]) > most:
			most = float(by_type[t])
			best = t
	return best


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


func _die() -> void:
	state = State.DEAD
	health = 0.0
	velocity = Vector2.ZERO
	remove_from_group(&"monster")
	collision_layer = 0
	collision_mask = 0
	_bar_left = 0.0
	_bar.queue_redraw()
	_strike_left = 0.0
	_sprite.modulate = Color.WHITE
	_sprite.rotation = 0.0
	_sprite.position = Vector2.ZERO
	_sprite.scale = Vector2.ONE
	_sprite.speed_scale = 1.0 # a hitstop or a daze may have left it slow or frozen
	statuses.clear()
	_weak_left = 0.0
	_fx.queue_redraw()
	_play(&"death", true)
	for drop: Array in data.roll_drops(_rng):
		for n in int(drop[1]):
			_drop(drop[0] as ItemData)
	died.emit(self)
	var t := create_tween()
	t.tween_interval(_stays())
	t.tween_property(_sprite, ^"modulate:a", 0.0, 0.6)
	t.tween_callback(queue_free)


## Seconds it lies there before it fades.
func _stays() -> float:
	return 1.6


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
	if not frames.has_animation(anim_name): # drawn from one side only (some deaths)
		for side: String in ["east", "south"]:
			if frames.has_animation("%s_%s" % [anim, side]):
				anim_name = StringName("%s_%s" % [anim, side])
				break
	if not frames.has_animation(anim_name):
		return
	_sprite.flip_h = flip
	if _sprite.animation != anim_name or restart:
		_sprite.play(anim_name)
		if restart:
			_sprite.frame = 0


func _animate(delta: float, moving: bool) -> void:
	if state in [State.BROKEN, State.STUNNED]:
		_play(&"walk")
		_sprite.speed_scale = 0.15
		return
	if state == State.ATTACK:
		_play(&"attack")
		_sprite.speed_scale = 1.0 # a hitstop or a slow idle must not leave the attack crawling or frozen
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
	if not puppet and state == State.ATTACK and data.attack_hit_frame >= 0 and not _hit_done \
			and _sprite.frame == data.attack_hit_frame:
		_land_hit()


func _on_animation_finished() -> void:
	if not puppet and state == State.ATTACK and _sprite.animation.begins_with("attack"):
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
	if data.max_poise > 0.0: # poise: a thin pale bar under the health
		_bar.draw_rect(Rect2(at + Vector2(0, 2), Vector2(w * clampf(poise / data.max_poise, 0.0, 1.0), 1)), Color(0.9, 0.82, 0.55, a))


## Poise break / stun look, all procedural: the sprite wobbles and tilts, its outline flashes, and
## dizzy stars circle over its head; it straightens up when it recovers.
func _animate_dazed(delta: float) -> void:
	if state != State.BROKEN and state != State.STUNNED:
		if _sprite.rotation != 0.0:
			_sprite.rotation = 0.0
			_sprite.position = Vector2.ZERO
			_fx.queue_redraw()
		return
	_fx_time += delta
	var t := _fx_time
	var lean := 0.22 if state == State.BROKEN else 0.12
	_sprite.rotation = sin(t * 7.0) * lean * 0.5 + lean * 0.5 * signf(sin(t * 1.3) + 0.001)
	if not data.bouncy:
		_sprite.position = Vector2(sin(t * 7.0), 0.0)
	if state == State.BROKEN and _flash <= 0.0:
		var pulse := 0.5 + 0.5 * sin(t * 14.0)
		_sprite.modulate = Color(1, 1, 1).lerp(Color(1.9, 1.75, 1.1), pulse * 0.8)
	_fx.queue_redraw()


func _draw_fx() -> void:
	if show_hit_areas and state != State.DEAD:
		_fx.draw_rect(data.hurt_box(facing), Color(0.4, 1.0, 0.5, 0.9), false, 1.0)
		var ground := data.ground(facing)
		_fx.draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, ground.y / ground.x))
		_fx.draw_arc(Vector2.ZERO, ground.x, 0.0, TAU, 32, Color(0.5, 0.8, 1.0, 0.9), 1.0)
		_fx.draw_set_transform(Vector2.ZERO)
		if state == State.ATTACK:
			var live := Color(1.0, 0.25, 0.2, 0.9) if _strike_left > 0.0 else Color(1.0, 0.7, 0.2, 0.6)
			var half := deg_to_rad(STRIKE_ARC)
			_fx.draw_arc(Vector2.ZERO, _edge(ground + PLAYER_GROUND, _aim) + _from_edge(data.hit_reach), _aim.angle() - half, _aim.angle() + half, 16, live, 1.0)
	if _weak_left > 0.0 and state != State.DEAD and (_weak_left > 1.0 or fmod(_weak_left, 0.25) > 0.1): # blinks before it ends
		_draw_cracked_shield(Vector2(roundf(12.0), roundf(-data.bar_height - 3.0)))
	if state != State.BROKEN and state != State.STUNNED:
		return
	var c := Vector2(0, -data.bar_height - 8.0)
	for i in 3:
		var a := _fx_time * 4.0 + TAU * i / 3.0
		var p := c + Vector2(cos(a) * 7.0, sin(a) * 2.5)
		var col := Color(1.0, 0.9, 0.35) if state == State.BROKEN else Color(0.75, 0.85, 1.0)
		var front := sin(a) > 0.0
		col.a = 1.0 if front else 0.55
		var r := 1.5 if front else 1.0
		_fx.draw_rect(Rect2(p - Vector2(r, 0.5), Vector2(r * 2.0, 1.0)), col)
		_fx.draw_rect(Rect2(p - Vector2(0.5, r), Vector2(1.0, r * 2.0)), col)
	if state == State.BROKEN: # how long it stays open, as a little bar
		var w := 14.0 * clampf(_timer / maxf(data.vulnerable_time, 0.01), 0.0, 1.0)
		_fx.draw_rect(Rect2(c + Vector2(-7, 4), Vector2(w, 1)), Color(1.0, 0.85, 0.3, 0.9))


const CRACKED := ["ooooooo", "osslxdo", "oslxddo", "oslsxdo", "osxldo.", ".osxo..", "..oo..."]
const CRACKED_INK := {"o": Color("1b1f27"), "s": Color("9fb0c2"), "l": Color("d5dfe8"), "d": Color("5f6e80"), "x": Color("e2703a")}


func _draw_cracked_shield(at: Vector2) -> void:
	for y in CRACKED.size():
		for x in CRACKED[y].length():
			if CRACKED_INK.has(CRACKED[y][x]):
				_fx.draw_rect(Rect2(at + Vector2(x, y), Vector2.ONE), CRACKED_INK[CRACKED[y][x]])


func _spawn_number(amount: float, crit: bool = false) -> void:
	var n := Node2D.new()
	n.z_index = 30
	n.position = position + Vector2(randf_range(-4, 4), -data.bar_height - 4)
	var text := str(roundi(amount)) if amount >= 1.0 else str(snappedf(amount, 0.1))
	if crit:
		text += "!"
	var life := [0.0]
	n.draw.connect(func() -> void:
		var a := clampf(1.4 - life[0] * 1.6, 0.0, 1.0)
		n.draw_string_outline(FONT, Vector2(-20, 0), text, HORIZONTAL_ALIGNMENT_CENTER, 40, 8, 2, Color(0.1, 0.05, 0.04, a))
		n.draw_string(FONT, Vector2(-20, 0), text, HORIZONTAL_ALIGNMENT_CENTER, 40, 8, Color(1.0, 0.88, 0.55, a)))
	get_parent().add_child(n)
	var t := n.create_tween()
	t.tween_method(func(v: float) -> void:
		life[0] = v
		n.position.y -= 0.35
		n.queue_redraw(), 0.0, 0.9, 0.9)
	t.tween_callback(n.queue_free)
