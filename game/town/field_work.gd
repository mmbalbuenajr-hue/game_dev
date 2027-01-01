class_name FieldWork
extends Node
## The work on the farmer's fields as it is really done (docs/farm.md "The work"): what is to do now and who does it (`plan`: small acts for a
## FieldHand), what lies about meanwhile (swaths, stooks, baskets, the handcart), the ox with plough and harrow, and the sheaves in the barn that wait for
## the flail. Grain falls only where somebody cuts it, and nothing gets into the stores before somebody has carried it there.
## When nobody is near, or time runs fast, the same work is reckoned instead (`keep_up`, `hour`), so the town never goes hungry for want of a spectator.
## The host works; guests are told (`tell`). Child of TownField. Saved with the town.

const LOADS := preload("res://assets/art/farming/loads.png")
const CARTS := preload("res://assets/art/farming/handcart.png")
const OX := preload("res://assets/art/farming/ox.png")
const LOAD_MAP := "res://data/town/field_loads.json"
const CART := 48 ## px of one picture of the cart
const SHAFTS := 21.0 ## px from him to the middle of the cart he pushes: its shafts end in his hands
const WHEEL_STEP := 1.7 ## px the cart goes between two pictures of its wheels (6.4 px high at the axle, a sixth of a turn in four)
static var _carts: Dictionary = {}
const CART_LOADS := {"": 0, "sheaves": 1, "sacks": 2, "pumpkins": 3, "roots": 4}
const TURNS: Array[StringName] = [&"south", &"south_east", &"east", &"north_east", &"north", &"north_west", &"west", &"south_west"]
const BUNDLE := 52.0 ## px along three rows of grain that make a sheaf
const SHEAF := 7 ## grain in a sheaf
const CART_ROOM := 12 ## sheaves
const STOOK := 5 ## sheaves that lean on each other
const BASKET := 10
const PICKS := 3 ## baskets a day for the town's pots from what stands ripe
const PLOUGHED: Array[StringName] = [&"great_field", &"low_field"] ## by the ox; the small beds by spade
const OX_HOME := Vector2(127.5, 150.5) * 16.0
const CART_HOME := Vector2(116.0, 147.0) * 16.0
const BARN := Vector2(122.0, 143.7) * 16.0 ## before the barn's open front
const WATER := Vector2(105.5, 155.2) * 16.0
const ALWAYS: Array[StringName] = [&"osric"]
const ABLE: Array[StringName] = [&"hodge", &"wat", &"hob", &"rowan", &"edith", &"oswin", &"edmund", &"godric", &"perrin", &"tam", &"ansel", &"lucan"] ## who lends a hand in his free time

var field: TownField
var piles: Dictionary = {} ## number -> {kind: swath / stook / basket / cart, crop, n, at, by}
var barn: Dictionary = {} ## crop -> sheaves that wait for the flail
var ox := {"at": OX_HOME, "west": false, "do": "stand", "gear": "", "gear_at": Vector2.ZERO}
var claims: Dictionary = {} ## what is taken in hand ("bed 0 row 4", "cart", "ox", "pile 7") -> who
var day_of: int = -1
var picks: int = 0
var apples: int = 0
var weeded: int = 0
var _next: int = 1
var _news: float = 0.0
var _dirty: bool = false
var _town: Settlement
var _map: Dictionary
var _shown: Dictionary = {} # pile -> Sprite2D
var _ox_node: Node2D
var _ox_want: Vector2
var _ox_t: float = 0.0
var _ox_idle: String = "stand"
var _ox_idle_left: float = 5.0
var _ox_way: PackedVector2Array = PackedVector2Array()
var _pictures: Dictionary = {}
var _threshed: bool = false
var _spoke: float = 0.0
var _loaded: Dictionary = {}


func _ready() -> void:
	field = get_parent() as TownField
	_map = JSON.parse_string(FileAccess.get_file_as_string(LOAD_MAP))["loads"]
	_ox_want = ox["at"]
	_ox_node = Node2D.new()
	_ox_node.name = "PloughOx"
	_ox_node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_ox_node.position = ox["at"]
	_ox_node.draw.connect(_draw_ox)
	field._entities.add_child.call_deferred(_ox_node)
	if not Coop.guest():
		_pile("cart", "", 0, CART_HOME)
		piles.values()[0]["turn"] = 2


func town() -> Settlement:
	if _town == null or not is_instance_valid(_town):
		_town = get_tree().get_first_node_in_group(&"settlement") as Settlement
	return _town


# ---------------------------------------------------------------- how the rows stand

## The ox and the sower go up and down, two rows to a pass, from the south.
static func pass_of(bed: Dictionary, row: int) -> int:
	return ((bed["strips"] as Array).size() - 1 - row) / 2


static func runs_east(bed: Dictionary, row: int) -> bool:
	return pass_of(bed, row) % 2 == 0


static func rows_of(bed: Dictionary, nth: int) -> Array[int]:
	var last := (bed["strips"] as Array).size() - 1 - nth * 2
	var out: Array[int] = [last]
	if last > 0:
		out.append(last - 1)
	return out


## Somebody may be looking (then nothing happens by itself).
func watched() -> bool:
	if Input.is_action_pressed(&"time_fast"):
		return false
	return Coop.players(get_tree()).any(func(p: Player) -> bool: return field._distance(p.global_position) < TownField.NEAR * 1.15)


## Brings the bed as far as it must be by now when nobody saw it, and reckons what came of it. `fresh`: the crop is new here (or the calendar jumped):
## it simply is so.
func keep_up(bed: Dictionary, due: float, fresh: bool, skipped: bool = false) -> void:
	var rows := (bed["strips"] as Array).size()
	if rows == 0:
		return
	if fresh and _loaded.has(bed["nr"]):
		var kept: Dictionary = _loaded[bed["nr"]]
		_loaded.erase(bed["nr"])
		if kept["stamp"] == bed["stamp"] and (kept["done"] as PackedFloat32Array).size() == rows:
			bed["done"] = (kept["done"] as PackedFloat32Array).duplicate()
			bed["holes"] = (kept.get("holes", {}) as Dictionary).duplicate()
			return
	if not fresh and (Coop.guest() or watched() and not skipped):
		return
	var brought := 0.0
	for i in rows:
		var k := rows - 1 - i
		var want := clampf(due * rows - k, 0.0, 1.0) if due <= 1.0 else floorf(due) + clampf(fposmod(due, 1.0) * rows - k, 0.0, 1.0)
		var had := float(bed["done"][i])
		if want > had and not claims.has("bed %d row %d" % [bed["nr"], i]):
			brought += clampf(want, 0.0, 1.0) - clampf(had, 0.0, 1.0)
			bed["done"][i] = want
	if brought > 0.0 and not fresh:
		_reckon(bed["crop"], brought / rows * harvest_of(bed))


## The crop's time here is over: what still stood is brought in, and what lay about is cleared.
func leaves(bed: Dictionary, day: float) -> void:
	if Coop.guest() or bed["crop"] in ["-", ""] or not bed.has("stamp"):
		return
	var left := 0.0
	var rows := (bed["done"] as PackedFloat32Array).size()
	for d in bed["done"]:
		left += 1.0 - clampf(d, 0.0, 1.0)
	if float(bed["cut"]) > 0.0 and left > 0.0 and day >= 0.0:
		_reckon(bed["crop"], left / rows * harvest_of(bed))
	for key: int in piles.keys():
		var p: Dictionary = piles[key]
		if p["kind"] != "cart" and (bed["ground"] as Rect2).grow(10.0).has_point(p["at"]):
			_reckon(p["crop"], float(p["n"]) * (SHEAF if p["kind"] != "basket" else 1))
			_clear(key)


## Everything a whole bed gives.
func harvest_of(bed: Dictionary) -> float:
	return maxf(float(field._data["yield"].get(bed["crop"], 2.0)) * (bed["tiles"] as Dictionary).size() - (bed["holes"] as Dictionary).size(), 0.0) # (less what was stolen)


## Goods that nobody was seen to carry.
func _reckon(crop: String, n: float) -> void:
	if crop in TownField.GRAIN:
		barn[crop] = float(barn.get(crop, 0.0)) + n / SHEAF
	else:
		bring(StringName(crop), n, &"granary")


