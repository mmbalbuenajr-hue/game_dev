class_name ConquestDemo
extends RefCounted
## A small show on a small board, over and over: what an ability does, or a bonus (the book of figurines). It is a real ConquestFight, only
## set up by hand so that the thing happens soon; nothing here knows any single figurine.

const BOARD := Vector2i(5, 4)
const LASTS := 6.5 ## s, then it begins again
const A := FigurineAbility.Aim
const FRIENDS := {&"undead": [&"grave_digger", &"bone_archer"], &"goblinkin": [&"goblin_grunt", &"goblin_spearman"], &"beast": [&"wolf", &"wild_boar"], &"common": [&"militia", &"axeman"], &"dark": [&"mercenary", &"grave_digger"]}

var fight: ConquestFight
var _of: Resource
var _t: float = 0.0
var _ticks: float = 0.0
var _seed: int = 3

static var _rules: ConquestRules


static func rules() -> ConquestRules:
	if _rules == null:
		_rules = ConquestBook.rules().duplicate() as ConquestRules
		_rules.board = BOARD
		_rules.time_limit = 30.0
	return _rules


## Shows a figurine's ability (FigurineData) or a bonus (FigurineSynergy) on `view`; call it every frame.
func show(what: Resource, view: ConquestBoardView, delta: float) -> void:
	_t += delta
	if what != _of or _t > LASTS or fight == null:
		_seed = 3 if what != _of else _seed + 1
		_of = what
		_t = 0.0
		_ticks = 0.0
		if what is FigurineData:
			_ability(what)
		else:
			_bonus(what)
		view.clear()
		view.take(fight)
		view.awake = 1.0
		view.cover = 0.0
		view.names = false
	if _t < 0.4 or fight.over:
		return
	_ticks += delta * rules().ticks_per_second * 0.75
	while _ticks >= 1.0:
		_ticks -= 1.0
		if not fight.over:
			view.play(fight, fight.step(), 0.75)


func _put(id: StringName, side: int, x: int, y: int, health: int = 100, damage: int = 100) -> ConquestUnit:
	var cell := Vector2i(x, y)
	if not fight.nav.is_free(cell):
		cell = fight.nav.free_by(cell, cell, side, 3)
	var u := fight._add(ConquestBook.unit(id), side, cell)
	u.health = maxi(u.most * health / 100, 1)
	u.damage = u.damage * damage / 100
	u.attack_left = 200
	fight._started[side] += u.data.cost
	return u


## A foe who stands there and takes it.
func _foe(id: StringName, x: int, y: int, health: int = 100) -> ConquestUnit:
	var u := _put(id, 1, x, y, 100, 45)
	u.most *= 3
	u.health = u.most * health / 100
	u.energy_max = 0
	return u


