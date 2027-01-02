class_name BoonAura
extends Node2D
## How a hunter looks while something good is on him (Player.boons), to be seen at a glance (Manny), and nothing more:
##   Iron Bulwark: four small shields, his own, go round him like a wall, behind him and before him, in the color of his element; the one that is
##     nearest flashes when he is struck; his outline shimmers.
##   Rallying Blade: a glow on the ground, tongues of light that rise round him, two bows of light at his feet, the sword shines, motes go up.
##   Vengeance: the sword glows and beats like a heart, sparks fall off it, and a ring at his feet runs out: so long the blow waits.
##   Phantom Step: thin lines of air at his heels while he runs.
## It comes softly and goes softly (the last second it flickers). One on every hunter (made by the Player), asleep without boons. What goes on before him
## is drawn by `_front`.

const SQUASH := 0.6
const COLORS := {&"bulwark": Color("c9d8ea"), &"rallied": Color("ffcf6a"), &"vengeance": Color("ff9450"), &"swift": Color("cfe6e2"), &"firm": Color("d9c9a4"), &"ward": Color("a9c6ff")}
const SHIELDS := 4
const ROUND := 18.0 ## px from him
const TURNS := 2.5 ## radians a second
const TONGUES := 18

static var _small: Dictionary = {} ## a shield's icon -> [it, small, turned more and more aside; the same all white]
static var _soft: GradientTexture2D

var knight: Player
var _on := {&"bulwark": 0.0, &"rallied": 0.0, &"vengeance": 0.0, &"swift": 0.0, &"firm": 0.0, &"ward": 0.0} ## 0..1 how much of it is seen
var _look := {&"bulwark": &"", &"rallied": &"", &"vengeance": &"", &"swift": &"", &"firm": &"", &"ward": &""}
var _ids := {&"bulwark": &"bulwark", &"rallied": &"rallied", &"vengeance": &"vengeance", &"swift": &"swift", &"firm": &"firm", &"ward": &"ward"} ## the boon that is shown that way (StatusEffectData.shows)
var _front := Node2D.new()
var _light := Node2D.new() ## the glow and the tongues: light, added to what is there
var _t: float = 0.0
var _glint: float = 0.6
var _hurt: float = 0.0
var _hit: int = -1 ## which shield took it
var _next: float = 0.0
var _rng := RandomNumberGenerator.new() # (its own: looks must not touch the game's dice)


func _ready() -> void:
	name = "BoonAura"
	knight = get_parent() as Player
	show_behind_parent = true
	_rng.randomize()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_light.material = add
	_light.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_light.draw.connect(_draw_light)
	add_child(_light)
	_front.name = "BoonFront"
	_front.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_front.draw.connect(_draw_shields.bind(_front, true))
	_front.draw.connect(_draw_ward)
	knight.add_child.call_deferred(_front)
	tree_exiting.connect(_front.queue_free)
	knight.boons.effect_added.connect(func(e: StatusEffectData) -> void:
		var way := e.shows if e.shows != &"" else e.id
		if _look.has(way):
			_look[way] = e.look
			_ids[way] = e.id
		set_process(true))
	knight.boons.effect_removed.connect(_gone)
	set_process(false)


func color_of(id: StringName) -> Color:
	return COLORS[id] if _look[id] == &"" else (Elements.color(_look[id]) as Color).lightened(0.3)