## They are in the stores, or on the stall: the merchant pays the farmer, and only takes what he has room and gold for.
func bring(id: StringName, n: float, where: StringName) -> void:
	var t := town()
	if t == null or Coop.guest() or Settlement.item(id) == null:
		return
	var many := roundi(n)
	var osric: Settlement.Person = t.folk.get(&"osric")
	var shop: Settlement.Person = t.folk.get(&"jocelin")
	if osric == null or many <= 0:
		return
	osric.made_today[id] = int(osric.made_today.get(id, 0)) + many
	if where == &"market" and shop:
		var pay := maxi(roundi(Settlement.price(id) * Settlement.BUYS_AT), 1)
		while many > 0 and shop.gold >= pay and int(shop.wares.get(id, 0)) < 16 and t._merchant_takes(shop, id):
			osric.wares[id] = int(osric.wares.get(id, 0)) + 1
			t._hand_over(osric, shop, id, pay)
			many -= 1
	var his := mini(many / 4, 6 - int(osric.wares.get(id, 0))) # (some he sells at his own door)
	if his > 0:
		osric.wares[id] = int(osric.wares.get(id, 0)) + his
		many -= his
	var seed_ := StringName("%s_seeds" % id)
	if Settlement.item(seed_) and int(osric.wares.get(seed_, 0)) < 6:
		osric.wares[seed_] = int(osric.wares.get(seed_, 0)) + 1
	if many > 0:
		t.store(id, many)
	t._news = true
	t.changed.emit()


## An hour of the town's day has passed (Settlement): what nobody saw. Called on the host in the hours of work.
func hour() -> void:
	_new_day()
	if watched() and Settlement.at_work:
		_threshed = false
		return
	var season := field._season
	for gap: Array in gaps().slice(0, 4):
		field.set_hole(gap[0], gap[1], field.today())
	if picks < PICKS:
		var ripe := _ripe_beds()
		if not ripe.is_empty():
			picks += 1
			bring(StringName(ripe[randi() % ripe.size()]["crop"]), BASKET, &"market" if picks == 2 else &"granary")
	if season == &"autumn" and apples < 2 and randf() < 0.3:
		apples += 1
		bring(&"apple", BASKET, &"market")
	for key: int in piles.keys():
		if piles[key]["kind"] != "cart" and not claims.has("pile %d" % key):
			_reckon(piles[key]["crop"], float(piles[key]["n"]) * (SHEAF if piles[key]["kind"] != "basket" else 1))
			_clear(key)
			break
	if not _threshed and (_sheaves() > 12.0 or season in [&"winter", &"long_dusk"]):
		thresh(1)
	_threshed = false


func _sheaves() -> float:
	return barn.values().reduce(func(a: float, b: float) -> float: return a + b, 0.0)


const PRODUCE: Array[StringName] = [&"wheat", &"barley", &"cabbage", &"carrot", &"turnip", &"leek", &"onion", &"pea", &"bean", &"kale", &"pumpkin", &"apple", &"flax"]


## Morning: the merchant's stall gets a few of whatever the granary has plenty of, and pays for it. What the farm hasn't brought in she hasn't got.
func fill_stall() -> void:
	var t := town()
	var shop: Settlement.Person = t.folk.get(&"jocelin")
	var osric: Settlement.Person = t.folk.get(&"osric")
	if shop == null or osric == null:
		return
	var few := 3 if field._season in [&"winter", &"long_dusk"] else 6
	for id in PRODUCE:
		var want := mini(few - int(shop.wares.get(id, 0)), t.stored(id) - 10)
		if want <= 0 or not t._merchant_takes(shop, id):
			continue
		var pay := mini(roundi(Settlement.price(id) * Settlement.BUYS_AT) * want, maxi(shop.gold - 40, 0))
		shop.wares[id] = int(shop.wares.get(id, 0)) + t.draw(id, want)
		shop.gold -= pay
		osric.gold += pay


## Much of it in the stores makes it cheap, little makes it dear.
func plenty(id: StringName) -> float:
	if not id in PRODUCE or town() == null:
		return 1.0
	return clampf(lerpf(1.6, 0.75, clampf(town().stored(id) / 80.0, 0.0, 1.0)), 0.75, 1.6)


func _new_day() -> void:
	var day := int(field._clock.get(&"day"))
	if day != day_of:
		day_of = day
		picks = 0
		apples = 0
		weeded = 0


## Beats so many sheaves out. Returns [crop, grain].
func thresh(sheaves: float) -> Array:
	for crop: String in barn.keys():
		var n := minf(sheaves, float(barn[crop]))
		if n >= 0.5:
			barn[crop] = float(barn[crop]) - n
			if float(barn[crop]) < 0.5:
				barn.erase(crop)
			if claims.values().is_empty() or not claims.has("barn"):
				bring(StringName(crop), n * SHEAF, &"granary")
			return [crop, n * SHEAF]
	return []


# ---------------------------------------------------------------- what is to do

func _ripe_beds() -> Array:
	return field.beds.filter(func(b: Dictionary) -> bool: return not b["crop"] in ["", "flax", "pumpkin"] + TownField.GRAIN and float(b["stage"]) > 3.7 and float(b["stage"]) < 4.4 and float(b["cut"]) < 0.9)


func raining() -> bool:
	return field._weather != null and field._weather.rain > 0.08


func is_harvest() -> bool:
	return field.beds.any(func(b: Dictionary) -> bool: return field.is_open(b) and float(b["cut"]) < 0.995) or piles.values().any(func(p: Dictionary) -> bool: return p["kind"] in ["swath", "stook"])


func has_work() -> bool:
	if raining():
		return not barn.is_empty()
	return true


## More hands are wanted (Settlement asks before the evening's odds are thrown).
func wants_help() -> bool:
	return is_harvest() and not raining() and field._season not in [&"winter", &"long_dusk"] and claims.values().filter(func(w: StringName) -> bool: return w != &"osric").size() < 5


func _claim(what: String, h: FieldHand) -> void:
	claims[what] = h.m.data.id


func _free(what: String) -> bool:
	return not claims.has(what)


func release(m: Townsman) -> void:
	for what: String in claims.keys():
		if claims[what] == m.data.id:
			claims.erase(what)
			if what == "ox":
				_ox_goes_home()


func _busy(kind: String) -> int:
	return claims.keys().filter(func(c: String) -> bool: return c.begins_with(kind)).size()


## He is called away (or it is evening): what he had in hand still gets where it belongs.
func leave(h: FieldHand) -> void:
	if not h.basket.is_empty():
		bring(StringName(h.basket["crop"]), float(h.basket["n"]), &"granary")
		h.basket = {}
	for what: String in claims.keys():
		if claims[what] == h.m.data.id and what == "cart":
			var c := _cart()
			if h.trip or c.is_empty():
				_pile("cart", "", 0, _open_ground(h.m.knight.position))
	h.stop()
	release(h.m)
	h.m.carry_load("")


## What he does next, as acts for his FieldHand. Empty: nothing.
func plan(h: FieldHand) -> Array:
	if h.m.role == &"crops":
		return []
	_new_day()
	if float(field._clock.call(&"darkness")) > 0.75 or field._season == &"long_dusk" and randf() < 0.3:
		return []
	h.trip = false
	var his: bool = h.m.data.id == &"osric"
	if not raining():
		if his:
			var mending := _mend(h)
			if not mending.is_empty():
				return mending
		if his and picks == 0:
			var early := _pick(h)
			if not early.is_empty():
				return early
		for what: Callable in ([_haul, _tie, _harvest, _tie_last, _team, _pick, _apples, _dig, _sow] if his else [_tie, _haul, _harvest, _tie_last, _lead, _sow, _apples]):
			var acts: Array = what.call(h)
			if not acts.is_empty():
				return acts
	if his or raining():
		var flail := _thresh(h)
		if not flail.is_empty():
			return flail
	if raining() or not his and is_harvest():
		return []
	return _tend(h)


# ---------------------------------------------------------------- what was stolen (CropTheft)

## Gaps in standing crops: [bed, Vector2i(row, which)].
func gaps() -> Array:
	var out: Array = []
	if field._season in [&"winter", &"long_dusk"]:
		return out
	for bed in field.beds:
		if bed["crop"] in ["", "-"] or (bed["done"] as PackedFloat32Array).is_empty() or field.is_open(bed): # (what is being cut anyway needs no new plants)
			continue
		for key: Vector2i in bed["holes"]:
			if float(bed["holes"][key]) < 0.0 and key.x < (bed["done"] as PackedFloat32Array).size():
				out.append([bed, key])
	return out


