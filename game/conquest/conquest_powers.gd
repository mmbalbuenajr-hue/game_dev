class_name ConquestPowers
extends RefCounted
## What peoples and classes do in a fight when enough of them stand together: each has a way of its own (docs/conquest.md "Bonuses").
## The numbers are in the bonuses' files (FigurineSynergy.powers); this only acts on them. ConquestFight calls it at set moments.
## Every time one shows, ["power", side, bonus id, unit or -1, tile] tells the picture.

const R := FigurineData.Role
const ON_FOOT: Array[int] = [R.GUARDIAN, R.WARRIOR, R.SPEARMAN]

var f: ConquestFight
var has: Array[Dictionary] = [] ## each side: bonus id -> its powers
var steps: Array[Dictionary] = [] ## each side: bonus id -> the step reached
var _mem: Array[Dictionary] = [] # each side: name -> tick or number
var _empty: bool = true


func _init(fight: ConquestFight) -> void:
	f = fight
	for side in f.sides:
		has.append({})
		steps.append({})
		_mem.append({})


## Takes over what an army has; its first figurine is `first` in the fight.
func join(side: int, army: ConquestArmy, first: int) -> void:
	for found in ConquestSynergies.of(army):
		var s: FigurineSynergy = found["synergy"]
		if int(found["step"]) < 0 or s.powers.size() <= int(found["step"]):
			continue
		var own: Dictionary = s.powers[found["step"]]
		if int(steps[side].get(s.id, -1)) < int(found["step"]): # (two armies on one side: the better of the two counts for both)
			has[side][s.id] = own
			steps[side][s.id] = int(found["step"])
		_empty = false
		for i: int in found["who"]:
			f.units[first + i].bonds[s.id] = own


## When everybody stands.
func begin() -> void:
	for u in f.units:
		if u.bonds.has(&"cavalry"):
			u.energy = u.energy_max # they ride together
	for side in f.sides:
		for id: StringName in has[side]:
			_mem[side][id] = f.ticks(float(has[side][id].get("first", has[side][id].get("every", 4.0))))


func _of(side: int, id: StringName) -> Array[ConquestUnit]:
	var out: Array[ConquestUnit] = []
	for u in f.units:
		if u.alive and u.side == side and u.bonds.has(id):
			out.append(u)
	return out


func _show(side: int, id: StringName, u: ConquestUnit = null, tile: Vector2i = Vector2i(-1, -1)) -> void:
	f.happened(["power", side, String(id), u.id if u else -1, u.cell if u and tile.x < 0 else tile])


func _give(u: ConquestUnit, state: StringName, seconds: float, percent: float, by: ConquestUnit = null) -> void:
	ConquestStatus.give(f, u, state, seconds, percent / 100.0, by if by else u)


## Is it time again?
func _due(side: int, id: StringName) -> bool:
	if not has[side].has(id) or f.tick < int(_mem[side][id]):
		return false
	_mem[side][id] = f.tick + f.ticks(float(has[side][id]["every"]))
	return true


# ---------------------------------------------------------------- as time goes by

func pass_tick() -> void:
	if _empty or f.tick % 5 != 0:
		return
	if f.tick == 10: # riders without a charge of their own ride along, once
		for u in f.units:
			if u.bonds.has(&"cavalry") and u.alive and u.target >= 0 and u.ability.aim != FigurineAbility.Aim.CHARGE and u.moving <= 0 and not u.is_held() and f.nav.gap(u.cell, f.units[u.target].cell) >= 3:
				f.set_off(u, f.units[u.target])
	for side in f.sides:
		if has[side].is_empty():
			continue
		if _due(side, &"archer"):
			_volley(side)
		if _due(side, &"wildfolk"):
			_choose_prey(side)
		if _due(side, &"commander"):
			_order(side)
		if _due(side, &"support"):
			_inspire(side)
		if _due(side, &"guardian"):
			_lock_shields(side)
		if _due(side, &"healer"):
			_mercy(side)
		if _due(side, &"undead"):
			_rise(side)
		if has[side].has(&"kingdom"):
			_kingdom(side)
		if has[side].has(&"woodland"):
			_forest(side)
		if has[side].has(&"elemental"):
			_surge(side)
		if has[side].has(&"ancient"):
			_relic(side)


