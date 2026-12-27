class_name ConquestFight
extends RefCounted
## The fight itself, step by step (docs/conquest.md): no pictures, no clock of its own, whole numbers and one seeded dice, so the
## same armies and the same seed always give the same fight, on every PC. `step()` goes one tick on and returns what happened
## (for the view); `run()` goes to the end. What a tick's blows do is all put together at its end: two can fall at once.
##
## What happened, each an array: ["move", id, from, to, ticks]  ["strike", id, target, ticks]  ["shot", id, target or -1, tile, wait, ticks, ability?]
## ["hurt", id, amount, crit, by, kind]  ["heal", id, amount]  ["shield", id, amount]  ["use", id, ability id, tile]  ["leap", id, from, to]
## ["state", id, name, ticks]  ["free", id, name]  ["called", id]  ["rise", id]  ["fall", id, by]  ["turned", id, by] (a charge met by a pike)  ["end", winner]
## ["push", id, from, to]  ["guarded", who took it, whom he saved]  ["parry", id, by]  ["miss", id, target]  ["line", id, tile, reach]  ["clean", id]
## ["purged", id]  ["undying", id]  ["power", side, bonus id, unit or -1, tile] (ConquestPowers)  ["soul", from id, to id]
## ["react", what, id, radius] (elements)  ["zone", ...], ["gone", ...] (ConquestZones)

const A := FigurineAbility.Aim
const LOOK := 4 ## ticks between two tries at what can't be done now

var rules: ConquestRules
var units: Array[ConquestUnit] = []
var nav: ConquestNav
var zones := ConquestZones.new()
var powers: ConquestPowers
var tick: int = 0
var seed_used: int = 0
var over: bool = false
var winner: int = -1 ## 0 or 1; -1 a draw
var out_of_time: bool = false
var gave_up: int = -1 ## the side that did
var digest: int = 0 ## of all that has happened: two PCs with the same fight have the same
var events: Array[Array] = []

var _dice := RandomNumberGenerator.new()
var _coming: Array[Dictionary] = [] # blows and shots on their way (`deliver`)
var _at_the_way: Array[ConquestUnit] = [] # those who strike at who walks past
var _started: PackedInt32Array = PackedInt32Array([0, 0]) # each side's points at the start


static func between(first: ConquestArmy, second: ConquestArmy, seed_: int, rules_: ConquestRules = null) -> ConquestFight:
	var f := ConquestFight.new()
	f.rules = rules_ if rules_ else ConquestBook.rules()
	f.nav = ConquestNav.new(f.rules.board)
	f.seed_used = seed_
	f._dice.seed = seed_
	for side in 2:
		var army: ConquestArmy = [first, second][side]
		var more := ConquestSynergies.bonuses(army)
		if f.powers == null:
			f.powers = ConquestPowers.new(f)
		var first_id := f.units.size()
		for i in army.units.size():
			var d := ConquestBook.unit(army.units[i]["id"])
			f._add(d, side, ConquestDeployment.on_board(army.units[i]["cell"], side, f.rules), more[i])
			f._started[side] += d.cost
		f.powers.join(side, army, first_id)
	f.powers.begin()
	return f


## A fight on a small board of its own, set up by hand (the book's pictures): nobody has bonuses unless `join` is asked for them.
static func empty(seed_: int, rules_: ConquestRules) -> ConquestFight:
	var f := ConquestFight.new()
	f.rules = rules_
	f.nav = ConquestNav.new(rules_.board)
	f.seed_used = seed_
	f._dice.seed = seed_
	f.powers = ConquestPowers.new(f)
	return f


func ticks(seconds: float) -> int:
	return maxi(roundi(seconds * rules.ticks_per_second), 1)


