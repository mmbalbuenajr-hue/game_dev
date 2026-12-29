class_name StormSlam
extends Node2D
## The Storm Slam (docs/combat.md): the Shield Slam with the Storm Sword in hand. The raised shield draws lightning out of
## the ground while the world round him darkens (`charge`); as it comes down a great bolt hits it and the quake leaves an
## electric field (`strike`): glowing cracks inside a crackling ring. Everything in it is slowed, and the sky strikes into it
## as often as the attack's `field` says. Burnt ground and smoke are left behind.
## One on every PC in co-op; only the one whose knight it is deals the damage, only the host slows (guests: looks).
## Pictures: assets/art/fx/storm_slam (tools/make_storm_slam_art.py).

const BOLTS := preload("res://assets/art/fx/storm_slam/bolts.png")
const BURSTS := preload("res://assets/art/fx/storm_slam/bursts.png")
const GROUND := preload("res://assets/art/fx/storm_slam/ground.png")
const DUST := preload("res://assets/art/environment/forest/fx_dust.png")
const BOLT := Vector2(54, 140)
const TIP := Vector2(27, 139)
const BURST := Vector2(56, 44)
const CRACKS := Vector2(146, 96)
const DRAWN := 69.0 ## how wide (from the middle) the ring is in the picture
const SQUASH := 0.6
const CORE := Color("ffffff")
const PALE := Color("bfe6ff")
const SKY := Color("5fb4ff")
const AZURE := Color("2166e8")
const WARN := 0.16 ## s before a strike in which the ring flares up
const FADE := 0.55 ## s in which the field dies
const BURNT := 2.6 ## s its burnt ground is seen after that
const BOLT_TIME := 0.24
const BURST_TIME := 0.42
const SLOW_EVERY := 0.15

var knight: Player
var attack: AttackData
var struck_at: float = -1.0 ## s since the bolt; < 0: it still charges
var strikes: int = 0 ## how often the field has struck
var hits: int = 0
var _deals: bool = false
var _weapon: ItemData
var _t: float = 0.0
var _gone: float = -1.0 # it was broken off while charging
var _bolts: Array[Dictionary] = [] # {"at", "pic", "t", "flip", "sky"}
var _bursts: Array[Dictionary] = [] # {"at", "t", "size"}
var _arcs: Array[PackedVector2Array] = []
var _shines: float = 1.0 # and its light tells more
var _roll: float = 0.0
var _beat: int = 0
var _slow_left: float = 0.0
var _under := Node2D.new() # on the ground, under everybody
var _dark := Sprite2D.new()
var _light := PointLight2D.new()
var _flash := ColorRect.new()
var _flash_layer := CanvasLayer.new()
var _dim: float = 1.0 # how dark the world gets: at night it is dark enough
var _bright: float = 0.0 # the white over the screen
var _hum: AudioStreamPlayer2D
var _shield_at := Vector2.ZERO
var _rng := RandomNumberGenerator.new() # (its own: looks must not touch the game's dice)


## The shield goes up.
static func charge(p: Player, a: AttackData) -> StormSlam:
	var s := StormSlam.new()
	s.knight = p
	s.attack = a
	s.position = p.position
	p.get_parent().add_child(s)
	s._sound(&"storm_charge", -4.0)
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


