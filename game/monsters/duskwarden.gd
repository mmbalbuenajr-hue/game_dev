class_name Duskwarden
extends Monster
## The Long Dusk's boss (docs/seasons.md): a rootling grown for a hundred autumns, woken when enough shrines burn
## (Shrines). Slow, with a crushing blow like any monster's; besides, every few seconds it drives roots out of
## the ground under everyone near (RootBurst: a ring warns, then they come up: walk out of it), and at two thirds
## and one third of its health it calls wisps out of the fog.

const ROOTS_EVERY := Vector2(4.5, 7.0)
const NEAR := 280.0
const WISP := "res://data/monsters/gloom_wisp.tres"

var _roots_in: float = 4.0
var _burst_left: int = 0
var _burst_in: float = 0.0
var _called: int = 0


func _physics_process(delta: float) -> void:
	super(delta)
	if puppet or state in [State.DEAD, State.BROKEN, State.STUNNED] or _anger <= 0.0 and state != State.CHASE and state != State.ATTACK:
		return
	if _burst_left > 0:
		_burst_in -= delta
		if _burst_in <= 0.0:
			_burst_in = 0.45
			_burst_left -= 1
			_drive_roots()
	else:
		_roots_in -= delta
		if _roots_in <= 0.0:
			_roots_in = _rng.randf_range(ROOTS_EVERY.x, ROOTS_EVERY.y)
			_burst_left = 3 if health > data.max_health * 0.5 else 5
			_burst_in = 0.0
	var share := health / data.max_health
	if (share < 0.66 and _called == 0) or (share < 0.33 and _called == 1):
		_called += 1
		_call_wisps()


func _drive_roots() -> void:
	var at := PackedVector2Array()
	for who in Coop.players(get_tree()):
		if who.global_position.distance_to(global_position) < NEAR and not who.is_knocked_out():
			at.append(who.global_position + Vector2(_rng.randf_range(-6, 6), _rng.randf_range(-4, 4)))
	RootBurst.erupt(get_parent(), at)
	Coop.tell(&"roots", [at])


func _call_wisps() -> void:
	var spawner := get_tree().get_first_node_in_group(&"monster_spawner") as MonsterSpawner
	if spawner == null:
		return
	for i in 3:
		var spot := global_position + Vector2.RIGHT.rotated(TAU * i / 3.0 + _rng.randf()) * 70.0
		spawner.spawn(load(WISP) as MonsterData, spot).provoke()
