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


## Everybody within the attack's reach of a spot, whatever its shape (spells that are placed: flat on the ground, so less far up and down).
static func targets_round(tree: SceneTree, attack: AttackData, at: Vector2) -> Array[Monster]:
	var found: Array[Monster] = []
	for node: Node in foes(tree):
		var m := node as Monster
		if m == null or m.state == Monster.State.DEAD:
			continue
		var off := m.global_position + Vector2(0, -4) - at
		if Vector2(off.x, off.y / 0.68).length() <= attack.reach + m.data.body_radius:
			found.append(m)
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
## `how`: {"had": Dictionary of who was struck by this attack before (filled here), "nth": how many it went through before this one, "more": a share on top,
## "told": [share, again] as another PC worked them out}.
static func hit(target: Monster, attack: AttackData, weapon: ItemData, source: Node, from: Vector2,
		offense: int = 0, precision: int = 0, rng: RandomNumberGenerator = null, how: Dictionary = {}) -> DamageCalc.Hit:
	var gear: Equipment = (source as Player).equipment if source is Player else null
	var boons: StatusEffects = (source as Player).boons if source is Player else null
	var h := DamageCalc.resolve(attack, weapon, target.defense(), offense, precision, rng, gear.strikes() if gear else {},
		(gear.charm(&"poise") if gear else 0.0) + (boons.modifier(&"poise_dealt") if boons else 0.0),
		(source as Player).harm_more(attack, target) if boons else 0.0, boons.modifier(&"armor_pierce") if boons else 0.0)
	h.source = source
	h.from = from
	if how.has("told"):
		h.share = float(how["told"][0])
		h.again = bool(how["told"][1])
	else:
		if how.has("had"):
			var had: Dictionary = how["had"]
			var n := int(had.get(target, 0))
			had[target] = n + 1
			if n > 0:
				h.share *= attack.again_share
				h.again = attack.first_only
		h.share *= pow(attack.through_share, int(how.get("nth", 0))) * (1.0 + float(how.get("more", 0.0)))
		if source is Player:
			h.share *= _place(attack, target, source as Player)
	var fine := (attack.hunters_harm if target is KnightFoe else attack.monsters_harm) * h.share
	if weapon and source is Player and (source as Player).weapon_class():
		fine *= (source as Player).weapon_class().against(target) * (source as Player).weapon_class().share_of(attack)
	if fine != 1.0:
		h.scale_by(fine)
	if h.again:
		h.poise_damage = 0.0
	target.receive_hit(h, from)
	if source is Player and not (source as Player).remote and h.health_damage > 0.0:
		Marks.leave(source as Player, target, attack)
		(source as Player).struck_foe.emit(target, attack, h.health_damage)
	if boons and not h.again:
		(source as Player).boon_struck(target)
	if attack.show != &"" and attack.gives_health > 0.0 and not h.again and source is Player and not (source as Player).remote:
		(source as Player).heal(attack.gives_health)
	return h


const REAR := 115.0 ## degrees off the way it looks: behind it

## What it is worth where he and the foe stand: the point of a spear, a back turned to him, one that runs at him, one that bleeds already.
static func _place(attack: AttackData, target: Monster, who: Player) -> float:
	var share := 1.0
	var to := target.global_position - who.global_position
	if attack.tip_scale != 1.0:
		var box := target.hurt_box()
		var at := who.body_position() + Vector2(0, -6)
		if at.clamp(box.position, box.end).distance_to(at) >= attack.tip_from:
			share *= attack.tip_scale
	if attack.rear_scale != 1.0 and rad_to_deg(absf(target.looks().angle_to(-to))) >= REAR:
		share *= attack.rear_scale
	if attack.coming_scale != 1.0 and target.going().dot(-to.normalized()) > 22.0:
		share *= attack.coming_scale
	if attack.if_status != &"" and target.statuses and target.statuses.has(attack.if_status):
		share *= attack.status_scale
	if share > 1.05:
		ImpactFx.spawn(target.get_parent(), target.hurt_box().get_center(), to.normalized(), &"metal", 2.2)
	return share