func _ready() -> void:
	name = "StormSlam"
	add_to_group(&"storm_slam")
	add_to_group(&"night_light")
	z_index = 3
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_rng.randomize()
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var glow := CanvasItemMaterial.new()
	glow.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED # (night doesn't dim lightning)
	material = glow
	var low := get_tree().get_first_node_in_group(&"farm_land") as Node
	var under := low.get_parent() if low and low.get_parent() else get_parent()
	_under.name = "StormGround"
	_under.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_under.material = glow
	_under.draw.connect(_draw_ground)
	under.add_child(_under)
	if low and low.get_parent():
		under.move_child(_under, low.get_index() + 1)
	# the world darkens, least round him
	var clock := get_node_or_null(^"/root/GameClock")
	var night := float(clock.call(&"darkness")) if clock else 0.0
	_dim = 1.0 - 0.75 * night
	_shines = 1.0 + 1.3 * night
	var g := Gradient.new()
	g.set_color(0, Color(0.01, 0.02, 0.07, 0.0))
	g.add_point(0.16, Color(0.01, 0.02, 0.07, 0.24))
	g.add_point(0.5, Color(0.01, 0.02, 0.07, 0.72))
	g.set_color(g.get_point_count() - 1, Color(0.01, 0.02, 0.07, 0.8))
	var ring := GradientTexture2D.new()
	ring.width = 128
	ring.height = 128
	ring.fill = GradientTexture2D.FILL_RADIAL
	ring.fill_from = Vector2(0.5, 0.5)
	ring.fill_to = Vector2(1.0, 0.5)
	ring.gradient = g
	_dark.texture = ring
	_dark.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_dark.scale = Vector2.ONE * 720.0 * maxf(CameraZoom.wide(), 1.0) / 128.0
	_dark.z_as_relative = false
	_dark.z_index = 2
	_dark.modulate.a = 0.0
	add_child(_dark)
	var w := Gradient.new()
	w.set_color(0, Color.WHITE)
	w.set_color(1, Color(1, 1, 1, 0))
	var round_ := GradientTexture2D.new()
	round_.width = 64
	round_.height = 64
	round_.fill = GradientTexture2D.FILL_RADIAL
	round_.fill_from = Vector2(0.5, 0.5)
	round_.fill_to = Vector2(1.0, 0.5)
	round_.gradient = w
	_light.texture = round_
	_light.color = Color("7ab8ff")
	_light.texture_scale = 5.0
	_light.energy = 0.0
	_light.range_item_cull_mask = 1 | Roof.LAYER
	add_child(_light)
	_flash_layer.layer = 9 # (as the weather's own lightning)
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.color = Color(0.62, 0.78, 1.0, 0.0)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD # light, not a white veil
	_flash.material = add
	_flash_layer.add_child(_flash)
	add_child(_flash_layer)
	_motes(true)


func _exit_tree() -> void:
	_under.queue_free()


func night_light() -> Vector2:
	return Vector2(190.0, clampf(_light.energy, 0.0, 1.0))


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
	_arcs.clear()
	_bolt(Vector2.ZERO, 4 + _rng.randi_range(0, 1), true)
	_bolt(Vector2(_rng.randf_range(-34, -20), _rng.randf_range(-8, 6)), 2, true, 0.05)
	_bolt(Vector2(_rng.randf_range(20, 34), _rng.randf_range(-8, 6)), 3, true, 0.09)
	_burst(Vector2.ZERO, 2)
	_shine(0.5)
	_shake(7.0)
	_sound(&"storm_strike", 2.0)
	_hum = _sound(&"storm_field", -5.0)
	_motes(false)


func _process(delta: float) -> void:
	_t += delta
	_bright = maxf(_bright - delta * 3.2, 0.0)
	_flash.color.a = _bright
	_roll -= delta
	var turn := _roll <= 0.0
	if turn:
		_roll = 0.05
		_beat += 1
	if struck_at < 0.0:
		_charging(delta, turn)
	else:
		struck_at += delta
		_field(delta, turn)
	for list: Array[Dictionary] in [_bolts, _bursts]:
		for i in range(list.size() - 1, -1, -1):
			list[i]["t"] += delta
			if list[i]["t"] > (BOLT_TIME if list == _bolts else BURST_TIME):
				list.remove_at(i)
	queue_redraw()
	_under.queue_redraw()


func _charging(delta: float, turn: bool) -> void:
	if _gone < 0.0 and (not is_instance_valid(knight) or knight.current_attack() != attack or _t > 1.6): # he was stopped
		_gone = 0.0
		_arcs.clear()
	if _gone >= 0.0:
		_gone += delta
		_dark.modulate.a = move_toward(_dark.modulate.a, 0.0, delta * 4.0)
		_light.energy = 0.0
		if _gone > 0.4:
			queue_free()
		return
	position = knight.drawn_position().round()
	_under.global_position = global_position
	_dark.modulate.a = move_toward(_dark.modulate.a, _dim, delta * 4.5)
	_light.energy = minf(_t * 3.0, 0.9) * (1.0 + 0.3 * sin(_t * 60.0))
	_light.texture_scale = 2.2
	var hand := knight.rig.get_node_or_null(^"HandL") as Node2D if knight.rig else null
	_shield_at = (hand.global_position - global_position + Vector2(0, -3)) if hand else Vector2(0, -26)
	if turn:
		_arcs.clear()
		for i in 5: # up out of the ground into the shield
			var a := _rng.randf() * TAU
			var from := Vector2(cos(a), sin(a) * SQUASH) * _rng.randf_range(16.0, 46.0)
			_arcs.append(jagged(from, _shield_at, 5.0))
			_arcs.append(jagged(from, from + Vector2(cos(a), sin(a) * SQUASH) * _rng.randf_range(6.0, 14.0), 3.0))


