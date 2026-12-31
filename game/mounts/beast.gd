class_name Beast
extends Mount
## A mount painted in layers on a skeleton (BeastRig, BeastGait), with a skill of its own on Space (MountData.skill) and something it is always good at
## (docs/mounts.md "Beasts"). Everything else is as with the horse: Mount.
##
## The frog goes in hops and swims; the goat's and the frog's skill is a jump over what is in the way (`_leap_to`); ram, boar, lizard, stag and hedgehog run
## (`RUNS`), and `data.blow` meets whoever is in the way; the pig looks for what is buried (Truffles, BuriedTreasure), the wolf for monsters (BeastSense), the
## bear roars.

const RUNS: Array[StringName] = [&"dash", &"headbutt", &"rampage", &"sprint", &"roll"]
const TURNS := {&"rampage": 2.6, &"roll": 3.4, &"sprint": 9.0} ## rad/s it can still turn meanwhile
const JUMPS: Array[StringName] = [&"cliff_jump", &"leap"]
const POSE := {&"cliff_jump": &"jump", &"leap": &"jump", &"dash": &"dash", &"headbutt": &"headbutt", &"rampage": &"rampage", &"roar": &"roar", &"sniff": &"sniff", &"dig": &"sniff", &"sense": &"sense", &"sprint": &"dash", &"roll": &""}
const SINK := 7.0 ## px the frog lies in the water
const ROAR := 135.0

var act: StringName = &""
var act_time: float = 0.0
var rests: float = 0.0 ## s until its skill can be used again
var rig: BeastRig

var _steps: float = randf() ## how many it has taken: the phase of its gait
var _t: float = randf() * 20.0
var _dir := Vector2.RIGHT
var _from := Vector2.ZERO
var _leap_to := Vector2.ZERO
var _high: float = 0.0
var _sunk: float = 0.0
var _struck: Dictionary = {} ## who had its blow -> when
var _done: bool = false ## the one moment of its skill has come
var _paint_in: float = 0.0
var _nosed: float = 0.0
var _seen_speed: float = 0.0
var _flight: bool = false ## the frog shows its leaping picture


func _load_looks() -> void:
	rig = BeastRig.new(data.id)
	add_child(rig)
	_clips.append(&"idle")


func _shadow_wide() -> float:
	var wide := 10.0 if data.id in [&"pig", &"goat", &"ram", &"stag", &"wolf"] else 13.0
	return (wide if facing in [&"south", &"north"] else wide * 1.5) * (1.0 - 0.3 * clampf(_high / 30.0, 0.0, 1.0)) * (0.0 if _sunk > 3.0 else 1.0)


# ---------------------------------------------------------------- ridden

func is_airborne() -> bool:
	return act in JUMPS


func height() -> float:
	return _high


func shelters() -> float:
	return data.harm * (0.4 if act == &"roll" else 1.0)


func _haste() -> float:
	var wet := rider and rider.wading and rider.wading.state != Wading.DRY
	if data.in_mud != 1.0 and (wet or _on_mud()):
		return data.in_mud
	return 1.0


func _on_mud() -> bool:
	var ground := get_tree().get_first_node_in_group(&"puddles") as Puddles
	return ground != null and (ground.dampness > 0.4 or ground.is_puddle(global_position) or ground.mud_near(global_position, 14.0) != Vector2.INF)


func _footing() -> float:
	return super() * _haste()


func ride(input: Vector2, hurry: bool, delta: float) -> Vector2:
	if input != Vector2.ZERO and not act in RUNS and not is_airborne():
		_dir = input.normalized()
	if act in JUMPS:
		velocity = (_leap_to - _from) / data.skill_time
		return velocity
	if act in RUNS:
		if TURNS.has(act) and input != Vector2.ZERO:
			_dir = _dir.rotated(clampf(_dir.angle_to(input), -TURNS[act] * delta, TURNS[act] * delta))
		var k := act_time / data.skill_time
		var pace := smoothstep(0.0, 0.08, k) * (1.0 - 0.6 * smoothstep(0.88, 1.0, k))
		velocity = _dir * data.skill_speed * pace
		_keep_out(delta)
		facing = Player.facing_from(_dir)
		_rest(delta)
		return velocity
	if act in [&"roar", &"sniff", &"dig"]:
		velocity = velocity.move_toward(Vector2.ZERO, data.braking * 1.6 * delta)
		_rest(delta)
		return velocity
	return super(input, hurry, delta)


func keep_up(went: Vector2, delta: float) -> void:
	var meant := velocity
	super(went, delta)
	if act in RUNS and act_time > 0.12 and went.length() < meant.length() * 0.4 and act != &"sprint":
		_crash()
	elif act in RUNS and data.blow:
		_ram()
	if act == &"" and data.skill == &"sniff":
		_nose_about(delta)


