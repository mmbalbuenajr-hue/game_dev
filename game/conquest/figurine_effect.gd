class_name FigurineEffect
extends Resource
## One thing an ability does to whoever it reaches. Abilities are put together from these (FigurineAbility.effects).

enum Kind { DAMAGE, HEAL, SHIELD, STATUS, LEECH, SACRIFICE, EXECUTE }

@export var kind: Kind = Kind.DAMAGE
@export var power: float = 1.0 ## DAMAGE, HEAL: x his attack damage. SHIELD: share of the receiver's health. STATUS: see ConquestStatus.
## LEECH: share of the damage the giver gets back as health. SACRIFICE: share of his health now that the receiver loses (never the last).
## EXECUTE: x his attack damage more against somebody with less than a third of his health
@export var status: StringName ## STATUS: which (ConquestStatus.ALL)
@export var seconds: float = 2.0 ## STATUS: how long