func _ability(d: FigurineData) -> void:
	fight = ConquestFight.empty(_seed, rules())
	var a := d.ability
	var tags := ConquestLore.tags(d)
	var far := d.attack_range > 2 or d.keeps_back()
	var home := Vector2i(2, 3) if far else Vector2i(2, 2)
	var foe: Array = [&"foot_soldier", &"militia", &"foot_soldier"]
	var foes := 100
	match a.aim:
		A.CHARGE:
			home = Vector2i(0, 3)
		A.LEAP, A.PASSAGE:
			home = Vector2i(2, 3) if a.aim == A.PASSAGE else Vector2i(0, 3)
		A.SELF, A.TRAIL:
			home = Vector2i(0, 3)
		A.ENTER, A.BURROW:
			home = Vector2i(2, 3)
	if &"execute" in tags or a.aim == A.ON_KILL:
		foes = 12 if a.aim == A.ON_KILL else 30
	elif a.needs == &"hurt_a_bit":
		foes = 60
	var he := _put(d.id, 0, home.x, home.y)
	he.most *= 2
	he.health = he.most
	he.energy = he.energy_max * (10 if a.needs == &"far" else 8) / 10
	if a.aim in [A.WHEN_LOW, A.DEATHLESS, A.RISE, A.ON_DEATH]:
		he.health = he.most / (3 if a.aim == A.WHEN_LOW else (12 if a.aim == A.ON_DEATH else 25))
	var pals: Array = FRIENDS.get(a.friends_are, [&"foot_soldier", &"foot_archer"])
	match a.aim:
		A.CHARGE:
			_foe(&"foot_archer", 4, 0)
			_foe(foe[0], 3, 1 if d.targeting != FigurineData.Target.BACKLINE else 0)
			return
		A.LEAP:
			_foe(&"foot_archer", 4, 0, foes)
			_foe(foe[0], 3, 1)
			_foe(foe[1], 2, 1)
			if &"watch" in tags:
				_put(&"foot_archer", 0, 4, 3)
				_foe(&"bandit_rogue", 4, 2)
			return
		A.BRACE:
			var r := _foe(&"royal_cavalry", 4, 0)
			r.energy_max = 100
			r.energy = 100
			r.target = he.id
			return
		A.WATCH:
			_put(&"foot_archer", 0, 3, 3)
			_put(&"battle_cleric", 0, 1, 3)
			var r := _foe(&"bandit_rogue", 2, 0)
			r.energy_max = 100
			r.energy = 100
			return
		A.INTERCEPT, A.RETREAT:
			_put(&"foot_archer", 0, 3, 3)
			_foe(&"foot_archer", 2, 0)
			_foe(&"longbowman", 4, 0)
			_foe(foe[0], 3, 1)
			if a.aim == A.RETREAT:
				_foe(foe[1], home.x, home.y - 1)
			return
		A.ABSORB:
			var r := _foe(&"royal_executioner", 2, 1)
			r.damage *= 4
			_foe(foe[0], 3, 1)
			_put(&"foot_archer", 0, 3, 3)
			return
		A.ENTER:
			_put(&"foot_archer", 0, 1, 3)
			_put(&"battle_cleric", 0, 3, 3)
			for i in 3:
				_foe(foe[i], 1 + i, 0)
			return
		A.HERD:
			_put(&"foot_archer", 0, 4, 3, 50)
			_put(&"wolf", 0, 0, 2)
			_put(&"wild_boar", 0, 1, 2)
			_foe(foe[0], 4, 2)
			_foe(foe[1], 0, 0)
			_foe(foe[2], 1, 0)
			return
		A.MIRROR:
			_put(&"foot_archer", 0, 1, 2, 45)
			for i in 3:
				_foe(foe[i], i, 1)
			return
		A.FRIEND_FALLS:
			for i in 3:
				_put(pals[0], 0, 1 + i, 2, 6)
		A.BONES:
			for i in 3:
				_put(&"militia", 0, i + 1, 2).health = 0
		A.LAST_STAND, A.RAISE:
			for i in 4:
				_put(&"foot_soldier" if i % 2 == 0 else &"militia", 0, i, 2, 100 if i > 1 else 1).damage /= 2
			for u in fight.units:
				if u.id in [1, 2]:
					u.health = 0
			if a.aim == A.LAST_STAND:
				fight._started[0] = fight._started[0] * 3
		A.FRIEND:
			for i in 2:
				_put(pals[0], 0, 1 + i * 2, 2, 28)
		A.PASSING:
			_put(&"foot_archer", 0, 2, 3)
		_:
			_put(pals[0], 0, home.x - 1, 2, 60 if &"heal" in tags else 100, 60)
			_put(pals[1], 0, home.x + 1, 3 if pals[1] in [&"foot_archer", &"bone_archer"] else 2, 60 if &"heal" in tags else 100, 60)
	if &"laid" in tags or &"purge" in tags:
		var g := _foe(&"grave_digger" if &"laid" in tags else &"royal_guard", 2, 1)
		g.shield = g.most / 5 if &"purge" in tags else 0
	for i in 3:
		_foe(foe[i], 1 + i, 1 if not a.aim in [A.PASSING, A.SELF] else 0, foes)
	if a.reach > 2 or a.radius > 1:
		_foe(&"foot_archer", 2, 0)


func _bonus(s: FigurineSynergy) -> void:
	fight = ConquestFight.empty(_seed, rules())
	var army := ConquestArmy.new()
	var who := ConquestBook.units().filter(func(d: FigurineData) -> bool: return s.key in d.factions() if s.kind == FigurineSynergy.Kind.FACTION else d.role_name().to_lower() == String(s.key))
	who = who.slice(0, s.steps[-1])
	for i in who.size():
		var d: FigurineData = who[i]
		var u := _put(d.id, 0, i % 5, 3 if s.id == &"cavalry" or d.keeps_back() or d.shoots() else 2, 100 if i % 3 else (12 if s.id in [&"undead", &"forsaken"] else 60))
		u.energy_max = 0 if s.id != &"cavalry" and s.id != &"controller" and s.id != &"summoner" and s.id != &"ancient" else u.energy_max
		army.units.append({"id": d.id, "cell": Vector2i(i % 8, i / 8)})
	if s.id in [&"archer", &"healer", &"support", &"commander", &"summoner", &"controller"]:
		_put(&"shield_bearer", 0, 1, 2)
		_put(&"foot_soldier", 0, 3, 2, 30 if s.id == &"healer" else 100)
	fight.powers.join(0, army, 0)
	fight.powers.begin()
	for side in 2: # (soon, for nobody wants to wait here)
		for id: StringName in fight.powers.has[side]:
			fight.powers._mem[side][id] = mini(int(fight.powers._mem[side][id]), 30)
	fight.powers._mem[0][&"relic"] = 360
	var n := 0
	for id: StringName in [&"foot_soldier", &"militia", &"axeman", &"foot_archer", &"battle_cleric", &"swordsman"]:
		if s.id == &"cavalry" and n > 2: # (they need room to ride)
			break
		var u := _put(id, 1, n % 3 + 1, 0 if n > 2 or s.id == &"cavalry" else 1, (20 if s.id in [&"goblinkin", &"wildfolk", &"assassin", &"monster"] else 60) if n % 2 else 100, 90)
		u.energy_max = 0
		if s.id == &"undead": # (somebody has to fall before anybody can get up again)
			ConquestStatus.give(fight, u, &"might", 30.0, 0.8, u)
		u.busy = 50 if s.id == &"cavalry" else 0 # (they wait for the riders)
		n += 1
