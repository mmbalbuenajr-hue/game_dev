class_name Deeds
extends RefCounted
## What F does at a piece that is neither a seat, a bed, a fire nor a chest (Furnishing.use; docs/home.md "Things to do"):
## a grindstone puts an edge on his blades, a bell is rung, a board tells the news, herbs and eggs are picked once a day ...

const USES: Array[StringName] = [&"whet", &"news", &"ring", &"drink", &"wash", &"pick", &"read", &"strum", &"hit"]
const WHET := 600.0 ## s an edge lasts
const DRINK := 15.0 ## stamina in a drink of water
const LUTE: Array[float] = [1.0, 1.125, 1.25, 1.5, 1.667, 1.5, 1.25, 1.125]


## Does it. `p`: the piece (Home.pieces).
static func at(home: Home, key: Vector3i, p: Dictionary) -> bool:
	var data: Furnishing = p["data"]
	var who := home._player()
	var middle := Home._rect_of(data, Vector2i(key.x, key.y)).get_center()
	match data.use:
		&"whet":
			who.whet(WHET)
			home._sound(&"shield_ready", middle)
			_sparks(home, p, middle)
			_say(who, "Sharp again.")
		&"news":
			home._sound(&"pluck", middle)
			_say(who, _news(home), 6.0)
		&"ring":
			Coop.tell(&"home_deed", [key])
			ring(home, key, middle)
		&"drink":
			who.stamina = minf(who.stamina + DRINK, who.max_stamina)
			who.vitals_changed.emit()
			home._sound(&"potion_drink", middle)
		&"wash":
			home._sound(&"puddle_step", middle)
			_say(who, ["Cold!", "Better.", "That was needed."].pick_random())
		&"read":
			home._sound(&"pluck", middle)
			_say(who, data.words[randi() % data.words.size()] if not data.words.is_empty() else "I can't make out the words.", 5.0)
		&"strum":
			strum(home, middle)
		&"hit":
			home._sound(&"trunk_knock", middle)
			var node := p["node"] as Node2D
			var t := node.create_tween()
			for lean: float in [0.09, -0.07, 0.04, 0.0]:
				t.tween_property(node, ^"rotation", lean, 0.07)
		&"pick":
			return _pick(home, key, p, who, middle)
		_:
			return false
	return true


## What a piece gives, once a day, into his bag. In somebody's yard it is theirs (Relations).
static func _pick(home: Home, key: Vector3i, p: Dictionary, who: Player, middle: Vector2) -> bool:
	var data: Furnishing = p["data"]
	if not is_ripe(home, p):
		_say(who, "Nothing left today.")
		return true
	p["picked"] = _today(home)
	Coop.tell(&"home_picked", [key, p["picked"]])
	home._sound(&"pluck", middle)
	var town := home.get_tree().get_first_node_in_group(&"settlement") as Settlement
	for id: Variant in data.gives:
		var item := load("res://data/items/%s.tres" % id) as ItemData
		var n := int(data.gives[id])
		var left := who.inventory.add(item, n)
		if left > 0:
			home._drop(item, left, middle)
		who.item_picked_up.emit(item)
		if town:
			town.relations.moved(key, item, -n)
	return true


static func is_ripe(home: Home, p: Dictionary) -> bool:
	return int(p.get("picked", -1)) != _today(home)


static func _today(home: Home) -> int:
	return int(home.get_node(^"/root/GameClock").get(&"day"))


## The bell: whoever hears it looks up, and the birds go.
static func ring(home: Home, key: Vector3i, middle: Vector2) -> void:
	home._sound(&"town_bell", middle)
	if home.pieces.has(key):
		var node := home.pieces[key]["node"] as Node2D
		var t := node.create_tween()
		for lean: float in [0.035, -0.03, 0.02, -0.01, 0.0]:
			t.tween_property(node, ^"rotation", lean, 0.16)
	for c in home.get_tree().get_nodes_in_group(&"critter"):
		if c is Critter and (c as Critter).global_position.distance_to(middle) < 220.0:
			(c as Critter).startle_away(middle)


static func strum(home: Home, middle: Vector2) -> void:
	var from := randi() % 3
	for i in 5:
		home.get_tree().create_timer(i * 0.17, false).timeout.connect(func() -> void:
			if is_instance_valid(home):
				home._sound(&"lute_string", middle, LUTE[(from + i * (1 + from)) % LUTE.size()]))


static func _say(who: Player, words: String, seconds: float = 1.8) -> void:
	SpeechBubble.say(who, words, 38.0, seconds)


## What is pinned to the notice board: the weather to come, or something true out of the tavern.
static func _news(home: Home) -> String:
	var tree := home.get_tree()
	var town := tree.get_first_node_in_group(&"settlement") as Settlement
	var sky := tree.get_first_node_in_group(&"weather") as Weather
	var pins := PackedStringArray()
	if sky and sky.upcoming:
		pins.append("\"%s soon,\" somebody wrote. \"Look to your roofs.\"" % sky.upcoming.display_name.capitalize())
	if town:
		var folk: Array = town.folk.values()
		var p: Settlement.Person = folk.pick_random()
		for item: StringName in p.data.likes:
			var thing := Settlement.item(item)
			if thing:
				pins.append("\"%s the %s pays well for %s.\"" % [p.data.display_name, p.data.trade.to_lower(), thing.display_name.to_lower()])
				break
	pins.append("\"The gates close at dark. By order of Garrick.\"")
	return pins[randi() % pins.size()]


static func _sparks(home: Home, p: Dictionary, middle: Vector2) -> void:
	var s := CPUParticles2D.new()
	s.one_shot = true
	s.explosiveness = 0.2
	s.amount = 22
	s.lifetime = 0.45
	s.position = middle + Vector2(2, -14)
	s.direction = Vector2(1, -0.5)
	s.spread = 26.0
	s.initial_velocity_min = 40.0
	s.initial_velocity_max = 90.0
	s.gravity = Vector2(0, 160)
	s.color = Color("ffc861")
	s.finished.connect(s.queue_free)
	(p["node"] as Node2D).get_parent().add_child(s)
	s.emitting = true
