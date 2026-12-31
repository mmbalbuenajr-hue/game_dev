class_name Drunkard
extends Townsman
## Wilkin, the cooper who drinks (docs/town.md; Manny: "a drunkard npc who sleeps anywhere randomly"). He goes in loops, hiccups, spends every evening in the
## tavern, and has no bed: when it is night he goes off to some place, another one each time (a corner of the street, the cabbages, Hodge's barn), and falls down
## there. By day, too, his legs give in now and then, wherever he is. In winter, a storm and The Long Dusk he stays under a roof: he is a fool, but not that one.
## F wakes him. `down`: which way he lies there (POSES), -1: he is up.

const PACE := 42.0 ## px/s
const LATE := 2 ## hours he sleeps in
const POSES := 4
const PICTURE := "res://assets/art/characters/townsfolk/wilkin_asleep.png" ## one beside the other, tools/make_asleep_art.py
const CELL := Vector2(40, 32)
const ROOFS: Array[StringName] = [&"tavern", &"smithy", &"granary", &"hodge"] ## where nobody throws him out
const WIDE := 13.0 ## px of ground to each side of him when he lies there

var down: int = -1
var _nap: float = 0.0 ## s till he wakes up by himself (INF: when it is day)
var _awake: float = randf_range(35.0, 80.0) ## s till his legs give in
var _bed := Vector2.INF ## where he means to sleep tonight
var _tries: int = 0
var _roll: float = 0.0 ## s till he turns over
var _hic: float = randf_range(5.0, 14.0)
var _swing: float = randf() * TAU
var _lying: Node2D
var _art: Texture2D = load(PICTURE)


func _ready() -> void:
	super()
	_lying = Node2D.new()
	_lying.name = "Lying"
	_lying.visible = false
	_lying.draw.connect(_draw_lying)
	knight.add_child(_lying)


func is_dozing() -> bool:
	return down >= 0


func head_up() -> float:
	return 20.0 if down >= 0 else super()


func pace() -> float:
	return super() * PACE / SPEED


# ---------------------------------------------------------------- down and up again

func lie_down(seconds: float) -> void:
	leave_field()
	carry(null)
	hold(null)
	_path = PackedVector2Array()
	doing = Do.REST
	stand()
	_nap = seconds
	_roll = randf_range(18.0, 40.0)
	_lie(randi() % POSES)
	if knight.visible:
		knight.play_sound(&"grass_rustle")


func get_up() -> void:
	if down < 0:
		return
	_lie(-1)
	_awake = randf_range(40.0, 95.0)
	doing = Do.THINK
	_wait = 1.2


func wake() -> bool:
	var was := down >= 0
	get_up()
	return was


## What is seen of him (every PC for itself).
func _lie(how: int) -> void:
	down = how
	for n: String in ["Sprite", "LegsLayer", "ChestLayer", "HeadLayer"]:
		(knight.get_node(n) as CanvasItem).self_modulate.a = 1.0 if how < 0 else 0.0
	(knight.get_node(^"Shadow") as CanvasItem).visible = how < 0
	_lying.visible = how >= 0
	_lying.queue_redraw()


func _draw_lying() -> void:
	if down < 0:
		return
	var from := Rect2(Vector2(down * CELL.x, 0), CELL)
	var at := Vector2(-CELL.x / 2.0, -CELL.y / 2.0 - 3.0)
	_lying.draw_rect(Rect2(-13, 3, 26, 4), Color(0.05, 0.03, 0.06, 0.28))
	_lying.draw_rect(Rect2(-11, 7, 22, 1), Color(0.05, 0.03, 0.06, 0.20))
	_lying.draw_texture_rect_region(_art, Rect2(at, CELL), from)
	if sin(Time.get_ticks_msec() / 1000.0 * 1.7) > 0.3: # his belly goes up and down
		var belly := Rect2(14, 0, 10, 17)
		_lying.draw_texture_rect_region(_art, Rect2(at + belly.position + Vector2(0, -1), belly.size), Rect2(from.position + belly.position, belly.size))


## Is there room for a man on his back? Not before a door, not in a gate, on nobody.
func may_lie(at: Vector2) -> bool:
	for x: float in [-WIDE, 0.0, WIDE]:
		if not town.grid.has_ground(at + Vector2(x, 0)):
			return false
	for y in range(-1, 2):
		for x in range(-2, 3):
			var t := Home.tile_at(at) + Vector2i(x, y)
			if town.home.wall_at(t) == &"door" or town.fort and town.fort.kind_at(Fort.cell_at(Vector2(t * 16) + Vector2(8, 8))) == &"gate":
				return false
	return not _others().any(func(o: Vector2) -> bool: return absf(o.x - at.x) < WIDE + 8.0 and absf(o.y - at.y) < 10.0)


## Some place or other in town, never the same.
func anywhere() -> Vector2:
	var cold: bool = town.season() in [&"winter", &"long_dusk"] or town._storm()
	for tries in 60:
		var inside := cold or randf() < 0.22
		var r := TownPlan.rect_of(ROOFS[randi() % ROOFS.size()]) if inside else TownPlan.TOWN.grow(-3)
		var t := r.position + Vector2i(randi() % r.size.x, randi() % r.size.y)
		var at := Vector2(t * 16) + Vector2(8, 8)
		if at.distance_to(knight.position) < 46.0 * 16.0 and town.home.is_indoor(t) == inside and (inside or Fort.enclosed(get_tree(), at)) and may_lie(at):
			return at
	return Vector2.INF


