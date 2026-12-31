class_name OrcOverlord
extends Giant
## The Orc Overlord, in the middle of his war camp with his arms crossed. He wears the armor of everybody who came before you.
## 1 the axe: mow and back, a blow that splits the earth, a stomp, a rock out of the ground thrown after whoever runs.
## 2 the Drums of War: he roars, and to the beat of the drums rings of fire run outward, two for each beat, while his warriors come running.
## 3 the iron on his chest burns: he whirls across the field leaving fire behind him, and leaps with the axe over his head.
## After the whirl and after the leap he has to breathe: that is your time.

var _fire_in: float = 0.0


func _ready() -> void:
	super()
	tone = &"ember"
	words = "Kneel, or lie"
	name_color = Color("ff7a4a")
	asleep_sight = 120.0
	opens = {2: &"drums", 3: &"whirl"}


func _land(which: int) -> void:
	var world := get_parent()
	match _move.id:
		&"split":
			super(which)
			GoblinFx.rift(world, _before(26.0), _before(_move.reach), &"ember")
			if phase >= 2:
				_rifts(4 if phase == 3 else 2, _move, 0.6, 0.5, 150.0, 11.0, 2.2)
			if phase == 3:
				GoblinCloud.lay(world, _before(70.0), 26.0, 5.0, 8.0, &"ember", self)
		&"drums":
			for i in 3:
				get_tree().create_timer(0.7 * i + 0.01, false).timeout.connect(func() -> void:
					if not is_inside_tree() or state == State.DEAD:
						return
					var gap := _rng.randf() * TAU
					TollRing.go(world, global_position, gap, _move_harm(&"drums"), self, &"ember")
					GoblinFx.tell(&"toll", [global_position, gap, &"ember"])
					GoblinFx.sound(self, &"war_drum", global_position)
					_shake(2.0)
					_guard_up(["orc_warrior", "orc_berserker", "orc_warrior"][i], 4))
		&"pounce":
			super(which)
			_rifts(7, _move, 0.7, 0.5, 130.0, 10.0)
		_:
			super(which)


func _move_harm(id: StringName) -> float:
	for m in data.moves:
		if m.id == id:
			return m.damage
	return 10.0


func _go_on(delta: float) -> void:
	super(delta)
	if puppet or _move == null or _move.kind != MonsterMove.Kind.SPIN:
		return
	_fire_in -= delta
	if _fire_in <= 0.0:
		_fire_in = 0.55
		GoblinCloud.lay(get_parent(), global_position, 24.0, 3.5, 8.0, &"ember", self)
		_shake(1.2)


## Out of breath after his greatest blows.
func _end_attack() -> void:
	var tired := _move != null and _move.id in [&"whirl", &"pounce"]
	super()
	if tired and not puppet and state != State.DEAD:
		_wait = 2.6
		_do("dazed")


func defense() -> DamageCalc.Defense:
	var d := super()
	if _wait > 0.0 and state == State.CHASE and _doing == "dazed":
		d.damage_taken += 0.35
	return d
