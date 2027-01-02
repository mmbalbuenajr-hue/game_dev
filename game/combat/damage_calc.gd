class_name DamageCalc
extends RefCounted
## The one damage calculation every attack uses: melee swings, multi-hits, projectiles, areas,
## persistent zones and damage-over-time ticks (docs/combat.md has the same steps with examples).
##
## Order, per damage type in the hit:
##   1. Base       weapon base_damage x attack damage_scale x that type's share, + flat extra_damage (weapon, attack, jewels).
##   2. Attacker   x (1 + 5% per Offense); a critical hit (2% per Precision) x1.5; x (1 + damage_dealt of his boons). (Not for DOT ticks.)
##   3. Type       x the target's multiplier for the type (resistance < 1 < vulnerability).
##   4. Armor      physical types only: effective armor = max(armor x (1 - armor weakened) - armor reduction, 0)
##                 x (1 - armor penetration); damage x ARMOR_SCALE / (ARMOR_SCALE + effective armor).
##                 Armor weakened (a share, Crushing Slash) and armor reduction (points, Armor Break) are
##                 statuses on the target (they last and help every later hit, whoever strikes); armor
##                 penetration belongs to this attack only. Percentage mitigation, so fast multi-hit
##                 weapons lose the same share per hit as slow heavy ones.
##   5. Target     x (1 + damage_taken modifiers): vulnerability (poise break) adds, damage
##                 reduction subtracts.
##   6. Floor      steps 4-5 together never take away more than MAX_MITIGATION (75%), and any hit
##                 that had damage deals at least MIN_DAMAGE, so stacking defences can't make a
##                 target invulnerable.
## Poise damage: attack poise_damage x (1 + 5% per Offense) x (1 - poise resistance)
##               x (1 + poise_taken modifiers); 0 while the target is already poise-broken.

const ARMOR_SCALE := 20.0
const MAX_MITIGATION := 0.75
const MIN_DAMAGE := 1.0
const OFFENSE_BONUS := 0.05
const CRIT_PER_PRECISION := 0.02
const CRIT_MULTIPLIER := 1.5


## What one hit does to one target.
class Hit:
	extends RefCounted
	var health_damage: float = 0.0
	var poise_damage: float = 0.0
	var by_type: Dictionary = {}
	var crit: bool = false
	var attack: AttackData
	var weapon: ItemData
	var source: Node
	var from: Vector2 = Vector2.ZERO
	var is_tick: bool = false
	var share: float = 1.0 ## x what the attack does by itself (AttackResolver: by place, from behind, struck again ...)
	var again: bool = false ## the same foe once more by the same attack: harm alone

	## Fine tuning against hunters, monsters or bosses (WeaponClass.against, AttackData).
	func scale_by(share: float) -> void:
		health_damage *= share
		for t: StringName in by_type:
			by_type[t] = float(by_type[t]) * share


## Everything about the target the calculation needs (a Monster fills it from its MonsterData and
## status effects; tests can build one directly).
class Defense:
	extends RefCounted
	var multipliers: Dictionary = {}
	var armor: float = 0.0
	var armor_reduction: float = 0.0
	var armor_weakened: float = 0.0 ## share of its armor that is gone (0.2 = 20%)
	var damage_taken: float = 0.0
	var poise_resistance: float = 0.0
	var poise_taken: float = 0.0
	var poise_broken: bool = false

	func effective_armor() -> float:
		return maxf(armor * (1.0 - clampf(armor_weakened, 0.0, 1.0)) - armor_reduction, 0.0)

	func multiplier(type: StringName) -> float:
		return float(multipliers.get(type, 1.0))


