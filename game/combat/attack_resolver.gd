class_name AttackResolver
extends RefCounted
## Finds what an attack's hit area touches and deals the hits, the same way for every delivery: a
## melee swing (arc / line / circle in front of the attacker), each frame of a multi-hit, a projectile
## that reached a target, an area burst and every tick of a persistent zone. Targets are nodes in group
## `monster` with defense() and receive_hit() (Monster); damage always goes through DamageCalc.

const KNIGHTS := &"foe_knight" ## the hunter he has a duel with (KnightFoe)
const SAMPLES := 6 ## points per side tried over a hit area


## Everybody a hunter's blow can meet: the monsters, and in a duel the other hunter.
static func foes(tree: SceneTree) -> Array[Node]:
	var out := tree.get_nodes_in_group(&"monster")
	out.append_array(tree.get_nodes_in_group(KNIGHTS))
	return out


## Monsters inside `attack`'s shape from `origin` along `aim` (unit vector). For CIRCLE the origin is
## the centre. At most attack.max_targets, nearest first (0 = all).
static func targets(tree: SceneTree, attack: AttackData, origin: Vector2, aim: Vector2,
		radius_override: float = -1.0) -> Array[Monster]:
	var found: Array[Monster] = []
	var reach := attack.reach if radius_override < 0.0 else radius_override
	for node: Node in foes(tree):
		var m := node as Monster
		if m == null or m.state == Monster.State.DEAD:
			continue
		if touches(attack, origin, aim, reach, m.hurt_box()):
			found.append(m)
	if attack.max_targets > 0 and found.size() > attack.max_targets:
		found.sort_custom(func(a: Monster, b: Monster) -> bool:
			return a.global_position.distance_squared_to(origin) < b.global_position.distance_squared_to(origin))
		found.resize(attack.max_targets)
	return found


## Does the attack's shape touch the box `area` (a monster's drawn body, Monster.hurt_box)? The nearest
## point of the box and a grid of points over it are tried, so any part of it in the swing counts.
static func touches(attack: AttackData, origin: Vector2, aim: Vector2, reach: float, area: Rect2) -> bool:
	var nearest := origin.clamp(area.position, area.end)
	if nearest.distance_to(origin) > maxf(reach, attack.width if attack.shape == AttackData.Shape.LINE else 0.0):
		return false
	if attack.shape == AttackData.Shape.CIRCLE:
		return true
	if _covers(attack, nearest - origin, aim, reach) or area.get_center().distance_to(origin) <= 8.0:
		return true
	for iy in SAMPLES:
		for ix in SAMPLES:
			var p := area.position + area.size * Vector2(ix, iy) / float(SAMPLES - 1)
			if _covers(attack, p - origin, aim, reach):
				return true
	return false


## Has a sweeping blow (AttackData.sweep) that has come as far as `to_degrees` passed this one yet?
static func passed(m: Monster, origin: Vector2, aim: Vector2, to_degrees: float, rightward: bool = false) -> bool:
	var at := rad_to_deg(aim.angle_to(m.hurt_box().get_center() - origin))
	return at <= to_degrees if rightward else at >= to_degrees


static func _covers(attack: AttackData, to: Vector2, aim: Vector2, reach: float) -> bool:
	if attack.shape == AttackData.Shape.LINE:
		var along := to.dot(aim)
		return along >= 0.0 and along <= reach and absf(aim.cross(to)) <= attack.width
	var d := to.length()
	return d > 0.5 and d <= reach and rad_to_deg(absf(aim.angle_to(to))) <= attack.arc_degrees


## Deals one hit of `attack` (with `weapon`, by `source`) to `target`. Stats: [offense, precision].
static func hit(target: Monster, attack: AttackData, weapon: ItemData, source: Node, from: Vector2,
		offense: int = 0, precision: int = 0, rng: RandomNumberGenerator = null) -> DamageCalc.Hit:
	var gear: Equipment = (source as Player).equipment if source is Player else null
	var boons: StatusEffects = (source as Player).boons if source is Player else null
	var h := DamageCalc.resolve(attack, weapon, target.defense(), offense, precision, rng, gear.strikes() if gear else {},
		(gear.charm(&"poise") if gear else 0.0) + (boons.modifier(&"poise_dealt") if boons else 0.0),
		(source as Player).harm_more(attack, target) if boons else 0.0, boons.modifier(&"armor_pierce") if boons else 0.0)
	h.source = source
	h.from = from
	var fine := attack.hunters_harm if target is KnightFoe else attack.monsters_harm
	if weapon and source is Player and (source as Player).weapon_class():
		fine *= (source as Player).weapon_class().against(target)
	if fine != 1.0:
		h.scale_by(fine)
	target.receive_hit(h, from)
	if boons:
		(source as Player).boon_struck(target)
	return h
