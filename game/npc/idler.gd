class_name Idler
extends Townsman
## Barnaby, the watchman who sleeps (docs/town.md): out of bed three hours after everybody else (Settlement.role), slow on his feet, and what he calls work is a
## seat in the sun, a post to lean on, or a walk to whoever has soup. He dozes wherever he comes to rest (`asleep`: zzz, a snore) until somebody talks to him.
## In The Long Dusk he can't sleep: he stands at the gates with a torch, and never naps.

const PACE := 34.0 ## px/s
const LATE := 3 ## hours he sleeps in
const SOFT: Array[Vector2] = [Vector2(152, 161), Vector2(155.5, 160), Vector2(102.5, 112), Vector2(166, 112), Vector2(130, 57)] ## tiles: by the gates, on the inside
const NOT_LONG := 4.0 ## s till he is asleep

var asleep: bool = false
var _still: float = 0.0


## Is it still too early for him?
static func sleeps_in(role_: StringName, hour: int, season: StringName) -> bool:
	return season != &"long_dusk" and hour < LATE and role_ in [&"home", &"work", &"together"]


func pace() -> float:
	return super() * PACE / SPEED


func _process(delta: float) -> void:
	super(delta)
	if Coop.guest():
		return
	var lies_still: bool = doing in [Do.SIT, Do.REST, Do.THINK] and _path.is_empty() and errand.is_empty() and not chatting and table_game == null and at_board == null and _after <= 0.0 \
		and not town.is_talking(self) and role in [&"work", &"home", &"social", &"stroll"] and town.season() != &"long_dusk"
	_still = _still + delta if lies_still else 0.0
	asleep = _still > NOT_LONG
	if asleep and knight.visible and town.talk._rested("z " + data.id):
		town.talk._hush("z " + data.id, randf_range(4.5, 9.0))
		town.talk.say(self, "", "zzz", 2.4)


func _think() -> void:
	if role != &"work" or table_game or not errand.is_empty():
		super()
		return
	carry(null)
	hold(null)
	if town.season() == &"long_dusk":
		if _to_gate():
			hold(Settlement.item(&"torch"))
		return
	var fancy := randf()
	if fancy < 0.62 or town.talk.is_wet():
		var seat := _seat_in_the_sun() if not town.talk.is_wet() else town.seat_near(self, knight.position, 26.0 * 16.0, true)
		if not seat.is_empty() and _to_seat(seat, Do.SIT, randf_range(45.0, 100.0)):
			return
		if town.talk.is_wet():
			_to_piece(&"sit", data.home, Do.SIT, randf_range(40.0, 80.0))
			return
	if fancy < 0.80 and _do("business"):
		return
	_to_gate()


## A free bench under the sky.
func _seat_in_the_sun() -> Array:
	for tries in 8:
		var seat := town.seat_near(self, knight.position, 26.0 * 16.0, false)
		if seat.is_empty() or not town.home.is_indoor(Vector2i((seat[0] as Vector3i).x, (seat[0] as Vector3i).y)):
			return seat
	return []


func _to_gate() -> bool:
	var near := SOFT.duplicate()
	near.sort_custom(func(a: Vector2, b: Vector2) -> bool: return (a * 16.0).distance_to(knight.position) < (b * 16.0).distance_to(knight.position)) # (never the far one)
	return go((near[randi() % 2] as Vector2) * 16.0, 24.0, Do.REST)


func _arrived() -> void:
	super()
	if doing == Do.REST and role == &"work" and not chatting and errand.is_empty():
		_wait = randf_range(30.0, 70.0)
		if town.season() == &"long_dusk":
			hold(Settlement.item(&"torch"))


func is_dozing() -> bool:
	return asleep


## Somebody wakes him. True when he was asleep.
func wake() -> bool:
	var was := asleep
	asleep = false
	_still = 0.0
	return was


func greet(at: Vector2) -> void:
	if not asleep:
		super(at)