func _add(d: FigurineData, side: int, cell: Vector2i, more: Dictionary = {}) -> ConquestUnit:
	var u := ConquestUnit.new()
	u.id = units.size()
	u.side = side
	u.data = d
	u.ability = d.ability
	u.behind = u.stands_back()
	u.cell = cell
	u.most = roundi(d.health * (100.0 + float(more.get(&"health", 0.0))))
	u.health = u.most
	u.damage = roundi(d.damage * (100.0 + float(more.get(&"damage", 0.0))))
	u.armor = roundi((d.armor + float(more.get(&"armor", 0.0))) * 100.0)
	u.magic_resist = roundi((d.magic_resist + float(more.get(&"magic", 0.0))) * 100.0)
	u.status_resist = clampi(roundi((d.status_resist + float(more.get(&"steady", 0.0)) / 100.0) * 1000.0), 0, 800)
	u.crit = roundi((d.crit_chance + float(more.get(&"crit", 0.0)) / 100.0) * 1000.0)
	u.speed = 100 + roundi(float(more.get(&"speed", 0.0)))
	u.pace = 100 + roundi(float(more.get(&"move", 0.0)))
	u.shield = roundi(u.most * float(more.get(&"shield", 0.0)) / 100.0)
	u.regen = roundi(u.most * float(more.get(&"regen", 0.0)) / 100.0)
	for stat: StringName in [&"surround", &"focus", &"craft", &"leech"]:
		u.set(stat, roundi(float(more.get(stat, 0.0))))
	if d.uses_energy():
		u.energy_max = roundi(d.energy_max * 100.0)
		u.energy = clampi(roundi((d.energy_start + float(more.get(&"energy", 0.0))) * 100.0), 0, u.energy_max)
	u.attack_left = _dice.randi_range(0, 5) * 100 # (they don't all strike in the same breath)
	units.append(u)
	if u.ability and u.ability.aim == A.PASSING:
		_at_the_way.append(u)
	nav.put(u.id, cell)
	return u


## Somebody called into the fight.
func call_in(d: FigurineData, side: int, cell: Vector2i, by: int) -> ConquestUnit:
	var u := _add(d, side, cell)
	u.called = true
	u.caller = by
	u.busy = ticks(0.5)
	powers.called(u)
	happened(["called", u.id])
	return u


## His fallen of one side who could stand up again, those who fell first at the front.
func fallen(side: int) -> Array[ConquestUnit]:
	var out: Array[ConquestUnit] = []
	for u in units:
		if not u.alive and u.side == side and not u.called and not u.risen and not u.mind.has(&"laid"):
			out.append(u)
	out.sort_custom(func(a: ConquestUnit, b: ConquestUnit) -> bool: return a.fell_at < b.fell_at if a.fell_at != b.fell_at else a.id < b.id)
	return out


## A fallen one stands up again as a weak copy of himself: once, and nobody can raise him a second time.
func raise(u: ConquestUnit, health: int) -> bool:
	var to := u.cell if nav.is_free(u.cell) else nav.free_by(u.cell, u.cell, u.side, 2)
	if u.alive or u.risen or to.x < 0:
		return false
	u.alive = true
	u.risen = true
	u.mind[&"raised"] = true
	u.cell = to
	u.health = maxi(u.most * health / 100, 1)
	u.damage = u.damage * 7 / 10
	u.shield = 0
	u.slain_by = -1
	u.target = -1
	u.moving = 0
	u.charging = false
	u.energy = 0
	u.busy = ticks(0.7)
	nav.put(u.id, to)
	happened(["rise", u.id])
	return true


func happened(what: Array) -> void:
	events.append(what)
	digest = hash([digest, tick, what])


# ---------------------------------------------------------------- one step

func step() -> Array[Array]:
	events = []
	if over:
		return events
	tick += 1
	var order: Array[int] = []
	for u in units:
		if u.alive:
			order.append(u.id)
	for i in range(order.size() - 1, 0, -1): # nobody is always first
		var j := _dice.randi_range(0, i)
		var was := order[i]
		order[i] = order[j]
		order[j] = was
	for id in order:
		_live(units[id])
	_land()
	zones.pass_tick(self)
	powers.pass_tick()
	if tick % rules.ticks_per_second == 0:
		_each_second()
	_bury()
	_look_for_the_end()
	return events


