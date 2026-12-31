class_name CropTheft
extends Node2D
## A hunter helps himself to the farmer's crops (docs/farm.md "Stealing"): F beside a ripe plant pulls it out, and it is his. That is theft. Whoever sees it
## (`witnesses`: awake, near enough, looking that way, no house between; worse in the dark and when he crouches in tall corn) is angry with him: the farmer
## most of all, who comes running, then the others, and by the next morning they have told the farmer. Nobody about: nobody knows, and the farmer only finds
## a gap. He sets a new plant in it (FieldWork._mend). An eye by the F says whether somebody looks.
## Child of TownField, group item_use_handler. The host decides; a guest asks (`&"steal"`) and is told what she got (`&"stolen"`).

const REACH := 15.0 ## px from the point before his feet to the plant
const SIGHT := 176.0 ## px a townsman sees a thief at, by day in the open
const EARSHOT := 34.0 ## px at which he notices whatever way he looks
const CONE := 75.0 ## degrees to each side of where he looks
const TAKES := 0.75 ## s to pull it out
const COOL_OFF := 300.0 ## s they won't talk to the thief
const LOOK := 0.12

var field: TownField
var _hint: Node2D
var _spot: Dictionary = {} ## the plant within his reach
var _seen: bool = false
var _look: float = 0.0
var _busy: float = 0.0
var _taking: Dictionary = {}
var _drawn: String = ""
var unseen: int = 0 ## plants taken that the farmer knows nothing of yet
var alarm: int = -1 ## the day until which he sleeps badly
var _night: Dictionary = {} ## tonight's round: {day, who, hour}
var _shown: Dictionary = {} ## gaps the neighbours have remarked on
var _stroll: float = 3.0
var _rumour: Dictionary = {} ## book of the thief -> how much of it the farmer hears tomorrow


func _ready() -> void:
	name = "CropTheft"
	field = get_parent() as TownField
	add_to_group(&"item_use_handler")
	_hint = WorldHint.attach(self, _draw_hint)
	get_node(^"/root/GameClock").connect(&"day_passed", func(_d: int) -> void: _morning())


func _own() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


# ---------------------------------------------------------------- the plants

## The ripe plant nearest to a place: {bed, row, k (which in the row), at}, or {}.
func ripe_at(at: Vector2) -> Dictionary:
	var best := {}
	var least := REACH
	for bed in field.beds:
		var g: Rect2 = bed["ground"]
		if bed["crop"] in ["", "-"] or float(bed["stage"]) < 3.5 or float(bed["stage"]) > 4.5 or not g.grow(REACH).has_point(at) or (bed["done"] as PackedFloat32Array).is_empty():
			continue
		var gap := field.gap_of(bed)
		var middle := field.row_of(bed, at.y - 4.0)
		for row in range(maxi(middle - 2, 0), mini(middle + 3, (bed["strips"] as Array).size())):
			var first := g.position.x + field.first_of(bed, row)
			var near := roundi((at.x - first) / gap)
			for k in range(maxi(near - 1, 0), near + 2):
				var spot := Vector2(first + k * gap, field.row_at(bed, row))
				var far := spot.distance_to(at)
				if far >= least or spot.x > g.end.x - gap * 0.35 or (spot.x - g.position.x) / g.size.x < float(bed["done"][row]) or (bed["holes"] as Dictionary).has(Vector2i(row, k)) or not field._open_at(bed, spot):
					continue
				least = far
				best = {"bed": bed, "row": row, "k": k, "at": spot}
	return best


# ---------------------------------------------------------------- who sees it

## The townsfolk who see what this hunter does just now.
func witnesses(thief: Player) -> Array[Townsman]:
	var out: Array[Townsman] = []
	var town := field.work.town()
	if town == null:
		return out
	var at := thief.global_position
	var dark := float(field._clock.call(&"darkness"))
	var far := SIGHT * lerpf(1.0, 0.45, dark if not NightVision.lit(get_tree(), at) else dark * 0.3)
	if field.speed_scale_at(at) < 1.0: # (hidden to the shoulders)
		far *= 0.6
	if field._weather:
		far *= 1.0 - 0.3 * clampf(maxf(field._weather.rain, field._weather.fog), 0.0, 1.0)
	for m in town.men():
		if m.knight == null or m.knight.rest.kind == RestPose.Kind.LIE or m.is_dozing():
			continue
		var way := at - m.knight.position
		var d := way.length()
		if d > far or town.home.is_indoor(Home.tile_at(m.knight.position)):
			continue
		if d > EARSHOT and absf(Player.facing_vector(m.knight.facing).angle_to(way)) > deg_to_rad(CONE):
			continue
		if _open_view(town.home, m.knight.position, at):
			out.append(m)
	return out