## Into a wall or a tree with all its weight.
func _crash() -> void:
	if data.blow:
		rider.shake_camera(4.0)
		rider.play_sound(&"trunk_knock")
		rider._kick_dust(12, 0.6)
	_end()


# ---------------------------------------------------------------- its skill

func leap() -> bool:
	return use_skill()


func use_skill() -> bool:
	if rider == null or act != &"" or data.skill == &"":
		return false
	if rests > 0.0:
		return false
	_dir = velocity.normalized() if velocity.length() > 20.0 else Player.facing_vector(facing)
	if data.skill in JUMPS and not _find_landing():
		SpeechBubble.say(rider, "No place to land.", 60.0, 1.4)
		return false
	_begin(data.skill)
	return true


func _begin(what: StringName) -> void:
	act = what
	act_time = 0.0
	_done = false
	_struck.clear()
	air = 1.0 if act in JUMPS else 0.0
	if act != &"dig":
		rests = data.skill_time + data.skill_rest
		_voice()
	if act in RUNS and rider:
		rider._kick_dust(9, 0.5)


## Its call, and what a skill sounds like.
func _voice() -> void:
	var him := rider if rider else owner_knight
	match act:
		&"dash", &"headbutt", &"rampage", &"roll":
			him.play_sound(&"charge_rush")
			him.play_sound(data.call_sound)
		&"cliff_jump", &"leap":
			him.play_sound(&"dash_whoosh")
		&"roar":
			pass # (when it throws it out)
		_:
			him.play_sound(data.call_sound)


func _end() -> void:
	act = &""
	act_time = 0.0
	air = 0.0
	_high = 0.0
	_flight = false
	rig.balled = 0.0


## Where a jump comes down: as far as it can, over anything but a wall of the fort and a house.
func _find_landing() -> bool:
	_from = rider.global_position
	var fort := get_tree().get_first_node_in_group(&"fort") as Fort
	var free := 0.0
	var far := data.skill_speed * data.skill_time
	var d := 10.0
	while d <= far:
		var at := _from + _dir * d
		if _forbidden(at) or (fort and fort.is_taken(Home.tile_at(at))):
			break
		free = d
		d += 10.0
	d = free
	while d >= 30.0:
		var at := (_from + _dir * d).round()
		if _comes_down(at):
			_leap_to = at
			return true
		d -= 8.0
	return false


func _comes_down(at: Vector2) -> bool:
	if data.swims and rider.wading and rider.wading.depth_at(at) in [Wading.WADING, Wading.SWIMMING]:
		return true
	return _lands(at)


func _act_on(delta: float) -> void:
	act_time += delta
	var long: float = 1.1 if act == &"dig" else data.skill_time
	var k := clampf(act_time / long, 0.0, 1.0)
	var him := rider if rider else owner_knight
	match act:
		&"cliff_jump", &"leap":
			_high = sin(k * PI) * (30.0 if act == &"cliff_jump" else 24.0)
			_flight = k > 0.06 and k < 0.94
		&"roll":
			rig.balled = 1.0
			rig.ball += velocity.length() * delta / 11.0 * (-1.0 if false else 1.0)
		&"roar":
			if not _done and k > 0.32:
				_done = true
				_roar(him)
		&"sniff":
			if not _done and k > 0.7:
				_done = true
				_follow_the_nose()
		&"sense":
			if not _done and k > 0.45:
				_done = true
				if not remote:
					BeastSense.of(self).hunt(him)
		&"sprint":
			if randf() < delta * 26.0 and velocity.length() > 60.0:
				Bits.of(self).gust(global_position + Vector2(randf_range(-10, 10), randf_range(-5, 4)), randf_range(3.0, 18.0), -_dir * randf_range(20.0, 50.0), 0.35, 12.0)
	if act == &"dig" and not remote and int(act_time / 0.36) != int((act_time - delta) / 0.36):
		_dig(him)
	if k >= 1.0:
		var fell := act in JUMPS
		_end()
		if fell and rider:
			var wet := rider.wading and rider.wading.depth_at(global_position) != Wading.DRY
			rider.play_sound(&"water_plop" if wet else data.hoof_sound)
			if not wet:
				rider._kick_dust(8, 0.5)


## Whoever stands in its way.
func _ram() -> void:
	if remote or rider == null:
		return
	var at := global_position + _dir * 10.0
	var again := 9.0 if act == &"headbutt" else 0.55
	for n in AttackResolver.foes(get_tree()):
		var m := n as Monster
		if m == null or m.state == Monster.State.DEAD or act_time - float(_struck.get(m, -99.0)) < again:
			continue
		var box := m.hurt_box()
		if at.clamp(box.position, box.end).distance_to(at) > 17.0:
			continue
		_struck[m] = act_time
		AttackResolver.hit(m, data.blow, null, rider, global_position - _dir * 14.0)
		ImpactFx.spawn(get_parent(), box.get_center(), _dir, &"blunt", 3.0)
		rider.play_sound(&"charge_hit")
		rider.shake_camera(2.2)
		if act == &"headbutt":
			act_time = maxf(act_time, data.skill_time * 0.86)


