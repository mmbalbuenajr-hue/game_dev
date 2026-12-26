class_name Wading
extends Node
## Somebody in the water (docs/rivers.md): made by every Player. Looks how deep it is where he stands and wades or swims
## him: shallow water slows him, from medium depth on he swims (no fighting, no tools, it costs strength), slower still over
## the deep. A horse goes no further than the shallows. The rivers' current pushes him along. Numbers: data/water/rules.tres.
##
## He sinks by a negative Player.lift, and a patch of the same water is drawn over what is under it (`_cover`), so it
## also shows on another player's screen, who only gets the lift.

signal changed(state: int)

enum { DRY, WADING, SWIMMING }

const SINK_WADE := 4.0
const SINK_SWIM := 11.0
const COVER := Vector2i(34, 26)
const RUN := 84.0 ## px/s: from here on he runs through the water (_run)
const STRIDE := 21.0 ## px between two steps then

static var _shapes: Array[ImageTexture] = []

var player: Player
var soaking: Soaking ## how wet he is
var state: int = DRY
var deep: bool = false ## he swims over the deep
var tired: float = 0.0 ## s he has been without strength in the water
var _cover: Sprite2D
var _arms: Node2D # the ring of water round him and his arms
var _waters: FishingWaters
var _home: Home
var _sink: float = 0.0
var _step: float = 0.0
var _stroke: float = 0.0
var _pace: float = 0.0 ## px/s he goes, as seen (other players too)
var _was := Vector2.INF
var _foot: float = 1.0
var _drift := Vector2.ZERO


static func make(for_: Player) -> Wading:
	var w := Wading.new()
	w.name = "Wading"
	w.player = for_
	for_.add_child(w)
	w.soaking = Soaking.new()
	w.soaking.player = for_
	w.add_child(w.soaking)
	return w


func waters() -> FishingWaters:
	if _waters == null or not is_instance_valid(_waters):
		_waters = get_tree().get_first_node_in_group(&"fishing_waters") as FishingWaters
	return _waters


## How deep it is there for somebody on foot: DRY (land, ice, a bridge), WADING, SWIMMING, or 3: the deep.
func depth_at(at: Vector2) -> int:
	var w := waters()
	if w == null or not w.can_float(at):
		return DRY
	if _home == null or not is_instance_valid(_home):
		_home = get_tree().get_first_node_in_group(&"home") as Home
	if _home and _home.is_bridge(Home.tile_at(at)):
		return DRY
	var seasons := Seasons.of(get_tree())
	if seasons and seasons.ice >= 0.5 and seasons.frozen_at(at):
		return DRY
	return 1 + int(w.depth_at(at))


## Before he moves: what he does in the water this step. Returns the current's push, px/s.
func update(delta: float) -> Vector2:
	var now := DRY
	if not player.on_boards and player.boat == null and (player.mount == null or not player.mount.is_airborne()):
		now = depth_at(player.global_position)
	deep = now > SWIMMING
	now = mini(now, SWIMMING)
	if player.mount:
		now = mini(now, WADING)
	if now != state:
		_enter(now)
	if state == DRY:
		tired = 0.0
		return Vector2.ZERO
	var rules := Rivers.rules
	var rivers := Rivers.of(get_tree())
	var flow := rivers.flow_at(player.global_position) if rivers else Vector2.ZERO
	if state == WADING:
		tired = 0.0
		return flow * (rules.wade_push if player.mount == null else 0.0)
	if player.stamina <= 0.0:
		tired += delta
		if tired > rules.drown_after:
			player.take_damage(rules.drown_damage * delta)
	else:
		tired = maxf(tired - delta, 0.0)
	player.spend_stamina((rules.swim_stamina if player.velocity.length() > 12.0 else rules.float_stamina) * (rules.deep_stamina if deep else 1.0) * delta, true)
	return flow * rules.swim_push


## x his walking speed.
func speed_scale() -> float:
	match state:
		WADING:
			return Rivers.rules.wade_speed
		SWIMMING:
			return Rivers.rules.swim_speed * (Rivers.rules.tired_speed if player.is_exhausted() else 1.0) * (Rivers.rules.deep_speed if deep else 1.0)
	return 1.0


## A horse turns back where it would have to swim: takes out of `v` what would carry it there.
func hold_back(v: Vector2, delta: float) -> Vector2:
	if player.mount == null:
		return v
	var at := player.global_position
	var limit := WADING
	var here := depth_at(at)
	if here > limit: # he is in it already (a loaded game, a push): anywhere shallower is fine
		return v
	if v.x != 0.0 and depth_at(at + Vector2(v.x * delta + signf(v.x) * 2.0, 0)) > limit:
		v.x = 0.0
	if v.y != 0.0 and depth_at(at + Vector2(0, v.y * delta + signf(v.y) * 2.0)) > limit:
		v.y = 0.0
	if v != Vector2.ZERO and depth_at(at + v * delta) > limit:
		return Vector2.ZERO
	return v


