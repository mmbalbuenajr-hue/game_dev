class_name ConquestAbilities
extends RefCounted
## How abilities reach whom they are for. `use` is asked whenever one is ready: true if it was worth using now and was used.
## The ones that wait for their moment are set off from ConquestFight (`moment`). An ability never sets off another one.

const A := FigurineAbility.Aim
const K := FigurineEffect.Kind
const R := FigurineData.Role
const DARK: Array[StringName] = [&"undead", &"forsaken", &"ancient"]


## Is `o` like that, as seen by `u`? A people, a class or one of the words below; "" is everybody.
static func fits(f: ConquestFight, u: ConquestUnit, o: ConquestUnit, only: StringName) -> bool:
	match only:
		&"":
			return true
		&"hurt":
			return o.hurt_share() > 667
		&"hurt_a_bit":
			return o.hurt_share() > 250
		&"wounded":
			return o.hurt_share() > 400
		&"held":
			return o.is_held() or o.has(&"root") or o.has(&"slow")
		&"chilled":
			return o.has(&"chill") or o.has(&"freeze")
		&"alone":
			return not f.units.any(func(a: ConquestUnit) -> bool: return a.alive and a.side == o.side and a.id != o.id and f.nav.gap(a.cell, o.cell) <= 1)
		&"shared":
			return f.units.any(func(a: ConquestUnit) -> bool: return a.alive and a.side == u.side and a.id != u.id and a.target == o.id)
		&"pack":
			return f.units.any(func(a: ConquestUnit) -> bool: return a.alive and a.side == u.side and a.id != u.id and a.target == o.id and _is_beast(a))
		&"behind":
			return o.target != u.id
		&"guarded":
			return o.shield > 0 or o.has(&"ward") or o.has(&"guard") or o.has(&"cover")
		&"covered": # a friend stands between them, beside him
			return f.units.any(func(a: ConquestUnit) -> bool: return a.alive and a.side == u.side and a.id != u.id and not a.behind and f.nav.gap(a.cell, u.cell) <= 1)
		&"called":
			return o.called
		&"mobile":
			return o.data.role in [R.CAVALRY, R.ASSASSIN, R.MONSTER]
		&"magic":
			return o.data.is_magic()
		&"far":
			return f.nav.gap(u.cell, o.cell) > 1
		&"front":
			return not o.behind
		&"beast":
			return _is_beast(o)
		&"dark":
			return o.data.factions().any(func(p: StringName) -> bool: return p in DARK)
		&"common":
			return o.data.rarity == FigurineData.Rarity.COMMON
	return only in o.data.factions() or String(only) == o.data.role_name().to_lower()


static func _is_beast(a: ConquestUnit) -> bool:
	return a.data.role == R.MONSTER or a.data.faction == &"wildfolk" and a.data.role == R.ASSASSIN or a.data.id == &"war_hound"