func _roar(him: Player) -> void:
	him.play_sound(data.call_sound)
	him.shake_camera(3.4)
	for i in 3:
		SpellArc.wave(get_parent(), &"earth", global_position, 8.0, ROAR * (0.7 + 0.15 * i), 0.5 + 0.12 * i, 5.0, 0.0, Vector2(-9, 9), 0.09 * i)
	if remote or not data.blow:
		return
	for n in AttackResolver.foes(get_tree()):
		var m := n as Monster
		if m and m.state != Monster.State.DEAD and m.global_position.distance_to(global_position) < ROAR:
			AttackResolver.hit(m, data.blow, null, him, global_position)
	for c in get_tree().get_nodes_in_group(&"critter"):
		if (c as Node2D).global_position.distance_to(global_position) < ROAR * 1.6 and c.has_method(&"startle_away"):
			c.call(&"startle_away", global_position)


# ---------------------------------------------------------------- the pig's nose

func _follow_the_nose() -> void:
	if remote or rider == null:
		return
	var to := Vector2.INF
	var chests := get_tree().get_first_node_in_group(&"treasure") as BuriedTreasure
	for m: Dictionary in chests.marks if chests else ([] as Array[Dictionary]):
		if (m["at"] as Vector2).distance_to(global_position) < 1000.0:
			to = m["at"]
	if to == Vector2.INF:
		to = Truffles.of(get_tree()).near(global_position)
	if to == Vector2.INF:
		SpeechBubble.say(rider, "It smells nothing here.", 60.0, 1.8)
		return
	rider.play_sound(&"pig_grunt")
	BeastSense.of(self).scent(rider, to)


## It walks over something buried: down goes the nose.
func _nose_about(delta: float) -> void:
	_nosed -= delta
	if _nosed > 0.0 or remote:
		return
	_nosed = 0.15
	if _what_is_here() != "":
		_begin(&"dig")
		BeastSense.of(self).rest()


func _what_is_here() -> String:
	var chests := get_tree().get_first_node_in_group(&"treasure") as BuriedTreasure
	if chests and chests.mark_at(global_position) >= 0:
		return "chest"
	return "truffle" if Truffles.of(get_tree()).at(global_position, 15.0) else ""


func _dig(him: Player) -> void:
	him._kick_dust(6, 0.5)
	him.play_sound(&"puddle_step")
	var chests := get_tree().get_first_node_in_group(&"treasure") as BuriedTreasure
	if chests and chests.mark_at(global_position) >= 0:
		chests.dig(global_position)
	elif act_time > 0.7:
		Truffles.of(get_tree()).dig_up(global_position, him)


# ---------------------------------------------------------------- how it looks

func seat() -> Vector2:
	var s := rig.seat + Vector2(0, _sunk)
	return Vector2(-s.x, s.y) if facing in LEFT else s


func _step_on(delta: float) -> void:
	_t += delta
	rests = maxf(rests - delta, 0.0)
	var speed := velocity.length()
	if act != &"":
		_act_on(delta)
	var many: float = rig.gait.kind["pace"] * (0.8 + minf(speed, 300.0) / 112.0)
	if speed > 4.0 and act not in JUMPS and act != &"roll":
		var before := _steps
		_steps += many * delta
		if data.id != &"frog" and int(_steps * 2.0) != int(before * 2.0):
			_footfall(speed, int(_steps * 2.0) % 2 == 0)
	elif data.id == &"frog" and act == &"":
		_steps = move_toward(_steps, ceilf(_steps), delta * 2.0)
	var wants := 0.0
	if data.swims and act not in JUMPS:
		var by := owner_knight.wading
		wants = SINK if by and by.depth_at(global_position) >= Wading.SWIMMING else (2.0 if by and by.depth_at(global_position) == Wading.WADING else 0.0)
	_sunk = move_toward(_sunk, wants, delta * 30.0)
	if data.id == &"frog" and act not in JUMPS:
		_hop(speed)
	_paint(delta, speed)
	_show()


func _hop(speed: float) -> void:
	var p := fposmod(_steps, 1.0)
	var go := smoothstep(6.0, 40.0, speed)
	_flight = go > 0.3 and p > 0.3 and p < 0.92
	_high = sin(clampf((p - 0.26) / 0.7, 0.0, 1.0) * PI) * lerpf(5.0, 10.0, clampf(speed / 200.0, 0.0, 1.0)) * go
	if _sunk > 3.0: # swims: long strokes of its legs, no hops
		_high = 0.0
		_flight = go > 0.3 and p > 0.35


