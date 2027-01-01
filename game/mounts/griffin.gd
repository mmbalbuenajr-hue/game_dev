class_name Griffin
extends Mount
## The mount that flies (docs/mounts.md "The griffin"): Mount does the riding, rising and landing, this is how it looks and moves: GriffinRig.
##
## In the air its wings never stand still: it beats them slower or faster by what it does, and only in full flight lets the air carry it for a moment now and
## then. On the ground they are folded; standing about, it opens them from time to time and gives a beat or two (`_ruffle`).

const TILT := 90.0 ## px/s: slower than this it hangs in the air, reared up
const RUFFLE := 1.9 ## s

var rig: GriffinRig

var _steps: float = randf()
var _t: float = randf() * 20.0
var _turn: float = 0.0 ## through its beat
var _hangs: float = 1.0 ## 1 hanging in one place .. 0 in flight
var _carried: float = 0.0 ## 1 gliding
var _glide_in: float = 4.0 ## s till it glides, or beats again
var _strong: float = 1.0
var _ruffle: float = 0.0 ## s left of it
var _ruffle_in: float = 4.0
var _speed: float = 0.0
var _paint_in: float = 0.0


func _load_looks() -> void:
	rig = GriffinRig.new()
	add_child(rig)
	_clips.assign([&"idle", &"walk", &"hover", &"fly", &"glide"])


func seat() -> Vector2:
	return Vector2(-rig.seat.x, rig.seat.y) if facing in LEFT else rig.seat


func _step_on(delta: float) -> void:
	_t += delta
	var speed := velocity.length()
	_speed = lerpf(_speed, speed, 1.0 - exp(-8.0 * delta))
	if air > 0.02 or flying:
		_beat(delta)
	else:
		_walk(delta, speed)
	_paint(delta)
	_show()


func _walk(delta: float, speed: float) -> void:
	clip = &"idle" if speed < 8.0 else &"walk"
	if speed > 4.0:
		var before := _steps
		_steps += rig.gait.kind["pace"] * (0.8 + minf(speed, 300.0) / 112.0) * delta
		if int(_steps * 2.0) != int(before * 2.0) and not remote:
			var him := rider if rider else owner_knight
			if rider or global_position.distance_to(owner_knight.global_position) < 200.0:
				him.play_sound(data.hoof_sound)
	if _ruffle > 0.0:
		_ruffle = maxf(_ruffle - delta, 0.0)
		_wing_on(delta * 1.5)
		if speed > 20.0:
			_ruffle = minf(_ruffle, 0.3)
	elif speed < 4.0:
		_ruffle_in -= delta
		if _ruffle_in <= 0.0:
			_ruffle_in = randf_range(4.5, 8.0) if rider else randf_range(9.0, 18.0)
			_ruffle = RUFFLE
			_turn = 0.82
	rig.spread = move_toward(rig.spread, 1.0 if _ruffle > 0.35 else 0.0, delta * 3.4)
	_hangs = 1.0
	_carried = 0.0
	_glide_in = 4.0
	_strong = 0.6
	rig.flap(_turn, _strong, 0.34)


func _beat(delta: float) -> void:
	var fast := _speed > data.flight_speed + 30.0
	_ruffle = 0.0
	rig.spread = move_toward(rig.spread, 1.0, delta * 4.5)
	_hangs = move_toward(_hangs, 1.0 if _speed < TILT or air < 0.6 else 0.0, delta * 2.4)
	# it lets the air carry it only in full flight, never while it hangs in one place
	_glide_in -= delta
	var may := _hangs <= 0.0 and air >= 1.0 and not fast and _speed > 190.0
	if not may:
		_glide_in = maxf(_glide_in, 2.6) if _carried < 0.5 else 0.0
	var glides := may and _carried > 0.5
	if _glide_in <= 0.0:
		glides = may and not glides
		_glide_in = randf_range(2.0, 3.2) if glides else randf_range(3.5, 6.0)
		_gliding = glides
	if not may:
		_gliding = false
	_carried = move_toward(_carried, 1.0 if _gliding else 0.0, delta * 2.2)
	_strong = lerpf(lerpf(0.78, 1.0, _hangs), 0.95, 1.0 if fast else 0.0) * (1.0 - _carried)
	_wing_on(delta * (1.95 if air < 1.0 and flying else lerpf(1.25, 1.6, _hangs) if not fast else 1.85) * (1.0 - 0.75 * _carried))
	rig.flap(_turn, _strong, lerpf(0.10, 0.20, _hangs) + 0.04 * sin(_t * 1.3) * _carried)
	clip = &"glide" if _carried > 0.5 else (&"hover" if _hangs > 0.5 else &"fly")


var _gliding: bool = false


func _wing_on(by: float) -> void:
	var before := _turn
	_turn = fposmod(_turn + by, 1.0)
	if before > _turn and _carried < 0.6 and (is_near(owner_knight) or rider): # (down they go)
		owner_knight.play_sound(&"wing_beat")


