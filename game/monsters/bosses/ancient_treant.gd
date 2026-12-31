class_name AncientTreant
extends Giant
## The Ancient Corrupted Treant: a tree among trees until somebody comes close. The sickness of the forest sits in him.
## 1 he swats with arms as long as carts, beats the earth with both fists (his hands stay in the ground: that is your time), and roots come up under your feet.
## 2 he shakes his crown: branches fall everywhere, and out of what falls rootlings get up.
## 3 the Ring of Roots: thorns close in on him from all sides, with one gap: get through it before they are there. His blows run on through the ground in rifts.
## While he kneels the bark over his heart is open.

func _ready() -> void:
	super()
	tone = &"thorn"
	words = "The oldest tree is awake"
	name_color = Color("c98aff")
	asleep_sight = 88.0
	opens = {2: &"shed", 3: &"ring"}


func _land(which: int) -> void:
	var world := get_parent()
	match _move.id:
		&"hammer":
			super(which)
			_rifts(5 if phase == 3 else 3, _move, 0.55, 0.6, 170.0, 11.0, 2.0 if phase < 3 else TAU)
		&"roots":
			_under_all(_move, _move.count, 0.4, 0, func(w: Node, at: Vector2) -> void:
				GoblinFx.fire(w, at, _move_width(&"roots"), &"thorn"))
		&"shed":
			_shake(1.6)
			_under_all(_move, 1, 0.25, 4 + phase, func(w: Node, at: Vector2) -> void:
				GiantFx.fall(w, at, &"branch")
				GoblinFx.tell(&"rain", [at, &"branch"]))
			if which % 2 == 1:
				_guard_up("rootling_wild" if _rng.randf() < 0.7 else "thornling", 5, 60.0, 150.0)
		&"ring":
			var gap := _rng.randf() * TAU
			TollRing.go(world, global_position, gap, _move.damage, self, &"thorn", true)
			GoblinFx.tell(&"toll", [global_position, gap, &"thorn", true])
			_shake(2.5)
		_:
			super(which)


func _move_width(id: StringName) -> float:
	for m in data.moves:
		if m.id == id:
			return m.width
	return 20.0


func defense() -> DamageCalc.Defense:
	var d := super()
	if state == State.ATTACK and _move and _move.id == &"hammer" and _clock > 1.8 and _clock < 3.0:
		d.damage_taken += 0.3
	if state == State.BROKEN:
		d.damage_taken += 0.35
	return d