## Damage split by type before the target's defences (steps 1-2).
static func raw(attack: AttackData, weapon: ItemData, offense: int = 0, crit: bool = false, broken: bool = false) -> Dictionary:
	var out := {}
	var base := (weapon.base_damage if weapon else 0.0) * (attack.broken_scale if broken and attack.broken_scale > 0.0 else attack.damage_scale)
	var split := attack.split_for(weapon)
	var total_share := 0.0
	for t: StringName in split:
		total_share += float(split[t])
	for t: StringName in split:
		out[t] = float(out.get(t, 0.0)) + base * float(split[t]) / maxf(total_share, 0.0001)
	for t: StringName in attack.extra_damage:
		out[t] = float(out.get(t, 0.0)) + float(attack.extra_damage[t])
	if weapon:
		for t: StringName in weapon.extra_damage:
			out[t] = float(out.get(t, 0.0)) + float(weapon.extra_damage[t]) * (attack.extra_share if attack.extra_share >= 0.0 else attack.damage_scale)
	var mult := (1.0 + OFFENSE_BONUS * offense) * (CRIT_MULTIPLIER if crit else 1.0)
	for t: StringName in out:
		out[t] = float(out[t]) * mult
	return out


## Steps 3-6 on a damage split; returns the per-type result.
static func mitigate(by_type: Dictionary, defense: Defense, armor_penetration: float = 0.0,
		use_armor: bool = true) -> Dictionary:
	var out := {}
	var eff_armor := defense.effective_armor() * (1.0 - clampf(armor_penetration, 0.0, 1.0))
	var armor_mult := ARMOR_SCALE / (ARMOR_SCALE + eff_armor)
	var taken := maxf(1.0 + defense.damage_taken, 0.0)
	for t: StringName in by_type:
		var typed := float(by_type[t]) * defense.multiplier(t)
		var m := taken * (armor_mult if use_armor and DamageTypes.is_physical(t) else 1.0)
		out[t] = typed * maxf(m, 1.0 - MAX_MITIGATION)
	return out


## A full hit of `attack` with `weapon` on a target with `defense`.
static func resolve(attack: AttackData, weapon: ItemData, defense: Defense, offense: int = 0,
		precision: int = 0, rng: RandomNumberGenerator = null, strikes: Dictionary = {}, poise_more: float = 0.0, harm_more: float = 0.0, pierce_more: float = 0.0) -> Hit:
	var hit := Hit.new()
	hit.attack = attack
	hit.weapon = weapon
	var roll := rng.randf() if rng else randf()
	hit.crit = roll < CRIT_PER_PRECISION * precision
	var before := raw(attack, weapon, offense, hit.crit, defense.poise_broken)
	for t: StringName in strikes: # (what the attacker's jewels add)
		before[t] = float(before.get(t, 0.0)) + float(strikes[t]) * (1.0 + OFFENSE_BONUS * offense)
	for t: StringName in before: # (Rallying Blade and its like: a share on top of it all)
		before[t] = float(before[t]) * (1.0 + harm_more)
	hit.by_type = mitigate(before, defense, attack.armor_penetration + pierce_more)
	var any := false
	for t: StringName in before:
		any = any or float(before[t]) > 0.0
	for t: StringName in hit.by_type:
		hit.health_damage += float(hit.by_type[t])
	if any:
		hit.health_damage = maxf(hit.health_damage, MIN_DAMAGE)
	hit.poise_damage = poise(attack.poise_damage * (1.0 + poise_more), defense, offense)
	return hit


## A damage-over-time tick (step 3, and 4 only if the effect says so; no crit, no poise).
static func resolve_tick(by_type: Dictionary, defense: Defense, use_armor: bool) -> Hit:
	var hit := Hit.new()
	hit.is_tick = true
	hit.by_type = mitigate(by_type, defense, 0.0, use_armor)
	for t: StringName in hit.by_type:
		hit.health_damage += float(hit.by_type[t])
	return hit


static func poise(amount: float, defense: Defense, offense: int = 0) -> float:
	if defense.poise_broken or amount <= 0.0:
		return 0.0
	return amount * (1.0 + OFFENSE_BONUS * offense) * clampf(1.0 - defense.poise_resistance, 0.0, 1.0) \
		* maxf(1.0 + defense.poise_taken, 0.0)
