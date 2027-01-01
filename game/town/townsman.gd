class_name Townsman
extends Node
## One of the townsfolk on his feet (docs/town.md): through the day he goes where Settlement says (Settlement.role):
## up at dawn, to his work, with his goods to the stores and the market, an evening of his choice, home to bed. What he makes
## and owns is Settlement's business; this is only the man. Woodcutter and Lamplighter do more of their work for
## real. F: a talk with him (Conversation), and from there his wares (TownsmanPanel).
##
## His figure is a Player scene without input, bag or physics (Player.remote), group townsfolk. In co-op only the
## host's walk by themselves; the others are told where they are (Settlement).

enum Do { THINK, WALK, WORK, REST, SIT, LIE }

const SPEED := 58.0
const BODY := Vector2(14, 9) ## px of ground between two people: beside each other, and before each other (nobody stands in anybody)
const FAR := 760.0 ## px from every player: he isn't drawn

var data: TownsmanData
var person: Settlement.Person
var town: Settlement
var knight: Player
var doing: int = Do.THINK
var role: StringName = &""

var _then: int = Do.THINK ## what he does where he is going
var _aim: Vector2 ## what he is at (he faces it)
var _seat: Array = [] ## [piece, place] he is on his way to
var _path: PackedVector2Array = PackedVector2Array()
var _wait: float = 1.0
var _strokes: int = 0
var _struck: bool = false
var _stops: Array = [] ## places still to go to on this errand
var _gate := Vector2i.MAX ## the gate he opened and shuts behind him
var _lost: int = 0
var _load_sprite: Sprite2D
var _hint: Node2D
var _near: bool = false
var _goal := Vector2.INF
var _from := Vector2.ZERO ## where he stood before he sat or lay down
var _held_id: String = ""
var chatting: bool = false ## in a talk with a neighbour (TownTalk)
var _to_turn: Townsman ## whom he listens to
var _linger: float = 0.0 ## s he stays seated or lies there (0: till the hour is over)
var job: Dictionary = {} ## what he works at now (Routine.job)
var _worked: float = randf_range(30.0, 70.0) ## s until he may take a break
var _mug: Node2D ## before him on the table in the tavern
var _bought: bool = false
var errand: Dictionary = {} ## whom he is on his way to, and why (TownMinds)
var table_game: ConquestTableGame ## he sits (or is on his way) to a match with a neighbour (ConquestTables)
var said: String = "" ## his last answer to the player (the panel shows it)
var spoke_to_hunter: int = -1 ## the day he last walked up to a hunter
var _blocked: float = 0.0 # s somebody has been in his way
var _ghost: float = 0.0 # s he may squeeze past, when there is no other way
var _bend: float = 1.0 # on which side he goes round: 1 his right
var _bent: bool = false # he has left his path to get round somebody
var cross: float = 0.0 ## s he won't talk to the hunter at this PC (CropTheft)
var start_left: float = 0.0 ## s he stands there shocked (CropTheft)
var mood: StringName = &"" ## the stroke his feelings make him do (FieldHand.STYLES), without work in hand
var _mood_t: float = 0.0
var sour: float = 0.0 ## s he is too angry for small talk (host)
var _thief: Player ## whom he is after
var _after: float = 0.0
var _shouted: bool = false
var hand: FieldHand ## his work in the fields, step by step (FieldWork)
var _rolled: float = 0.0 ## how far his cart has gone: its wheels turn
var _rolled_at := Vector2.ZERO
var _load_back: Sprite2D ## what he carries, seen from the far side
var at_board: DuelStage ## he plays Crown & Conquest with hunters, standing at their table (DuelStage; host only)
var _heard: float = 0.0 ## a guest is talking to him: he waits (co-op)


func setup(town_: Settlement, person_: Settlement.Person) -> void:
	town = town_
	person = person_
	data = person.data
	name = String(data.id).capitalize()


func _ready() -> void:
	add_to_group(&"item_use_handler")
	var player := get_tree().get_first_node_in_group(&"player") as Player
	knight = (load("res://game/player/player.tscn") as PackedScene).instantiate() as Player
	knight.remote = true
	knight.set_meta(&"figure", "town_" + String(data.id))
	knight.name = String(data.id).capitalize()
	knight.start_kit = null
	knight.get_node(^"Fishing").free()
	(knight.get_node(^"Camera2D") as Camera2D).enabled = false
	knight.collision_layer = 0
	knight.collision_mask = 0
	knight.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	knight.position = _start_place()
	player.get_parent().add_child(knight)
	knight.remove_from_group(&"remote_player") # not one of the hunters: nothing hunts him
	knight.add_to_group(&"townsfolk")
	knight.sprite.play(&"idle_south")
	if data.abed:
		knight.set_meta(&"abed", data.abed)
	knight.wading = Wading.make(knight) # (only for the rain: he never goes into the water)
	hold(null)
	_load_sprite = Sprite2D.new()
	_load_sprite.name = "Load"
	_load_sprite.position = Vector2(-8, -14)
	_load_sprite.visible = false
	knight.add_child(_load_sprite)
	_load_back = Sprite2D.new()
	_load_back.name = "LoadBehind"
	_load_back.visible = false
	knight.get_node(^"BehindBody").add_child(_load_back)
	_mug = Node2D.new()
	_mug.name = "Mug"
	_mug.visible = false
	_mug.draw.connect(_draw_mug)
	knight.add_child(_mug)
	_hint = WorldHint.attach(knight, _draw_hint)


func _start_place() -> Vector2:
	var r := TownPlan.rect_of(data.home)
	return Vector2(r.position.x + r.size.x / 2, r.end.y + 1) * 16.0 + Vector2(8, 8)


# ---------------------------------------------------------------- his day

var _due: float = randf() * 0.05
var _unasked: bool = true


## What is only for the eye stands still while nobody is near: his body's pieces, the water on him.
func _rest_looks(on: bool) -> void:
	for n in knight.find_children("*", "", true, false):
		if n is CharacterRig or n is Wading or n is Soaking:
			n.set_process(on)
	knight.set_process(on)
	if on:
		knight.rig.refresh()