## To the end at once.
func run() -> ConquestResult:
	while not over:
		step()
	return ConquestResult.of(self)


func _live(u: ConquestUnit) -> void:
	u.ability_left = maxi(u.ability_left - 1, 0)
	u.back = maxi(u.back - 1, 0)
	u.think -= 1
	if not u.states.is_empty():
		ConquestStatus.pass_tick(self, u)
		if u.is_held():
			u.held += 1
			return
	u.attack_left = maxi(u.attack_left - (u.speed + u.strength_of(&"haste")) * (100 - u.drag()) / 100, 0)
	if u.moving > 0:
		u.moving -= (u.pace + u.strength_of(&"swift")) * (100 - mini(u.drag() + u.strength_of(&"lame"), 80)) / 100 * (roundi(rules.charge_speed * 100.0) if u.charging else 100) / 100
		return
	if u.busy > 0:
		u.busy -= 1
		return
	if u.think <= 0 or u.target < 0 or not units[u.target].alive or units[u.target].has(&"hidden"):
		u.target = ConquestBrain.choose(self, u)
		u.think = ticks(rules.think_every)
	if u.target < 0:
		return
	if u.is_ready() and ConquestAbilities.use(self, u):
		u.energy = 0
		u.ability_left = ticks(maxf(u.ability.cooldown, 1.0))
		return
	if u.is_ready():
		u.ability_left = LOOK # (not now: he looks again in a moment)
	if u.energy_max == 0 and u.ability_left <= 0 and u.ability and u.ability.aim == A.LAST_STAND and u.uses == 0 and strength(u.side) < roundi(u.ability.power * 1000.0):
		ConquestAbilities.moment(self, u, u.cell)
		return
	var e := units[u.target]
	var rooted := u.has(&"root")
	if u.behind and u.back <= 0 and not rooted:
		var away := ConquestBrain._step_back(self, u)
		if away != u.cell:
			u.back = ticks(rules.step_back_every)
			go(u, away)
			return
	if nav.gap(u.cell, e.cell) <= u.data.attack_range:
		if u.attack_left <= 0:
			strike(u, e)
		return
	if rooted:
		return
	var to := ConquestBrain.next_square(self, u)
	if to != u.cell:
		go(u, to)
		return
	u.busy = LOOK # (no way: he looks again in a moment)
	if u.think < 4 or not u.data.keeps_back():
		_take_any(u)


func _take_any(u: ConquestUnit) -> void:
	for e in units:
		if e.alive and e.side != u.side and nav.gap(u.cell, e.cell) <= u.data.attack_range:
			u.target = e.id
			if u.attack_left <= 0:
				strike(u, e)
			return


func go(u: ConquestUnit, to: Vector2i) -> void:
	var from := u.cell
	nav.move(u.id, from, to)
	u.cell = to
	u.moving = rules.ticks_per_second * 10000 / maxi(roundi(u.data.move_speed * 100.0), 1)
	if u.charging:
		u.run += 1
	happened(["move", u.id, from, to, u.moving / maxi(u.pace * (roundi(rules.charge_speed * 100.0) if u.charging else 100) / 100, 1)])
	_passed(u, from, to)


## Whoever keeps watch over the tiles beside him strikes at who walks there.
func _passed(u: ConquestUnit, from: Vector2i, to: Vector2i) -> void:
	for e in _at_the_way:
		if e.side == u.side or not ConquestAbilities.waits(e, A.PASSING):
			continue
		if nav.gap(e.cell, from) <= e.data.attack_range and not (nav.gap(e.cell, to) < nav.gap(e.cell, from)) or nav.gap(e.cell, to) <= 1 and e.target != u.id:
			ConquestAbilities.moment(self, e, to)
			deliver(e, e.ability.effects, u.id, to, 0, 2, 0)
	powers.entered(u, to)