## He was struck while the bulwark was on him.
static func struck(who: Player, from: Vector2) -> void:
	var it := who.get_node_or_null(^"BoonAura") as BoonAura
	if it == null:
		return
	if who.boons.has(it._ids[&"ward"]):
		it._hurt = 1.0
		Bits.of(who).burst(&"steel", who.global_position + (from - who.global_position).normalized() * 12.0, 9.0, (from - who.global_position).normalized(), 0.6)
	if not who.boons.has(&"bulwark"):
		return
	var way := (from - who.global_position).normalized() if from != who.global_position else Vector2.DOWN
	it._hurt = 1.0
	it._hit = it._nearest(way)
	who.play_sound(&"bulwark_hit")
	var at := who.global_position + way * 12.0
	var element: StringName = it._look[&"bulwark"]
	Bits.of(who).burst(&"steel", at, 9.0, way, 0.8)
	if element != &"":
		Bits.of(who).burst(element, at, 9.0, way, 0.6)
	SpellArc.wave(who.get_parent(), element, who.drawn_position(), 13.0, 25.0, 0.28, 6.0, Vector2(way.x, way.y / SpellArc.SQUASH).angle(), Vector2(-0.9, 0.9))


func _angle(i: int) -> float:
	return _t * TURNS + TAU * i / SHIELDS


func _nearest(way: Vector2) -> int:
	var best := 0
	for i in SHIELDS:
		if Vector2.from_angle(_angle(i)).dot(way) > Vector2.from_angle(_angle(best)).dot(way):
			best = i
	return best


func _gone(e: StatusEffectData) -> void:
	if not _look.has(e.shows if e.shows != &"" else e.id) or knight.is_knocked_out():
		return
	for i in 10:
		var a := Vector2.from_angle(TAU * i / 10.0)
		Bits.of(knight).puff(e.look if e.look != &"" else &"steel", knight.global_position + a * Vector2(1, SQUASH) * 13.0, _rng.randf_range(4, 14), a, 0.5, 1.0)


func _process(delta: float) -> void:
	_t += delta
	_hurt = move_toward(_hurt, 0.0, delta * 3.0)
	var any := 0.0
	for id: StringName in _on:
		var left := knight.boons.time_left(_ids[id])
		_on[id] = move_toward(_on[id], 1.0 if left > 0.3 else 0.0, delta * 3.4)
		any = maxf(any, _on[id])
	var iron: float = _on[&"bulwark"]
	var rig := CharacterRig.of(knight)
	if rig:
		var firm: float = _on[&"firm"]
		rig.outline(color_of(&"bulwark" if firm <= iron else &"firm"), maxf(iron, firm) * (0.6 + 0.2 * sin(_t * 5.0)) + _hurt * 0.3)
	var blade: Sprite2D = knight.rig.main_hand
	var sword := knight.equipment.get_item(ItemData.Slot.PRIMARY)
	var lit: float = _on[&"rallied"] * (1.0 if knight.rig.item_in(blade) == sword else 0.0)
	blade.self_modulate = Color.WHITE.lerp(color_of(&"rallied") * 1.9, lit * (0.6 + 0.18 * sin(_t * 7.0)))
	var wrath: float = _on[&"vengeance"] * (1.0 if knight.rig.item_in(blade) == sword else 0.0)
	if wrath > 0.0: # (two beats and a rest)
		var beat := maxf(pow(maxf(sin(_t * 9.0), 0.0), 3.0), 0.7 * pow(maxf(sin(_t * 9.0 + 1.2), 0.0), 3.0))
		blade.self_modulate = blade.self_modulate.lerp(color_of(&"vengeance") * 2.1, wrath * (0.5 + 0.4 * beat))
	_next -= delta
	if _next <= 0.0 and any > 0.3:
		_next = 0.08
		_motes(iron, lit if lit > 0.0 else float(_on[&"rallied"]) * 0.5, blade)
	_glint -= delta
	if _glint <= 0.0 and iron > 0.5:
		_glint = _rng.randf_range(0.8, 1.3)
		knight.rig.off_hand.add_child(GlintFx.new())
	queue_redraw()
	_front.queue_redraw()
	_light.queue_redraw()
	if any <= 0.0 and _hurt <= 0.0 and knight.boons.active().is_empty():
		if rig:
			rig.outline(Color.WHITE, 0.0)
		blade.self_modulate = Color.WHITE
		set_process(false)