## He has found gaps in his rows: a word about it, then new plants from his basket, a few at a time.
func _mend(h: FieldHand) -> Array:
	var open := gaps()
	if open.is_empty():
		return []
	h.m.job["label"] = "PLANTING ANEW"
	var place := field.theft.place_of
	var from: Vector2 = h.m.knight.position
	open.sort_custom(func(a: Array, b: Array) -> bool: return from.distance_squared_to(place.call(a)) < from.distance_squared_to(place.call(b)))
	var acts: Array = [["go", (place.call(open[0]) as Vector2) + Vector2(-9, 2), 3.0], ["face", &"east"]]
	if field.theft.unseen > 0: # he didn't know
		field.theft.unseen = 0
		h.m.person.happy = maxf(h.m.person.happy - 3.0, 0.0)
		acts.append_array(field.theft.outburst(h, "found_shock", "found_angry", "found_on"))
	elif randf() < 0.4:
		acts.append_array([["call", func() -> void: town().talk.say(h.m, field.theft.words("found_known"), "anger")], ["wait", 1.6]])
	for gap: Array in open.slice(0, 5):
		acts.append_array([["load", "seed_basket"], ["go", (place.call(gap) as Vector2) + Vector2(-9, 2), 3.0], ["load", ""], ["face", &"east"], ["do", &"spade", 2, &"shovel"], ["do", &"set", 1, &"", func() -> void:
			if (gap[0]["holes"] as Dictionary).has(gap[1]):
				field.set_hole(gap[0], gap[1], field.today())
				_dirty = true], ["hold", &""]])
	return acts


# ---------------------------------------------------------------- harvest

## Grain with the sickle, flax and roots pulled by hand, pumpkins into the cart.
func _harvest(h: FieldHand) -> Array:
	for bed in field.beds:
		if not field.is_open(bed) or bed["crop"] in ["", "-"]:
			continue
		var crop: String = bed["crop"]
		var rows: int = (bed["strips"] as Array).size()
		var tag := "bed %d row " % bed["nr"]
		if crop == "pumpkin" and _busy(tag) > 0:
			continue
		for i in range(rows - 1, -1, -1):
			if float(bed["done"][i]) >= 0.999 or not _free(tag + str(i)):
				continue
			var ends := span(bed, i)
			if float(bed["done"][i]) < ends.x:
				field.set_done(bed, i, ends.x)
			if i < rows - 1 and float(bed["done"][i + 1]) < 0.999 and (float(bed["done"][i + 1]) - float(bed["done"][i])) * (bed["ground"] as Rect2).size.x < 26.0 or _busy(tag) >= 4:
				return [["wait", 1.2]] if h.m.data.id != &"osric" else [] # (they go one behind the other, like steps: nobody stands in the corn)
			if crop == "pumpkin":
				return _cut_pumpkins(h, bed, i)
			_claim(tag + str(i), h)
			return _reap(h, bed, i) if crop in TownField.GRAIN or crop == "flax" else _pull(h, bed, i)
	return []


func _reap(h: FieldHand, bed: Dictionary, row: int) -> Array:
	h.m.job["label"] = "REAPING"
	var g: Rect2 = bed["ground"]
	var y := field.row_at(bed, row) + 1.0
	var grain: bool = bed["crop"] in TownField.GRAIN
	var step := 9.0 / g.size.x
	var end := span(bed, row).y
	var at := func() -> Vector2: return Vector2(clampf(g.position.x + minf(float(bed["done"][row]), span(bed, row).y) * g.size.x - 7.0, g.position.x + 6.0, g.end.x), y)
	var cut := func() -> void:
		var was := float(bed["done"][row])
		field.set_done(bed, row, was + step if was + step < end else 1.0)
		_dirty = true
		if h.m.knight.visible:
			field.life.reaped(h.m.knight.global_position)
			_chips(at.call() + Vector2(10, -7), Color("d9b860") if grain else Color("7d8a4a"))
		if row % 3 == 1 and int(was * g.size.x / BUNDLE) != int(float(bed["done"][row]) * g.size.x / BUNDLE):
			_pile("swath", bed["crop"], 1, Vector2(g.position.x + was * g.size.x + 6.0, y + 2.0))
		if float(bed["done"][row]) >= 1.0:
			h.next()
	var walk := func(_delta: float) -> bool: return true
	var acts: Array = [["go", at.call(), 2.0], ["face", &"east"], ["call", func() -> void: _say(h, "reap")]]
	for i in ceili((end - float(bed["done"][row])) / step):
		acts.append(["do", &"reap" if grain else &"pull", 1, &"sickle" if grain else &"", cut])
		acts.append(["run", _shuffle.bind(h, at)])
	return acts


## A small step on along the row, bent as he is.
func _shuffle(delta: float, h: FieldHand, at: Callable) -> bool:
	var to: Vector2 = at.call()
	h.m.knight.position = h.m.knight.position.move_toward(to, 30.0 * delta)
	if h.m.knight.position.distance_to(to) < 0.6:
		h.m.knight.facing = &"east"
		return true
	h.m.play("walk")
	return false


## Swaths tied into sheaves and stood up together. A few at a time while the grain still falls.
func _tie(h: FieldHand) -> Array:
	return _bind(h, 1 if h.m.data.id != &"osric" and _busy("tie") < 2 else 5)


func _tie_last(h: FieldHand) -> Array:
	return _bind(h, 1)


func _bind(h: FieldHand, least: int) -> Array:
	var open := piles.keys().filter(func(k: int) -> bool: return piles[k]["kind"] == "swath" and _free("pile %d" % k))
	if open.size() < least:
		return []
	var from := h.m.knight.position
	open.sort_custom(func(a: int, b: int) -> bool: return (piles[a]["at"] as Vector2).distance_to(from) < (piles[b]["at"] as Vector2).distance_to(from))
	var key: int = open[0]
	var p: Dictionary = piles[key]
	_claim("pile %d" % key, h)
	_claim("tie %s" % h.m.data.id, h)
	h.m.job["label"] = "TYING SHEAVES"
	var lean := -1
	for k: int in piles:
		var s: Dictionary = piles[k]
		if s["kind"] == "stook" and s["crop"] == p["crop"] and int(s["n"]) < STOOK and _free("load %d" % k) and (s["at"] as Vector2).distance_to(p["at"]) < 110.0:
			lean = k
			break
	var spot: Vector2 = piles[lean]["at"] if lean >= 0 else (p["at"] as Vector2) + Vector2(6, 1)
	var side := 1.0 if from.x < (p["at"] as Vector2).x else -1.0
	return [["hold", &""], ["go", (p["at"] as Vector2) + Vector2(-9.0 * side, 1), 2.0], ["face", &"east" if side > 0 else &"west"], ["do", &"tie", 5, &""],
		["call", func() -> void: _clear(key)], ["load", "sheaf"], ["go", spot + Vector2(-10, 1), 3.0], ["face", &"east"], ["do", &"set", 1, &"", func() -> void:
			h.m.carry_load("")
			if piles.has(lean) and int(piles[lean]["n"]) < STOOK + 2:
				piles[lean]["n"] = int(piles[lean]["n"]) + 1
				_show(lean)
			else:
				_pile("stook", p["crop"], 1, spot)]]


## Roots, greens and pods: he kneels, pulls, shakes the earth off and fills his basket.
func _pull(h: FieldHand, bed: Dictionary, row: int) -> Array:
	h.m.job["label"] = "HARVESTING"
	var g: Rect2 = bed["ground"]
	var y := field.row_at(bed, row) + 3.0
	var gap := maxf(float(field._data["spacing"][bed["crop"]][0]), 12.0)
	var step := gap / g.size.x
	var each := harvest_of(bed) / (bed["strips"] as Array).size() * step
	var at := func() -> Vector2: return Vector2(clampf(g.position.x + minf(float(bed["done"][row]), span(bed, row).y) * g.size.x - 5.0, g.position.x + 4.0, g.end.x), y)
	h.basket = {"crop": bed["crop"], "n": 0.0}
	var stands := [_pile("basket", bed["crop"], 0, at.call() + Vector2(-9, 3))]
	var acts: Array = [["go", at.call(), 2.0], ["face", &"east"]]
	var end := span(bed, row).y
	var left := end - float(bed["done"][row])
	var take := func() -> void:
		field.set_done(bed, row, float(bed["done"][row]) + step if float(bed["done"][row]) + step < end else 1.0)
		h.basket["n"] = float(h.basket["n"]) + each
		_dirty = true
		_chips(h.m.knight.position + Vector2(8, -2), Color("5a4030"))
		if piles.has(stands[0]):
			piles[stands[0]]["n"] = ceili(float(h.basket["n"]))
			piles[stands[0]]["at"] = at.call() + Vector2(-9, 3)
			_show(stands[0])
	for i in mini(ceili(left / step), maxi(int(BASKET / maxf(each, 0.1)), 3)):
		acts.append(["do", &"pull", 1, &"", take])
		acts.append(["run", _shuffle.bind(h, at)])
	acts.append(["call", func() -> void: _clear(stands[0])])
	return acts + _deliver(h, bed["crop"])