# ---------------------------------------------------------------- his day

func _process(delta: float) -> void:
	super(delta)
	if down >= 0:
		_lying.queue_redraw()
	if Coop.guest():
		return
	_hic -= delta
	if down >= 0:
		_sleep(delta)
		return
	if _hic <= 0.0:
		_hic = randf_range(9.0, 26.0)
		if knight.visible and not is_seated() and not chatting and not town.is_talking(self) and not knight.has_node(^"SpeechBubble"):
			town.talk.say(self, "Hic!", "", 0.9)
	if role in [&"work", &"home", &"social", &"stroll", &"market"]:
		_awake -= delta
	if _awake <= 0.0 and _idle() and not is_seated() and role in [&"work", &"home", &"social", &"stroll"]:
		if may_lie(knight.position):
			lie_down(randf_range(40.0, 100.0))
		else:
			_awake = 1.5


## Nobody wants anything of him just now.
func _idle() -> bool:
	return doing in [Do.WALK, Do.REST, Do.THINK] and errand.is_empty() and not chatting and table_game == null and at_board == null and _after <= 0.0 and start_left <= 0.0 and _heard <= 0.0 and not town.is_talking(self)


func _sleep(delta: float) -> void:
	_nap -= delta
	if role != &"sleep" and _nap > 60.0 * 60.0: # it is day
		_nap = randf_range(3.0, 45.0)
	_roll -= delta
	if _roll <= 0.0:
		_roll = randf_range(20.0, 50.0)
		_lie((down + 1 + randi() % (POSES - 1)) % POSES)
	if _nap <= 0.0:
		get_up()
	elif knight.visible and town.talk._rested("z " + data.id):
		town.talk._hush("z " + data.id, randf_range(4.5, 9.0))
		if randf() < 0.22:
			town.talk.say(self, town.minds.talk_line(self, "asleep"), "", 2.6)
		else:
			town.talk.say(self, "", "zzz", 2.4)


func _act(delta: float) -> void:
	if down < 0:
		super(delta)


func _make_room(delta: float) -> void:
	if down < 0:
		super(delta)


func _new_role() -> void:
	super()
	_bed = Vector2.INF
	_tries = 0


func _think() -> void:
	if role == &"sleep":
		_to_bed()
		return
	if role != &"work" or table_game or not errand.is_empty():
		super()
		return
	carry(null)
	hold(null)
	var fancy := randf()
	if town.talk.is_wet() or fancy < 0.25: # to where the barrels are
		_to_piece(&"sit", &"tavern", Do.SIT, randf_range(25.0, 60.0))
	elif fancy < 0.45 and _do("business"):
		return
	elif fancy < 0.60:
		var seat := town.seat_near(self, knight.position, 20.0 * 16.0, false)
		if seat.is_empty() or not _to_seat(seat, Do.SIT, randf_range(15.0, 35.0)):
			_stroll()
	else:
		_stroll()


func _to_bed() -> void:
	if _bed != Vector2.INF and knight.position.distance_to(_bed) < 24.0 and may_lie(knight.position):
		lie_down(INF)
		return
	_tries += 1
	if _tries > 6 and may_lie(knight.position): # here, then
		lie_down(INF)
		return
	_bed = anywhere()
	if _bed == Vector2.INF or not go(_bed, 14.0, Do.REST):
		_bed = Vector2.INF
		_wait = 0.6


func _arrived() -> void:
	super()
	if role == &"sleep":
		_wait = 0.4


## He gets there, but not in a straight line.
func _walk(delta: float) -> void:
	var before := knight.position
	super(delta)
	var step := knight.position - before
	if step.length() < 0.01 or _path.is_empty() or knight.position.distance_to(_path[0]) < 6.0:
		return
	_swing += delta * 2.6
	var aside := knight.position + step.normalized().orthogonal() * cos(_swing) * 24.0 * delta
	if town.grid.has_ground(aside) and (not knight.visible or not _is_shut(aside, _others())):
		knight.position = aside


# ---------------------------------------------------------------- the others

func free_to_talk() -> bool:
	return down < 0 and super()


func greet(at: Vector2) -> void:
	if down < 0:
		super(at)


func scold(thief: Player, words_: String) -> void:
	if down < 0:
		super(thief, words_)


func startled(at: Vector2, words_: String) -> void:
	if down < 0:
		super(at, words_)


func stand_at(stage: DuelStage, at: Vector2, facing: StringName) -> Vector2:
	get_up()
	return super(stage, at, facing)


## A guest talks to him.
func listen() -> void:
	get_up()
	super()


func load_state(state: Dictionary) -> void:
	get_up()
	super(state)


func tell_state() -> Array:
	return super() + [down]


func remote(state: Array) -> void:
	super(state)
	if state.size() > 6 and int(state[6]) != down:
		_lie(int(state[6]))
