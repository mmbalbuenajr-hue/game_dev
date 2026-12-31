class_name Goblin
extends Monster
## A goblin: a monster on a skeleton of pieces (GoblinRig; no two look alike: GoblinLook) that knows several things to do (MonsterData.moves) and belongs to a
## band. The weak ones have one or two plain attacks with a long tell; the strong ones have rows of them, spells and calls (docs/goblins.md).
## They fight together: never more than a few strike at the same man at once (`_may`), the others go round him; the archers and shamans stay behind. One who
## sees him wakes the rest of his band; when their leader falls the small ones run for a moment. At a camp they sit by the fire, stand guard or walk their
## round (`duty`). The base class does the rest: hits, poise, statuses, drops, co-op.

const SQUASH := 0.6 ## of a circle on the ground
const FALLEN_FOR := 16.0 ## s in which a shaman can get a dead grunt up again
const WAIT_NEAR := 40.0 ## px: those who wait for their turn go round him so far off
const RUNS_FROM := 62.0

enum Duty { ROAM, SIT, GUARD, ROUND }

var band: int = 0 ## who belongs together
var duty: Duty = Duty.ROAM
var post := Vector2.INF ## where he sits or stands guard
var watch := Vector2.DOWN ## which way he looks there
var round_way := PackedVector2Array() ## his round
var number: int = 0
var look: GoblinLook
var rig: GoblinRig

var _big: bool
var _way: String = "south"
var _look_way := Vector2.DOWN
var _move: MonsterMove
var _move_at: int = -1
var _clip: GoblinMoves.Clip
var _clock: float = 0.0
var _landed: int = 0
var _spot := Vector2.ZERO ## where his leap or his fire comes down
var _rest: Dictionary = {} # move -> seconds until he can again
var _doing: String = "idle"
var _gait: float = 0.0
var _running: bool = false ## the second half of a charge or a spin
var _run_left: float = 0.0
var _hurt_already: Array = []
var _sitting: bool = false
var _afraid: float = 0.0
var _open: float = 0.0 ## s his shield is down
var _turn: int = 1
var _wait: float = 0.0
var _leg: int = 0
var _raged: bool = false
var _notice: float = -1.0
var _stuck_for: float = 0.0
var _dodge: float = 0.0
var _trail: WeaponTrail
var _voice_in: float = 0.0
static var _dead: Array = [] # [data, number, where, band, when]


func _ready() -> void:
	number = int(get_meta(&"number", randi() % 60000))
	look = GoblinLook.of(data.body, number)
	_big = data.body in ["brute", "chief"]
	_turn = 1 if number % 2 else -1
	super()
	_sprite.sprite_frames = SpriteFrames.new()
	_sprite.sprite_frames.add_animation(&"walk")
	_sprite.centered = false
	_sprite.visible = false
	_gait = _rng.randf() * 3.0
	tree_exiting.connect(_leave)
	if duty != Duty.ROAM and post == Vector2.INF:
		post = global_position


# ------------------------------------------------------------------ how he looks

func _play(_anim: StringName, _restart: bool = false) -> void:
	if _anim == &"death":
		_do("death")


func _do(clip: String, from: float = 0.0) -> void:
	_doing = clip
	_gait = from


func _in_sight() -> bool:
	return visible and Rect2(Vector2.ZERO, get_viewport_rect().size).grow(110.0).has_point(get_global_transform_with_canvas().origin)


func _process(delta: float) -> void:
	if not _in_sight():
		_leave()
		return
	if rig == null:
		rig = GoblinStage.of(get_tree()).claim(_big or data.body == "spear")
		if rig == null:
			return
		rig.wear(look)
		if _sprite.sprite_frames.get_frame_count(&"walk") == 0:
			_sprite.sprite_frames.add_frame(&"walk", GoblinStage.of(get_tree()).picture(rig))
		else:
			_sprite.sprite_frames.set_frame(&"walk", 0, GoblinStage.of(get_tree()).picture(rig))
		_sprite.animation = &"walk"
		_sprite.offset = -rig.feet()
		_sprite.visible = true
	if state == State.DEAD:
		_gait += delta # (he thinks no more, so nobody else moves him on)
	_gait_left += delta
	# how often he is put together anew: a blow 60 times a second, a step 30, standing about 12; a little less for everybody in a crowd
	var often := 0.0
	if state != State.ATTACK and state != State.HURT:
		often = 0.08 if _doing in ["idle", "sit"] else 0.03
		if GoblinStage.of(get_tree()).count() > 12:
			often *= 1.4
	if _gait_left < often:
		return
	rig.clip = _doing
	rig.time = _gait
	rig.facing = _way
	rig.pose_now(_gait_left)
	_gait_left = 0.0
	GoblinStage.of(get_tree()).touch()
	if state == State.ATTACK and _swinging():
		_draw_trail()


