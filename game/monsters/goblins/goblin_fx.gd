class_name GoblinFx
extends RefCounted
## What is seen and heard of the goblins' blows. The host calls these: they show it here and tell the mates (Coop event `gob`: [what, ...]).

static func _tell(what: StringName, args: Array) -> void:
	if Coop.active() and not Coop.guest():
		Coop.tell(&"gob", [what, args])


## News from the host.
static func heard(world: Node, what: StringName, a: Array) -> void:
	match what:
		&"sign":
			GoblinSign.lay(world, a[0], a[1], a[2], a[3], a[4])
		&"shot":
			GoblinShot.fly(world, a[0], a[1], a[2], a[3], 0.0, null)
		&"slam":
			_slam(world, a[0], a[1])
		&"fire":
			_fire(world, a[0], a[1])
		&"crack":
			_crack(world, a[0], a[1])
		&"mend":
			_mend(world, a[0])
		&"rise":
			_rise(world, a[0])
		&"spark":
			ImpactFx.spawn(world, a[0], a[1], &"blunt", 0.5)


static func sign(world: Node, at: Vector2, r: float, seconds: float, tone: Color, toward: Vector2 = Vector2.INF) -> void:
	GoblinSign.lay(world, at, r, seconds, tone, toward)
	_tell(&"sign", [at, r, seconds, tone, toward])


static func shot(world: Node, from: Vector2, dir: Vector2, sort: StringName, fast: float, harm: float, who: Monster) -> void:
	GoblinShot.fly(world, from, dir, sort, fast, harm, who)
	_tell(&"shot", [from, dir, sort, fast])


## A heavy blow on the ground.
static func slam(world: Node, at: Vector2, r: float) -> void:
	_slam(world, at, r)
	_tell(&"slam", [at, r])


static func _slam(world: Node, at: Vector2, r: float) -> void:
	ShockwaveEffect.spawn(world, at, r)
	Bits.of(world).burst(&"earth", at, 2.0, Vector2.ZERO, clampf(r / 34.0, 0.6, 1.4))
	sound(world, &"club_slam", at, clampf(38.0 / r, 0.8, 1.2))


static func fire(world: Node, at: Vector2, r: float) -> void:
	_fire(world, at, r)
	_tell(&"fire", [at, r])


static func _fire(world: Node, at: Vector2, r: float) -> void:
	var bits := Bits.of(world)
	bits.burst(&"poison", at, 4.0, Vector2.ZERO, 1.0)
	bits.source(&"poison", at, r * 0.7, 0.5, 0.9)
	sound(world, &"goblin_fire", at)


## The ground splits along a line.
static func crack(world: Node, from: Vector2, to: Vector2) -> void:
	_crack(world, from, to)
	_tell(&"crack", [from, to])


static func _crack(world: Node, from: Vector2, to: Vector2) -> void:
	var bits := Bits.of(world)
	var n := maxi(int(from.distance_to(to) / 14.0), 2)
	for i in n:
		bits.source(&"earth", from.lerp(to, (i + 0.5) / n), 6.0, 0.18, 0.8, 0.025 * i)
	sound(world, &"club_slam", from, 1.1)


static func mend(world: Node, at: Vector2) -> void:
	_mend(world, at)
	_tell(&"mend", [at])


static func _mend(world: Node, at: Vector2) -> void:
	Bits.of(world).source(&"nature", at, 8.0, 0.8, 0.8)
	sound(world, &"goblin_mend", at)


static func rise(world: Node, at: Vector2) -> void:
	_rise(world, at)
	_tell(&"rise", [at])


static func _rise(world: Node, at: Vector2) -> void:
	Bits.of(world).source(&"poison", at, 9.0, 0.7, 1.0)
	sound(world, &"goblin_mend", at, 0.7)


## His shield took it.
static func spark(world: Node, at: Vector2, dir: Vector2) -> void:
	ImpactFx.spawn(world, at, dir, &"blunt", 0.5)
	sound(world, &"shield_block", at, 1.25)
	_tell(&"spark", [at, dir])


static func sound(by: Node, id: StringName, at: Vector2, pitch: float = 1.0) -> void:
	var path := "res://assets/audio/sfx/%s.tres" % id
	if not ResourceLoader.exists(path):
		return
	var tree := by.get_tree()
	var a := AudioStreamPlayer2D.new()
	a.stream = load(path)
	a.bus = &"SFX"
	a.pitch_scale = pitch
	a.max_distance = 420.0
	a.finished.connect(a.queue_free)
	(tree.get_first_node_in_group(&"farm_land").get_parent() if tree.get_first_node_in_group(&"farm_land") else tree.current_scene).add_child(a)
	a.global_position = at
	a.play()
