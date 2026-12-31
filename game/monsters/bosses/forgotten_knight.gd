class_name ForgottenKnight
extends Giant
## The Forgotten Knight, as high as an oak (docs/factions.md). He stands in the old graveyard with both hands on his sword, grown over, and one takes him for
## a statue until one comes near. Three phases:
## 1 the sword: mow and back, the great blow (`fell`: after it the sword is stuck, and he stands open), a stomp, a long thrust, graves that break up under your feet.
## 2 the Last Toll. A cracked church bell hangs over him in the air; three times he drives the sword down and it answers with a ring of cold light that runs
##   outward over the ground, with one gap in it: stand in the gap, or dash through it. Out of each toll one of his guard gets up.
## 3 the cold fire leaves the crack in his breast and runs along the sword: his great blow splits into three, and he leaps (`judge`).

var _cold_in: float = 0.0


func _ready() -> void:
	super()
	words = "He still stands guard"
	opens = {2: &"toll", 3: &"judge"}


func _physics_process(delta: float) -> void:
	super(delta)
	if state != State.DEAD and phase == 3 and visible:
		_cold_in -= delta
		if _cold_in <= 0.0 and rig:
			_cold_in = 0.05
			var on := rig.hand.lerp(rig.tip, randf())
			Bits.of(get_parent()).puff(&"frost", global_position + Vector2(on.x, 0.0), maxf(-on.y - _sprite.position.y, 2.0), Vector2(0, -0.4), 0.6)


func _land(which: int) -> void:
	var world := get_parent()
	match _move.id:
		&"toll":
			var gap := _rng.randf() * TAU
			if _player: # the gap is never on the far side of him
				gap = ((_player.global_position - global_position) * Vector2(1.0, 1.0 / 0.6)).angle() + _rng.randf_range(0.7, 1.5) * (1.0 if _rng.randf() < 0.5 else -1.0)
			TollRing.go(world, global_position, gap, _move.damage, self)
			GoblinFx.tell(&"toll", [global_position, gap])
			_shake(3.0)
			_guard_up("skeleton_knight" if which == 2 and phase == 3 else "skeleton_archer" if which == 1 else "skeleton")
		&"fell":
			super(which)
			GoblinFx.rift(world, _before(26.0), _before(_move.reach), &"grave")
			if phase == 3: # the cold runs out of the crack to both sides as well
				_rifts(2, _move, 0.55, 0.6, _move.reach, 12.0, 2.4)
		&"judge":
			super(which)
			_rifts(6, _move, 0.8, 0.5, 150.0, 9.0)
		&"graves":
			_under_all(_move, _move.count, 0.42, 2 if phase == 3 else 0, func(w: Node, at: Vector2) -> void:
				stone(w, at)
				GoblinFx.tell(&"stone", [at]))
		_:
			super(which)


## A gravestone comes up, stands crooked for some seconds, sinks again. Everybody sees it for himself.
static func stone(world: Node, at: Vector2) -> void:
	var s := Sprite2D.new()
	s.texture = GRAVE
	s.centered = false
	s.offset = Vector2(-GRAVE.get_width() / 2.0, -GRAVE.get_height() + 3.0)
	s.region_enabled = true
	s.region_rect = Rect2(0, 0, GRAVE.get_width(), 1)
	s.position = at
	s.flip_h = int(at.x) % 2 == 0
	s.rotation = deg_to_rad(float(int(at.x + at.y) % 13) - 6.0)
	world.add_child(s)
	Bits.of(world).burst(&"earth", at, 4.0, Vector2.ZERO, 0.9)
	Bits.of(world).source(&"frost", at, 10.0, 0.5, 0.6)
	GoblinFx.sound(world, &"rock_break", at, 0.8)
	var h := float(GRAVE.get_height())
	var show_ := func(k: float) -> void:
		s.region_rect.size.y = maxf(roundf(h * k), 1.0)
		s.offset.y = -s.region_rect.size.y + 3.0
	var t := s.create_tween()
	t.tween_method(show_, 0.0, 1.0, 0.13).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(3.2)
	t.tween_method(show_, 1.0, 0.0, 0.7)
	t.tween_callback(s.queue_free)


## After the great blow his sword is in the ground, and he is open: whoever uses that is paid for it.
func defense() -> DamageCalc.Defense:
	var d := super()
	if state == State.ATTACK and _move and _move.id == &"fell" and _clock > 1.7 and _clock < 3.5:
		d.damage_taken += 0.35
	return d
