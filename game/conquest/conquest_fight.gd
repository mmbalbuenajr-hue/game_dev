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
## ["react", what, id, radius] (elements)  ["zone", ...], ["gone", ...], ["fell_down", index, kind, side, tile] (ConquestZones)
## ["bones", id of the fallen, id of who uses him]  ["under", id, tile where he will come up]  ["up", id, tile]  ["rune", id, amount]  ["counter", id, id of whom his people is good against]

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
var winner: int = -1 ## the side; -1 a draw
var sides: int = 2
var beaten_at: Array[int] = [] ## each side: the tick at which nobody of it was left (-1: it still stands)
var out_of_time: bool = false
var gave_up: int = -1 ## the side that did
var digest: int = 0 ## of all that has happened: two PCs with the same fight have the same
var events: Array[Array] = []

var _dice := RandomNumberGenerator.new()
var _coming: Array[Dictionary] = [] # blows and shots on their way (`deliver`)
var _at_the_way: Array[ConquestUnit] = [] # those who strike at who walks past
var _posts: Array[ConquestUnit] = [] # those who keep watch for who comes near
var _guests: Array[ConquestUnit] = [] # called ones who go again
var _started := PackedInt32Array() # each side's points at the start
var _brought := PackedInt32Array() # each seat's


static func between(first: ConquestArmy, second: ConquestArmy, seed_: int, rules_: ConquestRules = null) -> ConquestFight:
	return among([first, second], seed_, rules_ if rules_ else ConquestBook.rules())


## Everybody's army, by seat; `rules_.teams` says who fights on whose side.
static func among(armies: Array, seed_: int, rules_: ConquestRules) -> ConquestFight:
	var f := ConquestFight.new()
	f.rules = rules_
	f._make_sides(rules_.sides(), armies.size())
	var turns: Array[int] = []
	if rules_.is_big():
		for side in f.sides:
			turns.append(rules_.spots[rules_.teams.find(side)].x)
	f.nav = ConquestNav.new(f.rules.board, f.sides, turns)
	f.seed_used = seed_
	f._dice.seed = seed_
	var order: Array = range(armies.size())
	if rules_.is_big(): # where two are equal the first is taken: the dice say who that is, so that no seat is better
		for i in range(order.size() - 1, 0, -1):
			var j := f._dice.randi_range(0, i)
			var other: int = order[i]
			order[i] = order[j]
			order[j] = other
	for seat: int in order:
		var army: ConquestArmy = armies[seat]
		var side := rules_.teams[seat]
		var more := ConquestSynergies.bonuses(army)
		if f.powers == null:
			f.powers = ConquestPowers.new(f)
		var first_id := f.units.size()
		for i in army.units.size():
			var d := ConquestBook.unit(army.units[i]["id"])
			f._add(d, side, ConquestDeployment.on_board(army.units[i]["cell"], seat, f.rules), more[i]).seat = seat
			f._started[side] += d.cost
			f._brought[seat] += d.cost
		f.powers.join(side, army, first_id)
	f.powers.begin()
	return f


## A fight on a small board of its own, set up by hand (the book's pictures): nobody has bonuses unless `join` is asked for them.
static func empty(seed_: int, rules_: ConquestRules) -> ConquestFight:
	var f := ConquestFight.new()
	f.rules = rules_
	f._make_sides(2, 2)
	f.nav = ConquestNav.new(rules_.board)
	f.seed_used = seed_
	f._dice.seed = seed_
	f.powers = ConquestPowers.new(f)
	return f


func _make_sides(n: int, seats: int) -> void:
	sides = n
	_started.resize(n)
	_brought.resize(seats)
	beaten_at.resize(n)
	beaten_at.fill(-1)


## All sides but this one.
func others(side: int) -> Array[int]:
	var out: Array[int] = []
	for i in sides:
		if i != side:
			out.append(i)
	return out


## A wall of `side` that keeps all the others off a tile comes (1) or goes (-1).
func shut_out(c: Vector2i, side: int, by: int) -> void:
	for o in sides:
		if o != side:
			nav.shut(c, o, by)


