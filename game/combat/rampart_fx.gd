class_name RampartFx
extends Node2D
## The looks of the Rising Rampart (docs/combat.md) round him from the first bend of the knees to the last dust, on
## whole pixels, each a layer of its own:
##   coil    dust pressed out from under the rear foot, faint lines gathering low beside him;
##   rise    a thick silver-white band behind the shield with bright edges, copies of the shield overlapping in
##           it at its fastest, thin lines of air driven upward;
##   after   the band fades at once, the dust settles.
## The band and the copies are read from the clip's own hand positions (SkeletonFrames), so they lie on the shield's path
## whatever the frame rate. What the blow does to a target is ImpactFx (&"rampart").
## RampartFx.follow(player, attack): goes with him, ends with the attack, frees itself.

const BAND := 11 ## frames of the clip the band is long
const COPIES: Array = [[2, 0.42], [4, 0.27], [6, 0.15]] ## shield copies: [frames behind, how clear]
const SILVER := Color("dfe7ee")
const EDGE := Color("ffffff")
const DUST := Color("b9a585")

var _who: Player
var _attack: AttackData
var _clip: StringName
var _ground: Node2D # the dust, behind him
var _over := false
var _back: float = 0.0 # 1 seen from behind: the shield is beyond him, so its band is sorted a pixel behind him
var _t: float = 0.0
var _puff_left: float = 0.0
var _rose := false
var _puffs: Array = [] # [at, speed, age, seconds, size]
var _air: Array = [] # [at, height, speed, age, seconds]
var _band: Array = [] # the last band drawn, for fading after an early end


static func follow(who: Player, attack: AttackData) -> RampartFx:
	var fx := RampartFx.new()
	fx._who = who
	fx._attack = attack
	fx._clip = who.sprite.animation
	fx._back = 1.0 if StringName(who.rig.facing) in SkeletonRig.OFF_HAND_BEHIND and who.rig.facing != "east" else 0.0
	fx.z_index = 0 if fx._back > 0.0 else 3
	who.get_parent().add_child(fx)
	fx.global_position = who.body_position().round() - Vector2(0, fx._back)
	return fx


func _ready() -> void:
	add_to_group(&"rampart_fx")
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_ground = Node2D.new()
	_ground.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_ground.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_ground.draw.connect(_draw_dust)
	get_parent().add_child(_ground)
	_ground.global_position = global_position + Vector2(0, -1)
	tree_exiting.connect(_ground.queue_free)


## The frame he is on (0 when it is over).
func _frame() -> int:
	return _who.sprite.frame


func _process(delta: float) -> void:
	_t += delta
	if not is_instance_valid(_who) or _who.sprite.animation != _clip or _t > 3.0:
		_over = true
	if not _over:
		global_position = _who.drawn_position().round() - Vector2(0, _back)
		var f := _frame()
		var push := _attack.move_frames.x
		if f < push and f > 4:
			_puff_left -= delta
			if _puff_left <= 0.0:
				_puff_left = 0.055
				_puff(_who.rig.joint(&"foot_r"), 1, 9.0, 0.45)
		if f >= push and not _rose:
			_rose = true
			_puff(_who.rig.joint(&"foot_r"), 7, 26.0, 0.6)
			var fwd := _who._attack_aim
			for i in 8:
				_air.append([Vector2(randf_range(-11, 11), randf_range(-9, 1)) + fwd * randf_range(2, 13), randf_range(6, 13), randf_range(85, 150),
					-0.012 * i, randf_range(0.16, 0.26)])
		if f == _attack.hit_frames[0] and _puffs.size() < 14:
			_puff(Vector2.ZERO, 6, 30.0, 0.65)
	for p: Array in _puffs:
		p[2] += delta
		p[0] += (p[1] as Vector2) * delta
		p[1] = (p[1] as Vector2) * exp(-5.0 * delta)
	_puffs = _puffs.filter(func(p: Array) -> bool: return p[2] < p[3])
	for a: Array in _air:
		a[3] += delta
	_air = _air.filter(func(a: Array) -> bool: return a[3] < a[4])
	queue_redraw()
	_ground.queue_redraw()
	if _over and _puffs.is_empty() and _air.is_empty():
		queue_free()


func _puff(at: Vector2, n: int, speed: float, seconds: float) -> void:
	for i in n:
		var way := Vector2.from_angle(randf_range(0, TAU)) * Vector2(1.0, 0.45)
		_puffs.append([global_position + at + way * 2.0, way * speed * randf_range(0.5, 1.2) + Vector2(0, -4), 0.0, seconds * randf_range(0.7, 1.1), randf_range(1.0, 2.4)])