## At once to another tile, over everybody's heads.
func jump(u: ConquestUnit, to: Vector2i) -> void:
	var from := u.cell
	nav.move(u.id, from, to)
	u.cell = to
	u.moving = 0
	happened(["leap", u.id, from, to])


## He rides at somebody.
func set_off(u: ConquestUnit, e: ConquestUnit) -> void:
	u.charging = true
	u.run = 0
	u.target = e.id
	u.think = ticks(2.0)
	watched(u, e)


## Somebody jumps or rides at `e`: who keeps watch there is ready for him.
func watched(u: ConquestUnit, e: ConquestUnit) -> void:
	for w in units:
		if w.side == e.side and ConquestAbilities.waits(w, A.WATCH) and nav.gap(w.cell, e.cell) <= w.ability.radius:
			ConquestAbilities.moment(self, w, u.cell)
			ConquestAbilities.apply(self, w, u, w.ability.effects)
			w.target = u.id
			w.think = ticks(1.5)
			return


## Pushed or pulled, a tile at a time, as far as there is room. Then he stands firm for a while: nobody is thrown about for ever.
func shove(u: ConquestUnit, by: Vector2i, tiles: int, away: bool) -> bool:
	if not u.alive or u.has(&"firm") or u.has(&"undying") or u.data.rarity == FigurineData.Rarity.MYTHIC:
		return false
	var from := u.cell
	for i in tiles:
		var best := u.cell
		var most := ConquestHex.apart(u.cell, by)
		for c in nav.ways(u.cell, by, u.side):
			var far := ConquestHex.apart(c, by)
			if nav.is_free(c) and (far > most if away else far < most):
				most = far
				best = c
		if best == u.cell:
			break
		nav.move(u.id, u.cell, best)
		u.cell = best
	if u.cell == from:
		return false
	u.moving = 0
	u.charging = false
	u.busy = maxi(u.busy, 5)
	u.states[&"firm"] = [ticks(rules.firm), 0, -1]
	happened(["push", u.id, from, u.cell])
	powers.entered(u, u.cell)
	return true


func strike(u: ConquestUnit, e: ConquestUnit, times: int = 100) -> void:
	var raw := _force(u) * times / 100
	var more: Array[FigurineEffect] = []
	var part := 0.0
	var by_ability := false
	if u.ability and u.ability.aim == A.ON_HIT and not u.has(&"silence"):
		more = u.ability.effects
		part = u.ability.splash
	if u.charging:
		u.charging = false
		if u.run >= 2:
			if e.ability and e.ability.aim == A.BRACE and not e.is_held() and not e.has(&"silence"): # onto the pike
				e.uses += 1
				hurt(e, u, u.most * roundi(e.ability.power * 100.0) / 100 + e.damage, &"bleed", true)
				ConquestAbilities.apply(self, e, u, e.ability.effects)
				happened(["turned", u.id, e.id])
				return
			if u.ability.aim == A.CHARGE:
				raw = _damage_of(u, u.ability.effects)
				more = u.ability.effects
				part = u.ability.splash
				by_ability = true
			else:
				raw = _force(u) * 3 / 2
			powers.broke_in(u, e)
	raw = powers.weigh(u, e, raw * (100 + _together(u, e)) / 100)
	var hard := rules.crits and _dice.randi_range(0, 999) < u.crit
	if hard:
		raw = raw * roundi(u.data.crit_damage * 100.0) / 100
	u.busy = ticks(rules.windup)
	u.attack_left = rules.ticks_per_second * 10000 / u.data.attack_speed_points()
	u.charge_up(roundi(u.data.energy_per_attack * 100.0))
	if u.has(&"hidden"):
		ConquestStatus.end(self, u, &"hidden")
	happened(["strike", u.id, e.id, u.busy])
	var fly := ConquestAbilities._fly(self, u, nav.gap(u.cell, e.cell))
	if fly > 0:
		happened(["shot", u.id, e.id, e.cell, u.busy, fly, false])
	_coming.append({"at": tick + u.busy + fly, "loose": tick + u.busy, "from": u.id, "to": e.id, "tile": e.cell, "round": 0, "raw": raw, "crit": hard, "effects": more, "blow": true, "splash": part, "ability": by_ability})