func _paint(delta: float) -> void:
	_paint_in -= delta
	var calm := rider == null and _speed < 4.0 and air <= 0.0 and rig.spread <= 0.0
	if (calm and _paint_in > 0.0) or not _in_view():
		return
	_paint_in = 0.07 if calm else 0.0
	var g := rig.gait
	var up := smoothstep(0.0, 0.35, air)
	g.hold(_t, _steps, _speed * (1.0 - up), data.trot_speed, data.gallop_speed, &"", 0.0)
	if rig.spread > 0.0:
		var lift := -cos(TAU * _turn + 0.5) * 2.3 * _strong * lerpf(0.35, 1.0, up) * rig.spread # each beat throws it up a little
		var rear := lerpf(-0.5, 1.0, _hangs) * up
		g.chest += Vector3(0, -1.0 * rear, lift + 3.6 * rear)
		g.rump += Vector3(0, 0.8 * rear, lift * 0.8 - 3.2 * rear)
		g.neck += -0.10 * rear + (-0.16 * (1.0 - _hangs) + sin(TAU * _turn) * 0.05 * _strong) * up
		g.head += (0.16 * rear + 0.10 * (1.0 - _hangs)) * up
		var trail := 1.0 - _hangs
		for l: String in BeastGait.LEGS:
			var fore := l[0] == "f"
			var late := sin(TAU * _turn - (0.9 if fore else 1.5) - (0.5 if l[1] == "f" else 0.0)) * 1.1 * _strong
			# hanging: forelegs half drawn up, hind legs dangling; in flight: forefeet under its breast, hind legs stretched out behind
			var hung := Vector3(0, 2.0 + late, 4.6) if fore else Vector3(0, 1.5 - late, 0.8)
			var flown := Vector3(0, 2.6, 9.0 + late * 0.4) if fore else Vector3(0, -12.0, 8.4 + late * 0.6)
			g.feet[l] = (g.feet[l] as Vector3).lerp(hung.lerp(flown, trail) + (g.chest if fore else g.rump), up)
			g.bend[l] = lerpf(g.bend[l], lerpf(0.75, 1.25 if fore else 1.1, trail), up)
		g.tail = g.tail.lerp(Vector3(sin(_t * 2.1) * 2.0, lerpf(1.0, -7.0, trail), lerpf(0.5, 9.0, trail) - lift * 0.8), up)
	rig.show_now([&"south", &"south_east", &"east", &"north_east", &"north"][VIEW[facing]])
	_shadow.queue_redraw()


func _in_view() -> bool:
	return is_inside_tree() and Rect2(Vector2.ZERO, get_viewport_rect().size).grow(90.0 + 90.0 * CameraZoom.now).has_point(get_global_transform_with_canvas().origin)


func _show() -> void:
	var flip := facing in LEFT
	for i in 2:
		var s := _back if i == 0 else _front
		s.texture = rig.picture()
		s.region_rect = Rect2(rig.cell.x * i, 0, rig.cell.x, rig.cell.y)
		s.flip_h = flip
		s.offset = Vector2(-rig.feet_at.x, -rig.feet_at.y - height())


## Its true shadow on the land: the body, and the wings as far as they are spread over it.
func _draw_shadow(on: Node2D) -> void:
	var less := 1.0 - 0.12 * air
	var dark := Color(0, 0, 0, 0.28 + 0.06 * air)
	var way := Player.facing_vector(facing).normalized()
	var flat := func(p: Vector2) -> Vector2: # p: to its right, forward
		return Vector2(p.y * way.x - p.x * way.y, BeastRig.DEEP * (p.x * way.x + p.y * way.y)) * less
	var body := PackedVector2Array()
	for k in 20:
		var a := k * TAU / 20.0
		body.append(flat.call(Vector2(cos(a) * 7.0, sin(a) * 16.0)))
	on.draw_colored_polygon(body, dark)
	if rig.spread < 0.1:
		return
	var out := rig.spread * GriffinRig.SPAN
	var elbow := out * 0.46 * cos(rig.arm)
	var tip := elbow + out * 0.54 * cos(rig.arm + rig.hand) * cos(rig.fold)
	var back := out * 0.54 * sin(rig.fold)
	for side: float in [1.0, -1.0]:
		var wing := PackedVector2Array()
		for p: Vector2 in [Vector2(6, 9), Vector2(6 + elbow, 10), Vector2(6 + tip, 6 - back), Vector2(6 + tip * 0.9, 0 - back), Vector2(6 + elbow, -5), Vector2(6, -6)]:
			wing.append(flat.call(Vector2(p.x * side, p.y)))
		if absf(_area(wing)) > 2.0 and not Geometry2D.triangulate_polygon(wing).is_empty():
			on.draw_colored_polygon(wing, dark)


static func _area(p: PackedVector2Array) -> float:
	var sum := 0.0
	for i in p.size():
		sum += p[i].cross(p[(i + 1) % p.size()])
	return sum / 2.0


func _process(delta: float) -> void:
	if remote and is_instance_valid(owner_knight):
		_step_on(delta)
	super(delta)


# ---------------------------------------------------------------- co-op

func tell_state() -> Array:
	return [global_position.round(), facing, _turn, velocity, rider != null, air, flying]


func _hear(state: Array) -> void:
	velocity = state[3]
	flying = state[6]
	var off := fposmod(float(state[2]) - _turn + 0.5, 1.0) - 0.5
	if absf(off) > 0.2:
		_turn = state[2]