func _process(delta: float) -> void:
	_due += delta
	if not knight.visible and _due < 0.05: # far from everybody his day goes on in longer steps
		return
	delta = _due
	_due = 0.0
	cross = maxf(cross - delta, 0.0)
	sour = maxf(sour - delta, 0.0)
	_talk_hint()
	_drink()
	_place_load()
	var was_seen := knight.visible
	knight.visible = Coop.players(get_tree()).any(func(p: Player) -> bool: return p.global_position.distance_to(knight.position) < FAR * CameraZoom.wide())
	if was_seen != knight.visible or _unasked:
		_unasked = false
		_rest_looks(knight.visible)
	if Coop.guest():
		if _goal != Vector2.INF:
			knight.position = knight.position.lerp(_goal, 1.0 - exp(-12.0 * delta))
		_strokes_seen(delta)
		return
	if not Settlement.at_work or not town.grid.ready_once:
		return
	if at_board != null:
		if is_instance_valid(at_board):
			stand()
			return
		at_board = null
	_ask_role -= 1
	var now := role
	if table_game == null or not table_game.holds(): # (he plays to the end)
		if _ask_role <= 0 or role == &"":
			_ask_role = 8
			_role_now = town.role(person)
		now = _role_now
	if _after > 0.0:
		_go_after(delta)
		return
	if start_left > 0.0:
		_startle(delta)
		return
	if now != role:
		role = now
		_stops.clear()
		leave_field()
		errand = {}
		_linger = 0.0
		town.talk.leave(self)
		if table_game:
			table_game.stop()
		if doing in [Do.SIT, Do.LIE]:
			_get_up()
		_wait = randf_range(0.0, 2.0) + absi(hash(data.id)) % 14 # not everyone at the stroke of the bell
		if doing != Do.WALK or _then in [Do.SIT, Do.LIE]: # (he was on his way to a seat he no longer wants)
			_path = PackedVector2Array()
			stand()
			doing = Do.THINK
		_new_role()
	if town.is_talking(self) or _heard > 0.0: # someone is at his wares
		_heard -= delta
		if knight.rest.kind == RestPose.Kind.NONE:
			stand()
	elif chatting and doing != Do.WALK:
		if is_instance_valid(_to_turn) and not is_seated():
			var to := _to_turn.knight.position - knight.position
			if to.length() > 1.0:
				knight.facing = Player.facing_from(to)
			stand()
	elif _wait > 0.0:
		_wait -= delta
		_worked -= delta
	else:
		_worked -= delta
		_act(delta)
	_make_room(delta)
	_shut_gate()


# ---------------------------------------------------------------- the others

## How near two are: under 1 they would stand in each other.
static func nearness(a: Vector2, b: Vector2) -> float:
	return ((a - b) / BODY).length()


## The feet of everybody else who is about: the townsfolk who don't sit or lie, and the hunters.
func _others() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for m in town.men():
		if m != self and m.knight.rest.kind == RestPose.Kind.NONE:
			out.append(m.knight.position)
	for p: Player in Coop.players(get_tree()):
		if p.rest.kind == RestPose.Kind.NONE and not p.on_boards and not p.is_flying() and not p.is_knocked_out():
			out.append(p.global_position)
	return out


## Where the other townsfolk stand, and where those who walk will stand.
func _taken() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for m in town.men():
		if m != self and m.knight.rest.kind == RestPose.Kind.NONE:
			out.append(m._path[-1] if m.doing == Do.WALK and not m._path.is_empty() else m.knight.position)
	return out


## Would he step into anybody there? (Whoever is in somebody already may always step out.)
func _is_shut(to: Vector2, others: Array[Vector2]) -> bool:
	return others.any(func(o: Vector2) -> bool: return nearness(to, o) < 1.0 and nearness(to, o) < nearness(knight.position, o))


## A step round whoever is in the way: to his right, else to his left. The place he is at: there is none.
func _step_round(way: Vector2, others: Array[Vector2]) -> Vector2:
	for side: float in [_bend, -_bend]:
		for turn: float in [0.5, 0.9, 1.35, 1.8]:
			var to := knight.position + way.rotated(turn * side)
			if not _is_shut(to, others) and town.grid.has_ground(to):
				_bend = side
				return to
	return knight.position


var _ask_role: int = randi() % 8 ## frames till he asks again what is to be done now
var _role_now: StringName = &""
var _room_in: int = randi() % 6 ## frames till he looks again whether he stands in somebody


## He stands in somebody (one got up, a hunter walked into him): he steps aside. At his work he stays; the other goes.
func _make_room(delta: float) -> void:
	if not knight.visible or knight.rest.kind != RestPose.Kind.NONE or doing in [Do.WALK, Do.WORK] or not _path.is_empty():
		return
	_room_in -= 1
	if _room_in > 0:
		return
	var out := Vector2.ZERO
	for o in _others():
		var near := nearness(knight.position, o)
		if near < 0.98:
			var off := (knight.position - o) / BODY
			out += (off.normalized() if off.length() > 0.05 else Vector2.from_angle(float(absi(hash(data.id)) % 628) / 100.0)) * (1.0 - near + 0.2)
	if out == Vector2.ZERO:
		_room_in = 6
		return
	for turn: float in [0.0, 0.8, -0.8, 1.5, -1.5]:
		var to := knight.position + out.normalized().rotated(turn) * 34.0 * delta
		if town.grid.has_ground(to):
			knight.position = to
			return


func _act(delta: float) -> void:
	match doing:
		Do.THINK, Do.REST:
			_think()
		Do.WALK:
			_walk(delta)
		Do.WORK:
			if hand:
				_field(delta)
			else:
				_work()
		Do.SIT, Do.LIE:
			if _linger > 0.0:
				_linger -= delta
				if _linger <= 0.0:
					_get_up()


## A new part of the day begins (for those who do something then).
func _new_role() -> void:
	_bought = false
	if role == &"market":
		_stops = town.errands(person)
	job = Routine.job(data, town.season(), role == &"together")