## Archers: all of them at once at the one everybody can see.
func _volley(side: int) -> void:
	var p: Dictionary = has[side][&"archer"]
	var who := _of(side, &"archer")
	var best: ConquestUnit = null
	var most := 0
	for e in f.units:
		if not e.alive or e.side == side or e.has(&"hidden"):
			continue
		var n := 0
		for u in who:
			n += 100 if f.nav.gap(u.cell, e.cell) <= u.data.attack_range + 1 else 0
		n += (90 if e.has(&"mark") or e.is_held() or e.has(&"root") else 0) + e.hurt_share() / 20 if n > 0 else 0
		if n > most:
			most = n
			best = e
	if best == null:
		_mem[side][&"archer"] = f.tick + 10
		return
	_show(side, &"archer", best)
	for u in who:
		if not u.is_held() and f.nav.gap(u.cell, best.cell) <= u.data.attack_range + 1:
			f.extra(u, best, int(p["share"]), 6)


## Wildfolk: the pack chooses its prey: hurt, or alone.
func _choose_prey(side: int) -> void:
	var who := _of(side, &"wildfolk")
	if who.is_empty():
		return
	var best: ConquestUnit = null
	var most := -99999
	for e in f.units:
		if not e.alive or e.side == side or e.has(&"hidden"):
			continue
		var n := e.hurt_share() / 4 + (120 if ConquestAbilities.fits(f, who[0], e, &"alone") else 0)
		for u in who:
			n -= f.nav.gap(u.cell, e.cell) * 60 / who.size()
		if n > most:
			most = n
			best = e
	_hunt(side, best)


func _hunt(side: int, e: ConquestUnit) -> void:
	if e == null:
		return
	_mem[side][&"prey"] = e.id
	_show(side, &"wildfolk", e)
	_give(e, &"mark", 4.0, float(has[side][&"wildfolk"]["prey"]), _of(side, &"wildfolk")[0])
	for u in _of(side, &"wildfolk"):
		_give(u, &"swift", 3.0, 35.0)
		u.think = 0


## Commanders: "That one! Now!"
func _order(side: int) -> void:
	var p: Dictionary = has[side][&"commander"]
	var who := _of(side, &"commander").filter(func(u: ConquestUnit) -> bool: return not u.has(&"silence") and not u.has(&"dishonor"))
	if who.is_empty():
		return
	var by: ConquestUnit = who[(f.tick / 5) % who.size()]
	var e := f.units[by.target] if by.target >= 0 else null
	if e == null or not e.alive or f.nav.gap(by.cell, e.cell) > 4:
		_mem[side][&"commander"] = f.tick + 10
		return
	_show(side, &"commander", by)
	_give(e, &"mark", 3.0, float(p["mark"]), by)
	for a in f.friends_near(by, 3):
		_give(a, &"might", 3.0, float(p["might"]), by)


## Supports: a small flag where most friends stand.
func _inspire(side: int) -> void:
	var p: Dictionary = has[side][&"support"]
	var best: ConquestUnit = null
	var most := 1
	for u in _of(side, &"support"):
		var n := f.friends_near(u, 1).size()
		if n > most and not f.foes_near(side, u.cell, 5).is_empty():
			most = n
			best = u
	if best == null:
		_mem[side][&"support"] = f.tick + 10
		return
	_show(side, &"support", best)
	f.zones.lay(f, &"flag", best, best.cell, int(p["wide"]), f.ticks(float(p["lasts"])))


## Guardians: shields together, over the friends behind them.
func _lock_shields(side: int) -> void:
	var p: Dictionary = has[side][&"guardian"]
	var any := false
	for u in _of(side, &"guardian"):
		if u.is_held() or f.foes_near(side, u.cell, 2).is_empty():
			continue
		any = true
		for a in f.friends_near(u, 1):
			a.shield = maxi(a.shield, a.most * int(p["shield"]) / 100)
			f.happened(["shield", a.id, a.shield])
	if any:
		_show(side, &"guardian", _of(side, &"guardian")[0])
	else:
		_mem[side][&"guardian"] = f.tick + 10


## Healers: the one who is nearly gone, all together.
func _mercy(side: int) -> void:
	var p: Dictionary = has[side][&"healer"]
	var who := _of(side, &"healer")
	var worst: ConquestUnit = null
	for a in f.units:
		if a.alive and a.side == side and not a.called and a.hurt_share() > 650 and (worst == null or a.hurt_share() > worst.hurt_share()):
			worst = a
	if worst == null or who.is_empty():
		_mem[side][&"healer"] = f.tick + 5
		return
	_show(side, &"healer", worst)
	ConquestStatus.cleanse(f, worst)
	f.heal(who[0], worst, worst.most * int(p["heal"]) / 100)