## With the full basket to the granary, or every other time to the merchant's stall.
func _deliver(h: FieldHand, crop: String, to: StringName = &"") -> Array:
	var t := town()
	var where := to if to != &"" else (&"market" if randi() % 2 == 0 and not raining() else &"granary")
	var door := Vector2.INF
	if where == &"market":
		var stalls := t.pieces_in(&"market", [&"market_stall"] as Array[StringName])
		door = t.foot_of(stalls[randi() % stalls.size()]) if not stalls.is_empty() else Vector2.INF
	if door == Vector2.INF:
		where = &"granary"
		door = t.store_place(&"granary")
	if door == Vector2.INF:
		return [["call", func() -> void: _hand_in(h, where)]]
	return [["load", _basket_of(crop)], ["call", func() -> void: h.m.job["label"] = "CARRYING IT TO THE %s" % ("MARKET" if where == &"market" else "GRANARY")],
		["go", door, 22.0], ["do", &"set", 2, &""], ["call", func() -> void: _hand_in(h, where)], ["load", "basket"], ["wait", 0.6], ["load", ""]]


func _hand_in(h: FieldHand, where: StringName) -> void:
	if not h.basket.is_empty():
		bring(StringName(h.basket["crop"]), float(h.basket["n"]), where)
	h.basket = {}


static func _basket_of(crop: String) -> String:
	return "basket_green" if crop in ["onion", "pea", "bean", "apple"] else "basket_roots"


## A basket for the pot from what stands ripe; the rest stands on.
func _pick(h: FieldHand) -> Array:
	var ripe := _ripe_beds()
	if picks >= PICKS or ripe.is_empty() or _busy("pick") > 0:
		return []
	var bed: Dictionary = ripe[randi() % ripe.size()]
	picks += 1
	_claim("pick", h)
	h.m.job["label"] = "PICKING FOR THE POT"
	h.basket = {"crop": bed["crop"], "n": BASKET}
	var g: Rect2 = bed["ground"]
	var y := field.row_at(bed, randi() % (bed["strips"] as Array).size()) + 3.0
	var x := randf_range(g.position.x + 14.0 + float(bed["cut"]) * g.size.x, g.end.x - 40.0)
	var stands := [_pile("basket", bed["crop"], 0, Vector2(x - 9, y + 3))]
	var acts: Array = [["go", Vector2(x, y), 3.0], ["face", &"east"]]
	for i in 4:
		acts.append(["do", &"pull", 1, &"", func() -> void:
			_chips(h.m.knight.position + Vector2(8, -2), Color("4d6b2c"))
			if piles.has(stands[0]):
				piles[stands[0]]["n"] = i + 2
				_show(stands[0])])
	acts.append(["call", func() -> void: _clear(stands[0])])
	return acts + _deliver(h, bed["crop"], &"market" if picks == 2 else &"granary")


func _apples(h: FieldHand) -> Array:
	if field._season != &"autumn" or apples >= 2 or _busy("apples") > 0:
		return []
	var trees := TownPlan.YARD.filter(func(r: Array) -> bool: return r[0] == "apple_tree")
	apples += 1
	_claim("apples", h)
	h.m.job["label"] = "PICKING APPLES"
	h.basket = {"crop": "apple", "n": BASKET}
	var foot := Vector2((trees[randi() % trees.size()][1] as Vector2i) * 16) + Vector2(8, 26)
	var stands := [-1]
	return [["go", foot, 20.0], ["face", &"north"], ["call", func() -> void: stands[0] = _pile("basket", "apple", 2, h.m.knight.position + Vector2(11, 2))],
		["do", &"reach", 7, &""], ["call", func() -> void: _clear(stands[0])]] + _deliver(h, "apple", &"market")


# ---------------------------------------------------------------- the handcart

func _cart() -> Dictionary:
	for k: int in piles:
		if piles[k]["kind"] == "cart":
			return {"key": k, "p": piles[k]}
	return {}


## He takes the shafts. Where it stood it is no more.
func _take_cart(h: FieldHand, load_: String) -> void:
	var c := _cart()
	if not c.is_empty():
		_clear(c["key"])
	h.trip = true
	h.m.hold(null)
	h.m.carry_load("cart:" + load_)


func _leave_cart(h: FieldHand, load_: String, n: int = 0) -> void:
	h.m.carry_load("")
	h.trip = false
	var turn := TURNS.find(h.m.knight.facing)
	var k := _pile("cart", load_, n, h.m.knight.position + _ahead(h.m.knight.facing) * SHAFTS)
	piles[k]["turn"] = turn
	_show(k)


static func _ahead(facing: StringName) -> Vector2:
	var a := TURNS.find(facing) * PI / 4.0
	return Vector2(sin(a), cos(a) * 0.62)


## Stooks that are full (or the last ones) onto the cart, and to the barn.
func _haul(h: FieldHand) -> Array:
	var c := _cart()
	if c.is_empty() or not _free("cart"):
		return []
	var ready_ := piles.keys().filter(func(k: int) -> bool: return piles[k]["kind"] == "stook" and _free("load %d" % k))
	var falling := field.beds.any(func(b: Dictionary) -> bool: return field.is_open(b) and float(b["cut"]) < 0.995 and b["crop"] in TownField.GRAIN + ["flax"]) or piles.values().any(func(p: Dictionary) -> bool: return p["kind"] == "swath")
	var full := ready_.filter(func(k: int) -> bool: return int(piles[k]["n"]) >= STOOK)
	if ready_.is_empty() or falling and full.size() < 2:
		return []
	_claim("cart", h)
	h.m.job["label"] = "BRINGING THE SHEAVES IN"
	var first: Dictionary = piles[(full if falling else ready_)[0]]
	var mine: Array = (full if falling else ready_).filter(func(k: int) -> bool: return piles[k]["crop"] == first["crop"])
	mine.sort_custom(func(a: int, b: int) -> bool: return (piles[a]["at"] as Vector2).x < (piles[b]["at"] as Vector2).x)
	var on := {"n": 0, "crop": first["crop"]}
	var acts: Array = [["go", (c["p"]["at"] as Vector2) - _ahead(TURNS[int(c["p"].get("turn", 2))]) * SHAFTS, 6.0], ["face", TURNS[int(c["p"].get("turn", 2))]], ["call", _take_cart.bind(h, "")]]
	var room := CART_ROOM
	for k: int in mine:
		var many := int(piles[k]["n"])
		if many > room + 2:
			break
		room -= many
		_claim("load %d" % k, h)
		var at: Vector2 = piles[k]["at"]
		acts.append_array([["go", at + Vector2(-30, 8), 6.0], ["call", func() -> void: _leave_cart(h, "sheaves" if int(on["n"]) > 0 else "")], ["go", at + Vector2(-9, 3), 3.0], ["face", &"east"],
			["do", &"fork", many, &"hay_fork", func() -> void:
				on["n"] = int(on["n"]) + 1
				if piles.has(k):
					piles[k]["n"] = int(piles[k]["n"]) - 1
					if int(piles[k]["n"]) <= 0:
						_clear(k)
					else:
						_show(k)
				var cart := _cart()
				if not cart.is_empty() and int(on["n"]) > 1:
					cart["p"]["crop"] = "sheaves"
					_show(cart["key"])],
			["hold", &""], ["go", at + Vector2(-30, 8), 6.0], ["call", _take_cart.bind(h, "sheaves")]])
		if room <= 1:
			break
	acts.append_array([["call", func() -> void: _say(h, "load")], ["go", BARN + Vector2(-22, 0), 14.0], ["face", &"east"], ["call", func() -> void: _leave_cart(h, "sheaves")], ["go", BARN + Vector2(4, -4), 12.0], ["face", &"north"],
		["do", &"fork", 5, &"hay_fork"], ["call", func() -> void:
			if on["crop"] in TownField.GRAIN:
				barn[on["crop"]] = float(barn.get(on["crop"], 0.0)) + int(on["n"])
			else:
				bring(StringName(on["crop"]), int(on["n"]) * SHEAF, &"granary")
			var cart := _cart()
			if not cart.is_empty():
				cart["p"]["crop"] = ""
				_show(cart["key"])
			if not is_harvest():
				_say(h, "done")], ["hold", &""]])
	return acts


