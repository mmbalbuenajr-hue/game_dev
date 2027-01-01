class_name WildRig
extends GoblinRig
## A wild animal on the mounts' skeleton (BeastRig, BeastGait), standing on the goblins' stage. The gait is the mounts'; what it does with teeth, claws, tail and
## tongue is laid over it here (`_act`). On the giants' stage it is twice as large. Pictures and joints: tools/make_wild.py.

var core: BeastRig
var _skin: ShaderMaterial
var _bent: Transform2D = Transform2D.IDENTITY
var _off := Vector2.ZERO
var _air: bool = false
var _tongue: float = 0.0
var _sort: StringName


func wear(l: GoblinLook) -> void:
	look = l
	_sort = WildMoves.BODIES[l.body][0]
	if core:
		core.free()
	core = BeastRig.new(StringName(l.body))
	var kind: Dictionary = BeastGait.KINDS[_sort]
	core.gait.kind = kind
	_skin = ShaderMaterial.new()
	_skin.shader = BeastRig.SKIN
	material = _skin
	self_modulate = l.tone
	_clip = ""


func _exit_tree() -> void:
	if core and is_instance_valid(core):
		core.free()
		core = null


func pose_now(delta: float) -> void:
	if core == null:
		return
	var c := GoblinMoves.clip(look.stance, clip)
	var k := clampf(time / c.long, 0.0, 1.0) if not c.loop else fposmod(time / c.long, 1.0)
	var now := Time.get_ticks_msec() / 1000.0 + float(look.seed_ % 97)
	if clip != _clip:
		_blend = 1.0
		_clip = clip
	_blend = maxf(_blend - delta / 0.14, 0.0)
	var go := clip in ["walk", "run"]
	var speed := 0.0
	if go:
		speed = 34.0 if clip == "walk" else 150.0
	core.gait.hold(now, fposmod(time / c.long, 1.0) if go else 0.0, speed, 60.0, 120.0, &"", 0.0)
	_off = Vector2.ZERO
	_air = false
	_tongue = 0.0
	_bent = Transform2D.IDENTITY
	_act(k, now)
	var view: StringName = StringName(VIEW[facing])
	core._view = (core._leap if _air and not core._leap.is_empty() else core._book)["views"][view]
	core._way = BeastRig.WAYS[view]
	core._pose()
	_skin.set_shader_parameter("bx", core._bx)
	_skin.set_shader_parameter("by", core._by)
	var side := -1.0 if facing.ends_with("west") else 1.0
	var head: Vector2 = (core._view["poll"] as Vector2) / F
	hand = Vector2(head.x * side, head.y) * look.size + _off
	tip = hand + Vector2(core._way.x * side, core._way.y * 0.6) * (10.0 + _tongue) * look.size
	queue_redraw()


## `e`: 0 .. 1 .. 0 between the shares a and b of the clip, quick at its ends.
static func _hump(k: float, a: float, b: float) -> float:
	return sin(clampf((k - a) / maxf(b - a, 0.001), 0.0, 1.0) * PI)


static func _ease(k: float, a: float, b: float) -> float:
	return smoothstep(a, b, k)