## The element's own small things, and lights that go up from the ground and the sword.
func _motes(iron: float, lit: float, blade: Sprite2D) -> void:
	var b := Bits.of(knight)
	var foot := knight.global_position
	if iron > 0.3 and _look[&"bulwark"] != &"" and _rng.randf() < 0.6:
		var a := Vector2.from_angle(_angle(_rng.randi() % SHIELDS)) * Vector2(1, SQUASH) * ROUND
		b.puff(_look[&"bulwark"], foot + a, 9.0, Vector2.ZERO, 0.25, 1.0)
	if _on[&"vengeance"] > 0.3 and blade.texture: # sparks off the sword
		var tip := blade.global_transform * (blade.offset + blade.texture.get_size() * (Vector2(0.75, 0.25) if not blade.flip_h else Vector2(0.25, 0.25)))
		b.puff(_look[&"vengeance"] if _look[&"vengeance"] != &"" else &"steel", Vector2(tip.x, foot.y + 2), foot.y + 2 - tip.y, Vector2.ZERO, 0.45, 1.0)
	if _on[&"swift"] > 0.3 and knight.velocity.length() > 30.0:
		var way := knight.velocity.normalized()
		b.gust(foot - way * 7.0 + way.orthogonal() * _rng.randf_range(-6.0, 6.0), _rng.randf_range(1.0, 7.0), -way * 18.0, 0.22, _rng.randf_range(7.0, 13.0))
		if _look[&"swift"] != &"" and _rng.randf() < 0.6:
			b.puff(_look[&"swift"], foot - way * 6.0, 3.0, -way, 0.35, 1.0)
	if lit <= 0.3:
		return
	var tone: StringName = &"gold" if _look[&"rallied"] == &"" else Bits.GLINT.get(_look[&"rallied"], &"gold")
	var a := Vector2.from_angle(_rng.randf() * TAU) * Vector2(1, SQUASH) * _rng.randf_range(8.0, 16.0)
	var up := b.add(Bits.Kind.DOT, foot + a, 1.0, 0.8, 1.0, tone, 0.0)
	up.vz = _rng.randf_range(20.0, 38.0)
	up.sway = 2.0
	if _look[&"rallied"] != &"" and _rng.randf() < 0.4:
		b.puff(_look[&"rallied"], foot + a, 4.0, Vector2.ZERO, 0.3, 1.0)
	if blade.texture:
		var on := _rng.randf()
		var at := blade.global_transform * (blade.offset + blade.texture.get_size() * (Vector2(0.4, 0.6).lerp(Vector2(0.95, 0.05), on) if not blade.flip_h else Vector2(0.6, 0.6).lerp(Vector2(0.05, 0.05), on)))
		var m := b.add(Bits.Kind.DOT, Vector2(at.x, foot.y + 2), foot.y + 2 - at.y, 0.6, 1.0, tone, 0.0)
		m.vz = 12.0
		m.sway = 1.5


## In its last second it flickers.
func _strength(id: StringName) -> float:
	var left := knight.boons.time_left(_ids[id])
	return float(_on[id]) * (0.45 if left < 1.0 and fmod(left, 0.24) > 0.12 else 1.0)


# ---------------------------------------------------------------- the shields

func _draw() -> void:
	_draw_shields(self, false)
	_draw_bows()
	_draw_wait()
	_draw_firm()