## One by one, cut from the vine and set in the cart, then wheeled to the granary or the market.
func _cut_pumpkins(h: FieldHand, bed: Dictionary, row: int) -> Array:
	var c := _cart()
	if c.is_empty() or not _free("cart"):
		return []
	_claim("cart", h)
	_claim("bed %d row %d" % [bed["nr"], row], h)
	h.m.job["label"] = "HARVESTING PUMPKINS"
	var g: Rect2 = bed["ground"]
	var stand := Vector2(g.position.x + g.size.x * 0.5, g.end.y - 5.0)
	var all := harvest_of(bed)
	var step := 27.0 / g.size.x
	var each := all / (bed["strips"] as Array).size() * step
	h.basket = {"crop": "pumpkin", "n": 0.0}
	var turn := TURNS[int(c["p"].get("turn", 2))]
	var acts: Array = [["go", (c["p"]["at"] as Vector2) - _ahead(turn) * SHAFTS, 6.0], ["face", turn], ["call", _take_cart.bind(h, "")], ["go", stand, 10.0], ["face", &"east"], ["call", func() -> void: _leave_cart(h, "")]]
	var at := float(bed["done"][row])
	var line := row
	for i in 6:
		if at >= 0.999:
			line -= 1
			if line < 0 or float(bed["done"][line]) > 0.5:
				break
			at = 0.0
			_claim("bed %d row %d" % [bed["nr"], line], h)
		var spot := Vector2(g.position.x + clampf(at + step * 0.5, 0.0, 0.96) * g.size.x, field.row_at(bed, line) + 2.0)
		at = minf(at + step, 1.0)
		var to := at
		var here := line
		acts.append_array([["go", spot + Vector2(-8, 1), 3.0], ["face", &"east"], ["do", &"pull", 2, &"sickle"], ["call", func() -> void:
			field.set_done(bed, here, to)
			_dirty = true
			h.basket["n"] = float(h.basket["n"]) + each], ["hold", &""], ["load", "pumpkin"], ["go", stand + Vector2(4, 9), 5.0], ["face", &"north_east"], ["do", &"set", 1, &"", func() -> void:
				h.m.carry_load("")
				var cart := _cart()
				if not cart.is_empty():
					cart["p"]["crop"] = "pumpkins"
					_show(cart["key"])]])
	var door := town().store_place(&"granary")
	var where := &"granary"
	var stalls := town().pieces_in(&"market", [&"market_stall"] as Array[StringName])
	if randi() % 2 == 0 and not stalls.is_empty():
		where = &"market"
		door = town().foot_of(stalls[0])
	if door == Vector2.INF:
		door = BARN
	return acts + [["go", stand, 6.0], ["call", _take_cart.bind(h, "pumpkins")], ["call", func() -> void:
		h.m.job["label"] = "WHEELING IT TO THE %s" % ("MARKET" if where == &"market" else "GRANARY")
		_say(h, "load")], ["go", door + Vector2(-20, 14), 26.0], ["call", func() -> void: _leave_cart(h, "pumpkins")], ["do", &"set", 3, &""], ["call", func() -> void:
			_hand_in(h, where)
			var cart := _cart()
			if not cart.is_empty():
				cart["p"]["crop"] = ""
				_show(cart["key"])], ["wait", 0.5], ["call", _take_cart.bind(h, "")], ["go", CART_HOME, 20.0], ["face", &"east"], ["call", func() -> void: _leave_cart(h, "")]]


# ---------------------------------------------------------------- the soil

## A bed where all is brought in: [bed, how far it is] (1 ploughing, 2 sowing, 3 harrowing).
func _next_soil(phase: int, big: bool) -> Dictionary:
	if field._season in [&"winter", &"long_dusk"]:
		return {}
	for bed in field.beds:
		if bed["crop"] in ["", "-"] or float(bed["cut"]) < 0.999 or (bed["plot"] in PLOUGHED) != big:
			continue
		if piles.values().any(func(p: Dictionary) -> bool: return p["kind"] in ["swath", "stook"] and (bed["ground"] as Rect2).has_point(p["at"])):
			continue
		var least := 9.0
		for d in bed["done"]:
			least = minf(least, d)
		if least < phase + 1.0 and least >= phase - 0.001:
			return bed
	return {}


## Where a row begins and ends inside the walls, as parts of the bed's width (its corners may be cut off).
func span(bed: Dictionary, row: int) -> Vector2:
	var all: Dictionary = bed.get_or_add("spans", {})
	if not all.has(row):
		var g: Rect2 = bed["ground"]
		var y := int(floorf((field.row_at(bed, row) - 6.0) / 16.0))
		var lo := 1.0
		var hi := 0.0
		for t: Vector2i in bed["tiles"]:
			if t.y == y:
				lo = minf(lo, (t.x * 16.0 - g.position.x) / g.size.x)
				hi = maxf(hi, (t.x * 16.0 + 16.0 - g.position.x) / g.size.x)
		all[row] = Vector2(clampf(lo, 0.0, 0.9), clampf(hi, 0.1, 1.0))
	return all[row]


## The first pass that isn't finished in this phase, or -1.
func _open_pass(bed: Dictionary, phase: int) -> int:
	for nth in ceili((bed["strips"] as Array).size() / 2.0):
		var r := rows_of(bed, nth)[0]
		if float(bed["done"][r]) < phase + 0.999 and _free("bed %d row %d" % [bed["nr"], r]):
			return nth
	return -1


## Behind the ox: the plough first, and when it is sown the harrow.
func _team(h: FieldHand) -> Array:
	if not _free("ox"):
		return []
	var gear := "plough"
	var bed := _next_soil(1, true)
	if bed.is_empty():
		gear = "harrow"
		bed = _next_soil(3, true)
	if bed.is_empty():
		return []
	_claim("ox", h)
	h.m.job["label"] = "PLOUGHING" if gear == "plough" else "HARROWING"
	var phase := 1 if gear == "plough" else 3
	var g: Rect2 = bed["ground"]
	var nth := _open_pass(bed, phase)
	if nth < 0:
		return []
	var acts: Array = [["go", _behind_ox(26.0), 12.0], ["call", func() -> void:
		ox["gear"] = gear
		ox["do"] = "stand"
		_ox_way = PackedVector2Array()
		_say(h, "plough")]]
	var y := _pass_y(bed, nth)
	var ends := pass_span(bed, nth)
	var start := Vector2(g.position.x + ends.x * g.size.x + 34.0 if nth % 2 == 0 else g.end.x - ends.x * g.size.x - 34.0, y)
	acts.append(["call", func() -> void: _ox_way = town().grid.way(ox["at"], start, 20.0)])
	acts.append(["run", _drive_there.bind(h, start)])
	while nth >= 0 and nth < ceili((bed["strips"] as Array).size() / 2.0):
		for r in rows_of(bed, nth):
			_claim("bed %d row %d" % [bed["nr"], r], h)
		acts.append(["run", _furrow.bind(h, bed, nth, phase)])
		nth += 1
	acts.append(["call", func() -> void:
		ox["gear"] = ""
		_dirty = true])
	return acts


## Where a pass begins and ends between the walls, as parts of the bed's width counted the way it runs.
func pass_span(bed: Dictionary, nth: int) -> Vector2:
	var lo := 0.0
	var hi := 1.0
	for row in rows_of(bed, nth):
		var ends := span(bed, row)
		lo = maxf(lo, ends.x)
		hi = minf(hi, ends.y)
	return Vector2(lo, hi) if nth % 2 == 0 else Vector2(1.0 - hi, 1.0 - lo)


