class_name FigurineAbility
extends Resource
## What a figurine can do besides striking (data/conquest/abilities/, designer-editable): `aim` says whom it reaches, `effects`
## what happens to them (ConquestAbilities). It is used by itself as soon as his energy is full, the cooldown is over and it is
## worth it. The last five aims need no energy: they work all the time.

enum Aim {
	TARGET, ## the enemy he fights, within `reach`
	AREA, ## a tile within `reach` and `radius` round it, where most enemies stand
	AROUND, ## all enemies within `radius` of himself
	FRIEND, ## the friend who is hurt the most, within `reach`
	FRIENDS, ## all friends within `radius`, himself too
	CHARGE, ## he rides at the enemy; the effects are the hit at the end of it
	LEAP, ## he jumps next to the enemy he wants, up to `reach` away; the effects are the first hit
	SELF, ## himself
	CHAIN, ## the enemy he fights and on from one to the next, `count` in all, each within 2 tiles of the last
	CALL, ## `count` of `summons` come to help
	ON_HIT, ## each of his blows does this too
	BRACE, ## whoever charges at him is stopped and hurt: `power` of the rider's health
	RISE, ## he gets up again once, with `power` of his health
	WHEN_HIT, ## whoever strikes him from beside him gets this
	ON_DEATH, ## all enemies within `radius` get this when he falls
}

@export var id: StringName
@export var display_name: String = ""
@export_multiline var words: String = "" ## easy English: what it does
@export var aim: Aim = Aim.TARGET
@export var effects: Array[FigurineEffect] = []
@export var self_effects: Array[FigurineEffect] = [] ## what he gets himself
@export var radius: int = 1
@export var reach: int = 1
@export var power: float = 0.0 ## BRACE, RISE
@export var cooldown: float = 4.0 ## s, at least, between two uses
@export var summons: StringName
@export var count: int = 1


func always_on() -> bool:
	return aim in [Aim.ON_HIT, Aim.BRACE, Aim.RISE, Aim.WHEN_HIT, Aim.ON_DEATH]