func _think() -> void:
	if table_game:
		leave_field()
		table_game.seat(self)
		return
	if hand: # (he goes on where he was)
		doing = Do.WORK
		return
	if not errand.is_empty() and town.minds.meet(self):
		return
	match role:
		&"sleep":
			_to_piece(&"sleep", data.home, Do.LIE)
		&"tavern":
			if randf() < 0.3 and ((randf() < 0.4 and town.minds.act(self)) or _pastime()):
				return
			_to_piece(&"sit", &"tavern", Do.SIT, randf_range(35.0, 80.0))
		&"meal": # noon: at his own table, or in summer on a bench in the open
			var out_of_doors: bool = Routine.of(town.season())["meal"] == "outside" and not town.talk.is_wet()
			var seat := town.seat_near(self, knight.position, 24.0 * 16.0, false) if out_of_doors else []
			if seat.is_empty() or not _to_seat(seat, Do.SIT, 0.0):
				_to_piece(&"sit", data.home, Do.SIT)
		&"feast":
			_to_feast()
		&"social": # by the fire on the square, or on a bench there
			_to_feast()
		&"shop":
			_to_shop()
		&"stroll":
			_stroll()
		&"crops": # by night, with a torch
			job = {"label": "CHECKING THE CROPS", "tool": null, "clip": "", "outdoors": true, "field": true}
			hand = FieldHand.new(self, TownField.now.work)
			hand.acts = TownField.now.theft.round_of(hand)
			doing = Do.WORK
		&"lend_hand":
			job = Routine._in_the_fields()
			if job.is_empty():
				_stroll()
			else:
				_go_to_job()
		&"together":
			job = Routine.job(data, town.season(), true)
			_go_to_job()
		&"home":
			if randf() < 0.4 and _pastime():
				return
			_to_piece(&"sit", data.home, Do.SIT, randf_range(20.0, 50.0))
		&"market":
			if _stops.is_empty():
				_stand_about()
			else:
				var stop: Array = _stops.pop_front()
				carry(stop[1])
				go(stop[0], 30.0, Do.REST)
		_:
			if not _break():
				_to_work()


func _to_work() -> void:
	job = Routine.job(data, town.season(), false)
	_go_to_job()


## To the merchant: at his stall while he keeps it, else at his counter. He carries home what he got.
func _to_shop() -> void:
	if _bought:
		_to_piece(&"sit", data.home, Do.SIT, randf_range(20.0, 50.0))
		return
	_bought = true
	var stalls := town.pieces_in(&"market", [&"shop_counter" if town.season() in [&"winter", &"long_dusk"] or town.talk.is_wet() else &"market_stall"] as Array[StringName])
	if stalls.is_empty() or not _linger_at(town.foot_of(stalls[randi() % stalls.size()])):
		_to_piece(&"sit", data.home, Do.SIT, randf_range(20.0, 50.0))
	elif not person.goods.is_empty():
		carry(Settlement.item(person.goods.keys()[-1]))


## Along the streets, a halt now and then.
func _stroll() -> void:
	var street: Array = TownPlan.STREETS[randi() % 7]
	var part := randi_range(1, street.size() - 2)
	var at: Vector2 = (street[part] as Vector2).lerp(street[part + 1], randf_range(0.1, 0.9)) * 16.0
	carry(null)
	hold(null)
	if at.distance_to(knight.position) > 45.0 * 16.0 or not go(at, 30.0, Do.REST):
		_wait = 1.0


## A mug stands before him while he sits in the tavern; now and then he lifts it.
func _drink() -> void:
	var there := is_seated() and knight.rest.kind == RestPose.Kind.SIT and data.id != Routine.COOK and TownPlan.building_at(Home.tile_at(knight.position)) == &"tavern"
	if there != _mug.visible:
		_mug.visible = there
	if there:
		var t := fmod(Time.get_ticks_msec() / 1000.0 + float(absi(hash(data.id)) % 90) / 10.0, 9.0)
		var up := roundf(5.0 * clampf(sin(t * PI / 1.6), 0.0, 0.8)) if t < 1.6 else 0.0
		var side: float = {&"east": 7.0, &"west": -7.0}.get(knight.facing, 5.0)
		_mug.position = Vector2(side, -9.0 - up)
		_mug.show_behind_parent = knight.facing == &"north"


func _draw_mug() -> void:
	_mug.draw_texture(Carried.picture(Settlement.item(&"ale")), Vector2(-3, -6))


## Round the bonfire: on a bench, or on his feet in the ring.
func _to_feast() -> void:
	if randf() < 0.35:
		var seat := town.seat_near(self, TownPlan.SQUARE * 16.0, 8.0 * 16.0, false)
		if not seat.is_empty() and _to_seat(seat, Do.SIT, randf_range(20.0, 45.0)):
			return
	var a := randf() * TAU
	if _linger_at((TownPlan.SQUARE + Vector2(cos(a) * 4.2, sin(a) * 2.6 - 0.5)) * 16.0):
		_aim = TownPlan.SQUARE * 16.0


func _go_to_job() -> void:
	if job.has("field"):
		carry(null)
		hold(null)
		hand = FieldHand.new(self, TownField.now.work)
		doing = Do.WORK
		if role != &"work":
			TownField.now.work.joins(self)
		return
	var at := work_place()
	if at == Vector2.INF:
		_stand_about()
		return
	carry(null)
	_strokes = randi_range(4, 9)
	go(at, 14.0 if job.has("at") else 27.0, Do.WORK, job["clip"] == "tool_chop" and job.has("pieces"))


## Where he works next: one of his pieces, or one of his spots outside.
func work_place() -> Vector2:
	if job.has("field"): # (step by step: FieldHand)
		return FieldWork.BARN
	if job.has("at"):
		var spot: Array = job["at"][randi() % (job["at"] as Array).size()]
		return Vector2(spot[0], spot[1]) * 16.0 + Vector2(8, 8)
	var kinds: Array[StringName] = []
	kinds.assign(job["pieces"])
	var found := town.pieces_in(StringName(job["place"]), kinds)
	if found.is_empty():
		return Vector2.INF
	return town.foot_of(found[randi() % found.size()])


