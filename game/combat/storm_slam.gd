class_name StormSlam
extends Node2D
## The Storm Slam (docs/combat.md): the Shield Slam with the Storm Sword in hand. The raised shield draws threads of lightning
## out of the ground while the world grows darker (`charge`); as it comes down one great bolt hits it, the earth breaks, and an
## electric field stays (`strike`): fine glowing cracks inside a thin ring. Everything in it is slowed, and lightning
## strikes into it as often as the attack's `field` says. Broken ground and threads of smoke are left.
## Manny's word for its looks: realistic, natural, with depth, strong but never overwhelming. So: one great moment, then calm;
## no flicker, hardly a flash; stones (Rubble), smoke (SmokePuffs) and ground (storm_ground.gdshader) are lit as solids.
## One on every PC in co-op; only the one whose knight it is deals the damage, only the host slows (guests: looks).
## Pictures: assets/art/fx/storm_slam (tools/make_storm_slam_art.py), FINE px of them for one of the world.

const BOLTS := preload("res://assets/art/fx/storm_slam/bolts.png")
const BURSTS := preload("res://assets/art/fx/storm_slam/bursts.png")
const GROUND := preload("res://assets/art/fx/storm_slam/ground.png")
const RELIEF := preload("res://assets/art/fx/storm_slam/relief.png")
const FIELD_LOOK := preload("res://game/combat/storm_ground.gdshader")
const LIGHT_LOOK := preload("res://game/combat/light_fx.gdshader")
const FINE := 3.0
const BOLT := Vector2(240, 780)
const TIP := Vector2(120, 771)
const BURST := Vector2(240, 192)
const BURST_MID := Vector2(120, 112)
const FIELD_PIC := Vector2(552, 348)
const DRAWN := 80.0 ## how wide (from the middle) the ring is in the picture
const SQUASH := 0.6
const PALE := Color("eaf4ff")
const SKY := Color("78b8ff")
const AZURE := Color("2a60ff")
const FADE := 0.9 ## s in which the field dies
const BURNT := 2.4 ## s its broken ground is seen after that
const BOLT_TIME := 0.34
const BURST_TIME := 0.5
const SLOW_EVERY := 0.15
const DARK := 0.74 ## how dark the world gets by day

var knight: Player
var attack: AttackData
var struck_at: float = -1.0 ## s since the bolt; < 0: it still charges
var strikes: int = 0 ## how often the field has struck
var hits: int = 0
var _deals: bool = false
var _weapon: ItemData
var _t: float = 0.0
var _gone: float = -1.0 # it was broken off while charging
var _bolts: Array[Dictionary] = [] # {"at", "pic", "t", "flip", "power"}
var _bursts: Array[Dictionary] = [] # {"at", "t", "size"}
var _threads: Array[Dictionary] = [] # {"way", "power", "t", "life"}
var _next_thread: float = 0.0
var _spikes: Array[Dictionary] = [] # the ring's little flames: {"at", "tall", "t", "life"}
var _slow_left: float = 0.0
var _under := Node2D.new() # on the ground, under everybody
var _stuff := ShaderMaterial.new()
var _dark := Sprite2D.new()
var _light := PointLight2D.new()
var _halo := Sprite2D.new() # round the raised shield
var _flash := ColorRect.new()
var _flash_layer := CanvasLayer.new()
var _dim: float = 1.0 # how dark the world gets: at night it is dark enough
var _shines: float = 1.0 # and its light tells more
var _bright: float = 0.0 # a bolt's light, dying
var _shield_at := Vector2.ZERO
var _rubble: Rubble
var _dust: SmokePuffs
var _motes: CPUParticles2D
var _rng := RandomNumberGenerator.new() # (its own: looks must not touch the game's dice)


## The shield goes up.
static func charge(p: Player, a: AttackData) -> StormSlam:
	var s := StormSlam.new()
	s.knight = p
	s.attack = a
	s.position = p.position
	p.get_parent().add_child(s)
	s._sound(&"storm_charge", -8.0)
	return s