func _act(k: float, now: float) -> void:
	var g := core.gait
	var leg := g.leg
	match clip:
		"walk", "run":
			if _sort == &"frog": # it goes in hops
				var air := _hump(k, 0.18, 0.72)
				_air = k > 0.18 and k < 0.72
				_off.y = -air * leg * (0.5 if clip == "walk" else 0.9)
				var low := _hump(k, 0.72, 1.0) + _hump(k, 0.0, 0.18) * 0.5
				_squash(1.0 + 0.10 * low, 1.0 - 0.16 * low)
		"idle":
			g.tail.x += sin(now * 2.6) * 1.0
		"graze": # its head down in the grass, tearing at it; now and then it chews and looks up
			var down := 1.0 - _ease(k, 0.72, 0.80) * (1.0 - _ease(k, 0.94, 1.0))
			g.neck -= (2.05 + 0.05 * sin(now * 7.0)) * down
			g.chest.z -= leg * 0.16 * down
			g.head += 0.75 * down + 0.04 * sin(now * 9.0)
			g.tail.x += maxf(sin(now * 2.3) - 0.6, 0.0) * 5.0
		"alert": # it stands stock still and listens
			g.neck += 0.16
			g.head -= 0.05
			g.tail.x += maxf(sin(now * 5.0) - 0.9, 0.0) * 9.0
		"sit": # it lies, and breathes
			_lie(1.0, now)
		"vigil": # it sleeps
			_lie(1.0, now)
			g.neck -= 0.12
		"hurt":
			var d := _hump(k, 0.0, 1.0)
			g.chest.y -= leg * 0.22 * d
			g.neck += 0.30 * d
			g.head -= 0.3 * d
			g.rump.z -= leg * 0.12 * d
		"dazed":
			_lie(0.55, now)
			g.turn += sin(k * TAU) * 3.0
			g.neck += sin(k * TAU * 2.0) * 0.12 - 0.2
		"death":
			var d := _ease(k, 0.0, 0.45)
			var hit := _hump(k, 0.0, 0.25)
			_lie(d * 1.05, 0.0)
			g.neck += 0.35 * hit - 0.42 * d
			g.head += -0.3 * hit + 0.30 * d
			_bent = Transform2D(0.10 * d * (1.0 if look.seed_ % 2 else -1.0), Vector2.ZERO)
		"bite", "gore":
			var back := _hump(k, 0.0, 0.46)
			var snap := _ease(k, 0.38, 0.50) * (1.0 - _ease(k, 0.62, 0.95))
			var low := 0.55 if clip == "gore" else 0.0
			g.chest.y += leg * (-0.34 * back + 0.62 * snap)
			g.chest.z += leg * (-0.18 * back - 0.10 * snap)
			g.rump.y += leg * (-0.24 * back + 0.30 * snap)
			g.neck += -0.40 * low * back * 2.0 + 0.16 * back * (1.0 - low) + (0.55 * low - 0.10) * snap
			g.head += 0.55 * low * back - (0.22 + 0.5 * low) * snap
			for l in ["fn", "ff"]:
				g.feet[l] += Vector3(0, leg * 0.42 * snap, 0)
			for l in ["hn", "hf"]:
				g.feet[l] += Vector3(0, -leg * 0.22 * snap, 0)
			_off.y += -leg * 0.10 * snap
		"maul", "swipe", "quake":
			var times := 2 if clip != "swipe" else 1
			for i in times:
				var a := float(i) / times
				var b := float(i + 1) / times
				var kk := clampf((k - a) / (b - a), 0.0, 1.0)
				var up := _ease(kk, 0.05, 0.40) * (1.0 - _ease(kk, 0.46, 0.60))
				var hit := _ease(kk, 0.46, 0.58) * (1.0 - _ease(kk, 0.78, 1.0))
				var l := "fn" if i % 2 == 0 else "ff"
				var s := 1.0 if i % 2 == 0 else -1.0
				g.feet[l] += Vector3(s * leg * (0.35 * up - 0.45 * hit), leg * (0.25 * up + 0.75 * hit), leg * (0.95 * up + 0.25 * hit))
				g.bend[l] = float(g.bend[l]) + 0.8 * up
				g.chest.z += leg * (0.30 * up - 0.12 * hit) * (1.5 if clip == "quake" else 1.0)
				g.chest.y += leg * (-0.12 * up + 0.30 * hit)
				g.chest.x += s * leg * (-0.14 * up + 0.16 * hit)
				g.turn += s * leg * (0.25 * up - 0.30 * hit)
				g.neck += 0.12 * up - 0.16 * hit
		"rear", "stamp", "crash": # up on its hind legs, and down with all of it
			var up := _ease(k, 0.04, 0.34) * (1.0 - _ease(k, 0.48, 0.57))
			var hit := _ease(k, 0.50, 0.58) * (1.0 - _ease(k, 0.80, 1.0))
			var high := 1.0 if clip == "rear" else 0.62
			g.chest.z += leg * (1.15 * high * up - 0.22 * hit)
			g.chest.y += leg * (-0.42 * high * up + 0.18 * hit)
			g.rump.z += leg * -0.16 * up
			g.neck += 0.10 * up - 0.24 * hit
			g.head += -0.30 * up + 0.2 * hit
			for l in ["fn", "ff"]:
				g.feet[l] += Vector3((1.0 if l == "fn" else -1.0) * leg * 0.12 * up, leg * 0.40 * up, leg * (1.25 * high) * up)
				g.bend[l] = float(g.bend[l]) + 0.9 * up
		"howl", "wake", "spit":
			var w := 0.0
			if clip == "wake":
				_lie(1.0 - _ease(k, 0.12, 0.45), now)
				w = _ease(k, 0.50, 0.62) * (1.0 - _ease(k, 0.88, 1.0))
			else:
				w = _ease(k, 0.10, 0.34) * (1.0 - _ease(k, 0.78, 1.0))
			if clip == "spit":
				var out := _ease(k, 0.50, 0.58) * (1.0 - _ease(k, 0.75, 1.0))
				g.neck += 0.34 * w * (1.0 - out) - 0.25 * out
				g.head += -0.3 * w * (1.0 - out) + 0.1 * out
				g.chest.y += leg * (-0.2 * w * (1.0 - out) + 0.3 * out)
				_squash(1.0 + 0.10 * w * (1.0 - out), 1.0 - 0.06 * out)
			else:
				g.neck += (0.42 if _sort == &"wolf" else 0.20) * w
				g.head -= (0.62 if _sort == &"wolf" else 0.35) * w - sin(now * 50.0) * 0.03 * w
				g.chest.z += leg * 0.10 * w
		"ready": # head low, a hoof scrapes the ground
			g.neck -= 0.36 * _ease(k, 0.0, 0.2)
			g.head += 0.34 * _ease(k, 0.0, 0.2)
			g.chest.z -= leg * 0.14
			var s := fposmod(k * 3.0, 1.0)
			g.feet["fn"] += Vector3(0, leg * (0.3 - 0.7 * s), leg * 0.24 * sin(s * PI))
		"pounce", "hop", "circle":
			var c := GoblinMoves.clip(look.stance, clip)
			var a := float(c.air[0]) / c.long
			var b := float(c.air[1]) / c.long
			var crouch := _ease(k, 0.0, a * 0.7) * (1.0 - _ease(k, a - 0.04, a))
			var land := _ease(k, b, b + 0.05) * (1.0 - _ease(k, b + 0.12, 1.0))
			g.chest.z -= leg * 0.36 * (crouch + land)
			g.rump.z -= leg * 0.42 * (crouch + land * 0.5)
			g.rump.y -= leg * 0.18 * crouch
			g.neck += 0.10 * crouch
			if k > a and k < b:
				g._act(&"jump", (k - a) / (b - a), now)
				_air = true
			_squash(1.0 + 0.08 * (crouch + land), 1.0 - 0.13 * (crouch + land))
		"tongue":
			_tongue = 46.0 * _ease(k, 0.42, 0.50) * (1.0 - _ease(k, 0.58, 0.74))
			_squash(1.0 + 0.06 * _hump(k, 0.0, 0.42), 1.0 - 0.07 * _hump(k, 0.0, 0.42))
			g.neck += 0.10 * _hump(k, 0.0, 0.45)
		"tail": # all of it turns, the tail comes round
			var wind := _ease(k, 0.05, 0.40) * (1.0 - _ease(k, 0.46, 0.56))
			var hit := _ease(k, 0.46, 0.58) * (1.0 - _ease(k, 0.72, 1.0))
			g.tail += Vector3(leg * (-2.4 * wind + 4.6 * hit), leg * 1.4 * hit, leg * 0.5 * (wind + hit))
			g.rump.x += leg * (0.5 * wind - 0.9 * hit)
			g.turn += leg * (0.5 * wind - 0.6 * hit)
		"hide", "spin": # into the shell
			var d := 1.0 if clip == "spin" else _ease(k, 0.1, 0.6)
			g.rump.z -= leg * 0.72 * d
			g.chest.z -= leg * 0.72 * d
			g.neck -= 0.5 * d
			g.turn = 0.0
			for l in BeastGait.LEGS:
				g.feet[l] = Vector3(0, (-1.0 if l[0] == "f" else 1.0) * leg * 0.5, leg * 0.05) * d
			if clip == "spin":
				_off = Vector2(sin(now * 60.0) * 1.2, 0)


