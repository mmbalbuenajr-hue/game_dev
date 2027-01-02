class_name SpellSpot
extends Node2D
## A spell that happens at a place (docs/weapons.md "Staff"): first a ring of runes on the ground, so that everybody can see where and when; then it comes. AttackData.show:
##   rune: it breaks out of the ground.   sigil: it stays and bites every zone_tick.   descent: something falls out of the sky.
## On the ground, under everybody. One on every PC in co-op; only the one whose knight cast it deals harm.

const SQUASH := 0.6
const STEEL := Color("bcd2ff")

var knight: Player
var attack: AttackData
var element: StringName
var hits: int = 0
var _weapon: ItemData
var _t: float = 0.0
var _came: bool = false
var _ticks: int = 0
var _had: Dictionary = {}
var _more: float = 0.0
var _deals: bool = false
var _mark: SpellGround
var _color: Color
var _runes: Array[float] = []
var _specks: float = 0.0
var _rng := RandomNumberGenerator.new()


static func place(p: Player, a: AttackData, weapon: ItemData, at: Vector2) -> SpellSpot:
	var s := SpellSpot.new()
	s.knight = p
	s.attack = a
	s.element = a.look
	s._weapon = weapon
	s._deals = not p.remote and not p.on_boards
	if s._deals:
		for b in p.boons.active():
			if b.stats.has(&"next_blow"):
				s._more += float(b.stats[&"next_blow"])
				p.boons.remove(b.id)
	var ground := p.get_tree().get_first_node_in_group(&"farm_land") as Node
	var under := ground.get_parent() if ground and ground.get_parent() else p.get_parent()
	under.add_child(s)
	if ground and ground.get_parent():
		under.move_child(s, ground.get_index() + 1)
	s.global_position = at.round()
	return s


func _ready() -> void:
	name = "SpellSpot"
	add_to_group(&"spell_spot")
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_rng.randomize()
	_color = Elements.color(element).lightened(0.15) if element != &"" else STEEL
	for i in 14:
		_runes.append(_rng.randf())
	Sfx.play(self, &"storm_charge" if attack.show == &"descent" else &"guard_ready", global_position, -14.0)


func stuff() -> StringName:
	return element if element != &"" else &"holy"


func lasts() -> float:
	return attack.zone_duration if attack.delivery == AttackData.Delivery.ZONE else 0.0


func _process(delta: float) -> void:
	_t += delta
	var fx := Bits.of(knight) if is_instance_valid(knight) else Bits.of(self)
	if not _came:
		_specks += delta * 26.0
		while _specks > 1.0:
			_specks -= 1.0
			var a := Vector2.from_angle(_rng.randf() * TAU)
			var b := fx.add(Bits.Kind.DOT, global_position + a * Vector2(1, SQUASH) * attack.reach * _rng.randf_range(0.5, 1.0), 1.0, 0.5, 1.0, Bits.GLINT.get(element, &"gold"), 0.0)
			b.vz = 22.0
		if attack.show == &"descent" and _t > attack.place_delay - 0.26: # it is on its way down
			var k := clampf((_t - attack.place_delay + 0.26) / 0.26, 0.0, 1.0)
			var at := global_position + Vector2(-34.0, 0.0) * (1.0 - k)
			for i in 3:
				fx.puff(stuff(), at, 150.0 * (1.0 - k) + i * 4.0, Vector2(0.6, 0), 1.0, 2.0)
		if _t >= attack.place_delay:
			_come(fx)
	elif lasts() > 0.0:
		while _ticks < int(lasts() / attack.zone_tick) and _t >= attack.place_delay + attack.zone_tick * _ticks:
			_ticks += 1
			_strike()
			if _mark:
				_mark.tell(&"wave", 0.0)
	if _mark:
		var age := _t - attack.place_delay
		var stay := maxf(lasts(), 0.5)
		_mark.tell(&"grown", clampf(age / 0.14, 0.0, 1.0))
		_mark.tell(&"left", 1.0 - smoothstep(stay, stay + 0.5, age))
		if lasts() > 0.0:
			_mark.tell(&"wave", fmod(age, attack.zone_tick) / attack.zone_tick)
	queue_redraw()
	if _t > attack.place_delay + maxf(lasts(), 0.5) + 0.6:
		queue_free()


func _exit_tree() -> void:
	if is_instance_valid(_mark):
		_mark.queue_free()


