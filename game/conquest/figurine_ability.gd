class_name FigurineAbility
extends Resource
## What a figurine can do besides striking (data/conquest/abilities/, designer-editable): `aim` says whom it reaches or when it
## happens, `effects` what happens to them (ConquestAbilities). Those with energy are used by themselves as soon as the energy is
## full, the cooldown is over and it is worth it. The others wait for their moment (ALWAYS).

enum Aim {
	TARGET, ## the enemy he fights, within `reach`; `count` shots or blows one after the other
	AREA, ## a tile within `reach` and `radius` round it, where most enemies stand; `count` such places
	AROUND, ## all enemies within `radius` of himself
	FRIEND, ## the friend who is hurt the most, within `reach`
	FRIENDS, ## all friends within `radius`, himself too
	CHARGE, ## he rides at the enemy; the effects are the hit at the end of it
	LEAP, ## he jumps next to the enemy he wants, up to `reach` away; the effects are the first hit
	SELF, ## himself
	CHAIN, ## the enemy he fights and on from one to the next, `count` in all, each within 2 tiles of the last
	CALL, ## `count` of `summons` come to help (`reach` over 1: to the friend at the back who is in danger)
	ON_HIT, ## each of his blows does this too
	BRACE, ## whoever charges at him is stopped and hurt: `power` of the rider's health
	RISE, ## he gets up again once, with `power` of his health
	WHEN_HIT, ## whoever strikes him from beside him gets this
	ON_DEATH, ## all enemies within `radius` get this when he falls
	LINE, ## all enemies on the line to the one he fights, `reach` long; wider with `radius` over 1
	PASSAGE, ## he goes right through them, up to `reach` tiles; who was in the way gets the effects
	RETREAT, ## he steps away from who is beside him and leaves one of `summons` there
	RAISE, ## up to `count` fallen friends stand up again, with `power` of their health
	GROUND, ## the ground: his own tile, or with `reach` a free one before the enemy
	INTERCEPT, ## he takes the blow meant for a weak friend within `radius`
	PARRY, ## he turns a blow aside and strikes back
	WHEN_LOW, ## once, when he has less than `power` of his health
	ON_KILL, ## when he has felled somebody
	WATCH, ## when an enemy jumps or rides at a friend within `radius`: the enemy gets the effects
	PASSING, ## whoever moves past him gets this
	LAST_STAND, ## once, when only `power` of his army is left
	DEATHLESS, ## once: the deadly blow does not fell him yet
	BESIDE, ## while a friend who fights in front stands beside him
	MOMENTUM, ## with each blow he gives or takes
}

const ALWAYS: Array[Aim] = [Aim.ON_HIT, Aim.BRACE, Aim.RISE, Aim.WHEN_HIT, Aim.ON_DEATH, Aim.INTERCEPT, Aim.PARRY, Aim.WHEN_LOW, Aim.ON_KILL, Aim.WATCH, Aim.PASSING, Aim.LAST_STAND, Aim.DEATHLESS, Aim.BESIDE, Aim.MOMENTUM]
const ONCE: Array[Aim] = [Aim.RISE, Aim.WHEN_LOW, Aim.LAST_STAND, Aim.DEATHLESS]

@export var id: StringName
@export var display_name: String = ""
@export_multiline var words: String = "" ## easy English: what it does
@export var aim: Aim = Aim.TARGET
@export var effects: Array[FigurineEffect] = []
@export var self_effects: Array[FigurineEffect] = [] ## what he gets himself
@export var friend_effects: Array[FigurineEffect] = [] ## what his friends within `friend_radius` get
@export var foe_effects: Array[FigurineEffect] = [] ## what enemies within `friend_radius` get besides
@export var friend_radius: int = 2
@export var friends_are: StringName ## only these friends (a people, a class, front, beast, common...)
@export var radius: int = 1
@export var reach: int = 1
@export var power: float = 0.0 ## see `aim`
@export var splash: float = 0.0 ## share of the damage for the enemies beside the one who is hit
@export var needs: StringName ## the enemy must be like this (ConquestAbilities.fits), or he waits
@export var cooldown: float = 4.0 ## s, at least, between two uses
@export var cast: float = 0.0 ## s from the beginning to the effect (0: ConquestRules.windup). Whoever is held meanwhile loses it
@export var most_uses: int = 0 ## in one fight (0: no end)
@export var summons: StringName
@export var calls: int = 0 ## how many may be there at once (0: `count`)
@export var count: int = 1
@export var look: StringName ## which picture it makes (ConquestSpells)
@export var tags: Array[StringName] = [] ## what it is good for (ConquestLore: who goes well with it, what helps against it)


func always_on() -> bool:
	return aim in ALWAYS