static func _open_view(home: Home, from: Vector2, to: Vector2) -> bool:
	var steps := ceili(from.distance_to(to) / 8.0)
	for i in steps:
		var t := Home.tile_at(from.lerp(to, float(i) / steps))
		if home.wall_at(t) != &"" or home.is_indoor(t):
			return false
	return true


# ---------------------------------------------------------------- the deed

func interact(at: Vector2) -> bool:
	var player := _own()
	if player == null or player.is_riding() or player.is_flying() or _busy > 0.0:
		return false
	var plant := ripe_at(at)
	if plant.is_empty():
		return false
	if not player.inventory.has_room(_item_of(plant)):
		SpeechBubble.say(player, "My bag is full.", 36.0, 1.4)
		return true
	_taking = plant
	_busy = TAKES
	player.fishing_lock = true # (he is on his knees: he can't walk)
	player.rig.hold(player.rig.main_hand, null)
	return true


static func _item_of(plant: Dictionary) -> ItemData:
	return Settlement.item(StringName(plant["bed"]["crop"]))


func _process(delta: float) -> void:
	var player := _own()
	if player == null:
		return
	if _busy > 0.0:
		_pull(player, delta)
	_neighbours(delta)
	_look -= delta
	if _look > 0.0:
		return
	_look = LOOK
	var free := _busy <= 0.0 and field._distance(player.global_position) < 24.0 and not player.talking and not player.is_riding() and not player.is_flying() and not player.is_resting() and not player.is_knocked_out() \
		and not player.combat_stance and field.work.town() != null and field.work.town().faced(player) == null
	_spot = ripe_at(player.front_point()) if free else {}
	_seen = not _spot.is_empty() and not witnesses(player).is_empty()
	var now := "%s %s" % [_spot.get("at", ""), _seen]
	if now != _drawn:
		_drawn = now
		_hint.queue_redraw()


func _pull(player: Player, delta: float) -> void:
	_busy -= delta
	if player.is_knocked_out() or not player.fishing_lock: # (struck down over it)
		_busy = 0.0
		_let_go(player)
		return
	player.facing = &"east" if (_taking["at"] as Vector2).x > player.global_position.x else &"west"
	FieldHand.show(player, &"pull", clampf((TAKES - _busy) / TAKES * 6.0, 0.0, 5.0))
	if _busy > 0.0:
		return
	_let_go(player)
	var bed: Dictionary = _taking["bed"]
	if Coop.guest():
		Coop.ask(&"steal", [bed["nr"], _taking["row"], _taking["k"]])
	else:
		_give(player, take(player, bed["nr"], _taking["row"], _taking["k"]))


func _let_go(player: Player) -> void:
	player.fishing_lock = false
	FieldHand.rest(player)
	player.refresh_held()


## On the host: the plant is gone, and whoever saw it is angry. Returns [item, how many] ([] when somebody was quicker).
func take(thief: Player, nr: int, row: int, k: int) -> Array:
	if nr < 0 or nr >= field.beds.size():
		return []
	var bed: Dictionary = field.beds[nr]
	if row < 0 or row >= (bed["done"] as PackedFloat32Array).size() or (bed["holes"] as Dictionary).has(Vector2i(row, k)) or float(bed["stage"]) < 3.5 or float(bed["stage"]) > 4.5:
		return []
	var spot := Vector2((bed["ground"] as Rect2).position.x + field.first_of(bed, row) + k * field.gap_of(bed), field.row_at(bed, row))
	if spot.distance_to(thief.global_position) > 60.0 or (spot.x - (bed["ground"] as Rect2).position.x) / (bed["ground"] as Rect2).size.x < float(bed["done"][row]) or Settlement.item(StringName(bed["crop"])) == null:
		return []
	field.set_hole(bed, Vector2i(row, k), -1.0)
	if bed["crop"] in TownField.GRAIN and not (bed["holes"] as Dictionary).has(Vector2i(row, k + 1)): # (a good handful)
		field.set_hole(bed, Vector2i(row, k + 1), -1.0)
	field.work._dirty = true
	field.work._chips(spot + Vector2(0, -2), Color("5a4030"))
	_caught(thief, StringName(bed["crop"]))
	return [StringName(bed["crop"]), 1]


## What he pulled out goes into the bag of the player at this PC.
func _give(player: Player, got: Array) -> void:
	if got.is_empty():
		return
	player.play_sound(&"pluck")
	player.inventory.add(Settlement.item(got[0]), int(got[1]))


