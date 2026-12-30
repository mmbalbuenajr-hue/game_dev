class_name ConquestRecruiter
extends RefCounted
## Puts an army together by itself: for the townsfolk, and for a hunter who can't be bothered. The same seed, the same army. The
## better the skill, the more armies he thinks of before he takes the best, and the better he places it. Skill never changes what
## a figurine can do, and he only ever sees his own box.

enum Skill { BEGINNER, CASUAL, INTERMEDIATE, EXPERIENCED, EXPERT, MASTER }

const SKILL_NAMES: Array[String] = ["Beginner", "Casual", "Intermediate", "Experienced", "Expert", "Master"]
const R := FigurineData.Role
const MOST := {R.HEALER: 2, R.SUPPORT: 2, R.COMMANDER: 2, R.SUMMONER: 2, R.CONTROLLER: 3, R.GUARDIAN: 4, R.ASSASSIN: 3, R.CAVALRY: 3}
const TRIES: Array[int] = [1, 2, 6, 14, 28, 48] ## armies he thinks of
const EYE: Array[float] = [0.0, 0.5, 0.8, 1.0, 1.1, 1.2] ## how well he sees what belongs together
const PLACES: Array[int] = [0, 1, 2, 4, 8, 14] ## ways to place it (0: anywhere)
const SPARRING: Array[Dictionary] = [{}, {"archer": 9.0, "guardian": 4.0}, {"cavalry": 9.0, "assassin": 6.0}, {"spearman": 6.0, "warrior": 6.0}, {"monster": 6.0, "controller": 5.0}]
const WORTH: Array[float] = [1.0, 1.75, 2.6, 3.5, 4.6, 6.6] ## what a figurine of each rarity is worth in a fight, about


## `taste`: faction, class or figurine -> how much more he likes it. `owned`: what he may take ({}: anything).
static func army(seed_: int, rules: ConquestRules, taste: Dictionary = {}, owned: Dictionary = {}, skill: int = Skill.INTERMEDIATE) -> ConquestArmy:
	var t := Thought.new(seed_, rules, taste, owned, skill)
	while not t.go_on():
		pass
	return t.army


## The same, a bit at a time: one army a call, until go_on() says true. (A browser has no threads: there a townsman thinks between the frames.)
class Thought:
	var army: ConquestArmy
	var _rules: ConquestRules
	var _taste: Dictionary
	var _skill: int
	var _dice := RandomNumberGenerator.new()
	var _shelf: Shelf
	var _best: Array[FigurineData] = []
	var _most := -INF
	var _tries: int = 0
	var _places: int = 0

	func _init(seed_: int, rules: ConquestRules, taste: Dictionary, owned: Dictionary, skill: int) -> void:
		_dice.seed = seed_
		_rules = rules
		_taste = taste
		_skill = skill
		_shelf = Shelf.new(taste, owned)

	func go_on() -> bool:
		if _tries < TRIES[_skill]:
			_tries += 1
			var one := ConquestRecruiter._pick(_dice, _rules, _shelf, _taste.has("mix"), _skill)
			var n := ConquestRecruiter.worth(one, _taste, _skill)
			if n > _most:
				_most = n
				_best = one
			if _tries == TRIES[_skill]:
				_most = -INF
			return false
		if PLACES[_skill] == 0:
			army = ConquestRecruiter._anywhere(_best, _rules, _dice)
			return true
		if _places < PLACES[_skill]:
			var one := ConquestRecruiter.place(_best, _rules, _dice, _places)
			_places += 1
			var n := 0.0
			for b in ConquestSynergies.of(one):
				if (b["synergy"] as FigurineSynergy).kind == FigurineSynergy.Kind.FORMATION and int(b["step"]) >= 0:
					n += (int(b["step"]) + 1) * (b["who"] as Array).size()
			if n > _most:
				_most = n
				army = one
		return _places >= PLACES[_skill]


## Who plays really well tries his armies out at home, against others he has made up himself, and keeps the best (from his own box,
## never knowing whom he will meet). Takes `ideas` x 5 whole fights: for a thread. `go_on` is asked before each: false stops it.
static func practised(seed_: int, rules: ConquestRules, taste: Dictionary, owned: Dictionary, ideas: int, skill: int = Skill.EXPERT, go_on: Callable = Callable()) -> ConquestArmy:
	var best: ConquestArmy = null
	var most := -INF
	for i in ideas:
		var one := army(seed_ + i * 101, rules, taste, owned, skill)
		var points := 0.0
		for k in SPARRING.size():
			if go_on.is_valid() and not go_on.call():
				return best
			var r := ConquestMatch.between_two(one, army(9000 + k, rules, SPARRING[k], {}, Skill.EXPERIENCED), k, rules, i)
			if r:
				points += (1.0 if r.winner == 0 else (0.5 if r.winner < 0 else 0.0)) + 0.0005 * (r.strength[0] - r.strength[1])
		if points > most:
			most = points
			best = one
	return best


