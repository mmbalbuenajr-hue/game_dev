class_name ConquestAbilities
extends RefCounted
## How abilities reach whom they are for. `use` is asked whenever one is ready: true if it was worth using now and was used.
## ON_HIT, BRACE and RISE work by themselves (ConquestFight.strike, _bury). An ability never sets off another one.

const A := FigurineAbility.Aim


static func use(f: ConquestFight, u: ConquestUnit) -> bool:
	var a := u.ability
	var e := f.units[u.target]
	var far := f.nav.gap(u.cell, e.cell)
	var windup := f.ticks(f.rules.windup)
	match a.aim:
		A.TARGET:
			if far > a.reach:
				return false
			_show(f, u, e.cell)
			f.deliver(u, a.effects, e.id, e.cell, 0, windup, _fly(f, u, far))
		A.AREA:
			var best := Vector2i(-1, -1)
			var most := 0
			for o in f.foes_near(u.side, u.cell, a.reach):
				var n := f.foes_near(u.side, o.cell, a.radius).size() * 10 + (1 if o.id == u.target else 0)
				if n > most:
					most = n
					best = o.cell
			if best.x < 0:
				return false
			_show(f, u, best)
			f.deliver(u, a.effects, -1, best, a.radius, windup, _fly(f, u, f.nav.gap(u.cell, best)))
		A.AROUND:
			var near := f.foes_near(u.side, u.cell, a.radius)
			if near.is_empty() or (near.size() < 2 and u.waited < f.ticks(1.5)): # rather for two than for one
				u.waited += ConquestFight.LOOK
				return false
			_show(f, u, u.cell)
			f.deliver(u, a.effects, -1, u.cell, a.radius, windup, 0)
		A.FRIEND:
			var who := ConquestBrain.most_hurt(f, u)
			if who < 0 or f.nav.gap(u.cell, f.units[who].cell) > a.reach:
				return false
			_show(f, u, f.units[who].cell)
			apply(f, u, f.units[who], a.effects)
		A.FRIENDS:
			if f.foes_near(u.side, u.cell, a.radius + 2).is_empty():
				return false
			_show(f, u, u.cell)
			for o in f.friends_near(u, a.radius):
				apply(f, u, o, a.effects)
		A.CHARGE:
			if u.has(&"root") or u.has(&"slow"):
				return false
			if far < 3 or f.nav.steps_to(u.cell, e.cell, 1) > far + 1: # no room to ride: a hard blow all the same, but no more
				if far > 1:
					return false
				u.waited += ConquestFight.LOOK
				if u.waited < f.ticks(2.0):
					return false
				_show(f, u, e.cell)
				f.strike(u, e, 140)
				return true
			_show(f, u, e.cell)
			u.charging = true
			u.run = 0
			return true
		A.LEAP:
			if far > a.reach or (u.has(&"root") and far > 1):
				return false
			if far > 1:
				var to := f.nav.free_by(e.cell, u.cell, u.side)
				if to.x < 0:
					return false
				var from := u.cell
				_show(f, u, to)
				f.nav.move(u.id, from, to)
				u.cell = to
				f.happened(["leap", u.id, from, to])
				windup += f.ticks(0.3)
			else:
				_show(f, u, e.cell)
			f.happened(["strike", u.id, e.id, windup])
			f.deliver(u, a.effects, e.id, e.cell, 0, windup, 0)
		A.SELF:
			if far > maxi(u.data.attack_range, 2): # when the fight reaches him
				return false
			_show(f, u, u.cell)
			apply(f, u, u, a.effects)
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
			var here := f.units.filter(func(o: ConquestUnit) -> bool: return o.alive and o.caller == u.id).size()
			var ever := f.units.filter(func(o: ConquestUnit) -> bool: return o.caller == u.id).size()
			if u.called or here >= a.count or ever + a.count > f.rules.most_called:
				return false
			_show(f, u, u.cell)
			for i in a.count:
				var to := f.nav.free_by(u.cell, e.cell, u.side, 2)
				if to.x >= 0:
					f.call_in(ConquestBook.unit(a.summons), u.side, to, u.id)
		_:
			return false
	for x in a.self_effects:
		_do(f, u, u, x)
	u.waited = 0
	u.busy = windup + f.ticks(0.2)
	return true


## All of it for one who is reached (damage aside: that travels with the blow, ConquestFight.deliver).
static func apply(f: ConquestFight, u: ConquestUnit, o: ConquestUnit, effects: Array[FigurineEffect]) -> void:
	for x in effects:
		if x.kind != FigurineEffect.Kind.DAMAGE:
			_do(f, u, o, x)


static func _do(f: ConquestFight, u: ConquestUnit, o: ConquestUnit, x: FigurineEffect) -> void:
	match x.kind:
		FigurineEffect.Kind.HEAL:
			f.heal(u, o, roundi(u.damage * x.power))
		FigurineEffect.Kind.SHIELD: # (shields don't pile up)
			o.shield = maxi(o.shield, roundi(o.most * x.power))
			f.happened(["shield", o.id, o.shield])
		FigurineEffect.Kind.SACRIFICE:
			var gives := mini(roundi(o.health * x.power), o.health - 1)
			if gives > 0:
				o.health -= gives
				f.happened(["hurt", o.id, gives, false, o.id, "bleed"])
		FigurineEffect.Kind.STATUS:
			ConquestStatus.give(f, o, x.status, x.seconds, x.power, u)


static func _fly(f: ConquestFight, u: ConquestUnit, far: int) -> int:
	return far * f.rules.ticks_per_second * 10 / maxi(roundi(f.rules.shot_speed * 10.0), 1) if u.data.shoots() else 0


static func _show(f: ConquestFight, u: ConquestUnit, tile: Vector2i) -> void:
	f.happened(["use", u.id, String(u.ability.id), tile])
