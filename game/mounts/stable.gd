class_name Stable
extends Node2D
## The town's stable, south of the square: a thatched lean-to with hay, a trough and straw on the ground (group
## `stable`). Each player's mount has its place in front of it. Made by Main, which also gives the player his horse, and the griffin its nest close by.

const TILE := Vector2i(145, 115) ## the north-west corner of its wall: 6 tiles wide, 1 deep
const PLACES: Array[Vector2] = [Vector2(30, 34), Vector2(66, 40), Vector2(20, 50), Vector2(84, 54)] ## from that corner
const NEST := Vector2(138.5, 113.8) ## tiles: the griffin's, on the green west of the stable
const NESTS: Array[Vector2] = [Vector2(0, 0), Vector2(-56, 14), Vector2(6, 44), Vector2(-50, -30)] ## from there
## What he can choose from (MountPanel); the griffin keeps to its nest.
const CHOICE: Array[StringName] = [&"horse", &"stag", &"wolf", &"bear", &"boar", &"ram", &"goat", &"lizard", &"frog", &"hedgehog", &"pig"]
const BOARD := Vector2(-64, 5) ## where the board with the horseshoe stands, from the stable's middle

var chosen: StringName = &"horse"
var called: StringName = &"horse" ## what H brings: the last he had, the griffin too
var _tired: Dictionary = {} ## id -> [share of its breath, when its skill is ready, when it left], of those that are away
var _hint: Node2D
var _by: bool = false


static func kind(id: StringName) -> MountData:
	return load("res://data/mounts/%s.tres" % id) as MountData


static func of(tree: SceneTree) -> Stable:
	return tree.get_first_node_in_group(&"stable") as Stable




## Puts it up in the map and brings the player's horse to it.
static func found(tree: SceneTree) -> void:
	var player := tree.get_first_node_in_group(&"player") as Player
	var stable := Stable.new()
	stable.name = "Stable"
	stable.position = Vector2(TILE * 16) + Vector2(48, 16)
	player.get_parent().add_child(stable)
	for id: StringName in [&"horse", &"griffin"]:
		player.get_parent().add_child(Mount.make(kind(id), player, place(0, id)))
	tree.get_first_node_in_group(&"world_map").get_parent().add_child(MountPanel.new())
	tree.get_first_node_in_group(&"world_map").get_parent().add_child(SaddlebagPanel.new())
	var nest := Sprite2D.new()
	nest.name = "Nest"
	nest.texture = load("res://assets/art/mounts/griffin/nest.png")
	nest.position = NEST * 16.0 + Vector2(0, -22) # flat: under whoever stands in it
	nest.offset = Vector2(0, 20)
	player.get_parent().add_child(nest)


## Where the nth player's horse or griffin stands.
static func place(n: int, id: StringName = &"horse") -> Vector2:
	if id == &"griffin":
		return NEST * 16.0 + NESTS[n % NESTS.size()]
	return Vector2(TILE * 16) + PLACES[n % PLACES.size()]


func _ready() -> void:
	add_to_group(&"stable")
	add_to_group(&"item_use_handler")
	_picture("board", BOARD, Vector2(-10, -25))
	_hint = WorldHint.attach(self, func() -> void:
		if _by:
			WorldHint.draw_key(_hint, BOARD + Vector2(0, -28)))
	y_sort_enabled = true
	_picture("straw", Vector2(0, -20), Vector2(-52, 16))
	_picture("stable", Vector2.ZERO, Vector2(-48, -62))
	_picture("trough", Vector2(28, 13), Vector2(-15, -14))
	_solid(Rect2(-48, -14, 96, 13))
	_solid(Rect2(15, 5, 26, 7))


func _picture(called: String, at: Vector2, offset: Vector2) -> void:
	var s := Sprite2D.new()
	s.name = called.capitalize()
	s.texture = load("res://assets/art/mounts/%s.png" % called)
	s.centered = false
	s.position = at
	s.offset = offset
	add_child(s)


func _solid(rect: Rect2) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = rect.size
	shape.shape = box
	shape.position = rect.get_center()
	body.add_child(shape)
	add_child(body)


## The one he rides on the ground.
func mine() -> Mount:
	return get_tree().get_first_node_in_group(&"mount_ground") as Mount


## Another one is brought out, the one before it goes to its box. False when he sits on it, or it is that one already.
func choose(id: StringName) -> bool:
	var was := mine()
	if id == chosen and was or (was and was.rider) or not id in CHOICE:
		return false
	var player := get_tree().get_first_node_in_group(&"player") as Player
	var at := was.home if was else place(0)
	if was:
		_remember(was)
		was.leave_groups()
		was.queue_free()
	chosen = id
	called = id
	_make(id, player, at)
	return true


func _make(id: StringName, player: Player, at: Vector2) -> Mount:
	var m := Mount.make(kind(id), player, at)
	player.get_parent().add_child(m)
	if _tired.has(id): # changing about doesn't rest them
		var was: Array = _tired[id]
		m.stamina = minf(m.data.max_stamina, float(was[0]) + (_now() - float(was[2])) * m.data.recovery)
		if m is Beast:
			(m as Beast).rests = maxf(0.0, float(was[1]) - _now())
	return m


## Seconds of play.
func _now() -> float:
	return Engine.get_physics_frames() / float(Engine.physics_ticks_per_second)


func _remember(m: Mount) -> void:
	var now := _now()
	_tired[m.data.id] = [m.stamina, now + (m as Beast).rests if m is Beast else now, now]


## `id` comes to be under him at once, wherever it was (MountCall). What he rode goes: a griffin or a ground mount whose place is not needed home, else for good.
func bring(p: Player, id: StringName) -> Mount:
	var rode := p.mount
	var speed := p.velocity
	var way := p.facing
	var from := p._saddle
	if rode:
		rode._let_go()
	var flies := kind(id).flies
	var was := get_tree().get_first_node_in_group(&"mount_griffin") as Mount if flies else mine()
	var home := was.home if was else place(0, id)
	if was:
		_remember(was)
		was.vanish()
	var m := _make(id, p, home)
	m.global_position = p.global_position
	m.facing = way
	called = id
	if not flies:
		chosen = id
	m.take_up(p, rode != null)
	p.velocity = speed if rode else Vector2.ZERO
	m.velocity = p.velocity
	m.appear(from)
	if rode and rode != was:
		rode.vanish(true)
	return m


func interact(at: Vector2) -> bool:
	if at.distance_to(position + BOARD) > 22.0:
		return false
	MountPanel.of(get_tree()).open_for(self)
	return true


func save_state() -> Dictionary:
	return {"chosen": chosen, "called": called, "mount": mine().save_state()}


func load_state(state: Dictionary) -> void:
	if state.has("chosen"):
		choose(StringName(state["chosen"]))
	called = StringName(state.get("called", chosen))
	mine().load_state(state.get("mount", state)) # (before there was a choice it was the horse's own)


## Whoever goes behind it can still be seen.
func _process(_delta: float) -> void:
	var him := get_tree().get_first_node_in_group(&"player") as Player
	var by := him != null and not him.is_riding() and not him.combat_stance and him.global_position.distance_to(position + BOARD) < 24.0
	if by != _by:
		_by = by
		_hint.queue_redraw()
	var hidden_one := false
	for p in Coop.players(get_tree()):
		var at := p.global_position - position
		hidden_one = hidden_one or (absf(at.x) < 52.0 and at.y < -8.0 and at.y > -64.0)
	var s := get_node(^"Stable") as Sprite2D
	s.modulate.a = move_toward(s.modulate.a, 0.45 if hidden_one else 1.0, _delta * 4.0)