func _field(delta: float, turn: bool) -> void:
	var end := when(count() - 1)
	var alive := is_alive()
	_dark.modulate.a = 0.85 * _dim * (1.0 if alive else clampf(1.0 - (struck_at - end - 0.25) / FADE, 0.0, 1.0)) * (1.0 - _bright)
	var glow := 0.75 if alive else clampf(1.0 - (struck_at - end - 0.25) / FADE, 0.0, 1.0) * 0.75
	_light.texture_scale = 5.0
	_light.energy = (glow * (0.85 + 0.3 * _rng.randf()) + _bright * 2.6) * _shines
	if strikes < count():
		if struck_at >= when(strikes):
			_pulse()
	if turn:
		_arcs.clear()
		if alive:
			for m in foes(): # it crawls over whoever stands in it
				var box := m.hurt_box()
				box.position -= global_position
				for i in 2:
					_arcs.append(jagged(box.position + box.size * Vector2(_rng.randf(), _rng.randf_range(0.5, 1.0)), box.position + box.size * Vector2(_rng.randf(), _rng.randf()), 3.0))
			for i in 3: # and leaps from crack to crack
				var a := _rng.randf() * TAU
				var from := Vector2(cos(a), sin(a) * SQUASH) * reach() * _rng.randf_range(0.2, 0.9)
				_arcs.append(jagged(from, from + Vector2(_rng.randf_range(-22, 22), _rng.randf_range(-12, 6)), 7.0))
	if alive and not Coop.guest():
		_slow_left -= delta
		if _slow_left <= 0.0:
			_slow_left = SLOW_EVERY
			for m in foes():
				m.statuses.apply(attack.field_status, 1.0, knight if is_instance_valid(knight) else null)
	if struck_at > end + 0.25 + FADE + BURNT:
		queue_free()


## One of its strikes: a bolt on everybody in it (and into the ground where nobody is), the last the greatest.
func _pulse() -> void:
	strikes += 1
	var last := strikes == count()
	var found := foes()
	for i in found.size():
		var m := found[i]
		_bolt(m.global_position - global_position, _rng.randi_range(4, 5) if last else _rng.randi_range(2, 3), i < 4, 0.02 * i)
		_burst(m.global_position - global_position, 1)
		if _deals and is_instance_valid(knight):
			var h := AttackResolver.hit(m, attack.field, _weapon, knight, global_position, knight.equipment.total(&"offense"), knight.equipment.total(&"precision"))
			ImpactFx.spawn(get_parent(), m.hurt_box().get_center(), Vector2.UP, &"lightning", float(h.by_type.get(&"lightning", 0.0)) / 3.0)
			hits += 1
	for i in maxi((6 if last else 4) - found.size(), 1):
		var a := _rng.randf() * TAU
		var at := Vector2(cos(a), sin(a) * SQUASH) * reach() * _rng.randf_range(0.3, 0.92)
		_bolt(at, _rng.randi_range(0, 3), true, _rng.randf_range(0.0, 0.1))
		_burst(at, 1)
	if last:
		_bolt(Vector2.ZERO, 5, true)
		_burst(Vector2.ZERO, 2)
		_smoke()
	_shine(0.38 if last else 0.2)
	_shake(6.0 if last else 3.0)
	_sound(&"storm_strike" if last else &"storm_bolt", 1.0 if last else 0.0)


# ---------------------------------------------------------------- its parts

func _bolt(at: Vector2, pic: int, sky: bool, late: float = 0.0) -> void:
	_bolts.append({"at": at.round(), "pic": pic, "t": -late, "flip": _rng.randf() < 0.5, "sky": sky})


func _burst(at: Vector2, size: int) -> void:
	_bursts.append({"at": at.round(), "t": 0.0, "size": size})