## Those that are before him now, or those behind him.
func _draw_shields(on: CanvasItem, before: bool) -> void:
	var iron := _strength(&"bulwark")
	if iron <= 0.02:
		return
	var all := _shield_pictures()
	if all.is_empty():
		return
	var pics: Array = all[0]
	var edges: Array = all[1]
	var c := color_of(&"bulwark")
	var far := lerpf(5.0, ROUND, smoothstep(0.0, 1.0, float(_on[&"bulwark"])))
	for i in SHIELDS:
		var a := _angle(i)
		if (sin(a) >= 0.0) != before:
			continue
		var at := Vector2(cos(a), sin(a) * SQUASH) * far + Vector2(0, -11.0 + 1.2 * sin(_t * 3.0 + i * 1.7))
		# a bow of light trails behind it
		for j in range(1, 12):
			var b := a - j * 0.085
			if (sin(b) >= 0.0) == before:
				var p := Vector2(cos(b), sin(b) * SQUASH) * far + Vector2(0, -11.0)
				on.draw_rect(Rect2(p.round() + Vector2(0, -1), Vector2(1, 3 if j < 5 else 1)), Color(c, iron * 0.55 * (1.0 - j / 12.0)))
		# it looks outward: broad before and behind him, narrow at his sides
		var k := clampi(int(absf(cos(a)) * pics.size()), 0, pics.size() - 1)
		var pic := pics[k] as Texture2D
		var size := pic.get_size()
		var hot := _hurt if i == _hit else 0.0
		var shade := (1.18 if before else 0.8) + 0.9 * hot
		var tint := Color.WHITE.lerp(c, 0.32) * shade
		var from := (at - size / 2.0).round()
		if hot > 0.0:
			from += (Vector2(cos(a), sin(a)) * -3.0 * hot).round()
		for off: Vector2 in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]: # its edge glows
			on.draw_texture(edges[k], from + off, Color(c.lightened(0.25 + 0.6 * hot), iron * (0.62 if before else 0.4)))
		on.draw_texture(pic, from, Color(tint.r, tint.g, tint.b, iron))


## His own shield's picture, 12 px high, in four widths (made once a shield).
func _shield_pictures() -> Array:
	var item := knight.equipment.get_item(ItemData.Slot.SECONDARY)
	var icon := item.icon if item else null
	if icon == null:
		return []
	if not _small.has(icon):
		var out: Array = []
		var white: Array = []
		var whole := icon.get_image()
		if whole.is_compressed():
			whole.decompress()
		whole.convert(Image.FORMAT_RGBA8)
		whole = whole.get_region(whole.get_used_rect())
		for w: int in [12, 10, 7, 4]:
			var img := whole.duplicate() as Image
			img.resize(w, 12, Image.INTERPOLATE_LANCZOS)
			for y in img.get_height():
				for x in img.get_width():
					var p := img.get_pixel(x, y)
					img.set_pixel(x, y, Color(p.r, p.g, p.b, 1.0 if p.a > 0.45 else 0.0))
			out.append(ImageTexture.create_from_image(img))
			for y in img.get_height():
				for x in img.get_width():
					img.set_pixel(x, y, Color(1.0, 1.0, 1.0, img.get_pixel(x, y).a))
			white.append(ImageTexture.create_from_image(img))
		_small[icon] = [out, white]
	return _small[icon]


# ---------------------------------------------------------------- the call to arms

## At his feet: two bows of light that go round him.
func _draw_bows() -> void:
	var on := _strength(&"rallied")
	if on <= 0.02:
		return
	var c := color_of(&"rallied")
	for i in 2:
		var from := _t * 1.9 + PI * i
		for j in 26:
			var a := from + j * 0.06
			var p := Vector2(cos(a), sin(a) * SQUASH) * 16.0
			draw_rect(Rect2(p.round(), Vector2(2 if j > 14 else 1, 1)), Color(c.lightened(0.4 * j / 26.0), on * float(j) / 26.0))


## The ring at his feet that runs out while his next blow is a stronger one.
func _draw_wait() -> void:
	var on := _strength(&"vengeance")
	if on <= 0.02:
		return
	var c := color_of(&"vengeance")
	var left := clampf(knight.boons.time_left(_ids[&"vengeance"]) / 4.0, 0.0, 1.0)
	for j in 64:
		var a := -PI / 2.0 + TAU * j / 64.0
		var p := (Vector2(cos(a), sin(a) * SQUASH) * 13.0).round()
		var lit := j / 64.0 <= left
		draw_rect(Rect2(p, Vector2(1, 1) if not lit else Vector2(2, 1)), Color(c.lightened(0.25) if lit else Color(0.1, 0.07, 0.05), on * (0.9 if lit else 0.35)))