## Undead: who fell comes back, thinner; once for all of them together.
func _rise(side: int) -> void:
	var p: Dictionary = has[side][&"undead"]
	var dead := f.fallen(side).filter(func(u: ConquestUnit) -> bool: return u.bonds.has(&"undead"))
	if int(p.get("mass", 0)) > 0 and not _mem[side].has(&"mass") and dead.size() >= 3:
		_mem[side][&"mass"] = 1
		_show(side, &"undead", dead[0])
		for i in mini(int(p["mass"]), dead.size()):
			f.raise(dead[i], int(p["health"]))
		return
	var done := int(_mem[side].get(&"back", 0))
	if dead.is_empty() or done >= int(p.get("back", 0)):
		return
	if f.raise(dead[0], int(p["health"])):
		_mem[side][&"back"] = done + 1
		_show(side, &"undead", dead[0])


## Kingdom: the banner in the middle of them; and once, when half have fallen, they close the ranks.
func _kingdom(side: int) -> void:
	var p: Dictionary = has[side][&"kingdom"]
	var mem := _mem[side]
	var who := _of(side, &"kingdom")
	if who.size() >= 2 and p.has("banner") and not mem.has(&"banner"):
		var best: ConquestUnit = null
		var most := 2
		for u in who:
			var n := f.friends_near(u, 1).filter(func(a: ConquestUnit) -> bool: return a.bonds.has(&"kingdom")).size()
			if n > most and not f.foes_near(side, u.cell, 2).is_empty():
				most = n
				best = u
		if best:
			mem[&"banner"] = 1
			_show(side, &"kingdom", best)
			f.zones.lay(f, &"banner", best, best.cell, 1, f.ticks(float(p["banner"])))
	if p.has("rally") and not mem.has(&"rally") and f.strength(side) < 500 and not who.is_empty():
		mem[&"rally"] = 1
		_show(side, &"kingdom", who[0])
		for u in who:
			u.shield = maxi(u.shield, u.most * int(p["rally"]) / 100)
			f.happened(["shield", u.id, u.shield])
			ConquestStatus.cleanse(f, u)
			_give(u, &"haste", 4.0, 25.0)


## Woodland: who stands by something that grows is healed; and the wood itself comes.
func _forest(side: int) -> void:
	var p: Dictionary = has[side][&"woodland"]
	if p.has("heal") and f.tick % f.rules.ticks_per_second == 0:
		for u in _of(side, &"woodland"):
			if u.health < u.most and f.zones.helps(f, side, u.cell):
				f.heal(u, u, u.most * roundi(float(p["heal"]) * 10.0) / 1000)
	if p.has("grove") and f.tick >= int(_mem[side].get(&"grove", f.ticks(5.0))):
		_mem[side][&"grove"] = f.tick + f.ticks(float(p["grove"]))
		var who := _of(side, &"woodland")
		if not who.is_empty():
			var at := _middle(side)
			_show(side, &"woodland", null, at)
			f.zones.lay(f, &"grove", who[0], at, 2, f.ticks(6.0))


## Where the enemies stand thickest.
func _middle(side: int) -> Vector2i:
	var at := Vector2i(f.rules.board.x / 2, f.rules.board.y / 2)
	var most := 0
	for e in f.units:
		if e.alive and e.side != side:
			var n := f.foes_near(side, e.cell, 1).size()
			if n > most:
				most = n
				at = e.cell
	return at


## Elemental: fire and ice fall by turns where the enemies stand thickest.
func _surge(side: int) -> void:
	var p: Dictionary = has[side][&"elemental"]
	if not p.has("surge") or f.tick < int(_mem[side].get(&"surge", f.ticks(4.0))):
		return
	_mem[side][&"surge"] = f.tick + f.ticks(float(p["surge"]))
	var who := _of(side, &"elemental")
	if who.is_empty():
		return
	var ice := int(_mem[side].get(&"ice", 0)) == 0
	_mem[side][&"ice"] = 1 if ice else 0
	var at := _middle(side)
	_show(side, &"elemental", null, at)
	f.zones.lay(f, &"frost" if ice else &"fire", who[0], at, 1, f.ticks(3.5))


