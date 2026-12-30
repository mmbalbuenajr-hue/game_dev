class_name CrescentSlash
extends ShieldSweep
## What is seen of the Crescent Slash (docs/combat.md), and what its element does afterwards. A painted crescent (steel, or the element's) is uncovered
## exactly where the blade goes by, from behind his left hip round to behind his right; a fainter one lags inside it; pale after-images of the sword;
## the blow itself is the attack's (AttackData.sweep). With an elemental sword the element comes up along the edge of the cut and then, once or twice,
## does its own thing (`attack.field`, every zone_tick, `_strike`): flames burn on; ice bursts; the storm leaps from the ones it cut to others; the rock
## breaks outward; sunlight does good to every hunter near; the shadow comes back the other way; thorns close; vines hold; the wind
## draws them together; bone comes up under each; venom boils on in pools; the wave rolls out.
## Realistic, one strong moment, then calm; no flicker, the world doesn't darken (Manny). Only the one whose knight it is deals the damage.

const TRAIL := preload("res://game/combat/crescent_slash.gdshader")
const STRIPS := preload("res://assets/art/fx/crescent/trails.png")
const ROWS: Array[StringName] = [&"steel", &"fire", &"frost", &"lightning", &"earth", &"holy", &"dark", &"blood", &"nature", &"wind", &"bone", &"poison", &"water"]
## The blade's angle from the aim at each frame of the clip (tool_poses.json "crescent_slash"), + his right.
const BLADE: Array[float] = [0, -60, -100, -122, -134, -134, -104, -52, 4, 56, 98, 122, 126]
const FROM := -112.0
const TO := 122.0
const LAST := 11 ## the frame the cut has come to its end
const BACK := 0.34 ## s the shadow takes to come back
const LEAP := 72.0

static var _paint: ShaderMaterial

var strikes: int = 0
var struck: Array[Monster] = [] ## whom the element has had
var _struck_at: float = -1.0 # s (_t) at which the blade was before him
var _back: float = -1.0
var _calm: float = 0.0
var _deals: bool = false
var _weapon: ItemData
var _arcs: Array[Dictionary] = []


static func start(p: Player, a: AttackData) -> ShieldSweep:
	var s := CrescentSlash.new()
	s.knight = p
	s.attack = a
	s.aim = p._attack_aim
	s.position = p.position
	p.get_parent().add_child(s)
	return s


func _ready() -> void:
	super()
	name = "CrescentSlash"
	remove_from_group(&"shield_sweep")
	add_to_group(&"crescent_slash")
	z_index = 2
	head = FROM
	_deals = not knight.remote and not knight.on_boards
	_weapon = knight.equipment.get_item(ItemData.Slot.PRIMARY)
	if _paint == null:
		_paint = ShaderMaterial.new()
		_paint.shader = TRAIL
		_paint.set_shader_parameter(&"strips", STRIPS)
	var solid := float(_of["solid"]) if not _of.is_empty() else 0.0
	for s in _halves:
		s.material = _paint
		s.scale = Vector2(1.0, SQUASH) * attack.reach * 2.62 / 128.0
		s.set_instance_shader_parameter(&"row", float(maxi(ROWS.find(attack.look), 0)))
		s.set_instance_shader_parameter(&"from_", deg_to_rad(FROM))
		s.set_instance_shader_parameter(&"to_", deg_to_rad(TO))
		s.set_instance_shader_parameter(&"covers", solid)
		s.set_instance_shader_parameter(&"head", deg_to_rad(FROM)) # (else half of it is there for one frame)
		s.set_instance_shader_parameter(&"dim", lerpf(1.0, 0.45, _night))


func _swing_sound() -> StringName:
	return &"crescent_slash"


func _process(delta: float) -> void:
	_t += delta
	var alive := is_instance_valid(knight)
	if _over < 0.0:
		var frame := knight.sprite.frame if alive else 99
		if not alive or knight.current_attack() != attack or frame >= LAST:
			_over = 0.0
			if frame >= LAST and frame < 99:
				head = TO
			if _motes:
				_motes.emitting = false
		else:
			_follow()
			var at := frame + knight.sprite.frame_progress
			head = clampf(lerpf(BLADE[frame], BLADE[mini(frame + 1, BLADE.size() - 1)], at - frame), head, TO)
			if head > -20.0 and _struck_at < 0.0:
				_struck_at = _t
			if frame >= 6 and frame <= 10:
				_ghosts(delta)
	else:
		_over += delta
	var stay := 0.10 if _of.is_empty() else 0.16
	var left := 1.0 - smoothstep(stay, stay + 0.30, _over)
	if _back >= 0.0: # the shadow on its way back
		_back += delta
		head = lerpf(TO, FROM, smoothstep(0.0, 1.0, _back / BACK))
		left = 1.0 - smoothstep(BACK + 0.05, BACK + 0.35, _back)
	for s in _halves:
		s.set_instance_shader_parameter(&"head", deg_to_rad(head))
		s.set_instance_shader_parameter(&"way", -1.0 if _back >= 0.0 else 1.0)
		s.set_instance_shader_parameter(&"left", left)
		s.set_instance_shader_parameter(&"drift", 1.0 - left)
		s.visible = left > 0.01
	if not _of.is_empty():
		_element(left)
		_after(delta)
	if _over > 0.6 and (_struck_at < 0.0 or strikes >= count()) and (_back < 0.0 or _back > BACK + 0.4) and _arcs.is_empty() \
			and _up.all(func(q: Dictionary) -> bool: return _t - float(q["from"]) > float(q["stand"]) + 0.5):
		queue_free()