static func use(f: ConquestFight, u: ConquestUnit) -> bool:
	var a := u.ability
	if a.most_uses > 0 and u.uses >= a.most_uses:
		return false
	var e := f.units[u.target]
	var far := f.nav.gap(u.cell, e.cell)
	var windup := f.ticks(a.cast if a.cast > 0.0 else f.rules.windup)
	if a.needs != &"" and not fits(f, u, e, a.needs):
		return false
	u.boost = 100
	match a.aim:
		A.TARGET:
			if far > a.reach:
				return false
			_show(f, u, e.cell)
			for i in a.count:
				f.deliver(u, a.effects, e.id, e.cell, 0, windup + i * 4, _fly(f, u, far, a))
		A.AREA:
			var taken: Array[Vector2i] = []
			for i in a.count:
				var best := _thickest(f, u, a, taken)
				if best.x < 0:
					break
				taken.append(best)
			if taken.is_empty():
				return false
			if a.radius > 0 and f.foes_near(u.side, taken[0], a.radius).size() < 2 and u.waited < f.ticks(2.0) and f.foes_left(u.side) > 2:
				u.waited += ConquestFight.LOOK # rather for two than for one
				return false
			_show(f, u, taken[0])
			for best in taken:
				f.deliver(u, a.effects, -1, best, a.radius, windup, _fly(f, u, f.nav.gap(u.cell, best), a))
		A.AROUND:
			var near := f.foes_near(u.side, u.cell, a.radius)
			if near.is_empty() or (near.size() < 2 and u.waited < f.ticks(1.5)):
				u.waited += ConquestFight.LOOK
				return false
			_show(f, u, u.cell)
			f.deliver(u, a.effects, -1, u.cell, a.radius, windup, 0)
		A.LINE:
			if far > a.reach:
				return false
			var hit := _on_the_line(f, u, e, a)
			if hit.size() < 2 and u.waited < f.ticks(1.5):
				u.waited += ConquestFight.LOOK
				return false
			_show(f, u, e.cell)
			f.happened(["line", u.id, e.cell, a.reach])
			for o in hit:
				f.deliver(u, a.effects, o.id, o.cell, 0, windup + f.nav.gap(u.cell, o.cell), 0)
		A.PASSAGE:
			if u.has(&"root") or far > 2:
				return false
			var to := _beyond(f, u, e, a.reach)
			if to.x < 0:
				u.waited += ConquestFight.LOOK
				if u.waited < f.ticks(2.0) or far > 1:
					return false
				to = u.cell # (no way through: he does it where he stands)
			_show(f, u, to)
			var way := ConquestHex.line(u.cell, to)
			var met: Array[ConquestUnit] = [e]
			for c in way:
				if not f.nav.inside(c):
					continue
				for o in f.foes_near(u.side, c, 0 if c == u.cell or c == to else 1):
					if not o in met and (f.nav.gap(o.cell, c) == 0 or met.size() < a.count):
						met.append(o)
			for o in met:
				f.deliver(u, a.effects, o.id, o.cell, 0, f.ticks(0.2), 0)
			for x in a.effects:
				if x.kind == K.ZONE:
					for c in way:
						f.zones.lay(f, x.status, u, c, 0, f.ticks(x.seconds) * u.boost / 100)
			if to != u.cell:
				f.jump(u, to)
		A.FRIEND:
			var who := ConquestBrain.most_hurt(f, u)
			if who < 0 or f.nav.gap(u.cell, f.units[who].cell) > a.reach or not fits(f, u, f.units[who], a.friends_are):
				return false
			_show(f, u, f.units[who].cell)
			apply(f, u, f.units[who], a.effects)
		A.FRIENDS:
			if f.foes_near(u.side, u.cell, a.radius + 2).is_empty():
				return false
			_show(f, u, u.cell)
			for o in f.friends_near(u, a.radius):
				if o.id == u.id or fits(f, u, o, a.friends_are):
					apply(f, u, o, a.effects)
		A.CHARGE:
			if u.has(&"root") or u.has(&"slow") or u.has(&"chill"):
				return false
			if far > a.reach + 2:
				return false
			if far < (2 if a.reach < 6 else 3) or f.nav.steps_to(u.cell, e.cell, 1, u.side) > far + 2: # no room to ride: a hard blow all the same, but no more
				if far > 1:
					return false
				u.waited += ConquestFight.LOOK
				if u.waited < f.ticks(2.0):
					return false
				_show(f, u, e.cell)
				f.strike(u, e, 140)
				return true
			_show(f, u, e.cell)
			f.set_off(u, e)
			return true
		A.LEAP:
			if far > a.reach or (u.has(&"root") and far > 1):
				return false
			if far > 1:
				var to := f.nav.free_by(e.cell, u.cell, u.side)
				if to.x < 0:
					return false
				_show(f, u, to)
				f.jump(u, to)
				windup += f.ticks(0.3)
				f.watched(u, e)
			else:
				_show(f, u, e.cell)
			f.happened(["strike", u.id, e.id, windup])
			f.deliver(u, a.effects, e.id, e.cell, 0, windup, 0)
		A.SELF:
			if a.needs == &"" and far > maxi(u.data.attack_range, 2) or a.needs == &"far" and far > 4: # when the fight reaches him
				return false
			_show(f, u, u.cell)
			apply(f, u, u, a.effects)
		A.GROUND:
			if f.foes_near(u.side, u.cell, maxi(a.reach, a.radius) + 1).is_empty():
				return false
			var tile := u.cell
			if a.where != &"":
				var who := _friend(f, u, a)
				if who == null:
					u.waited += ConquestFight.LOOK
					return false
				tile = who.cell
			elif a.reach > 0:
				tile = _before(f, u, e)
			_show(f, u, tile)
			for x in a.effects:
				_do(f, u, u, x, tile, a.radius)
		A.CHAIN:
			if far > a.reach:
				return false
			_show(f, u, e.cell)
			var hit: Array[int] = [e.id]
			var last := e
			while last:
				f.deliver(u, a.effects, last.id, last.cell, 0, windup + (hit.size() - 1) * 2, 0)
				if hit.size() > 1:
					f.happened(["spark", hit[-2], last.id])
				var next: ConquestUnit = null
				if hit.size() < a.count:
					for o in f.foes_near(u.side, last.cell, 2):
						if not o.id in hit and (next == null or ConquestHex.apart(o.cell, last.cell) < ConquestHex.apart(next.cell, last.cell)):
							next = o
				if next:
					hit.append(next.id)
				last = next
		A.CALL:
			if not _may_call(f, u):
				return false
			_show(f, u, u.cell)
		A.RETREAT:
			if f.foes_near(u.side, u.cell, 1).is_empty() or u.has(&"root") or not _may_call(f, u):
				return false
			var to := _away(f, u, a.reach)
			if to == u.cell:
				return false
			_show(f, u, to)
			var was := u.cell
			f.jump(u, to)
			var d := f.call_in(ConquestBook.unit(a.summons), u.side, was, u.id)
			d.busy = 0
			for o in f.foes_near(u.side, was, a.radius):
				apply(f, d, o, a.effects)
		A.RAISE:
			var dead := f.fallen(u.side)
			if dead.is_empty() or u.raised >= f.rules.most_called or (dead.size() < a.count and u.waited < f.ticks(3.0)):
				u.waited += ConquestFight.LOOK
				return false
			_show(f, u, dead[0].cell)
			for i in mini(a.count, dead.size()):
				if f.raise(dead[i], roundi(a.power * 100.0) * u.boost / 100):
					u.raised += 1
		A.HERD:
			if not _herd(f, u, e, a):
				u.waited += ConquestFight.LOOK
				return false
		A.BONES:
			if not _use_bones(f, u, e, a):
				u.waited += ConquestFight.LOOK
				return false
		A.WALLS:
			if f.foes_near(u.side, u.cell, a.reach).is_empty() or not _build(f, u, a):
				u.waited += ConquestFight.LOOK
				return false
		A.MIRROR:
			if not _may_call(f, u) or not _mirror(f, u, a):
				u.waited += ConquestFight.LOOK
				return false
		A.BURROW:
			if u.has(&"root") or _thickest(f, u, a, []).x < 0:
				return false
			_show(f, u, u.cell)
			var down := FigurineEffect.new()
			down.kind = K.STATUS
			down.status = &"under"
			down.seconds = a.power
			var only: Array[FigurineEffect] = [down]
			f.deliver(u, only, u.id, u.cell, 0, windup, 0)
		_:
			return false
	if a.summons != &"" and not a.aim in [A.RETREAT, A.BONES] and _may_call(f, u):
		_call(f, u, e)
	_the_rest(f, u, a)
	u.waited = 0
	u.busy = windup + f.ticks(0.2)
	return true