## The shield comes down at `at`.
static func strike(p: Player, a: AttackData, at: Vector2) -> StormSlam:
	var s: StormSlam
	for n in p.get_tree().get_nodes_in_group(&"storm_slam"):
		if (n as StormSlam).knight == p and (n as StormSlam).struck_at < 0.0:
			s = n
	if s == null:
		s = charge(p, a)
	s._land(at.round())
	return s


static func _round_light(size: int) -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, Color.WHITE)
	g.add_point(0.3, Color(1, 1, 1, 0.42))
	g.set_color(g.get_point_count() - 1, Color(1, 1, 1, 0))
	var t := GradientTexture2D.new()
	t.width = size
	t.height = size
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.gradient = g
	return t


func _ready() -> void:
	name = "StormSlam"
	add_to_group(&"storm_slam")
	add_to_group(&"night_light")
	z_index = 3
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR # (finer than the world's pixels: smooth, not blocky)
	_rng.randomize()
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var shine := ShaderMaterial.new()
	shine.shader = LIGHT_LOOK
	material = shine
	var low := get_tree().get_first_node_in_group(&"farm_land") as Node
	var under := low.get_parent() if low and low.get_parent() else get_parent()
	_stuff.shader = FIELD_LOOK
	_stuff.set_shader_parameter(&"relief", RELIEF)
	_under.name = "StormGround"
	_under.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_under.material = _stuff
	_under.draw.connect(_draw_ground)
	under.add_child(_under)
	if low and low.get_parent():
		under.move_child(_under, low.get_index() + 1)
	# the world darkens, least round him
	var clock := get_node_or_null(^"/root/GameClock")
	var night := float(clock.call(&"darkness")) if clock else 0.0
	_dim = 1.0 - 0.8 * night
	_shines = 1.0 + 0.5 * night
	var g := Gradient.new()
	g.set_color(0, Color(0.01, 0.015, 0.05, 0.42))
	g.add_point(0.2, Color(0.01, 0.015, 0.05, 0.62))
	g.set_color(g.get_point_count() - 1, Color(0.01, 0.015, 0.05, 1.0))
	var ring := _round_light(128)
	ring.gradient = g
	_dark.texture = ring
	_dark.scale = Vector2.ONE * 760.0 * maxf(CameraZoom.wide(), 1.0) / 128.0
	_dark.z_as_relative = false
	_dark.z_index = 1
	_dark.modulate.a = 0.0
	add_child(_dark)
	_light.texture = _round_light(64)
	_light.color = Color("86b4ff")
	_light.texture_scale = 5.5
	_light.energy = 0.0
	_light.range_item_cull_mask = 1 | Roof.LAYER
	add_child(_light)
	_halo.texture = _round_light(64)
	_halo.material = shine
	_halo.modulate = Color(AZURE, 0.0)
	add_child(_halo)
	_flash_layer.layer = 9 # (as the weather's own lightning)
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.color = Color(0.5, 0.68, 1.0, 0.0)
	_flash.material = shine
	_flash_layer.add_child(_flash)
	add_child(_flash_layer)
	_embers(true)


func _exit_tree() -> void:
	_under.queue_free()


func night_light() -> Vector2:
	return Vector2(170.0, clampf(_light.energy, 0.0, 1.0))


## Out to where the field reaches (px; it is SQUASH as deep).
func reach() -> float:
	return attack.field.reach if attack.field else attack.reach


func count() -> int:
	return maxi(roundi(attack.field.zone_duration / attack.field.zone_tick), 1) if attack.field else 0


## s after the bolt at which strike `i` (0, 1, 2) comes.
func when(i: int) -> float:
	return attack.field.zone_tick * (i + 1)


## Does the field still hold (slow and strike)?
func is_alive() -> bool:
	return struck_at >= 0.0 and struck_at < when(count() - 1) + 0.25


