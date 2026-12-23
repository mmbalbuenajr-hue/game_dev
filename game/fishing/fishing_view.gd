class_name FishingView
extends Node2D
## What fishing shows on the water (made by FishingController on the map, right over the lily pads and
## under everything standing): the float bobbing, dipping and going under; the fish's shadow under
## the surface (in PondLife, tinted per species); ripple rings, splashes, the wake a running fish
## leaves, fish leaping clear; the landed fish swung out to him and held up to show.

const RIPPLE := preload("res://assets/art/fx/pond/ripple.png")
const BOBBER := preload("res://assets/art/fishing/bobber.png")
const BOBBER_LOW := preload("res://assets/art/fishing/bobber_low.png")
const WAKE_COLOR := Color(0.78, 0.82, 0.8, 0.55)
const SPRAY_COLOR := Color(0.82, 0.86, 0.86, 0.9)

var controller: FishingController
var _bobber: Sprite2D
var _shadow: Sprite2D
var _shadow_parent: Node2D
var _held: Sprite2D ## the landed fish (swung out, then held up)
var _wakes: Array[Dictionary] = [] ## {pos, angle, age}
var _wake_left: float = 0.0
var _ring_left: float = 0.0
var _frame_t: float = 0.0
var _dot: ImageTexture


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var img := Image.create(1, 1, false, Image.FORMAT_RGBA8)
	img.fill(Color.WHITE)
	_dot = ImageTexture.create_from_image(img)
	_bobber = Sprite2D.new()
	_bobber.texture = BOBBER
	_bobber.offset = Vector2(0, -3)
	_bobber.visible = false
	add_child(_bobber)
	_held = Sprite2D.new()
	_held.visible = false
	_held.z_index = 20
	add_child(_held)


## The shadow lives under the surface (PondLife), like the pond's own fish.
func setup(shadow_parent: Node2D) -> void:
	_shadow_parent = shadow_parent
	_shadow = Sprite2D.new()
	_shadow.hframes = 4
	_shadow.visible = false
	_shadow.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_shadow_parent.add_child(_shadow)


func show_shadow(fish: FishData) -> void:
	if _shadow == null or fish == null:
		return
	var path := FishingController.SHADOW_ART % fish.silhouette
	_shadow.texture = load(path) if ResourceLoader.exists(path) else load(FishingController.SHADOW_ART % "fish_m")
	_shadow.modulate = fish.shadow_tint
	_shadow.visible = true


func hide_shadow() -> void:
	if _shadow:
		_shadow.visible = false
	_wakes.clear()


## A copy of the shadow darts off and fades (the fish gone).
func flee_shadow(at: Vector2, heading: float) -> void:
	if _shadow == null or _shadow.texture == null or at == Vector2.INF:
		return
	var ghost := Sprite2D.new()
	ghost.texture = _shadow.texture
	ghost.hframes = 4
	ghost.modulate = _shadow.modulate
	ghost.position = at.round()
	ghost.rotation = heading
	_shadow_parent.add_child(ghost)
	var t := ghost.create_tween().set_parallel()
	t.tween_property(ghost, ^"position", at + Vector2.from_angle(heading) * 40.0, 0.8).set_ease(Tween.EASE_OUT)
	t.tween_property(ghost, ^"modulate:a", 0.0, 0.8)
	t.chain().tween_callback(ghost.queue_free)
	_shadow.visible = false


func ripple(at: Vector2, scale_by: float = 1.0) -> void:
	var ring := Sprite2D.new()
	ring.texture = RIPPLE
	ring.hframes = 6
	ring.position = at.round()
	ring.scale = Vector2.ONE * maxf(1.0, roundf(scale_by * 2.0) / 2.0)
	add_child(ring)
	var t := ring.create_tween()
	t.tween_property(ring, ^"frame", 5, 0.9 * maxf(scale_by, 0.6)).from(0)
	t.tween_callback(ring.queue_free)


## Water thrown up: droplets in an arc and a ring.
func splash(at: Vector2, strength: float = 1.0) -> void:
	var p := CPUParticles2D.new()
	p.texture = _dot
	p.position = at.round()
	p.z_index = 15
	p.one_shot = true
	p.explosiveness = 0.9
	p.amount = int(8 + 14 * strength)
	p.lifetime = 0.55
	p.direction = Vector2.UP
	p.spread = 55.0
	p.initial_velocity_min = 25.0 * strength + 10.0
	p.initial_velocity_max = 55.0 * strength + 15.0
	p.gravity = Vector2(0, 220)
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.0
	p.color = SPRAY_COLOR
	var fade := Gradient.new()
	fade.set_color(0, SPRAY_COLOR)
	fade.set_color(1, Color(SPRAY_COLOR, 0.0))
	p.color_ramp = fade
	add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)
	ripple(at, 1.0 + strength * 0.5)


## The fish leaps clear of the water and drops back in.
func jump(fish: FishData, at: Vector2, heading: float) -> void:
	if fish == null or fish.item == null or fish.item.icon == null:
		splash(at, 1.0)
		return
	var s := Sprite2D.new()
	s.texture = fish.item.icon
	s.z_index = 20
	s.position = at.round()
	s.flip_h = cos(heading) < 0.0
	add_child(s)
	var to := at + Vector2.from_angle(heading) * 18.0
	var dur := 0.55
	var t := s.create_tween()
	t.tween_method(_jump_step.bind(s, at, to), 0.0, 1.0, dur)
	t.tween_callback(splash.bind(to, 1.0))
	t.tween_callback(s.queue_free)
	splash(at, 0.8)