func _pass_y(bed: Dictionary, nth: int) -> float:
	var sum := 0.0
	var r := rows_of(bed, nth)
	for i in r:
		sum += field.row_at(bed, i)
	return sum / r.size() + 1.0


func _behind_ox(far: float) -> Vector2:
	return (ox["at"] as Vector2) + Vector2(far if ox["west"] else -far, 2.0)


## Along the lane to the field: the ox before, he beside its tail.
func _drive_there(delta: float, h: FieldHand, start: Vector2) -> bool:
	var there := _ox_steps(delta, 24.0, start)
	var to := _behind_ox(30.0 if ox["gear"] == "" else 48.0) + Vector2(0, 1)
	if not work_ground(to):
		to = ox["at"] + Vector2(0, 9)
	h.creep(to, delta, 40.0)
	return there


func work_ground(at: Vector2) -> bool:
	return town().grid.has_ground(at)


## The ox walks its way. True when it is there.
func _ox_steps(delta: float, speed: float, last: Vector2) -> bool:
	var at: Vector2 = ox["at"]
	var next: Vector2 = _ox_way[0] if not _ox_way.is_empty() else last
	var step := next - at
	if absf(step.x) > 1.0:
		ox["west"] = step.x < 0.0
	ox["at"] = at + step.limit_length(speed * delta)
	ox["do"] = "walk"
	ox["gear_at"] = Vector2(-15.0 if not ox["west"] else 15.0, 0)
	if step.length() <= speed * delta + 0.5:
		if _ox_way.is_empty():
			return true
		_ox_way.remove_at(0)
	return false


## One pass with plough or harrow, and the turn at its end. `done` goes with the share.
func _furrow(delta: float, h: FieldHand, bed: Dictionary, nth: int, phase: int) -> bool:
	var g: Rect2 = bed["ground"]
	var east := nth % 2 == 0
	var way := 1.0 if east else -1.0
	var y := _pass_y(bed, nth)
	var from := g.position.x if east else g.end.x
	var rows := rows_of(bed, nth)
	var f := float(bed["done"][rows[0]]) - phase
	if f < 0.0: # (not that far yet: the harrow waits for the sower)
		return true
	var ends := pass_span(bed, nth)
	f = maxf(f, ends.x)
	var speed := 17.0 if phase == 1 else 23.0
	var turning := (ends.y - f) * g.size.x < 46.0
	f = f + (speed if not turning else speed * 1.5) * delta / g.size.x
	var over := f >= ends.y
	for r in rows:
		field.set_done(bed, r, phase + (f if not over else 1.0))
	f = minf(f, ends.y)
	_dirty = true
	var share := from + way * f * g.size.x
	var nose := minf(f * g.size.x + 32.0, ends.y * g.size.x - 14.0)
	var at: Vector2 = ox["at"]
	var want := Vector2(from + way * nose, y + 2.0)
	ox["west"] = not east if (ends.y - f) * g.size.x > 14.0 else east
	ox["at"] = at.move_toward(want, speed * 2.2 * delta)
	ox["do"] = "walk"
	ox["gear_at"] = Vector2(share - (ox["at"] as Vector2).x, 0.0)
	var man := h.m.knight
	var stand := Vector2(clampf(share - way * 21.0, g.position.x + ends_px(ends, east, g).x + 3.0, g.position.x + ends_px(ends, east, g).y - 3.0), y + 3.0)
	man.position = man.position.move_toward(stand, 38.0 * delta)
	man.facing = &"east" if east else &"west"
	h.m.play("walk")
	if CharacterRig.of(man): # both hands on the plough
		CharacterRig.of(man).grip = &"push" if not over else &""
	if randf() < delta * 5.0 and man.visible:
		_chips(Vector2(share, y), Color("4a3324"))
	return over


static func ends_px(ends: Vector2, east: bool, g: Rect2) -> Vector2:
	return (ends if east else Vector2(1.0 - ends.y, 1.0 - ends.x)) * g.size.x


## Someone walks at the ox's head while another holds the plough.
func _lead(h: FieldHand) -> Array:
	if _free("ox") or not _free("lead") or ox["gear"] == "":
		return []
	_claim("lead", h)
	h.m.job["label"] = "LEADING THE OX"
	return [["go", (ox["at"] as Vector2) + Vector2(-26.0 if ox["west"] else 26.0, 3), 14.0], ["run", func(delta: float) -> bool:
		if _free("ox"):
			return true
		var to := (ox["at"] as Vector2) + Vector2(-5.0 if ox["west"] else 5.0, 8.0)
		if h.m.knight.position.distance_to(to) > 1.5:
			h.creep(to, delta, 34.0)
			h.m.knight.facing = &"west" if ox["west"] else &"east"
		else:
			h.m.stand()
		return false]]


func _ox_goes_home() -> void:
	ox["gear"] = ""
	_ox_way = town().grid.way(ox["at"], OX_HOME, 24.0) if town() else PackedVector2Array()
	ox["home"] = true


## The small beds are dug with the spade.
func _dig(h: FieldHand) -> Array:
	var bed := _next_soil(1, false)
	if bed.is_empty():
		return []
	var nth := _open_pass(bed, 1)
	if nth < 0:
		return []
	h.m.job["label"] = "DIGGING"
	var rows := rows_of(bed, nth)
	for r in rows:
		_claim("bed %d row %d" % [bed["nr"], r], h)
	var g: Rect2 = bed["ground"]
	var east := nth % 2 == 0
	var y := _pass_y(bed, nth) + 2.0
	var step := 8.0 / g.size.x
	var ends := pass_span(bed, nth)
	var f := func() -> float: return clampf(float(bed["done"][rows[0]]) - 1.0, ends.x, ends.y)
	var at := func() -> Vector2: return Vector2(clampf((g.position.x + f.call() * g.size.x - 6.0) if east else (g.end.x - f.call() * g.size.x + 6.0), g.position.x + 3.0, g.end.x - 3.0), y)
	var acts: Array = [["go", at.call(), 2.0]]
	for i in ceili((ends.y - f.call()) / step):
		acts.append_array([["face", &"east" if east else &"west"], ["do", &"spade", 1, &"shovel", func() -> void:
			var to: float = f.call() + step
			for r in rows:
				field.set_done(bed, r, 1.0 + to if to < ends.y - 0.001 else 2.0)
			_dirty = true
			_chips(h.m.knight.position + Vector2(9 if east else -9, -2), Color("4a3324"))], ["run", _shuffle.bind(h, at)]])
	return acts


## Seed from the basket at his hip, a handful with every other step, up and down.
func _sow(h: FieldHand) -> Array:
	for big: bool in [true, false]:
		var bed := _next_soil(2, big)
		if bed.is_empty():
			for b in field.beds: # (the ox still ploughs further on: he follows it)
				if big and b["plot"] in PLOUGHED and not b["crop"] in ["", "-"] and float(b["cut"]) >= 0.999 and field._season not in [&"winter", &"long_dusk"]:
					bed = b
					break
		if bed.is_empty():
			continue
		var nth := _open_pass(bed, 2)
		if nth < 0 or float(bed["done"][rows_of(bed, nth)[0]]) < 2.0:
			continue
		h.m.job["label"] = "SOWING"
		var rows := rows_of(bed, nth)
		for r in rows:
			_claim("bed %d row %d" % [bed["nr"], r], h)
		var g: Rect2 = bed["ground"]
		var east := nth % 2 == 0
		var way := 1.0 if east else -1.0
		var from := g.position.x if east else g.end.x
		var y := _pass_y(bed, nth) + 1.0
		var ends := pass_span(bed, nth)
		var f0 := clampf(float(bed["done"][rows[0]]) - 2.0, ends.x, ends.y)
		var acts: Array = [["load", "seed_basket"], ["go", Vector2(from + way * (4.0 + f0 * g.size.x), y), 2.0]]
		var throws := maxi(ceili((ends.y - f0) * g.size.x / 18.0), 1)
		for i in throws:
			var to := minf(f0 + (i + 1.0) * 18.0 / g.size.x, ends.y)
			acts.append(["run", func(delta: float) -> bool:
				var x := Vector2(clampf(from + way * to * g.size.x, g.position.x + 4.0, g.end.x - 4.0), y)
				h.creep(x, delta, 26.0)
				h.m.knight.facing = &"east" if east else &"west"
				return h.m.knight.position.distance_to(x) < 1.0])
			acts.append(["do", &"cast", 1, &"", func() -> void:
				for r in rows:
					field.set_done(bed, r, 2.0 + to if to < ends.y - 0.001 else (3.0 if bed["plot"] in PLOUGHED else 4.0))
				_dirty = true
				_seeds(h.m.knight.position + Vector2(7.0 * way, -9), way)])
		acts.append(["load", ""])
		return acts
	return []


