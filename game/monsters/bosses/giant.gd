class_name Giant
extends Goblin
## What all the great ones share (docs/factions.md "Giants"): higher than the trees, they wait somewhere for somebody to come (`vigil` -> `wake`), the ground
## knows when they set down a foot, trees break before them (Goblin._be_huge), and they fight in three phases: at two thirds and at one third of their
## health they change, and begin with the blow that belongs to it. Every one of them has its own script with what only it can do.

const GRAVE := preload("res://assets/art/monsters/dead/grave.png")
const KIND := "res://data/monsters/%s.tres"

var phase: int = 1
var tone: StringName = &"grave" ## the color of its power (GoblinFx.TONES)
var words: String = "" ## under its name when it wakes
var name_color := Color("8fd0ff")
var asleep_sight: float = 78.0 ## px: so near one may come
var opens: Dictionary = {} ## phase -> the move it begins with
var steps: StringName = &"giant_step"
var _sleeping: bool = true
var _step_was: int = 0


func _ready() -> void:
	super()
	add_to_group(&"night_light")
	_still = "vigil"
	_do("vigil")
	watch = Vector2(0, 1)
	_face(watch)
	duty = Duty.GUARD


var _glow: PointLight2D ## by night, and only while it is seen


func _process(delta: float) -> void:
	super(delta)
	var clock := get_node_or_null(^"/root/GameClock")
	var dark := float(clock.call(&"darkness")) if clock and rig else 0.0
	if dark < 0.05:
		if _glow:
			_glow.enabled = false
		return
	if _glow == null:
		_glow = PointLight2D.new()
		var g := GradientTexture2D.new()
		g.fill = GradientTexture2D.FILL_RADIAL
		g.fill_from = Vector2(0.5, 0.5)
		g.fill_to = Vector2(0.5, 0.0)
		g.width = 128
		g.height = 128
		var c := Gradient.new()
		c.set_color(0, Color.WHITE)
		c.set_color(1, Color(1, 1, 1, 0))
		g.gradient = c
		_glow.texture = g
		_glow.texture_scale = 4.6
		_glow.color = Color("c8d4f0").lerp(name_color, 0.35)
		_glow.position = Vector2(0, -60)
		add_child(_glow)
	_glow.enabled = true
	var want := 0.0 if state == State.DEAD else (0.5 if _sleeping else 1.15)
	_glow.energy = move_toward(_glow.energy, want * dark, delta * 0.8)


## By night there is a glimmer round it, more once it is awake: nobody can fight what he can't see.
func night_light() -> Vector2:
	return Vector2.ZERO if state == State.DEAD else Vector2(120.0, 0.45) if _sleeping else Vector2(215.0, 0.85)


## It is there whether anybody looks or not: it doesn't look about.
func _go_about() -> void:
	if global_position.distance_to(post) > 9.0:
		_wander(post)
	else:
		_face(watch)
		_idle(3.0)
		if health >= data.max_health:
			_still = "vigil"
			_sleeping = true


func _give_up() -> void:
	super()
	health = data.max_health # (whoever runs away finds it whole again)
	phase = 1
	_raged = false


func _sight() -> float:
	return asleep_sight if _sleeping else super()


func _wake() -> void:
	if not _sleeping:
		super()
		return
	_sleeping = false
	_still = ""
	super()
	_do("wake")
	var long := GoblinMoves.clip(look.stance, "wake").long
	_wait = long
	_attack_cd = long + 0.2
	awaken()
	GoblinFx.tell(&"awake", [net_id])


## What everybody sees as it wakes: moss and dust fall off, it roars, its name.
func awaken() -> void:
	var world := get_parent()
	Bits.of(world).source(&"earth", global_position + Vector2(0, 4), 26.0, 2.2, 0.9)
	Bits.of(world).source(GoblinFx.bits(tone), global_position, 20.0, 2.0, 0.7)
	GoblinFx.sound(self, StringName(data.sounds + "_snarl"), global_position, 0.9)
	var clip := GoblinMoves.clip(look.stance, "wake")
	get_tree().create_timer(float(clip.hits[0]) if not clip.hits.is_empty() else 2.0, false).timeout.connect(func() -> void:
		if is_instance_valid(self) and state != State.DEAD:
			GoblinFx.sound(self, StringName(data.sounds + "_roar"), global_position)
			_shake(4.0)
			var me := get_tree().get_first_node_in_group(&"player") as Player
			if me and me.global_position.distance_to(global_position) < 700.0:
				SeasonCard.announce(get_tree(), data.display_name, words, name_color, null, true))


func _physics_process(delta: float) -> void:
	super(delta)
	if state == State.DEAD:
		return
	var share := health / data.max_health
	var now := 1 if share > 0.66 else 2 if share > 0.33 else 3
	if now > phase and not puppet:
		_change(now)
	phase = maxi(now, phase) if share < 0.999 else 1
	_raged = phase == 3
	_steps()


## A new phase begins with its own blow, at once.
func _change(to: int) -> void:
	for m in data.moves:
		if m.id == opens.get(to, &""):
			_rest[m] = 0.0
			_attack_cd = 0.0
	say(&"goblin_roar")
	GoblinFx.burst(get_parent(), tone, global_position, 90.0)


