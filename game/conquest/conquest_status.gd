class_name ConquestStatus
extends RefCounted
## The states a figurine can be in, good and bad. Kept in ConquestUnit.states: name -> [ticks left, strength, by whom].
##
## stun, freeze: he can do nothing; afterwards he is `steady` for a while, so nobody is held for ever. root: he can't walk.
## taunt: he must fight whoever dared him. slow: walks and strikes slower (strength %). poison, bleed, burn: hurt every second
## (strength in hundredths): poison adds up and halves healing, bleeding ignores armor, burning is magic. Fire thaws, frost puts
## out. broken: armor worth less (points x 100). thirst: his blows heal him (%).
## haste, might, guard: faster blows (%), harder blows (%), more armor (points x 100).

const BAD: Array[StringName] = [&"stun", &"freeze", &"root", &"taunt", &"slow", &"poison", &"bleed", &"burn", &"broken"]
const GOOD: Array[StringName] = [&"haste", &"might", &"guard", &"thirst"]
const HOLDS: Array[StringName] = [&"stun", &"freeze"]
const WOUNDS: Array[StringName] = [&"poison", &"bleed", &"burn"]
const POISON_ADDS := 3 ## doses that add up


## Puts `u` in a state. `power`: wounds: x the giver's attack damage a second; else as said above (shares and points).
static func give(f: ConquestFight, u: ConquestUnit, state: StringName, seconds: float, power: float = 0.0, by: ConquestUnit = null) -> bool:
	if state in BAD:
		seconds *= 1.0 - u.status_resist / 1000.0
		if state in HOLDS and u.has(&"steady"):
			return false
		if by: # some know poison, roots and ice better than others
			seconds *= 1.0 + by.craft / 200.0
			power *= 1.0 + (by.craft / 100.0 if state in WOUNDS else 0.0)
	var ticks := f.ticks(seconds)
	var strength := roundi(power * 100.0)
	if state in WOUNDS:
		strength = maxi(roundi(by.damage * power), 1)
	if state == &"burn" and u.has(&"freeze"):
		end(f, u, &"freeze")
	elif state == &"freeze" and u.has(&"burn"):
		end(f, u, &"burn")
	if u.has(state):
		var old: Array = u.states[state]
		var most := maxi(strength, old[1])
		if state == &"poison":
			most = mini(int(old[1]) + strength, strength * POISON_ADDS) if strength >= int(old[1]) / POISON_ADDS else int(old[1])
		u.states[state] = [maxi(ticks, old[0]), most, by.id if by else -1]
	else:
		u.states[state] = [ticks, strength, by.id if by else -1]
	if state in HOLDS or state == &"root":
		u.charging = false
	if state == &"taunt" and by:
		u.target = by.id
	f.happened(["state", u.id, String(state), ticks])
	return true


static func end(f: ConquestFight, u: ConquestUnit, state: StringName) -> void:
	u.states.erase(state)
	f.happened(["free", u.id, String(state)])
	if state in HOLDS:
		u.states[&"steady"] = [f.ticks(f.rules.steady), 0, -1]
		if state == &"freeze":
			give(f, u, &"slow", 1.5, 0.3)


## One tick nearer to the end of each.
static func pass_tick(f: ConquestFight, u: ConquestUnit) -> void:
	for state: StringName in u.states.keys():
		if not u.states.has(state):
			continue
		u.states[state][0] -= 1
		if int(u.states[state][0]) <= 0:
			end(f, u, state)


## What wounds do, once a second.
static func hurt_wounded(f: ConquestFight, u: ConquestUnit) -> void:
	for state in WOUNDS:
		if u.has(state):
			f.hurt(f.units[u.states[state][2]], u, u.strength_of(state), &"fire" if state == &"burn" else state, state != &"burn")