var _gait_left: float = 0.0


func _leave() -> void:
	if rig and is_instance_valid(rig):
		var stage := get_tree().get_first_node_in_group(&"goblin_stage") as GoblinStage if is_inside_tree() else null
		if stage:
			stage.leave(rig)
	rig = null
	if is_instance_valid(_sprite):
		_sprite.visible = false


func _swinging() -> bool:
	if _move == null or _clip == null or _move.kind in [MonsterMove.Kind.SHOT, MonsterMove.Kind.MEND, MonsterMove.Kind.RAISE, MonsterMove.Kind.CALL, MonsterMove.Kind.GROUND, MonsterMove.Kind.HOP]:
		return false
	if _running:
		return _move.kind == MonsterMove.Kind.SPIN
	for h: float in _clip.hits:
		if _clock > h - 0.13 and _clock < h + 0.12:
			return true
	return false


func _draw_trail() -> void:
	if _trail == null or not is_instance_valid(_trail):
		_trail = WeaponTrail.new()
		get_parent().add_child(_trail)
		tree_exiting.connect(_trail.queue_free)
	var at := global_position + _sprite.position
	_trail.feed(at + rig.hand.lerp(rig.tip, 0.55), at + rig.tip, Color(0.86, 0.84, 0.76) if not _raged else Color(1.0, 0.6, 0.45), 0.10 if not _big else 0.15, at + rig.hand)


func _face(dir: Vector2) -> void:
	if dir.length() < 0.01:
		return
	super(dir)
	_look_way = dir.normalized()
	_way = GoblinMoves.side(_look_way, _way)
	if state != State.ATTACK:
		_aim = _look_way


func _animate(delta: float, moving: bool) -> void:
	_sprite.speed_scale = 0.0
	if state == State.ATTACK:
		return
	if puppet:
		_sitting = _heard_sitting and not moving
	var clip := "idle"
	var v := velocity.length() if not puppet else (_puppet_speed)
	if state in [State.BROKEN, State.STUNNED]:
		clip = "dazed" if GoblinMoves.has(data.body, "dazed") else "hurt"
	elif state == State.HURT:
		clip = "hurt"
	elif moving and v > 5.0:
		clip = "run" if v > data.chase_speed * 0.72 else "walk"
	elif _sitting:
		clip = "sit"
	elif _doing == "cheer" and _gait < GoblinMoves.clip(data.body, "cheer").long:
		clip = "cheer"
	if clip != _doing:
		_do(clip, _rng.randf() * 2.0 if clip in ["idle", "sit"] else 0.0)
	var c := GoblinMoves.clip(data.body, clip)
	if c.carries > 0.0:
		var ahead := 1.0 if puppet or velocity.dot(_look_way) > -4.0 else -1.0
		_gait += ahead * v * delta / (c.carries * look.size) * c.long
	elif clip == "hurt":
		_gait = minf(_gait + delta, 0.16 if state == State.BROKEN or state == State.STUNNED else c.long)
	else:
		_gait += delta


func _animate_dazed(delta: float) -> void:
	super(delta)
	if state in [State.BROKEN, State.STUNNED]:
		_sprite.rotation = 0.0
		_sprite.position = Vector2.ZERO


# ------------------------------------------------------------------ what he thinks

func _think() -> void:
	for m: MonsterMove in _rest:
		_rest[m] = float(_rest[m]) - get_physics_process_delta_time()
	_afraid = maxf(_afraid - get_physics_process_delta_time(), 0.0)
	_open = maxf(_open - get_physics_process_delta_time(), 0.0)
	_wait = maxf(_wait - get_physics_process_delta_time(), 0.0)
	if _notice >= 0.0: # somebody called: he looks up, then he comes
		_notice -= get_physics_process_delta_time()
		if _notice < 0.0 and state in [State.IDLE, State.WANDER]:
			_wake()
	if state in [State.ATTACK, State.HURT, State.BROKEN, State.STUNNED]:
		return
	var alive := _player.health > 0.0 and not _player.is_knocked_out() and not _player.is_flying()
	var d := global_position.distance_to(_player.global_position)
	var from_home := global_position.distance_to(home)
	if state == State.CHASE:
		if not alive or (_anger <= 0.0 and (d > data.aggro_radius * 2.2 or from_home > data.leash_radius)):
			_give_up()
		elif _afraid <= 0.0 and _attack_cd <= 0.0 and _player.lift <= CLIMB:
			var i := _pick(d)
			if i >= 0:
				_begin(i)
		return
	if alive and d <= data.aggro_radius * (0.75 if _sitting else 1.0) and from_home <= data.leash_radius and _notice < 0.0:
		_wake()
		call_band()
	elif state == State.IDLE and _timer <= 0.0:
		_go_about()