## What _pick needs of every figurine, worked out once for all the armies he thinks of (by its place in ConquestBook.units()).
class Shelf:
	var units: Array[FigurineData]
	var cost := PackedInt32Array()
	var back: Array[bool] = []
	var peoples: Array[Array] = []
	var liked := PackedFloat64Array()
	var have := PackedInt32Array() ## how many of it he may take

	func _init(taste: Dictionary, owned: Dictionary) -> void:
		units = ConquestBook.units()
		for d in units:
			cost.append(d.cost)
			back.append(ConquestRecruiter.behind(d))
			peoples.append(d.factions())
			var w := 1.0 + float(taste.get(d.role_name().to_lower(), 0.0)) + float(taste.get(String(d.id), 0.0))
			for f in d.factions():
				w += float(taste.get(String(f), 0.0))
			liked.append(w)
			have.append(mini(d.most_in_army if d.most_in_army > 0 else 99, int(owned.get(d.id, 0)) if not owned.is_empty() else 99))


static func _pick(dice: RandomNumberGenerator, rules: ConquestRules, shelf: Shelf, mixed: bool, skill: int) -> Array[FigurineData]:
	var out: Array[FigurineData] = []
	var points := rules.budget
	var taken := {} # which -> how many
	var roles := {}
	var peoples := {}
	var front := 0
	var together := 1.0 + 0.4 * skill
	while out.size() < rules.max_units:
		var can := PackedInt32Array()
		var weights := PackedFloat32Array()
		var wants_back := front * 2 < out.size() + 1 # somebody must stand in front
		for i in shelf.units.size():
			if shelf.cost[i] > points:
				continue
			var n := int(taken.get(i, 0))
			if n >= shelf.have[i]:
				continue
			var w := shelf.liked[i]
			if skill > 0:
				var role: int = shelf.units[i].role
				if int(roles.get(role, 0)) >= int(MOST.get(role, 99)):
					continue
				w *= 0.6 + shelf.cost[i] * 0.4 # (many small ones fill the rows too soon)
				w *= 0.5 if n > 0 else 1.0
				var most := 0
				for f: StringName in shelf.peoples[i]:
					most = maxi(most, int(peoples.get(f, 0)))
				if mixed: # a free company: somebody new, and no more than three of a people
					if most >= ConquestSynergies.MOST_OF_ONE:
						continue
					w *= 3.0 if most == 0 else 1.0
				elif most > 0:
					w *= together # they belong together
				if shelf.back[i] == wants_back:
					w *= 0.25
			can.append(i)
			weights.append(maxf(w, 0.02))
		if can.is_empty():
			break
		var got := can[dice.rand_weighted(weights)]
		var d := shelf.units[got]
		out.append(d)
		points -= shelf.cost[got]
		taken[got] = int(taken.get(got, 0)) + 1
		roles[d.role] = int(roles.get(d.role, 0)) + 1
		for f: StringName in shelf.peoples[got]:
			peoples[f] = int(peoples.get(f, 0)) + 1
		front += 0 if shelf.back[got] else 1
	return out