func _paint(delta: float, speed: float) -> void:
	_paint_in -= delta
	var calm := rider == null and speed < 4.0 and act == &""
	if calm and (_paint_in > 0.0 or not _in_view()):
		return
	_paint_in = 0.07 if calm else 0.0
	_seen_speed = lerpf(_seen_speed, speed, 1.0 - exp(-9.0 * delta)) if not calm else speed
	var long: float = 1.1 if act == &"dig" else data.skill_time
	var pose: StringName = POSE.get(act, &"")
	rig.gait.hold(_t, _steps, _seen_speed, data.trot_speed, data.gallop_speed, pose, clampf(act_time / long, 0.0, 1.0))
	if data.id == &"frog":
		_frog_pose(speed)
	rig.show_now([&"south", &"south_east", &"east", &"north_east", &"north"][VIEW[facing]], _flight)
	_shadow.queue_redraw()


func _frog_pose(speed: float) -> void:
	var g := rig.gait
	var p := fposmod(_steps, 1.0)
	var go := smoothstep(6.0, 40.0, speed) if act not in JUMPS else 1.0
	if act in JUMPS:
		p = lerpf(0.3, 0.95, clampf(act_time / data.skill_time, 0.0, 1.0))
	if _flight: # legs stretched as it goes up, drawn in as it comes down
		var u := clampf((p - 0.3) / 0.62, 0.0, 1.0)
		g.tail = Vector3(0, lerpf(-1.0, 8.0, u * u), lerpf(1.5, 1.0, u))
		g.chest.z += lerpf(1.8, -2.2, u)
		g.rump.z += lerpf(-1.2, 1.4, u)
	else: # down on its haunches before each hop
		var low := sin(clampf(p / 0.3, 0.0, 1.0) * PI) * 2.4 * go
		g.chest.z -= low
		g.rump.z -= low * 0.9
		g.neck += 0.06 * low
		g.chest.z += sin(_t * 5.2) * 0.35 * (1.0 - go) # its throat


func _in_view() -> bool:
	return is_inside_tree() and Rect2(Vector2.ZERO, get_viewport_rect().size).grow(60.0 * CameraZoom.now).has_point(get_global_transform_with_canvas().origin)


func _footfall(speed: float, right: bool) -> void:
	if remote and not _in_view():
		return
	if _prints and data.hooves and not remote:
		var side := Vector2(-velocity.y, velocity.x).normalized() * (3.0 if right else -3.0)
		_prints.stamp(global_position + side, posmod(roundi(velocity.angle() / (PI / 4.0)), 8), 2)
	var him := rider if rider else owner_knight
	if rider or global_position.distance_to(owner_knight.global_position) < 200.0:
		him.play_sound(data.hoof_sound)
	if speed > (data.trot_speed + data.gallop_speed) / 2.0 and rider and right:
		rider._kick_dust(4, 0.45)


func _show() -> void:
	var flip := facing in LEFT
	var low := roundf(_sunk)
	for i in 2:
		var s := _back if i == 0 else _front
		s.texture = rig.picture()
		s.region_rect = Rect2(BeastRig.CELL.x * i, 0, BeastRig.CELL.x, BeastRig.FEET.y + 14.0 - (low + 14.0 if low > 0.0 else 0.0))
		s.flip_h = flip
		s.offset = Vector2(-BeastRig.FEET.x, -BeastRig.FEET.y - roundf(_high) + low)


func _physics_process(delta: float) -> void:
	super(delta)
	if rider == null and not remote and act != &"":
		_end()


func _process(delta: float) -> void:
	if remote and is_instance_valid(owner_knight):
		_step_on(delta)
	super(delta)


func _draw_hint() -> void:
	if _near:
		WorldHint.draw_key(_hint, Vector2(0, -52))


# ---------------------------------------------------------------- co-op

func tell_state() -> Array:
	return [global_position.round(), facing, _steps, velocity, rider != null, act, act_time, _dir]


func follow(state: Array) -> void:
	facing = state[1]
	velocity = state[3]
	if absf(float(state[2]) - _steps) > 0.6:
		_steps = state[2]
	_dir = state[7]
	if act != state[5]:
		if state[5] == &"":
			_end()
		else:
			_begin(state[5])
			act_time = state[6]
	if bool(state[4]) != (rider != null):
		if state[4]:
			rider = owner_knight
			rider.mount = self
		else:
			if rider.mount == self:
				rider.mount = null
				rider.sit_at(Vector2.INF)
			rider = null
			_front.visible = false
		owner_knight.refresh_held()
	if _goal == Vector2.INF:
		global_position = state[0]
	_goal = state[0]
