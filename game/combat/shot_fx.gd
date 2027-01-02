class_name ShotFx
extends Node2D
## How a shot in flight looks (docs/weapons.md): an arrow drawn px by px in its direction with a thin line of air behind it, or a bolt of the staff's element; small things of
## the element come off it all the way. A child of the Projectile, but never turned (it draws itself along the flight).

const SHAFT := Color("8a6a44")
const HEAD := Color("dfe6ee")
const FEATHER := Color("d8d2c4")

var _p: Projectile
var _element: StringName
var _color: Color
var _big: float = 1.0
var _magic: bool = false
var _t: float = 0.0
var _owed: float = 0.0


static func put(p: Projectile) -> ShotFx:
	var s := ShotFx.new()
	s._p = p
	s._element = Elements.of_item(p.weapon)
	s._magic = p.attack.show in [&"bolt", &"lance"]
	s._big = p.attack.show_size
	s._color = Elements.color(s._element).lightened(0.2) if s._element != &"" else Color("c6d8ff") if s._magic else Color("dfe9f5")
	s.rotation = -p.rotation
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	p.add_child(s)
	return s


func stuff() -> StringName:
	return _element if _element != &"" else &"holy" if _magic else &"steel"


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()
	if not is_instance_valid(_p):
		return
	_owed += delta * (44.0 if _magic else 20.0 if _element != &"" else 0.0) * _big
	while _owed >= 1.0:
		_owed -= 1.0
		Bits.of(_p).puff(stuff(), _p.global_position + Vector2(0, 9) - _p.direction * randf_range(0.0, 7.0), 9.0, -_p.direction, 0.5 * _big, 1.0)


func struck(m: Monster) -> void:
	var at := m.hurt_box().get_center()
	Bits.of(_p).burst(stuff(), Vector2(at.x, m.global_position.y + 1), clampf(m.global_position.y - at.y, 4.0, 30.0), _p.direction, 0.7 * _big)
	ImpactFx.spawn(_p.get_parent(), at, _p.direction, &"pierce" if not _magic else stuff(), 1.2 * _big)
	Sfx.play(_p, &"arrow_hit" if not _magic else ElementSlash.KINDS.get(_element, {}).get("sound", &"spell_holy"), _p.global_position, -5.0 if not _magic else -10.0)


## Into a wall or a tree: an arrow stays there for a while.
func stuck(at: Vector2) -> void:
	if _magic:
		Bits.of(_p).burst(stuff(), at + Vector2(0, 9), 9.0, -_p.direction, 0.9)
		return
	Sfx.play(_p, &"trunk_knock", at, -12.0)
	_leave(at)


func spent() -> void:
	if not _magic:
		_leave(_p.global_position + Vector2(0, 7))


func _leave(at: Vector2) -> void:
	var s := ShotFx.new()
	s._color = _color
	s._big = _big
	s._p = null
	s.set_meta(&"way", _p.direction)
	_p.get_parent().add_child(s)
	s.global_position = at
	var tw := s.create_tween()
	tw.tween_interval(1.6)
	tw.tween_property(s, "modulate:a", 0.0, 0.5)
	tw.tween_callback(s.queue_free)


func _draw() -> void:
	var way: Vector2 = _p.direction if is_instance_valid(_p) else get_meta(&"way", Vector2.RIGHT)
	var px := func(p: Vector2, c: Color) -> void: draw_rect(Rect2(p.round(), Vector2.ONE), c)
	if _p:
		for i in 7: # its shadow on the ground
			px.call(way * (i - 3) + Vector2(0, 10), Color(0.05, 0.04, 0.08, 0.28))
	if _magic:
		var side := way.orthogonal()
		var long := (16.0 if _p.attack.show == &"lance" else 8.0) * _big
		for i in int(long):
			var k := i / long
			var wide := (1.0 - k) * (2.2 if _p.attack.show == &"lance" else 2.8) * _big
			var w := -wide
			while w <= wide:
				var near := 1.0 - absf(w) / maxf(wide, 0.5)
				px.call(-way * i + side * (w + sin(_t * 30.0 - i * 0.7) * 0.5 * k * 3.0), Color(Color.WHITE.lerp(_color, clampf(k * 1.6 + 0.9 - near, 0.0, 1.0)), (1.0 - k) * (0.45 + 0.55 * near)))
				w += 1.0
		return
	if _p: # air behind it
		for i in int(18 * _big):
			px.call(-way * (11 + i), Color(_color, 0.5 * (1.0 - i / (18.0 * _big))))
	for i in range(-9, 3):
		px.call(way * i, SHAFT)
	var side := way.orthogonal()
	for i in 3:
		px.call(way * (-9 + i) + side * 1.2, FEATHER)
		px.call(way * (-9 + i) - side * 1.2, FEATHER)
	for i in 4:
		px.call(way * (2 + i), HEAD if _element == &"" else Color.WHITE.lerp(_color, 0.5))
	px.call(way * 3 + side, HEAD.darkened(0.25))
	px.call(way * 3 - side, HEAD.darkened(0.25))