## His quiet hours: by the fire, on guard, on his round, or about.
func _go_about() -> void:
	match duty:
		Duty.SIT, Duty.GUARD:
			if global_position.distance_to(post) > 7.0:
				_sitting = false
				_wander(post)
			else:
				_sitting = duty == Duty.SIT
				_face(watch)
				_idle(_rng.randf_range(2.0, 5.0))
				if duty == Duty.GUARD and _rng.randf() < 0.4:
					_face(watch.rotated(_rng.randf_range(-0.9, 0.9)))
		Duty.ROUND:
			if not round_way.is_empty():
				_leg = (_leg + 1) % round_way.size()
				_wander(round_way[_leg])
		_:
			var a := _rng.randf() * TAU
			_wander(home + Vector2(cos(a), sin(a)) * _rng.randf_range(14.0, 54.0))


func _give_up() -> void:
	for m: MonsterMove in _rest:
		_rest[m] = 0.0
	if duty == Duty.ROAM:
		_wander(home + Vector2(_rng.randf_range(-20, 20), _rng.randf_range(-20, 20)))
	else:
		_idle(0.1)


func _heeds() -> bool:
	return _notice >= 0.0


func _wake() -> void:
	if _player == null or not is_instance_valid(_player):
		_player = _nearest_player()
	if _player == null:
		return
	_sitting = false
	_notice = -1.0
	state = State.CHASE
	_anger = maxf(_anger, 4.0)
	_attack_cd = maxf(_attack_cd, _rng.randf_range(0.5, 1.4))
	_face(_player.global_position - global_position)


## The first who sees him lifts what he has in his hand and yells; the rest come, one a little after the other.
func call_band() -> void:
	if GoblinMoves.has(data.body, "cheer"):
		_do("cheer")
		_wait = 0.9
	say(&"goblin_snarl")
	for g in mates():
		if g.state in [State.IDLE, State.WANDER] and g._notice < 0.0:
			g._notice = _rng.randf_range(0.1, 0.7)


func mates() -> Array[Goblin]:
	var out: Array[Goblin] = []
	for n in get_tree().get_nodes_in_group(&"monster"):
		var g := n as Goblin
		if g and g != self and g.state != State.DEAD and (g.band == band if band != 0 else g.global_position.distance_to(global_position) < 130.0):
			out.append(g)
	return out


func say(what: StringName) -> void:
	if _voice_in > Time.get_ticks_msec() / 1000.0:
		return
	_voice_in = Time.get_ticks_msec() / 1000.0 + 0.5
	GoblinFx.sound(self, what, global_position, {"grunt": 1.2, "spear": 1.0, "archer": 1.1, "shaman": 0.9, "brute": 0.62, "chief": 0.55}[data.body] * (1.1 - (look.size - 0.9)))


func provoke() -> void:
	_wake()
	super()


## Which of his moves fits now (-1: none).
func _pick(d: float) -> int:
	var share := health / data.max_health
	var fits := PackedInt32Array()
	var weights := PackedFloat32Array()
	for i in data.moves.size():
		var m := data.moves[i]
		if m.only_next or float(_rest.get(m, 0.0)) > 0.0 or d < m.from_range or d > m.to_range or share > m.below or share < m.above:
			continue
		match m.kind:
			MonsterMove.Kind.MEND:
				if _worst_hurt(m.reach) == null:
					continue
			MonsterMove.Kind.RAISE:
				if _fallen_near(m.reach).is_empty():
					continue
			MonsterMove.Kind.CHARGE, MonsterMove.Kind.SHOT:
				if not _sees(_player.global_position):
					continue
		fits.append(i)
		weights.append(m.weight)
	if fits.is_empty():
		return -1
	_may_step = -1 # (whoever began in this very step counts too)
	if not _may():
		_attack_cd = 0.25
		return -1
	return fits[_rng.rand_weighted(weights)]


## Not everybody at once: how many of his sort may be striking at the same man.
func _may() -> bool:
	if data.is_boss:
		return true
	var far := data.keeps_off.y > 0.0
	var step := Engine.get_physics_frames()
	if step != _may_step: # (one count serves everybody who asks in the same step)
		_may_step = step
		_may_now.clear()
	var who := [_player.get_instance_id(), far]
	if not _may_now.has(who):
		_may_now[who] = _strikers(far)
	return int(_may_now[who]) < (2 if far else 3)