## Where somebody of that side comes in from outside, over the edge behind them.
func way_in(side: int, near: Vector2i) -> Vector2i:
	if not rules.is_big():
		return Vector2i(near.x, rules.board.y - 1 if side == 0 else 0)
	var spot := rules.spots[rules.teams.find(side)]
	return [Vector2i(near.x, rules.board.y - 1), Vector2i(0, near.y), Vector2i(0, near.y), Vector2i(near.x, 0), Vector2i(rules.board.x - 1, near.y), Vector2i(rules.board.x - 1, near.y)][spot.x]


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
	if u.ability and u.ability.aim == A.ENTER:
		_posts.append(u)
	nav.put(u.id, cell)
	return u


## Somebody called into the fight.
func call_in(d: FigurineData, side: int, cell: Vector2i, by: int, lasts: float = 0.0) -> ConquestUnit:
	var u := _add(d, side, cell)
	if lasts > 0.0:
		u.lasts = ticks(lasts)
		_guests.append(u)
	u.called = true
	u.caller = by
	u.seat = units[by].seat if by >= 0 else rules.teams.find(side)
	u.busy = ticks(0.5)
	powers.called(u)
	happened(["called", u.id])
	return u


## A false copy of somebody: it looks like him and takes hits, no more.
func copy_of(u: ConquestUnit, cell: Vector2i, by: int, lasts: float, health: int) -> ConquestUnit:
	var n := call_in(u.data, u.side, cell, by, lasts)
	n.illusion = true
	n.ability = null
	n.energy_max = 0
	n.most = maxi(u.most * health / 100, 1)
	n.health = n.most
	n.damage = u.damage / 20
	_at_the_way.erase(n)
	_posts.erase(n)
	return n


## His fallen of one side who could stand up again, those who fell first at the front.
func fallen(side: int) -> Array[ConquestUnit]:
	var out: Array[ConquestUnit] = []
	for u in units:
		if not u.alive and u.side == side and not u.called and not u.risen and not u.eaten and not u.mind.has(&"laid"):
			out.append(u)
	out.sort_custom(func(a: ConquestUnit, b: ConquestUnit) -> bool: return a.fell_at < b.fell_at if a.fell_at != b.fell_at else a.id < b.id)
	return out


## A fallen one stands up again as a weak copy of himself: once, and nobody can raise him a second time.
func raise(u: ConquestUnit, health: int) -> bool:
	var to := u.cell if nav.is_free(u.cell, u.side) else nav.free_by(u.cell, u.cell, u.side, 2)
	if u.alive or u.risen or u.eaten or to.x < 0:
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
	for u in _guests:
		u.lasts -= 1
		if u.lasts <= 0 and u.alive and u.lasts > -3:
			u.health = 0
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
		if u.has(&"under"):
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
		if not u.ability.effects.is_empty(): # "That one!"
			ConquestAbilities.apply(self, u, units[u.target], u.ability.effects)
		return
	var e := units[u.target]
	var rooted := u.has(&"root") or u.data.move_speed <= 0.0
	if u.has(&"rally") and not rooted and not u.has(&"taunt"): # to whoever called him
		var by := units[u.states[&"rally"][2]]
		if by.alive and nav.gap(u.cell, by.cell) > 1:
			var to := nav.step(u.cell, by.cell, 1, u.side)
			if to != u.cell:
				go(u, to)
				return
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
		if u.data.move_speed <= 0.0:
			_take_any(u)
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
	if u.has(&"prey") and u.moving > 0: # he runs, and that makes his hunter quicker
		var by := units[u.states[&"prey"][2]]
		if by.alive and nav.gap(by.cell, to) > nav.gap(by.cell, from):
			ConquestStatus.give(self, by, &"swift", 1.5, 0.8, by)
			ConquestStatus.give(self, by, &"haste", 1.5, 0.3, by)
	if u.ability and u.ability.aim == A.TRAIL and ConquestAbilities.waits(u, A.TRAIL) and not foes_near(u.side, from, 4).is_empty():
		ConquestAbilities.moment(self, u, from)
		for x in u.ability.effects:
			zones.lay(self, x.status, u, from, 0, ticks(x.seconds))
	if u.charging and not u.ability.on_the_way.is_empty():
		for o in foes_near(u.side, to, 1):
			if o.id != u.target and not (u.mind[&"way"] as Array).has(o.id):
				(u.mind[&"way"] as Array).append(o.id)
				happened(["spark", u.id, o.id])
				deliver(u, u.ability.on_the_way, o.id, o.cell, 0, 1, 0)