func is_inside(at: Vector2, more: float = 5.0) -> bool:
	var o := (at - position) / Vector2(reach() + more, reach() * SQUASH + more)
	return o.length_squared() <= 1.0


func foes() -> Array[Monster]:
	var out: Array[Monster] = []
	for n in get_tree().get_nodes_in_group(&"monster"):
		var m := n as Monster
		if m and m.state != Monster.State.DEAD and is_inside(m.global_position):
			out.append(m)
	return out


func _land(at: Vector2) -> void:
	position = at
	_under.global_position = global_position
	_under.reset_physics_interpolation()
	struck_at = 0.0
	_deals = not knight.remote and not knight.on_boards
	_weapon = knight.equipment.get_item(ItemData.Slot.PRIMARY)
	_threads.clear()
	_halo.modulate.a = 0.0
	_bolt(Vector2.ZERO, 4 + _rng.randi_range(0, 1), 1.0)
	_burst(Vector2.ZERO, 1.35)
	_shine(1.0, 0.16)
	_shake(4.5)
	_sound(&"storm_strike", -2.0)
	_sound(&"storm_field", -11.0)
	_rubble = Rubble.burst(get_parent(), global_position, 36, 1.05)
	_dust = SmokePuffs.ring(get_parent(), global_position, 14, 52.0, Color("93806a"), 0.5)
	_embers(false)


func _process(delta: float) -> void:
	_t += delta
	_bright = maxf(_bright - delta * (2.4 + 3.0 * _bright), 0.0)
	_flash.color.a = move_toward(_flash.color.a, 0.0, delta * 0.8)
	if struck_at < 0.0:
		_charging(delta)
	else:
		struck_at += delta
		_field(delta)
	_age(_bolts, delta, BOLT_TIME)
	_age(_bursts, delta, BURST_TIME)
	_age(_threads, delta, -1.0)
	_age(_spikes, delta, -1.0)
	queue_redraw()


func _age(list: Array[Dictionary], delta: float, life: float) -> void:
	for i in range(list.size() - 1, -1, -1):
		list[i]["t"] += delta
		if float(list[i]["t"]) > (life if life > 0.0 else float(list[i]["life"])):
			list.remove_at(i)


func _charging(delta: float) -> void:
	if _gone < 0.0 and (not is_instance_valid(knight) or knight.current_attack() != attack or _t > 1.6): # he was stopped
		_gone = 0.0
		_threads.clear()
	if _gone >= 0.0:
		_gone += delta
		_dark.modulate.a = move_toward(_dark.modulate.a, 0.0, delta * 2.5)
		_halo.modulate.a = move_toward(_halo.modulate.a, 0.0, delta * 4.0)
		_light.energy = move_toward(_light.energy, 0.0, delta * 4.0)
		if _gone > 0.5:
			queue_free()
		return
	position = knight.drawn_position().round()
	_under.global_position = global_position
	_dark.modulate.a = move_toward(_dark.modulate.a, DARK * _dim, delta * 2.6)
	var k := smoothstep(0.0, 0.35, _t)
	_light.energy = 0.55 * k * _shines
	_light.texture_scale = 2.6
	var hand := knight.rig.get_node_or_null(^"HandL") as Node2D if knight.rig else null
	_shield_at = (hand.global_position - global_position + Vector2(0, -3)) if hand else Vector2(0, -26)
	_halo.position = _shield_at
	_halo.scale = Vector2.ONE * lerpf(0.4, 0.95, k)
	_halo.modulate.a = 0.75 * k
	_next_thread -= delta
	if _next_thread <= 0.0: # down from the shield and out along the ground
		_next_thread = 0.055
		var a := _rng.randf() * TAU
		var way := Vector2(cos(a), sin(a) * SQUASH)
		var foot := way * _rng.randf_range(7.0, 15.0)
		var out := way.rotated(_rng.randf_range(-0.4, 0.4)) * _rng.randf_range(24.0, 48.0)
		_thread(_shield_at, foot, 0.75, 0.13)
		_thread(foot, out, 0.6, 0.17)
		_thread(foot.lerp(out, 0.45), out + Vector2(_rng.randf_range(-14, 14), _rng.randf_range(-9, 9)), 0.36, 0.15)