static var _may_step: int = -1
static var _may_now: Dictionary = {}


func _strikers(far: bool) -> int:
	var busy := 0
	for n in get_tree().get_nodes_in_group(&"monster"):
		var g := n as Goblin
		if g and g != self and g.state == State.ATTACK and g._player == _player and (g.data.keeps_off.y > 0.0) == far and not g.data.is_boss:
			busy += 2 if g._big else 1
	return busy


func _sees(at: Vector2) -> bool:
	var q := PhysicsRayQueryParameters2D.create(global_position, at, 1)
	return get_world_2d().direct_space_state.intersect_ray(q).is_empty()


func _worst_hurt(near: float) -> Goblin:
	var worst: Goblin = self if health < data.max_health * 0.6 else null
	var least := health / data.max_health if worst else 0.75
	for g in mates():
		if g.global_position.distance_to(global_position) < near and g.health / g.data.max_health < least and not g.data.is_boss:
			least = g.health / g.data.max_health
			worst = g
	return worst


func _fallen_near(near: float) -> Array:
	var now := _now()
	_dead = _dead.filter(func(f: Array) -> bool: return now - float(f[4]) < FALLEN_FOR)
	return _dead.filter(func(f: Array) -> bool: return (f[2] as Vector2).distance_to(global_position) < near and now - float(f[4]) > 2.2 and (band == 0 or f[3] == band))


# ------------------------------------------------------------------ how he goes

func _chase_way(delta: float) -> Vector2:
	var to := _player.global_position - global_position
	var d := to.length()
	if _wait > 0.0:
		_face(to)
		return Vector2.ZERO
	if _afraid > 0.0:
		_face(-to)
		return -to.normalized().rotated(0.5 * _turn) * data.chase_speed * 1.1
	var want := Vector2.ZERO
	if data.keeps_off.y > 0.0: # he fights from afar
		if d < data.keeps_off.x:
			want = -to.normalized().rotated(0.45 * _turn) * data.chase_speed * 0.85
		elif d > data.keeps_off.y or not _sees(_player.global_position):
			want = to.normalized() * data.chase_speed * (1.0 if d > data.keeps_off.y * 1.4 else 0.6)
		elif _attack_cd > 0.4:
			want = to.normalized().orthogonal() * _turn * data.wander_speed * 0.8
	elif d > RUNS_FROM + 20.0:
		want = to.normalized() * data.chase_speed
	elif _attack_cd > 0.7 or not _may(): # it isn't his turn: he goes round him, on his toes
		var off := d - (WAIT_NEAR + 12.0 * float(number % 3) + (14.0 if _big else 0.0))
		want = (to.normalized() * clampf(off / 14.0, -1.0, 1.0) + to.normalized().orthogonal() * _turn * 0.8).limit_length(1.0) * data.wander_speed * 1.5
		if _rng.randf() < delta * 0.22:
			_turn = -_turn
	elif room_to_player() > _from_edge(data.attack_range) * 0.6:
		want = to.normalized() * data.chase_speed * (1.0 if d > RUNS_FROM else 0.8)
	want = _spread(want)
	want = _round_things(want, delta)
	if d < 150.0 or want.length() < 1.0:
		_face(to)
	elif want.length() > 1.0:
		_face(want)
	return want


## They don't come in one heap: whoever has another right beside him makes room, more so while he waits for his turn.
func _spread(want: Vector2) -> Vector2:
	var away := Vector2.ZERO
	for n in close_ones():
		if not is_instance_valid(n) or n.state == State.DEAD or absf(n.global_position.x - global_position.x) > 70.0 or not n is Goblin:
			continue
		var other := n as Goblin
		var d := global_position - other.global_position
		var room := 24.0 + data.body_radius + other.data.body_radius
		if absf(d.x) < room and absf(d.y) < room and d.length() < room:
			away += (d if d.length() > 0.5 else Vector2(_turn, 0.3)).normalized() * (1.0 - d.length() / room)
	if away == Vector2.ZERO:
		return want
	return (want + away.limit_length(1.0) * data.wander_speed * (1.6 if _attack_cd > 0.4 else 0.8)).limit_length(maxf(want.length(), data.wander_speed * 1.4))


## He doesn't run against a tree for long: he goes round it.
func _round_things(want: Vector2, delta: float) -> Vector2:
	if want.length() < 8.0:
		return want
	if _dodge > 0.0:
		_dodge -= delta
		return want.rotated(1.25 * _turn)
	if _went.length() < want.length() * 0.35:
		_stuck_for += delta
		if _stuck_for > 0.28:
			_stuck_for = 0.0
			_dodge = 0.55
			_turn = -_turn
	else:
		_stuck_for = 0.0
	return want