## How good a band looks to somebody who knows the game: strength, bonuses, enough in front, somebody behind.
## Who knows more also sees which abilities belong together (ConquestLore), and that somebody must heal, hold and watch.
static func worth(who: Array[FigurineData], taste: Dictionary = {}, skill: int = Skill.INTERMEDIATE) -> float:
	if who.is_empty():
		return -99.0
	var sum := 0.0
	var front := 0
	var roles := {}
	for d in who:
		sum += WORTH[d.rarity] + float(taste.get(String(d.id), 0.0)) * 0.2
		front += 0 if behind(d) else 1
		roles[d.role] = int(roles.get(d.role, 0)) + 1
	for s in ConquestBook.synergies():
		if s.kind == FigurineSynergy.Kind.FORMATION:
			continue
		var kinds := {}
		for d in who:
			if s.key in d.factions() if s.kind == FigurineSynergy.Kind.FACTION else d.role_name().to_lower() == String(s.key):
				kinds[d.id] = true
		var step := s.step_for(kinds.size())
		if step >= 0:
			sum += (step + 1) * 0.14 * kinds.size() * EYE[skill]
	if skill >= Skill.INTERMEDIATE:
		var pairs := 0
		var has := {}
		for i in who.size():
			for t in ConquestLore.tags(who[i]):
				has[t] = int(has.get(t, 0)) + 1
			for j in range(i + 1, who.size()):
				pairs += ConquestLore.together(who[i], who[j])
		sum += EYE[skill] * (6.0 * pairs / (who.size() * who.size()) + (0.5 if has.has(&"hold") else 0.0) + (0.5 if has.has(&"heal") else 0.0) + (0.3 if has.has(&"watch") or has.has(&"stop") or has.has(&"taunt") else 0.0) + (0.4 if has.has(&"crowd") else 0.0))
	if skill >= Skill.INTERMEDIATE: # one people, two, or a bit of everything: each is a way
		var peoples := {}
		for d in who:
			for p in d.factions():
				peoples[p] = int(peoples.get(p, 0)) + 1
		if peoples.size() >= 5 and peoples.values().max() <= ConquestSynergies.MOST_OF_ONE:
			sum += 1.6 * EYE[skill]
		elif peoples.values().max() <= ConquestSynergies.ALLIES.y and peoples.values().filter(func(n: int) -> bool: return n >= ConquestSynergies.ALLIES.x).size() >= 2:
			sum += 1.6 * EYE[skill]
	var share := float(front) / who.size()
	sum -= maxf(0.5 - share, 0.0) * 14.0 + maxf(share - 0.85, 0.0) * 5.0
	if not roles.has(R.GUARDIAN):
		sum -= 0.8
	for r: int in [R.HEALER, R.COMMANDER, R.SUPPORT, R.SUMMONER]:
		sum += [0.0, 0.5, 0.2, -1.0][mini(int(roles.get(r, 0)), 3)]
	return sum


static func behind(d: FigurineData) -> bool:
	return d.keeps_back() or d.shoots() or d.role == R.CONTROLLER


## Somebody who hardly knows the rules: wherever his hand falls.
static func _anywhere(who: Array[FigurineData], rules: ConquestRules, dice: RandomNumberGenerator) -> ConquestArmy:
	var a := ConquestArmy.new()
	for d in who:
		for i in 60:
			var c := Vector2i(dice.randi_range(0, rules.width() - 1), dice.randi_range(0, rules.deploy_rows - 1))
			if a.at(c) < 0:
				a.units.append({"id": d.id, "cell": c})
				break
	return a


## Each where it belongs: who takes blows in front, who shoots and helps behind, riders on the wings. `way`: 0 plain, others vary.
static func place(who: Array[FigurineData], rules: ConquestRules, dice: RandomNumberGenerator, way: int = 0) -> ConquestArmy:
	var a := ConquestArmy.new()
	var line := who.duplicate()
	line.sort_custom(func(x: FigurineData, y: FigurineData) -> bool: return _order(x) < _order(y) if _order(x) != _order(y) else String(x.id) < String(y.id))
	var tilt := dice.randi_range(-1 - way / 3, 1 + way / 3)
	for d: FigurineData in line:
		var row := 0
		if behind(d):
			row = rules.deploy_rows - 1
		elif d.role in [R.ASSASSIN, R.CAVALRY] or d.attack_range > 1:
			row = mini(1, rules.deploy_rows - 1)
		if d.role in [R.COMMANDER, R.CONTROLLER, R.SUPPORT]:
			row = mini(1, rules.deploy_rows - 1)
		if d.role == R.CAVALRY and way % 2 == 1:
			row = 0
		var best := Vector2i(-1, -1)
		var least := 1 << 30
		for y in rules.deploy_rows:
			for x in rules.width():
				var c := Vector2i(x, y)
				if a.at(c) >= 0:
					continue
				var mid := absi(x * 2 - (rules.width() - 1) - tilt * 2)
				var score := absi(y - row) * 40 + (rules.width() * 2 - mid if d.role in [R.CAVALRY, R.ASSASSIN] and way % 3 != 2 else mid)
				if way > 0:
					score += dice.randi_range(0, 3)
				if score < least:
					least = score
					best = c
		if best.x >= 0:
			a.units.append({"id": d.id, "cell": best})
	return a


static func _order(d: FigurineData) -> int:
	return [0, 2, 7, 6, 5, 1, 9, 8, 10, 11, 4, 3][d.role]