## More for fighting together (percent).
func _together(u: ConquestUnit, e: ConquestUnit) -> int:
	var more := 0
	if u.surround > 0:
		more += u.surround * mini(units.filter(func(a: ConquestUnit) -> bool: return a.alive and a.side == u.side and a.id != u.id and nav.gap(a.cell, e.cell) <= 1).size(), 3)
	if u.focus > 0 and units.any(func(a: ConquestUnit) -> bool: return a.alive and a.side == u.side and a.id != u.id and a.target == e.id):
		more += u.focus
	return more


## His attack damage now.
func _force(u: ConquestUnit) -> int:
	return u.damage * (100 + u.strength_of(&"might") + u.strength_of(&"fury")) / 100 * (100 - mini(u.strength_of(&"weak"), 60)) / 100


func _damage_of(u: ConquestUnit, effects: Array[FigurineEffect]) -> int:
	var sum := 0
	for x in effects:
		if x.kind == FigurineEffect.Kind.DAMAGE and x.only == &"":
			sum += _force(u) * roundi(x.power * 100.0) / 100
	return sum


## Sends an ability's effects to one enemy (`to`), or to all within `round_` of a tile (`to` -1): after `wait` ticks they leave his
## hand, `fly` ticks later they are there.
func deliver(u: ConquestUnit, effects: Array[FigurineEffect], to: int, tile: Vector2i, round_: int, wait: int, fly: int) -> void:
	if fly > 0:
		happened(["shot", u.id, to, tile, wait, fly, true])
	_coming.append({"at": tick + wait + fly, "loose": tick + wait, "from": u.id, "to": to, "tile": tile, "round": round_, "raw": _damage_of(u, effects) * u.boost / 100, "crit": false, "effects": effects,
		"blow": false, "splash": u.ability.splash if u.ability else 0.0, "ability": true})


## Somebody's extra blow or shot that no ability of his makes (ConquestPowers): `share` percent of a common one.
func extra(u: ConquestUnit, e: ConquestUnit, share: int, wait: int) -> void:
	var fly := ConquestAbilities._fly(self, u, nav.gap(u.cell, e.cell)) if u.data.shoots() else 0
	happened(["strike", u.id, e.id, wait])
	if fly > 0:
		happened(["shot", u.id, e.id, e.cell, wait, fly, false])
	var none: Array[FigurineEffect] = []
	_coming.append({"at": tick + wait + fly, "loose": tick + wait, "from": u.id, "to": e.id, "tile": e.cell, "round": 0, "raw": _force(u) * share / 100, "crit": false, "effects": none, "blow": false, "splash": 0.0, "ability": false})


func _land() -> void:
	var still: Array[Dictionary] = []
	for b in _coming:
		var from := units[b["from"]]
		if int(b["loose"]) >= tick and (not from.alive or from.is_held()): # he fell or was held before he struck
			continue
		if int(b["at"]) > tick:
			still.append(b)
			continue
		var whom: Array[ConquestUnit] = []
		if int(b["to"]) >= 0:
			whom.append(units[b["to"]])
		else:
			whom = foes_near(from.side, b["tile"], b["round"])
			for x: FigurineEffect in b["effects"]:
				if x.kind == FigurineEffect.Kind.ZONE and b["ability"] and from.ability.aim == A.AREA:
					zones.lay(self, x.status, from, b["tile"], int(b["round"]) + (1 if from.boost > 100 else 0), ticks(x.seconds) * from.boost / 100, from.boost)
		for e in whom:
			_reach(from, e, b)
	_coming = still


