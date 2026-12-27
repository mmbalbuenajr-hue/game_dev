class_name ConquestStatus
extends RefCounted
## The states a figurine can be in, good and bad. Kept in ConquestUnit.states: name -> [ticks left, strength, by whom].
##
## Bad. stun, freeze: he can do nothing. root: he can't walk. taunt: he must fight whoever dared him. silence: no ability, no energy.
## (After each of these he is free of it for a while, FREE_AFTER: nobody is held for ever.) slow: walks and strikes slower (%).
## lame: only walks slower. chill: slower too, adds up three times, then he freezes. poison, bleed, burn, plague: hurt every second (strength in
## hundredths): poison adds up and stops two thirds of healing, bleeding ignores armor, burning is magic, the plague goes on to who stands beside him.
## Fire thaws, frost puts out. broken: armor worth less (points x 100). brittle: steel hurts him more (%). mark: everybody
## goes for him, and he takes more (%). weak: his blows are weaker (%). blind: so many of his blows miss (%). sick: healing is
## worth less (%). laid: he can't get up again. dishonor: nobody listens to his orders (ConquestPowers).
## trail: a tracker shoots at him again and again till he is out of reach. prey: whoever hunts him is quicker whenever he walks away.
## ember: enough fire, and it bursts. dull: his magic is weaker (%).
## Good. defiant: he is held only half as long, and nobody pushes him. clear: he can't be blinded, scared or dared. runed: less from
## magic (%). burden: a pilgrim takes a share of his wounds (%). bones: armor of bones, adds up four times (%). rally: he walks to whoever
## called him. under: he is under the ground: nobody can reach him, and he does nothing.
## haste, might, guard: faster blows (%), harder blows (%), more armor (points x 100). swift: walks faster (%). thirst: his
## blows heal him (%). fury: harder blows, adds up. ward: he takes less (%). cover: less from shots (%). mending: health every second.
## hidden: nobody can go for him. undying: he can't fall till it ends; then he does.

const BAD: Array[StringName] = [&"stun", &"freeze", &"root", &"taunt", &"silence", &"slow", &"lame", &"chill", &"poison", &"bleed", &"burn", &"plague", &"broken", &"brittle", &"mark", &"weak", &"blind", &"sick", &"laid", &"dishonor", &"trail", &"prey", &"ember", &"dull"]
const GOOD: Array[StringName] = [&"haste", &"might", &"guard", &"swift", &"thirst", &"fury", &"ward", &"cover", &"mending", &"hidden", &"undying", &"defiant", &"clear", &"runed", &"burden", &"bones", &"rally", &"under"]
const HOLDS: Array[StringName] = [&"stun", &"freeze"]
const WOUNDS: Array[StringName] = [&"poison", &"bleed", &"burn", &"plague"]
const FREE_AFTER := {&"stun": &"steady", &"freeze": &"steady", &"root": &"loose", &"silence": &"loud", &"taunt": &"own_mind"}
const ADDS := {&"poison": 3, &"chill": 3, &"fury": 5, &"bones": 4} ## these add up, so many times
const NO_PURGE: Array[StringName] = [&"undying", &"hidden", &"fury", &"under", &"rally"]
const CLEARS: Array[StringName] = [&"blind", &"taunt", &"weak", &"dishonor"] ## a light keeps these away ("clear")
const CONTROLS: Array[StringName] = [&"stun", &"freeze", &"root", &"taunt", &"silence"] ## the brave shake these off sooner ("defiant")