## The sword where it was a moment ago, pale, gone in a breath.
func _ghosts(delta: float) -> void:
	_ghost_left -= delta
	var held := knight.rig.main_hand
	if _ghost_left > 0.0 or held == null or held.texture == null:
		return
	_ghost_left = 0.026
	var g := Sprite2D.new()
	g.texture = held.texture
	g.centered = held.centered
	g.offset = held.offset
	g.flip_h = held.flip_h
	g.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	g.modulate = Color(0.92, 0.96, 1.05, 0.30)
	add_child(g)
	g.show_behind_parent = true
	g.global_transform = held.global_transform
	var tw := g.create_tween()
	tw.tween_property(g, "modulate:a", 0.0, 0.13)
	tw.tween_callback(g.queue_free)


# ---------------------------------------------------------------- the element

func _angle(i: int) -> float:
	return lerpf(-92.0, 100.0, float(i) / (THINGS - 1))


func _passed(i: int) -> bool:
	return head > _angle(i) + 12.0


func _fling() -> float:
	return head + 65.0


func _stand() -> float:
	return {&"fire": 1.0, &"frost": float(attack.field.zone_tick) + 0.12, &"dark": 0.7, &"poison": 1.15, &"nature": 0.85, &"bone": 0.65, &"water": 0.42, &"wind": 0.5}.get(attack.look, 0.55) if attack.field else 0.55


func count() -> int:
	return maxi(roundi(attack.field.zone_duration / attack.field.zone_tick), 1) if attack.field else 0


## What the element does once the cut is made.
func _after(delta: float) -> void:
	for i in range(_arcs.size() - 1, -1, -1):
		_arcs[i]["t"] += delta
		if float(_arcs[i]["t"]) > 0.32:
			_arcs.remove_at(i)
	if attack.look == &"lightning":
		queue_redraw()
	if _struck_at < 0.0 or strikes >= count():
		return
	var due := _struck_at + attack.field.zone_tick * (strikes + 1)
	if attack.look == &"dark" and _back < 0.0 and _t > due - BACK * 0.5:
		_back = 0.0
		_sound(&"spell_dark", -9.0)
	if _t >= due:
		strikes += 1
		_strike()