## A blow, a shot or an ability is there.
func _reach(from: ConquestUnit, e: ConquestUnit, b: Dictionary) -> void:
	if not e.alive or e.has(&"hidden") and not b["ability"]:
		return
	var blow: bool = b["blow"]
	if blow and from.has(&"blind") and _dice.randi_range(0, 99) < from.strength_of(&"blind"):
		happened(["miss", from.id, e.id])
		return
	var single := int(b["to"]) >= 0
	var beside := nav.gap(from.cell, e.cell) <= 1
	if blow and beside and from.alive and ConquestAbilities.waits(e, A.PARRY): # turned aside, and back it comes
		happened(["parry", e.id, from.id])
		ConquestAbilities.moment(self, e, from.cell)
		e.saved += int(b["raw"])
		deliver(e, e.ability.effects, from.id, from.cell, 0, 3, 0)
		return
	if single and int(b["raw"]) > 0:
		e = _stood_in(from, e, int(b["raw"]))
	var raw: int = b["raw"]
	var back := from.leech + from.strength_of(&"thirst")
	var pierce := 0
	for x: FigurineEffect in b["effects"]:
		match x.kind:
			FigurineEffect.Kind.DAMAGE:
				if x.only != &"" and ConquestAbilities.fits(self, from, e, x.only):
					raw += _force(from) * roundi(x.power * 100.0) / 100
			FigurineEffect.Kind.EXECUTE:
				if e.hurt_share() > 667:
					raw += _force(from) * roundi(x.power * 100.0) / 100
			FigurineEffect.Kind.LEECH:
				back += roundi(x.power * 100.0)
			FigurineEffect.Kind.PIERCE:
				pierce = roundi(x.power * 100.0)
	if from.data.shoots() and e.has(&"cover"):
		raw = raw * (100 - e.strength_of(&"cover")) / 100
	var got := hurt(from, e, raw, from.data.damage_kind, false, b["crit"], pierce) if raw > 0 else 0
	if back > 0 and from.alive:
		heal(from, from, got * back / 100)
	ConquestAbilities.apply(self, from, e, b["effects"], b["tile"] if int(b["to"]) < 0 else Vector2i(-1, -1))
	if single and float(b["splash"]) > 0.0 and raw > 0:
		for o in foes_near(from.side, e.cell, 1):
			if o.id != e.id:
				hurt(from, o, raw * roundi(float(b["splash"]) * 100.0) / 100, from.data.damage_kind)
				for x: FigurineEffect in b["effects"]:
					if x.kind == FigurineEffect.Kind.PUSH:
						shove(o, from.cell, roundi(x.power), true)
		happened(["splash", e.id, from.id])
	if got > 0:
		powers.struck(from, e, got, blow)
	if got <= 0 or not blow:
		return
	for u: ConquestUnit in [from, e]:
		if u.alive and u.ability and u.ability.aim == A.MOMENTUM and not u.has(&"silence"):
			ConquestAbilities.apply(self, u, u, u.ability.self_effects)
	if e.ability and e.ability.aim == A.WHEN_HIT and beside and from.alive and not e.has(&"silence"):
		hurt(e, from, _damage_of(e, e.ability.effects), e.data.damage_kind)
		ConquestAbilities.apply(self, e, from, e.ability.effects)


## Somebody steps before a weak friend and takes the blow for him.
func _stood_in(from: ConquestUnit, e: ConquestUnit, raw: int) -> ConquestUnit:
	if e.data.role == FigurineData.Role.GUARDIAN or not (e.behind or e.hurt_share() > 500):
		return e
	for g in units:
		if g.side == e.side and g.id != e.id and g.alive and ConquestAbilities.waits(g, A.INTERCEPT) and nav.gap(g.cell, e.cell) <= g.ability.radius:
			ConquestAbilities.moment(self, g, e.cell)
			g.saved += raw
			happened(["guarded", g.id, e.id])
			return g
	return powers.stood_in(from, e, raw)