func _field(delta: float) -> void:
	var end := when(count() - 1)
	var alive := is_alive()
	var left := 1.0 if alive else clampf(1.0 - (struck_at - end - 0.25) / FADE, 0.0, 1.0)
	left = left * left * (3.0 - 2.0 * left)
	_dark.modulate.a = move_toward(_dark.modulate.a, DARK * _dim * left, delta * 1.6)
	# it swells a little before each strike and sinks after
	var next := when(strikes) - struck_at if strikes < count() else 9.0
	var swell := smoothstep(0.32, 0.0, next) * 0.3
	_stuff.set_shader_parameter(&"time", struck_at)
	_stuff.set_shader_parameter(&"grown", 0.1 + 1.0 * (1.0 - pow(1.0 - clampf(struck_at / 0.42, 0.0, 1.0), 2.6)))
	_stuff.set_shader_parameter(&"glow", (1.6 + swell + 0.5 * _bright) * left)
	_stuff.set_shader_parameter(&"flash", _bright * 1.5)
	_stuff.set_shader_parameter(&"ring", smoothstep(0.16, 0.5, struck_at) * (1.25 + swell) * left)
	_stuff.set_shader_parameter(&"broken", clampf(1.0 - (struck_at - end - FADE) / BURNT, 0.0, 1.0))
	_light.texture_scale = 5.5
	_light.energy = (0.42 * left * (1.0 + swell) + _bright * 1.5) * _shines
	if is_instance_valid(_rubble):
		_rubble.lamp = _bright * 1.3 + 0.35 * left
	if is_instance_valid(_dust):
		_dust.lamp = _bright * 0.7 + 0.12 * left
	if strikes < count() and struck_at >= when(strikes):
		_pulse()
	if alive:
		if struck_at > 0.4 and _spikes.size() < 13 and _rng.randf() < delta * 26.0: # little flames on the ring
			var a := _rng.randf() * TAU
			_spikes.append({"at": Vector2(cos(a), sin(a) * SQUASH) * reach(), "tall": _rng.randf_range(4.0, 13.0), "t": 0.0, "life": _rng.randf_range(0.35, 0.8)})
		_next_thread -= delta
		if _next_thread <= 0.0: # now and then a thread crawls over somebody in it
			_next_thread = _rng.randf_range(0.07, 0.16)
			var found := foes()
			if not found.is_empty():
				var box := found[_rng.randi_range(0, found.size() - 1)].hurt_box()
				box.position -= global_position
				_thread(box.position + box.size * Vector2(_rng.randf(), _rng.randf_range(0.7, 1.0)), box.position + box.size * Vector2(_rng.randf(), _rng.randf_range(0.1, 0.6)), 0.5, 0.14)
		if not Coop.guest():
			_slow_left -= delta
			if _slow_left <= 0.0:
				_slow_left = SLOW_EVERY
				for m in foes():
					m.statuses.apply(attack.field_status, 1.0, knight if is_instance_valid(knight) else null)
	if struck_at > end + FADE + BURNT:
		queue_free()