func _strike() -> void:
	var middle := global_position + Vector2(0, -6)
	var found := AttackResolver.targets(get_tree(), attack.field, middle, aim)
	match attack.look:
		&"lightning":
			_leap()
			return
		&"frost": # it bursts
			for q in _up:
				var at := (q["node"] as Sprite2D).global_position
				Rubble.burst(get_parent(), at, 4, 0.55, 0.9, _of["tone"])
			SmokePuffs.ring(get_parent(), global_position + aim * attack.reach * 0.6, 7, 26.0, _of["dust"], 0.3)
			_sound(&"spell_frost", -8.0)
		&"earth":
			for i in 5: # a second row of it, further out
				_put_thing(lerpf(-70.0, 78.0, i / 4.0), attack.field.reach * 0.92, [1, 2, 3, 2, 1][i], 0.8)
				Rubble.burst(get_parent(), global_position + spot(lerpf(-70.0, 78.0, i / 4.0), attack.field.reach * 0.9), 5, 0.6, 0.9, _of["tone"])
			_sound(&"spell_rumble", -9.0)
		&"holy":
			var own := get_tree().get_first_node_in_group(&"player") as Player
			if own and not own.is_knocked_out() and own.global_position.distance_to(global_position) < 64.0: # each PC sees to its own
				own.heal(attack.field.gives_health)
		&"blood":
			for i in mini(found.size(), 5):
				_put_thing_at(found[i].global_position + Vector2(_rng.randf_range(-3, 3), 3), _rng.randi_range(0, 1), 0.95, 0.4)
			_sound(&"spell_roots", -11.0)
		&"nature": # vines round each of them
			for i in mini(found.size(), 5):
				for side: float in [-1.0, 1.0]:
					_put_thing_at(found[i].global_position + Vector2(side * 5.0, 3 + side), _rng.randi_range(0, 2), 0.62, 0.9)
			_sound(&"spell_roots", -10.0)
		&"wind": # whirls run in from outside, and take them along
			for i in 5:
				_put_thing(lerpf(-72.0, 80.0, i / 4.0), attack.field.reach * 0.8, [1, 2, 3, 2, 1][i], 0.72)
			SmokePuffs.ring(get_parent(), global_position + aim * attack.reach * 0.7, 8, 30.0, _of["dust"], 0.26)
			_sound(&"spell_wind", -8.0)
		&"bone": # up from under each of them
			for i in mini(found.size(), 5):
				_put_thing_at(found[i].global_position + Vector2(_rng.randf_range(-3, 3), 3), _rng.randi_range(2, 4), 0.62, 0.55)
				Rubble.burst(get_parent(), found[i].global_position, 6, 0.6, 0.9, _of["tone"])
			_sound(&"spell_bone", -7.0)
		&"poison": # the pools boil up again
			for i in 4:
				_put_thing(lerpf(-62.0, 72.0, i / 3.0) + _rng.randf_range(-8, 8), attack.reach * _rng.randf_range(0.7, 1.0), _rng.randi_range(0, 2), 0.6)
			_sound(&"spell_poison", -12.0)
		&"water": # the wave rolls out
			for i in 7:
				_put_thing(lerpf(-78.0, 86.0, i / 6.0), attack.field.reach * 0.86, [1, 2, 3, 4, 3, 2, 1][i], 0.78)
			_sound(&"spell_water", -7.0)
	for m in found:
		_hit(m, m.global_position - global_position)
		if attack.look == &"blood" and _deals:
			knight.heal(attack.field.gives_health)


func _hit(m: Monster, way: Vector2) -> void:
	struck.append(m)
	if not _deals or not is_instance_valid(knight):
		return
	# (the wind blows toward him: they are pushed from their far side)
	var from := global_position if attack.look != &"wind" else m.global_position + (m.global_position - global_position - aim * attack.reach * 0.6)
	var h := AttackResolver.hit(m, attack.field, _weapon, knight, from, knight.equipment.total(&"offense"), knight.equipment.total(&"precision"))
	ImpactFx.spawn(get_parent(), m.hurt_box().get_center(), way.normalized(), attack.look, h.health_damage / 5.0)


## The storm jumps on: from everyone it cut to the nearest one it hasn't had yet; with nobody left, back into the one it came from.
func _leap() -> void:
	var cut := AttackResolver.targets(get_tree(), attack, global_position + Vector2(0, -6), aim)
	var had: Array[Monster] = cut.duplicate()
	for from in cut:
		var next: Monster = null
		for n in get_tree().get_nodes_in_group(&"monster"):
			var m := n as Monster
			if m and m.state != Monster.State.DEAD and not had.has(m) and m.global_position.distance_to(from.global_position) < LEAP \
					and (next == null or m.global_position.distance_squared_to(from.global_position) < next.global_position.distance_squared_to(from.global_position)):
				next = m
		if next:
			had.append(next)
			_bolt(from, next)
			_hit(next, next.global_position - from.global_position)
		elif cut.size() > 1: # among those it cut: a bolt from one to the other
			var other := cut[(cut.find(from) + 1) % cut.size()]
			if other.global_position.distance_to(from.global_position) < LEAP:
				_bolt(from, other)
				_hit(other, other.global_position - from.global_position)
	if not cut.is_empty():
		_sound(&"storm_bolt", -12.0)


func _bolt(a: Monster, b: Monster) -> void:
	var way := PackedVector2Array([a.hurt_box().get_center() - global_position, b.hurt_box().get_center() - global_position])
	while way[0].distance_to(way[1]) > 2.6:
		var finer := PackedVector2Array([way[0]])
		for i in range(1, way.size()):
			var step := way[i] - way[i - 1]
			finer.append(way[i - 1] + step * 0.5 + step.orthogonal() * _rng.randfn(0.0, 0.14))
			finer.append(way[i])
		way = finer
	_arcs.append({"way": way, "t": 0.0})


func _draw() -> void:
	for arc in _arcs:
		var a := pow(1.0 - float(arc["t"]) / 0.32, 1.5)
		var way: PackedVector2Array = arc["way"]
		if way.size() > 1:
			draw_polyline(way, Color(0.35, 0.3, 0.93, 0.28 * a), 4.0, true)
			draw_polyline(way, Color(0.63, 0.59, 1.0, 0.65 * a), 1.4, true)
			draw_polyline(way, Color(0.97, 0.95, 1.0, a), 0.7, true)