func stolen(got: Array) -> void:
	_give(_own(), got)


func _caught(thief: Player, crop: StringName) -> void:
	var town := field.work.town()
	var saw := witnesses(thief)
	alarm = int(field._clock.get(&"day")) + 3
	if not saw.any(func(m: Townsman) -> bool: return m.data.id == &"osric"):
		unseen += 1
	if saw.is_empty():
		return
	var key := Relations.key_of(thief)
	var farmer_saw := saw.any(func(m: Townsman) -> bool: return m.data.id == &"osric")
	var cost := {"item": crop, "extra": -Settlement.price(crop) * 0.25}
	var loudest: Townsman = null
	for m in saw:
		if m.data.id == &"osric":
			town.relations.happen(&"osric", &"crop_theft", cost, key)
			loudest = m
		else: # (a good friend of the farmer takes it harder)
			town.relations.happen(m.data.id, &"saw_theft", {"item": crop, "times": 1.5 if town.minds.bond(m.person, &"osric") >= 70.0 else 1.0}, key)
			if loudest == null or loudest.data.id != &"osric" and m.knight.position.distance_to(thief.global_position) < loudest.knight.position.distance_to(thief.global_position):
				loudest = m
		_cross_with(m, thief)
	if not farmer_saw:
		_rumour[key] = {"item": crop}
	loudest.scold(thief, "caught_farmer" if loudest.data.id == &"osric" else "caught_other")
	for m in saw:
		if m != loudest:
			m.look_at_thief(thief)


## He won't talk to him for a while.
func _cross_with(m: Townsman, thief: Player) -> void:
	m.sour = 60.0
	if thief.remote_peer != 0:
		Coop.tell_to(thief.remote_peer, &"cross", [m.data.id, COOL_OFF])
	else:
		m.cross = COOL_OFF


## By morning the farmer has heard from those who saw it.
func _morning() -> void:
	if Coop.guest() or field.work.town() == null:
		return
	for key: String in _rumour:
		field.work.town().relations.happen(&"osric", &"crop_theft", {"item": _rumour[key]["item"], "times": 0.7}, key)
	_rumour.clear()


# ---------------------------------------------------------------- they find out

## The act for somebody who has just seen that plants are gone: shock, anger, and on with his work.
func outburst(h: FieldHand, shock: String, anger: String, after: String, tool: StringName = &"") -> Array:
	var talk := field.work.town().talk
	return [["call", func() -> void:
		h.m.sour = maxf(h.m.sour, 14.0) # (no small talk now)
		talk.say(h.m, words(shock), "help", 1.6)], ["do", &"shock", 2, tool],
		["call", func() -> void: talk.say(h.m, words(anger), "anger", 2.0)], ["do", &"rage", 5, tool], ["wait", 0.7],
		["call", func() -> void: talk.say(h.m, words(after), "", 1.8)], ["wait", 1.9]]


## A neighbour comes past the fields and sees a gap: a start, a word, and on he goes.
func _neighbours(delta: float) -> void:
	_stroll -= delta
	if _stroll > 0.0 or Coop.guest() or not Settlement.at_work or float(field._clock.call(&"darkness")) > 0.6:
		return
	_stroll = 1.0
	var open := field.work.gaps()
	if open.is_empty():
		return
	for m in field.work.town().men():
		if m.data.id == &"osric" or not m.knight.visible or m.knight.rest.kind != RestPose.Kind.NONE or m.sour > 0.0 or m.start_left > 0.0 or m.chatting or m.hand != null and not m.claims_nothing_heavy():
			continue
		for gap: Array in open:
			var key := "%d %s" % [gap[0]["nr"], gap[1]]
			if not _shown.has(key) and place_of(gap).distance_to(m.knight.position) < 62.0:
				for other: Array in open: # (one word for the lot)
					_shown["%d %s" % [other[0]["nr"], other[1]]] = true
				m.startled(place_of(gap), words("found_other"))
				return


func place_of(gap: Array) -> Vector2:
	var bed: Dictionary = gap[0]
	return Vector2((bed["ground"] as Rect2).position.x + field.first_of(bed, (gap[1] as Vector2i).x) + (gap[1] as Vector2i).y * field.gap_of(bed), field.row_at(bed, (gap[1] as Vector2i).x))


# ---------------------------------------------------------------- by night