## One of its strikes: a bolt on everybody in it (into the ground if there is nobody), the last a little greater.
func _pulse() -> void:
	strikes += 1
	var last := strikes == count()
	var found := foes()
	var spots: Array[Vector2] = []
	for i in found.size():
		var m := found[i]
		var at := m.global_position - global_position
		spots.append(at)
		if i < 5: # (a crowd isn't hidden behind lightning)
			_bolt(at, _rng.randi_range(2, 3), 1.0 if last else 0.85, 0.035 * i)
		_burst(at, 1.0 if last else 0.8, 0.035 * mini(i, 5))
		if _deals and is_instance_valid(knight):
			AttackResolver.hit(m, attack.field, _weapon, knight, global_position, knight.equipment.total(&"offense"), knight.equipment.total(&"precision"))
			hits += 1
	for i in maxi(2 - found.size(), 1 if last else 0):
		var a := _rng.randf() * TAU
		var at := Vector2(cos(a), sin(a) * SQUASH) * reach() * _rng.randf_range(0.4, 0.85)
		spots.append(at)
		_bolt(at, _rng.randi_range(0, 1), 0.8, _rng.randf_range(0.03, 0.1))
		_burst(at, 0.65, 0.05)
	if last:
		for i in range(spots.size(), 4):
			spots.append(Vector2(_rng.randf_range(-44, 44), _rng.randf_range(-24, 24)))
		spots.append(Vector2.ZERO)
		SmokePuffs.wisps(get_parent(), global_position, spots.slice(-4))
	_shine(0.55 if last else 0.38, 0.05 if last else 0.0)
	_shake(2.4 if last else 1.2)
	_sound(&"storm_bolt", -2.0 if last else -5.0)


# ---------------------------------------------------------------- its parts

func _bolt(at: Vector2, pic: int, power: float, late: float = 0.0) -> void:
	_bolts.append({"at": at, "pic": pic, "t": -late, "flip": _rng.randf() < 0.5, "power": power})


func _burst(at: Vector2, size: float, late: float = 0.0) -> void:
	_bursts.append({"at": at, "t": -late, "size": size})


func _thread(a: Vector2, b: Vector2, power: float, life: float) -> void:
	_threads.append({"way": broken(a, b), "power": power, "t": 0.0, "life": life})


## Is the player of this PC near enough to feel it?
func _near() -> Player:
	var own := get_tree().get_first_node_in_group(&"player") as Player
	return own if own and own.global_position.distance_to(global_position) < 260.0 else null


## A bolt's light on the world round it, and (hardly) on the whole screen.
func _shine(a: float, screen: float) -> void:
	_bright = maxf(_bright, a)
	if _near():
		_flash.color.a = maxf(_flash.color.a, screen)


func _shake(strength: float) -> void:
	var own := _near()
	if own:
		own.shake_camera(strength if own == knight else strength * 0.6)


func _sound(id: StringName, db: float) -> void:
	var p := AudioStreamPlayer2D.new()
	p.stream = load("res://assets/audio/sfx/%s.tres" % id)
	p.bus = &"SFX"
	p.volume_db = db
	p.max_distance = 520.0
	p.finished.connect(p.queue_free)
	add_child(p)
	p.play()


## A way from `a` to `b`, broken again and again, as lightning goes.
func broken(a: Vector2, b: Vector2) -> PackedVector2Array:
	var way := PackedVector2Array([a, b])
	while way[0].distance_to(way[1]) > 2.6:
		var finer := PackedVector2Array([way[0]])
		for i in range(1, way.size()):
			var step := way[i] - way[i - 1]
			finer.append(way[i - 1] + step * 0.5 + step.orthogonal() * _rng.randfn(0.0, 0.13))
			finer.append(way[i])
		way = finer
	return way


## Sparks: a few drawn in toward the shield, later a few that drift up from the field.
func _embers(inward: bool) -> void:
	if is_instance_valid(_motes):
		_motes.emitting = false
	var p := CPUParticles2D.new()
	p.material = material
	p.amount = 14 if inward else 20
	p.lifetime = 0.5 if inward else 1.3
	p.scale_amount_min = 0.35
	p.scale_amount_max = 0.8
	if inward:
		p.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
		p.emission_sphere_radius = 44.0
		p.position = Vector2(0, -18)
		p.gravity = Vector2.ZERO
		p.radial_accel_min = -300.0
		p.radial_accel_max = -200.0
	else:
		p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		p.emission_rect_extents = Vector2(reach() * 0.7, reach() * SQUASH * 0.65)
		p.direction = Vector2(0, -1)
		p.spread = 25.0
		p.initial_velocity_min = 5.0
		p.initial_velocity_max = 20.0
		p.gravity = Vector2(2, -5)
	var g := Gradient.new()
	g.set_color(0, Color(SKY, 0.0))
	g.add_point(0.15, PALE)
	g.add_point(0.5, Color(SKY, 0.8))
	g.set_color(g.get_point_count() - 1, Color(AZURE, 0.0))
	p.color_ramp = g
	add_child(p)
	p.emitting = true
	_motes = p
	if not inward:
		get_tree().create_timer(when(count() - 1) + 0.9).timeout.connect(p.set_emitting.bind(false))