## Ancient: the relic fills while the old ones live; full, it is spent on the next ability of theirs. With four the stones wake.
func _relic(side: int) -> void:
	var p: Dictionary = has[side][&"ancient"]
	var who := _of(side, &"ancient")
	if who.is_empty():
		return
	var mem := _mem[side]
	mem[&"relic"] = mini(int(mem.get(&"relic", 0)) + int(p["relic"]) * who.size(), 400)
	if p.has("stones") and f.tick >= int(mem.get(&"stones", f.ticks(6.0))):
		mem[&"stones"] = f.tick + f.ticks(float(p["stones"]))
		var at := _middle(side)
		_show(side, &"ancient", null, at)
		f.zones.lay(f, &"stones", who[0], at, 2, f.ticks(2.5))


# ---------------------------------------------------------------- at the moments of the fight

## An ability is used: how strong it is, in percent.
func used(u: ConquestUnit) -> int:
	if u.bonds.has(&"alliance"): # an ally comes to help
		var to: ConquestUnit = null
		for a in f.units:
			if a.alive and a.side == u.side and a.id != u.id and a.bonds.has(&"alliance") and a.data.faction != u.data.faction and (to == null or f.nav.gap(a.cell, u.cell) < f.nav.gap(to.cell, u.cell)):
				to = a
		if to:
			_give(to, &"might", 4.0, float(u.bonds[&"alliance"]["might"]), u)
			_give(to, &"swift", 4.0, 30.0, u)
			if f.tick >= int(_mem[u.side].get(&"allies", 0)):
				_mem[u.side][&"allies"] = f.tick + f.ticks(4.0)
				_show(u.side, &"alliance", to)
	if u.bonds.has(&"free_company"): # one shows it to the next, who is of another people
		var to: ConquestUnit = null
		for a in f.units:
			if a.alive and a.side == u.side and a.id != u.id and not a.called and a.data.faction != u.data.faction and (to == null or f.nav.gap(a.cell, u.cell) < f.nav.gap(to.cell, u.cell)):
				to = a
		if to:
			to.charge_up(int(u.bonds[&"free_company"]["energy"]) * 100)
			_give(to, &"might", 3.0, float(u.bonds[&"free_company"]["might"]), u)
			if f.tick >= int(_mem[u.side].get(&"company", 0)):
				_mem[u.side][&"company"] = f.tick + f.ticks(4.0)
				_show(u.side, &"free_company", to)
	if u.bonds.has(&"controller") and u.target >= 0:
		var p: Dictionary = u.bonds[&"controller"]
		var e := f.units[u.target]
		if f.nav.gap(u.cell, e.cell) <= 5:
			f.zones.lay(f, &"mire", u, e.cell, int(p["wide"]), f.ticks(float(p["mire"])))
			_show(u.side, &"controller", e)
	if u.bonds.has(&"ancient") and int(_mem[u.side].get(&"relic", 0)) >= 400:
		_mem[u.side][&"relic"] = 0
		_show(u.side, &"ancient", u)
		return 100 + int(u.bonds[&"ancient"]["more"])
	return 100


## Percent more harm `u` does to `e` because his people knows how to fight that one (the wheel). Only when both stand together as a
## people; nobody can prepare for a free company.
func edge(u: ConquestUnit, e: ConquestUnit) -> int:
	if u.bonds.is_empty() or e.bonds.is_empty() or e.bonds.has(&"free_company") or u.bonds.has(&"free_company"):
		return 0
	var sum := 0
	for p in u.data.factions():
		if not u.bonds.has(p):
			continue
		var s := ConquestBook.synergy(p)
		for o in e.data.factions():
			if e.bonds.has(o) and s.versus.has(o):
				sum += int(s.versus[o]) * mini(steps[u.side].get(p, 0) + 1, 3) / 3
	if e.bonds.has(&"alliance") and sum > 0: # his ally covers him
		sum = sum * (100 - int(e.bonds[&"alliance"]["cover"])) / 100
	return clampi(sum, -45, 60)