## In the fields. When there is nothing for him there: what else he has to do, or a rest.
func _field(delta: float) -> void:
	if hand.act.is_empty() and hand.acts.is_empty() and _worked <= 0.0 and role == &"work" and not hand.work.is_harvest():
		leave_field()
		if _break():
			return
		_to_work()
		return
	if hand.tick(delta):
		return
	leave_field()
	if role == &"work" and data.id == &"osric":
		for i in 6:
			job = Routine.job(data, town.season(), false)
			if not job.has("field"):
				break
		if not job.has("field"):
			_go_to_job()
			return
	_stand_about()


func leave_field() -> void:
	if hand:
		var h := hand
		hand = null
		h.work.leave(h)
		if doing == Do.WORK:
			doing = Do.THINK


func rest_a_while(seconds: float) -> void:
	_wait = seconds
	stand()


## At his work: a few strokes of his tool, or a while bent over it.
func _work() -> void:
	hold(job["tool"])
	if job["clip"] == "":
		stand()
		_wait = randf_range(6.0, 14.0)
		doing = Do.THINK
		return
	var s := knight.sprite
	var clip := StringName("%s_%s" % [job["clip"], knight.facing])
	if s.animation != clip:
		s.play(clip)
		_struck = false
	elif not _struck and s.frame >= int(knight.use_impact_frames.get(StringName(job["clip"]), 3)):
		_struck = true
		if knight.visible:
			knight.play_sound(&"pick_hit" if job["clip"] == "tool_chop" and bool(job["outdoors"]) and job.has("pieces") else ({&"smithy": &"shield_block", &"edmund": &"trunk_knock"}.get(job.get("place", &""), &"grass_rustle")))
	elif not s.is_playing():
		_strokes -= 1
		stand()
		_struck = false
		_wait = randf_range(0.25, 0.7)
		if _strokes <= 0:
			doing = Do.THINK
			_wait = randf_range(0.6, 2.5)


## Nothing to do: near the fire on the square, or where he is.
func _stand_about() -> void:
	doing = Do.REST
	leave_field()
	hold(null)
	carry(null)
	stand()
	_wait = randf_range(3.0, 7.0)
	if town.talk.is_wet():
		if not town.home.is_indoor(Home.tile_at(knight.position)): # he won't stand in the rain for nothing
			_to_piece(&"sit", data.home, Do.SIT, randf_range(20.0, 40.0))
	elif randf() < 0.35:
		go((TownPlan.SQUARE + Vector2(randf_range(-5, 5), randf_range(-1, 3))) * 16.0, 60.0, Do.REST)


# ---------------------------------------------------------------- time off

## After a good spell of work he takes a short break. True when he does.
func _break() -> bool:
	if _worked > 0.0 or data.id == &"osric" and TownField.now and TownField.now.work.is_harvest(): # (ripe grain waits for nobody)
		return false
	_worked = randf_range(28.0, 65.0) if data.id != Routine.COOK or not town.is_evening() else randf_range(8.0, 18.0)
	return (randf() < 0.75 and town.minds.act(self)) or _pastime()


## Whom he has business with, and what he brings him.
const BUSINESS := {
	&"osric": {&"bart": &"cabbage", &"jocelin": &"carrot"}, &"perrin": {&"bart": &"mud_carp", &"jocelin": &"silver_roach"},
	&"godric": {&"hob": &"iron_tools", &"osric": &"iron_tools", &"wat": &"iron_tools", &"jocelin": &"iron_tools"},
	&"hob": {&"godric": &"iron_ore", &"isolde": &"garnet"}, &"rowan": {&"bart": &"boar_meat", &"jocelin": &"leather"},
	&"aldous": {&"jocelin": &"salve", &"bart": &"marshwort"}, &"bart": {&"osric": &"", &"jocelin": &""},
	&"hodge": {&"bart": &"milk", &"osric": &"", &"jocelin": &"wool", &"tam": &"animal_fat", &"edith": &"wool"},
	&"tam": {&"godric": &"charcoal", &"wat": &""}, &"wat": {&"tam": &"logs", &"godric": &"charcoal", &"edmund": &"logs"},
	&"edmund": {&"wat": &"", &"ansel": &"sticks", &"jocelin": &"home_stool"}, &"garrick": {&"tam": &"", &"godric": &"knight_shield", &"rowan": &""},
	&"edith": {&"jocelin": &"linen_tunic", &"hodge": &"", &"isolde": &"spider_silk"}, &"oswin": {&"osric": &"", &"hodge": &"hay", &"rowan": &""},
	&"isolde": {&"hob": &"", &"godric": &"iron_ingot", &"aldous": &"toadstone"}, &"lucan": {&"bart": &"", &"rowan": &"scrolls", &"wat": &""},
	&"barnaby": {&"bart": &"", &"hodge": &""}, &"wilkin": {&"bart": &"", &"edmund": &"", &"barnaby": &""},
}


## What he may sensibly do just now besides working. Sleep is never among it: that is for the night (`role`).
func pastimes() -> Array[String]:
	var out: Array[String] = []
	match role:
		&"work" when data.id == Routine.COOK and town.is_evening(): # his guests are thirsty
			out.append_array(["serve", "serve", "serve", "keg"])
		&"work":
			var dry := not town.talk.is_wet()
			var cold := town.season() in [&"winter", &"long_dusk"]
			if BUSINESS.has(data.id):
				out.append_array(["business", "business"])
			if job.get("clip", "") != "": # it is his back that aches
				out.append("stretch")
			if dry and not cold: # a seat out of doors, a drink at the well
				out.append_array(["sit", "sit"])
				out.append("look")
				if job.get("outdoors", false):
					out.append("drink")
			elif not dry:
				out.append("shelter")
			if dry and cold and _bonfire_burns():
				out.append_array(["fire", "fire"])
		&"tavern":
			out.append_array(["keg", "hearth"])
		&"home":
			out.append("stretch")
	return out