func _enter(now: int) -> void:
	var was := state
	state = now
	if now == SWIMMING:
		player.stop_for_water()
	player.refresh_held()
	if player.mount == null and not player.is_knocked_out() and maxi(was, now) == SWIMMING:
		splash(1.0 if was == DRY or now == DRY else 0.6)
		player.play_sound(&"water_plop" if now == SWIMMING else &"puddle_step")
	elif was == DRY:
		splash(0.4)
		player.play_sound(&"puddle_step")
	changed.emit(now)


func _process(delta: float) -> void:
	if player.remote: # the other PC tells how deep he is in
		_sink = maxf(-player.lift, 0.0) if not player.on_boards else 0.0
		state = SWIMMING if _sink > SINK_WADE + 3.0 else (WADING if _sink > 0.0 else DRY)
	elif not player.on_boards:
		var want: float = [0.0, SINK_WADE, SINK_SWIM][state] if player.mount == null and player.boat == null else 0.0
		if _sink != want:
			_sink = move_toward(_sink, want, delta * 60.0)
			player.set_lift(-_sink)
	var moved := player.global_position - _was if _was != Vector2.INF else Vector2.ZERO
	_was = player.global_position
	if delta > 0.0:
		_pace = lerpf(_pace, minf(moved.length() / delta, 400.0), 1.0 - exp(-12.0 * delta))
	_draw_water()
	if state == DRY or player.boat or player.is_knocked_out():
		return
	var rivers := Rivers.of(get_tree())
	if rivers and moved.length() < 24.0 and delta > 0.0: # the water parts round him, and trails behind him when he goes
		var going := moved / delta
		_drift = _drift.lerp(going, 1.0 - exp(-9.0 * delta))
		rivers.things.wake(player.global_position + Vector2(0, -2 if state == WADING else -4), (rivers.flow_at(player.global_position) - _drift) * (0.45 if state == WADING else 0.8), 4.0 if state == WADING else 7.0)
	var speed := player.velocity.length() if not player.remote else player.sprite.speed_scale * 40.0
	if state == WADING and _pace > RUN and speed > 12.0:
		_run(delta)
		return
	_step -= delta * (1.0 if speed > 12.0 else 0.35)
	if _step <= 0.0:
		_step = 0.34 if state == WADING else 0.42
		_ring()
		if speed > 12.0:
			splash(0.22 if state == WADING else 0.3)
			if not player.remote:
				player.play_sound(&"puddle_step" if state == WADING else &"swim_stroke")


## Running, or on a horse: every step throws the water up on both sides and leaves foam behind.
func _run(delta: float) -> void:
	_step = minf(_step, STRIDE / _pace) - delta
	if _step > 0.0:
		return
	_step = STRIDE / _pace
	_foot = -_foot
	var way := player.velocity.normalized() if player.velocity.length() > 12.0 else Player.facing_vector(player.facing)
	var hard := clampf(_pace / 150.0, 0.6, 1.5) * (1.3 if player.mount else 1.0)
	var wide := 7.0 if player.mount else 3.0
	var side := way.orthogonal()
	var at := player.position + way * 5.0 + Vector2(0, 1)
	for s: float in [-1.0, 1.0]: # higher on the side of the foot that lands
		var much := hard * (1.0 if s == _foot else 0.55)
		spray(player.get_parent(), at + side * s * wide, much * 1.15, side * s * 0.7 + way * 0.4 + Vector2(0, -1.1), 24.0)
	_foam(player.position + side * _foot * wide + Vector2(0, 1), hard)
	_ring()
	if not player.remote:
		player.play_sound(&"puddle_step")


## White water that stays on the surface for a moment where a foot came down.
func _foam(at: Vector2, hard: float) -> void:
	var p := CPUParticles2D.new()
	p.position = at
	p.z_index = 0
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = ceili(16 * hard)
	p.lifetime = 0.7
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(5, 2) * hard
	p.spread = 180.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = 3.0
	p.initial_velocity_max = 11.0
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.86, 0.93, 0.92, 0.9))
	ramp.set_color(1, Color(0.60, 0.72, 0.72, 0.0))
	p.color_ramp = ramp
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.0
	p.finished.connect(p.queue_free)
	player.get_parent().add_child(p)
	p.emitting = true


func _ring() -> void:
	var rivers := Rivers.of(get_tree())
	if rivers:
		rivers.things.ring(player.global_position + Vector2(0, -1), 24.0 if state == SWIMMING else 17.0, 0.9)
		return
	var spawner := get_tree().get_first_node_in_group(&"critter_spawner") as CritterSpawner
	if spawner:
		spawner.ripple(player.global_position + Vector2(0, 1))


## Drops thrown up round him (strength 0..1).
func splash(strength: float) -> void:
	spray(player.get_parent(), player.position + Vector2(0, 1), strength)