## One that waits for its moment: is it ready now?
static func waits(u: ConquestUnit, aim: FigurineAbility.Aim) -> bool:
	return u.ability != null and u.ability.aim == aim and u.ability_left <= 0 and u.alive and not u.is_held() and not u.has(&"silence") and not u.has(&"under") and not (u.ability.most_uses > 0 and u.uses >= u.ability.most_uses)


## Its moment has come: it is shown, and he and his friends get what is theirs. `at`: where.
static func moment(f: ConquestFight, u: ConquestUnit, at: Vector2i) -> void:
	u.boost = 100
	u.ability_left = f.ticks(maxf(u.ability.cooldown, 0.5))
	_show(f, u, at)
	_the_rest(f, u, u.ability)


static func _the_rest(f: ConquestFight, u: ConquestUnit, a: FigurineAbility) -> void:
	for x in a.self_effects:
		_do(f, u, u, x, u.cell, a.radius)
	if not a.friend_effects.is_empty():
		for o in f.friends_near(u, a.friend_radius):
			if fits(f, u, o, a.friends_are):
				apply(f, u, o, a.friend_effects)
	if not a.foe_effects.is_empty():
		for o in f.foes_near(u.side, u.cell, a.friend_radius):
			apply(f, u, o, a.foe_effects)