# ---------------------------------------------------------------- flail, hoe and bucket

## Two sheaves on the ground before the barn (under the granary's roof when it rains), beaten till the grain is out; then the sack to the granary.
func _thresh(h: FieldHand) -> Array:
	if barn.is_empty() or not _free("barn"):
		return []
	if not raining() and field._season in [&"spring", &"summer", &"autumn"] and _sheaves() < 12.0: # (kept for wet days and the winter)
		return []
	var floor_ := Vector2(123.4, 145.2) * 16.0
	var t := town()
	if raining():
		floor_ = t.store_place(&"granary")
		if floor_ == Vector2.INF:
			return []
	_claim("barn", h)
	h.m.job["label"] = "THRESHING"
	var heap := [-1]
	var crop: String = barn.keys()[0]
	return [["go", BARN, 14.0], ["face", &"north"], ["do", &"set", 1, &""], ["load", "sheaf"], ["go", floor_, 14.0], ["face", &"east"], ["do", &"set", 1, &"", func() -> void:
		h.m.carry_load("")
		heap[0] = _pile("swath", crop, 0, h.m.knight.position + Vector2(17, 2))],
		["do", &"thresh", 9, &"flail", func() -> void: _chips(h.m.knight.position + Vector2(17, -2), Color("dcc27a"))], ["hold", &""], ["do", &"tie", 3, &""], ["call", func() -> void:
			_clear(heap[0])
			_threshed = true
			var got := thresh(2)
			if not got.is_empty():
				h.basket = {"crop": got[0], "n": got[1]}], ["load", "sack"], ["call", func() -> void: h.m.job["label"] = "CARRYING GRAIN TO THE GRANARY"],
		["go", t.store_place(&"granary"), 22.0], ["do", &"set", 2, &""], ["load", ""], ["call", func() -> void: _hand_in(h, &"granary")]]


## Nothing presses: weeds, and water for the garden in dry summers.
func _tend(h: FieldHand) -> Array:
	if weeded >= 9 or field._season in [&"winter", &"long_dusk"]:
		return []
	weeded += 1
	var green := field.beds.filter(func(b: Dictionary) -> bool: return not b["crop"] in ["", "-"] and not (b["crop"] in field._data["tall"] and float(b["stage"]) > 1.2) and float(b["stage"]) < 4.4 and float(b["cut"]) < 0.5)
	if green.is_empty():
		return []
	var garden := green.filter(func(b: Dictionary) -> bool: return b["plot"] == &"garden")
	var dry: bool = field._puddles == null or float(field._puddles.get(&"dampness")) < 0.3
	if field._season == &"summer" and dry and not garden.is_empty() and randf() < 0.5:
		return _water(h, garden[randi() % garden.size()])
	var bed: Dictionary = green[randi() % green.size()]
	h.m.job["label"] = "WEEDING"
	var g: Rect2 = bed["ground"]
	var y := field.row_at(bed, randi() % (bed["strips"] as Array).size()) + 4.0
	var east := randf() < 0.5
	var way := 1.0 if east else -1.0
	var x := randf_range(g.position.x + 10.0, g.end.x - 10.0)
	var acts: Array = []
	for i in 4:
		var at := Vector2(clampf(x + way * i * 15.0, g.position.x + 4.0, g.end.x - 4.0), y)
		acts.append_array([["go", at, 2.0], ["face", &"east" if east else &"west"], ["do", &"hoe", 3, &"hoe", func() -> void: _chips(h.m.knight.position + Vector2(13.0 * way, 0), Color("4a3324"))]])
	return acts


func _water(h: FieldHand, bed: Dictionary) -> Array:
	h.m.job["label"] = "WATERING THE GARDEN"
	var g: Rect2 = bed["ground"]
	var y := field.row_at(bed, 0) + 5.0
	var acts: Array = [["hold", &"wooden_bucket"], ["go", WATER, 18.0], ["do", &"set", 1, &"wooden_bucket", func() -> void: h.m.knight.play_sound(&"water_plop")]]
	for i in 5:
		acts.append_array([["go", Vector2(g.position.x + (0.12 + 0.18 * i) * g.size.x, y), 3.0], ["hold", &"wooden_bucket"], ["face", &"east"], ["call", func() -> void:
			h.m.knight.rig.pour_once()
			_chips(h.m.knight.position + Vector2(9, -5), Color("7fa3b4"))], ["wait", 0.9]])
	return acts


# ---------------------------------------------------------------- what lies about

func _pile(kind: String, crop: String, n: int, at: Vector2) -> int:
	var key := _next
	_next += 1
	piles[key] = {"kind": kind, "crop": crop, "n": n, "at": at.round()}
	_show(key)
	return key


func _clear(key: int) -> void:
	piles.erase(key)
	_dirty = true
	if _shown.has(key):
		(_shown[key] as Node).queue_free()
		_shown.erase(key)


func _show(key: int) -> void:
	_dirty = true
	var p: Dictionary = piles[key]
	var s: Sprite2D = _shown.get(key)
	if s == null:
		s = Sprite2D.new()
		s.centered = false
		s.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		s.name = "Field%s%d" % [String(p["kind"]).capitalize(), key]
		if is_node_ready():
			field._entities.add_child(s)
		else: # (the world is still being put together)
			field._entities.add_child.call_deferred(s)
		_shown[key] = s
	s.texture = _picture(p)
	s.position = p["at"]
	var size := s.texture.get_size()
	s.offset = Vector2(-roundf(size.x / 2.0), 2.0 - size.y) if p["kind"] != "cart" else Vector2(-CART / 2.0, -31.0)


func open_between(a: Vector2, b: Vector2) -> bool:
	return field.beds.any(func(bed: Dictionary) -> bool: return (bed["ground"] as Rect2).grow(6.0).has_point(a) and (bed["ground"] as Rect2).grow(6.0).has_point(b))


func _open_ground(at: Vector2) -> Vector2:
	return at


func load_picture(what: String) -> Texture2D:
	if not _pictures.has(what):
		var t := AtlasTexture.new()
		t.atlas = LOADS
		var r: Array = _map[what]
		t.region = Rect2(r[0], r[1], r[2], r[3])
		_pictures[what] = t
	return _pictures[what]


## `rolled`: how far it has gone in px (its wheels turn with it); under 0: nobody holds it, it stands with its shafts on the ground.
static func cart_picture(load_: String, turn: int, rolled: float = -1.0) -> Texture2D:
	var frame := posmod(floori(rolled / WHEEL_STEP), 4) if rolled >= 0.0 else 4
	var region := Rect2(posmod(turn, 8) * CART, (int(CART_LOADS.get(load_, 0)) * 5 + frame) * CART, CART, CART)
	if not _carts.has(region):
		var t := AtlasTexture.new()
		t.atlas = CARTS
		t.region = region
		_carts[region] = t
	return _carts[region]


func _picture(p: Dictionary) -> Texture2D:
	match p["kind"]:
		"cart":
			return cart_picture(p["crop"], int(p.get("turn", 2)))
		"basket":
			return load_picture("basket" if int(p["n"]) <= 1 else _basket_of(p["crop"]))
	var flax: bool = p["crop"] == "flax"
	var name_ := "%s %s %d" % [p["kind"], flax, mini(int(p["n"]), 3) if p["kind"] == "stook" else 1]
	if not _pictures.has(name_):
		_pictures[name_] = ImageTexture.create_from_image(_swath(flax) if p["kind"] == "swath" else _stook(mini(int(p["n"]), 3), flax))
	return _pictures[name_]