func _physics_process(delta: float) -> void:
	var face_before := _look_way
	super(delta)
	if state == State.CHASE and face_before != _look_way and _player and _afraid <= 0.0 and _player.global_position.distance_to(global_position) < 150.0:
		_face(_player.global_position - global_position) # (the base class turns him where he goes)
	if data.is_boss and not puppet and not _raged and state != State.DEAD and health < data.max_health * 0.5:
		_raged = true


# ------------------------------------------------------------------ his moves

func _begin(i: int) -> void:
	_move_at = i
	_move = data.moves[i]
	state = State.ATTACK
	_clip = GoblinMoves.clip(data.body, _move.clip)
	_clock = 0.0
	_landed = 0
	_running = false
	_hurt_already.clear()
	_sitting = false
	_rest[_move] = _move.cooldown
	_do(_move.clip)
	_sprite.position = Vector2.ZERO
	if puppet:
		return
	_aim = (_player.global_position - global_position).normalized()
	_face(_aim)
	_aim = _look_way
	_spot = _player.global_position
	var tell := (float(_clip.hits[0]) if not _clip.hits.is_empty() else 0.5) / _pace()
	var world := get_parent()
	match _move.kind:
		MonsterMove.Kind.RING:
			if _move.sign:
				GoblinFx.sign(world, _before(_move.reach), _move.width, tell, GoblinSign.EMBER)
		MonsterMove.Kind.LINE:
			if _move.sign:
				GoblinFx.sign(world, _before(10.0), _move.width, tell, GoblinSign.EMBER, _before(_move.reach))
		MonsterMove.Kind.CHARGE:
			GoblinFx.sign(world, _before(10.0), _move.width, _clip.long / _pace(), GoblinSign.EMBER, _before(_move.reach))
		MonsterMove.Kind.LEAP:
			var to := _spot - global_position
			_spot = global_position + to.limit_length(_move.reach) * (1.0 if to.length() > 20.0 else 0.4)
			if _move.sign:
				GoblinFx.sign(world, _spot, _move.width, tell, GoblinSign.EMBER)
	if _move.kind in [MonsterMove.Kind.CALL, MonsterMove.Kind.CHARGE] or _rng.randf() < 0.35:
		say(&"goblin_roar" if _big else &"goblin_snarl")


func _pace() -> float:
	return _move.speed * (1.18 if _raged else 1.0)


## A spot on the ground so many px before him.
func _before(far: float) -> Vector2:
	return global_position + _aim * Vector2(1.0, 0.8) * far


func _attacking(delta: float) -> void:
	if _move == null:
		_end_attack()
		return
	if _running:
		_go_on(delta)
		return
	_clock += delta * _pace()
	_gait = _clock
	_lift()
	var hits := _clip.hits
	if puppet:
		if _landed < hits.size() and _clock >= hits[_landed]:
			_landed += 1
			_cue()
		return
	# he still turns after his man while he winds up, not in the last moment and not where the ground says otherwise
	if _landed < hits.size() and _clock < float(hits[_landed]) - 0.16 and not _move.sign and _move.kind not in [MonsterMove.Kind.LEAP, MonsterMove.Kind.CHARGE]:
		var to := _player.global_position - global_position
		_aim = _aim.rotated(clampf(_aim.angle_to(to), -1.0, 1.0) * minf(deg_to_rad(_move.turns) * delta / maxf(absf(_aim.angle_to(to)), 0.01), 1.0))
		var keep := _aim
		_face(_aim)
		_aim = keep
	if _move.kind == MonsterMove.Kind.LEAP and _clip.air.size() == 2 and _clock >= float(_clip.air[0]) and _clock <= float(_clip.air[1]):
		var left := maxf((float(_clip.air[1]) - _clock) / _pace(), 0.02)
		_knock = (_spot - global_position) / left
	while _landed < hits.size() and _clock >= hits[_landed]:
		_landed += 1
		_cue()
		_land(_landed - 1)
		if state != State.ATTACK or _move == null:
			return
	if _move.kind == MonsterMove.Kind.CHARGE and _clock >= _clip.long or _move.kind == MonsterMove.Kind.SPIN and _clock >= 0.4:
		_running = true
		_run_left = _move.reach if _move.kind == MonsterMove.Kind.CHARGE else _move.late
		_do("run" if _move.kind == MonsterMove.Kind.CHARGE else "spin")
		return
	if _clock >= _clip.long:
		_end_attack()


