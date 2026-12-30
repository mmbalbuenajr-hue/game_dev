class_name DamageTypes
extends RefCounted
## The damage types every attack, projectile, zone and status tick deals (independent of weapon class).
## Physical types are reduced by armor; elemental types are not (they use the monster's per-type
## multipliers only). New elements can be added by just using a new StringName: any type a monster
## doesn't list in MonsterData.multipliers is taken at 1.0, and any type not in PHYSICAL skips armor.

const SLASH := &"slash"
const BLUNT := &"blunt"
const PIERCE := &"pierce"
const FIRE := &"fire"
const FROST := &"frost"
const LIGHTNING := &"lightning"
const EARTH := &"earth"
const HOLY := &"holy" ## Light
const DARK := &"dark" ## Shadow
const BLOOD := &"blood"
const NATURE := &"nature"
const WIND := &"wind"
const BONE := &"bone"
const POISON := &"poison"
const WATER := &"water"

const PHYSICAL: Array[StringName] = [SLASH, BLUNT, PIERCE]
const ELEMENTAL: Array[StringName] = [FIRE, FROST, LIGHTNING, EARTH, HOLY, DARK, BLOOD, NATURE, WIND, BONE, POISON, WATER]


static func is_physical(type: StringName) -> bool:
	return type in PHYSICAL