## All of it for one who is reached (damage aside: that travels with the blow, ConquestFight.deliver).
static func apply(f: ConquestFight, u: ConquestUnit, o: ConquestUnit, effects: Array[FigurineEffect], tile: Vector2i = Vector2i(-1, -1)) -> void:
	for x in effects:
		if x.kind != K.DAMAGE and x.kind != K.ZONE and (x.only == &"" or fits(f, u, o, x.only)):
			_do(f, u, o, x, tile)


static func _do(f: ConquestFight, u: ConquestUnit, o: ConquestUnit, x: FigurineEffect, tile: Vector2i = Vector2i(-1, -1), radius: int = 0) -> void:
	match x.kind:
		K.HEAL:
			f.heal(u, o, roundi(u.damage * x.power) * u.boost / 100)
		K.SHIELD: # (shields don't pile up)
			o.shield = maxi(o.shield, roundi(o.most * x.power) * u.boost / 100)
			f.happened(["shield", o.id, o.shield])
		K.SACRIFICE:
			var gives := mini(roundi(o.health * x.power), o.health - 1)
			if gives > 0:
				o.health -= gives
				f.happened(["hurt", o.id, gives, false, o.id, "bleed"])
		K.STATUS:
			ConquestStatus.give(f, o, x.status, x.seconds * u.boost / 100.0, x.power, u)
		K.PUSH:
			f.shove(o, u.cell, roundi(x.power), true)
		K.PULL:
			f.shove(o, tile if tile.x >= 0 else u.cell, roundi(x.power), false)
		K.CLEANSE:
			if ConquestStatus.cleanse(f, o) > 0:
				f.happened(["clean", o.id])
		K.PURGE:
			if ConquestStatus.purge(f, o) > 0:
				f.happened(["purged", o.id])
		K.DRAIN:
			o.energy = roundi(o.energy * (1.0 - x.power))
		K.BREAK:
			f.zones.cut_down(f, u.side, o.cell, 1)
		K.RUNE:
			o.rune = maxi(o.rune, roundi(o.most * x.power) * u.boost / 100)
			f.happened(["rune", o.id, o.rune])
		K.ZONE:
			f.zones.lay(f, x.status, u, tile, radius + (1 if u.boost > 100 and radius > 0 else 0), f.ticks(x.seconds) * u.boost / 100, u.boost)


# ---------------------------------------------------------------- choosing where

## The tile within reach where it hits the most; those who are held already count double: they can't get away.
static func _thickest(f: ConquestFight, u: ConquestUnit, a: FigurineAbility, taken: Array[Vector2i]) -> Vector2i:
	var best := Vector2i(-1, -1)
	var most := 0
	for o in f.foes_near(u.side, u.cell, a.reach):
		if taken.any(func(c: Vector2i) -> bool: return f.nav.gap(c, o.cell) <= a.radius * 2):
			continue
		var n := 1 if o.id == u.target else 0
		for p in f.foes_near(u.side, o.cell, a.radius):
			n += 14 if p.is_held() or p.has(&"root") or p.has(&"mark") else 10
		if n > most:
			most = n
			best = o.cell
	return best


static func _on_the_line(f: ConquestFight, u: ConquestUnit, e: ConquestUnit, a: FigurineAbility) -> Array[ConquestUnit]:
	var out: Array[ConquestUnit] = []
	var way := ConquestHex.line(u.cell, e.cell, a.reach)
	for o in f.units:
		if o.alive and o.side != u.side and not o.has(&"hidden") and way.any(func(c: Vector2i) -> bool: return c != u.cell and f.nav.inside(c) and f.nav.gap(c, o.cell) < a.radius):
			out.append(o)
	return out


