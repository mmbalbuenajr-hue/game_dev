class_name WeaponArt
extends SkillFx
## A skill with a mind of its own (docs/arts.md): what happens, who is hit and how it looks, in one place, on every PC; only the PC whose hunter it is deals harm and moves him.
## Every number it works with has a name (AttackData.numbers) and is asked for with `n`: what he has learnt is added there (Player.skill_mods), so the skill tree needs
## no line in here. Each weapon has a file of its own (DaggerArts ...) with one method for each art, called like it.

var _slits: Array[Dictionary] = [] ## {"at", "way", "long", "t", "life", "wide"}
var _lines: Array[Dictionary] = [] ## {"from", "to", "t", "life"}
var _extra: float = 0.0 ## what a boon adds to all it does
var _hidden: bool = false


static func begin_art(p: Player, a: AttackData) -> WeaponArt:
	var it: WeaponArt = (load("res://game/combat/arts/%s_arts.gd" % a.art.get_slice("/", 0)) as GDScript).new()
	it.begin(p, a)
	return it


## A number of this skill, with all he has learnt about it.
func n(key: String, otherwise: float = 0.0) -> float:
	return number(knight, attack, key, otherwise)


static func number(who: Player, a: AttackData, key: String, otherwise: float = 0.0) -> float:
	var learnt: Dictionary = who.skill_mods.get(StringName(a.id), {})
	return float(a.numbers.get(key, otherwise)) + float(learnt.get(key, 0.0))


func _begin() -> void:
	name = "WeaponArt"
	z_index = 2
	add_to_group(&"weapon_art")
	if _deals and attack.damage_scale > 0.0:
		for b in knight.boons.active(): # the one blow that counts is this
			if b.stats.has(&"next_blow") and attack.hit_frames.is_empty():
				_extra += float(b.stats[&"next_blow"])
				knight.boons.remove(b.id)
	call(attack.art.get_slice("/", 1))


func tone() -> Color:
	return Elements.color(element) if element != &"" else Color("c9d6ea")


# ---------------------------------------------------------------- who and where

func foes_near(at: Vector2, far: float) -> Array[Monster]:
	var out: Array[Monster] = []
	for node in AttackResolver.foes(get_tree()):
		var m := node as Monster
		if m and m.state != Monster.State.DEAD and ((m.global_position - at) * Vector2(1, 1.25)).length() <= far + m.data.body_radius:
			out.append(m)
	out.sort_custom(func(a: Monster, b: Monster) -> bool: return a.global_position.distance_squared_to(at) < b.global_position.distance_squared_to(at))
	return out


## A free spot next to `m` on the side of `way`, or Vector2.INF.
func beside(m: Monster, way: Vector2, room: float = 9.0) -> Vector2:
	for turn_: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.7, -1.7, 2.5]:
		var w := way.rotated(turn_)
		var at := m.global_position + Vector2(w.x, w.y * 0.75) * (m.data.body_radius + room)
		if knight.has_room(at):
			return at
	return Vector2.INF


func put_him(at: Vector2) -> void:
	if _deals:
		knight.global_position = at
		knight.velocity = Vector2.ZERO
		knight.reset_physics_interpolation()


func face(way: Vector2) -> void:
	if way.length() > 0.1:
		knight._attack_aim = way.normalized()
		knight.facing = Player.facing_from(way)
		var clip := StringName("%s_%s" % [attack.animation, knight.facing])
		if knight.current_attack() == attack and knight.sprite.animation != clip:
			var f := knight.sprite.frame
			var k := knight.sprite.frame_progress
			knight.sprite.play(clip)
			knight.sprite.set_frame_and_progress(f, k)


func untouched(seconds: float) -> void:
	knight._invulnerable = maxf(knight._invulnerable, seconds)


## Nobody sees him for a moment (he is between two places, or a Double stands for him).
func hide_him(on: bool) -> void:
	if on == _hidden:
		return
	_hidden = on
	knight.modulate.a = 0.0 if on else 1.0


func _exit_tree() -> void:
	if is_instance_valid(knight):
		hide_him(false)