func _bonfire_burns() -> bool:
	var fire := get_tree().get_first_node_in_group(&"campfire") as FuelFire
	return fire != null and fire.is_lit()


func _pastime() -> bool:
	var fancies := pastimes()
	return not fancies.is_empty() and _do(fancies[randi() % fancies.size()])


func _do(what: String) -> bool:
	match what:
		"stretch":
			hold(null)
			play("fidget_scratch")
			doing = Do.REST
			_wait = 1.8
			return true
		"sit", "shelter":
			var seat := town.seat_near(self, knight.position, 18.0 * 16.0, what == "shelter")
			return not seat.is_empty() and _to_seat(seat, Do.SIT, randf_range(12.0, 24.0))
		"fire":
			return _linger_at((TownPlan.SQUARE + Vector2(randf_range(-3, 2), 1.5)) * 16.0)
		"drink":
			var well := get_tree().get_first_node_in_group(&"water_source") as Node2D
			return well != null and well.global_position.distance_to(knight.position) < 40.0 * 16.0 and _linger_at(well.global_position + Vector2(0, 10))
		"look": # at the pond, the beasts in their pens, the hunter's horse and his griffin
			var sights: Array[Vector2] = [Vector2(137, 59) * 16.0]
			for pen: Dictionary in TownPlan.PENS.values():
				sights.append((Vector2(pen["gate"] as Vector2i) + Vector2(1.5, 1.6)) * 16.0)
			for group: StringName in [&"mount_ground", &"mount_griffin"]:
				var beast := get_tree().get_first_node_in_group(group) as Node2D
				if beast:
					sights.append(beast.global_position + Vector2(0, 20))
			var at := sights[randi() % sights.size()]
			return at.distance_to(knight.position) < 34.0 * 16.0 and _linger_at(at)
		"serve":
			var guests := town.men().filter(func(m: Townsman) -> bool: return m.is_seated() and m._mug.visible)
			if guests.is_empty():
				return false
			var guest: Townsman = guests[randi() % guests.size()]
			if not _linger_at(guest.knight.position):
				return false
			carry(Settlement.item([&"ale", &"ale", &"fish_soup", &"boar_pottage"][randi() % 4]))
			return true
		"keg", "hearth":
			var kinds: Array[StringName] = [&"keg" if what == "keg" else &"kitchen"]
			var at := town.pieces_in(&"tavern", kinds)
			return not at.is_empty() and _linger_at(town.foot_of(at[randi() % at.size()]))
		"business":
			var with: Dictionary = BUSINESS[data.id]
			var id: StringName = with.keys()[randi() % with.size()]
			var who := town.man(id)
			if who and who.role == &"work" and who.free_to_talk() and knight.position.distance_to(who.knight.position) < 70.0 * 16.0 and _linger_at(who.knight.position + Vector2(0, 10)):
				if with[id] != &"":
					carry(Settlement.item(with[id]))
				return true
	return false


func _linger_at(at: Vector2) -> bool:
	carry(null)
	hold(null)
	return go(at, 44.0, Do.REST)


## Is he asleep where he sits, stands or lies (not in his bed)?
func is_dozing() -> bool:
	return false


## Somebody wakes him. True when he was asleep.
func wake() -> bool:
	return false


## How high over his feet his words stand.
func head_up() -> float:
	return 24.0 if is_seated() else 36.0


func is_seated() -> bool:
	return knight.rest.kind != RestPose.Kind.NONE


# ---------------------------------------------------------------- with a neighbour (TownTalk)

func free_to_talk() -> bool:
	return _after <= 0.0 and not chatting and table_game == null and at_board == null and doing in [Do.THINK, Do.WORK, Do.REST, Do.SIT] and role in [&"work", &"home", &"tavern", &"meal", &"feast", &"together", &"social", &"shop", &"stroll", &"lend_hand"] and (hand == null or hand.style != &"" and claims_nothing_heavy()) and _heard <= 0.0 and not town.is_talking(self)


## (He won't let go of the plough or the cart for a chat.)
func claims_nothing_heavy() -> bool:
	return not hand.trip and TownField.now.work.claims.get("ox", &"") != data.id


func listen_to(who: Townsman) -> void:
	_to_turn = who
	if doing == Do.WORK:
		if hand:
			hand.style = &""
			FieldHand.rest(knight)
		hold(null)
		_struck = false


## Goes up to him. False when there is no way.
func walk_to(who: Townsman) -> bool:
	_to_turn = who
	return go(who.knight.position, 26.0, Do.REST, true)


func talk_over() -> void:
	if chatting:
		chatting = false
		_to_turn = null
		_wait = randf_range(0.4, 1.4)
		if not is_seated():
			doing = Do.THINK


## Someone comes by: he looks up.
func greet(at: Vector2) -> void:
	if doing in [Do.THINK, Do.REST] and not is_seated():
		knight.facing = Player.facing_from(at - knight.position)
		stand()
		_wait = maxf(_wait, 1.8)


## To a free bed or seat in that building.
func _to_piece(use: StringName, building: StringName, then: int, stay: float = 0.0) -> void:
	carry(null)
	hold(null)
	var seat := town.seat_for(self, use, building)
	if seat.is_empty():
		var r := TownPlan.rect_of(building)
		if TownPlan.building_at(Vector2i((knight.position / 16.0).floor())) != building:
			go(Vector2(r.get_center()) * 16.0, 70.0, Do.REST)
		else:
			doing = Do.REST
			stand()
			_wait = 6.0
		return
	_to_seat(seat, then, stay)


func _to_seat(seat: Array, then: int, stay: float) -> bool:
	carry(null)
	hold(null)
	leave_field()
	_seat = seat
	_linger = stay
	return go(town.home.place_at(seat[0], seat[1]) + Vector2(0, 6), 40.0, then)


