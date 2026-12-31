class_name SpiderEgg
extends Goblin
## A Broodmother's egg: it can be broken. If nobody does, it opens, and three spiderlings come out.

const OPENS := 6.5

var _ripe: float = 0.0


func _think() -> void:
	_ripe += get_physics_process_delta_time()
	velocity = Vector2.ZERO
	if _ripe < OPENS or puppet:
		return
	var spawner := get_tree().get_first_node_in_group(&"monster_spawner") as MonsterSpawner
	for i in 3:
		var at := global_position + Vector2.from_angle(TAU * i / 3.0 + 0.4) * Vector2(16, 10)
		if spawner and spawner.is_free(at):
			var g := spawner.spawn(load("res://data/monsters/spiderling.tres") as MonsterData, at) as Goblin
			g.band = band
			g.home = home
			g.set_meta(&"risen", true)
			g.set_meta(&"called_by", get_meta(&"called_by", 0))
			g.provoke()
	_die()


func _chase_way(_delta: float) -> Vector2:
	return Vector2.ZERO


func _face(_dir: Vector2) -> void:
	pass
