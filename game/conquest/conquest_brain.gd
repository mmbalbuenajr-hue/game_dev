class_name ConquestBrain
extends RefCounted
## Whom a figurine goes for and where it moves, by its role. Only looks and decides: the fight itself is ConquestFight's.
## All scores are whole numbers; the smallest wins, equal ones go to the lower id.

const R := FigurineData.Role
const T := FigurineData.Target


# ---------------------------------------------------------------- whom

static func rule_of(u: ConquestUnit) -> int:
	if u.data.targeting != T.BY_ROLE:
		return u.data.targeting
	match u.data.role:
		R.ASSASSIN:
			return T.BACKLINE
		R.CAVALRY:
			return T.CROWD
		R.SPEARMAN:
			return T.RIDERS
		R.CONTROLLER:
			return T.STRONGEST
		R.ARCHER:
			return T.WEAKEST
	return T.NEAREST


## The enemy he goes for now, -1 if none is left.
static func choose(f: ConquestFight, u: ConquestUnit) -> int:
	if u.has(&"taunt"): # somebody dares him
		var by := int(u.states[&"taunt"][2])
		if by >= 0 and f.units[by].alive:
			return by
	var rule := rule_of(u) if not u.has(&"blind") else T.NEAREST
	var best := -1
	var least := 1 << 40
	for e in f.units:
		if not e.alive or e.side == u.side or e.has(&"hidden"):
			continue
		var score := _score(f, u, e, rule)
		if e.id == u.target:
			score -= 60 # he doesn't change his mind for a trifle
		if score < least:
			least = score
			best = e.id
	return best


static func _score(f: ConquestFight, u: ConquestUnit, e: ConquestUnit, rule: int) -> int:
	var far := f.nav.gap(u.cell, e.cell)
	var score := far * 100
	match rule:
		T.WEAKEST: # of those he can reach already, the one nearest its end
			if far <= u.data.attack_range:
				score = e.health / 100 + far * 4
			else:
				score = 1000 + far * 100
		T.STRONGEST:
			score = far * 30 - e.damage * e.data.attack_speed_points() / 2000 + (400 if e.is_held() or e.has(&"root") else 0)
		T.BACKLINE:
			score = far * 12 + e.health / 100 + e.armor / 20 - (170 if e.behind else 0)
		T.CROWD: # where they stand thickest, best from afar
			score = far * 25
			for o in f.units:
				if o.alive and o.side == e.side and o.id != e.id and f.nav.gap(o.cell, e.cell) <= 1:
					score -= 45
			if e.data.role == R.SPEARMAN:
				score += 120
			if far <= 1:
				score -= 300
		T.RIDERS:
			if e.data.role in [R.CAVALRY, R.MONSTER]:
				score -= 250
			if e.charging:
				score -= 200
		T.LEADER:
			score = far * 40 - (260 if e.data.role == R.COMMANDER else 0) - (60 if e.shield > 0 else 0)
		T.THREATS:
			score = far * 60 - (320 if e.target >= 0 and f.units[e.target].side == u.side and f.units[e.target].behind and f.nav.gap(e.cell, f.units[e.target].cell) <= 2 else 0)
	if e.has(&"mark"):
		score -= 170 # everybody sees the mark
	score -= f.powers.wish(u, e)
	if e.data.move_speed <= 0.0:
		score += 90 # (a machine runs away from nobody)
	for hunt: StringName in [&"trail", &"prey"]: # he does not let go of it
		if e.has(hunt) and int(e.states[hunt][2]) == u.id:
			score -= 260
	if u.data.role == R.GUARDIAN and e.target >= 0 and e.target != u.id and f.units[e.target].side == u.side and f.units[e.target].behind:
		score -= 130 # after those who go for the weak ones behind him
	if far <= 1 and e.target == u.id and u.data.role != R.ASSASSIN:
		score -= 60 # who is at his throat comes first
	return score


# ---------------------------------------------------------------- where to

## The square he steps to next (his own: he stays).
static func next_square(f: ConquestFight, u: ConquestUnit) -> Vector2i:
	if u.behind:
		var away := _step_back(f, u)
		if away != u.cell:
			return away
	if u.data.keeps_back() and f.fighters_left(u.side) > 0:
		return _with_the_others(f, u)
	if u.target < 0:
		return u.cell
	return f.nav.step(u.cell, f.units[u.target].cell, u.data.attack_range, u.side)


## Somebody who shoots or helps, with an enemy beside him: a tile further off, if there is one and he may again.
static func _step_back(f: ConquestFight, u: ConquestUnit) -> Vector2i:
	if u.back > 0 or u.has(&"taunt"):
		return u.cell
	if not f.zones.list.is_empty() and f.zones.harms(f, u.side, u.cell): # off the bad ground
		for c in f.nav.ways(u.cell, f.units[u.target].cell if u.target >= 0 else u.cell, u.side):
			if f.nav.is_free(c, u.side) and not f.zones.harms(f, u.side, c):
				return c
	var close := false
	for id in f.nav.beside(u.cell):
		close = close or f.units[id].side != u.side and not f.units[id].behind
	if not close:
		return u.cell
	var near: Array[ConquestUnit] = []
	for e in f.units:
		if e.alive and e.side != u.side and f.nav.gap(e.cell, u.cell) <= 2 and not e.behind:
			near.append(e)
	if near.is_empty() or not near.any(func(e: ConquestUnit) -> bool: return f.nav.gap(e.cell, u.cell) <= 1):
		return u.cell
	var best := u.cell
	var most := _danger(u.cell, near)
	for c in f.nav.ways(u.cell, near[0].cell, u.side):
		if f.nav.is_free(c, u.side) and _danger(c, near) > most:
			most = _danger(c, near)
			best = c
	return best


## How far from all of them that square is (more: safer).
static func _danger(c: Vector2i, near: Array[ConquestUnit]) -> int:
	var sum := 0
	for e in near:
		sum += ConquestHex.apart(c, e.cell)
	return sum


## Healers go to whoever needs them; the others who help keep two squares behind the nearest fighter.
static func _with_the_others(f: ConquestFight, u: ConquestUnit) -> Vector2i:
	if u.data.role == R.HEALER:
		var hurt := most_hurt(f, u)
		if hurt >= 0:
			return f.nav.step(u.cell, f.units[hurt].cell, u.ability.reach if u.ability else 2, u.side)
	var by := -1
	var least := 1 << 30
	for a in f.units:
		if a.alive and a.side == u.side and a.id != u.id and not a.behind:
			var far := f.nav.gap(a.cell, u.cell) * 100 + a.id
			if far < least:
				least = far
				by = a.id
	if by < 0:
		return u.cell
	# a leader who strikes helps in the line
	if u.data.role == R.COMMANDER and u.target >= 0 and f.nav.gap(u.cell, f.units[u.target].cell) <= 2:
		return f.nav.step(u.cell, f.units[u.target].cell, u.data.attack_range, u.side)
	return f.nav.step(u.cell, f.units[by].cell, 2, u.side)


## The friend within the whole board who has lost most of his health, -1: nobody worth it.
static func most_hurt(f: ConquestFight, u: ConquestUnit) -> int:
	var best := -1
	var most := 150 # (of a thousand)
	for a in f.units:
		if a.alive and a.side == u.side and a.hurt_share() > most:
			most = a.hurt_share()
			best = a.id
	return best