## This skill's harm on `m`, `share` x; the sparks belong to it.
func deal(m: Monster, share: float = 1.0, from: Vector2 = Vector2.INF, again: bool = false) -> float:
	if not _deals or not is_instance_valid(m) or m.state == Monster.State.DEAD:
		return 0.0
	var at := knight.global_position if from == Vector2.INF else from
	var h := AttackResolver.hit(m, attack, _weapon, knight, at, knight.equipment.total(&"offense"), knight.equipment.total(&"precision"), null, {"told": [share * (1.0 + _extra), again]})
	ImpactFx.spawn(get_parent(), m.hurt_box().get_center(), (m.global_position - at).normalized(), &"slash", 1.2)
	return h.health_damage


# ---------------------------------------------------------------- what is seen

## A thin white cut through `at` (px by px, closing from behind).
func slit(at: Vector2, way: Vector2, long: float = 15.0, life: float = 0.26, wide: float = 1.7) -> void:
	_slits.append({"at": at, "way": way.normalized(), "long": long, "t": 0.0, "life": life, "wide": wide})
	queue_redraw()


## Where something has gone through the air too fast to see.
func streak(from: Vector2, to: Vector2, life: float = 0.22) -> void:
	_lines.append({"from": from, "to": to, "t": 0.0, "life": life})
	queue_redraw()


func ghost(at: Vector2, seconds: float = 0.3, tint: Color = Color(0.25, 0.16, 0.4, 0.75)) -> Double:
	var d := Double.make(knight, false, tint)
	d.global_position = at
	d.go(seconds)
	return d


func smoke(at: Vector2, many: int, wide: float, up: float = 10.0) -> void:
	for i in many:
		var w := Vector2.from_angle(TAU * (i + _rng.randf()) / many)
		var b := fx()._flung(fx().add(Bits.Kind.PUFF, at + Vector2(w.x, w.y * 0.6) * wide * 0.25, _rng.randf_range(1.0, up), _rng.randf_range(0.45, 0.9), _rng.randf_range(1.0, 1.9), &"shade", 0.9), w, 0.4, wide * 0.5, wide * 1.6, 4.0, 16.0, 0.0, 3.0)
		b.lands = 0


func _process(delta: float) -> void:
	super(delta)
	if _slits.is_empty() and _lines.is_empty():
		return
	for list: Array[Dictionary] in [_slits, _lines]:
		for s in list.duplicate():
			s["t"] = float(s["t"]) + delta
			if s["t"] >= s["life"]:
				list.erase(s)
	queue_redraw()


func _draw() -> void:
	var c := tone()
	for s in _lines:
		_draw_streak(s["from"] - global_position, s["to"] - global_position, float(s["t"]) / float(s["life"]), c)
	for s in _slits:
		var k := float(s["t"]) / float(s["life"])
		var at: Vector2 = s["at"] - global_position
		var way: Vector2 = s["way"]
		var side := way.orthogonal()
		var half := int(s["long"])
		for i in range(-half, half + 1):
			var u := i / float(half)
			var on := (u + 1.0) / 2.0
			if on > minf(k * 7.0, 1.0) or on < smoothstep(0.4, 1.0, k):
				continue
			var wide := (1.0 - u * u) * float(s["wide"]) * (1.0 - k * 0.8)
			var p := at + way * i + side * (1.0 - u * u) * 1.5
			for w in range(-int(wide + 0.6), int(wide + 0.6) + 1):
				draw_rect(Rect2((p + side * w).round(), Vector2.ONE), Color(Color.WHITE if w == 0 else c, (1.0 - 0.4 * k) if w == 0 else (0.95 - 0.7 * k)))


func _draw_streak(a: Vector2, b: Vector2, k: float, c: Color) -> void:
	var long := a.distance_to(b)
	if long < 2.0:
		return
	var way := (b - a) / long
	var side := way.orthogonal()
	var d := long * smoothstep(0.1, 1.0, k)
	while d < long:
		var on := d / long
		var p := a + way * d
		draw_rect(Rect2(p.round(), Vector2.ONE), Color(Color.WHITE, (1.0 - k) * (0.35 + 0.65 * on)))
		if on > 0.25:
			draw_rect(Rect2((p + side).round(), Vector2.ONE), Color(c, (1.0 - k) * 0.7 * on))
			if on > 0.6:
				draw_rect(Rect2((p - side).round(), Vector2.ONE), Color(c, (1.0 - k) * 0.5 * on))
		d += 1.0
