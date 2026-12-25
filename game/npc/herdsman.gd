class_name Herdsman
extends Townsman
## Hodge, the herdsman (docs/animals.md, group herdsman): his work is real. He goes from pen to pen of the town's animals
## (Livestock), fills racks and troughs, fetches eggs and milk, shears the sheep, and slaughters one when a house is full. What
## he fetches is his trade: part goes to the stores, the rest he sells, and young animals too. Between, he makes hay, butter
## and cheese (TownsmanData.makes).

enum Job { NONE, FETCH, TEND }

var tended: int = 0
var _job: int = Job.NONE
var _herd: Livestock.Herd
var _hay: bool = false ## an armful of it on his back
var _left_alone: Dictionary = {}


func _ready() -> void:
	super()
	add_to_group(&"herdsman")


func farm() -> Livestock:
	return get_tree().get_first_node_in_group(&"livestock") as Livestock


func _to_work() -> void:
	_job = Job.NONE
	var herds := farm()
	var h := herds.neediest(0.3) if herds else null
	if h == null or float(_left_alone.get(h.key, 0.0)) > Time.get_ticks_msec() / 1000.0:
		super()
		return
	_herd = h
	if not _hay and not herds.grazing(h) and h.feed < h.feed_max() * 0.6 and person.has(h.data.eats.keys()[0]) == 0:
		var at := town.store_place(Settlement.store_for(h.data.eats.keys()[0]))
		if at != Vector2.INF:
			carry(null)
			if go(at, 30.0, Do.WORK):
				_job = Job.FETCH
				return
	carry(Settlement.item(h.data.eats.keys()[0] if not herds.grazing(h) else (&"wooden_bucket")))
	if go(Vector2(h.door * 16) + Vector2(8, 12), 40.0, Do.WORK):
		_job = Job.TEND
	else:
		_left_alone[h.key] = Time.get_ticks_msec() / 1000.0 + 60.0


func _work() -> void:
	if role == &"together":
		super()
		return
	match _job:
		Job.FETCH:
			_hay = true
			_wait = 1.2
			doing = Do.THINK
		Job.TEND:
			var herds := farm()
			_hay = false
			var got: Array = _herd.ready.keys()
			if herds and herds.herds.has(_herd.key):
				if herds.wool_waits(_herd):
					got = [&"wool"]
				herds.tend(_herd, person, town)
				tended += 1
			stand()
			carry(Settlement.item(got[0]) if not got.is_empty() else null)
			if knight.visible:
				knight.play_sound(&"grass_rustle")
			_wait = randf_range(4.0, 7.0)
			doing = Do.THINK
		_:
			super()


## An hour of the town's economy, whether or not anybody sees him at it (Settlement.work).
func hour() -> void:
	var herds := farm()
	var h := herds.neediest(0.2) if herds else null
	if h and herds.tend(h, person, town):
		tended += 1


## At dawn: young ones to sell, as many as the herds can spare.
func dawn() -> void:
	var herds := farm()
	if herds == null:
		return
	for h: Livestock.Herd in herds.herds.values():
		var live := h.data.live.id
		if h.town and h.beasts.size() > 3 and h.grown() > 2 and int(person.wares.get(live, 0)) < 2:
			for i in range(h.beasts.size() - 1, -1, -1):
				if not h.is_grown(h.beasts[i]) or h.data.id == &"chicken":
					h.beasts.remove_at(i)
					person.wares[live] = int(person.wares.get(live, 0)) + 1
					herds.touched(h)
					break


func words() -> String:
	var herds := farm()
	if herds:
		for h: Livestock.Herd in herds.herds.values():
			if h.town and h.feed < 0.05 and not herds.grazing(h):
				return "NO %s LEFT FOR THE BEASTS!" % Settlement.item(h.data.eats.keys()[0]).display_name.to_upper()
	return super()


func save_state() -> Dictionary:
	var s := super()
	s["tended"] = tended
	return s


func load_state(state: Dictionary) -> void:
	super(state)
	tended = int(state.get("tended", 0))