## Off the ground for a leap or a hop: his picture goes up, his shadow stays.
func _lift() -> void:
	if _clip.air.size() == 2:
		var k := clampf((_clock - float(_clip.air[0])) / (float(_clip.air[1]) - float(_clip.air[0])), 0.0, 1.0)
		_sprite.position = Vector2(0, -roundf(sin(k * PI) * (20.0 if _move.kind == MonsterMove.Kind.LEAP else 7.0)))
	else:
		_sprite.position = Vector2.ZERO


## What is heard as it lands (every PC for itself).
func _cue() -> void:
	match _move.kind:
		MonsterMove.Kind.STRIKE, MonsterMove.Kind.LINE, MonsterMove.Kind.SPIN:
			GoblinFx.sound(self, &"skill_slash" if not _big else &"dash_whoosh", global_position, 0.8 if _big else 1.15)
		MonsterMove.Kind.SHOT:
			GoblinFx.sound(self, &"bow_shot" if _move.shot == &"arrow" else &"goblin_fire", global_position)
		MonsterMove.Kind.CALL:
			GoblinFx.sound(self, &"goblin_roar", global_position, 0.8)


func _land(which: int) -> void:
	var world := get_parent()
	if _move.lunge > 0.0:
		_knock = _aim * _move.lunge
	match _move.kind:
		MonsterMove.Kind.STRIKE:
			for who in Coop.players(get_tree()):
				var to := (who.global_position - global_position) * Vector2(1.0, 1.25)
				if to.length() < _move.reach + 5.0 and (to.length() < data.body_radius + 6.0 or rad_to_deg(absf(_aim.angle_to(to))) < _move.width * 0.5):
					_hurt(who)
		MonsterMove.Kind.LINE:
			_along(_before(4.0), _before(_move.reach), _move.width + 5.0)
			if _move.sign:
				GoblinFx.crack(world, _before(18.0), _before(_move.reach))
		MonsterMove.Kind.RING:
			_round(_before(_move.reach), _move.width)
			GoblinFx.slam(world, _before(_move.reach), _move.width)
		MonsterMove.Kind.LEAP:
			_round(global_position, _move.width)
			if _move.width > 20.0:
				GoblinFx.slam(world, global_position, _move.width)
		MonsterMove.Kind.SHOT:
			for i in _move.count:
				var way := (_player.global_position - global_position if which == 0 and _aim.angle_to(_player.global_position - global_position) < 0.35 and _aim.angle_to(_player.global_position - global_position) > -0.35 else _aim).normalized()
				way = way.rotated(deg_to_rad(_move.spread) * (i - (_move.count - 1) / 2.0))
				GoblinFx.shot(world, global_position + way * 12.0, way, _move.shot, _move.shot_speed, _move.damage, self)
		MonsterMove.Kind.GROUND:
			_burn_under(_move, _player)
		MonsterMove.Kind.MEND:
			var who := _worst_hurt(_move.reach)
			if who:
				who.health = minf(who.health + _move.damage, who.data.max_health)
				who._bar_left = BAR_TIME
				who._bar.queue_redraw()
				GoblinFx.mend(world, who.global_position)
		MonsterMove.Kind.RAISE:
			var fallen := _fallen_near(_move.reach)
			for i in mini(_move.count, fallen.size()):
				_dead.erase(fallen[i])
				_raise(fallen[i])
		MonsterMove.Kind.CALL:
			_call()
		MonsterMove.Kind.HOP:
			_knock = -_aim * 215.0
	if _move.shake > 0.0:
		for who in Coop.players(get_tree()):
			if who.global_position.distance_to(global_position) < 150.0:
				who.shake_camera(_move.shake)


## The second half of a charge, or of a whirl.
func _go_on(delta: float) -> void:
	var c := GoblinMoves.clip(data.body, _doing)
	if puppet:
		_gait += delta * (2.0 if _doing == "run" else 1.0)
		if _move.kind == MonsterMove.Kind.SPIN:
			_whirl(delta)
		return
	if _move.kind == MonsterMove.Kind.CHARGE:
		var fast := data.chase_speed * 2.6
		_knock = _aim * fast
		_gait += fast * delta / (c.carries * look.size) * c.long
		_run_left -= fast * delta
		for who in Coop.players(get_tree()):
			if who not in _hurt_already and _on_ground(who.global_position - global_position).length() < _move.width + 8.0:
				_hurt(who)
		if _run_left < _move.reach - 24.0 and get_real_velocity().length() < fast * 0.4: # a tree, a wall
			GoblinFx.slam(get_parent(), _before(12.0), 20.0)
			_knock = -_aim * 60.0
			_running = false
			_break_poise()
			return
		if _run_left <= 0.0:
			_end_attack()
		return
	# round and round
	_whirl(delta)
	_run_left -= delta
	_knock = (_player.global_position - global_position).limit_length(1.0) * data.chase_speed * 0.9
	_clock += delta
	if _clock > 0.36:
		_clock = 0.0
		_hurt_already.clear()
		GoblinFx.sound(self, &"dash_whoosh", global_position, 0.8)
	for who in Coop.players(get_tree()):
		if who not in _hurt_already and _on_ground(who.global_position - global_position).length() < _move.reach:
			_hurt(who)
	if _run_left <= 0.0:
		_end_attack()