static func spray(parent: Node, at: Vector2, strength: float, way: Vector2 = Vector2.UP, spread: float = 48.0) -> void:
	var p := CPUParticles2D.new()
	p.position = at
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = ceili(4 + 18 * strength)
	p.lifetime = 0.35 + 0.25 * strength
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(3 + 5 * strength, 1)
	p.direction = way
	p.spread = spread
	p.initial_velocity_min = 14.0 + 20.0 * strength
	p.initial_velocity_max = 26.0 + 52.0 * strength
	p.gravity = Vector2(0, 190)
	p.scale_amount_min = 1.0
	p.scale_amount_max = 1.0 + strength
	var ramp := Gradient.new()
	ramp.set_color(0, Color("d3e4e3") if strength > 0.5 else Color("b9cfcf"))
	ramp.set_color(1, Color(0.42, 0.56, 0.58, 0.0))
	p.color_ramp = ramp
	p.finished.connect(p.queue_free)
	parent.add_child(p)
	p.emitting = true


# ---------------------------------------------------------------- the water over him

func _draw_water() -> void:
	var on := _sink > 0.5 and not player.is_knocked_out()
	if not on:
		if _cover:
			_cover.visible = false
			_arms.visible = false
		return
	if _cover == null:
		var water := get_tree().get_first_node_in_group(&"world_water") as CanvasItem
		if water == null:
			return
		if _shapes.is_empty():
			_shapes = [_shape(false), _shape(true)]
		_cover = Sprite2D.new()
		_cover.name = "WaterCover"
		_cover.centered = false
		_cover.material = water.material
		_cover.set_meta(&"no_reflection", true)
		player.add_child(_cover)
		_arms = Node2D.new()
		_arms.set_meta(&"no_reflection", true)
		_arms.draw.connect(_draw_arms)
		player.add_child(_arms)
	var deep := _sink > SINK_WADE + 1.0
	_cover.visible = true
	_cover.texture = _shapes[1 if deep else 0]
	# what is under the waterline (his place on the ground): set_lift moves it with him, so it is put back every frame
	_cover.position = Vector2(-COVER.x / 2.0, -3.0 if deep else -2.0)
	_arms.visible = true
	_arms.position = Vector2.ZERO
	_arms.queue_redraw()
	if _arms.get_index() != player.get_child_count() - 1 or _cover.get_index() != player.get_child_count() - 2:
		player.move_child(_cover, -1)
		player.move_child(_arms, -1)


const FOAM := Color(0.70, 0.79, 0.78, 0.75)
const SLEEVE := Color("66718f")
const HAND := Color("e3c39e")

func _draw_arms() -> void:
	var deep := _sink > SINK_WADE + 1.0
	var wide := 7 if deep else 5
	for x in range(-wide, wide + 1): # the water parts round him
		var y := roundf(sqrt(maxf(1.0 - pow(float(x) / (wide + 0.6), 2.0), 0.0)) * (3.0 if deep else 2.0)) - (1.0 if deep else 0.0)
		if posmod(x + int(_stroke * 3.0), 5) != 0:
			_arms.draw_rect(Rect2(x, y, 1, 1), FOAM)
	if not deep:
		return
	var way := Player.facing_vector(player.facing)
	var side := way.orthogonal()
	var going := player.velocity.length() > 12.0 or (player.remote and player.sprite.animation.begins_with("walk"))
	_stroke += get_process_delta_time() * (1.5 if going else 0.7)
	for s: float in [-1.0, 1.0]:
		var beat := fposmod(_stroke + (0.5 if s > 0.0 else 0.0), 1.0)
		if beat > 0.55 and going:
			continue # this arm pulls under water
		var reach := lerpf(-3.0, 9.0, beat / 0.55) if going else 1.0 + sin(_stroke * TAU) * 1.0
		var shoulder := side * s * 4.0 + Vector2(0, -2)
		var hand := side * s * (6.0 if going else 8.0) + way * reach + Vector2(0, (-3.0 * sin(beat / 0.55 * PI) if going else 0.0) - 0.0)
		for i in 7:
			var at := shoulder.lerp(Vector2(hand.x, hand.y * 0.75), i / 6.0).round()
			_arms.draw_rect(Rect2(at, Vector2(2, 2) if i < 5 else Vector2(2, 1)), SLEEVE if i < 5 else HAND)


## A patch of water, round above (the ring he makes in it) and fading out below. The water's own shader colours it.
static func _shape(deep: bool) -> ImageTexture:
	var img := Image.create(COVER.x, COVER.y, false, Image.FORMAT_RGBA8)
	var half := 11.0 if deep else 9.0
	var tall := 22.0 if deep else 9.0
	for y in COVER.y:
		for x in COVER.x:
			var dx := (x + 0.5 - COVER.x / 2.0) / half
			if absf(dx) >= 1.0 or y >= tall:
				continue
			var top := (1.0 - sqrt(1.0 - dx * dx)) * -2.6 + 2.6 # lower in the middle: it runs round his front
			if y < top:
				continue
			var a := 1.0 if deep else 0.62
			img.set_pixel(x, y, Color(0.12, 0.21, 0.22, a))
	return ImageTexture.create_from_image(img)