## The furthest free tile behind the enemy, on the line through him.
static func _beyond(f: ConquestFight, u: ConquestUnit, e: ConquestUnit, reach: int) -> Vector2i:
	var way := ConquestHex.line(u.cell, e.cell, reach)
	for i in range(way.size() - 1, 0, -1):
		if f.nav.inside(way[i]) and f.nav.gap(u.cell, way[i]) > f.nav.gap(u.cell, e.cell) and f.nav.is_free(way[i], u.side):
			return way[i]
	return Vector2i(-1, -1)


## A free tile between him and the enemy, or under the enemy's feet.
static func _before(f: ConquestFight, u: ConquestUnit, e: ConquestUnit) -> Vector2i:
	var next := f.nav.step(e.cell, u.cell, 1, e.side)
	return next if f.nav.is_free(next) and next != e.cell else e.cell


## Where he is furthest from all enemies near, within `reach`.
static func _away(f: ConquestFight, u: ConquestUnit, reach: int) -> Vector2i:
	var near := f.foes_near(u.side, u.cell, reach + 2)
	var best := u.cell
	var most := ConquestBrain._danger(u.cell, near) * 1024
	for y in f.rules.board.y:
		for x in f.rules.board.x:
			var c := Vector2i(x, y)
			if f.nav.gap(c, u.cell) <= reach and f.nav.is_free(c, u.side):
				var n := ConquestBrain._danger(c, near) * 1024 - f.nav.rank(c, u.side)
				if n > most:
					most = n
					best = c
	return best


static func _may_call(f: ConquestFight, u: ConquestUnit) -> bool:
	var here := 0
	var ever := 0
	for o in f.units:
		if o.caller == u.id:
			ever += 1
			here += 1 if o.alive else 0
	return not u.called and here < maxi(u.ability.calls, u.ability.count) and ever + u.ability.count <= f.rules.most_called


static func _call(f: ConquestFight, u: ConquestUnit, e: ConquestUnit) -> void:
	var by := u
	if u.ability.reach > 1 and u.ability.aim == A.CALL: # to whoever at the back is in danger
		for o in f.units:
			if o.alive and o.side == u.side and o.behind and not f.foes_near(o.side, o.cell, 1).is_empty():
				by = o
				break
	for i in u.ability.count:
		var to := f.nav.free_by(by.cell, e.cell, u.side, 2)
		if to.x >= 0:
			f.call_in(ConquestBook.unit(u.ability.summons), u.side, to, u.id, u.ability.lasts)


## The friend a piece of ground is for: who is hurt the most, or who matters most (dear, still well, and in the fight).
static func _friend(f: ConquestFight, u: ConquestUnit, a: FigurineAbility) -> ConquestUnit:
	var best: ConquestUnit = null
	var most := 0
	for o in f.friends_near(u, a.reach):
		if o.called or o.data.move_speed <= 0.0:
			continue
		var n := 0
		if a.where == &"hurt":
			n = o.hurt_share() - 120
		else:
			n = o.data.cost * 100 + (150 if not f.foes_near(o.side, o.cell, 2).is_empty() else 0) + o.hurt_share() / 5 - (400 if o.has(&"runed") or o.id == u.id else 0)
		if n > most:
			most = n
			best = o
	return best


## "Go and help her!" Beasts hear him best; the nearest fighters come too.
static func _herd(f: ConquestFight, u: ConquestUnit, e: ConquestUnit, a: FigurineAbility) -> bool:
	var weak: ConquestUnit = null
	var foe: ConquestUnit = null
	for o in f.units:
		if not o.alive or o.side != u.side or o.called or not (o.behind or o.hurt_share() > 400) or weak != null and o.hurt_share() <= weak.hurt_share():
			continue
		for x in f.foes_near(u.side, o.cell, 1):
			if x.target == o.id or foe == null:
				weak = o
				foe = x
	if foe == null:
		if u.waited < f.ticks(2.5):
			return false
		foe = e
	var who: Array = []
	for o in f.friends_near(u, a.reach):
		if o.id != u.id and not o.behind and not o.is_held() and o != weak and o.data.move_speed > 0.0:
			who.append([0 if _is_beast(o) else 1, f.nav.gap(o.cell, foe.cell), o.id])
	if who.is_empty():
		return false
	who.sort()
	_show(f, u, foe.cell)
	for k: Array in who.slice(0, a.count):
		var o := f.units[k[2]]
		o.target = foe.id
		o.think = f.ticks(3.0)
		apply(f, u, o, a.effects)
	return true