## What gets through his armor or his magic resistance (`bare`: neither helps). He falls at the end of the tick.
func hurt(from: ConquestUnit, e: ConquestUnit, raw: int, kind: StringName, bare: bool = false, hard: bool = false, pierce: int = 0) -> int:
	if not e.alive:
		return 0
	var worth := roundi(rules.armor_worth * 100.0)
	var plate := e.magic_resist if kind in FigurineData.MAGIC else maxi(e.armor + e.strength_of(&"guard") - e.strength_of(&"broken"), 0)
	plate = plate * (100 - pierce) / 100
	if e.data.role in from.data.strong_against and not kind in ConquestStatus.WOUNDS:
		raw += raw * roundi(rules.strong_worth * 100.0) / 100
	if kind in e.data.weak_to:
		raw += raw * roundi(rules.strong_worth * 100.0) / 100
	var got := maxi(raw if bare else raw * 10000 / (10000 + worth * plate / 100), 1)
	if not e.states.is_empty():
		got = got * (100 + e.strength_of(&"mark") + (e.strength_of(&"brittle") if not kind in FigurineData.MAGIC and not kind in ConquestStatus.WOUNDS else 0)) / 100
		if e.has(&"ward"):
			var less := got * mini(e.strength_of(&"ward"), 75) / 100
			units[e.states[&"ward"][2]].saved += less
			got = maxi(got - less, 1)
	if not kind in ConquestStatus.WOUNDS:
		got = powers.shared(e, got)
	var on_shield := mini(e.shield, got)
	e.shield -= on_shield
	e.health -= got - on_shield
	e.charge_up(got * 100 / e.most * roundi(rules.energy_when_hurt * 100.0) / 100)
	from.dealt += got
	e.taken += got
	if e.health <= 0 and e.slain_by < 0:
		e.slain_by = from.id
	happened(["hurt", e.id, got, hard, from.id, String(kind)])
	if e.health > 0 and e.ability and e.ability.aim == A.WHEN_LOW and e.health * 100 < e.most * roundi(e.ability.power * 100.0) and ConquestAbilities.waits(e, A.WHEN_LOW):
		ConquestAbilities.moment(self, e, e.cell)
	if e.health > 0:
		powers.wounded(e)
	return got


## Healing: half as much for the poisoned, and less and less when a fight drags on (rules.healing_tires).
func heal(from: ConquestUnit, a: ConquestUnit, amount: int) -> void:
	var late := tick / rules.ticks_per_second - roundi(rules.healing_tires)
	if late > 0:
		amount = amount * maxi(100 - late * 5, 0) / 100
	if a.has(&"sick"):
		amount = amount * (100 - mini(a.strength_of(&"sick"), 80)) / 100
	elif a.has(&"poison") or a.has(&"plague"):
		amount /= 2
	var got := mini(amount, a.most - a.health)
	if got <= 0 or a.health <= 0:
		return
	a.health += got
	from.healed += got
	happened(["heal", a.id, got])


func _each_second() -> void:
	for u in units:
		if not u.alive:
			continue
		u.charge_up(roundi(rules.energy_a_second * 100.0))
		ConquestStatus.hurt_wounded(self, u)
		if u.ability and u.ability.aim == A.BESIDE and not u.has(&"silence") and friends_near(u, 1).any(func(o: ConquestUnit) -> bool: return o.id != u.id and not o.behind):
			ConquestAbilities.apply(self, u, u, u.ability.self_effects)
		if u.regen > 0 and u.health > 0 and tick < ticks(rules.healing_tires):
			u.health = mini(u.health + u.regen, u.most)


