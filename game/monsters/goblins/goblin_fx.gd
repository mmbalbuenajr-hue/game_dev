class_name GoblinFx
extends RefCounted
## What is seen and heard of the goblins' blows. The host calls these: they show it here and tell the mates (Coop event `gob`: [what, ...]).

static func tell(what: StringName, args: Array) -> void:
	_tell(what, args)


static func _tell(what: StringName, args: Array) -> void:
	if Coop.active() and not Coop.guest():
		Coop.tell(&"gob", [what, args])


## News from the host.
static func heard(world: Node, what: StringName, a: Array) -> void:
	match what:
		&"sign":
			GoblinSign.lay(world, a[0], a[1], a[2], a[3], a[4])
		&"shot":
			GoblinShot.fly(world, a[0], a[1], a[2], a[3], 0.0, null, a[4])
		&"slam":
			_slam(world, a[0], a[1])
		&"fire":
			_fire(world, a[0], a[1], a[2])
		&"rift":
			_rift(world, a[0], a[1], a[2])
		&"burst":
			_burst(world, a[0], a[1], a[2])
		&"cloud":
			GoblinCloud.show_one(world, a[0], a[1], a[2], a[3])
		&"crack":
			_crack(world, a[0], a[1])
		&"mend":
			_mend(world, a[0])
		&"rise":
			_rise(world, a[0])
		&"toll":
			TollRing.go(world, a[0], a[1], 0.0, null, a[2] if a.size() > 2 else &"grave", a[3] if a.size() > 3 else false)
		&"rain":
			GiantFx.fall(world, a[0], a[1])
		&"wave":
			TideWave.go(world, a[0], a[1], a[2], a[3], 0.0, null)
		&"stone":
			ForgottenKnight.stone(world, a[0])
		&"awake":
			var m := (Coop.me._monsters.get(a[0]) if Coop.me else null) as Giant
			if m:
				m.awaken()
		&"spark":
			ImpactFx.spawn(world, a[0], a[1], &"blunt", 0.5)


static func sign(world: Node, at: Vector2, r: float, seconds: float, tone: Color, toward: Vector2 = Vector2.INF) -> void:
	GoblinSign.lay(world, at, r, seconds, tone, toward)
	_tell(&"sign", [at, r, seconds, tone, toward])


static func shot(world: Node, from: Vector2, dir: Vector2, sort: StringName, fast: float, harm: float, who: Monster, tone_: StringName = &"") -> void:
	GoblinShot.fly(world, from, dir, sort, fast, harm, who, tone_)
	_tell(&"shot", [from, dir, sort, fast, tone_])


## A heavy blow on the ground.
static func slam(world: Node, at: Vector2, r: float) -> void:
	_slam(world, at, r)
	_tell(&"slam", [at, r])


static func _slam(world: Node, at: Vector2, r: float) -> void:
	ShockwaveEffect.spawn(world, at, r)
	Bits.of(world).burst(&"earth", at, 2.0, Vector2.ZERO, clampf(r / 34.0, 0.6, 1.4))
	sound(world, &"club_slam", at, clampf(38.0 / r, 0.8, 1.2))


static func fire(world: Node, at: Vector2, r: float, tone_: StringName = &"") -> void:
	_fire(world, at, r, tone_)
	_tell(&"fire", [at, r, tone_])


## The colors of what the peoples of the forest do: the light on the ground, and which particles (Bits) it is made of.
const TONES := {&"": [Color("ff5a24"), &"poison"], &"ember": [Color("ff5a24"), &"fire"], &"witch": [Color("7ee04a"), &"poison"], &"grave": [Color("6fc8ff"), &"frost"], &"violet": [Color("b070ff"), &"dark"],
	&"venom": [Color("a8d838"), &"poison"], &"thorn": [Color("d8a040"), &"nature"], &"water": [Color("48a8d8"), &"water"], &"blood": [Color("e03838"), &"blood"], &"bone": [Color("e8dcb8"), &"bone"], &"earth": [Color("e0b070"), &"earth"], &"storm": [Color("a0a8ff"), &"lightning"], &"web": [Color("e8e8e0"), &"bone"]}


static func tone(id: StringName) -> Color:
	return TONES.get(id, TONES[&""])[0]


static func bits(id: StringName) -> StringName:
	return TONES.get(id, TONES[&""])[1]


static func burst(world: Node, tone_: StringName, at: Vector2, high: float) -> void:
	_burst(world, tone_, at, high)
	_tell(&"burst", [tone_, at, high])


static func _burst(world: Node, tone_: StringName, at: Vector2, high: float) -> void:
	Bits.of(world).burst(bits(tone_), at, high, Vector2.ZERO, 1.0)


## The ground opens along a line, and what is under it comes up.
static func rift(world: Node, from: Vector2, to: Vector2, tone_: StringName) -> void:
	_rift(world, from, to, tone_)
	_tell(&"rift", [from, to, tone_])


static func _rift(world: Node, from: Vector2, to: Vector2, tone_: StringName) -> void:
	var all := Bits.of(world)
	var n := maxi(int(from.distance_to(to) / 12.0), 2)
	for i in n:
		var at := from.lerp(to, (i + 0.5) / n)
		all.source(bits(tone_), at, 5.0, 0.3, 0.9, 0.02 * i)
		if i % 2 == 0:
			all.source(&"earth", at, 5.0, 0.14, 0.7, 0.02 * i)
	sound(world, &"club_slam", from, 1.2)


static func _fire(world: Node, at: Vector2, r: float, tone_: StringName = &"") -> void:
	var bits_ := Bits.of(world)
	bits_.burst(bits(tone_), at, 4.0, Vector2.ZERO, 1.0)
	bits_.source(bits(tone_), at, r * 0.7, 0.5, 0.9)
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


## He is dead: a short burst of blood the way the blow went, and a few drops that stay on the ground a while. (Everybody sees his own.)
static func blood(world: Node, at: Vector2, way: Vector2, much: float = 1.0, kind: StringName = &"blood") -> void:
	GoblinBlood.spill(world, at, way, much, kind)


static func sound(by: Node, id: StringName, at: Vector2, pitch: float = 1.0) -> void:
	Sfx.play(by, id, at, 0.0, pitch, 420.0)