## The fallen near him that nobody has used yet: those who lie nearest first. Whom a grave digger has laid to rest is left in peace.
static func bones_near(f: ConquestFight, u: ConquestUnit, reach: int) -> Array[ConquestUnit]:
	var out: Array[ConquestUnit] = []
	for o in f.units:
		if not o.alive and not o.called and not o.eaten and not o.mind.has(&"laid") and f.nav.gap(o.cell, u.cell) <= reach:
			out.append(o)
	out.sort_custom(func(x: ConquestUnit, y: ConquestUnit) -> bool:
		var gx := f.nav.gap(x.cell, u.cell) * 1000 + x.id
		var gy := f.nav.gap(y.cell, u.cell) * 1000 + y.id
		return gx < gy)
	return out


static func _use_bones(f: ConquestFight, u: ConquestUnit, e: ConquestUnit, a: FigurineAbility) -> bool:
	var dead := bones_near(f, u, a.reach)
	if dead.is_empty() or a.summons != &"" and not _may_call(f, u) or dead.size() < a.count and u.waited < f.ticks(1.5):
		return false
	_show(f, u, dead[0].cell)
	for o: ConquestUnit in dead.slice(0, a.count):
		o.eaten = true
		f.happened(["bones", o.id, u.id])
		if a.summons == &"":
			apply(f, u, u, a.effects)
			continue
		var to := o.cell if f.nav.is_free(o.cell, u.side) else f.nav.free_by(o.cell, e.cell, u.side, 2)
		if to.x >= 0:
			f.call_in(ConquestBook.unit(a.summons), u.side, to, u.id, a.lasts)
	return true


## Walls that keep the enemy off some tiles. Never so that somebody has no way left: a tile that would shut one in stays open.
static func _build(f: ConquestFight, u: ConquestUnit, a: FigurineAbility) -> bool:
	var tiles := _plan(f, u, a)
	if tiles.size() < mini(a.count, 2):
		return false
	var walkers: Array[ConquestUnit] = []
	for e in f.units:
		if e.alive and e.side != u.side and e.data.move_speed > 0.0 and _has_way(f, e):
			walkers.append(e)
	var good: Array[Vector2i] = []
	for c in tiles:
		if good.size() >= a.count + (1 if u.boost > 100 else 0):
			break
		f.shut_out(c, u.side, 1)
		if walkers.all(func(e: ConquestUnit) -> bool: return _has_way(f, e)):
			good.append(c)
		else:
			f.shut_out(c, u.side, -1)
	for c in good:
		f.shut_out(c, u.side, -1)
	if good.is_empty():
		return false
	_show(f, u, good[0])
	for x in a.effects:
		if x.kind == K.ZONE:
			for c in good:
				f.zones.lay(f, x.status, u, c, 0, f.ticks(x.seconds) * u.boost / 100, u.boost)
	return true


## May the enemies of `by` be kept off that tile, so that none of them who has a way now has none then?
static func may_shut_for(f: ConquestFight, by: int, tile: Vector2i) -> bool:
	return f.others(by).all(func(side: int) -> bool: return may_shut(f, side, tile))


static func may_shut(f: ConquestFight, side: int, tile: Vector2i) -> bool:
	var walkers := f.units.filter(func(e: ConquestUnit) -> bool: return e.alive and e.side == side and e.data.move_speed > 0.0 and _has_way(f, e))
	f.nav.shut(tile, side, 1)
	var well := walkers.all(func(e: ConquestUnit) -> bool: return _has_way(f, e))
	f.nav.shut(tile, side, -1)
	return well


## Can he get to any enemy of his?
static func _has_way(f: ConquestFight, e: ConquestUnit) -> bool:
	for o in f.units:
		if o.alive and o.side != e.side and f.nav.steps_to(e.cell, o.cell, e.data.attack_range, e.side) < 99:
			return true
	return false


