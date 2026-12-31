class_name AncientGrizzly
extends Giant
## The Ancient Grizzly: a hill with trees on it, until it stands up. It guards nothing and serves nobody; this is its valley.
## 1 paws, and all of its weight on both forefeet; it runs over whoever is far away.
## 2 it beats the ground so hard that the earth goes out from it in rings: dash through, or stand in the gap.
## 3 it roars for its own, and where it comes down the ground tears.

func _ready() -> void:
	super()
	tone = &"earth"
	words = "The hill was asleep"
	name_color = Color("e0b070")
	asleep_sight = 92.0
	opens = {2: &"quake", 3: &"roar"}


func _land(which: int) -> void:
	match _move.id:
		&"quake":
			GoblinFx.slam(get_parent(), _before(40.0), 40.0)
			var gap := _rng.randf() * TAU
			TollRing.go(get_parent(), global_position, gap, _move.damage, self, &"earth", false)
			GoblinFx.tell(&"toll", [global_position, gap, &"earth", false])
			_shake(4.0)
		&"rear":
			super(which)
			if phase == 3:
				_rifts(5, _move, 0.6, 0.55, 210.0, 12.0, 2.2)
		_:
			super(which)