func _whirl(delta: float) -> void:
	_gait += delta
	_look_way = _look_way.rotated(delta * 15.0)
	_way = GoblinMoves.side(_look_way)


static func _on_ground(d: Vector2) -> Vector2:
	return Vector2(d.x, d.y / SQUASH)


func _round(at: Vector2, r: float) -> void:
	for who in Coop.players(get_tree()):
		if _on_ground(who.global_position - at).length() < r + 4.0:
			_hurt(who)


func _along(from: Vector2, to: Vector2, wide: float) -> void:
	for who in Coop.players(get_tree()):
		if who.global_position.distance_to(Geometry2D.get_closest_point_to_segment(who.global_position, from, to)) < wide:
			_hurt(who)


func _hurt(who: Player) -> void:
	if who.is_knocked_out() or who.lift > CLIMB:
		return
	_hurt_already.append(who)
	who.take_hit(_move.damage * (1.15 if _raged else 1.0), global_position, self)


## How hard his blow throws who it hits (Player asks): only a boss's skills throw anybody, never plain blows and never a common goblin's.
func throws() -> float:
	return _move.push if data.is_boss and _move and state == State.ATTACK else 0.0


## A circle under his man, `late` s to leave it, then green fire comes up; `count` of them after each other.
func _burn_under(m: MonsterMove, who: Player) -> void:
	for i in m.count:
		get_tree().create_timer(0.01 + 0.55 * i, false).timeout.connect(func() -> void:
			if not is_instance_valid(who) or not is_inside_tree() or state == State.DEAD:
				return
			var at := who.global_position + (Vector2.ZERO if i == 0 else who.velocity * 0.35)
			var world := get_parent()
			GoblinFx.sign(world, at, m.width, m.late, GoblinSign.WITCH)
			get_tree().create_timer(m.late, false).timeout.connect(func() -> void:
				if not is_instance_valid(world) or not world.is_inside_tree():
					return
				GoblinFx.fire(world, at, m.width)
				for p in Coop.players(world.get_tree()):
					if _on_ground(p.global_position - at).length() < m.width + 3.0 and not p.is_knocked_out():
						p.take_hit(m.damage, at, self if is_instance_valid(self) else null)))


func _raise(f: Array) -> void:
	var spawner := get_tree().get_first_node_in_group(&"monster_spawner") as MonsterSpawner
	if spawner == null:
		return
	var g := spawner.spawn(f[0], f[2], int(f[1])) as Goblin
	g.band = band
	g.home = home
	g.health = g.data.max_health * 0.5
	g.set_meta(&"risen", true)
	g.provoke()
	g._wait = 0.5
	GoblinFx.rise(get_parent(), f[2])


## He roars, and more come out of the trees.
func _call() -> void:
	var spawner := get_tree().get_first_node_in_group(&"monster_spawner") as MonsterSpawner
	for g in mates():
		g.provoke()
	if _move.calls == null or spawner == null:
		return
	for i in _move.count:
		for n in 10:
			var at := global_position + Vector2.from_angle(TAU * (i + _rng.randf()) / _move.count) * Vector2(1.0, 0.7) * _rng.randf_range(70.0, 110.0)
			if not spawner.is_free(at):
				continue
			var g := spawner.spawn(_move.calls, at) as Goblin
			g.band = band
			g.home = home
			g.set_meta(&"risen", true) # (called ones don't leave anything)
			g.provoke()
			g._wait = 0.35
			GoblinFx.rise(get_parent(), at)
			break


func _end_attack() -> void:
	_sprite.position = Vector2.ZERO
	var m := _move
	if m and not puppet and not m.next.is_empty() and state == State.ATTACK and _rng.randf() < m.next_chance and _player.health > 0.0:
		var id := m.next[_rng.randi() % m.next.size()]
		for i in data.moves.size():
			if data.moves[i].id == id and _player.global_position.distance_to(global_position) < data.moves[i].to_range * 1.25 and health / data.max_health <= data.moves[i].below:
				_begin(i)
				return
	_move = null
	_move_at = -1
	_running = false
	_attack_cd = (m.rest if m else 0.4) * _rng.randf_range(0.85, 1.25) * (0.7 if _raged else 1.0)
	state = State.CHASE
	_do("idle")