## Whoever keeps watch over the tiles beside him strikes at who walks there.
func _passed(u: ConquestUnit, from: Vector2i, to: Vector2i) -> void:
	for e in _at_the_way:
		if e.side == u.side or not ConquestAbilities.waits(e, A.PASSING):
			continue
		if nav.gap(e.cell, from) <= e.data.attack_range and not (nav.gap(e.cell, to) < nav.gap(e.cell, from)) or nav.gap(e.cell, to) <= 1 and e.target != u.id:
			ConquestAbilities.moment(self, e, to)
			deliver(e, e.ability.effects, u.id, to, 0, 2, 0)
	for e in _posts:
		if e.side != u.side and ConquestAbilities.waits(e, A.ENTER) and nav.gap(e.cell, to) <= e.ability.radius and nav.gap(e.cell, from) > e.ability.radius:
			ConquestAbilities.moment(self, e, to)
			ConquestAbilities.apply(self, e, u, e.ability.effects)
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
	u.mind[&"way"] = []
	u.target = e.id
	u.think = ticks(2.0)
	watched(u, e)


## Somebody jumps or rides at `e`: who keeps watch there is ready for him.
func watched(u: ConquestUnit, e: ConquestUnit) -> void:
	for g in units: # guardians near turn round and hold him by the coat
		if g.alive and g.side == e.side and g.data.role == FigurineData.Role.GUARDIAN and g.id != e.id and not g.is_held() and nav.gap(g.cell, e.cell) <= 2:
			g.target = u.id
			g.think = ticks(2.5)
			ConquestStatus.give(self, u, &"slow", 1.5, 0.3, g)
	for w in units:
		if w.side == e.side and ConquestAbilities.waits(w, A.WATCH) and nav.gap(w.cell, e.cell) <= w.ability.radius:
			ConquestAbilities.moment(self, w, u.cell)
			ConquestAbilities.apply(self, w, u, w.ability.effects)
			w.target = u.id
			w.think = ticks(1.5)
			return


