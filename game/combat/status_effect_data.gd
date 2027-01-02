class_name StatusEffectData
extends Resource
## One kind of status effect (designer-editable .tres in data/status/): bleeding, poison, burning,
## frost buildup, armor break, vulnerability, damage reduction... Applied through a StatusEffects
## component (monsters have one; any node can). See docs/combat.md.
##
## Kinds:
##   MODIFIER  changes a stat while active: `stat` += strength per stack (armor, armor_reduction,
##             armor_weakened (a share of its armor), damage_taken, poise_taken, speed; damage_taken / poise_taken / speed are fractions, +0.25 = 25% more).
##   DOT       deals `strength` damage of `damage_type` every `tick_interval` per stack (through
##             DamageCalc, as a DOT delivery: no crit, no poise, armor applies only if `dot_uses_armor`).
##   CROWD     a crowd-control effect (stun, root, freeze...): asks the target's crowd-control rules
##             (diminishing returns) for its duration; `cc_category` names the category.

enum Kind { MODIFIER, DOT, CROWD }
## What a new application does to an effect that is already active.
enum Refresh {
	REFRESH, ## the duration starts again, stacks stay
	ADD_STACK, ## one more stack (up to max_stacks) and the duration starts again
	EXTEND, ## the duration grows by `duration` (capped at max_duration)
	IGNORE, ## nothing happens while it is active
}
## What happens when the duration runs out.
enum Expire { REMOVE_ALL, REMOVE_STACK }

@export var id: StringName
@export var display_name: String = ""
@export var kind: Kind = Kind.MODIFIER
@export var duration: float = 5.0
## Longest an EXTEND effect may run.
@export var max_duration: float = 15.0
## Per stack: stat change (MODIFIER), damage per tick (DOT); unused for CROWD.
@export var strength: float = 0.0
@export_range(1, 99) var max_stacks: int = 1
@export var refresh: Refresh = Refresh.REFRESH
@export var expire: Expire = Expire.REMOVE_ALL

## The element whose specks play on whoever has it (Elements; &"": nothing shows).
@export var look: StringName = &""

## Which of BoonAura's looks a boon has (bulwark, rallied, vengeance, swift, firm, ward); &"" = the one named like it.
@export var shows: StringName = &""

@export_group("Modifier")
## armor / armor_reduction / armor_weakened / damage_taken / poise_taken / speed (see the kinds above).
@export var stat: StringName = &""

## More of them at once, {stat: strength} (a hunter's boons, Player.boons): damage_dealt, poise_dealt, armor_pierce (shares), stagger (share of a
## stagger he shrugs off), speed, stamina_regen, mana_regen and heal (a second), heal_hit (for each foe he hits), heal_struck (for each blow he takes),
## next_blow (a share more harm for the next blow or skill that hits, then it is used up: Vengeance).
@export var stats: Dictionary = {}
## haste (attacks with can_haste play that much faster; `uses` of them), blow_haste (plain blows), reach (thrusts go that much farther), barrier (so much harm is
## taken by it before he feels any), soften_next (a share less of the next blow, then it is used up), push_resist / slow_resist (shares), temper (each attack of his that
## hits makes the next ones a little harder: TEMPER in Player), stagger_front (as stagger, only from the front).
## How many of his attacks it is good for (0 = as long as it lasts).
@export var uses: int = 0
## What his own blows bring with them while he has it, and what whoever strikes him gets for it.
@export var brings: StatusEffectData
@export var answers: StatusEffectData
## How hard it pushes back whoever strikes him, px a second.
@export var answer_push: float = 0.0
## Washes cold, venom and mud off him as it is given.
@export var washes: bool = false
@export_group("Damage over time")
@export var tick_interval: float = 1.0
@export var damage_type: StringName = &"slash"
@export var dot_uses_armor: bool = false

@export_group("Crowd control")
@export var cc_category: StringName = &""

@export_group("Application")
## Buildup: applications add their amount to a meter; the effect triggers when it reaches this (then
## the meter empties). 0 = applies at once. Rapid hits fill it with their own (small) amounts, so a
## fast weapon can't apply it more often than its buildup allows.
@export var buildup_threshold: float = 0.0
## Buildup lost per second while not being applied.
@export var buildup_decay: float = 10.0
## Only hits of this damage type apply it (empty = any).
@export var requires_damage_type: StringName = &""
## Only hits dealing at least this much health damage apply it.
@export var min_damage: float = 0.0
## After it ends, it can't be applied again for this long (prevents chains of one effect).
@export var reapply_cooldown: float = 0.0