func _sit_down() -> void:
	if _seat.is_empty() or not town.home.pieces.has(_seat[0]) or town.home.sitter(_seat[0], _seat[1]) != null:
		doing = Do.THINK
		_wait = 1.0
		return
	if doing == Do.LIE and role != &"sleep": # the night is over
		doing = Do.THINK
		return
	_from = knight.position
	knight.rest.follow([RestPose.Kind.LIE if doing == Do.LIE else RestPose.Kind.SIT, _seat[0], _seat[1]])
	knight.position = town.home.place_at(_seat[0], _seat[1])
	_wait = 1.0
	if role == &"tavern" and randf() < 0.35 and not chatting:
		town.talk.say(self, town.talk._fresh(town.minds.words["arrive"]), "", 1.8)


func _get_up() -> void:
	if knight.rest.kind != RestPose.Kind.NONE:
		knight.rest.follow([RestPose.Kind.NONE, Vector3i.MAX, 0])
		knight.sprite.material = knight.get_meta(&"hair") if knight.has_meta(&"hair") else null
		if _from != Vector2.ZERO:
			knight.position = _from
	doing = Do.THINK


# ---------------------------------------------------------------- getting there

## px/s he walks; in wet clothes a little less.
func pace() -> float:
	return SPEED * (knight.wading.soaking.speed_scale() if knight.wading and knight.wading.soaking else 1.0)


## Sets off for `to`; when there he does `then`. False when there is no way.
func go(to: Vector2, reach: float, then: int, sides: bool = false) -> bool:
	var taken := _taken()
	var round_ := _others()
	_path = town.grid.way(knight.position, to, reach, sides, taken, round_)
	if _path.is_empty():
		_path = town.grid.way(knight.position, to, reach + (8.0 if sides else 14.0), false, taken, round_)
	if _path.is_empty(): # (all of it taken: near them, and he makes room when he is there)
		_path = town.grid.way(knight.position, to, reach + (8.0 if sides else 0.0))
	if _path.is_empty():
		_lost += 1
		_wait = 1.5
		doing = Do.THINK
		stand()
		if (_lost >= 4 and not knight.visible) or _lost >= 14: # shut in somewhere: he finds his own way, best when nobody looks
			_lost = 0
			knight.position = _start_place()
		return false
	_lost = 0
	_blocked = 0.0
	_bent = false
	_aim = to
	_then = then
	doing = Do.WALK
	if then != Do.WORK:
		hold(null)
	return true


func _walk(delta: float) -> void:
	if _path.is_empty():
		doing = _then
		_struck = false
		if doing in [Do.SIT, Do.LIE]:
			_sit_down()
			return
		face(_aim)
		stand()
		_arrived()
		return
	var next := _path[0]
	var fort := town.fort
	var cell := Fort.cell_at(next)
	if fort and fort.kind_at(cell) == &"gate" and not bool(fort.pieces[cell]["open"]):
		fort.toggle_gate(cell)
		_gate = cell
		_wait = 0.35
		stand()
		return
	if _bent and _path.size() > 1 and (_path[1] - next).dot(knight.position - next) > 0.0: # (he is past it already)
		_path.remove_at(0)
		next = _path[0]
	var step := next - knight.position
	var far := pace() * delta
	_ghost = maxf(_ghost - delta, 0.0)
	if knight.visible and _ghost <= 0.0 and step.length() > 0.01:
		var others := _others()
		if _is_shut(knight.position + step.limit_length(maxf(far, 2.0)), others):
			if _path.size() == 1 and step.length() < 22.0: # somebody stands where he wanted to: here is as good
				_path.clear()
				return
			_blocked += delta
			_bent = true
			if _blocked > 2.5: # a narrow door, and neither can go round
				_ghost = 0.9
				_blocked = 0.0
			var to := _step_round(step.normalized() * far, others)
			if to == knight.position:
				stand()
				return
			knight.facing = Player.facing_from(to - knight.position)
			knight.position = to
			play("walk")
			return
		_blocked = maxf(_blocked - delta * 0.5, 0.0)
	if step.length() <= far:
		knight.position = next
		_path.remove_at(0)
	else:
		knight.position += step.normalized() * far
	if step.length() > 0.5:
		knight.facing = Player.facing_from(step)
	play("walk")


func _arrived() -> void:
	if not errand.is_empty() and not chatting:
		_wait = 0.3 # (then he looks for his man: _think)
		return
	if role == &"market":
		carry(null)
		_wait = randf_range(1.5, 3.5)
	elif doing == Do.REST and not chatting:
		_wait = randf_range(5.0, 12.0)


func _shut_gate() -> void:
	if _gate == Vector2i.MAX:
		return
	var fort := town.fort
	if fort == null or fort.kind_at(_gate) != &"gate" or not bool(fort.pieces[_gate]["open"]):
		_gate = Vector2i.MAX
		return
	var at := Fort.cell_center(_gate)
	if at.distance_to(knight.position) < 52.0:
		return
	for who: Player in Coop.players(get_tree()) + town.figures():
		if who.global_position.distance_to(at) < 48.0:
			return # someone else is using it
	fort.toggle_gate(_gate)
	_gate = Vector2i.MAX


# ---------------------------------------------------------------- his figure

func stand() -> void:
	play("idle")


func play(base: String) -> void:
	var clip := StringName("%s_%s" % [base, knight.facing])
	if knight.sprite.animation != clip or not knight.sprite.is_playing():
		knight.sprite.play(clip)


func face(at: Vector2) -> void:
	var to := at - knight.position
	if to.length() > 1.0:
		knight.facing = Player.facing_from(Vector2(to.x, 0) if doing == Do.WORK and job.get("clip", "") == "tool_chop" and job.has("pieces") and absf(to.x) > 6.0 else to)


func hold(item: ItemData) -> void:
	var slot := knight.inventory.slots[0]
	if slot.item != item:
		slot.item = item
		slot.count = 1 if item else 0
		knight.refresh_held()


## A load from the fields: "sheaf", "basket_roots", "sack" ... or "cart:sheaves", the handcart he pushes. "" nothing.
func carry_load(what: String) -> void:
	carry(null)
	if what == "" or TownField.now == null:
		return
	_held_id = "load:" + what
	_place_load()
	_lay_by.call_deferred()