func _interrupt() -> void:
	_sprite.position = Vector2.ZERO
	if state == State.ATTACK:
		_attack_cd = 0.6
	_move = null
	_running = false


# ------------------------------------------------------------------ being hit

func receive_hit(hit: DamageCalc.Hit, from: Vector2) -> float:
	if data.guard > 0.0 and _open <= 0.0 and state not in [State.DEAD, State.BROKEN, State.STUNNED, State.HURT, State.ATTACK]:
		if absf(_look_way.angle_to(from - global_position)) < deg_to_rad(65.0):
			if _dominant_type(hit.by_type) == &"blunt": # it knocks the shield aside
				_open = 2.4
			else:
				hit.health_damage *= 1.0 - data.guard
				hit.poise_damage *= 0.5
				if not puppet:
					GoblinFx.spark(get_parent(), global_position + _look_way * 8.0 + Vector2(0, -12), from.direction_to(global_position))
	if not puppet and state in [State.IDLE, State.WANDER]:
		_wake()
		call_band()
	_struck_from = from
	return super(hit, from)


var _struck_from := Vector2.INF


func _die() -> void:
	if state == State.DEAD:
		return
	var leads := data.body in ["shaman", "brute", "chief"]
	if not puppet:
		if data.body in ["grunt", "spear"] and not has_meta(&"risen"):
			_dead.append([data, number, global_position, band, _now()])
		if leads:
			for g in mates():
				if g.data.body in ["grunt", "archer"]:
					g._afraid = _rng.randf_range(1.6, 3.0)
	_move = null
	_running = false
	_sitting = false
	var way := _look_way * -1.0
	if _struck_from != Vector2.INF and _struck_from.distance_to(global_position) > 1.0:
		way = _struck_from.direction_to(global_position)
	elif _player and is_instance_valid(_player):
		way = _player.global_position.direction_to(global_position)
	_face(-way) # (he falls on his back, away from the blow)
	GoblinFx.blood(get_parent(), global_position, way, 1.35 if _big else 1.0)
	var push := create_tween()
	push.tween_property(self, ^"position", position + way * (5.0 if _big else 11.0), 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	GoblinFx.sound(self, &"goblin_die", global_position, {"grunt": 1.2, "spear": 1.0, "archer": 1.1, "shaman": 0.9, "brute": 0.6, "chief": 0.5}[data.body])
	super()


func _drop(item: ItemData) -> void:
	if not has_meta(&"risen"):
		super(item)


# ------------------------------------------------------------------ co-op: a mate's copy

var _heard_sitting: bool = false
var _puppet_speed: float = 0.0


func look_number() -> int:
	return number


func net_frame() -> int:
	if state == State.ATTACK and _move_at >= 0:
		return ((_move_at + 1) << 5) | mini(int(_clock * 10.0), 30) if not _running else ((_move_at + 1) << 5) | 31
	return 1 if _sitting else 0


func heard(at: Vector2, new_state: int, new_facing: StringName, aim: Vector2, new_health: float, new_poise: float, frame: int) -> void:
	if state == State.DEAD:
		return
	var before := state
	var move_was := _move_at
	_puppet_speed = lerpf(_puppet_speed, global_position.distance_to(at) * 14.0, 0.4)
	super(at, new_state, new_facing, aim, new_health, new_poise, 0)
	_heard_sitting = new_state != State.ATTACK and frame == 1
	if new_state == State.ATTACK:
		var i := (frame >> 5) - 1
		if i >= 0 and i < data.moves.size():
			if before != State.ATTACK or i != move_was or (frame & 31) < 30 and _clock > (frame & 31) / 10.0 + 0.6:
				_begin(i)
				_clock = (frame & 31) / 10.0 if (frame & 31) < 31 else 0.0
			if (frame & 31) == 31 and not _running:
				_running = true
				_do("run" if _move.kind == MonsterMove.Kind.CHARGE else "spin")
	elif before == State.ATTACK:
		_move = null
		_move_at = -1
		_running = false
		_sprite.position = Vector2.ZERO
	if not (_running and _move and _move.kind == MonsterMove.Kind.SPIN):
		_look_way = aim
		_way = GoblinMoves.side(aim, _way)
	_raged = data.is_boss and health < data.max_health * 0.5


func _mirror(delta: float) -> void:
	super(delta)
	if state == State.ATTACK and _hitstop <= 0.0:
		_attacking(delta)
