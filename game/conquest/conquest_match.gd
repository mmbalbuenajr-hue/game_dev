class_name ConquestMatch
extends RefCounted
## One match from the challenge to the result, whoever sits at the board: two hunters, a hunter and one of the townsfolk, or two of
## the townsfolk (`between_two`, all at once and unseen). It checks the armies, keeps them hidden till both are ready, and holds the
## fight. No figurine is ever lost: a match only reads which ones stand there.

signal changed

enum Phase { DEPLOY, REVEAL, FIGHT, DONE }

var rules: ConquestRules
var names: Array[String] = ["", ""]
var phase: Phase = Phase.DEPLOY
var fight: ConquestFight
var result: ConquestResult
var _armies: Array = [null, null] # by seat
var _seeds: Array[int] = [0, 0]


static func make(first: String, second: String, rules_: ConquestRules = null) -> ConquestMatch:
	var m := ConquestMatch.new()
	m.rules = rules_ if rules_ else ConquestBook.rules()
	m.names = [first, second]
	return m


## More than two at one board (`ConquestBook.rules_for`), by seat.
static func of_many(names_: Array, rules_: ConquestRules) -> ConquestMatch:
	var m := ConquestMatch.new()
	m.rules = rules_
	m.names.assign(names_)
	m._armies.resize(names_.size())
	m._seeds.resize(names_.size())
	return m


## All of them fight it out at once.
static func between_all(armies: Array, dice: Array, rules_: ConquestRules) -> ConquestResult:
	var m := ConquestMatch.of_many(armies.map(func(_a: Variant) -> String: return ""), rules_)
	for i in armies.size():
		if not m.ready_up(i, armies[i], dice[i]).is_empty():
			return null
	m.begin()
	return m.finish()


## Two armies fight it out at once.
static func between_two(first: ConquestArmy, second: ConquestArmy, seed_: int, rules_: ConquestRules = null, dice: int = 0) -> ConquestResult:
	var m := ConquestMatch.make("", "", rules_)
	if not m.ready_up(0, first, seed_).is_empty() or not m.ready_up(1, second, dice).is_empty():
		return null
	m.begin()
	return m.finish()


## A side has set up its army. Each gives a number of its own for the dice, so neither can choose them. Returns what is wrong
## with it (empty: it stands).
func ready_up(side: int, army: ConquestArmy, dice: int, owned: Dictionary = {}) -> Array[String]:
	if phase != Phase.DEPLOY:
		return ["The match has begun."]
	var wrong := ConquestDeployment.problems(army, rules, owned)
	if wrong.is_empty():
		_armies[side] = army.copy()
		_seeds[side] = dice
		if range(_armies.size()).all(is_ready):
			phase = Phase.REVEAL
		changed.emit()
	return wrong


func is_ready(side: int) -> bool:
	return _armies[side] != null


## He wants to change something after all.
func not_ready(side: int) -> void:
	if phase == Phase.DEPLOY:
		_armies[side] = null
		changed.emit()


## A side's army; the other's can't be seen before both are ready.
func army(side: int) -> ConquestArmy:
	return _armies[side] if phase != Phase.DEPLOY else null


func begin() -> void:
	if phase != Phase.REVEAL:
		return
	fight = ConquestFight.among(_armies, hash(Array(_seeds)), rules)
	phase = Phase.FIGHT
	changed.emit()


## One step of the fight: what happened (ConquestFight.step).
func step() -> Array[Array]:
	if phase != Phase.FIGHT:
		return []
	var what := fight.step()
	if fight.over:
		_end()
	return what


## To the end, unseen.
func finish() -> ConquestResult:
	while phase == Phase.FIGHT:
		step()
	return result


## A side gives up: during the fight, or before it. The other wins.
func give_up(side: int) -> void:
	if phase == Phase.DONE:
		return
	if fight:
		fight.give_up(side)
		_end()
		return
	result = ConquestResult.new()
	result.winner = 1 - side
	result.gave_up = side
	phase = Phase.DONE
	changed.emit()


## The same two at a new game.
func rematch() -> ConquestMatch:
	return ConquestMatch.of_many(names, rules)


func _end() -> void:
	result = ConquestResult.of(fight)
	phase = Phase.DONE
	changed.emit()
