class_name Lamplighter
extends Townsman
## Tam, the lamplighter (docs/town.md, group lamplighter): he goes round every fire in town, the bonfire, hearths,
## forge, candles, street cressets, tower lanterns, and puts on what is missing, the ones soonest out first. The
## charcoal (or logs, when there is none) he takes from the stockpile. His evenings are short: he works on till dark.

const CARRIED := 12
enum Job { NONE, FETCH, FEED }

var fuel: int = 0
var fuel_kind: StringName = &"charcoal"
var fed: int = 0 ## pieces he has put on fires so far
var _job: int = Job.NONE
var _fire: Node2D
var _avoid: Dictionary = {}
var _fast: float = 0.0


func _ready() -> void:
	super()
	add_to_group(&"lamplighter")


## Every fire of the town's.
func fires() -> Array[FuelFire]:
	var out: Array[FuelFire] = []
	var land := Rect2(TownPlan.TOWN.grow(3).position * 16, TownPlan.TOWN.grow(3).size * 16)
	for group: StringName in [&"campfire", &"lamp"]:
		for n in get_tree().get_nodes_in_group(group):
			if land.has_point((n as Node2D).global_position):
				out.append(n as FuelFire)
	return out


## Those with room for more, soonest out first.
func hungry() -> Array[FuelFire]:
	var out: Array[FuelFire] = []
	for f in fires():
		if f.room() >= (2 if f.fuel_slots > 3 else 1) and float(_avoid.get(f.get_instance_id(), 0.0)) < Time.get_ticks_msec() / 1000.0:
			out.append(f)
	out.sort_custom(func(a: FuelFire, b: FuelFire) -> bool: return a.time_left() < b.time_left())
	return out


## He works through the first of the evening too: that is when lamps go out.
func _think() -> void:
	if table_game == null and role == &"work":
		var worst := hungry()
		if not worst.is_empty() and not worst[0].is_lit(): # a fire is out: friends and errands have to wait
			errand = {}
			_to_work()
			return
	if table_game or not errand.is_empty():
		super()
		return
	if role == &"work" and (hungry().is_empty() or hungry()[0].time_left() > 200.0) and _break():
		return
	if role == &"work" or (role in [&"tavern", &"home", &"feast"] and not hungry().is_empty() and hungry()[0].time_left() < 120.0):
		_to_work()
	else:
		super()


func _to_work() -> void:
	_job = Job.NONE
	var want := hungry()
	if want.is_empty():
		super()
		return
	if fuel <= 0:
		var at := town.store_place(&"stockpile")
		if at == Vector2.INF or (town.stored(&"charcoal") == 0 and town.stored(&"logs") == 0):
			super()
			return
		carry(null)
		if go(at, 30.0, Do.WORK):
			_job = Job.FETCH
		return
	# the nearest of the ones that need it most
	var best := want[0]
	if want[0].time_left() > 60.0:
		for f in want.slice(0, 8):
			if f.global_position.distance_to(knight.position) < best.global_position.distance_to(knight.position):
				best = f
	carry(Settlement.item(fuel_kind))
	if go(_foot(best), 30.0, Do.WORK) or go(_foot(best), 52.0, Do.WORK):
		_job = Job.FEED
		_fire = best
	else:
		_avoid[best.get_instance_id()] = Time.get_ticks_msec() / 1000.0 + 90.0


## Where to stand for a fire: a hanging torch or a lantern is fed from the ground under it.
func _foot(f: FuelFire) -> Vector2:
	var lamp := f as Lamp
	if lamp == null:
		return f.global_position
	if lamp.stands_at != Vector2.INF:
		return lamp.stands_at + Vector2(0, 8)
	return lamp.global_position + Vector2(0, 46) # a tower: its foot


func _work() -> void:
	match _job:
		Job.FETCH:
			_fetch()
			carry(Settlement.item(fuel_kind) if fuel > 0 else null)
			if knight.visible:
				knight.play_sound(&"wood_break")
			_wait = 0.9 if fuel > 0 else 6.0
			doing = Do.THINK
		Job.FEED:
			var fire := _fire as FuelFire if is_instance_valid(_fire) else null
			if fire:
				var n := fire.add_fuel(Settlement.item(fuel_kind), fuel if fuel_kind == &"charcoal" else mini(fuel, 2))
				fuel -= n
				fed += n
				if n > 0 and knight.visible:
					knight.play_sound(&"pluck")
			_wait = 0.7
			doing = Do.THINK
		_:
			super()


func _fetch() -> void:
	fuel_kind = &"charcoal" if town.stored(&"charcoal") > 0 else &"logs"
	fuel += town.draw(fuel_kind, CARRIED - fuel)


func _process(delta: float) -> void:
	super(delta)
	if Coop.guest() or not Settlement.at_work or not Input.is_action_pressed(&"time_fast"):
		return
	_fast += delta * float(get_node(^"/root/GameClock").get(&"fast_forward"))
	while _fast > 40.0:
		_fast -= 40.0
		night_shift()


## About 40 s of his round, all at once: the lowest fires fed.
func night_shift() -> void:
	if Coop.guest() or not Settlement.at_work:
		return
	for f in hungry().slice(0, 6):
		if f.time_left() > 600.0:
			break
		if fuel <= 0:
			_fetch()
		if fuel <= 0:
			return
		var n: int = f.add_fuel(Settlement.item(fuel_kind), 1)
		fuel -= n
		fed += n


func words() -> String:
	var out := 0
	for f in fires():
		out += 0 if f.is_lit() else 1
	if out > 0:
		return "%d fires are out!" % out if out > 1 else "A fire is out!"
	return super()


func save_state() -> Dictionary:
	var s := super()
	s.merge({"fuel": fuel, "kind": fuel_kind, "fed": fed})
	return s


func load_state(state: Dictionary) -> void:
	super(state)
	fuel = int(state.get("fuel", 0))
	fuel_kind = StringName(state.get("kind", &"charcoal"))
	fed = int(state.get("fed", 0))