## And what he does besides, to the two peoples his own is good against (each figurine feels it once in a while).
func _counter(u: ConquestUnit, e: ConquestUnit) -> void:
	if e.bonds.is_empty() or e.bonds.has(&"free_company") or u.bonds.has(&"free_company"):
		return
	for p in u.data.factions():
		if not u.bonds.has(p):
			continue
		for o in ConquestBook.synergy(p).beats:
			if not o in e.data.factions() or not e.bonds.has(o) or f.tick < int(e.mind.get(&"counter", 0)):
				continue
			e.mind[&"counter"] = f.tick + f.ticks(4.0 if not e.bonds.has(&"alliance") else 8.0)
			if f.tick >= int(_mem[u.side].get(&"counter", 0)):
				_mem[u.side][&"counter"] = f.tick + f.ticks(3.0)
				_show(u.side, p, u)
				f.happened(["counter", u.id, e.id])
			match p:
				&"forsaken": # the more there are of them, the wilder he gets
					_give(u, &"thirst", 3.0, 25.0)
					_give(u, &"haste", 3.0, 15.0)
				&"goblinkin": # they hang on to him, and steal what the relic has
					_give(e, &"slow", 2.0, 25.0, u)
					if o == &"ancient":
						_mem[e.side][&"relic"] = maxi(int(_mem[e.side].get(&"relic", 0)) - 50, 0)
				&"wildfolk": # on him before he is ready
					e.energy = e.energy * 7 / 10
					_give(e, &"bleed", 3.0, 12.0, u)
				&"ancient":
					if o == &"undead": # the old signs keep the graves shut
						_give(e, &"laid", 5.0, 0.0, u)
					else: # and swallow fire and ice
						_give(e, &"dull", 3.0, 35.0, u)
						_give(u, &"runed", 3.0, 35.0)
				&"elemental":
					_give(e, &"sick", 4.0, 60.0, u)
					if o == &"undead": # burnt bones don't get up
						_give(e, &"laid", 5.0, 0.0, u)
					else: # and the wood burns down
						f.zones.cut_down(f, u.side, e.cell, 1)
						f.zones.lit(f, u, e.cell, 1)
				&"undead":
					if o == &"woodland": # nothing grows where they walk
						_give(e, &"sick", 4.0, 70.0, u)
					else: # and the living are afraid
						_give(e, &"weak", 3.0, 20.0, u)
				&"woodland": # held fast
					_give(e, &"root", 0.9, 0.0, u)
					_give(e, &"lame", 3.0, 30.0, u)
				&"kingdom": # behind closed shields
					_give(u, &"guard", 3.0, 200.0)
					u.shield = maxi(u.shield, u.most * 7 / 100)
					f.happened(["shield", u.id, u.shield])


## How much more `u` wants to fight `e` (taken from ConquestBrain's score).
func wish(u: ConquestUnit, e: ConquestUnit) -> int:
	if u.bonds.is_empty():
		return 0
	var more := 0
	if u.bonds.has(&"wildfolk") and int(_mem[u.side].get(&"prey", -1)) == e.id:
		more += 260
	if u.bonds.has(&"goblinkin"):
		for a in f.units:
			if a.alive and a.side == u.side and a.target == e.id and a.id != u.id and a.bonds.has(&"goblinkin"):
				more += 45
	if u.bonds.has(&"assassin") and e.behind:
		more += 60
	return more


## His blow, before it falls.
func weigh(u: ConquestUnit, e: ConquestUnit, raw: int) -> int:
	if u.bonds.is_empty():
		return raw
	if u.bonds.has(&"warrior"): # each blow makes the next ones heavier, till the great one
		var p: Dictionary = u.bonds[&"warrior"]
		var n := int(u.mind.get(&"blows", 0)) + 1
		if n >= int(p["blows"]):
			n = 0
			u.mind[&"great"] = true
			raw = raw * (100 + int(p["great"])) / 100
			_show(u.side, &"warrior", u)
		u.mind[&"blows"] = n
	if u.bonds.has(&"goblinkin"):
		var n := 0
		for a in f.units:
			n += 1 if a.alive and a.side == u.side and a.target == e.id and a.id != u.id and a.bonds.has(&"goblinkin") else 0
		raw = raw * (100 + int(u.bonds[&"goblinkin"]["gang"]) * mini(n, 4)) / 100
		if n > 0 and f.tick >= int(_mem[u.side].get(&"gang", 0)):
			_mem[u.side][&"gang"] = f.tick + f.ticks(4.0)
			_show(u.side, &"goblinkin", u)
	if u.bonds.has(&"forsaken") and u.hurt_share() > 400: # paid with blood
		var p: Dictionary = u.bonds[&"forsaken"]
		u.health = maxi(u.health - u.most * int(p["price"]) / 100, 1)
		raw = raw * (100 + int(p["oath"])) / 100
		if not u.mind.has(&"oath"):
			u.mind[&"oath"] = true
			_show(u.side, &"forsaken", u)
	return raw


