class_name MountCall
extends Node2D
## He calls a mount and it is there (docs/mounts.md "Calling"). H: the one he rode last. H held: MountWheel, any of them.
##
## On foot: two fingers to his mouth, a whistle, and glowing prints of its feet run in to him in a narrowing curve (hooves or paws, in its own color, MountData.glow);
## where they end it rises out of the light under him (Mount.appear) and he is in the saddle: CAST seconds and a little. A blow breaks it off. In the saddle: no
## waiting, the new one rises under him while the old one goes, and they run on as fast as before (Stable.bring).
## This node is what is seen of it: on the ground, under everybody. `go` is the whole of it for this player; `show_for` the looks for another hunter in co-op.

const CAST := 0.46
const AGAIN := 0.45 ## s between two of them
const PRINTS := 17
const FAR := 104.0
const SQUASH := 0.58
const HOOF := ["..###..", ".#####.", ".##.##.", ".##.##.", ".##.##.", ".##.##.", "......."]
const PAW := ["..#.#..", "#.#.#.#", "#.....#", "..###..", ".#####.", ".#####.", "......."]

static var _last: int = -99999

var knight: Player
var data: MountData
var quick: bool = false ## in the saddle: only the burst
var _t: float = 0.0
var _came: bool = false
var _off: bool = false ## broken off
var _turn: float = 1.0
var _start: float = 0.0
var _health: float = 0.0
var _mine: bool = false
var _fade: float = 1.0
var _shapes: Array = [] ## the print turned eight ways


## This player calls `id` (&"": the last one). True when something comes of it.
static func go(p: Player, id: StringName = &"") -> bool:
	var stable := Stable.of(p.get_tree())
	if stable == null or p.beckoning or p.is_knocked_out():
		return false
	var tap := id == &""
	if tap:
		id = stable.called
	if p.mount and p.mount.data.id == id:
		if tap and not p.mount.is_airborne(): # the same key sends it home
			var it := p.mount
			if it.set_down():
				it.vanish(true)
				_burst(p.get_parent(), it.global_position, it.data.glow, 0.6)
				p.play_sound(it.data.rest_sound)
			return true
		return false
	var why := why_not(p, id)
	if why != "":
		if why != "-":
			SpeechBubble.say(p, why, 40.0, 1.5)
		return false
	if Engine.get_physics_frames() - _last < AGAIN * Engine.physics_ticks_per_second:
		return false
	_last = Engine.get_physics_frames()
	if p.mount:
		Coop.tell(&"mount_comes", [id, p.global_position])
		stable.bring(p, id)
		_at(p, id, true)
		return true
	p.set_combat_stance(false, false)
	p.beckoning = true
	p.velocity = Vector2.ZERO
	p.play_sound(&"whistle")
	_whistle_pose(p)
	Coop.tell(&"mount_called", [id, p.global_position])
	var c := _at(p, id, false)
	c._mine = true
	return true


## What keeps it from coming here, in his words; "-" when there is nothing to say; "" when it can.
static func why_not(p: Player, id: StringName) -> String:
	var kind := Stable.kind(id)
	if KnightDuels.fights(p):
		return "Not in a duel."
	if p.in_boat():
		return "Not in the boat."
	if p.on_boards:
		return "Not up here."
	if p.mount and p.mount.is_airborne():
		return "Not up here." if p.mount.data.flies else "-"
	if p.is_resting() or p.fishing_lock or p.is_using() or p.is_dashing():
		return "-"
	if not kind.swims and p.wading and p.wading.depth_at(p.global_position) > (Wading.WADING if kind.flies else Wading.DRY):
		return "Not in the water."
	var home := p.get_tree().get_first_node_in_group(&"home") as Home
	if home and (home.is_indoor(Home.tile_at(p.global_position)) or home.wall_at(Home.tile_at(p.global_position)) == &"door"):
		return "Not in here."
	return ""


## The looks alone (co-op).
static func show_for(p: Player, id: StringName, in_saddle: bool) -> void:
	if not in_saddle:
		Sfx.play(p, &"whistle", p.global_position, 0.0, 1.0, 500.0)
	_at(p, id, in_saddle)


