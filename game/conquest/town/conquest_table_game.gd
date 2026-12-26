class_name ConquestTableGame
extends RefCounted
## One match between two of the townsfolk at a table: they come, sit down, set up, the figurines fight it out (the same ConquestMatch
## as everywhere), and one of them has won. Watched by the little figures on the table (ConquestTableView) and by whoever looks on
## (ConquestScreen.watch): both listen to `ticked`. Run by ConquestTables; in co-op the host decides, guests play the same match along.

signal ticked(what: Array[Array])

enum State { COMING, SETUP, FIGHT, OVER, GONE }

const SETUP := 9.0 ## s in which they set up their figurines
const AFTER := 7.0 ## s they stay seated when it is over
const PATIENCE := 45.0 ## s to come to the table

var tables: ConquestTables
var key: Vector3i ## the table
var who: Array[StringName] = [&"", &""] ## who sits left and right
var state: State = State.COMING
var game: ConquestMatch
var armies: Array = [null, null]
var dice: Array[int] = [0, 0]
var t: float = 0.0
var copy: bool = false ## a guest's: the host runs the real one
var happened: Dictionary = {} ## what they may talk about: kind of event -> when (ms)
var chat_left: float = 6.0
var _ticks: float = 0.0
var _task: int = -1


func men() -> Array[Townsman]:
	var out: Array[Townsman] = []
	for id in who:
		out.append(tables.club.town.man(id))
	return out


func side_of(m: Townsman) -> int:
	return who.find(m.data.id)


## They stay till it is over, whatever the hour.
func holds() -> bool:
	return state in [State.SETUP, State.FIGHT, State.OVER]


## He is at the table's business now: to his seat, or in it.
func seat(m: Townsman) -> void:
	if m.is_seated() and m.knight.rest.key == key:
		m._wait = 1.0
		m.doing = Townsman.Do.SIT
		return
	if not m._to_seat([key, side_of(m)], Townsman.Do.SIT, 0.0) and m._lost >= 3:
		stop()


func are_seated() -> bool:
	return men().all(func(m: Townsman) -> bool: return m != null and m.is_seated() and m.knight.rest.key == key)


## Each thinks about his army while he walks there (off the main thread: a master thinks long).
func think() -> void:
	dice = [randi() & 0x3fffffff, randi() & 0x3fffffff]
	var club := tables.club
	_task = WorkerThreadPool.add_task(func() -> void:
		for i in 2:
			armies[i] = club.army_for(who[i], String(who[1 - i]), dice[i]))


func _wait_for_armies() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


func set_up() -> bool:
	_wait_for_armies()
	var club := tables.club
	game = ConquestMatch.make(club.town.minds.called(who[0]), club.town.minds.called(who[1]))
	for i in 2:
		if armies[i] == null or not game.ready_up(i, armies[i], dice[i], {} if copy else club.box(who[i]).owned).is_empty():
			return false
	state = State.SETUP
	t = 0.0
	return true


func begin() -> void:
	game.begin()
	state = State.FIGHT
	t = 0.0


## On by `delta`: every step when somebody can see it, else many at once now and then (ConquestTables). The match is the same.
func go_on(delta: float) -> void:
	t += delta
	match state:
		State.COMING:
			if copy:
				return
			if are_seated():
				if not set_up():
					stop()
			elif t > PATIENCE:
				stop()
		State.SETUP:
			if t >= SETUP:
				begin()
		State.FIGHT:
			_ticks += delta * game.rules.ticks_per_second * game.rules.shown_at
			while _ticks >= 1.0 and state == State.FIGHT:
				_ticks -= 1.0
				step()
		State.OVER:
			if t >= AFTER:
				leave()


func step() -> void:
	var what := game.step()
	for e in what:
		_heed(e)
	ticked.emit(what)
	if game.phase == ConquestMatch.Phase.DONE:
		state = State.OVER
		t = 0.0
		if not copy:
			tables.over(self)


func _heed(e: Array) -> void:
	var now := Time.get_ticks_msec()
	match String(e[0]):
		"fall":
			var u := game.fight.units[e[1]]
			if not u.called:
				var kind := "guardian" if u.data.role == FigurineData.Role.GUARDIAN else ("archer" if u.data.role == FigurineData.Role.ARCHER else ("king" if u.data.role == FigurineData.Role.COMMANDER else "any"))
				happened["lost%d" % u.side] = [now, "dear" if u.data.rarity >= FigurineData.Rarity.EPIC else kind]
				happened["kill%d" % (1 - u.side)] = [now, "kill"]
		"leap":
			happened["assassin%d" % (1 - game.fight.units[e[1]].side)] = [now, "assassin"]
		"use":
			if game.fight.units[e[1]].ability.aim == FigurineAbility.Aim.CHARGE:
				happened["charge%d" % game.fight.units[e[1]].side] = [now, "charge"]


## Something came between (a table taken away, no way there, the night): the match counts for nothing, the table is free again.
func stop() -> void:
	if state != State.GONE:
		tables.stopped(self)
		leave()


func leave() -> void:
	if state == State.GONE:
		return
	_wait_for_armies()
	state = State.GONE
	for m in men():
		if m and m.table_game == self:
			m.table_game = null
			if m.doing == Townsman.Do.SIT or m.is_seated():
				m._get_up()
			m._path = PackedVector2Array()
			m._wait = randf_range(0.5, 2.0)
			m.doing = Townsman.Do.THINK
	tables.gone(self)