## Is the player of this PC near enough to feel it?
func _near() -> Player:
	var own := get_tree().get_first_node_in_group(&"player") as Player
	return own if own and own.global_position.distance_to(global_position) < 260.0 else null


func _shine(a: float) -> void:
	if _near():
		_bright = maxf(_bright, a)


func _shake(strength: float) -> void:
	var own := _near()
	if own:
		own.shake_camera(strength if own == knight else strength * 0.6)


func _sound(id: StringName, db: float) -> AudioStreamPlayer2D:
	var p := AudioStreamPlayer2D.new()
	p.stream = load("res://assets/audio/sfx/%s.tres" % id)
	p.bus = &"SFX"
	p.volume_db = db
	p.max_distance = 520.0
	p.finished.connect(p.queue_free)
	add_child(p)
	p.play()
	return p


## A crooked way from `a` to `b`, `wild` px to the side at most.
func jagged(a: Vector2, b: Vector2, wild: float) -> PackedVector2Array:
	var out := PackedVector2Array([a])
	var n := maxi(int(a.distance_to(b) / 5.0), 2)
	var side := (b - a).orthogonal().normalized()
	for i in range(1, n):
		out.append(a.lerp(b, float(i) / n) + side * _rng.randf_range(-wild, wild))
	out.append(b)
	return out


## Sparks: sucked in toward the shield while it charges, rising from the whole field after.
func _motes(inward: bool) -> void:
	var p := CPUParticles2D.new()
	p.material = material
	p.amount = 26 if inward else 46
	p.one_shot = inward
	p.lifetime = 0.4 if inward else 0.7
	p.explosiveness = 0.2 if inward else 0.0
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 46.0
	if inward:
		p.position = Vector2(0, -20)
		p.gravity = Vector2.ZERO
		p.radial_accel_min = -420.0
		p.radial_accel_max = -300.0
	else:
		p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		p.emission_rect_extents = Vector2(reach() * 0.78, reach() * SQUASH * 0.72)
		p.direction = Vector2(0, -1)
		p.spread = 12.0
		p.initial_velocity_min = 22.0
		p.initial_velocity_max = 70.0
		p.gravity = Vector2.ZERO
		get_tree().create_timer(when(count() - 1) + 0.2).timeout.connect(p.set_emitting.bind(false))
	var g := Gradient.new()
	g.set_color(0, CORE)
	g.add_point(0.4, SKY)
	g.set_color(g.get_point_count() - 1, Color(AZURE, 0.0))
	p.color_ramp = g
	add_child(p)
	p.emitting = true


## Smoke from the burnt ground.
func _smoke() -> void:
	var p := CPUParticles2D.new()
	p.texture = DUST
	p.amount = 22
	p.one_shot = true
	p.explosiveness = 0.5
	p.lifetime = 1.9
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(reach() * 0.6, reach() * SQUASH * 0.5)
	p.direction = Vector2(0, -1)
	p.spread = 14.0
	p.initial_velocity_min = 8.0
	p.initial_velocity_max = 20.0
	p.gravity = Vector2(3, -5)
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.0
	var g := Gradient.new()
	g.set_color(0, Color(0.62, 0.68, 0.78, 0.0))
	g.add_point(0.2, Color(0.55, 0.6, 0.68, 0.42))
	g.set_color(g.get_point_count() - 1, Color(0.4, 0.42, 0.46, 0.0))
	p.color_ramp = g
	add_child(p)
	p.emitting = true


# ---------------------------------------------------------------- drawing

