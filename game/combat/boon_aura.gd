class_name BoonAura
extends Node2D
## How a hunter looks while something good is on him (Player.boons), and nothing more: Iron Bulwark puts a slow shimmer of steel (or his element) on his
## outline, a glint on the shield now and then, a flash and a small ward where he is struck; Rallying Blade a glow on the sword, gold motes off it and two
## short bows of light going round at his feet. It comes softly and goes in a few specks. One on every hunter (made by the Player), asleep without boons.

const SQUASH := 0.6
const COLORS := {&"bulwark": Color("c9d8ea"), &"rallied": Color("ffdf9a")}

var knight: Player
var _on := {&"bulwark": 0.0, &"rallied": 0.0} ## 0..1 how much of it is seen
var _look := {&"bulwark": &"", &"rallied": &""}
var _t: float = 0.0
var _glint: float = 0.6
var _hurt: float = 0.0
var _from := Vector2.DOWN
var _next: float = 0.0
var _rng := RandomNumberGenerator.new() # (its own: looks must not touch the game's dice)


func _ready() -> void:
	name = "BoonAura"
	knight = get_parent() as Player
	show_behind_parent = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_INHERIT
	_rng.randomize()
	knight.boons.effect_added.connect(func(e: StatusEffectData) -> void:
		if _look.has(e.id):
			_look[e.id] = e.look
		set_process(true))
	knight.boons.effect_removed.connect(_gone)
	set_process(false)


func color_of(id: StringName) -> Color:
	return COLORS[id] if _look[id] == &"" else (Elements.color(_look[id]) as Color).lightened(0.35)


## He was struck while the bulwark was on him.
static func struck(who: Player, from: Vector2) -> void:
	var it := who.get_node_or_null(^"BoonAura") as BoonAura
	if it == null or not who.boons.has(&"bulwark"):
		return
	it._hurt = 1.0
	it._from = (from - who.global_position).normalized() if from != who.global_position else Vector2.DOWN
	who.play_sound(&"bulwark_hit")
	var at := who.global_position + it._from * 9.0
	var element: StringName = it._look[&"bulwark"]
	Bits.of(who).burst(&"steel", at, 9.0, it._from, 0.6)
	if element != &"":
		Bits.of(who).burst(element, at, 9.0, it._from, 0.55)
	SpellArc.wave(who.get_parent(), element, who.drawn_position(), 11.0, 21.0, 0.28, 6.0, Vector2(it._from.x, it._from.y / SpellArc.SQUASH).angle(), Vector2(-0.9, 0.9))


func _gone(e: StatusEffectData) -> void:
	if not _look.has(e.id) or knight.is_knocked_out():
		return
	for i in 7:
		Bits.of(knight).puff(e.look if e.look != &"" else &"steel", knight.global_position + Vector2(_rng.randf_range(-6, 6), 1), _rng.randf_range(4, 18), Vector2.ZERO, 0.3, 1.0)


func _process(delta: float) -> void:
	_t += delta
	_hurt = move_toward(_hurt, 0.0, delta * 3.5)
	var any := 0.0
	for id: StringName in _on:
		var left := knight.boons.time_left(id)
		_on[id] = move_toward(_on[id], 1.0 if left > 0.35 else 0.0, delta * 3.0)
		any = maxf(any, _on[id])
	var rig := CharacterRig.of(knight)
	var iron: float = _on[&"bulwark"]
	if rig:
		var shimmer := 0.5 + 0.5 * sin(_t * 5.0)
		rig.outline(color_of(&"bulwark"), iron * (0.42 + 0.25 * shimmer) + _hurt * 0.4)
	var blade: Sprite2D = knight.rig.main_hand
	var sword := knight.equipment.get_item(ItemData.Slot.PRIMARY)
	var lit: float = _on[&"rallied"] * (1.0 if knight.rig.item_in(blade) == sword else 0.0)
	blade.self_modulate = Color.WHITE.lerp(color_of(&"rallied") * 1.5, lit * (0.42 + 0.14 * sin(_t * 7.0)))
	_next -= delta
	if _next <= 0.0 and any > 0.3:
		_next = 0.09
		var b := Bits.of(knight)
		var foot := knight.global_position
		if iron > 0.3:
			if _look[&"bulwark"] != &"" and _rng.randf() < 0.55:
				b.puff(_look[&"bulwark"], foot + Vector2(_rng.randf_range(-7, 7), 2), _rng.randf_range(2, 18), Vector2.ZERO, 0.2, 1.0)
			elif _rng.randf() < 0.4:
				b.add(Bits.Kind.TWINKLE, foot + Vector2(_rng.randf_range(-7, 7), 2), _rng.randf_range(3, 20), 0.3, 1.0, &"foam", 0.0)
		if lit > 0.3 and blade.texture:
			var at := blade.global_transform * (blade.offset + blade.texture.get_size() * (Vector2(0.4, 0.6).lerp(Vector2(0.95, 0.05), _rng.randf()) if not blade.flip_h else Vector2(0.6, 0.6).lerp(Vector2(0.05, 0.05), _rng.randf())))
			var m := b.add(Bits.Kind.DOT, Vector2(at.x, foot.y + 2), foot.y + 2 - at.y, 0.6, 1.0, &"gold" if _look[&"rallied"] == &"" else Bits.GLINT.get(_look[&"rallied"], &"gold"), 0.0)
			m.vz = 12.0
			m.sway = 1.5
	_glint -= delta
	if _glint <= 0.0 and iron > 0.5:
		_glint = _rng.randf_range(0.9, 1.6)
		knight.rig.off_hand.add_child(GlintFx.new())
	queue_redraw()
	if any <= 0.0 and _hurt <= 0.0 and knight.boons.active().is_empty():
		if rig:
			rig.outline(Color.WHITE, 0.0)
		blade.self_modulate = Color.WHITE
		set_process(false)


## At his feet: two short bows of light that go round him.
func _draw() -> void:
	var on: float = _on[&"rallied"]
	if on <= 0.02:
		return
	var c := color_of(&"rallied")
	for i in 2:
		var from := _t * 1.6 + PI * i
		for j in 16:
			var a := from + j * 0.075
			var p := Vector2(cos(a), sin(a) * SQUASH) * 12.0
			draw_rect(Rect2(p.round(), Vector2.ONE), Color(c, on * 0.75 * float(j) / 16.0))