static func _plan(f: ConquestFight, u: ConquestUnit, a: FigurineAbility) -> Array[Vector2i]:
	var foe := _middle_of_foes(f, u.side, u.cell)
	var own := u.cell
	var keyed: Array = []
	match a.pattern:
		&"pikes": # right before him
			for c in f.nav.ways(u.cell, foe, u.side).slice(0, 4):
				if f.nav.is_free(c):
					keyed.append([0, keyed.size(), c])
		&"pillars": # here and there, each beside a friend or an enemy, none beside another
			for y in f.rules.board.y:
				for x in f.rules.board.x:
					var c := Vector2i(x, y)
					if f.nav.is_free(c) and f.nav.gap(c, own) <= a.reach:
						var pals := 0
						for o in f.units:
							if o.alive and f.nav.gap(o.cell, c) <= 1:
								pals += 3 if o.side == u.side else 2
						keyed.append([-pals, ConquestHex.apart(c, foe) * 1024 + f.nav.rank(c, u.side), c])
		_: # a hedge between them, with branches toward the enemy
			var mid := own
			var step := ConquestHex.line(own, foe)
			mid = step[clampi(step.size() / 2, 0, step.size() - 1)] if not step.is_empty() else foe
			var far := ConquestHex.apart(mid, own)
			for y in f.rules.board.y:
				for x in f.rules.board.x:
					var c := Vector2i(x, y)
					var off := ConquestHex.apart(c, mid)
					if f.nav.is_free(c) and f.nav.gap(c, mid) <= 3:
						keyed.append([absi(ConquestHex.apart(c, own) - far) * 3 + off, f.nav.rank(c, u.side), c])
	keyed.sort()
	var out: Array[Vector2i] = []
	for k: Array in keyed:
		if a.pattern == &"pillars" and out.any(func(c: Vector2i) -> bool: return f.nav.gap(c, k[2]) < 2):
			continue
		out.append(k[2])
		if out.size() >= a.count + 3:
			break
	return out


## Where most of the enemies of `side` stand that are not far from `near`.
static func _middle_of_foes(f: ConquestFight, side: int, near: Vector2i) -> Vector2i:
	var best := near
	var most := -999999
	for o in f.units:
		if o.alive and o.side != side and not o.has(&"hidden"):
			var n := f.friends_near(o, 1).size() * 60 - f.nav.gap(o.cell, near) * 50
			if n > most:
				most = n
				best = o.cell
	return best


## A false copy of whoever is in danger: those who were at him turn on it.
static func _mirror(f: ConquestFight, u: ConquestUnit, a: FigurineAbility) -> bool:
	var weak: ConquestUnit = null
	var worst := 0
	for o in f.friends_near(u, a.reach):
		var n := 0
		for x in f.foes_near(u.side, o.cell, 9):
			n += 1 if x.target == o.id else 0
		if n > 0 and not o.called and o.hurt_share() / 4 + n * 60 + (90 if o.behind else 0) > worst:
			worst = o.hurt_share() / 4 + n * 60 + (90 if o.behind else 0)
			weak = o
	if weak == null or worst < 150 and u.waited < f.ticks(2.0):
		return false
	var foe := weak.cell
	for x in f.foes_near(u.side, weak.cell, 9):
		if x.target == weak.id:
			foe = x.cell
			break
	var to := f.nav.free_by(weak.cell, foe, u.side, 2)
	if to.x < 0:
		return false
	_show(f, u, weak.cell)
	var n := f.copy_of(weak, to, u.id, a.lasts, roundi(a.power * 100.0) * u.boost / 100)
	var turned := 0
	for x in f.foes_near(u.side, weak.cell, 9):
		if x.target == weak.id and turned < 3:
			turned += 1
			x.target = n.id
			x.think = f.ticks(1.0)
			ConquestStatus.give(f, x, &"taunt", a.lasts * 0.7, 0.0, n)
	return true


static func _fly(f: ConquestFight, u: ConquestUnit, far: int, a: FigurineAbility = null) -> int:
	return far * f.rules.ticks_per_second * 10 / maxi(roundi(f.rules.shot_speed * 10.0), 1) if u.data.shoots() or a and a.reach > 3 else 0


static func _show(f: ConquestFight, u: ConquestUnit, tile: Vector2i) -> void:
	u.uses += 1
	u.boost = f.powers.used(u)
	f.happened(["use", u.id, String(u.ability.id), tile])
