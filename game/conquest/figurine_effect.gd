class_name FigurineEffect
extends Resource
## One thing an ability does to whoever it reaches. Abilities are put together from these (FigurineAbility.effects).

enum Kind { DAMAGE, HEAL, SHIELD, STATUS }

@export var kind: Kind = Kind.DAMAGE
@export var power: float = 1.0 ## DAMAGE, HEAL: x his attack damage. SHIELD: share of the receiver's health. STATUS: see ConquestStatus
@export var status: StringName ## STATUS: which (ConquestStatus.ALL)
@export var seconds: float = 2.0 ## STATUS: how long
