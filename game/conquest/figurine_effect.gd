class_name FigurineEffect
extends Resource
## One thing an ability does to whoever it reaches. Abilities and ground (FigurineZone) are put together from these.

enum Kind { DAMAGE, HEAL, SHIELD, STATUS, LEECH, SACRIFICE, EXECUTE, PIERCE, PUSH, PULL, CLEANSE, PURGE, ZONE, DRAIN, BREAK, RUNE }

@export var kind: Kind = Kind.DAMAGE
@export var power: float = 1.0 ## DAMAGE, HEAL: x his attack damage. SHIELD: share of the receiver's health. STATUS: see ConquestStatus.
## LEECH: share of the damage the giver gets back as health. SACRIFICE: share of his health now that the receiver loses (never the last).
## EXECUTE: x his attack damage more against somebody with less than a third of his health. PIERCE: share of the armor that doesn't count.
## PUSH, PULL: tiles away from the giver, or toward him (an ability on a tile pulls toward that tile). CLEANSE: bad states end.
## BREAK: enemy walls and traps beside him are gone. RUNE: a shield against magic only, share of the receiver's health.
## PURGE: good states and shield end. ZONE: the ground changes (`status`: which FigurineZone). DRAIN: share of the energy lost
@export var status: StringName ## STATUS: which (ConquestStatus). ZONE: which (data/conquest/zones/)
@export var seconds: float = 2.0 ## STATUS, ZONE: how long
@export var only: StringName ## only then (ConquestAbilities.fits): hurt, held, chilled, alone, shared, pack, behind, guarded, covered, a people, a class...