## Short marks that stand round his feet like stakes: he isn't to be moved.
func _draw_firm() -> void:
	var on := _strength(&"firm")
	if on <= 0.02:
		return
	var c := color_of(&"firm")
	for i in 10:
		var a := TAU * i / 10.0 + _t * 0.35
		var p := Vector2(cos(a), sin(a) * SQUASH) * 15.0
		var high := 3 + int(3.0 * (0.5 + 0.5 * sin(_t * 2.2 + i * 1.9)))
		for y in high:
			draw_rect(Rect2((p - Vector2(0, y)).round(), Vector2.ONE), Color(c.lightened(0.3 * y / high), on * (0.9 - 0.5 * y / high)))
		draw_rect(Rect2((p + Vector2(-1, 1)).round(), Vector2(3, 1)), Color(c.darkened(0.4), on * 0.6))


## The ward: a thin shell of light round him, fainter as it is used up; where it was struck it flashes.
func _draw_ward() -> void:
	var on := _strength(&"ward")
	if on <= 0.02:
		return
	var c := color_of(&"ward")
	var left := clampf(knight._barrier / 30.0, 0.3, 1.0) if not knight.remote else 0.8
	for j in 110:
		var a := TAU * j / 110.0
		var p := (Vector2(cos(a) * 13.0, sin(a) * 18.0) + Vector2(0, -13)).round()
		var wave := 0.45 + 0.55 * sin(a * 3.0 + _t * 3.0)
		_front.draw_rect(Rect2(p, Vector2.ONE), Color(c.lightened(0.5 * _hurt), on * left * (0.35 + 0.5 * wave + 0.5 * _hurt)))
	for j in 5:
		var a := _t * 1.1 + TAU * j / 5.0
		_front.draw_rect(Rect2((Vector2(cos(a) * 11.0, sin(a * 1.3) * 14.0) + Vector2(0, -13)).round(), Vector2(1, 2)), Color(Color.WHITE, 0.6 * on * left))


## The glow on the ground, and tongues of light that rise round him, higher and lower like a fire's.
func _draw_light() -> void:
	var on := _strength(&"rallied")
	if on <= 0.02:
		return
	if _soft == null:
		var g := Gradient.new()
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.35), Color(1, 1, 1, 0)])
		g.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
		_soft = GradientTexture2D.new()
		_soft.gradient = g
		_soft.fill = GradientTexture2D.FILL_RADIAL
		_soft.fill_from = Vector2(0.5, 0.5)
		_soft.fill_to = Vector2(1.0, 0.5)
		_soft.width = 64
		_soft.height = 64
	var c := color_of(&"rallied")
	var beat := 0.85 + 0.15 * sin(_t * 4.2)
	_light.draw_texture_rect(_soft, Rect2(-26, -16, 52, 31), false, Color(c, 0.6 * on * beat))
	_light.draw_texture_rect(_soft, Rect2(-19, -36, 38, 44), false, Color(c, 0.3 * on * beat))
	for i in TONGUES:
		var a := TAU * i / TONGUES + sin(i * 7.3) * 0.12
		var foot := Vector2(cos(a), sin(a) * SQUASH) * (14.5 + 1.5 * sin(i * 3.1))
		var wave := 0.5 + 0.5 * sin(_t * (3.4 + (i % 5) * 0.55) + i * 2.4)
		var high := 9.0 + 19.0 * wave
		for y in int(high):
			var k := y / high
			var x := foot.x * (1.0 - 0.16 * k) + sin(_t * 5.0 + i + y * 0.35) * 0.9 * k
			_light.draw_rect(Rect2(Vector2(x, foot.y - y).round(), Vector2(2 if k < 0.45 else 1, 1)), Color(c, on * 0.72 * (1.0 - k) * (0.6 + 0.4 * wave)))