static func _at(p: Player, id: StringName, in_saddle: bool) -> MountCall:
	var c := MountCall.new()
	c.knight = p
	c.data = Stable.kind(id)
	c.quick = in_saddle
	c.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var low := p.get_tree().get_first_node_in_group(&"farm_land") as Node
	var under := low.get_parent() if low else p.get_parent()
	under.add_child(c)
	if low:
		under.move_child(c, low.get_index() + 1)
	c.global_position = p.global_position.round()
	return c


## Hand at his mouth.
static func _whistle_pose(p: Player) -> void:
	var clip := StringName("fidget_scratch_%s" % p.facing)
	if p.can_play(clip):
		p.sprite.play(clip)
		p.sprite.frame = 2
		p.sprite.speed_scale = 0.7


func _ready() -> void:
	_turn = -1.0 if randf() < 0.5 else 1.0
	_start = randf() * TAU
	_health = knight.health
	var rows: Array = HOOF if data.hooves else PAW
	for w in 8:
		var way := PackedVector2Array()
		for y in range(-4, 5):
			for x in range(-4, 5):
				var full := 0
				for n in 25: # (how much of the turned print lies in this pixel)
					var from := ((Vector2(x, y) + Vector2(n % 5 - 2, n / 5 - 2) * 0.2).rotated(-(w * TAU / 8.0 + PI / 2.0))).round() + Vector2(3, 3)
					full += 1 if from.x >= 0 and from.y >= 0 and from.x < 7 and from.y < 7 and rows[int(from.y)][int(from.x)] == "#" else 0
				if full >= 12:
					way.append(Vector2(x, y))
		_shapes.append(way)
	if quick:
		_come()


func _process(delta: float) -> void:
	_t += delta
	if not is_instance_valid(knight) or not knight.is_inside_tree():
		queue_free()
		return
	if not quick and not _came and not _off:
		if knight.is_knocked_out() or knight.health < _health - 0.01 or (_mine and not knight.beckoning):
			_off = true
			_stop()
		else:
			_health = knight.health
			_run_in(delta)
			if _t >= CAST:
				_come()
	if _off:
		_fade -= delta * 4.0
	if _t > CAST + 0.9 or _fade <= 0.0:
		queue_free()
	queue_redraw()


func _stop() -> void:
	if _mine:
		knight.beckoning = false
		knight.sprite.speed_scale = 1.0


func _exit_tree() -> void:
	if _mine and not _came and is_instance_valid(knight):
		knight.beckoning = false


## It is there.
func _come() -> void:
	_came = true
	if _mine:
		_stop()
		var why := why_not(knight, data.id)
		if why != "":
			_off = true
			return
		Coop.tell(&"mount_comes", [data.id, knight.global_position])
		Stable.of(get_tree()).bring(knight, data.id)
	knight.play_sound(data.call_sound)
	if not knight.remote:
		knight.play_sound(&"dash_whoosh")
		knight.shake_camera(1.2)
	knight._kick_dust(10 if quick else 14, 0.55)
	_burst(knight.get_parent(), knight.global_position, data.glow, 0.8 if quick else 1.0)


## Where print `i` lies, from him: a curve that narrows.
func _spot(i: float) -> Vector2:
	var k := i / (PRINTS - 1.0)
	var far := lerpf(FAR, 9.0, pow(k, 0.85))
	var a := _start + _turn * k * 3.9
	return Vector2(cos(a), sin(a) * SQUASH) * far


func _run_in(delta: float) -> void:
	var b := Bits.of(knight)
	var at := global_position + _spot(clampf(_t / CAST, 0.0, 1.0) * (PRINTS - 1))
	var way := (_spot(clampf(_t / CAST, 0.0, 1.0) * (PRINTS - 1) + 0.5) + global_position - at).normalized()
	if randf() < delta * 60.0:
		_mote(b, at + Vector2(randf_range(-3, 3), randf_range(-2, 2)), randf_range(0.0, 9.0), data.glow, way * 26.0, randf_range(8.0, 26.0), 0.5)
	if randf() < delta * 40.0:
		var d := b.add(Bits.Kind.PUFF, at, 1.0, 0.45, 2.0, &"dust", 0.6)
		d.v = -way * 14.0
		d.vz = 8.0