func _lie(d: float, now: float) -> void:
	var g := core.gait
	var leg := g.leg
	g.rump.z -= leg * (0.66 + 0.02 * sin(now * 1.6)) * d
	g.chest.z -= leg * (0.62 + 0.03 * sin(now * 1.6 + 0.4)) * d
	g.neck -= 0.26 * d
	g.head += 0.20 * d
	g.turn = lerpf(g.turn, 0.0, d)
	for l in BeastGait.LEGS:
		var fore: bool = l[0] == "f"
		g.feet[l] = (g.feet[l] as Vector3).lerp(Vector3((1.0 if l[1] == "n" else -1.0) * leg * 0.10, leg * (0.62 if fore else 0.50), 0.0), d)
		g.bend[l] = 0.0
	_squash(1.0 + 0.06 * d, 1.0 - 0.10 * d)


func _squash(x: float, y: float) -> void:
	if _sort == &"frog":
		_bent = _bent.scaled(Vector2(x, y))


func _draw() -> void:
	if core == null or core._view.is_empty():
		return
	var side := -1.0 if facing.ends_with("west") else 1.0
	draw_set_transform_matrix(Transform2D(0.0, _off * F) * Transform2D().scaled(Vector2(side, 1.0) * look.size) * _bent)
	draw_mesh(core._view["all"], core._sheet())


func eyes() -> PackedVector2Array:
	var out := PackedVector2Array()
	if core == null or core._view.is_empty() or clip in ["hide", "spin"]:
		return out
	var side := -1.0 if facing.ends_with("west") else 1.0
	var t := Transform2D(0.0, _off * F) * Transform2D().scaled(Vector2(side, 1.0) * look.size) * _bent
	for e: Array in eye_spots(look.body + ("_leap" if _air and not core._leap.is_empty() else ""), 0, VIEW[facing]):
		var p := Vector3(e[0], e[1], 1.0)
		var a := int(e[2])
		var b := int(e[3])
		out.append(t * Vector2(core._bx[a].dot(p), core._by[a].dot(p)).lerp(Vector2(core._bx[b].dot(p), core._by[b].dot(p)), e[4]) / F)
	return out


## What the shader of the net can't draw: the toad's tongue (Goblin draws it over the picture).
func extra() -> Array:
	return [hand, tip] if _tongue > 2.0 else []