## Cut stalks as they fell, ears to one side.
func _swath(flax: bool) -> Image:
	var im := Image.create(20, 8, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 26:
		var y := 7 - rng.randi_range(0, 5)
		var x := rng.randi_range(0, 7)
		var tone := [Color("6d4d22"), Color("a27a38"), Color("c79c4e"), Color("e0bf78")] if not flax else [Color("3c4424"), Color("5f6a36"), Color("828a4e"), Color("a5a66c")]
		var c: Color = tone[clampi(1 + rng.randi_range(-1, 1) + (1 if y < 4 else 0), 0, 3)]
		for k in rng.randi_range(8, 12):
			im.set_pixel(mini(x + k, 19), clampi(y - (1 if k > 7 and rng.randf() < 0.3 else 0), 0, 7), c)
	return im


func _stook(n: int, flax: bool) -> Image:
	var all := Lamp.ART.get_image() if n >= 3 else LOADS.get_image()
	if all.is_compressed():
		all.decompress()
	all.convert(Image.FORMAT_RGBA8)
	var im: Image
	if n >= 3:
		im = all.get_region(Rect2i(field._home.pic_rect(field._home.kind(&"stook"), 0)))
	else:
		var r: Array = _map["sheaf_up"]
		var one := all.get_region(Rect2i(r[0], r[1], r[2], r[3]))
		im = Image.create(int(r[2]) + (6 if n == 2 else 0), int(r[3]), false, Image.FORMAT_RGBA8)
		im.blend_rect(one, Rect2i(Vector2i.ZERO, one.get_size()), Vector2i.ZERO)
		if n == 2:
			one.flip_x()
			im.blend_rect(one, Rect2i(Vector2i.ZERO, one.get_size()), Vector2i(6, 0))
	if flax:
		for y in im.get_height():
			for x in im.get_width():
				var c := im.get_pixel(x, y)
				if c.a > 0.0:
					im.set_pixel(x, y, Color(c.get_luminance() * 0.92, c.get_luminance() * 0.95, c.get_luminance() * 0.55, c.a))
	return im


func _chips(at: Vector2, color: Color) -> void:
	_burst(at, color, 6, 26.0, 60.0, Vector2.UP, 0.5)


func _seeds(at: Vector2, way: float) -> void:
	_burst(at, Color("e3cb92"), 12, 46.0, 24.0, Vector2(way, -0.35), 0.55)


func _burst(at: Vector2, color: Color, many: int, speed: float, spread: float, way: Vector2, life: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null or player.global_position.distance_to(at) > 420.0:
		return
	var p := CPUParticles2D.new()
	p.position = at
	p.one_shot = true
	p.amount = many
	p.lifetime = life
	p.explosiveness = 0.95
	p.direction = way
	p.spread = spread
	p.gravity = Vector2(0, 130)
	p.initial_velocity_min = speed * 0.5
	p.initial_velocity_max = speed
	p.color = color
	p.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	field._entities.add_child(p)
	p.finished.connect(p.queue_free)


func _say(h: FieldHand, kind: String) -> void:
	if _spoke > 0.0 or randf() > 0.35 or not h.m.knight.visible:
		return
	_spoke = 24.0
	var lines: Array = field._data["words"][kind]
	town().talk.say(h.m, lines[randi() % lines.size()])


## He comes to help: a word, and the farmer's thanks.
func joins(m: Townsman) -> void:
	var osric := town().man(&"osric")
	var words: Dictionary = field._data["words"]
	town().talk.say(m, words["help"][randi() % (words["help"] as Array).size()])
	if osric and osric.hand and osric.knight.position.distance_to(m.knight.position) < 200.0:
		town().talk.later(2.6, osric, words["thanks"][randi() % (words["thanks"] as Array).size()])
	if osric:
		town().minds.grow(osric.person, m.person, 2.0)


# ---------------------------------------------------------------- the ox, and what is told

func _process(delta: float) -> void:
	_spoke -= delta
	if Coop.guest():
		ox["at"] = (ox["at"] as Vector2).lerp(_ox_want, 1.0 - exp(-9.0 * delta))
	elif ox.get("home", false) and _free("ox"):
		if _ox_steps(delta, 22.0, OX_HOME):
			ox["do"] = "stand"
			ox.erase("home")
			ox["west"] = true
	elif _free("ox"):
		_ox_idle_left -= delta
		if _ox_idle_left <= 0.0:
			_ox_idle_left = randf_range(4.0, 14.0)
			ox["do"] = ["stand", "graze", "graze", "chew", "tail", "low", "lie", "lie"][randi() % 8]
	_ox_t += delta
	_ox_node.position = (ox["at"] as Vector2).round()
	_ox_node.visible = field._distance(ox["at"]) < 900.0
	_ox_node.queue_redraw()
	_news -= delta
	if Coop.hosting() and _news <= 0.0:
		_news = 0.15 if not _free("ox") or ox.get("home", false) else 0.6
		Coop.tell(&"ox", [ox.duplicate()])
		if _dirty:
			_dirty = false
			Coop.tell(&"field", [save_state()])


func _draw_ox() -> void:
	var frames := {"stand": 6, "low": 7, "graze": 8, "chew": 9, "tail": 10, "lie": 11}
	var i: int = int(_ox_t * 5.0) % 6 if ox["do"] == "walk" else int(frames.get(ox["do"], 6))
	var way := -1.0 if ox["west"] else 1.0
	_ox_node.draw_set_transform(Vector2.ZERO)
	_ox_node.draw_rect(Rect2(-15, -1, 30, 2), Color(0, 0, 0, 0.22))
	_ox_node.draw_rect(Rect2(-12, 1, 24, 1), Color(0, 0, 0, 0.14))
	if ox["gear"] != "":
		var home := field._home
		var r := home.pic_rect(home.kind(StringName(ox["gear"])), 0)
		var gx := roundf((ox["gear_at"] as Vector2).x)
		var share := 12.0 if ox["gear"] == "plough" else 13.0
		_ox_node.draw_line(Vector2(gx + way * (r.size.x - share - 1.0), -7), Vector2(way * 12.0, -11), Color("8a744c"), 1.0)
		_ox_node.draw_set_transform(Vector2(gx, 2), 0.0, Vector2(way, 1))
		_ox_node.draw_texture_rect_region(Lamp.ART, Rect2(-share, -r.size.y, r.size.x, r.size.y), r, Color(1.55, 1.5, 1.45)) # (dark wood on dark earth)
	_ox_node.draw_set_transform(Vector2.ZERO, 0.0, Vector2(way, 1))
	_ox_node.draw_texture_rect_region(OX, Rect2(-24, -31, 48, 32), Rect2(i * 48, 0, 48, 32))


func take_ox(state: Dictionary) -> void:
	_ox_want = state["at"]
	var at: Vector2 = ox["at"]
	ox = state.duplicate()
	if at.distance_to(_ox_want) < 120.0:
		ox["at"] = at


func save_state() -> Dictionary:
	var rows := {}
	for bed in field.beds:
		rows[bed["nr"]] = {"stamp": bed.get("stamp", ""), "done": (bed["done"] as PackedFloat32Array).duplicate(), "holes": (bed["holes"] as Dictionary).duplicate()}
	return {"rows": rows, "piles": piles.duplicate(true), "barn": barn.duplicate(), "day": [day_of, picks, apples, weeded], "next": _next, "alarm": [field.theft.alarm, field.theft.unseen]}


## From a save or from the host.
func load_state(state: Dictionary) -> void:
	if state.is_empty():
		return
	for key: int in _shown.keys():
		if not (state["piles"] as Dictionary).has(key):
			_clear(key)
	piles = (state["piles"] as Dictionary).duplicate(true)
	_next = int(state["next"])
	barn = (state["barn"] as Dictionary).duplicate()
	field.theft.alarm = int((state.get("alarm", [-1, 0]) as Array)[0])
	field.theft.unseen = int((state.get("alarm", [-1, 0]) as Array)[1])
	day_of = int(state["day"][0])
	picks = int(state["day"][1])
	apples = int(state["day"][2])
	weeded = int(state["day"][3])
	for bed in field.beds:
		var kept: Dictionary = (state["rows"] as Dictionary).get(bed["nr"], {})
		if kept.is_empty():
			continue
		if kept["stamp"] == bed.get("stamp", "") and (kept["done"] as PackedFloat32Array).size() == (bed["done"] as PackedFloat32Array).size():
			bed["done"] = (kept["done"] as PackedFloat32Array).duplicate()
			bed["holes"] = (kept.get("holes", {}) as Dictionary).duplicate()
		else:
			_loaded[bed["nr"]] = kept
	field._look = 0.0
	for key: int in piles:
		_show(key)
	if not Coop.guest() and _cart().is_empty():
		piles[_pile("cart", "", 0, CART_HOME)]["turn"] = 2
	_dirty = false