## Something of his has hurt somebody (`blow`: a common one).
func struck(u: ConquestUnit, e: ConquestUnit, got: int, blow: bool) -> void:
	if u.bonds.is_empty() or not u.alive:
		return
	_counter(u, e)
	if u.mind.has(&"great") and blow:
		u.mind.erase(&"great")
		f.shove(e, u.cell, 1, true)
		if int(u.bonds[&"warrior"].get("wide", 0)) > 0:
			for o in f.foes_near(u.side, e.cell, 1):
				if o.id != e.id and f.nav.gap(o.cell, u.cell) <= 1:
					f.hurt(u, o, got * int(u.bonds[&"warrior"]["wide"]) / 100, u.data.damage_kind, true)
	if u.bonds.has(&"woodland") and blow:
		var n := int(u.mind.get(&"seeds", 0)) + 1
		if n >= int(u.bonds[&"woodland"]["patch"]):
			n = 0
			f.zones.lay(f, &"roots", u, e.cell, 0, f.ticks(3.0))
			_show(u.side, &"woodland", e)
		u.mind[&"seeds"] = n
	if u.bonds.has(&"wildfolk") and has[u.side][&"wildfolk"].has("blood") and blow and int(_mem[u.side].get(&"prey", -1)) == e.id:
		_give(e, &"bleed", 3.0, 12.0, u)
	if u.bonds.has(&"elemental"):
		_touch(u, e, got, blow)


## Elemental: what their hands leave behind, and what comes of it when two of them meet.
func _touch(u: ConquestUnit, e: ConquestUnit, got: int, blow: bool) -> void:
	var p: Dictionary = u.bonds[&"elemental"]
	var cold := e.strength_of(&"chill") >= 20 or e.has(&"freeze")
	match u.data.damage_kind:
		&"fire":
			if cold: # steam
				e.states.erase(&"chill")
				f.happened(["react", "steam", e.id, 1])
				_show(u.side, &"elemental", e)
				for o in f.foes_near(u.side, e.cell, 1):
					f.hurt(u, o, u.damage * int(p["react"]) / 100, &"fire")
					_give(o, &"blind", 1.2, 40.0, u)
			elif blow:
				_give(e, &"burn", 2.5, 12.0, u)
		&"frost":
			if blow:
				_give(e, &"chill", 3.0, 12.0, u)
		&"shock":
			if cold: # wet and cold: it jumps on
				f.happened(["react", "spark", e.id, 2])
				_show(u.side, &"elemental", e)
				_give(e, &"stun", 0.6, 0.0, u)
				for o in f.foes_near(u.side, e.cell, 2):
					if o.id != e.id:
						f.hurt(u, o, u.damage * int(p["react"]) / 200, &"shock")
						f.happened(["spark", e.id, o.id])
						break
		_:
			if cold and blow: # ice breaks
				f.happened(["react", "ice", e.id, 0])
				_give(e, &"brittle", 2.5, 15.0, u)


## Part of a blow goes over to who stands shoulder to shoulder with him.
func shared(e: ConquestUnit, got: int) -> int:
	if not e.bonds.has(&"kingdom"):
		return got
	var beside: Array[ConquestUnit] = []
	for a in f.units:
		if a.alive and a.side == e.side and a.id != e.id and a.bonds.has(&"kingdom") and a.health * 3 > a.most and f.nav.gap(a.cell, e.cell) <= 1:
			beside.append(a)
	if beside.is_empty() or got < 200:
		return got
	var part := got * int(e.bonds[&"kingdom"]["share"]) / 100
	for a in beside: # (what they catch on their shields is a third less)
		var his := part * 2 / 3 / beside.size()
		var on_shield := mini(a.shield, his)
		a.shield -= on_shield
		a.health = maxi(a.health - (his - on_shield), 1)
		a.taken += his
		a.saved += his
	return got - part


## A guardian throws himself before a weak friend, now and then.
func stood_in(_from: ConquestUnit, e: ConquestUnit, raw: int) -> ConquestUnit:
	if not has[e.side].has(&"guardian"):
		return e
	for g in f.units:
		if g.side == e.side and g.alive and g.bonds.has(&"guardian") and not g.is_held() and f.tick >= int(g.mind.get(&"stood", 0)) and f.nav.gap(g.cell, e.cell) <= 2:
			g.mind[&"stood"] = f.tick + f.ticks(float(g.bonds[&"guardian"]["stands_in"]))
			g.saved += raw
			f.happened(["guarded", g.id, e.id])
			return g
	return e


