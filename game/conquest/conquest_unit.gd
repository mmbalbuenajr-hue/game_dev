class_name ConquestUnit
extends RefCounted
## One figurine in a fight. Whole numbers only (health, damage and energy in hundredths), so that a fight comes out the same
## everywhere.

var id: int
var side: int
var seat: int ## whose army he came with (in a battle of two against two, two of them are on one side)
var data: FigurineData
var ability: FigurineAbility
var cell: Vector2i
var called: bool = false ## called during the fight: it doesn't count for the army's strength
var caller: int = -1

var behind: bool = false ## stands_back(), looked up once
var health: int
var most: int
var shield: int = 0
var rune: int = 0 ## a shield that only stops magic
var lasts: int = 0 ## ticks till he is gone again (0: he stays)
var illusion: bool = false ## a false copy of somebody
var eaten: bool = false ## his bones have been used: he can not get up again
var damage: int
var armor: int ## hundredths of a point
var magic_resist: int
var status_resist: int ## in a thousand
var crit: int ## in a thousand
var speed: int = 100 ## of his blows, percent
var pace: int = 100 ## of his steps
var regen: int = 0 ## a second
var surround: int = 0 ## percent more for each friend beside the enemy he strikes (3 at most)
var focus: int = 0 ## percent more if a friend goes for the same enemy
var craft: int = 0 ## percent: his bad states are stronger, and longer by half of it
var leech: int = 0 ## percent of his damage that heals him
var energy: int = 0
var energy_max: int = 0 ## 0: his ability needs none

var alive: bool = true
var target: int = -1
var attack_left: int = 0 ## points; 100 a tick at common speed
var ability_left: int = 0 ## ticks of cooldown
var waited: int = 0 ## ticks he has held his ability back for a better moment
var busy: int = 0 ## ticks he can do nothing else (a blow, a working)
var moving: int = 0 ## points left of the step he is on
var think: int = 0
var back: int = 0 ## ticks till he may step back again
var charging: bool = false
var run: int = 0 ## tiles since he began to charge
var risen: bool = false
var slain_by: int = -1
var raised: int = 0 ## fallen friends he has made stand up
var boost: int = 100 ## percent: how strong his ability is this time (ConquestPowers.used)
var bonds: Dictionary = {} ## bonus id -> its powers (FigurineSynergy.powers): those he belongs to
var mind: Dictionary = {} ## what the bonuses remember about him (ConquestPowers)
var states: Dictionary = {} ## see ConquestStatus

# for the result
var dealt: int = 0
var healed: int = 0
var kills: int = 0
var uses: int = 0 ## of his ability
var taken: int = 0
var saved: int = 0 ## damage he kept off others
var held: int = 0 ## ticks he could do nothing
var fell_at: int = -1 ## tick


func has(state: StringName) -> bool:
	return states.has(state)


func strength_of(state: StringName) -> int:
	return int(states[state][1]) if states.has(state) else 0


func is_held() -> bool:
	return has(&"stun") or has(&"freeze")


func hurt_share() -> int: ## of a thousand: how much of his health is gone
	return 1000 - health * 1000 / most


func stands_back() -> bool:
	return data.keeps_back() or data.shoots()


func charge_up(points: int) -> void:
	if energy_max > 0 and not states.has(&"silence"):
		energy = mini(energy + points, energy_max)


func is_ready() -> bool:
	return energy_max > 0 and energy >= energy_max and ability_left <= 0 and not states.has(&"silence")


## Percent: how much slower everything goes.
func drag() -> int:
	return mini(strength_of(&"slow") + strength_of(&"chill"), 70)