## What he has in both arms is before his belly, the cart in front of him; behind him what is on the far side.
func _place_load() -> void:
	var made := CharacterRig.of(knight)
	if not _held_id.begins_with("load:"):
		_load_back.visible = false
		if _carried:
			_place_carried(made)
		return
	if made:
		made.grip = &"push" if _held_id.begins_with("load:cart") else &"arms"
	var what := _held_id.trim_prefix("load:")
	var away := String(knight.facing).begins_with("north")
	var at: Vector2
	var tex: Texture2D
	if what.begins_with("cart:"):
		var turn := FieldWork.TURNS.find(knight.facing)
		var gone := knight.global_position.distance_to(_rolled_at)
		_rolled = fposmod(_rolled + (gone if gone < 20.0 else 0.0), 1000.0 * FieldWork.WHEEL_STEP * 4.0)
		_rolled_at = knight.global_position
		tex = FieldWork.cart_picture(what.trim_prefix("cart:"), turn, _rolled)
		at = FieldWork._ahead(knight.facing) * FieldWork.SHAFTS + Vector2(-24, -31)
	else:
		tex = TownField.now.work.load_picture(what)
		at = _in_arms(made, tex.get_size())
	var sprite := _load_back if away else _load_sprite
	_load_back.visible = away
	_load_sprite.visible = not away
	sprite.texture = tex
	sprite.centered = false
	sprite.offset = Vector2.ZERO
	sprite.position = at.round()


## A guest sees the same strokes as the host (`tell_state` names the style).
var _seen_style: StringName = &""
var _seen_t: float = 0.0


func _strokes_seen(delta: float) -> void:
	if _seen_style == &"":
		return
	_seen_t += delta
	var s: Dictionary = FieldHand.STYLES[_seen_style]
	FieldHand.show(knight, _seen_style, _seen_t / float(s["beat"]))


var _carried: ItemData ## what he carries in his hands (`carry`), and how: Carried.how


## What he carries in his hands: a mug in one, a pail hanging from it, all else before him in both. His tool is put away meanwhile.
func carry(item: ItemData) -> void:
	if _load_back:
		_load_back.visible = false
	_carried = item
	_load_sprite.visible = item != null
	_load_sprite.texture = Carried.picture(item) if item else null
	_held_id = String(item.id) if item else ""
	_lay_by.call_deferred()


## With his hands full he holds no tool.
func _lay_by() -> void:
	var full := _held_id != "" and _load_sprite.texture != null
	if full != knight.has_meta(&"laden"):
		if full:
			knight.set_meta(&"laden", true)
		else:
			knight.remove_meta(&"laden")
		knight.refresh_held()


## Where a picture of that size is when he has it in his arms: its near side at his belly, his hands under it.
func _in_arms(made: CharacterRig, size: Vector2) -> Vector2:
	var out := made.spot(knight.facing, Vector3(0, 0.1 + size.x / 2.0 / 30.0 * 0.7, 0.07)) if made else Vector2(0, -8)
	return out - Vector2(size.x / 2.0, size.y - 4.0)


func _place_carried(made: CharacterRig) -> void:
	var tex := _load_sprite.texture
	if made == null or tex == null:
		return
	var how := Carried.how(_carried)
	made.grip = how
	var size := tex.get_size()
	var at: Vector2
	var away := String(knight.facing).begins_with("north")
	if how == &"arms":
		at = _in_arms(made, size)
	else:
		var hand_ := (knight.rig.get_node(^"HandR") as Node2D).position
		at = hand_ - (_carried.grip if how == &"" else Vector2(size.x / 2.0, size.y - 2.0))
		away = made.beyond(knight.facing)
	var sprite := _load_back if away else _load_sprite
	_load_back.visible = away
	_load_sprite.visible = not away
	sprite.texture = tex
	sprite.centered = false
	sprite.offset = Vector2.ZERO
	sprite.position = at.round()


# ---------------------------------------------------------------- a word with him

func _talk_hint() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	var turned := town.faced(player) if player != null and player.global_position.distance_to(knight.position) < 36.0 else null
	var near := turned == self and doing != Do.WALK and not knight.has_node(^"SpeechBubble") and not player.talking or turned == null and player != null and not player.is_resting() and not player.on_boards \
		and player.global_position.distance_to(knight.position) < 26.0 and doing != Do.WALK and doing != Do.LIE and not knight.has_node(^"SpeechBubble") and not player.talking
	if near != _near:
		_near = near
		_hint.queue_redraw()


func _draw_hint() -> void:
	if _near:
		WorldHint.draw_key(_hint, Vector2(0, -33))


## Caught in the act: he shouts, and if he has his hands free he comes after the thief and tells him what he thinks of him (CropTheft).
func scold(thief: Player, words_: String) -> void:
	var theft := TownField.now.theft
	town.talk.leave(self)
	look_at_thief(thief)
	town.talk.say(self, theft.words(words_), "anger", 2.2)
	var bound := is_seated() or table_game != null or at_board != null or hand != null and not claims_nothing_heavy()
	if _after > 0.0 or bound or data.id != &"osric":
		return
	leave_field()
	if role == &"crops": # (his round is over)
		theft._night["who"] = &""
	_thief = thief
	_after = 9.0
	_shouted = false
	_wait = 0.7


func look_at_thief(thief: Player) -> void:
	if is_seated() or doing == Do.WALK or hand != null and hand.style == &"" and not claims_nothing_heavy():
		return
	_wait = maxf(_wait, 2.4)
	var to := thief.global_position - knight.position
	if to.length() > 1.0:
		knight.facing = Player.facing_from(to)
	stand()


## A stroke of his mood, over and over.
func _feel(what: StringName, delta: float) -> void:
	if mood != what:
		mood = what
		_mood_t = 0.0
	if what == &"":
		return
	_mood_t += delta
	var s: Dictionary = FieldHand.STYLES[what]
	FieldHand.show(knight, what, _mood_t / float(s["beat"]))


func _calm() -> void:
	if mood != &"":
		mood = &""
		FieldHand.rest(knight)


