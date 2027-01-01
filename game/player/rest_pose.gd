class_name RestPose
extends Node
## Sitting on a chair, a bench or a stool, and lying in a bed (furniture with Furnishing.use). A child of every
## knight, other players' too. F at it sits or lies down; any step, a click or a blow gets him up again, back
## where he stood. His hands are empty meanwhile.
##
## Lying down at dusk or night with everyone else in the world in bed too, the night passes: the screen goes
## dark, the clock runs to the next morning (fires burn on, crops grow, puddles dry) and he wakes healed.

enum Kind { NONE, SIT, LIE }

const FALL_ASLEEP := 1.4
const SEAT := preload("res://game/player/seat.gdshader")

var who: Player
var kind: Kind = Kind.NONE
var key: Vector3i = Vector3i.MAX
var place: int = 0
var _from: Vector2
var _t: float = 0.0
var _asleep: bool = false
var _seat := ShaderMaterial.new()


func _ready() -> void:
	name = "Rest"
	who = get_parent() as Player
	_seat.shader = SEAT


func _home() -> Home:
	return get_tree().get_first_node_in_group(&"home") as Home


## Sits or lies down on that piece. False when every place on it is taken.
func take(at: Vector3i) -> bool:
	var home := _home()
	if kind != Kind.NONE or who.mount or not home.pieces.has(at) or who.combat_stance and who.is_using():
		return false
	var data: Furnishing = home.pieces[at]["data"]
	var free := -1
	var best := INF
	for i in data.places.size():
		var d := who.global_position.distance_to(home.place_at(at, i))
		if home.sitter(at, i) == null and d < best:
			best = d
			free = i
	if free < 0:
		return false
	who.set_combat_stance(false, false)
	_from = who.global_position
	_pose(Kind.LIE if data.use == &"sleep" else Kind.SIT, at, free)
	who.global_position = home.place_at(key, place)
	who.velocity = Vector2.ZERO
	who.reset_physics_interpolation()
	who.play_sound(&"trunk_knock" if kind == Kind.SIT else &"grass_rustle")
	if kind == Kind.LIE and not _dark():
		SpeechBubble.say(who, "NOT TIRED YET", 40.0, 1.6)
	return true


## Up again, where he stood before.
func get_up() -> void:
	if kind == Kind.NONE:
		return
	_pose(Kind.NONE, Vector3i.MAX, 0)
	who.global_position = _from
	who.reset_physics_interpolation()


## Other players' knights: what theirs says.
func follow(state: Array) -> void:
	if state[0] != kind or state[1] != key or state[2] != place:
		_pose(state[0], state[1], state[2])


func state() -> Array:
	return [kind, key, place]


func _pose(to: Kind, at: Vector3i, spot: int) -> void:
	var home := _home()
	var was := key
	kind = to
	key = at
	place = spot
	_t = 0.0
	_asleep = false
	var sat: ShaderMaterial = null
	if kind == Kind.SIT and home.pieces.has(key):
		who.facing = home.seat_facing(key, place)
		_seat.set_shader_parameter(&"side", 1.0 if who.facing == &"east" else -1.0 if who.facing == &"west" else 0.0)
		_seat.set_shader_parameter(&"up", float((home.pieces[key]["data"] as Furnishing).seat_height) + (0.0 if who.facing in [&"east", &"west"] else 2.0))
		sat = _seat
		var hair := (who.get_meta(&"hair") if who.has_meta(&"hair") else null) as ShaderMaterial # (a townsman's own hair)
		_seat.set_shader_parameter(&"dyed", hair != null)
		if hair:
			for part: StringName in [&"dark", &"light"]:
				_seat.set_shader_parameter(part, hair.get_shader_parameter(part))
	for n: String in ["Sprite", "LegsLayer", "ChestLayer", "HeadLayer"]:
		(who.get_node(n) as CanvasItem).material = sat
		if who.has_meta(&"figure"): # one of the townsfolk in bed: only what the bed draws of him (Home), his bubble stays
			(who.get_node(n) as CanvasItem).self_modulate.a = 0.0 if kind == Kind.LIE else 1.0
	(who.get_node(^"Shadow") as CanvasItem).visible = kind == Kind.NONE
	if kind == Kind.LIE:
		who.facing = &"south"
	who.reset_idle_timer()
	who.sprite.play(StringName("idle_" + who.facing))
	who.refresh_held()
	for k: Vector3i in [was, key]:
		if home and home.pieces.has(k):
			(home.pieces[k]["node"] as Node2D).queue_redraw()


func _dark() -> bool:
	return String(get_node(^"/root/GameClock").call(&"phase")) != "day"


func _process(delta: float) -> void:
	if kind == Kind.NONE:
		return
	if not _home().pieces.has(key): # someone took it away under him
		if who.remote:
			_pose(Kind.NONE, Vector3i.MAX, 0)
		else:
			get_up()
		return
	_t += delta
	if kind == Kind.LIE:
		(_home().pieces[key]["node"] as Node2D).queue_redraw() # he breathes
		if not who.remote and not Coop.guest() and _t > FALL_ASLEEP and not _asleep and _dark():
			for p in Coop.players(get_tree()):
				if p.rest.kind != Kind.LIE:
					return
			_asleep = true
			Coop.tell(&"slept", [])
			sleep()


## The night passes. The host's PC moves the world on; every PC darkens its screen and heals its own knight.
func sleep() -> void:
	_asleep = true
	var cover := CanvasLayer.new()
	cover.layer = 60
	var black := ColorRect.new()
	black.color = Color("05060a")
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.modulate.a = 0.0
	cover.add_child(black)
	who.get_parent().add_child(cover)
	var t := cover.create_tween()
	t.tween_property(black, ^"modulate:a", 1.0, 0.9)
	t.tween_callback(func() -> void:
		if not Coop.guest():
			pass_night(get_tree())
		who.health = who.max_health
		who.stamina = who.max_stamina
		who.mana = who.max_mana
		who.vitals_changed.emit())
	t.tween_interval(0.7)
	t.tween_property(black, ^"modulate:a", 0.0, 1.2)
	t.tween_callback(cover.queue_free)


## The clock to the first light of the next day, and everything that goes on meanwhile.
static func pass_night(tree: SceneTree) -> void:
	var clock := tree.root.get_node(^"GameClock")
	var left := float(clock.get(&"DAY_SECONDS")) - float(clock.get(&"elapsed")) + 6.0
	for step in 12: # in pieces, so rain and puddles take their course
		var s := left / 12.0
		for group: StringName in [&"weather", &"puddles", &"charcoal_kiln"]:
			var n := tree.get_first_node_in_group(group)
			if n:
				n.call(&"advance", s)
		for group: StringName in [&"campfire", &"lamp"]:
			for n in tree.get_nodes_in_group(group):
				(n as FuelFire).burn(s)
		for n in tree.get_nodes_in_group(&"cooker"):
			(n as Cooker).advance(s)
		for group: StringName in [&"woodcutter", &"lamplighter"]:
			for n in tree.get_nodes_in_group(group):
				n.call(&"night_shift")
	clock.call(&"advance", left)