func _jump_step(k: float, s: Sprite2D, from: Vector2, to: Vector2) -> void:
	s.position = (from.lerp(to, k) + Vector2(0, -22.0 * 4.0 * k * (1.0 - k))).round()
	s.rotation = (k - 0.5) * (1.2 if s.flip_h else -1.2)


func _process(delta: float) -> void:
	var c := controller
	if c == null:
		return
	_frame_t += delta
	_update_bobber(c)
	_update_shadow(c, delta)
	_update_held(c)
	for w in _wakes:
		w["age"] = float(w["age"]) + delta
	while not _wakes.is_empty() and float(_wakes[0]["age"]) > 0.7:
		_wakes.pop_front()
	queue_redraw()


func _update_bobber(c: FishingController) -> void:
	var p := c.phase
	var on_water := p >= FishingController.Phase.WAITING and p <= FishingController.Phase.NIBBLING
	var flying := p == FishingController.Phase.CASTING
	_bobber.visible = (on_water or flying or (p == FishingController.Phase.BITE and _frame_t * 6.0 - floor(_frame_t * 6.0) < 0.3)) \
		and c.bobber_pos != Vector2.INF
	if not _bobber.visible:
		return
	if flying:
		_bobber.texture = BOBBER
		_bobber.z_index = 20
		_bobber.position = c.flight_position().round()
		return
	_bobber.z_index = 0
	var bob := roundf(sin(_frame_t * 2.2) * 0.6)
	_bobber.texture = BOBBER_LOW if c.bobber_dip > 0.0 or c.bobber_under else BOBBER
	_bobber.position = (c.bobber_pos + Vector2(0, bob + (1.0 if c.bobber_dip > 0.0 else 0.0))).round()
	if c.bobber_under:
		_bobber.texture = BOBBER_LOW
		_bobber.position += Vector2(0, 2)


func _update_shadow(c: FishingController, delta: float) -> void:
	if _shadow == null:
		return
	var show := c.shadow_pos != Vector2.INF and c.fish != null and c.phase >= FishingController.Phase.APPROACH \
		and c.phase <= FishingController.Phase.FIGHTING
	if not show:
		_shadow.visible = false
		return
	_shadow.visible = true
	_shadow.position = c.shadow_pos.round()
	_shadow.rotation = c.shadow_heading
	var tint := c.fish.shadow_tint
	var a := tint.a * (c.shadow_alpha if c.phase == FishingController.Phase.APPROACH else 1.0)
	if c.phase == FishingController.Phase.FIGHTING:
		a = maxf(a, 0.62) # a hooked fish is close under the surface: easier to see
	_shadow.modulate = Color(tint, a)
	var speed := 6.0 if c.phase == FishingController.Phase.FIGHTING else 3.0
	_shadow.frame = int(_frame_t * speed) % 4
	if c.phase == FishingController.Phase.FIGHTING and c.encounter:
		var enc := c.encounter
		var moving := enc.state != FishingEncounter.State.EXHAUSTED
		_wake_left -= delta
		if moving and _wake_left <= 0.0:
			_wake_left = 0.09 if enc.state == FishingEncounter.State.DASHING else 0.16
			_wakes.append({"pos": c.shadow_pos, "angle": c.shadow_heading, "age": 0.0})
		_ring_left -= delta
		if _ring_left <= 0.0:
			_ring_left = 0.5 if enc.is_fighting() else 1.1
			ripple(c.shadow_pos, 0.6) # where the line cuts the water


func _update_held(c: FishingController) -> void:
	var fish := c.fish
	if c.phase == FishingController.Phase.LANDING and fish and fish.item:
		_held.visible = true
		_held.texture = fish.item.icon
		_held.position = c.landing_position().round()
		_held.rotation = sin(_frame_t * 30.0) * 0.4 # wriggling
	elif c.phase == FishingController.Phase.SHOWING and fish and fish.item:
		_held.visible = true
		_held.texture = fish.item.icon
		_held.rotation = sin(_frame_t * 9.0) * 0.15
		_held.position = (c.player.global_position + Vector2(0, -38 + roundf(sin(_frame_t * 4.0)))).round()
	else:
		_held.visible = false


## Wakes: a small V of light lines trailing behind the running fish, spreading and fading.
func _draw() -> void:
	for w in _wakes:
		var age := float(w["age"])
		var k := age / 0.7
		var at: Vector2 = w["pos"]
		var back := Vector2.from_angle(float(w["angle"]) + PI)
		var side := back.orthogonal()
		var col := Color(WAKE_COLOR, WAKE_COLOR.a * (1.0 - k))
		var spread := 2.0 + k * 5.0
		for s: float in [-1.0, 1.0]:
			var a := at + back * (3.0 + k * 3.0) + side * s * spread
			var b := a + back * 2.0 + side * s * 2.0
			for i in 3:
				var p := a.lerp(b, i / 2.0).round()
				draw_rect(Rect2(p, Vector2(1, 1)), col)
