class_name AncientShellback
extends Giant
## The Ancient Shellback: an old shell on a river bank, as big as a house, with moss and a small tree on it.
## 1 it bites, stamps, and spouts water that comes down where you stand.
## 2 it pulls in its head and spins: nothing hurts it then, but afterwards it is dizzy for a long while. That is your time.
## 3 it throws all of itself into the air. Blades slide off the shell; heavy things don't.

func _ready() -> void:
	super()
	tone = &"water"
	words = "The river's oldest stone"
	name_color = Color("a8d8a0")
	asleep_sight = 86.0
	opens = {2: &"spin", 3: &"crash"}


func _land(which: int) -> void:
	super(which)
	if _move == null:
		return
	if _move.id == &"stamp" and phase >= 2 or _move.id == &"crash":
		var gap := _rng.randf() * TAU
		TollRing.go(get_parent(), global_position, gap, 16.0, self, &"water", false)
		GoblinFx.tell(&"toll", [global_position, gap, &"water", false])


func _shut() -> bool:
	return state == State.ATTACK and _move != null and _move.id == &"spin" and (_running or _clock > 0.9)


func defense() -> DamageCalc.Defense:
	var d := super()
	if _shut():
		d.damage_taken -= 0.8
	elif state == State.BROKEN:
		d.damage_taken += 0.45
	return d


func _end_attack() -> void:
	var spun := _move != null and _move.id == &"spin" and _running
	super()
	if spun and not puppet:
		_break_poise()