## He has got something and still stands: monsters lose their temper.
func wounded(e: ConquestUnit) -> void:
	if e.bonds.has(&"monster") and not e.mind.has(&"wild") and e.health * 100 < e.most * int(e.bonds[&"monster"]["below"]):
		e.mind[&"wild"] = true
		_show(e.side, &"monster", e)
		ConquestStatus.cleanse(f, e)
		_give(e, &"haste", 5.0, float(e.bonds[&"monster"]["wild"]))
		_give(e, &"thirst", 5.0, 15.0)
		for o in f.foes_near(e.side, e.cell, 1):
			f.shove(o, e.cell, 1, true)


## Riders have broken in.
func broke_in(u: ConquestUnit, e: ConquestUnit) -> void:
	if not u.bonds.has(&"cavalry"):
		return
	var p: Dictionary = u.bonds[&"cavalry"]
	_show(u.side, &"cavalry", u)
	_give(u, &"might", 3.0, float(p["might"]))
	for o in f.foes_near(u.side, e.cell, 1):
		if o.id != e.id:
			f.shove(o, u.cell, 1, true)
			if p.has("trample"):
				f.hurt(u, o, u.damage * int(p["trample"]) / 100, u.data.damage_kind)


## Somebody has come to a tile: spears stop him there.
func entered(u: ConquestUnit, to: Vector2i) -> void:
	if u.busy > 0 or not f.others(u.side).any(func(o: int) -> bool: return has[o].has(&"spearman")):
		return
	for s in f.units:
		if s.alive and s.side != u.side and s.bonds.has(&"spearman") and not s.is_held() and f.tick >= int(s.mind.get(&"stop", 0)) and f.nav.gap(s.cell, to) <= mini(s.data.attack_range, 2):
			var p: Dictionary = s.bonds[&"spearman"]
			s.mind[&"stop"] = f.tick + f.ticks(float(p["every"]))
			_show(s.side, &"spearman", s)
			u.charging = false
			u.busy = f.ticks(0.5)
			_give(u, &"lame", 1.5, 35.0, s)
			f.extra(s, u, int(p["stab"]), 3)
			return


## Somebody has been called.
func called(u: ConquestUnit) -> void:
	if has[u.side].has(&"summoner"):
		var p: Dictionary = has[u.side][&"summoner"]
		u.most = u.most * (100 + int(p["more"])) / 100
		u.health = u.most
		u.damage = u.damage * (100 + int(p["more"])) / 100
		_show(u.side, &"summoner", u)


## The deadly blow for one of the Forsaken: he fights on for a few breaths, then he falls.
func last_stand(u: ConquestUnit) -> bool:
	if not u.bonds.has(&"forsaken") or u.mind.has(&"stand"):
		return false
	var left := int(_mem[u.side].get(&"stand", int(u.bonds[&"forsaken"].get("stand", 0))))
	if left <= 0:
		return false
	_mem[u.side][&"stand"] = left - 1
	u.mind[&"stand"] = true
	u.states.clear()
	u.health = 1
	_give(u, &"undying", 3.0, 0.0)
	_give(u, &"might", 3.0, 40.0)
	_give(u, &"haste", 3.0, 40.0)
	f.happened(["undying", u.id])
	_show(u.side, &"forsaken", u)
	return true