## He sees that something is gone: a start, a word, a shake of the fist; then he goes on as before.
func startled(at: Vector2, words_: String) -> void:
	start_left = 3.4
	sour = maxf(sour, 5.0)
	knight.facing = Player.facing_from(at - knight.position)
	hold(null)
	town.talk.say(self, words_, "help", 2.4)


func _startle(delta: float) -> void:
	start_left -= delta
	if start_left <= 0.0:
		start_left = 0.0
		_calm()
		stand()
	else:
		_feel(&"shock" if start_left > 2.2 else &"rage" if start_left > 1.1 else &"", delta)
		if start_left <= 1.1:
			_calm()
			stand()


func _go_after(delta: float) -> void:
	_after -= delta
	if not is_instance_valid(_thief) or _after <= 0.0:
		_calm()
		_after = 0.0
		_thief = null
		_path = PackedVector2Array()
		doing = Do.THINK
		return
	if _wait > 0.0:
		_wait -= delta
		return
	var to := _thief.global_position - knight.position
	if to.length() > 26.0 and to.length() < 260.0 and not _shouted:
		if _path.is_empty() or _path[-1].distance_to(_thief.global_position) > 40.0:
			_path = town.grid.way(knight.position, _thief.global_position, 30.0)
			if _path.is_empty():
				_after = 0.0
				doing = Do.THINK
				return
		var step := _path[0] - knight.position
		knight.position += step.limit_length(SPEED * 1.45 * delta)
		if step.length() <= SPEED * 1.45 * delta:
			_path.remove_at(0)
		knight.facing = Player.facing_from(step) if step.length() > 0.5 else knight.facing
		play("walk")
		return
	if not _shouted:
		_shouted = true
		_after = 3.6
		_path = PackedVector2Array()
		town.talk.say(self, TownField.now.theft.words("caught_chase"), "anger", 2.4)
	if _after > 1.2:
		_feel(&"rage", delta) # (his fist in the air)
		return
	_calm()
	stand()


func talk_with() -> void:
	if cross > 0.0 and TownField.now: # he saw what the hunter did
		town.talk.show_words(self, TownField.now.theft.words("cross"), "anger", 1.8)
		return
	town.converse(self)
	Coop.ask(&"talk", [data.id])


func interact(_at: Vector2) -> bool:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null or player.global_position.distance_to(knight.position) > 26.0 or doing == Do.LIE:
		return false
	var nearest := true
	for other in town.men():
		if other != self and other.knight.position.distance_to(player.global_position) < knight.position.distance_to(player.global_position):
			nearest = false
	if not nearest:
		return false
	talk_with()
	return true


## He says what is on his mind.
func answer() -> void:
	said = words() if randf() < 0.2 and town.relations.level(data.id) > 0 else town.minds.to_hunter(self)
	town.relations.happen(data.id, &"talk")
	SpeechBubble.say(knight, said, head_up(), 2.0 + said.length() * 0.04)


## To a table of hunters, wherever it stands: he is there at once. Returns where he was.
func stand_at(stage: DuelStage, at: Vector2, facing: StringName) -> Vector2:
	town.talk.leave(self)
	hold(null)
	if doing in [Do.SIT, Do.LIE] or is_seated():
		_get_up()
	var from := knight.position
	_path = PackedVector2Array()
	doing = Do.THINK
	at_board = stage
	knight.position = at
	knight.facing = facing
	stand()
	return from


func leave_board(to: Vector2) -> void:
	at_board = null
	knight.position = to
	_path = PackedVector2Array()
	doing = Do.THINK
	_wait = 1.0


func listen() -> void:
	_heard = 12.0


func words() -> String:
	var trouble := town.complaint(person)
	if trouble != "" and randf() < 0.6:
		return trouble
	return town.talk.mutter(self)


func handle_item_use(_slot: int, _at: Vector2) -> StringName:
	return &""


# ---------------------------------------------------------------- co-op and saving

func tell_state() -> Array:
	var held := knight.inventory.slots[0].item
	return [knight.position.round(), knight.sprite.animation if (hand == null or hand.style == &"") and mood == &"" else StringName("idle_%s" % knight.facing), held.resource_path if held else "", _held_id, knight.rest.state(), hand.style if hand else mood]


func remote(state: Array) -> void:
	if _goal == Vector2.INF or knight.position.distance_to(state[0]) > 90.0 or state[4][0] != RestPose.Kind.NONE:
		knight.position = state[0]
	_goal = state[0]
	if knight.rest.state() != state[4]:
		knight.rest.follow(state[4])
		if state[4][0] == RestPose.Kind.NONE:
			knight.sprite.material = knight.get_meta(&"hair") if knight.has_meta(&"hair") else null
	hold(SaveGame.resource(state[2]) as ItemData if state[2] != "" else null)
	if String(state[3]).begins_with("load:"):
		if state[3] != _held_id:
			carry_load(String(state[3]).trim_prefix("load:"))
	else:
		carry(Settlement.item(state[3]) if state[3] != "" else null)
	if state[5] != _seen_style:
		_seen_style = state[5]
		_seen_t = 0.0
		if _seen_style == &"":
			FieldHand.rest(knight)
	var clip := StringName(state[1])
	var facing := &""
	for f in Player.FACINGS:
		if String(clip).ends_with("_" + String(f)) and String(f).length() > String(facing).length():
			facing = f
	if facing != &"":
		knight.facing = facing
	if _seen_style == &"" and knight.rest.kind == RestPose.Kind.NONE and knight.sprite.sprite_frames.has_animation(clip) and (knight.sprite.animation != clip or not knight.sprite.is_playing()):
		knight.sprite.play(clip)


func save_state() -> Dictionary:
	return {"position": knight.position if knight.rest.kind == RestPose.Kind.NONE else _from}


func load_state(state: Dictionary) -> void:
	leave_field()
	if town.talk:
		town.talk.leave(self)
	_linger = 0.0
	errand = {}
	_get_up()
	knight.position = state.get("position", knight.position)
	_path = PackedVector2Array()
	role = &""
	doing = Do.THINK
