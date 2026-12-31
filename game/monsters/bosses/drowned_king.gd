class_name DrownedKing
extends Giant
## The Drowned King. He comes up out of deep water when somebody stands on his shore, and he fights with the anchor that took him down. He never goes far from the water.
## 1 the anchor: mow and back, a blow that throws up mud, a stomp; the Tide: waves run over the land, one behind the other: dash through them or go round their ends.
## 2 he goes under and comes up beneath you, again and again (`rise_up`: rings on the ground say where), and his people come out of the water.
## 3 the flood: three waves from three sides at once, and black water stands on the ground where he strikes.
## Lightning finds him: he is wet to the bones.

var _under: float = 0.0
var _dives: int = 0


func _ready() -> void:
	super()
	tone = &"water"
	words = "The river keeps what it takes"
	name_color = Color("7fe0c8")
	asleep_sight = 130.0
	opens = {2: &"dive", 3: &"flood"}
	collision_mask = 0


func _land(which: int) -> void:
	var world := get_parent()
	match _move.id:
		&"tide":
			for i in 1 + phase:
				get_tree().create_timer(0.55 * i + 0.01, false).timeout.connect(func() -> void:
					if is_inside_tree() and state != State.DEAD and _player:
						_wave(global_position + global_position.direction_to(_player.global_position) * 30.0, global_position.direction_to(_player.global_position), 54.0, 300.0, &"tide"))
		&"flood":
			for i in 3:
				var way := Vector2.from_angle(_aim.angle() + TAU * i / 3.0)
				var to := _player.global_position if _player else global_position
				_wave(to - way * Vector2(1.0, 0.8) * 170.0, way, 60.0, 330.0, &"flood")
			_shake(3.0)
		&"dive":
			_dives = 2 + (1 if phase == 3 else 0)
			_go_under()
		&"split":
			super(which)
			if phase >= 2:
				GoblinCloud.lay(world, _before(80.0), 28.0, 5.0, 5.0, &"water", self)
			if which == 0 and phase >= 2:
				_guard_up("mire_spearman" if _rng.randf() < 0.6 else "mire_hopper", 4)
		_:
			super(which)


func _wave(at: Vector2, way: Vector2, wide: float, far: float, id: StringName) -> void:
	var harm := 16.0
	for m in data.moves:
		if m.id == id:
			harm = m.damage
	TideWave.go(get_parent(), at, way, wide, far, harm, self)
	GoblinFx.tell(&"wave", [at, way, wide, far])


## Down into the ground as if it were water; rings show where he comes up.
func _go_under() -> void:
	if _player == null or state == State.DEAD:
		return
	_under = 1.25
	GoblinFx.burst(get_parent(), &"water", global_position, 20.0)
	GoblinFx.sound(self, &"wave", global_position, 0.7)
	_spot = _player.global_position + _player.velocity * 0.35
	GoblinFx.sign(get_parent(), _spot, 56.0, 1.25, GoblinFx.tone(&"water"))


func _physics_process(delta: float) -> void:
	super(delta)
	if state == State.DEAD:
		_sprite.visible = rig != null
		return
	if _under > 0.0:
		_under -= delta
		_wait = maxf(_wait, 0.3)
		_attack_cd = maxf(_attack_cd, 0.6)
		_sprite.offset.y = move_toward(_sprite.offset.y, -rig.feet().y + 150.0 if rig else 0.0, delta * 420.0)
		_sprite.self_modulate.a = move_toward(_sprite.self_modulate.a, 0.0, delta * 3.5)
		if _under <= 0.0 and not puppet:
			global_position = _spot
			reset_physics_interpolation()
			_sprite.self_modulate.a = 1.0
			if rig:
				_sprite.offset = -rig.feet()
			_do("wake")
			_gait = 1.9
			_wait = 1.3
			GoblinFx.slam(get_parent(), _spot, 56.0)
			GoblinFx.burst(get_parent(), &"water", _spot, 30.0)
			_shake(5.0)
			for who in Coop.players(get_tree()):
				if _on_ground(who.global_position - _spot).length() < 60.0:
					who.take_hit(26.0, _spot, self)
			_dives -= 1
			if _dives > 0:
				get_tree().create_timer(1.3, false).timeout.connect(func() -> void:
					if is_inside_tree() and state != State.DEAD:
						_go_under())


func receive_hit(hit: DamageCalc.Hit, from: Vector2) -> float:
	if _under > 0.2:
		return 0.0 # (he isn't there)
	return super(hit, from)