## Somebody has fallen.
func fell(u: ConquestUnit) -> void:
	if _empty:
		return
	var own := has[u.side]
	if own.has(&"undead") and u.bonds.has(&"undead") and not u.risen and not u.mind.has(&"laid"): # his soul goes to the nearest of them
		var best: ConquestUnit = null
		for a in _of(u.side, &"undead"):
			if best == null or f.nav.gap(a.cell, u.cell) < f.nav.gap(best.cell, u.cell):
				best = a
		if best:
			f.happened(["soul", u.id, best.id])
			f.heal(best, best, best.most * int(own[&"undead"]["soul"]) / 100)
			best.charge_up(best.energy_max / 3)
			_give(best, &"might", 4.0, 12.0)
	if own.has(&"forsaken") and own[&"forsaken"].has("surge") and u.bonds.has(&"forsaken"):
		var who := _of(u.side, &"forsaken")
		if not who.is_empty():
			_show(u.side, &"forsaken", who[0])
		for a in who:
			_give(a, &"haste", float(own[&"forsaken"]["surge"]), 25.0)
			_give(a, &"swift", float(own[&"forsaken"]["surge"]), 30.0)
	if u.called and u.caller >= 0 and own.has(&"summoner") and own[&"summoner"].has("back"):
		f.units[u.caller].charge_up(int(own[&"summoner"]["back"]) * 100)
	for other in f.others(u.side):
		if has[other].has(&"goblinkin"):
			_horde(other, u)
	var by := f.units[u.slain_by] if u.slain_by >= 0 else null
	for other in f.others(u.side): # whoever hunted him goes on to the next
		for a in _of(other, &"assassin") if has[other].has(&"assassin") else ([] as Array[ConquestUnit]):
			if (a == by or a.target == u.id and f.nav.gap(a.cell, u.cell) <= 2) and not a.is_held() and int(a.mind.get(&"leaps", 0)) < int(a.bonds[&"assassin"]["leaps"]):
				_on_to_the_next(a)
				break
	if by and by.alive and by.side != u.side:
		if by.bonds.has(&"monster") and by.bonds[&"monster"].has("eats"):
			f.heal(by, by, by.most * int(by.bonds[&"monster"]["eats"]) / 100)
	for other in f.others(u.side):
		if has[other].has(&"wildfolk") and int(_mem[other].get(&"prey", -1)) == u.id:
			_mem[other].erase(&"prey")
			if has[other][&"wildfolk"].has("rush") and f.foes_left(other) > 0:
				_rush(other)


## Goblins: blood makes them wild; and there are always more of them.
func _horde(side: int, _gone: ConquestUnit) -> void:
	var p: Dictionary = has[side][&"goblinkin"]
	var who := _of(side, &"goblinkin")
	if who.is_empty():
		return
	if p.has("frenzy"):
		_show(side, &"goblinkin", who[0])
		for u in who:
			_give(u, &"haste", float(p["frenzy"]), 28.0)
			_give(u, &"swift", float(p["frenzy"]), 30.0)
	if int(p.get("horde", 0)) > int(_mem[side].get(&"came", 0)):
		var n := int(_mem[side].get(&"kills", 0)) + 1
		_mem[side][&"kills"] = n
		if n % 2 == 0:
			_mem[side][&"came"] = int(_mem[side].get(&"came", 0)) + 1
			var edge := f.way_in(side, who[0].cell)
			var to := edge if f.nav.is_free(edge) else f.nav.free_by(edge, who[0].cell, side, 3)
			if to.x >= 0:
				var g := f.call_in(ConquestBook.unit(&"goblin_grunt"), side, to, -1)
				g.bonds[&"goblinkin"] = p


## Assassins: gone, and there again beside the next weak one.
func _on_to_the_next(u: ConquestUnit) -> void:
	var best: ConquestUnit = null
	for e in f.units:
		if e.alive and e.side != u.side and e.behind and not e.has(&"hidden") and (best == null or e.health < best.health) and f.nav.gap(u.cell, e.cell) <= 6:
			best = e
	if best == null or u.has(&"root"):
		return
	var to := f.nav.free_by(best.cell, u.cell, u.side)
	if to.x < 0:
		return
	u.mind[&"leaps"] = int(u.mind.get(&"leaps", 0)) + 1
	_show(u.side, &"assassin", u)
	_give(u, &"hidden", 0.8, 0.0)
	if f.nav.gap(u.cell, best.cell) > 1:
		f.jump(u, to)
	u.target = best.id
	u.think = f.ticks(1.5)


## The prey is down: the whole pack at the next one.
func _rush(side: int) -> void:
	_choose_prey(side)
	var prey := int(_mem[side].get(&"prey", -1))
	if prey < 0:
		return
	var e := f.units[prey]
	for u in _of(side, &"wildfolk"):
		if u.behind or u.is_held() or u.has(&"root") or f.nav.gap(u.cell, e.cell) > 5 or f.nav.gap(u.cell, e.cell) < 2:
			continue
		var to := f.nav.free_by(e.cell, u.cell, side)
		if to.x >= 0:
			f.jump(u, to)
			u.target = e.id
			f.extra(u, e, 80, 6)