## Is it he who gets up this hour to look after the crops? (Settlement.role.) Now and then anyway, often while the farmer sleeps badly.
func keeps_watch(who: StringName, hour: int) -> bool:
	if who != &"osric" and who != &"hodge" or field._season in [&"winter", &"long_dusk"] or Coop.guest():
		return false
	var day := int(field._clock.get(&"day"))
	if int(_night.get("day", -1)) != day:
		var first := field.work.town()._night_from()
		var worried := day <= alarm
		var goes := randf() < (0.8 if worried else 0.25)
		_night = {"day": day, "who": (&"hodge" if randf() < (0.3 if worried else 0.15) else &"osric") if goes else &"", "hour": randi_range(first + 1, 15) if first < 15 else 15}
	return _night["who"] == who and int(_night["hour"]) == hour


## His round with a torch: from field to field, a look about at each, and what he finds.
func round_of(h: FieldHand) -> Array:
	h.m.job["label"] = "CHECKING THE CROPS"
	var talk := field.work.town().talk
	var acts: Array = [["hold", &"torch"], ["wait", 0.8], ["call", func() -> void: talk.say(h.m, words("night_start"), "question", 2.2)], ["wait", 1.2]]
	var stops: Array[Vector2] = [Vector2(117.5, 132.5), Vector2(114.5, 141.0), Vector2(114.6, 147.0), Vector2(107.5, 153.3)]
	if randf() < 0.5:
		stops.reverse()
	for at in stops:
		acts.append_array([["go", at * 16.0, 20.0], ["hold", &"torch"], ["face", &"west"], ["wait", 0.9], ["face", &"south_west"], ["wait", 0.7], ["face", &"north_west"], ["wait", 0.6], ["call", _look_about.bind(h)], ["wait", 0.4]])
	acts.append_array([["call", func() -> void:
		if not h.has_meta(&"found"):
			talk.say(h.m, words("night_end"), "", 2.2)], ["wait", 2.2], ["call", func() -> void: _night["who"] = &""]])
	return acts


## What he sees from here: a hunter in the field, gaps, or that all is well.
func _look_about(h: FieldHand) -> void:
	var talk := field.work.town().talk
	var here := h.m.knight.position
	for p: Player in Coop.players(get_tree()):
		if p.global_position.distance_to(here) < 130.0 and TownField.covers(Home.tile_at(p.global_position)) and not p.is_flying() and not h.has_meta(&"met"):
			h.set_meta(&"met", true)
			h.acts = [["face", Player.facing_from(p.global_position - here)], ["call", func() -> void: talk.say(h.m, words("night_hunter"), "question", 2.6)], ["wait", 3.0]] + h.acts
			return
	if not h.has_meta(&"found"):
		for gap: Array in field.work.gaps():
			var at := place_of(gap)
			if at.distance_to(here) < 210.0:
				h.set_meta(&"found", true)
				unseen = 0 # (the shock is over; in the morning he only sets new ones)
				h.acts = [["go", at + Vector2(-10, 3), 14.0], ["hold", &"torch"], ["face", &"east"]] + outburst(h, "found_shock", "night_found", "night_later", &"torch") + h.acts
				return
	if randf() < 0.4:
		talk.say(h.m, words("night_ok"), "", 1.8)


func words(kind: String) -> String:
	var lines: Array = field._data["words"][kind]
	return lines[randi() % lines.size()]


# ---------------------------------------------------------------- the key and the eye

const EYE_OPEN: Array[String] = ["...KKKKK...", ".KKWWWWWKK.", "KWWWRRRWWWK", "KWWRRKRRWWK", "KWWWRRRWWWK", ".KKWWWWWKK.", "...KKKKK..."]
const EYE_SHUT: Array[String] = ["...........", "...........", "G.........G", ".GG.....GG.", "..GGGGGGG..", ".G..G.G..G.", "..........."]
const INKS := {"K": Color("0a0908"), "W": Color("e6dcc4"), "R": Color("c0392b"), "G": Color("c8bfa8")}


func _draw_hint() -> void:
	if _spot.is_empty():
		return
	var at: Vector2 = (_spot["at"] as Vector2).round() + Vector2(0, -22)
	WorldHint.draw_key(_hint, at + Vector2(-9, 0))
	var plate := Rect2(at + Vector2(-2, -11), Vector2(15, 11))
	_hint.draw_rect(plate, Color("0a0908"))
	_hint.draw_rect(Rect2(plate.position + Vector2(1, 1), Vector2(13, 8)), Color("5c2420") if _seen else Color("3d3731"))
	var eye := EYE_OPEN if _seen else EYE_SHUT
	for y in eye.size():
		for x in eye[y].length():
			if INKS.has(eye[y][x]):
				_hint.draw_rect(Rect2(at + Vector2(x, y - 10), Vector2.ONE), INKS[eye[y][x]])