## Puts `u` in a state. `power`: wounds: x the giver's attack damage a second; else as said above (shares and points).
static func give(f: ConquestFight, u: ConquestUnit, state: StringName, seconds: float, power: float = 0.0, by: ConquestUnit = null) -> bool:
	if not u.alive:
		return false
	if state in BAD:
		if u.has(&"under") or u.has(&"clear") and state in CLEARS:
			return false
		if u.has(&"defiant") and state in CONTROLS:
			seconds *= 0.5
		if state == &"lame" and u.data.is_quick(): # quick feet
			power *= 0.5
		if state == &"root" and u.has(&"lame"): # stuck in the mud
			seconds *= 1.25
		seconds *= 1.0 - u.status_resist / 1000.0
		if FREE_AFTER.has(state) and u.has(FREE_AFTER[state]):
			return false
		if by: # some know poison, roots and ice better than others
			seconds *= 1.0 + by.craft / 200.0
			power *= 1.0 + (by.craft / 100.0 if state in WOUNDS else 0.0)
	var ticks := f.ticks(seconds)
	var strength := roundi(power * 100.0)
	if state in WOUNDS or state == &"mending":
		strength = maxi(roundi(by.damage * power), 1)
	if state == &"burn" and u.has(&"freeze"):
		end(f, u, &"freeze")
	elif state == &"freeze" and u.has(&"burn"):
		end(f, u, &"burn")
	var fresh := true
	if u.has(state):
		var old: Array = u.states[state]
		fresh = ticks > int(old[0]) + 12
		var most := maxi(strength, old[1])
		if ADDS.has(state):
			var times: int = ADDS[state]
			most = mini(int(old[1]) + strength, strength * times) if strength >= int(old[1]) / times else int(old[1])
			fresh = fresh or most > int(old[1])
			if state == &"chill" and most >= strength * times and int(old[1]) < most: # cold to the bone
				u.states[state] = [maxi(ticks, old[0]), most, by.id if by else -1]
				give(f, u, &"freeze", 0.9, 0.0, by)
		u.states[state] = [maxi(ticks, old[0]), most, by.id if by else -1]
	else:
		u.states[state] = [ticks, strength, by.id if by else -1]
	if state in HOLDS or state == &"root":
		u.charging = false
	if state == &"taunt" and by:
		u.target = by.id
	if state == &"clear":
		for bad in CLEARS:
			if u.has(bad):
				end(f, u, bad)
	if state == &"under":
		f.went_under(u, ticks)
	if state == &"hidden":
		for e in f.units:
			if e.target == u.id:
				e.think = 0
	if fresh:
		f.happened(["state", u.id, String(state), ticks])
	return true


static func end(f: ConquestFight, u: ConquestUnit, state: StringName) -> void:
	u.states.erase(state)
	f.happened(["free", u.id, String(state)])
	if FREE_AFTER.has(state):
		u.states[FREE_AFTER[state]] = [f.ticks(f.rules.steady), 0, -1]
		if state == &"freeze":
			give(f, u, &"slow", 1.5, 0.3)
	elif state == &"undying":
		u.health = 0
	elif state == &"under":
		f.come_up(u)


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
		if not u.has(state):
			continue
		var by := f.units[u.states[state][2]]
		f.hurt(by, u, u.strength_of(state), &"fire" if state == &"burn" else (&"poison" if state == &"plague" else state), state != &"burn")
		if state == &"plague" and f.tick % (f.rules.ticks_per_second * 2) == 0: # on to one more, a little weaker, till it is nothing
			var strength := u.strength_of(state) * 3 / 4
			for o in f.units:
				if o.alive and o.side == u.side and not o.has(&"plague") and strength > 100 and f.nav.gap(o.cell, u.cell) <= 1:
					o.states[&"plague"] = [f.ticks(3.0), strength, by.id]
					f.happened(["state", o.id, "plague", f.ticks(3.0)])
					break
	if u.has(&"trail"): # the tracker goes on
		var by := f.units[u.states[&"trail"][2]]
		if not by.alive or f.nav.gap(by.cell, u.cell) > by.data.attack_range + 1:
			end(f, u, &"trail")
		elif not by.is_held() and not u.has(&"hidden"):
			f.extra(by, u, u.strength_of(&"trail"), 4)
	if u.has(&"mending"):
		f.heal(f.units[u.states[&"mending"][2]], u, u.strength_of(&"mending"))


## All bad states end.
static func cleanse(f: ConquestFight, u: ConquestUnit) -> int:
	var n := 0
	for state in BAD:
		if u.has(state) and state != &"laid":
			end(f, u, state)
			n += 1
	return n


## The good ones end, and his shield is gone.
static func purge(f: ConquestFight, u: ConquestUnit) -> int:
	var n := 1 if u.shield > 0 else 0
	if u.shield > 0:
		u.shield = 0
		f.happened(["shield", u.id, 0])
	for state in GOOD:
		if u.has(state) and not state in NO_PURGE:
			end(f, u, state)
			n += 1
	return n