# ---------------------------------------------------------------- drawing

func _draw() -> void:
	for w in _threads:
		var k: float = w["t"] / w["life"]
		_glowing(w["way"], float(w["power"]) * (1.0 - k * k))
	for s in _spikes:
		var k: float = s["t"] / s["life"]
		var a := sin(k * PI)
		var tall: float = s["tall"] * (0.5 + 0.5 * a)
		var at: Vector2 = s["at"]
		draw_polygon(PackedVector2Array([at + Vector2(-2.2, 0.6), at + Vector2(0, -tall * 0.8), at + Vector2(2.2, 0.6)]), PackedColorArray([Color(AZURE, 0.0), Color(AZURE, 0.35 * a), Color(AZURE, 0.0)]))
		draw_polygon(PackedVector2Array([at + Vector2(-0.5, 0), at + Vector2(0, -tall), at + Vector2(0.5, 0)]), PackedColorArray([Color(PALE, 0.85 * a), Color(SKY, 0.0), Color(PALE, 0.85 * a)]))
	for b in _bursts:
		var t: float = b["t"]
		if t < 0.0:
			continue
		var f := t / BURST_TIME * 5.0
		var size: float = b["size"] / FINE
		for i in 2: # one picture melts into the next
			var pic := mini(int(f) + i, 5)
			draw_texture_rect_region(BURSTS, Rect2((b["at"] as Vector2) - BURST_MID * size, BURST * size), Rect2(Vector2(BURST.x * pic, 0), BURST), Color(1, 1, 1, 1.0 - fposmod(f, 1.0) if i == 0 else fposmod(f, 1.0)))
	for b in _bolts:
		var t: float = b["t"]
		if t < 0.0:
			continue
		# there at once, sinking, a weaker second stroke down the same way, gone
		var a := exp(-t * 15.0) + 0.5 * exp(-pow((t - 0.12) / 0.028, 2.0)) + 0.16 * clampf(1.0 - t / BOLT_TIME, 0.0, 1.0)
		a = minf(a, 1.0) * float(b["power"]) * smoothstep(BOLT_TIME, BOLT_TIME - 0.08, t)
		draw_set_transform(b["at"], 0.0, Vector2(-1.0 if b["flip"] else 1.0, 1.0) / FINE)
		draw_texture_rect_region(BOLTS, Rect2(-TIP, BOLT), Rect2(Vector2(BOLT.x * int(b["pic"]), 0), BOLT), Color(1, 1, 1, a))
		draw_set_transform(Vector2.ZERO)


## A thread of lightning: a fine bright line in a soft light.
func _glowing(way: PackedVector2Array, a: float) -> void:
	if way.size() < 2 or a <= 0.02:
		return
	draw_polyline(way, Color(AZURE, 0.10 * a), 5.0, true)
	draw_polyline(way, Color(AZURE, 0.28 * a), 2.2, true)
	draw_polyline(way, Color(SKY, 0.55 * a), 1.0, true)
	draw_polyline(way, Color(PALE, a), 0.45, true)


func _draw_ground() -> void:
	var size := FIELD_PIC * (reach() / DRAWN) / FINE
	_under.draw_texture_rect(GROUND, Rect2(-size / 2.0, size), false)
	_under.visible = true