## The ground knows when it sets down a foot.
func _steps() -> void:
	if _doing not in ["walk", "run"]:
		return
	var c := GoblinMoves.clip(look.stance, _doing)
	var at := int(floorf(_gait / c.long * 2.0))
	if at == _step_was:
		return
	_step_was = at
	GoblinFx.sound(self, steps, global_position)
	var side := Vector2(-_look_way.y, _look_way.x) * (13.0 if at % 2 else -13.0) * Vector2(1.0, 0.6)
	Bits.of(get_parent()).source(&"earth", global_position + side, 7.0, 0.12, 0.6)
	for who in Coop.players(get_tree()):
		var d := who.global_position.distance_to(global_position)
		if d < 260.0:
			who.shake_camera(1.3 * (1.0 - d / 260.0))


func _may() -> bool:
	return true


func _cue() -> void:
	match _move.kind:
		MonsterMove.Kind.STRIKE, MonsterMove.Kind.LINE, MonsterMove.Kind.LEAP:
			GoblinFx.sound(self, &"giant_swing", global_position)
		MonsterMove.Kind.GROUND, MonsterMove.Kind.CLOUD, MonsterMove.Kind.RIFT:
			GoblinFx.sound(self, StringName(data.sounds + "_snarl"), global_position)
		MonsterMove.Kind.CALL:
			GoblinFx.sound(self, StringName(data.sounds + "_roar"), global_position)


func _shake(hard: float) -> void:
	for who in Coop.players(get_tree()):
		if who.global_position.distance_to(global_position) < 380.0:
			who.shake_camera(hard)


## Rifts from its feet: `n` of them all round, or `n` in a fan before it (`fan` rad wide).
func _rifts(n: int, m: MonsterMove, late: float, share: float, long: float, wide: float, fan: float = TAU, turned: float = 0.0) -> void:
	var one := m.duplicate() as MonsterMove
	one.late = late
	one.damage *= share
	one.reach = long
	one.width = wide
	one.tone = tone
	for i in n:
		var a := TAU * (i + 0.5) / n + turned if fan >= TAU else _aim.angle() + fan * ((i + 0.5) / n - 0.5)
		_rift(one, Vector2.from_angle(a), 0.0)


## One of its people comes up beside it (never more than `most` of them at a time).
func _guard_up(who: String, most: int = 5, near_: float = 70.0, far_: float = 130.0) -> Goblin:
	var spawner := get_tree().get_first_node_in_group(&"monster_spawner") as MonsterSpawner
	if spawner == null or _called().size() >= most:
		return null
	for n in 12:
		var at := global_position + Vector2.from_angle(_rng.randf() * TAU) * Vector2(1.0, 0.7) * _rng.randf_range(near_, far_)
		if spawner.is_free(at):
			var g := spawner.spawn(load(KIND % who) as MonsterData, at) as Goblin
			g.band = band
			g.home = home
			g.set_meta(&"risen", true)
			g.set_meta(&"called_by", get_instance_id())
			g.provoke()
			g.come_up()
			GoblinFx.burst(get_parent(), tone, at, 6.0)
			return g
	return null


## Something comes down (or up) where everybody stands, one after the other: a sign on the ground first, then `then` (at). `wild`: this many more anywhere round them.
func _under_all(m: MonsterMove, count: int, apart: float, wild: int, then: Callable) -> void:
	for who in Coop.players(get_tree()):
		if who.global_position.distance_to(global_position) > 460.0 or who.is_knocked_out():
			continue
		for i in count + wild:
			get_tree().create_timer(0.01 + apart * i, false).timeout.connect(func() -> void:
				if not is_instance_valid(who) or not is_inside_tree() or state == State.DEAD:
					return
				var at := who.global_position + (Vector2.ZERO if i == 0 else who.velocity * 0.4 + Vector2(randf_range(-16, 16), randf_range(-10, 10)))
				if i >= count:
					at = who.global_position + Vector2.from_angle(randf() * TAU) * Vector2(1.0, 0.65) * randf_range(40.0, 150.0)
				_one_lands(m, at, then))


func _one_lands(m: MonsterMove, at: Vector2, then: Callable) -> void:
	var world := get_parent()
	GoblinFx.sign(world, at, m.width, m.late, GoblinFx.tone(m.tone if m.tone != &"" else tone))
	get_tree().create_timer(m.late, false).timeout.connect(func() -> void:
		if not is_instance_valid(world) or not world.is_inside_tree():
			return
		then.call(world, at)
		for p in Coop.players(world.get_tree()):
			if _on_ground(p.global_position - at).length() < m.width + 3.0 and not p.is_knocked_out():
				p.take_hit(m.damage, at, self if is_instance_valid(self) else null))


func _die() -> void:
	if state == State.DEAD:
		return
	for g in _called():
		g._die()
	if CameraZoom.giant == self:
		CameraZoom.giant = null
	super()
	_face(Vector2(0, 1))
	_shake(3.0)
	Bits.of(get_parent()).source(GoblinFx.bits(tone), global_position, 24.0, 3.6, 0.8)
	fallen.emit(self)


signal fallen(who: Giant)


func _stays() -> float:
	return 6.5