func _draw() -> void:
	for way in _arcs:
		for i in range(1, way.size()):
			_line(way[i - 1], way[i], 1)
		for i in range(1, way.size()):
			_line(way[i - 1], way[i], 0)
	if struck_at < 0.0 and _gone < 0.0 and _t > 0.12: # the shield glows white
		var r := 2.0 + 3.0 * minf(_t / 0.4, 1.0) + float(_beat % 2)
		for y in range(-int(r), int(r) + 1):
			var half := sqrt(maxf(r * r - y * y, 0.0))
			draw_rect(Rect2((_shield_at + Vector2(-half, y)).round(), Vector2(roundf(half * 2.0), 1)), Color(PALE, 0.55))
		draw_rect(Rect2((_shield_at - Vector2(r * 2.0, 0)).round(), Vector2(roundf(r * 4.0), 1)), CORE)
		draw_rect(Rect2((_shield_at - Vector2(0, r * 2.0)).round(), Vector2(1, roundf(r * 4.0))), CORE)
	for b in _bursts:
		var k: float = b["t"] / BURST_TIME
		var f := mini(int(k * 6.0), 5)
		var big: float = b["size"]
		draw_texture_rect_region(BURSTS, Rect2(b["at"] - Vector2(28, 24) * big, BURST * big), Rect2(Vector2(BURST.x * f, 0), BURST))
	for b in _bolts:
		var t: float = b["t"]
		if t < 0.0 or (t > 0.09 and t < 0.12): # it flickers: gone for a blink, then back, thinner
			continue
		var pic: int = b["pic"] if t < 0.12 else maxi(int(b["pic"]) - 2, 0)
		var a := 1.0 if t < 0.12 else 1.0 - (t - 0.12) / (BOLT_TIME - 0.12)
		var from := Rect2(Vector2(BOLT.x * pic, 0), BOLT)
		var wide := -1.0 if b["flip"] != (t >= 0.12) else 1.0
		draw_set_transform(b["at"], 0.0, Vector2(wide, 1.0))
		draw_texture_rect_region(BOLTS, Rect2(-TIP, BOLT), from, Color(1, 1, 1, a))
		if b["sky"]: # and on up, out of the picture: the same once more, upside down (its upper end fits)
			draw_set_transform(b["at"] - Vector2(0, BOLT.y * 2.0 - 1.0), 0.0, Vector2(wide, -1.0))
			draw_texture_rect_region(BOLTS, Rect2(-TIP, BOLT), from, Color(1, 1, 1, a))
	draw_set_transform(Vector2.ZERO)


func _line(a: Vector2, b: Vector2, wide: int) -> void:
	var n := int(maxf(absf(b.x - a.x), absf(b.y - a.y))) + 1
	for i in n + 1:
		var p := a.lerp(b, float(i) / n).round()
		if wide > 0:
			draw_rect(Rect2(p + Vector2(-1, 0), Vector2(3, 1)), Color(AZURE, 0.6))
		else:
			draw_rect(Rect2(p, Vector2.ONE), PALE if (i + _beat) % 3 == 0 else CORE)


## The ground: burnt cracks, the lightning in them, the ring.
func _draw_ground() -> void:
	if struck_at < 0.0:
		return
	var end := when(count() - 1) + 0.25
	var size := reach() / DRAWN
	var grow := clampf(struck_at / 0.2, 0.0, 1.0)
	grow = 0.2 + 0.8 * (1.0 - pow(1.0 - grow, 3.0))
	var burnt := clampf(1.0 - (struck_at - end - FADE) / BURNT, 0.0, 1.0)
	_ground_pic(4, size * grow, Color(1, 1, 1, burnt * 0.85))
	var a := 1.0 if struck_at < end else 1.0 - (struck_at - end) / FADE
	if a <= 0.0:
		return
	var next := when(strikes) - struck_at if strikes < count() else 9.0
	var since := struck_at - (when(strikes - 1) if strikes > 0 else 0.0)
	var hot := next < WARN or since < 0.16 # it flares before and as it strikes
	var web := 1 if hot or _beat % 7 == 0 else 0
	var low := 0.5 + 0.22 * sin(struck_at * 17.0) * sin(struck_at * 41.0) if not hot else 1.0
	if a < 1.0 and _beat % 3 == 0: # it dies flickering
		low *= 0.3
	_ground_pic(web, size * grow, Color(Color("4f9cff").lerp(Color.WHITE, clampf(low * 1.6 - 0.6, 0.0, 1.0)), a * minf(low + 0.2, 1.0)))
	_ground_pic(2 + (_beat / 2) % 2, size * grow, Color(1, 1, 1, a * (1.0 if hot else 0.85)))


func _ground_pic(i: int, size: float, c: Color) -> void:
	_under.draw_texture_rect_region(GROUND, Rect2((-CRACKS * size / 2.0).round(), (CRACKS * size).round()), Rect2(Vector2(CRACKS.x * i, 0), CRACKS), c)