static func _tones(c: Color) -> Array:
	return [Color(1, 1, 0.95, 0.0), Color(c.lerp(Color.WHITE, 0.65), 1.0), c, Color(c.darkened(0.35), 0.0)]


static func _mote(b: Bits, at: Vector2, z: float, c: Color, v: Vector2, vz: float, life: float) -> Bits.Bit:
	var m := b.add(Bits.Kind.DOT, at, z, life, 1.0, &"gold", 0.0)
	m.tones = _tones(c)
	m.v = v
	m.vz = vz
	m.sway = 1.5
	return m


## Light that breaks loose round it: motes that fly out and go up, bows of wind that close in.
static func _burst(where: Node, at: Vector2, c: Color, p: float) -> void:
	var b := Bits.of(where)
	for i in int(26 * p):
		var a := TAU * i / (26.0 * p) + randf_range(-0.1, 0.1)
		var to := Vector2(cos(a), sin(a) * SQUASH)
		var m := _mote(b, at + to * randf_range(5.0, 15.0), randf_range(0.0, 10.0), c, to * randf_range(24.0, 78.0), randf_range(14.0, 62.0), randf_range(0.4, 0.85))
		m.drag = 3.0
		m.g = 46.0
	for i in int(5 * p):
		var s := b.swirl(at, 3.0 + i * 5.0, 22.0 - i * 1.5, 9.0 if i % 2 == 0 else 7.5, 14.0, 0.42 + 0.05 * i, 12.0, &"gust")
		s.tones = _tones(c)


func _draw() -> void:
	var c := data.glow
	var gone := _t if quick else _t - CAST
	if not quick:
		for i in PRINTS:
			var born := CAST * i / float(PRINTS)
			var age := _t - born
			if age < 0.0:
				break
			var a := _fade * (exp(-age * 7.0) + 0.62 * clampf(1.0 - (age - 0.18) / 0.5, 0.0, 1.0))
			if a <= 0.02:
				continue
			var at := _spot(i)
			var way := _spot(i + 0.3) - at
			at += way.normalized().orthogonal() * (3.0 if i % 2 == 0 else -3.0)
			at = at.round()
			var shape: PackedVector2Array = _shapes[posmod(roundi(way.angle() / (TAU / 8.0)), 8)]
			var ink := c.lerp(Color.WHITE, 0.7 * exp(-age * 11.0))
			for px in shape:
				draw_rect(Rect2(at + px + Vector2(0, 1), Vector2.ONE), Color(0.05, 0.03, 0.02, 0.3 * clampf(a, 0.0, 1.0)))
			for px in shape:
				draw_rect(Rect2(at + px, Vector2.ONE), Color(ink, clampf(a, 0.0, 1.0)))
	if gone >= 0.0 and not _off: # a ring runs out, a second one stays a moment
		_ring(lerpf(8.0, 40.0, 1.0 - pow(1.0 - clampf(gone / 0.5, 0.0, 1.0), 3.0)), c, 0.9 * (1.0 - clampf(gone / 0.5, 0.0, 1.0)), 0.0)
		_ring(19.0, c, 0.75 * clampf(gone / 0.06, 0.0, 1.0) * (1.0 - smoothstep(0.2, 0.75, gone)), gone * 2.4)


## Of single pixels, in strokes that turn.
func _ring(far: float, c: Color, a: float, turn: float) -> void:
	if a <= 0.02:
		return
	var many := int(far * 5.0)
	var last := Vector2.INF
	for i in many:
		var k := float(i) / many
		var stroke := fposmod(k * 6.0 + turn, 1.0)
		var at := (Vector2(cos(k * TAU), sin(k * TAU) * SQUASH) * far).round()
		if at == last:
			continue
		last = at
		draw_rect(Rect2(at, Vector2.ONE), Color(c.lerp(Color.WHITE, 0.4 * stroke), a * (0.3 + 0.7 * stroke)))
