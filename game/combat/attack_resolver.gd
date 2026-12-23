class_name AttackResolver
extends RefCounted
## Finds what an attack's hit area touches and deals the hits, the same way for every delivery: a
## melee swing (arc / line / circle in front of the attacker), each frame of a multi-hit, a projectile
## that reached a target, an area burst and every tick of a persistent zone. Targets are nodes in group
## `monster` with defense() and receive_hit() (Monster); damage always goes through DamageCalc.


## Monsters inside `attack`'s shape from `origin` along `aim` (unit vector). For CIRCLE the origin is
## the centre. At most attack.max_targets, nearest first (0 = all).
static func targets(tree: SceneTree, attack: AttackData, origin: Vector2, aim: Vector2,
		radius_override: float = -1.0) -> Array[Monster]:
	var found: Array[Monster] = []
	var reach := attack.reach if radius_override < 0.0 else radius_override
	for node: Node in tree.get_nodes_in_group(&"monster"):
		var m := node as Monster
		if m == null or m.state == Monster.State.DEAD:
			continue
		var to := m.global_position + Vector2(0, -6) - origin
		var r := m.data.body_radius
		match attack.shape:
			AttackData.Shape.LINE:
				var along := to.dot(aim)
				if along < -r or along > reach + r or absf(aim.cross(to)) > attack.width + r:
					continue
			AttackData.Shape.CIRCLE:
				if to.length() > reach + r:
					continue
			_:
				if to.length() > reach + r:
					continue
				if to.length() > 8.0 and rad_to_deg(absf(aim.angle_to(to))) > attack.arc_degrees:
					continue
		found.append(m)
	if attack.max_targets > 0 and found.size() > attack.max_targets:
		found.sort_custom(func(a: Monster, b: Monster) -> bool:
			return a.global_position.distance_squared_to(origin) < b.global_position.distance_squared_to(origin))
		found.resize(attack.max_targets)
	return found


## Deals one hit of `attack` (with `weapon`, by `source`) to `target`. Stats: [offense, precision].
static func hit(target: Monster, attack: AttackData, weapon: ItemData, source: Node, from: Vector2,
		offense: int = 0, precision: int = 0, rng: RandomNumberGenerator = null) -> DamageCalc.Hit:
	var h := DamageCalc.resolve(attack, weapon, target.defense(), offense, precision, rng)
	h.source = source
	h.from = from
	target.receive_hit(h, from)
	return h