## Pushed or pulled, a tile at a time, as far as there is room. Then he stands firm for a while: nobody is thrown about for ever.
func shove(u: ConquestUnit, by: Vector2i, tiles: int, away: bool) -> bool:
	if not u.alive or u.has(&"firm") or u.has(&"undying") or u.has(&"defiant") or u.has(&"under") or u.data.move_speed <= 0.0 or u.data.rarity == FigurineData.Rarity.MYTHIC:
		return false
	var from := u.cell
	for i in tiles:
		var best := u.cell
		var most := ConquestHex.apart(u.cell, by)
		for c in nav.ways(u.cell, by, u.side):
			var far := ConquestHex.apart(c, by)
			if nav.is_free(c, u.side) and (far > most if away else far < most):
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
		if u.run >= (1 if u.ability and u.ability.reach < 6 else 2):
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
	_coming.append({"at": tick + wait + fly, "loose": tick + wait, "from": u.id, "to": to, "tile": tile, "round": round_, "raw": _damage_of(u, effects) * u.boost / 100 * (100 - u.strength_of(&"dull")) / 100, "crit": false, "effects": effects,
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
				if x.kind == FigurineEffect.Kind.ZONE and b["ability"] and from.ability.aim in [A.AREA, A.BURROW]:
					zones.lay(self, x.status, from, b["tile"], int(b["round"]) + (1 if from.boost > 100 else 0), ticks(x.seconds) * from.boost / 100, from.boost)
		if int(b["to"]) < 0 and whom.size() > 2: # the closer they stand together, the worse it is
			b["raw"] = int(b["raw"]) * (100 + mini(whom.size() - 2, 4) * 9) / 100
		if b["ability"] and from.data.damage_kind == &"fire" and int(b["raw"]) > 0:
			zones.lit(self, from, b["tile"], b["round"])
		for e in whom:
			_reach(from, e, b)
	_coming = still


## A blow, a shot or an ability is there.
func _reach(from: ConquestUnit, e: ConquestUnit, b: Dictionary) -> void:
	if not e.alive or e.has(&"under") or e.has(&"hidden") and not b["ability"]:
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
	if raw * 100 >= e.most * 9 and ConquestAbilities.waits(e, A.ABSORB): # she takes the worst of it on her shield, and hits back
		e.saved += raw * 45 / 100
		raw = raw * 55 / 100
		ConquestAbilities.moment(self, e, from.cell)
		if beside and from.alive:
			deliver(e, e.ability.effects, from.id, from.cell, 0, 4, 0)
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
	if not e.alive or e.has(&"under"):
		return 0
	var worth := roundi(rules.armor_worth * 100.0)
	var plate := e.magic_resist if kind in FigurineData.MAGIC else maxi(e.armor + e.strength_of(&"guard") - e.strength_of(&"broken"), 0)
	plate = plate * (100 - pierce) / 100
	if not kind in ConquestStatus.WOUNDS:
		raw = raw * (100 + powers.edge(from, e)) / 100
	if e.data.role in from.data.strong_against and not kind in ConquestStatus.WOUNDS:
		raw += raw * roundi(rules.strong_worth * 100.0) / 100
	if kind in e.data.weak_to:
		raw += raw * roundi(rules.strong_worth * 100.0) / 100
	if not kind in FigurineData.MAGIC and not kind in ConquestStatus.WOUNDS and raw * 100 >= e.most * 14 and (e.has(&"freeze") or e.strength_of(&"chill") >= 30): # so cold that a heavy hit cracks him
		raw += raw / 5
		if tick >= int(e.mind.get(&"cracked", 0)):
			e.mind[&"cracked"] = tick + ticks(3.0)
			happened(["react", "crack", e.id, 0])
	var got := maxi(raw if bare else raw * 10000 / (10000 + worth * plate / 100), 1)
	if not e.states.is_empty():
		got = got * (100 + e.strength_of(&"mark") + (e.strength_of(&"brittle") if not kind in FigurineData.MAGIC and not kind in ConquestStatus.WOUNDS else 0)) / 100
		if e.has(&"ward"):
			var less := got * mini(e.strength_of(&"ward"), 75) / 100
			units[e.states[&"ward"][2]].saved += less
			got = maxi(got - less, 1)
		if e.has(&"runed") and kind in FigurineData.MAGIC:
			var less := got * mini(e.strength_of(&"runed"), 70) / 100
			units[e.states[&"runed"][2]].saved += less
			got = maxi(got - less, 1)
		if e.has(&"bones") and not kind in ConquestStatus.WOUNDS:
			got = maxi(got * (100 - mini(e.strength_of(&"bones"), 48)) / 100, 1)
		if e.has(&"burden") and not kind in ConquestStatus.WOUNDS:
			got = _carried(from, e, got)
	if e.rune > 0 and kind in FigurineData.MAGIC:
		var on_rune := mini(e.rune, got)
		e.rune -= on_rune
		got = maxi(got - on_rune, 1)
		happened(["rune", e.id, e.rune])
	if e.bonds.has(&"free_company"):
		got = maxi(got * (100 - int(e.bonds[&"free_company"]["less"])) / 100, 1)
	elif e.bonds.has(&"alliance"):
		got = maxi(got * (100 - int(e.bonds[&"alliance"]["less"])) / 100, 1)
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
		if kind == &"fire" and e.has(&"ember"):
			_heat(e, got)
	return got


## A pilgrim takes his share of it, as long as he can bear it. It hurts him less than it would have hurt the other.
func _carried(from: ConquestUnit, e: ConquestUnit, got: int) -> int:
	var by := units[e.states[&"burden"][2]]
	if not by.alive or by.id == e.id or by.hurt_share() > 850:
		return got
	var part := got * mini(e.strength_of(&"burden"), 60) / 100
	var his := part * 6 / 10
	by.health = maxi(by.health - his, 1)
	by.taken += his
	by.saved += part
	if part >= 100:
		happened(["hurt", by.id, his, false, from.id, "bleed"])
	return maxi(got - part, 1)


## The mark of the burning palm: enough fire, and it bursts.
func _heat(e: ConquestUnit, got: int) -> void:
	var by := units[e.states[&"ember"][2]]
	e.mind[&"heat"] = int(e.mind.get(&"heat", 0)) + got
	if int(e.mind[&"heat"]) < by.damage * 13 / 10:
		return
	var strength_ := e.strength_of(&"ember")
	e.mind[&"heat"] = 0
	ConquestStatus.end(self, e, &"ember")
	happened(["react", "ember", e.id, 1])
	for o in foes_near(by.side, e.cell, 1):
		hurt(by, o, by.damage * strength_ / 100, &"fire")


## Under the ground: where he will come up is chosen now, and everybody can see it.
func went_under(u: ConquestUnit, for_: int) -> void:
	var at := ConquestAbilities._thickest(self, u, u.ability, []) if u.ability else Vector2i(-1, -1)
	u.mind[&"up_at"] = at if at.x >= 0 else u.cell
	u.moving = 0
	u.charging = false
	ConquestStatus.give(self, u, &"hidden", float(for_) / rules.ticks_per_second, 0.0, u)
	happened(["under", u.id, u.mind[&"up_at"]])
	zones.lay(self, &"tremor", u, u.mind[&"up_at"], u.ability.radius if u.ability else 1, for_)


func come_up(u: ConquestUnit) -> void:
	var at: Vector2i = u.mind.get(&"up_at", u.cell)
	var to := at if nav.is_free(at, u.side) else nav.free_by(at, u.cell, u.side, 2)
	if to.x >= 0:
		nav.move(u.id, u.cell, to)
		u.cell = to
	u.busy = ticks(0.6)
	happened(["up", u.id, u.cell])
	if u.ability:
		deliver(u, u.ability.effects, -1, at, u.ability.radius, 1, 0)


## Healing: a third as much for the poisoned, and less and less when a fight drags on (rules.healing_tires).
func heal(from: ConquestUnit, a: ConquestUnit, amount: int) -> void:
	var late := tick / rules.ticks_per_second - roundi(rules.healing_tires)
	if late > 0:
		amount = amount * maxi(100 - late * 5, 0) / 100
	if a.has(&"sick"):
		amount = amount * (100 - mini(a.strength_of(&"sick"), 80)) / 100
	elif a.has(&"poison") or a.has(&"plague"):
		amount = amount * 35 / 100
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
			for x in u.ability.effects:
				if x.kind == FigurineEffect.Kind.ZONE and ConquestAbilities.may_shut_for(self, u.side, u.cell):
					zones.lay(self, x.status, u, u.cell, 0, ticks(x.seconds))
		powers.fell(u)
		if not u.called:
			_mourn(u)


## Some grow strong, or terrible, when their friends fall.
func _mourn(u: ConquestUnit) -> void:
	for w in units:
		if w.alive and w.side == u.side and w.ability and w.ability.aim == A.FRIEND_FALLS and nav.gap(w.cell, u.cell) <= w.ability.radius:
			w.mind[&"mourns"] = int(w.mind.get(&"mourns", 0)) + 1
			if int(w.mind[&"mourns"]) >= w.ability.count and ConquestAbilities.waits(w, A.FRIEND_FALLS):
				w.mind[&"mourns"] = 0
				ConquestAbilities.moment(self, w, w.cell)
				if not w.ability.effects.is_empty():
					deliver(w, w.ability.effects, -1, w.cell, w.ability.friend_radius, 5, 0)


## A side has had enough: the other wins (only where two fight; in a larger battle an army fights on without its owner).
func give_up(side: int) -> void:
	if not over:
		gave_up = side
		winner = 1 - side
		over = true
		happened(["end", winner])


func _look_for_the_end() -> void:
	if sides > 2:
		_look_for_the_last()
		return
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


## Three or four sides: whoever is left alone has won; when time is up the strongest.
func _look_for_the_last() -> void:
	var up: Array[int] = []
	for side in sides:
		if left_of(side) > 0:
			up.append(side)
		elif beaten_at[side] < 0:
			beaten_at[side] = tick
	if up.size() > 1:
		if tick < ticks(rules.time_limit):
			return
		out_of_time = true
		up.sort_custom(func(a: int, b: int) -> bool: return strength(a) > strength(b) if strength(a) != strength(b) else a < b)
		winner = up[0] if rules.time_up == ConquestRules.TimeUp.STRENGTH and strength(up[0]) - strength(up[1]) >= roundi(rules.draw_margin * 1000.0) else -1
	else:
		winner = up[0] if up.size() == 1 else -1
	over = true
	happened(["end", winner])


# ---------------------------------------------------------------- asking

func left_of(side: int) -> int:
	var n := 0
	for u in units:
		n += 1 if u.alive and u.side == side and u.data.move_speed > 0.0 and not u.illusion else 0 # (a machine or a false copy alone wins nothing)
	return n


func foes_left(side: int) -> int:
	var n := 0
	for o in sides:
		n += left_of(o) if o != side else 0
	return n


## The same as `strength` for one player's own army.
func strength_of_seat(seat: int) -> int:
	var sum := 0
	for u in units:
		if u.seat == seat and u.alive and not u.called:
			sum += u.data.cost * (u.health * 1000 / u.most)
	return sum / maxi(_brought[seat], 1)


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