func _come(fx: Bits) -> void:
	_came = true
	var parent := knight.get_parent() if is_instance_valid(knight) else get_parent()
	var kind: Dictionary = ElementSlash.KINDS.get(element, {})
	var here := global_position - (parent as Node2D).global_position if parent is Node2D else global_position
	_mark = SpellGround.lay(self, stuff(), global_position, attack.reach)
	Sfx.play(self, kind.get("sound", &"spell_holy"), global_position, -6.0)
	match attack.show:
		&"sigil":
			for i in 7:
				fx.source(stuff(), (global_position + Vector2.from_angle(TAU * i / 7.0) * Vector2(1, SQUASH) * attack.reach * 0.68).round(), 5.0, lasts(), 0.55, 0.05 * i)
			SpellArc.wave(parent, element, here, 5.0, attack.reach, 0.4, 7.0)
		_:
			var big := 1.35 if attack.show == &"descent" else 1.0
			if attack.show == &"descent":
				ShockwaveEffect.spawn(parent, global_position, attack.reach, 0.6)
				Sfx.play(self, &"storm_strike", global_position, -8.0)
				if _deals:
					knight.shake_camera(attack.camera_shake)
			SpellArc.wave(parent, element, here, 5.0, attack.reach * 1.05, 0.38, 9.0)
			fx.burst(stuff(), global_position, 4.0, Vector2.ZERO, 1.4 * big)
			for i in 6:
				var at := (global_position + Vector2.from_angle(TAU * i / 6.0 + 0.4) * Vector2(1, SQUASH) * attack.reach * 0.55).round()
				fx.burst(stuff(), at, 3.0, Vector2.ZERO, 0.55 * big)
				fx.source(stuff(), at, 4.0, 0.45, 0.9 * big)
			Rubble.burst(parent, global_position, 9, 0.9 * big, 1.0, kind.get("tone", Color(0, 0, 0, 0)))
			_light()
	if lasts() <= 0.0:
		_strike()


func _light() -> void:
	var l := PointLight2D.new()
	l.texture = LivingArmor._softness()
	l.texture_scale = 150.0 / l.texture.get_width()
	l.color = _color
	l.energy = 0.55
	l.range_item_cull_mask = 1 | Roof.LAYER
	add_child(l)
	l.create_tween().tween_property(l, "energy", 0.0, 0.5)


func _strike() -> void:
	if not _deals or not is_instance_valid(knight):
		return
	var circle := AttackResolver.targets_round(get_tree(), attack, global_position + Vector2(0, -5))
	var gear := knight.equipment
	for m in circle:
		var h := AttackResolver.hit(m, attack, _weapon, knight, global_position, gear.total(&"offense"), gear.total(&"precision"), null, {"had": _had, "more": _more})
		ImpactFx.spawn(knight.get_parent(), m.hurt_box().get_center(), (m.global_position - global_position).normalized(), stuff(), h.health_damage / 5.0)
		hits += 1
	if not circle.is_empty():
		knight._tempered(attack)


## The ring: two thin lines, runes between them that light up one after the other until it comes.
func _draw() -> void:
	var k := clampf(_t / maxf(attack.place_delay, 0.01), 0.0, 1.0)
	var left := 1.0 - smoothstep(attack.place_delay + maxf(lasts(), 0.12), attack.place_delay + maxf(lasts(), 0.12) + 0.3, _t)
	if left <= 0.0:
		return
	var r := attack.reach * (0.75 + 0.25 * smoothstep(0.0, 0.2, _t))
	_ring(r, Color(_color, 0.85 * left))
	_ring(r - 6.0, Color(_color, 0.4 * left))
	if not _came: # what is left of the time closes in on the middle
		_ring((r - 7.0) * (1.0 - k), Color(Color.WHITE, 0.6))
	var turn := _t * 0.5
	for i in _runes.size():
		var on := float(i) / _runes.size() < k or _came
		var at := Vector2.from_angle(TAU * i / _runes.size() + turn) * (r - 3.0) * Vector2(1, SQUASH)
		var c := Color(Color.WHITE.lerp(_color, 0.35), (0.95 if on else 0.25) * left)
		var s := int(_runes[i] * 4.0)
		for p: Vector2 in [[Vector2(0, -1), Vector2(0, 0), Vector2(1, 1)], [Vector2(0, -1), Vector2(-1, 0), Vector2(0, 1)], [Vector2(-1, -1), Vector2(0, 0), Vector2(-1, 1)], [Vector2(0, -1), Vector2(1, 0), Vector2(0, 0)]][s]:
			draw_rect(Rect2((at + p).round(), Vector2.ONE), c)


func _ring(r: float, c: Color) -> void:
	if r < 2.0:
		return
	var n := int(r * 5.2)
	var last := Vector2.INF
	for i in n:
		var p := (Vector2.from_angle(TAU * i / n) * r * Vector2(1, SQUASH)).round()
		if p != last:
			draw_rect(Rect2(p, Vector2.ONE), c)
		last = p