func _bury() -> void:
	for u in units:
		if not u.alive or u.health > 0:
			continue
		if u.has(&"undying"):
			u.health = 1
			continue
		if ConquestAbilities.waits(u, A.DEATHLESS) or u.uses == 0 and u.ability and u.ability.aim == A.DEATHLESS:
			u.states.clear()
			u.health = 1
			ConquestAbilities.moment(self, u, u.cell)
			happened(["undying", u.id])
			continue
		if powers.last_stand(u):
			continue
		var up := roundi(u.ability.power * 100.0) if u.ability and u.ability.aim == A.RISE else 0
		if u.has(&"laid"):
			u.mind[&"laid"] = true
		elif up > 0 and not u.risen: # once
			u.risen = true
			u.slain_by = -1
			u.states.clear()
			u.health = maxi(u.most * up / 100, 1)
			u.busy = ticks(1.0)
			u.charging = false
			happened(["rise", u.id])
			continue
		u.alive = false
		u.fell_at = tick
		u.health = 0
		u.states.clear()
		nav.clear(u.cell)
		if u.slain_by >= 0:
			units[u.slain_by].kills += 1
			if ConquestAbilities.waits(units[u.slain_by], A.ON_KILL):
				ConquestAbilities.moment(self, units[u.slain_by], u.cell)
		happened(["fall", u.id, u.slain_by])
		if u.ability and u.ability.aim == A.ON_DEATH and not u.risen:
			u.uses += 1
			happened(["use", u.id, String(u.ability.id), u.cell])
			_coming.append({"at": tick + 1, "loose": tick - 1, "from": u.id, "to": -1, "tile": u.cell, "round": u.ability.radius, "raw": _damage_of(u, u.ability.effects), "crit": false, "effects": u.ability.effects, "blow": false, "splash": 0.0, "ability": true})
		powers.fell(u)


## A side has had enough: the other wins.
func give_up(side: int) -> void:
	if not over:
		gave_up = side
		winner = 1 - side
		over = true
		happened(["end", winner])


func _look_for_the_end() -> void:
	var left := [left_of(0), left_of(1)]
	if left[0] > 0 and left[1] > 0:
		if tick < ticks(rules.time_limit):
			return
		out_of_time = true
		var a := strength(0)
		var b := strength(1)
		winner = -1
		if rules.time_up == ConquestRules.TimeUp.STRENGTH and absi(a - b) >= roundi(rules.draw_margin * 1000.0):
			winner = 0 if a > b else 1
	elif left[0] == 0 and left[1] == 0:
		winner = -1
	else:
		winner = 0 if left[0] > 0 else 1
	over = true
	happened(["end", winner])


# ---------------------------------------------------------------- asking

func left_of(side: int) -> int:
	var n := 0
	for u in units:
		n += 1 if u.alive and u.side == side else 0
	return n


## Those of a side still up who fight in front.
func fighters_left(side: int) -> int:
	var n := 0
	for u in units:
		n += 1 if u.alive and u.side == side and not u.behind else 0
	return n


## What is left of an army, of a thousand: its points, each figurine's by its health. The called ones don't count.
func strength(side: int) -> int:
	var sum := 0
	for u in units:
		if u.side == side and u.alive and not u.called:
			sum += u.data.cost * (u.health * 1000 / u.most)
	return sum / maxi(_started[side], 1)


func foes_near(side: int, square: Vector2i, round_: int) -> Array[ConquestUnit]:
	var out: Array[ConquestUnit] = []
	for u in units:
		if u.alive and u.side != side and nav.gap(u.cell, square) <= round_:
			out.append(u)
	return out


func friends_near(u: ConquestUnit, round_: int) -> Array[ConquestUnit]:
	return units.filter(func(a: ConquestUnit) -> bool: return a.alive and a.side == u.side and nav.gap(a.cell, u.cell) <= round_)