func _draw_dust() -> void:
	for p: Array in _puffs:
		var k := float(p[2]) / float(p[3])
		var r := float(p[4]) * (0.7 + k * 1.1)
		var at := ((p[0] as Vector2) - _ground.global_position).round()
		var c := Color(DUST, 0.55 * (1.0 - k) * (1.0 - k))
		for y in range(-int(r), int(r) + 1):
			var w := int(sqrt(maxf(r * r - y * y, 0.0)))
			_ground.draw_rect(Rect2(at + Vector2(-w, y), Vector2(w * 2 + 1, 1)), c)


## Where the middle of the shield is on frame `f` of the clip, from his feet.
func _shield_at(f: int) -> Vector2:
	var rig := _who.rig
	var joints := rig.data.joints(_clip, f)
	return joints[rig.data.joint_index(&"hand_l")] + (SkeletonRig.OFF_HAND_NUDGE.get(StringName(rig.facing), Vector2.ZERO) as Vector2)


func _draw() -> void:
	draw_set_transform(Vector2(0, _back))
	for a: Array in _air:
		if a[3] < 0.0:
			continue
		var k := float(a[3]) / float(a[4])
		var top := (a[0] as Vector2) - Vector2(0, float(a[2]) * float(a[3]))
		draw_rect(Rect2(top.round(), Vector2(1, roundf(float(a[1]) * (1.0 - k * 0.6)))), Color(SILVER, 0.5 * (1.0 - k)))
	if _over:
		return
	var f := _frame()
	var push := _attack.move_frames.x
	if f > 6 and f < push: # the coil: short lines drawn in, low, toward the shield
		var k := float(f - 6) / (push - 6)
		var at := _shield_at(f)
		for i in 3:
			var turn := lerpf(2.4, 0.6, k) + i * 0.75
			var r := lerpf(15.0, 9.0, k) + i
			for q in 5:
				draw_rect(Rect2((at + Vector2.from_angle(turn + q * 0.09) * Vector2(r, r * 0.6)).round(), Vector2.ONE), Color(SILVER, 0.34 * sin(k * PI) * (q + 1) / 5.0))
		return
	var last := mini(f, _attack.hit_frames[_attack.hit_frames.size() - 1] + 1)
	var gone := clampf(1.0 - (f - last) / 6.0, 0.0, 1.0) # once he is up the band goes in a tenth of a second
	if f < push or gone <= 0.0:
		return
	var tex := _who.rig.off_hand.texture
	var half := tex.get_width() * 0.5 if tex else 5.0
	_draw_band(maxi(push, last - BAND), last, half, gone)
	if tex and f <= last + 1:
		for c: Array in COPIES:
			if last - int(c[0]) >= push:
				draw_texture(tex, (_shield_at(last - int(c[0])) - tex.get_size() / 2.0).round(), Color(1.25, 1.3, 1.4, float(c[1])))


func _draw_band(from: int, to: int, half: float, gone: float) -> void:
	var path: Array[Vector2] = []
	for f in range(from, to):
		for q in 3: # three steps to a frame: a round curve
			path.append(_shield_at(f).lerp(_shield_at(f + 1), q / 3.0))
	path.append(_shield_at(to))
	if path.size() < 3:
		return
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for i in path.size():
		var way := path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]
		var side := way.orthogonal().normalized() if way.length() > 0.1 else (left[-1] - right[-1]).normalized() if not left.is_empty() else Vector2.RIGHT
		var k := float(i) / (path.size() - 1)
		var w := half * (0.25 + 0.75 * sqrt(k)) # a point at the tail, as wide as the shield at its head
		left.append(path[i] + side * w)
		right.append(path[i] - side * w)
	for i in range(1, path.size()):
		var k := float(i) / (path.size() - 1)
		var c := Color(SILVER, 0.62 * k * k * gone)
		var mid := Color(EDGE, 0.4 * k * k * gone)
		draw_primitive(PackedVector2Array([left[i - 1], right[i - 1], right[i], left[i]]), PackedColorArray([c, c, c, c]), PackedVector2Array())
		draw_primitive(PackedVector2Array([path[i - 1].lerp(left[i - 1], 0.45), path[i - 1].lerp(right[i - 1], 0.2), path[i].lerp(right[i], 0.2), path[i].lerp(left[i], 0.45)]),
			PackedColorArray([mid, mid, mid, mid]), PackedVector2Array())
	for edge: PackedVector2Array in [left, right]: # the thin bright rims
		for i in range(1, edge.size()):
			var k := float(i) / (edge.size() - 1)
			var n := int(maxf(absf(edge[i].x - edge[i - 1].x), absf(edge[i].y - edge[i - 1].y))) + 1
			for q in n:
				draw_rect(Rect2(edge[i - 1].lerp(edge[i], float(q) / n).round(), Vector2.ONE), Color(EDGE, 0.95 * k * gone))
